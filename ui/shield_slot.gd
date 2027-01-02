class_name ShieldSlot extends Control
## One shield sticker in her book. It is a card with a shield-shaped hole, and the hole
## takes one colour glitter sticker: red, blue, yellow or green. That colour is one of
## her affinities. The sticker stuck in the shield never goes back to the shoebox.
## The picture of the colour sticker fills the whole shield, edge to edge, so no card
## shows through it.

signal sticker_dropped(slot: ShieldSlot, sticker: SpellSticker)

const CARD_SIZE := Vector2(58.0, 58.0)
const CARD := Color(0.93, 0.95, 0.99)
const CARD_EDGE := Color(0.46, 0.52, 0.7)
const HOLE := Color(0.24, 0.2, 0.28)
const SHIELD_EDGE := Color(0.62, 0.72, 0.92)
## The shield shape around the card's centre, in card pixels. It fills most of the card,
## as the heart does in a heart container card.
const SHIELD_POINTS := [
	Vector2(-20.0, -22.0),
	Vector2(20.0, -22.0),
	Vector2(20.0, -1.0),
	Vector2(13.0, 13.0),
	Vector2(0.0, 22.0),
	Vector2(-13.0, 13.0),
	Vector2(-20.0, -1.0),
]
## The side of the square of the picture that covers the shield: its height, the longer
## side, so the picture fills the shield without squashing.
const SHIELD_SPAN := 44.0

var index := 0
var _sticker: SpellSticker = null


func _ready() -> void:
	size = CARD_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func slot_sticker() -> SpellSticker:
	return _sticker


func attach(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	var parent := sticker.get_parent()
	if parent != null and parent != self:
		parent.remove_child(sticker)
	if sticker.get_parent() != self:
		add_child(sticker)
	_sticker = sticker
	sticker.in_box = false
	# The card draws the colour itself, edge to edge inside the shield. The sticker
	# stays here as the record of what is stuck in the shield, hidden from the screen.
	sticker.visible = false
	# The card takes drops itself, so the sticker inside never blocks them.
	sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func take(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	if _sticker == sticker:
		_sticker = null
	queue_redraw()


func _draw() -> void:
	var card := Rect2(Vector2.ZERO, CARD_SIZE)
	BookStyle.fill_rect(self, card, CARD, 6.0, 400 + index)
	BookStyle.wobble_rect(self, card, CARD_EDGE, 2.0, 410 + index, 6.0)
	# The shield-shaped hole the colour sticker drops into, or the colour filling it.
	var c := CARD_SIZE * 0.5
	var shield := _shield_points(c)
	if _sticker != null:
		_fill_shield(shield, c)
	else:
		draw_colored_polygon(shield, HOLE)
	var outline := shield.duplicate()
	outline.append(shield[0])
	draw_polyline(outline, SHIELD_EDGE, 1.6, true)


func _shield_points(c: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in SHIELD_POINTS:
		var offset: Vector2 = p
		points.append(c + offset)
	return points


func _fill_shield(shield: PackedVector2Array, c: Vector2) -> void:
	## Draws the colour sticker's picture over the whole shield, cut to its shape. A
	## sticker with no picture shows its own flat colour instead.
	if _sticker.texture == null:
		draw_colored_polygon(shield, _sticker.tint)
		return
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	for p in shield:
		colours.append(Color.WHITE)
		uvs.append(Vector2((p.x - c.x) / SHIELD_SPAN + 0.5, (p.y - c.y) / SHIELD_SPAN + 0.5))
	draw_polygon(shield, colours, uvs, _sticker.texture)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var dict: Dictionary = data
	var dragged := dict.get("sticker") as SpellSticker
	return dragged != null and dragged != _sticker


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var dict: Dictionary = data
	var sticker: SpellSticker = dict.get("sticker")
	if sticker != null:
		sticker_dropped.emit(self, sticker)
