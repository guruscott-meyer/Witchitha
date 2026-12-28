class_name PaperPlane extends Area3D
## A paper plane thrown by the Paper Headmaster. It glides fast on a shallow arc,
## breaks on the floor or a wall, and costs one torn heart piece on a clean hit.

const SCENE := preload("res://scenes/creatures/paper_plane.tscn")
const GRAVITY := 6.0
const LIFE := 4.0
const PAPER := Color(0.94, 0.91, 0.82)

var velocity := Vector3.ZERO
var life := LIFE
var target: Girl
var _visual: Node3D
var _done := false


static func throw(parent: Node, origin: Vector3, p_velocity: Vector3,
		p_target: Girl = null) -> PaperPlane:
	if parent == null:
		return null
	var plane := PaperPlane.new()
	plane.velocity = p_velocity
	plane.target = p_target
	parent.add_child(plane)
	plane.global_position = origin
	return plane


func _ready() -> void:
	add_to_group("paper_plane")
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.3
	shape.shape = sphere
	add_child(shape)
	# The folded dart points down its own -Z axis, so look_at turns it along its flight.
	var look := SCENE.instantiate() as Node3D
	add_child(look)
	_visual = look.get_node("Visual") as Node3D
	_face_velocity()


func _face_velocity() -> void:
	if _visual == null or velocity.length_squared() < 0.01:
		return
	var dir := velocity.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
	_visual.look_at(global_position + dir, up)


func _physics_process(delta: float) -> void:
	if _done:
		return
	life -= delta
	if life <= 0.0:
		_finish(false)
		return
	velocity.y -= GRAVITY * delta
	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var at: Vector3 = hit.get("position", global_position)
		DestructionManager.spawn_flash(at, PAPER, 0.18)
		DestructionManager.rustle(at)
		_finish(true)
		return
	global_position = next
	_face_velocity()
	if target != null and is_instance_valid(target):
		if global_position.distance_to(target.global_position + Vector3.UP * 0.4) < 0.55:
			target.take_damage(GameState.PIECE_HP)
			_finish(true)


func _finish(already_flashed: bool) -> void:
	if _done:
		return
	_done = true
	if not already_flashed:
		DestructionManager.spawn_flash(global_position, PAPER, 0.12)
	queue_free()
