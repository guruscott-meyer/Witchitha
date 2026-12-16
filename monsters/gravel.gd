class_name Gravel extends Area3D
## A handful of gravel. Slow enough to see and dodge; one clean hit is one heart.

var velocity := Vector3.ZERO
var life := 3.0
var target: Girl
## A goblin throws a bit of gravel; an ogre throws a rock, which is this much bigger.
var radius := 0.1
## Points of damage on a clean hit. Zero means one piece of a heart.
var damage := 0.0
var _body: MeshInstance3D


static func spawn(parent: Node, origin: Vector3, p_velocity: Vector3, p_target: Girl,
		p_radius: float = 0.1, p_damage: float = 0.0) -> void:
	if parent == null:
		return
	var gravel := Gravel.new()
	gravel.velocity = p_velocity
	gravel.target = p_target
	gravel.radius = p_radius
	gravel.damage = p_damage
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
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mi.mesh = mesh
	mi.material_override = Grey.mat(Color(0.42, 0.38, 0.32))
	add_child(mi)
	_body = mi


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	velocity.y -= 22.0 * delta
	var next := global_position + velocity * delta

	var query := PhysicsRayQueryParameters3D.create(global_position, next, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		DestructionManager.spawn_flash(hit.get("position"), Color(0.5, 0.46, 0.4), 0.16)
		DestructionManager.thunk(hit.get("position"))
		queue_free()
		return
	global_position = next
	_body.rotation.x += delta * 9.0

	if target != null and is_instance_valid(target):
		if global_position.distance_to(target.global_position + Vector3.UP * 0.4) < radius + 0.35:
			target.take_damage(damage if damage > 0.0 else GameState.PIECE_HP)
			queue_free()
