class_name AffinitySlot extends Control
## The affinity patch in the spellbook: one glitter sticker space beside the shoebox.
## A red, blue, yellow or green glitter sticker stuck here is her affinity, and the
## damage table reads it just as a monster's overalls read his.

signal sticker_dropped(slot: AffinitySlot, sticker: SpellSticker)

const SLOT_SIZE := Vector2(96.0, 96.0)

var _sticker: SpellSticker = null


func _ready() -> void:
	size = SLOT_SIZE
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
	sticker.scale = Vector2.ONE
	sticker.rotation = deg_to_rad(-2.0)
	sticker.position = Vector2.ZERO
	queue_redraw()


func take(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	if _sticker == sticker:
		_sticker = null
	queue_redraw()


func _draw() -> void:
	if _sticker == null:
		# An empty patch: a pencilled outline the sticker drops into.
		BookStyle.wobble_rect(self, Rect2(Vector2.ZERO, SLOT_SIZE).grow(-3.0),
			Color(0.55, 0.45, 0.45, 0.4), 2.0, 61, 14.0, 1.4)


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
