class_name HeartShape extends RefCounted
## The one heart curve, cut into the four pieces of a heart sticker. The HUD row and
## the book's container cards both draw this, so they can never show different hearts.

## Divisible by four, so each piece gets the same share of the outline.
const POINTS := 28


static func points(centre: Vector2, size: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in POINTS:
		var t := TAU * float(i) / float(POINTS)
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(centre + Vector2(x, y) * (size / 30.0))
	return pts


static func pieces(canvas: CanvasItem, centre: Vector2, size: float, filled: int,
		full: Color, torn: Color) -> void:
	## One wedge per piece. Each is drawn a little short of the outline, so the gaps
	## between them read as tears in the sticker.
	var pts := points(centre, size)
	var per := pts.size() / GameState.HEART_PIECES
	for p in GameState.HEART_PIECES:
		var piece := PackedVector2Array([centre])
		for k in per + 1:
			piece.append(centre + (pts[(p * per + k) % pts.size()] - centre) * 0.94)
		canvas.draw_colored_polygon(piece, full if p < filled else torn)
