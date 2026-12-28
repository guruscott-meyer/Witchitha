class_name ReplaceStickerWindow extends Control
## The warning card that asks before a sticker covers another one on a potion page.
## It sits over the spellbook, dims the page and blocks clicks until she chooses.
## A "Don't ask again" checkbox turns the warning off for later drops. Esc or Space
## cancels, so the book stays open and the old sticker stays put.

signal confirmed
signal cancelled

const CARD_SIZE := Vector2(640.0, 292.0)
const TEXT_COLOUR := Color(0.3, 0.23, 0.26)
const TITLE_COLOUR := Color(0.72, 0.24, 0.36)
const RULE := Color(0.85, 0.35, 0.45)
const INK_DIM := Color(0.52, 0.46, 0.47)
const CARD_PAPER := Color(1.0, 0.98, 0.92)

## The question shown on the card, set before the card is added to the book.
var message := ""

var _card := Rect2()
var _label: Label
var _yes: Button
var _no: Button
var _dont_ask: CheckBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	theme = BookStyle.theme()

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.08, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_label = Label.new()
	_label.text = message
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", BookStyle.font())
	_label.add_theme_font_size_override("font_size", 26)
	_label.add_theme_color_override("font_color", TEXT_COLOUR)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	_dont_ask = CheckBox.new()
	_dont_ask.text = "Don't ask again"
	_dont_ask.focus_mode = Control.FOCUS_NONE
	_dont_ask.add_theme_font_override("font", BookStyle.font())
	_dont_ask.add_theme_font_size_override("font_size", 20)
	for colour_name in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		_dont_ask.add_theme_color_override(colour_name, TEXT_COLOUR)
	_dont_ask.add_theme_color_override("font_hover_color", TITLE_COLOUR)
	add_child(_dont_ask)

	_yes = _make_button("Replace sticker")
	_yes.pressed.connect(func(): confirmed.emit())
	add_child(_yes)
	_no = _make_button("Cancel")
	_no.pressed.connect(func(): cancelled.emit())
	add_child(_no)

	resized.connect(_layout)
	_layout.call_deferred()


func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", BookStyle.font())
	button.add_theme_font_size_override("font_size", 21)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.99, 0.97, 0.9)
		box.border_color = RULE if state != "normal" else INK_DIM
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", TEXT_COLOUR)
	button.add_theme_color_override("font_hover_color", TITLE_COLOUR)
	button.add_theme_color_override("font_pressed_color", TITLE_COLOUR)
	return button


func dont_ask_again() -> bool:
	return _dont_ask != null and _dont_ask.button_pressed


func set_dont_ask_again(value: bool) -> void:
	if _dont_ask != null:
		_dont_ask.button_pressed = value


func _layout() -> void:
	_card = Rect2((size - CARD_SIZE) * 0.5, CARD_SIZE)
	_label.position = Vector2(_card.position.x + 40.0, _card.position.y + 44.0)
	_label.size = Vector2(CARD_SIZE.x - 80.0, 96.0)
	_dont_ask.size = Vector2(280.0, 36.0)
	_dont_ask.position = Vector2(_card.get_center().x - _dont_ask.size.x * 0.5,
		_card.position.y + 144.0)
	var button_size := Vector2(230.0, 48.0)
	var gap := 26.0
	var y := _card.end.y - button_size.y - 28.0
	_no.position = Vector2(_card.get_center().x - button_size.x - gap * 0.5, y)
	_no.size = button_size
	_yes.position = Vector2(_card.get_center().x + gap * 0.5, y)
	_yes.size = button_size
	queue_redraw()


func _draw() -> void:
	if _card.size.x <= 0.0:
		return
	BookStyle.fill_rect(self, _card, CARD_PAPER, 18.0, 701, 1.4)
	BookStyle.wobble_rect(self, _card.grow(-4.0), RULE, 3.0, 703, 18.0, 1.4)
	BookStyle.wobble_rect(self, _card.grow(-12.0), Color(INK_DIM, 0.45), 1.4, 705, 14.0)
	draw_string(BookStyle.font(), Vector2(_card.position.x, _card.position.y + 34.0), "Hold on!",
		HORIZONTAL_ALIGNMENT_CENTER, _card.size.x, 30, TITLE_COLOUR)
