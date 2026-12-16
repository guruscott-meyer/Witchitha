class_name LetterGlyphs extends RefCounted
## The personality of the system (§5.2): Alphabet Soup lays its seven pellets along the
## strokes of a random letter. Glyphs are polylines on a grid from -1..1 with y up, so
## the reticle can preview the same shape the pellets will make.

const LETTERS := ["I", "L", "T", "O", "C", "S", "V", "X", "W", "M", "Q", "Z", "J", "A", "H", "E", "U", "Y", "P", "N"]
const COMMON := ["I", "L", "T", "C", "S", "V", "A", "H", "E", "U"]
const RARE := ["Q", "X", "Z", "J"]
## How wide the glyph is in metres. About one body, so most pellets of a well-aimed
## can land on one target. The caster and the preview read this one number.
const SPAN := 0.30


static func _circle(radius: float = 0.85, from_deg: float = 0.0, to_deg: float = 360.0) -> Array:
	var out: Array[Vector2] = []
	var steps := 14
	for i in steps + 1:
		var t := lerpf(from_deg, to_deg, float(i) / float(steps))
		var r := deg_to_rad(t)
		out.append(Vector2(cos(r), sin(r)) * radius)
	return [out]


static func strokes_for(letter: String) -> Array:
	match letter:
		"I":
			return [[Vector2(0, -1), Vector2(0, 1)]]
		"L":
			return [[Vector2(-0.35, -1), Vector2(-0.35, 1)], [Vector2(-0.35, -1), Vector2(0.7, -1)]]
		"T":
			return [[Vector2(-0.9, 1), Vector2(0.9, 1)], [Vector2(0, 1), Vector2(0, -1)]]
		"O":
			return _circle(0.85, 0.0, 360.0)
		"C":
			return _circle(0.85, 45.0, 315.0)
		"S":
			return [[Vector2(0.7, 0.85), Vector2(0.1, 0.6), Vector2(-0.35, 0.25), Vector2(0.0, 0.0),
				Vector2(0.4, -0.3), Vector2(0.25, -0.75), Vector2(-0.7, -0.85)]]
		"V":
			return [[Vector2(-0.8, 1), Vector2(0, -1)], [Vector2(0, -1), Vector2(0.8, 1)]]
		"X":
			return [[Vector2(-0.8, -1), Vector2(0.8, 1)], [Vector2(0.8, -1), Vector2(-0.8, 1)]]
		"W":
			return [[Vector2(-0.95, 1), Vector2(-0.5, -1), Vector2(0, 0.35), Vector2(0.5, -1), Vector2(0.95, 1)]]
		"M":
			return [[Vector2(-0.8, -1), Vector2(-0.8, 1), Vector2(0, -0.15), Vector2(0.8, 1), Vector2(0.8, -1)]]
		"Q":
			var circle := _circle(0.85, 0.0, 360.0)
			circle.append([Vector2(0.15, -0.3), Vector2(0.8, -0.9)])
			return circle
		"Z":
			return [[Vector2(-0.8, 1), Vector2(0.8, 1), Vector2(-0.8, -1), Vector2(0.8, -1)]]
		"J":
			return [[Vector2(0.45, 1), Vector2(0.45, -0.45), Vector2(0.15, -0.95), Vector2(-0.4, -0.8)]]
		"A":
			return [[Vector2(-0.85, -1), Vector2(0, 1)], [Vector2(0, 1), Vector2(0.85, -1)],
				[Vector2(-0.45, -0.2), Vector2(0.45, -0.2)]]
		"H":
			return [[Vector2(-0.8, -1), Vector2(-0.8, 1)], [Vector2(0.8, -1), Vector2(0.8, 1)],
				[Vector2(-0.8, 0), Vector2(0.8, 0)]]
		"E":
			return [[Vector2(0.75, -1), Vector2(-0.7, -1), Vector2(-0.7, 1), Vector2(0.75, 1)],
				[Vector2(-0.7, 0), Vector2(0.35, 0)]]
		"U":
			return [[Vector2(-0.8, 1), Vector2(-0.8, -0.4), Vector2(0, -1), Vector2(0.8, -0.4), Vector2(0.8, 1)]]
		"Y":
			return [[Vector2(-0.8, 1), Vector2(0, 0)], [Vector2(0.8, 1), Vector2(0, 0)], [Vector2(0, 0), Vector2(0, -1)]]
		"P":
			return [[Vector2(-0.7, -1), Vector2(-0.7, 1), Vector2(0.35, 1), Vector2(0.8, 0.55),
				Vector2(0.35, 0.05), Vector2(-0.7, 0.05)]]
		"N":
			return [[Vector2(-0.8, -1), Vector2(-0.8, 1), Vector2(0.8, -1), Vector2(0.8, 1)]]
		_:
			return [[Vector2(0, -1), Vector2(0, 1)]]


static func random_letter() -> String:
	## Common letters are more likely; Q/X/Z/J are the rare, wasteful ones.
	if SeedRNG.chance(0.18):
		return SeedRNG.pick(RARE)
	return SeedRNG.pick(COMMON)


static func points(letter: String, count: int) -> Array[Vector2]:
	## Samples `count` evenly spaced pellets along the glyph's strokes.
	var path: Array[Vector2] = []
	for stroke in strokes_for(letter):
		var points_in: Array = stroke
		for i in points_in.size() - 1:
			var a: Vector2 = points_in[i]
			var b: Vector2 = points_in[i + 1]
			for step in 8:
				path.append(a.lerp(b, float(step) / 8.0))
		if not points_in.is_empty():
			path.append(points_in[points_in.size() - 1])
	if path.is_empty():
		path.append(Vector2.ZERO)

	var out: Array[Vector2] = []
	for i in count:
		var t := 0.0 if count <= 1 else float(i) / float(count - 1)
		var index := clampi(int(round(t * float(path.size() - 1))), 0, path.size() - 1)
		out.append(path[index])
	return out
