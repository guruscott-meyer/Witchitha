class_name Shoebox extends Control
## The cardboard box under the potions. Every loose sticker copy sits here in a
## random pile, duplicates included. The stickers use a jittered grid, so they touch
## and overlap a little but never hide each other.

signal sticker_dropped(sticker: SpellSticker)

## Sixteen stickers across and three rows deep, so a box full of duplicates fills the
## width under the potions.
const COLS := 16
const ROWS := 3
const PAD := Vector2(24.0, 40.0)
const PAD_BOTTOM := 10.0

var _stickers: Array[SpellSticker] = []
var _cells: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()


func place(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	var parent := sticker.get_parent()
	if parent != null and parent != self:
		parent.remove_child(sticker)
	if sticker.get_parent() != self:
		add_child(sticker)
	sticker.in_box = true
	sticker.scale = Vector2.ONE
	var cell := _take_cell()
	_cells[sticker] = cell
	if not _stickers.has(sticker):
		_stickers.append(sticker)
	sticker.position = _cell_spot(cell)
	sticker.rotation = deg_to_rad(_rng.randf_range(-8.0, 8.0))
	queue_redraw()


func release(sticker: SpellSticker) -> void:
	_cells.erase(sticker)
	_stickers.erase(sticker)


func stickers() -> Array[SpellSticker]:
	return _stickers.duplicate()


func _take_cell() -> int:
	var used: Array[int] = []
	for value in _cells.values():
		used.append(int(value))
	var free: Array[int] = []
	var total := COLS * ROWS
	for i in total:
		if not used.has(i):
			free.append(i)
	if free.is_empty():
		return _rng.randi_range(0, total - 1)
	return free[_rng.randi_range(0, free.size() - 1)]


func _inner_rect() -> Rect2:
	return Rect2(PAD, size - PAD - Vector2(PAD.x, PAD_BOTTOM))


func _cell_spot(cell: int) -> Vector2:
	var inner := _inner_rect()
	var cell_size := Vector2(inner.size.x / float(COLS), inner.size.y / float(ROWS))
	var col := cell % COLS
	var row := cell / COLS
	var centre := inner.position + Vector2(
		(float(col) + 0.5) * cell_size.x, (float(row) + 0.5) * cell_size.y)
	var jitter := Vector2(_rng.randf_range(-10.0, 10.0), _rng.randf_range(-5.0, 5.0))
	return centre - SpellSticker.STICKER_SIZE * 0.5 + jitter


func _draw() -> void:
	var body := Rect2(Vector2.ZERO, size)
	# the cardboard box, drawn by hand: a back flap, a dark inside and a front lip
	BookStyle.fill_rect(self, body, Color(0.72, 0.55, 0.35), 6.0, 301)
	BookStyle.fill_rect(self, Rect2(Vector2.ZERO, Vector2(size.x, 26.0)), Color(0.64, 0.47, 0.29), 4.0, 302)
	var inner := Rect2(Vector2(16.0, 26.0), size - Vector2(32.0, 50.0))
	BookStyle.fill_rect(self, inner, Color(0.45, 0.33, 0.2), 4.0, 303)
	BookStyle.fill_rect(self, Rect2(inner.position + Vector2(0.0, 4.0), inner.size),
		Color(0.38, 0.27, 0.16), 4.0, 304)
	BookStyle.fill_rect(self, Rect2(Vector2(0.0, size.y - 24.0), Vector2(size.x, 24.0)),
		Color(0.8, 0.63, 0.42), 4.0, 305)
	BookStyle.wobble_line(self, Vector2(0.0, 26.0), Vector2(size.x, 26.0),
		Color(0.48, 0.34, 0.2), 2.0, 306)
	BookStyle.wobble_line(self, Vector2(0.0, size.y - 24.0), Vector2(size.x, size.y - 24.0),
		Color(0.55, 0.4, 0.25), 2.0, 307)
	BookStyle.wobble_line(self, Vector2(14.0, 26.0), Vector2(14.0, size.y - 24.0),
		Color(0.55, 0.4, 0.25), 2.0, 308)
	BookStyle.wobble_line(self, Vector2(size.x - 14.0, 26.0), Vector2(size.x - 14.0, size.y - 24.0),
		Color(0.55, 0.4, 0.25), 2.0, 309)
	BookStyle.wobble_rect(self, body.grow(-2.0), Color(0.42, 0.29, 0.17, 0.8), 3.0, 312, 6.0)
	var font := BookStyle.font()
	draw_string(font, Vector2(30.0, 20.0), "the shoebox",
		HORIZONTAL_ALIGNMENT_LEFT, size.x - 60.0, 18, Color(0.28, 0.19, 0.11))
	draw_string(font, Vector2(30.0, 19.0), "drag one out, or drop one back in",
		HORIZONTAL_ALIGNMENT_RIGHT, size.x - 60.0, 15, Color(0.34, 0.24, 0.14))


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var dict: Dictionary = data
	var sticker := dict.get("sticker") as SpellSticker
	return sticker != null and sticker.in_box


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var dict: Dictionary = data
	var sticker: SpellSticker = dict.get("sticker")
	if sticker != null:
		sticker_dropped.emit(sticker)
