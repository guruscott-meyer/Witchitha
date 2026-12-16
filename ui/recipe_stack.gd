class_name RecipeStack extends Control
## The three sticker spaces under one potion vial. The slots are fixed:
## glitter on top, then carrier, then twist. A sticker always falls into its own slot,
## so the stack looks the same no matter which order the stickers arrive in.

signal picked(index: int)
signal sticker_dropped(stack: RecipeStack, sticker: SpellSticker)

## The stickers are one inch square, so the three sit in a pile that overlaps a little.
const SLOT_SIZE := Vector2(96.0, 96.0)
const SLOT_STEP := 56.0
const STACK_SIZE := Vector2(208.0, 208.0)
## Each sticker in the pile sits at a slight angle, the way a real one would.
const SLOT_TILT := [-2.5, 2.0, -1.0]
const SLOT_DRIFT := [-8.0, 8.0, 0.0]

var index := 0
var selected := false

var _slots: Array[SpellSticker] = [null, null, null]


func _ready() -> void:
	size = STACK_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func slot_position(slot: int) -> Vector2:
	var x: float = (STACK_SIZE.x - SLOT_SIZE.x) * 0.5 + SLOT_DRIFT[clampi(slot, 0, 2)]
	return Vector2(x, float(slot) * SLOT_STEP)


func slot_sticker(slot: int) -> SpellSticker:
	if slot < 0 or slot >= _slots.size():
		return null
	return _slots[slot]


func count() -> int:
	var total := 0
	for sticker in _slots:
		if sticker != null:
			total += 1
	return total


func recipe() -> Vector3i:
	var parts := Vector3i(-1, -1, -1)
	for slot in 3:
		if _slots[slot] != null:
			parts[slot] = _slots[slot].value
	return parts


func attach(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	var slot: int = sticker.kind
	var parent := sticker.get_parent()
	if parent != null and parent != self:
		parent.remove_child(sticker)
	if sticker.get_parent() != self:
		add_child(sticker)
	_slots[slot] = sticker
	sticker.in_box = false
	sticker.scale = Vector2.ONE
	sticker.rotation = deg_to_rad(SLOT_TILT[clampi(slot, 0, 2)])
	var target := slot_position(slot)
	sticker.position = target + Vector2(0.0, -12.0)
	var tween := create_tween()
	tween.tween_property(sticker, "position", target, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


func take(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	if sticker.kind >= 0 and sticker.kind < _slots.size() and _slots[sticker.kind] == sticker:
		_slots[sticker.kind] = null
	queue_redraw()


func clear_all() -> void:
	for sticker in _slots:
		if sticker != null:
			remove_child(sticker)
	_slots = [null, null, null]
	queue_redraw()


func _draw() -> void:
	for slot in 3:
		if _slots[slot] == null:
			# An empty space in the pile: no words, just a pencilled outline the
			# sticker drops into.
			var rect := Rect2(slot_position(slot), SLOT_SIZE)
			BookStyle.wobble_rect(self, rect.grow(-5.0), Color(0.55, 0.45, 0.45, 0.4), 2.0,
				60 + slot * 11, 12.0, 1.2)
	if selected:
		BookStyle.wobble_rect(self, Rect2(Vector2(3.0, 3.0), STACK_SIZE - Vector2(6.0, 6.0)),
			Color(0.85, 0.35, 0.45, 0.75), 2.5, 77, 16.0, 1.5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			picked.emit(index)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var dict: Dictionary = data
	return dict.get("sticker") is SpellSticker


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var dict: Dictionary = data
	var sticker: SpellSticker = dict.get("sticker")
	if sticker != null:
		sticker_dropped.emit(self, sticker)
