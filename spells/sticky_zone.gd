class_name StickyZone extends Node3D
## §5.3 Sticky: sticks to a surface and lingers as a hazard for 3 s, ticking damage.

var data: SpellData
var life := 3.0
var tick := 0.0


static func spawn(parent: Node, point: Vector3, p_data: SpellData) -> void:
	if parent == null:
		return
	var zone := StickyZone.new()
	zone.data = p_data
	zone.life = maxf(p_data.sticky_time, 1.0)
	parent.add_child(zone)
	zone.global_position = point
	DestructionManager.sticky(point)


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.45
	sphere.height = 0.9
	mi.mesh = sphere
	mi.material_override = Grey.mat(data.element_colour(), false, 0.8)
	add_child(mi)
	var timer := Timer.new()
	timer.wait_time = 0.25
	timer.timeout.connect(_tick)
	add_child(timer)
	timer.start()


func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()


func _tick() -> void:
	var shape := SphereShape3D.new()
	shape.radius = 1.1
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position)
	params.collision_mask = Grey.LAYER_MONSTER
	params.collide_with_bodies = true
	var results := get_world_3d().direct_space_state.intersect_shape(params, 16)
	for result in results:
		var collider: Object = result.get("collider")
		if collider != null and collider.has_method("take_hit"):
			# A Toad sticky patch smokes what it does not kill and toads what it does.
			collider.take_hit(DamageInfo.make(maxf(data.damage * 0.2, 2.0), data.element, global_position, self, data))
