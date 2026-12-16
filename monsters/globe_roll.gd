class_name GlobeRoll extends MortarRoll
## The Paper Headmaster's classroom globe, rolled across the floor. It uses the same
## roll as the Stone Doctor's mortar: it bounces off walls, hurts her once on touch,
## and breaks apart when it runs out or hits her.

const SEA := Color(0.3, 0.54, 0.78)
const LAND := Color(0.42, 0.66, 0.38)
const LAND_LIGHT := Color(0.56, 0.76, 0.44)
const BAND := Color(0.9, 0.86, 0.74)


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

	# A blue globe with green land and a pale equator band. The sphere touches the
	# floor at CENTRE_Y, so it rolls like a ball.
	_spin = Node3D.new()
	add_child(_spin)
	_spin.rotation.y = atan2(direction.x, direction.z)
	var ball := Grey.mesh_sphere(_spin, Vector3.ZERO, 0.34, SEA)
	ball.material_override = Grey.mat(SEA)
	for patch in [
		[Vector3(0.55, 0.4, 0.7), 0.14],
		[Vector3(-0.7, -0.2, 0.35), 0.12],
		[Vector3(0.05, 0.7, -0.7), 0.11],
		[Vector3(-0.4, 0.65, 0.65), 0.08],
		[Vector3(0.75, -0.55, -0.4), 0.09],
	]:
		var heading: Vector3 = patch[0]
		var land_size: float = float(patch[1])
		var blob := Grey.mesh_sphere(_spin, heading.normalized() * 0.27, land_size, LAND)
		blob.material_override = Grey.mat(LAND if land_size > 0.1 else LAND_LIGHT)
	var band := Grey.mesh_cylinder(_spin, Vector3.ZERO, 0.345, 0.05, BAND,
		Vector3(0.0, 0.0, PI * 0.5))
	band.material_override = Grey.mat(BAND)


func _break_apart() -> void:
	if _done:
		return
	_done = true
	DestructionManager.spawn_flash(global_position, Color(0.86, 0.94, 1.0), 0.4)
	DestructionManager.spawn_debris(global_position, SEA, 10, 1.0)
	queue_free()
