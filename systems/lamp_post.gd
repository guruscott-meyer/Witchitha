class_name LampPost extends Area3D
## §8.1: the lamp post checkpoint. Waking here pays full hearts and full glitter.
## The stickers she found stay in her book, so dying never takes them away.

var _lit := false
var _lamp: MeshInstance3D


static func make(parent: Node, pos: Vector3) -> LampPost:
	var lamp := LampPost.new()
	parent.add_child(lamp)
	lamp.global_position = pos
	return lamp


func _ready() -> void:
	collision_layer = Grey.LAYER_PICKUP
	collision_mask = Grey.LAYER_PLAYER
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 1.1
	cylinder.height = 3.0
	shape.shape = cylinder
	shape.position = Vector3(0, 1.5, 0)
	add_child(shape)
	body_entered.connect(_on_body_entered)

	Grey.mesh_cylinder(self, Vector3(0, 1.4, 0), 0.06, 2.8, Color(0.24, 0.26, 0.3))
	Grey.mesh_box(self, Vector3(0, 0.15, 0), Vector3(0.4, 0.3, 0.4), Color(0.2, 0.22, 0.25))
	_lamp = Grey.mesh_sphere(self, Vector3(0, 2.95, 0), 0.26, Color(0.55, 0.5, 0.38))
	Grey.mesh_cylinder(self, Vector3(0, 3.2, 0), 0.3, 0.16, Color(0.18, 0.2, 0.22), Vector3.ZERO, 0.02)


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.set_checkpoint(global_position + Vector3(0.9, 0.2, 0.9))
	if not _lit:
		_lit = true
		DestructionManager.checkpoint(global_position + Vector3.UP * 2.9)
		_lamp.material_override = Grey.mat(Color(1.0, 0.86, 0.55), false, 2.2)
