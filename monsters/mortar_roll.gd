class_name MortarRoll extends Area3D
## The Stone Doctor's stone mortar, rolled across the floor at her. It travels in a
## straight line, bounces off walls a couple of times, and hurts her once if it touches
## her. After a few seconds, or when it has spent its bounces, it breaks apart.
##
## Its look is scenes/creatures/mortar_roll.tscn: the mortar sits under a Pivot that
## faces the roll direction, and a Spin node carries the roll clip.

const SCENE := preload("res://scenes/creatures/mortar_roll.tscn")
const RADIUS := 0.52
const SPEED := 9.5
const LIFE := 4.0
const BOUNCES := 2
const CENTRE_Y := 0.34
const STONE := Color(0.58, 0.6, 0.6)
const STONE_LIGHT := Color(0.7, 0.72, 0.7)

var direction := Vector3(0.0, 0.0, 1.0)
var speed := SPEED
var life := LIFE
var bounces := BOUNCES
var target: Girl
var _pivot: Node3D
var _spin: Node3D
var _anim: AnimationPlayer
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
	var look := SCENE.instantiate() as Node3D
	add_child(look)
	var visual := look.get_node("Visual") as Node3D
	_pivot = visual.get_node("Pivot") as Node3D
	_spin = _pivot.get_node("Spin") as Node3D
	_anim = look.get_node("AnimationPlayer") as AnimationPlayer
	_pivot.rotation.y = atan2(direction.x, direction.z)
	_anim.speed_scale = (speed / RADIUS) / TAU
	_anim.play("roll")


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
			if _pivot != null:
				_pivot.rotation.y = atan2(direction.x, direction.z)
		else:
			_break_apart()
			return
	else:
		global_position = next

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
