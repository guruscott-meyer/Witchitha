class_name HeartContainer extends Pickup
## The rare prize: a heart container sticker. It goes into her book and gives her one
## more heart for the rest of the run. The middle is a hole cut in the exact shape of a
## heart sticker, and what is stuck in the hole is the heal that comes with it:
## 0 empty, 1 a torn piece, 2 a whole heart.

const CARD := Color(0.97, 0.92, 0.8)
const HOLE := Color(0.24, 0.16, 0.18)
const RED := Color(0.93, 0.16, 0.24)

var contents := 0


static func make(parent: Node, pos: Vector3, p_contents: int = 0) -> HeartContainer:
	var card := HeartContainer.new()
	card.contents = clampi(p_contents, 0, 2)
	parent.add_child(card)
	card.global_position = pos
	return card


func _ready() -> void:
	add_to_group("heart_container")
	super._ready()


func _build_visual() -> void:
	# The card, the heart-shaped hole cut in it, then whatever is stuck in the hole.
	Grey.mesh_box(self, Vector3.ZERO, Vector3(0.46, 0.46, 0.035), CARD)
	Grey.mesh_sphere(self, Vector3(-0.07, 0.06, 0.03), 0.07, HOLE)
	Grey.mesh_sphere(self, Vector3(0.07, 0.06, 0.03), 0.07, HOLE)
	Grey.mesh_box(self, Vector3(0.0, -0.03, 0.03), Vector3(0.16, 0.16, 0.02), HOLE, Vector3(0, 0, 0.785))
	if contents > 0:
		Grey.mesh_sphere(self, Vector3(-0.05, 0.06, 0.05), 0.06, RED)
		if contents == 2:
			Grey.mesh_sphere(self, Vector3(0.05, 0.06, 0.05), 0.06, RED)
		Grey.mesh_box(self, Vector3(0.03 if contents == 1 else 0.0, -0.02, 0.05),
			Vector3(0.12, 0.12, 0.015), RED, Vector3(0, 0, 0.785))
	Grey.label(self, "heart container", Vector3(0, 0.34, 0.0), 16, Color(0.35, 0.2, 0.22))


func _grant() -> String:
	# 0, 1 or 2 in the card is 0, 2 or 4 pieces of a 20-point heart.
	GameState.add_heart_container(contents * 2)
	var inside := "empty"
	if contents == 2:
		inside = "a whole heart inside"
	elif contents == 1:
		inside = "a torn heart piece inside"
	return "Heart container — one more heart. It holds %s." % inside


func _sound_kind() -> String:
	return "big_heart"


func _flash_colour() -> Color:
	return RED
