class_name PotionBottle extends Pickup
## §5.6: a potion bottle is a rare find. Walking over one adds a potion to her book:
## a vial with three sticker spaces under it, and one more bottle in the HUD. She
## starts with one bottle and the book holds four. A bottle usually comes from an
## achievement, so this one is placed on the path as a reward to pick up.

static func make(parent: Node, pos: Vector3) -> PotionBottle:
	var bottle := PotionBottle.new()
	parent.add_child(bottle)
	bottle.global_position = pos
	return bottle


func _ready() -> void:
	add_to_group("potion_bottle")
	super._ready()


func _build_visual() -> void:
	# A glass bottle with a cork and a label, so it reads as more than a sticker.
	Grey.mesh_cylinder(self, Vector3(0, -0.06, 0), 0.16, 0.3, Color(0.72, 0.86, 0.92))
	Grey.mesh_cylinder(self, Vector3(0, 0.13, 0), 0.06, 0.14, Color(0.82, 0.92, 0.96))
	Grey.mesh_cylinder(self, Vector3(0, 0.22, 0), 0.07, 0.06, Color(0.55, 0.4, 0.26))
	Grey.label(self, "POTION", Vector3(0, 0.44, 0), 22, Color(1.0, 0.96, 0.82))


func _grant() -> String:
	if GameState.add_potion():
		return "Found a potion bottle — potion %d of %d" % [GameState.potions, GameState.MAX_POTIONS]
	return "A spare potion bottle — all %d pages are full" % GameState.MAX_POTIONS


func _sound_kind() -> String:
	return "potion"


func _flash_colour() -> Color:
	return Color(0.82, 0.9, 0.98)
