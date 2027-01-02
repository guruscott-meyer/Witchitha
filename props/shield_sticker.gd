class_name ShieldSticker extends Pickup
## The rare prize beside a heart container: a shield sticker. It goes into her book and
## adds one more shield card, with a slot for one colour glitter sticker. The colour
## placed in a shield card is one of her affinities.

const SCENE := preload("res://scenes/props/shield_sticker.tscn")
const BLUE := Color(0.62, 0.72, 0.92)

var _scene_root: Node3D


static func make(parent: Node, pos: Vector3) -> ShieldSticker:
	var card := ShieldSticker.new()
	parent.add_child(card)
	card.global_position = pos
	return card


func _ready() -> void:
	add_to_group("shield_sticker")
	super._ready()


func _build_visual() -> void:
	# The card and the shield-shaped hole live in scenes/props/shield_sticker.tscn.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)


func _grant() -> String:
	if not GameState.add_shield_sticker():
		_refuse = true
		return "Her book already holds the most it can: %d shield stickers." % GameState.MAX_SHIELD_STICKERS
	return "Shield sticker — one more shield. Drop a colour sticker in it in her book."


func _sound_kind() -> String:
	return "big_heart"


func _flash_colour() -> Color:
	return BLUE
