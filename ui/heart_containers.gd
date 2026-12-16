class_name HeartContainers extends Control
## The heart container stickers in her book, one card each. Every card has a hole cut in
## the exact shape of a heart sticker (the same curve the HUD draws), and the heart in
## the hole is her health in that heart: four pieces, 20 hit points. Pieces tear away
## as she takes damage, and a whole heart sticker fills one card again. A card is never
## dragged into a potion: a container is not a spell part, it is one heart.

const CARD_SIZE := Vector2(58.0, 58.0)
const CARD_GAP := 10.0
const CARD_FIRST_X := 250.0
const CARD := Color(0.97, 0.92, 0.8)
const CARD_EDGE := Color(0.74, 0.57, 0.37)
const HOLE := Color(0.24, 0.16, 0.18)
const RED := Color(0.93, 0.16, 0.24)
const TORN := Color(0.42, 0.24, 0.26)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A container can be picked up while the book is open on Tab slow motion.
	GameState.vitals_changed.connect(_on_vitals_changed)


func _on_vitals_changed(_current: float, _maximum: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := BookStyle.font()
	draw_string(font, Vector2(0.0, 24.0), "HEART CONTAINERS", HORIZONTAL_ALIGNMENT_LEFT,
		220.0, 14, Color(0.45, 0.28, 0.3))
	draw_string(font, Vector2(0.0, 44.0), "one heart each, %d HP" % int(GameState.HP_PER_HEART),
		HORIZONTAL_ALIGNMENT_LEFT, 220.0, 12, Color(0.55, 0.44, 0.45))
	if GameState.max_hearts <= 0:
		draw_string(font, Vector2(CARD_FIRST_X, 38.0), "none yet — one is hidden in a big prize",
			HORIZONTAL_ALIGNMENT_LEFT, 500.0, 14, Color(0.58, 0.5, 0.47))
		return
	var x := CARD_FIRST_X
	for i in GameState.max_hearts:
		var card := Rect2(Vector2(x, 0.0), CARD_SIZE)
		BookStyle.fill_rect(self, card, CARD, 6.0, 200 + i)
		BookStyle.wobble_rect(self, card, CARD_EDGE, 2.0, 210 + i, 6.0)
		var centre := card.get_center()
		# the hole, then the pieces of this heart she still has
		draw_colored_polygon(HeartShape.points(centre, 40.0), HOLE)
		HeartShape.pieces(self, centre, 34.0, GameState.pieces_in_heart(i), RED, TORN)
		x += CARD_SIZE.x + CARD_GAP
