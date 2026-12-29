class_name Gravel extends Area3D
## A handful of gravel. Slow enough to see and dodge; one clean hit is one heart.

const SCENE := preload("res://scenes/creatures/gravel.tscn")
const SCENE_RADIUS := 0.1
## The tumble of a thrown stone, in radians per second.
const SPIN_RATE := 9.0
## The pull on a stone in the air. A thrower aims with this same value.
const GRAVITY := 22.0

var velocity := Vector3.ZERO
var life := 3.0
var target: Girl
## A goblin throws a bit of gravel; an ogre throws a rock, which is this much bigger.
var radius := 0.1
## Points of damage on a clean hit. Zero means one piece of a heart.
var damage := 0.0
## The status a clean hit applies, keyed as a spell hit keys it. Empty for none.
var status: Dictionary = {}
## The colour the stone carries, read by her affinity.
var element := SpellSpec.Glitter.SILVER
var _scene_root: Node3D
var _anim: AnimationPlayer


static func spawn(parent: Node, origin: Vector3, p_velocity: Vector3, p_target: Girl,
		p_radius: float = 0.1, p_damage: float = 0.0, p_status: Dictionary = {},
		p_element: int = SpellSpec.Glitter.SILVER) -> void:
	if parent == null:
		return
	var gravel := Gravel.new()
	gravel.velocity = p_velocity
	gravel.target = p_target
	gravel.radius = p_radius
	gravel.damage = p_damage
	gravel.status = p_status
	gravel.element = p_element
	parent.add_child(gravel)
	gravel.global_position = origin


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 1.6
	shape.shape = sphere
	add_child(shape)
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)
	var visual := _scene_root.get_node("Visual") as Node3D
	if not is_equal_approx(radius, SCENE_RADIUS):
		visual.scale = Vector3.ONE * (radius / SCENE_RADIUS)
	_anim = _scene_root.get_node("AnimationPlayer") as AnimationPlayer
	_anim.speed_scale = SPIN_RATE / TAU
	_anim.play("spin")


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	velocity.y -= GRAVITY * delta
	var next := global_position + velocity * delta

	var query := PhysicsRayQueryParameters3D.create(global_position, next, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		DestructionManager.spawn_flash(hit.get("position"), Color(0.5, 0.46, 0.4), 0.16)
		DestructionManager.thunk(hit.get("position"))
		queue_free()
		return
	global_position = next

	if target != null and is_instance_valid(target):
		if global_position.distance_to(target.global_position + Vector3.UP * 0.4) < radius + 0.35:
			target.take_damage(damage if damage > 0.0 else GameState.PIECE_HP, status, element)
			queue_free()
