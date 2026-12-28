class_name Dialog extends CanvasLayer
## Lines of story, with the game paused so the player can read them.
##
## The box sits low on the screen and is big: 34 px text on a dark panel, with the
## speaker's name on a tab above it. The tree is paused while a line is up, so a goblin
## cannot hit her while she reads. Esc, Space or a click moves on to the next line.
##
## It is drawn on layer 10, above the sticker book, so a line can come up with the book
## open. A book that was paused before the line is still paused after it.

signal finished

const W := 1600.0
const H := 900.0
const BOX := Rect2(200.0, 580.0, 1200.0, 250.0)
const FONT_SIZE := 34
const NAME_SIZE := 24
const SMALL := 17
const FADE := 0.14
const PAD := 38.0

var _speaker := ""
var _lines: Array[String] = []
var _index := 0
var _open := false
var _was_paused := false
var _age := 0.0
var _canvas: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	add_to_group("dialog")
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.visible = false
	add_child(_canvas)
	_canvas.draw.connect(_on_draw)


static func any_open(tree: SceneTree) -> bool:
	## True while a dialog is on the screen, so every other screen leaves the key alone.
	var node := tree.get_first_node_in_group("dialog")
	return node != null and node.has_method("is_open") and node.is_open()


func is_open() -> bool:
	return _open


func line_count() -> int:
	return _lines.size()


func current_line() -> String:
	if not _open or _lines.is_empty() or _index >= _lines.size():
		return ""
	return _lines[_index]


func say(speaker: String, lines: Array) -> void:
	## Put these lines up, one at a time. A line already on the screen is replaced.
	if lines.is_empty():
		return
	_speaker = speaker
	_lines.clear()
	for line in lines:
		_lines.append(str(line))
	_index = 0
	if not _open:
		_was_paused = get_tree().paused
		_open = true
		get_tree().paused = true
	DestructionManager.dialog_tick()
	_canvas.visible = true
	_age = 0.0
	_canvas.queue_redraw()


func say_line(speaker: String, line: String) -> void:
	say(speaker, [line])


func advance() -> void:
	if not _open:
		return
	_index += 1
	_age = 0.0
	DestructionManager.dialog_tick()
	if _index >= _lines.size():
		close()
		return
	_canvas.queue_redraw()


func close() -> void:
	if not _open:
		return
	_open = false
	_canvas.visible = false
	get_tree().paused = _was_paused
	_was_paused = false
	finished.emit()


func _process(delta: float) -> void:
	if not _open:
		return
	_age = minf(_age + delta, 1.0)
	_canvas.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _open:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	# Esc or Space reads the line. While a line is up it belongs to the dialog, not to the book.
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or click:
		advance()
		get_viewport().set_input_as_handled()


func _font() -> Font:
	return ThemeDB.fallback_font


func _on_draw() -> void:
	if _lines.is_empty():
		return
	var alpha := clampf(_age / FADE, 0.0, 1.0)
	var box := BOX
	# a soft shadow, so the box reads off a bright floor
	_canvas.draw_rect(Rect2(box.position + Vector2(8.0, 10.0), box.size),
		Color(0.02, 0.02, 0.04, 0.45 * alpha), true)
	_canvas.draw_rect(box, Color(0.07, 0.06, 0.10, 0.95 * alpha), true)
	_canvas.draw_rect(box, Color(0.98, 0.82, 0.45, 0.85 * alpha), false, 3.0)

	# the speaker's name on a tab above the box
	if not _speaker.is_empty():
		var width := maxf(240.0, _font().get_string_size(_speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + 48.0)
		var tab := Rect2(box.position + Vector2(PAD, -30.0), Vector2(width, 44.0))
		_canvas.draw_rect(tab, Color(0.98, 0.82, 0.45, 0.95 * alpha), true)
		_canvas.draw_string(_font(), tab.position + Vector2(24.0, 31.0), _speaker,
			HORIZONTAL_ALIGNMENT_LEFT, width - 48.0, NAME_SIZE, Color(0.16, 0.11, 0.14, alpha))

	_canvas.draw_multiline_string(_font(), box.position + Vector2(PAD, 70.0), _lines[_index],
		HORIZONTAL_ALIGNMENT_LEFT, box.size.x - PAD * 2.0, FONT_SIZE, 4,
		Color(1.0, 0.97, 0.90, alpha))

	# how to go on, and which line this is
	_canvas.draw_string(_font(), 		Vector2(box.end.x - PAD - 130.0, box.end.y - 22.0), "Esc/Space ▸",
		HORIZONTAL_ALIGNMENT_RIGHT, 130.0, SMALL, Color(0.98, 0.86, 0.55, alpha))
	if _lines.size() > 1:
		_canvas.draw_string(_font(), Vector2(box.position.x + PAD, box.end.y - 22.0),
			"%d of %d" % [_index + 1, _lines.size()],
			HORIZONTAL_ALIGNMENT_LEFT, 200.0, SMALL, Color(0.7, 0.68, 0.75, alpha))
