class_name SchoolBell extends Area3D
## The end of the chapter: the bell rings. There is no failure screen, just a rank.

var _rung := false
var _bell: MeshInstance3D


static func make(parent: Node, pos: Vector3) -> SchoolBell:
	var bell := SchoolBell.new()
	parent.add_child(bell)
	bell.global_position = pos
	return bell


func _ready() -> void:
	collision_layer = Grey.LAYER_PICKUP
	collision_mask = Grey.LAYER_PLAYER
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_bell = Grey.mesh_cylinder(self, Vector3.ZERO, 0.3, 0.34, Color(0.85, 0.7, 0.35), Vector3.ZERO, 0.12)
	Grey.mesh_sphere(self, Vector3(0, -0.22, 0), 0.07, Color(0.4, 0.3, 0.2))


func _on_body_entered(body: Node3D) -> void:
	if _rung or not body.is_in_group("player"):
		return
	_rung = true
	DestructionManager.bell(global_position + Vector3.UP * 0.5)
	GameState.finish_run()


func _process(delta: float) -> void:
	if _bell != null:
		_bell.rotation.z = sin(Time.get_ticks_msec() * 0.005) * (0.25 if _rung else 0.02)
