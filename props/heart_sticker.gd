class_name HeartSticker extends Pickup
## A bright red heart sticker on the floor. A heart is 20 hit points cut into four
## pieces, so a torn piece gives 5 points back and a whole sticker fills one heart.
## Both are cut from the same shape, so a piece really reads as part of a heart. They
## come out of broken props, and they are never used for a spell: a heart is a heart.

const SCENE := preload("res://scenes/props/heart_sticker.tscn")
const RED := Color(0.93, 0.16, 0.24)
## A torn piece has smaller lobes than the whole sticker in the scene.
const LOBE_TORN := 0.075

var pieces := GameState.HEART_PIECES
var _scene_root: Node3D


static func make(parent: Node, pos: Vector3, p_pieces: int = GameState.HEART_PIECES) -> HeartSticker:
	var sticker := HeartSticker.new()
	sticker.pieces = clampi(p_pieces, 1, GameState.HEART_PIECES)
	parent.add_child(sticker)
	sticker.global_position = pos
	return sticker


func _ready() -> void:
	add_to_group("heart_sticker")
	super._ready()


func is_whole() -> bool:
	return pieces >= GameState.HEART_PIECES


func _build_visual() -> void:
	# Two round lobes and a diamond point, from scenes/props/heart_sticker.tscn. A torn
	# piece keeps one lobe and a smaller one, so the bite is visible from a few metres away.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)
	if is_whole():
		return
	var visual := _scene_root.get_node("Visual") as Node3D
	var left := visual.get_node("LobeLeft") as MeshInstance3D
	var right := visual.get_node("LobeRight") as MeshInstance3D
	var point := visual.get_node("Point") as MeshInstance3D
	var shrink := LOBE_TORN / (left.mesh as SphereMesh).radius
	left.scale = Vector3.ONE * shrink
	right.scale = Vector3.ONE * shrink
	right.visible = pieces >= 2
	point.position.x = 0.0 if pieces >= 2 else 0.05
	(visual.get_node("Label") as Label3D).text = "%d/%d" % [pieces, GameState.HEART_PIECES]
	rotation.z = 0.35


func _grant() -> String:
	var gained := GameState.heal(float(pieces) * GameState.PIECE_HP)
	if gained <= 0.0:
		if is_whole():
			return "A whole heart sticker. Her hearts are already full."
		return "A torn heart piece. Her hearts are already full."
	if is_whole():
		return "A whole heart sticker — one heart filled"
	return "A torn heart piece — %d hit points back" % int(gained)


func _sound_kind() -> String:
	return "heart"


func _flash_colour() -> Color:
	return RED
