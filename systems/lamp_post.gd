class_name LampPost extends Area3D
## §8.1: the lamp post checkpoint. Waking here pays full hearts and full glitter.
## The stickers she found stay in her book, so dying never takes them away.

const SCENE := preload("res://scenes/props/lamp_post.tscn")
## Where the bulb sits in the scene look, and where its light hangs.
const LAMP_HEIGHT := 2.85

var _lit := false
var _lamp: MeshInstance3D
var _light: OmniLight3D
var _scene_root: Node3D


static func make(parent: Node, pos: Vector3) -> LampPost:
	var lamp := LampPost.new()
	parent.add_child(lamp)
	lamp.global_position = pos
	return lamp


static func decor(parent: Node, pos: Vector3, energy: float = Night.LAMP_ENERGY,
		reach: float = Night.LAMP_RANGE) -> Node3D:
	## A streetlamp that only lights the place. It is not a checkpoint, so the yard and
	## the streets can carry as many pools of light as they need.
	var root := SCENE.instantiate() as Node3D
	parent.add_child(root)
	root.global_position = pos
	var bulb := root.get_node("Visual/Lamp") as MeshInstance3D
	bulb.material_override = Grey.mat(Night.BULB_COLOUR, false, 2.0)
	Night.street_lamp(root, Vector3(0.0, LAMP_HEIGHT, 0.0), energy, reach)
	return root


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

	# The post's look lives in scenes/props/lamp_post.tscn. The lamp glows all night,
	# and waking here makes it burn brighter.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)
	_lamp = _scene_root.get_node("Visual/Lamp") as MeshInstance3D
	_lamp.material_override = Grey.mat(Night.BULB_COLOUR, false, 1.6)
	_light = Night.street_lamp(_scene_root, Vector3(0.0, LAMP_HEIGHT, 0.0))


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.set_checkpoint(global_position + Vector3(0.9, 0.2, 0.9))
	if not _lit:
		_lit = true
		DestructionManager.checkpoint(global_position + Vector3.UP * 2.9)
		_lamp.material_override = Grey.mat(Night.BULB_COLOUR, false, 2.6)
		_light.light_energy = Night.LAMP_ENERGY * Night.LIT_BOOST
		_light.omni_range = Night.LAMP_RANGE * 1.15
