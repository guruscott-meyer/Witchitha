class_name MortarRoll extends Area3D
## The Stone Doctor's stone mortar, rolled across the floor at her. It travels in a
## straight line, bounces off walls a couple of times, and hurts her once if it touches
## her. After a few seconds, or when it has spent its bounces, it breaks apart.

const RADIUS := 0.52
const SPEED := 9.5
const LIFE := 4.0
const BOUNCES := 2
const CENTRE_Y := 0.34
const STONE := Color(0.58, 0.6, 0.6)
const STONE_LIGHT := Color(0.7, 0.72, 0.7)
const STONE_DARK := Color(0.42, 0.44, 0.46)

var direction := Vector3(0.0, 0.0, 1.0)
var speed := SPEED
var life := LIFE
var bounces := BOUNCES
var target: Girl
var _spin: Node3D
var _done := false


static func spawn(parent: Node, origin: Vector3, dir: Vector3, p_speed: float = SPEED,
		p_target: Girl = null) -> MortarRoll:
	if parent == null:
		return null
	var roll := MortarRoll.new()
	dir.y = 0.0
	roll.direction = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	roll.speed = p_speed
	roll.target = p_target
	parent.add_child(roll)
	roll.global_position = Vector3(origin.x, CENTRE_Y, origin.z)
	return roll


func _ready() -> void:
	add_to_group("mortar_roll")
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)

	# A stone mortar bowl that rolls like a wheel: a stone barrel with two dark bands
	# and a darker open mouth that stays part of the barrel as it turns.
	_spin = Node3D.new()
	add_child(_spin)
	_spin.rotation.y = atan2(direction.x, direction.z)
	var side_rot := Vector3(0.0, 0.0, PI * 0.5)
	var body := Grey.mesh_cylinder(_spin, Vector3.ZERO, 0.48, 0.5, STONE, side_rot)
	body.material_override = Grey.mat(STONE)
	for bx in [-0.2, 0.2]:
		var band := Grey.mesh_cylinder(_spin, Vector3(bx, 0.0, 0.0), 0.53, 0.09, STONE_DARK, side_rot)
		band.material_override = Grey.mat(STONE_DARK)
	var rim := Grey.mesh_cylinder(_spin, Vector3(0.27, 0.0, 0.0), 0.42, 0.05, STONE_LIGHT, side_rot)
	rim.material_override = Grey.mat(STONE_LIGHT)


func _physics_process(delta: float) -> void:
	if _done or not GameState.running or GameState.finished:
		return
	life -= delta
	if life <= 0.0:
		_break_apart()
		return

	var next := global_position + direction * speed * delta
	var from := global_position + Vector3.UP * 0.1
	var to := next + Vector3.UP * 0.1
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var normal: Vector3 = hit.get("normal", Vector3.ZERO)
		normal.y = 0.0
		if normal.length_squared() > 0.001 and bounces > 0:
			direction = direction.bounce(normal.normalized()).normalized()
			bounces -= 1
			DestructionManager.thunk(hit.get("position"))
			if _spin != null:
				_spin.rotation.y = atan2(direction.x, direction.z)
		else:
			_break_apart()
			return
	else:
		global_position = next

	if _spin != null:
		_spin.rotation.x += delta * speed / RADIUS

	if target != null and is_instance_valid(target):
		var gap := Vector2(target.global_position.x - global_position.x,
			target.global_position.z - global_position.z).length()
		if gap <= RADIUS + 0.35 and absf(target.global_position.y - global_position.y) < 1.3:
			target.take_damage()
			_break_apart()


func _break_apart() -> void:
	if _done:
		return
	_done = true
	DestructionManager.spawn_flash(global_position, STONE_LIGHT, 0.4)
	DestructionManager.spawn_debris(global_position, STONE, 10, 1.0)
	queue_free()
