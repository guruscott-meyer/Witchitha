class_name BookStyle
## The hand-drawn look of the sticker book: one handwriting font, one rough paper
## texture and wobbly ink lines. Every part of the book draws with these, so the page
## reads as something drawn in a kids' colouring book, not built from rectangles.

const PAPER := Color(0.96, 0.93, 0.84)
const INK := Color(0.3, 0.23, 0.26)
const PENCIL := Color(0.45, 0.38, 0.4)
const RULE := Color(0.85, 0.35, 0.45)
const FONT_PATH := "res://assets/fonts/PatrickHand-Regular.ttf"

static var _font: Font = null
static var _paper: Texture2D = null
static var _theme: Theme = null


static func font() -> Font:
	## Patrick Hand, so every word in the book is written by hand. A missing import
	## falls back to the built-in font rather than breaking the book.
	if _font == null:
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH) as Font
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font


static func theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font = font()
		_theme.default_font_size = 20
	return _theme


static func paper() -> Texture2D:
	## A tile of rough paper: soft grain and a few darker fibres. It repeats with no
	## visible seam, so any page size looks the same.
	if _paper != null:
		return _paper
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261112
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var grain := rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(PAPER.r + grain, PAPER.g + grain, PAPER.b + grain * 0.9))
	for i in 30:
		var p := Vector2(rng.randf_range(0.0, float(n)), rng.randf_range(0.0, float(n)))
		var dir := Vector2.from_angle(rng.randf_range(0.0, TAU))
		for s in 16:
			var q := p + dir * float(s)
			var xi := int(posmod(q.x, float(n)))
			var yi := int(posmod(q.y, float(n)))
			img.set_pixel(xi, yi, img.get_pixel(xi, yi).darkened(0.05))
	_paper = ImageTexture.create_from_image(img)
	return _paper


## ------------------------------------------------------------------ wobbly ink

static func wobble_path(rect: Rect2, radius: float, stroke: int, jitter: float = 1.3,
		spacing: float = 16.0) -> PackedVector2Array:
	## The outline of a rounded rectangle, nudged off true point by point, the way a
	## pencil line never lands twice in the same place.
	var rng := RandomNumberGenerator.new()
	rng.seed = stroke
	var raw := PackedVector2Array()
	var r := clampf(radius, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var corners := [
		Vector2(rect.position.x + r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.position.y + r),
		Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r),
	]
	var starts := [PI, PI * 1.5, 0.0, PI * 0.5]
	for c in 4:
		var centre: Vector2 = corners[c]
		var a0: float = starts[c]
		for i in 5:
			var a := a0 + float(i) * (PI * 0.5) / 4.0
			raw.append(centre + Vector2(cos(a), sin(a)) * r)
	var out := PackedVector2Array()
	for i in raw.size():
		var a := raw[i]
		var b := raw[(i + 1) % raw.size()]
		var steps := maxi(1, int(a.distance_to(b) / spacing))
		for s in steps:
			var p := a.lerp(b, float(s) / float(steps))
			out.append(p + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
	return out


static func wobble_rect(host: CanvasItem, rect: Rect2, colour: Color, width: float = 2.0,
		stroke: int = 1, radius: float = 10.0, jitter: float = 1.3) -> void:
	var path := wobble_path(rect, radius, stroke, jitter)
	var closed := path.duplicate()
	closed.append(path[0])
	host.draw_polyline(closed, colour, width, true)


static func fill_rect(host: CanvasItem, rect: Rect2, colour: Color, radius: float = 10.0,
		stroke: int = 1, jitter: float = 1.2) -> void:
	host.draw_colored_polygon(wobble_path(rect, radius, stroke, jitter), colour)


static func wobble_line(host: CanvasItem, from: Vector2, to: Vector2, colour: Color,
		width: float = 2.0, stroke: int = 1, jitter: float = 1.2) -> void:
	if from.distance_to(to) < 0.5:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = stroke
	var steps := maxi(1, int(from.distance_to(to) / 20.0))
	var across := (to - from).normalized().orthogonal()
	var pts := PackedVector2Array()
	for i in steps + 1:
		var t := float(i) / float(steps)
		var offset := Vector2.ZERO if i == 0 or i == steps else across * rng.randf_range(-jitter, jitter)
		pts.append(from.lerp(to, t) + offset)
	host.draw_polyline(pts, colour, width, true)


static func ellipse_path(centre: Vector2, radii: Vector2, stroke: int, jitter: float = 1.2,
		points: int = 40) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = stroke
	var path := PackedVector2Array()
	for i in points:
		var a := TAU * float(i) / float(points)
		var at := centre + Vector2(cos(a) * radii.x, sin(a) * radii.y)
		path.append(at + Vector2(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter)))
	return path


static func scribble_ring(host: CanvasItem, centre: Vector2, radii: Vector2, colour: Color,
		width: float = 2.0, stroke: int = 1) -> void:
	var path := ellipse_path(centre, radii, stroke)
	path.append(path[0])
	host.draw_polyline(path, colour, width, true)
