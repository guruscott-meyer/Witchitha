class_name RibbonBeam extends Node3D
## §5.2 Ribbon: a piercing beam that hits everything in a line. With Bounce it reflects
## off surfaces like a laser off a mirror, and off a monster it veers to the next
## monster in reach, at no extra glitter (§5.3). With Sticky it
## stays where it was cast for the sticky time and keeps cutting the same line. With
## Chain each monster it touches arcs on to nearby monsters, once per monster. With
## Homing it bends off the aim line and curls onto the nearest monster. With Split it
## bursts from the point of impact into beams in random directions.
##
## It is drawn as a flat strip of cloth, not a beam: a triangle strip with a real width
## that turns its face toward the camera, twists a little along its length and sways in a
## slow wave, so it moves like a ribbon in the air currents and never reads as a line.

## Width of the cloth, in metres, and how far apart the samples of its centre line are.
const WIDTH := 0.32
const SAMPLE_STEP := 0.35
## How much it turns about its own length per metre, and how fast the wave travels.
const TWIST := 1.5
const WAVE_SPEED := 3.2
## How far the twist swings the cloth from its camera-facing pose, in radians. Small
## enough that the ribbon never turns edge-on and loses its width.
const TWIST_SWING := 0.5
## How far the middle of the ribbon wanders sideways, in metres.
const FLUTTER := 0.035
## Seconds between hits. A normal ribbon cuts every 0.1 s and lasts 0.4 s. A sticky
## ribbon hangs for 3 s, so it cuts more slowly: one hit every 0.5 s, to stay in line
## with the slow tick of a sticky patch.
const HIT_STEP := 0.1
const STICKY_HIT_STEP := 0.5
## Chain: how far an arc reaches for another monster, and the share of the hit it deals.
const CHAIN_RADIUS := 6.0
const CHAIN_DAMAGE_SCALE := 0.6
## Homing: how far it looks for the nearest monster, and the height on the body to hit.
const HOMING_RANGE := 40.0
const HOMING_AIM_HEIGHT := 0.3
## Bounce: how far a bounce looks for the next monster after it strikes one, and how
## far past a monster a bounce goes on when no other monster is in reach.
const BOUNCE_SEEK_RANGE := 40.0
const BOUNCE_PASS_STEP := 0.45

var data: SpellData
var segments: Array[PackedVector3Array] = []
var life := 0.4
var tick := 0.0

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _time := 0.0
## Monsters that already sent or took a chain arc, by instance id, so none arcs twice.
var _chain_done: Dictionary = {}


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
	if data.sticky_time > 0.0:
		# Sticky: the ribbon hangs in place for the sticky time.
		life = maxf(life, data.sticky_time)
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
	var split_done := false
	var struck: Array = []
	if data.homing_rate > 0.0:
		# Homing: the ribbon bends off the aim line and curls onto the nearest monster.
		var prey := _nearest_monster(origin, HOMING_RANGE, [])
		if prey != null:
			var target := prey.global_position + Vector3.UP * HOMING_AIM_HEIGHT
			var curve := _homing_curve(origin, direction, target)
			for i in curve.size() - 1:
				segments.append(PackedVector3Array([curve[i], curve[i + 1]]))
			var last_way := (curve[curve.size() - 1] - curve[curve.size() - 2]).normalized()
			if data.split_count > 0:
				split_done = true
				_split_at(target, -last_way)
			struck.append(prey)
			if bounces <= 0:
				return
			# Bounce after the strike: the rest of the ribbon flies on from the target.
			direction = last_way
			from = target + direction * 0.05
			bounces -= 1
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
		var collider: Object = hit.get("collider")
		if not split_done and data.split_count > 0:
			split_done = true
			_split_at(end, normal)
		if i >= bounces:
			break
		if collider is Node and (collider as Node).is_in_group("monster"):
			# Off a goblin the ribbon veers to the next monster in reach. The surface
			# normal of a round body would send the cloth straight back at her.
			struck.append(collider)
			var next := _nearest_monster(end, BOUNCE_SEEK_RANGE, struck)
			if next != null:
				var to_next := next.global_position + Vector3.UP * HOMING_AIM_HEIGHT - end
				if to_next.length_squared() > 0.0001:
					direction = to_next.normalized()
					from = end + direction * 0.05
				else:
					from = end + direction * BOUNCE_PASS_STEP
			else:
				# No other monster in reach: carry straight on past the goblin, so the
				# ribbon can still strike whatever object stands behind it.
				from = end + direction * BOUNCE_PASS_STEP
		else:
			direction = direction.bounce(normal)
			from = end + direction * 0.05


