class_name GlobeRoll extends MortarRoll
## The Paper Headmaster's classroom globe, rolled across the floor. It uses the same
## roll as the Stone Doctor's mortar: it bounces off walls, hurts her once on touch,
## and breaks apart when it runs out or hits her.

const GLOBE_SCENE := preload("res://scenes/creatures/globe_roll.tscn")
const SEA := Color(0.3, 0.54, 0.78)


static func roll(parent: Node, origin: Vector3, dir: Vector3, p_speed: float = SPEED,
		p_target: Girl = null) -> GlobeRoll:
	if parent == null:
		return null
	var globe := GlobeRoll.new()
	dir.y = 0.0
	globe.direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	globe.speed = p_speed
	globe.target = p_target
	parent.add_child(globe)
	globe.global_position = Vector3(origin.x, CENTRE_Y, origin.z)
	return globe


func _ready() -> void:
	add_to_group("globe_roll")
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)
	var look := GLOBE_SCENE.instantiate() as Node3D
	add_child(look)
	var visual := look.get_node("Visual") as Node3D
	_pivot = visual.get_node("Pivot") as Node3D
	_spin = _pivot.get_node("Spin") as Node3D
	_anim = look.get_node("AnimationPlayer") as AnimationPlayer
	_pivot.rotation.y = atan2(direction.x, direction.z)
	_anim.speed_scale = (speed / RADIUS) / TAU
	_anim.play("roll")


func _break_apart() -> void:
	if _done:
		return
	_done = true
	DestructionManager.spawn_flash(global_position, Color(0.86, 0.94, 1.0), 0.4)
	DestructionManager.spawn_debris(global_position, SEA, 10, 1.0)
	queue_free()
