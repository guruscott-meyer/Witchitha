class_name NewStickerNote extends Control
## The note that pops up when the book opens on a new sticker: a scribbled ring
## around the sticker she just found and a paper bubble that says "A new sticker!".

signal dismissed

const MESSAGE := "A new sticker!"
const LIFETIME := 4.5
const FADE := 0.6
const BUBBLE_SIZE := Vector2(236.0, 62.0)

## What the bubble says. A new potion bottle uses its own line.
var message := MESSAGE
var ring := Rect2()
var _bubble := Rect2()
var _tail := PackedVector2Array()
var _age := 0.0
var _above := true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 10


func aim(centre: Vector2, sticker_size: Vector2) -> void:
	## Ring the sticker, then put the bubble above it when there is room, or below
	## it when the sticker sits near the top of the page.
	ring = Rect2(centre - sticker_size * 0.5, sticker_size).grow(10.0)
	var bubble_size := BUBBLE_SIZE
	if message.length() > 14:
		bubble_size.x = 340.0
	var bubble_x := clampf(ring.get_center().x - bubble_size.x * 0.5, 16.0,
		maxf(16.0, size.x - bubble_size.x - 16.0))
	_above = ring.position.y > bubble_size.y + 26.0
	var bubble_y := ring.position.y - bubble_size.y - 16.0 if _above else ring.end.y + 16.0
	bubble_y = clampf(bubble_y, 8.0, maxf(8.0, size.y - bubble_size.y - 8.0))
	_bubble = Rect2(Vector2(bubble_x, bubble_y), bubble_size)
	var tip := ring.get_center()
	var base_x := clampf(tip.x, _bubble.position.x + 30.0, _bubble.end.x - 30.0)
	var base_y := _bubble.end.y if _above else _bubble.position.y
	_tail = PackedVector2Array([
		Vector2(base_x - 13.0, base_y),
		tip,
		Vector2(base_x + 13.0, base_y),
	])
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age > LIFETIME:
		modulate.a = clampf(1.0 - (_age - LIFETIME) / FADE, 0.0, 1.0)
		if modulate.a <= 0.01:
			dismissed.emit()
			queue_free()


func _draw() -> void:
	if ring.size == Vector2.ZERO:
		return
	# the ring, drawn twice around the sticker the way a child circles a find
	BookStyle.scribble_ring(self, ring.get_center(), ring.size * 0.5 + Vector2(3.0, 2.0),
		Color(0.9, 0.42, 0.3, 0.85), 3.0, 12)
	BookStyle.scribble_ring(self, ring.get_center() + Vector2(2.0, -1.0),
		ring.size * 0.5 + Vector2(6.0, 5.0), Color(0.9, 0.42, 0.3, 0.45), 2.0, 37)
	# the bubble, on paper, with a tail that points at the sticker
	BookStyle.fill_rect(self, _bubble, Color(1.0, 0.98, 0.92), 14.0, 21)
	draw_colored_polygon(_tail, Color(1.0, 0.98, 0.92))
	BookStyle.wobble_rect(self, _bubble, BookStyle.RULE, 2.5, 22, 14.0, 1.4)
	BookStyle.wobble_line(self, _tail[0], _tail[1], BookStyle.RULE, 2.5, 23, 1.0)
	BookStyle.wobble_line(self, _tail[1], _tail[2], BookStyle.RULE, 2.5, 24, 1.0)
	draw_string(BookStyle.font(), _bubble.position + Vector2(0.0, 44.0), message,
		HORIZONTAL_ALIGNMENT_CENTER, _bubble.size.x, 30, Color(0.72, 0.24, 0.36))
	_star(_bubble.position + Vector2(_bubble.size.x - 26.0, 22.0), 8.0, Color(0.9, 0.62, 0.22))


func _star(at: Vector2, radius: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := TAU * float(i) / 8.0 - PI * 0.5
		var r := radius if i % 2 == 0 else radius * 0.38
		pts.append(at + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, colour)
