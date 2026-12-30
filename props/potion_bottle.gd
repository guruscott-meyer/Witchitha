class_name PotionBottle extends Pickup
## §5.6: a potion bottle is a rare find. Walking over one adds a potion to her book:
## a vial with three sticker spaces under it, and one more bottle in the HUD. She
## starts with one bottle and the book holds five. A bottle usually comes from an
## achievement, so this one is placed on the path as a reward to pick up.

const SCENE := preload("res://scenes/props/potion_bottle.tscn")

var _scene_root: Node3D


static func make(parent: Node, pos: Vector3) -> PotionBottle:
	var bottle := PotionBottle.new()
	parent.add_child(bottle)
	bottle.global_position = pos
	return bottle


func _ready() -> void:
	add_to_group("potion_bottle")
	super._ready()


func _build_visual() -> void:
	# A glass bottle with a cork and a label, so it reads as more than a sticker. Its
	# look lives in scenes/props/potion_bottle.tscn.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)


func _grant() -> String:
	if GameState.add_potion():
		return "Found a potion bottle — potion %d of %d" % [GameState.potions, GameState.MAX_POTIONS]
	return "A spare potion bottle — all %d pages are full" % GameState.MAX_POTIONS


func _sound_kind() -> String:
	return "potion"


func _flash_colour() -> Color:
	return Color(0.82, 0.9, 0.98)
