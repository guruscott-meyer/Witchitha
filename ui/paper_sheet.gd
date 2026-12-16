class_name PaperSheet extends Control
## One rough sheet of paper: grain, a few old stains and a hand-pulled edge. It is the
## background of every page of the sticker book.

const SHADOW := Color(0.16, 0.11, 0.13, 0.32)
const STAIN := Color(0.72, 0.6, 0.42, 0.07)
const EDGE := Color(0.62, 0.45, 0.42, 0.45)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var sheet := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(Vector2(7.0, 9.0), size), SHADOW, true)
	draw_texture_rect(BookStyle.paper(), sheet, true)
	draw_circle(Vector2(size.x * 0.16, size.y * 0.72), 34.0, STAIN)
	draw_circle(Vector2(size.x * 0.84, size.y * 0.24), 26.0, STAIN)
	draw_circle(Vector2(size.x * 0.6, size.y * 0.9), 18.0, STAIN)
	BookStyle.wobble_rect(self, sheet.grow(-5.0), EDGE, 2.5, 91, 12.0, 1.6)
	BookStyle.wobble_rect(self, sheet.grow(-10.0), Color(0.62, 0.45, 0.42, 0.2), 1.5, 93, 10.0, 1.4)
