class_name HeartContainer extends Pickup
## The rare prize: a heart container sticker. It goes into her book and gives her one
## more heart for the rest of the run. The middle is a hole cut in the exact shape of a
## heart sticker, and what is stuck in the hole is the heal that comes with it:
## 0 empty, 1 a torn piece, 2 a whole heart.

const SCENE := preload("res://scenes/props/heart_container.tscn")
const RED := Color(0.93, 0.16, 0.24)

var contents := 0
var _scene_root: Node3D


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
	# The card and the heart-shaped hole live in scenes/props/heart_container.tscn. The
	# fill shows what is stuck in the hole: nothing, one torn piece, or a whole heart.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)
	var fill := _scene_root.get_node("Visual/Fill") as Node3D
	if contents == 0:
		fill.visible = false
	elif contents == 1:
		(fill.get_node("LobeRight") as Node3D).visible = false
		(fill.get_node("Point") as Node3D).position.x = 0.03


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
