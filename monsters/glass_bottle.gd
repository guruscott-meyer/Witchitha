class_name GlassBottle extends Gravel
## A glass pill bottle thrown by the Stone Doctor. It flies on the same arc as gravel,
## breaks on the floor or on her, and costs one torn heart piece on a clean hit.

const BOTTLE_GLASS := Color(0.72, 0.92, 0.94)
const BOTTLE_PALE := Color(0.9, 0.97, 0.94)
const BOTTLE_CAP := Color(0.86, 0.8, 0.66)


static func throw(parent: Node, origin: Vector3, velocity: Vector3,
		p_target: Girl = null) -> GlassBottle:
	if parent == null:
		return null
	var bottle := GlassBottle.new()
	bottle.velocity = velocity
	bottle.target = p_target
	bottle.radius = 0.16
	bottle.damage = 0.0
	bottle.life = 4.0
	parent.add_child(bottle)
	bottle.global_position = origin
	return bottle


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius * 1.6
	shape.shape = sphere
	add_child(shape)
	# A small glass bottle: glass body, a pale label band, a neck and a cork.
	var root := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.24, 0.4, 0.24)
	root.mesh = mesh
	root.material_override = Grey.mat(BOTTLE_GLASS)
	add_child(root)
	Grey.mesh_box(root, Vector3(0.0, -0.02, 0.0), Vector3(0.26, 0.16, 0.26), BOTTLE_PALE)
	Grey.mesh_box(root, Vector3(0.0, 0.26, 0.0), Vector3(0.13, 0.15, 0.13), BOTTLE_GLASS)
	Grey.mesh_box(root, Vector3(0.0, 0.37, 0.0), Vector3(0.17, 0.08, 0.17), BOTTLE_CAP)
	_body = root
