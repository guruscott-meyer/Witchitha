class_name ShieldSlot extends Control
## One shield sticker in her book. It is a card with a shield-shaped hole, and the hole
## takes one colour glitter sticker: red, blue, yellow or green. That colour is one of
## her affinities. The sticker stuck in the shield never goes back to the shoebox.

signal sticker_dropped(slot: ShieldSlot, sticker: SpellSticker)

const CARD_SIZE := Vector2(58.0, 58.0)
## How much of the one-inch colour sticker shows inside the card.
const STICKER_SCALE := 0.42
const CARD := Color(0.93, 0.95, 0.99)
const CARD_EDGE := Color(0.46, 0.52, 0.7)
const HOLE := Color(0.24, 0.2, 0.28)
const SHIELD_EDGE := Color(0.62, 0.72, 0.92)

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
	sticker.scale = Vector2.ONE * STICKER_SCALE
	sticker.rotation = deg_to_rad(-2.0)
	sticker.position = (CARD_SIZE - SpellSticker.STICKER_SIZE * STICKER_SCALE) * 0.5
	# The card takes drops itself, so the small sticker inside never blocks them.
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
	# The shield-shaped hole the colour sticker drops into.
	var c := CARD_SIZE * 0.5
	var shield := PackedVector2Array([
		c + Vector2(-15.0, -16.0),
		c + Vector2(15.0, -16.0),
		c + Vector2(15.0, 1.0),
		c + Vector2(10.0, 11.0),
		c + Vector2(0.0, 18.0),
		c + Vector2(-10.0, 11.0),
		c + Vector2(-15.0, 1.0),
	])
	draw_colored_polygon(shield, HOLE)
	var outline := shield.duplicate()
	outline.append(shield[0])
	draw_polyline(outline, SHIELD_EDGE, 1.6, true)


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
