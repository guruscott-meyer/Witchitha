class_name HeartSticker extends Pickup
## A bright red heart sticker on the floor. A heart is 20 hit points cut into four
## pieces, so a torn piece gives 5 points back and a whole sticker fills one heart.
## Both are cut from the same shape, so a piece really reads as part of a heart. They
## come out of broken props, and they are never used for a spell: a heart is a heart.

const RED := Color(0.93, 0.16, 0.24)

var pieces := GameState.HEART_PIECES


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
	# Two round lobes and a diamond point. A torn piece keeps one lobe, so the bite is
	# visible from a few metres away.
	var whole := is_whole()
	var lobe := 0.095 if whole else 0.075
	Grey.mesh_sphere(self, Vector3(-0.06, 0.03, 0.0), lobe, RED)
	if pieces >= 2:
		Grey.mesh_sphere(self, Vector3(0.06, 0.03, 0.0), lobe, RED)
	Grey.mesh_box(self, Vector3(0.0 if pieces >= 2 else 0.05, -0.06, 0.0),
		Vector3(0.19, 0.19, 0.03), RED, Vector3(0, 0, 0.785))
	Grey.label(self, "HP" if whole else "%d/%d" % [pieces, GameState.HEART_PIECES], Vector3(0, 0.34, 0.0), 18, Color(1.0, 0.86, 0.86))
	if not whole:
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
