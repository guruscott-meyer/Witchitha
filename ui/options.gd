class_name OptionsPage extends Control
## The second page of the sticker book: mouse sensitivity, inverted look, volume and
## reticle size. A change goes into Settings at once, and Settings writes
## user://settings.cfg when the mouse is let go or the book closes. Esc stays the only
## pause key: the book pauses the chapter, and this page is part of the book.

const ROW_TOP := 118.0
const ROW_HEIGHT := 92.0
const TRACK_X := 300.0
const TRACK_W := 320.0
const TRACK_OFFSET := 54.0
const TRACK_H := 8.0
const BOX := Vector2(28.0, 28.0)

const PAPER := Color(0.96, 0.93, 0.84)
const RULE := Color(0.85, 0.35, 0.45)
const INK := Color(0.2, 0.15, 0.25)
const INK_DIM := Color(0.48, 0.42, 0.44)
const TRACK := Color(0.78, 0.72, 0.66)

var _rows: Array[Dictionary] = []
var _dragging := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rows = [
		{"key": "sensitivity", "label": "Mouse sensitivity", "min": Settings.SENSITIVITY_MIN,
			"max": Settings.SENSITIVITY_MAX, "step": 0.05},
		{"key": "invert_y", "label": "Invert Y"},
		{"key": "volume", "label": "Volume (all sound)", "min": 0.0, "max": 1.0, "step": 0.05},
		{"key": "reticle_size", "label": "Reticle size", "min": Settings.RETICLE_MIN,
			"max": Settings.RETICLE_MAX, "step": 0.05},
	]


func refresh() -> void:
	queue_redraw()


## ------------------------------------------------------------------ drawing

func _draw() -> void:
	var font := BookStyle.font()
	draw_string(font, Vector2(36.0, 50.0), "options", HORIZONTAL_ALIGNMENT_LEFT, -1, 34,
		Color(0.72, 0.24, 0.36))
	draw_string(font, Vector2(36.0, 80.0),
		"changes save as you make them · close the book with Esc or Space to go back to the chapter",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK_DIM)
	for i in _rows.size():
		_draw_row(i, font)
	draw_string(font, Vector2(36.0, size.y - 40.0),
		"the stickers are on the other page of this book",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK_DIM)


func _draw_row(index: int, font: Font) -> void:
	var row: Dictionary = _rows[index]
	var top := ROW_TOP + float(index) * ROW_HEIGHT
	draw_line(Vector2(36.0, top + ROW_HEIGHT - 16.0),
		Vector2(size.x - 36.0, top + ROW_HEIGHT - 16.0), Color(0.82, 0.77, 0.7, 0.7), 1.0)
	draw_string(font, Vector2(40.0, top + 38.0), String(row.label),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
	if not row.has("min"):
		var box := _box_rect(index)
		var on: bool = Settings.invert_y
		draw_rect(Rect2(box.position, box.size), PAPER, true)
		draw_rect(Rect2(box.position, box.size), INK_DIM if not on else RULE, false, 2.0)
		if on:
			draw_line(box.position + Vector2(6.0, 14.0), box.position + Vector2(12.0, 21.0), RULE, 3.0)
			draw_line(box.position + Vector2(12.0, 21.0), box.position + Vector2(22.0, 7.0), RULE, 3.0)
		return
	var track := _track_rect(index)
	var track_at := track.position
	draw_rect(Rect2(track_at, track.size), TRACK, true)
	var value: float = _value_of(index)
	var t := clampf((value - float(row.min)) / (float(row.max) - float(row.min)), 0.0, 1.0)
	draw_rect(Rect2(track_at, Vector2(track.size.x * t, track.size.y)), RULE, true)
	draw_circle(track_at + Vector2(track.size.x * t, track.size.y * 0.5), 9.0, PAPER)
	draw_circle(track_at + Vector2(track.size.x * t, track.size.y * 0.5), 6.0, RULE)
	draw_string(font, Vector2(size.x - 150.0, top + 44.0), _value_text(index),
		HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 20, INK)


func _value_of(index: int) -> float:
	match _rows[index].key:
		"sensitivity":
			return Settings.sensitivity
		"volume":
			return Settings.volume
		_:
			return Settings.reticle_size


func _value_text(index: int) -> String:
	match _rows[index].key:
		"sensitivity":
			return "%.2f×" % Settings.sensitivity
		"volume":
			return "%d%%" % int(roundf(Settings.volume * 100.0))
		_:
			return "%.2f×" % Settings.reticle_size


## ------------------------------------------------------------------ rows and clicks

func _row_rect(index: int) -> Rect2:
	return Rect2(36.0, ROW_TOP + float(index) * ROW_HEIGHT, size.x - 72.0, ROW_HEIGHT - 10.0)


func _track_rect(index: int) -> Rect2:
	return Rect2(TRACK_X, ROW_TOP + float(index) * ROW_HEIGHT + TRACK_OFFSET, TRACK_W, TRACK_H)


func _box_rect(index: int) -> Rect2:
	return Rect2(TRACK_X, ROW_TOP + float(index) * ROW_HEIGHT + 26.0, BOX.x, BOX.y)


func _row_at(local: Vector2) -> int:
	for i in _rows.size():
		if _row_rect(i).has_point(local):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var local: Vector2 = event.position
			var index := _row_at(local)
			if index < 0:
				return
			if _rows[index].has("min"):
				_dragging = index
				_set_row(index, local)
			elif local.x >= TRACK_X - 20.0:
				Settings.set_invert_y(not Settings.invert_y)
				queue_redraw()
		else:
			_dragging = -1
			Settings.save_settings()
	elif event is InputEventMouseMotion and _dragging >= 0:
		_set_row(_dragging, event.position)


func _set_row(index: int, local: Vector2) -> void:
	var row: Dictionary = _rows[index]
	if not row.has("min"):
		return
	var track := _track_rect(index)
	var t := clampf((local.x - track.position.x) / track.size.x, 0.0, 1.0)
	var value: float = snappedf(lerpf(row.min, row.max, t), row.step)
	match row.key:
		"sensitivity":
			Settings.set_sensitivity(value)
		"volume":
			Settings.set_volume(value)
		"reticle_size":
			Settings.set_reticle_size(value)
	queue_redraw()
