class_name PotionVial extends Control
## The hand-drawn phial above each potion stack. It fills with the glitter colour
## stuck in the stack under it, and writes how much of that colour is left in the jars.

signal clicked(index: int)

const VIAL_SIZE := Vector2(74.0, 92.0)

var index := 0
var tint := Color(0.76, 0.78, 0.82)
var filled := false
var selected := false
## How much glitter of this colour is left, or -1 when no colour is chosen.
var amount := -1


func _ready() -> void:
	size = VIAL_SIZE
	pivot_offset = VIAL_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func set_recipe(recipe: Vector3i, is_selected: bool) -> void:
	filled = recipe.x >= 0
	tint = SpellSpec.glitter_colour(recipe.x) if filled else Color(0.76, 0.78, 0.82)
	selected = is_selected
	queue_redraw()


func set_amount(value: int) -> void:
	amount = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			clicked.emit(index)


func _draw() -> void:
	var cx := VIAL_SIZE.x * 0.5
	var stroke := 40 + index * 17
	# a soft colour halo and a pencil ring mark the chosen potion
	if selected:
		draw_circle(Vector2(cx, 52.0), 38.0, Color(tint.r, tint.g, tint.b, 0.16))
		BookStyle.scribble_ring(self, Vector2(cx, 50.0), Vector2(33.0, 40.0),
			Color(tint.r, tint.g, tint.b, 0.55), 2.5, stroke)
	# the cork
	BookStyle.fill_rect(self, Rect2(cx - 11.0, 3.0, 22.0, 10.0), Color(0.62, 0.45, 0.28), 3.0, stroke + 1)
	# the neck and the round belly, one glass phial
	BookStyle.fill_rect(self, Rect2(cx - 9.0, 11.0, 18.0, 18.0), Color(0.86, 0.91, 0.94, 0.6), 2.0, stroke + 2)
	var body := Rect2(cx - 26.0, 24.0, 52.0, 64.0)
	BookStyle.fill_rect(self, body, Color(0.88, 0.93, 0.95, 0.5), 20.0, stroke + 3)
	if filled:
		# the glitter in the belly, up to a wobbly surface line
		var liquid := Rect2(cx - 22.0, 44.0, 44.0, 40.0)
		BookStyle.fill_rect(self, liquid, Color(tint.r, tint.g, tint.b, 0.86), 16.0, stroke + 4)
		BookStyle.wobble_line(self, Vector2(cx - 20.0, 45.0), Vector2(cx + 20.0, 44.0),
			Color(tint.r, tint.g, tint.b, 0.95), 2.5, stroke + 5)
		for s in 3:
			_star(Vector2(cx - 12.0 + float(s) * 12.0, 60.0 + float(s % 2) * 12.0), 4.2,
				Color(1.0, 1.0, 1.0, 0.8))
	var ink := tint.darkened(0.45) if filled else Color(0.55, 0.52, 0.54, 0.8)
	BookStyle.wobble_rect(self, Rect2(cx - 11.0, 3.0, 22.0, 10.0), Color(0.38, 0.26, 0.16), 2.0, stroke + 1, 3.0)
	BookStyle.wobble_rect(self, Rect2(cx - 9.0, 11.0, 18.0, 18.0), Color(0.5, 0.55, 0.6, 0.6), 1.5, stroke + 2, 2.0)
	BookStyle.wobble_rect(self, body, ink, 2.5, stroke + 3, 20.0)
	# a hand-drawn shine down the left side of the glass
	BookStyle.wobble_line(self, Vector2(cx - 17.0, 38.0), Vector2(cx - 17.0, 74.0),
		Color(1.0, 1.0, 1.0, 0.5), 3.0, stroke + 6, 1.0)
	if amount >= 0:
		var at := Vector2(cx - 24.0, 79.0)
		var text := str(amount)
		var font := BookStyle.font()
		# a paper outline keeps the number legible on every colour
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 26, 5,
			Color(1.0, 0.98, 0.92, 0.9))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 48.0, 26,
			Color(0.22, 0.16, 0.2) if filled else Color(0.42, 0.38, 0.4))
		_star(Vector2(cx + 16.0, 64.0), 5.0,
			Color(1.0, 0.92, 0.7, 0.9) if filled else Color(0.6, 0.55, 0.5))


func _star(at: Vector2, radius: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0 - PI * 0.5
		var r := radius if i % 2 == 0 else radius * 0.38
		pts.append(at + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, colour)
