class_name RibbonBeam extends Node3D
## §5.2 Ribbon: a piercing beam that hits everything in a line. With Bounce it reflects
## off surfaces like a laser off a mirror, at no extra glitter (§5.3).
##
## It is drawn as a flat strip of cloth, not a beam: a triangle strip with a real width
## that twists along its length and sways in a slow wave, so it moves like a ribbon in
## the air currents.

## Width of the cloth, in metres, and how far apart the samples of its centre line are.
const WIDTH := 0.26
const SAMPLE_STEP := 0.35
## How much it turns about its own length per metre, and how fast the wave travels.
const TWIST := 1.5
const WAVE_SPEED := 3.2
## How far the middle of the ribbon wanders sideways, in metres.
const FLUTTER := 0.035

var data: SpellData
var segments: Array[PackedVector3Array] = []
var life := 0.4
var tick := 0.0

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _time := 0.0


static func spawn(parent: Node, p_data: SpellData, origin: Vector3, dir: Vector3) -> RibbonBeam:
	var beam := RibbonBeam.new()
	beam.data = p_data
	parent.add_child(beam)
	beam.global_position = origin
	beam._trace(origin, dir)
	beam._build_visual()
	return beam


func _ready() -> void:
	life = maxf(data.tether_time, 0.2)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = ImmediateMesh.new()
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Both sides of the cloth are drawn, so an edge-on twist still reads as ribbon.
	_material = Grey.mat(data.element_colour(), true, 1.2).duplicate() as StandardMaterial3D
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = _material
	add_child(_mesh)
	_build_visual()


func _trace(origin: Vector3, dir: Vector3) -> void:
	segments.clear()
	var from := origin
	var direction := dir.normalized()
	var bounces := data.bounces if data.bounce_mode == SpellSpec.BounceMode.REFLECT else 0
	for i in bounces + 1:
		var to := from + direction * 40.0
		var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD | Grey.LAYER_MONSTER)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var end := to
		var normal := -direction
		if not hit.is_empty():
			end = hit.get("position")
			normal = hit.get("normal")
		var segment := PackedVector3Array([from, end])
		segments.append(segment)
		if hit.is_empty():
			break
		direction = direction.bounce(normal)
		from = end + direction * 0.05


func _build_visual() -> void:
	## Called once by spawn and then every frame, because the cloth is always moving.
	_rebuild()


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	tick -= delta
	if tick <= 0.0:
		tick = 0.1
		_damage_tick()
	_time += delta
	_rebuild()


func _rebuild() -> void:
	if _mesh == null:
		return
	var mesh := _mesh.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if segments.is_empty():
		return
	var origin := global_position
	var width := WIDTH * data.scale
	var travelled := 0.0
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
	for segment in segments:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var along := b - a
		var length := along.length()
		if length < 0.001:
			continue
		var forward := along / length
		# A stable side to start from, then the twist turns it about the length.
		var reference := Vector3.UP if absf(forward.y) < 0.95 else Vector3.RIGHT
		var base := forward.cross(reference).normalized()
		var steps := maxi(1, ceili(length / SAMPLE_STEP))
		for i in steps + 1:
			var centre := a.lerp(b, float(i) / float(steps)) - origin
			# The twist and the sway both travel along the ribbon as time passes.
			var angle := sin(travelled * TWIST - _time * WAVE_SPEED) * 1.15
			var side := base.rotated(forward, angle)
			var sway := sin(travelled * 0.7 + _time * 2.1) * FLUTTER
			centre += side * sway
			var half := side * (width * 0.5)
			mesh.surface_add_vertex(centre - half)
			mesh.surface_add_vertex(centre + half)
			travelled += length / float(steps)
	mesh.surface_end()


func _damage_tick() -> void:
	## §8.2: 10 per 0.1 s, everything in the line.
	var shape := SphereShape3D.new()
	shape.radius = 0.45 * data.scale
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = Grey.LAYER_MONSTER
	params.collide_with_bodies = true
	var seen: Array = []
	for segment in segments:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var length := a.distance_to(b)
		var steps := maxi(1, int(length / 0.7))
		for i in steps + 1:
			var point := a.lerp(b, float(i) / float(steps))
			params.transform = Transform3D(Basis(), point)
			var results := get_world_3d().direct_space_state.intersect_shape(params, 24)
			for result in results:
				var collider: Object = result.get("collider")
				if collider == null or collider in seen:
					continue
				seen.append(collider)
				if collider.has_method("take_hit"):
					# The beam carries the twist like every other family: a Toad beam smokes
					# what it does not kill, and toads what it does.
					collider.take_hit(DamageInfo.make(data.damage, data.element, point, self, data))
	# props in a line: the beam also breaks what it crosses
	var shape2 := SphereShape3D.new()
	shape2.radius = 0.35 * data.scale
	var params2 := PhysicsShapeQueryParameters3D.new()
	params2.shape = shape2
	params2.collision_mask = Grey.LAYER_WORLD
	params2.collide_with_bodies = true
	var seen2: Array = []
	for segment in segments:
		var a: Vector3 = segment[0]
		var b: Vector3 = segment[1]
		var steps := maxi(1, int(a.distance_to(b) / 0.9))
		for i in steps + 1:
			var point := a.lerp(b, float(i) / float(steps))
			params2.transform = Transform3D(Basis(), point)
			var results := get_world_3d().direct_space_state.intersect_shape(params2, 24)
			for result in results:
				var collider: Object = result.get("collider")
				if collider == null or collider in seen2:
					continue
				seen2.append(collider)
				if collider.has_method("take_hit"):
					collider.take_hit(DamageInfo.make(data.damage, data.element, point, self, data))