func _split_at(point: Vector3, normal: Vector3) -> void:
	## Split: the cloth bursts from the point of impact into beams that fly off in random
	## directions. Each child hits for a third and does not split again.
	var outward := normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	var spawn_from := point + outward * 0.08
	for i in data.split_count:
		var way := Vector3(SeedRNG.randf_range(-1.0, 1.0), SeedRNG.randf_range(-1.0, 1.0), SeedRNG.randf_range(-1.0, 1.0))
		if way.length_squared() < 0.01:
			way = outward
		way = way.normalized()
		# Keep a child off the surface it came from: mirror it back out if it points in.
		if way.dot(outward) < 0.0:
			way = (way - outward * (2.0 * way.dot(outward))).normalized()
		var scaled := data.duplicate_data()
		scaled.damage = data.damage / 3.0
		scaled.split_count = 0
		RibbonBeam.spawn(get_parent(), scaled, spawn_from, way)


func _homing_curve(origin: Vector3, dir: Vector3, target: Vector3) -> PackedVector3Array:
	## The ribbon flies out along the aim line, then bends round onto the target like a
	## cloth pulled sideways. A quadratic curve keeps the start along her aim.
	var span := origin.distance_to(target)
	var control := origin + dir * maxf(span * 0.5, 1.0)
	var steps := maxi(4, ceili(span * 1.5 / SAMPLE_STEP))
	var curve := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		curve.append(origin.lerp(control, t).lerp(control.lerp(target, t), t))
	return curve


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
		tick = STICKY_HIT_STEP if data.sticky_time > 0.0 else HIT_STEP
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
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var camera_pos := camera.global_position if camera != null else Vector3.ZERO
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
		# A stable side to start from, then the strip turns to face the camera.
		var reference := Vector3.UP if absf(forward.y) < 0.95 else Vector3.RIGHT
		var base := forward.cross(reference).normalized()
		var steps := maxi(1, ceili(length / SAMPLE_STEP))
		for i in steps + 1:
			var world_centre := a.lerp(b, float(i) / float(steps))
			var side := base
			if camera != null:
				var to_camera := camera_pos - world_centre
				if to_camera.length_squared() > 0.0001:
					var facing := forward.cross(to_camera.normalized())
					# Skip when looking straight down the ribbon: the side would be tiny.
					if facing.length_squared() > 0.02:
						side = facing.normalized()
			var centre := world_centre - origin
			# The twist and the sway both travel along the ribbon as time passes.
			var angle := sin(travelled * TWIST - _time * WAVE_SPEED) * TWIST_SWING
			side = side.rotated(forward, angle)
			var sway := sin(travelled * 0.7 + _time * 2.1) * FLUTTER
			centre += side * sway
			var half := side * (width * 0.5)
			mesh.surface_add_vertex(centre - half)
			mesh.surface_add_vertex(centre + half)
			travelled += length / float(steps)
	mesh.surface_end()


func _chain_from(source: Object, point: Vector3, in_line: Array) -> void:
	## Chain: the struck monster arcs to the nearest monster it can reach, and each arc
	## reaches on for the rest of the jumps. Monsters the ribbon already cuts this tick
	## are left out, so the line never arcs onto its own targets.
	var exclude: Array = in_line.duplicate()
	exclude.append(source)
	var from := point
	for i in data.chain_jumps:
		var target := _nearest_monster(from, CHAIN_RADIUS, exclude)
		if target == null:
			break
		exclude.append(target)
		_chain_done[target.get_instance_id()] = true
		if target.has_method("take_hit"):
			var info := DamageInfo.make(data.damage * CHAIN_DAMAGE_SCALE, data.element, target.global_position, self, data)
			info.direction = (target.global_position - from).normalized()
			target.take_hit(info)
		DestructionManager.spawn_zap(from, target.global_position + Vector3.UP * 0.3)
		from = target.global_position + Vector3.UP * 0.3


func _nearest_monster(from: Vector3, max_dist: float, exclude: Array) -> Node3D:
	var best: Node3D = null
	var best_dist := max_dist
	for node in get_tree().get_nodes_in_group("monster"):
		if node in exclude:
			continue
		var body := node as Node3D
		if body == null or body.is_queued_for_deletion():
			continue
		var d := from.distance_to(body.global_position)
		if d < best_dist:
			best_dist = d
			best = body
	return best


func _damage_tick() -> void:
	## §8.2: 10 per 0.1 s, everything in the line.
	var shape := SphereShape3D.new()
	shape.radius = 0.45 * data.scale
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = Grey.LAYER_MONSTER
	params.collide_with_bodies = true
	var seen: Array = []
	var fresh: Array = []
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
					if data.chain_jumps > 0 and not _chain_done.has(collider.get_instance_id()):
						# Chain: the first time the cloth touches a monster it arcs on. Later
						# ticks still cut the monster, but it does not arc again.
						_chain_done[collider.get_instance_id()] = true
						fresh.append([collider, point])
	for entry in fresh:
		_chain_from(entry[0], entry[1], seen)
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
