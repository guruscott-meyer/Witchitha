class_name GlassBottle extends Gravel
## A glass pill bottle thrown by the Stone Doctor. It flies on the same arc as gravel,
## breaks on the floor or on her, and costs one torn heart piece on a clean hit.

const BOTTLE_SCENE := preload("res://scenes/creatures/glass_bottle.tscn")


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
	_scene_root = BOTTLE_SCENE.instantiate() as Node3D
	add_child(_scene_root)
	_anim = _scene_root.get_node("AnimationPlayer") as AnimationPlayer
	_anim.speed_scale = SPIN_RATE / TAU
	_anim.play("spin")
