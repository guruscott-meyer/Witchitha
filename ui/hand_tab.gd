class_name HandTab extends Control
## A page tab in the sticker book, written and ringed by hand instead of being a
## button shape.

signal picked

const SIZE := Vector2(118.0, 36.0)

var text := ""
var chosen := false

var _hover := false


func _ready() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _on_mouse_entered() -> void:
	_hover = true
	queue_redraw()


func _on_mouse_exited() -> void:
	_hover = false
	queue_redraw()


func _draw() -> void:
	var font := BookStyle.font()
	var ink := BookStyle.RULE if chosen or _hover else Color(0.48, 0.42, 0.44)
	if chosen:
		BookStyle.scribble_ring(self, size * 0.5, size * 0.5 - Vector2(2.0, 5.0),
			Color(0.85, 0.35, 0.45, 0.8), 2.0, 51)
	draw_string(font, Vector2(0.0, 26.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 23, ink)
	if chosen:
		BookStyle.wobble_line(self, Vector2(size.x * 0.24, size.y - 4.0),
			Vector2(size.x * 0.76, size.y - 5.0), Color(0.85, 0.35, 0.45, 0.75), 2.5, 52)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			picked.emit()
