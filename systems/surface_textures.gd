class_name SurfaceTextures extends RefCounted
## Procedural surface textures for the flat greybox materials. Each style is a small
## tileable greyscale detail map, which tints the material colour, and a matching
## normal map. They are made once at startup and cached. Textures are laid on with
## triplanar mapping, so a box needs no UVs and every face tiles without a seam.

const SIZE := 64
const DEFAULT_STYLE := "grain"
const STYLES := ["grain", "grass", "wood", "brick", "stone", "asphalt", "tile", "metal", "snow"]
## Texture scale for the triplanar map: a smaller number means a bigger pattern.
const UV_SCALE := {
	"grain": 0.5, "grass": 0.4, "wood": 0.45, "brick": 0.75, "stone": 0.35,
	"asphalt": 0.5, "tile": 0.8, "metal": 0.6, "snow": 0.3,
}
## How steep the bumps in the height field read in the normal map.
const NORMAL_STRENGTH := {
	"grain": 1.8, "grass": 5.0, "wood": 2.6, "brick": 3.2, "stone": 3.4,
	"asphalt": 4.0, "tile": 2.2, "metal": 1.2, "snow": 3.2,
}
const NORMAL_SCALE := {
	"grain": 0.5, "grass": 1.0, "wood": 0.7, "brick": 0.8, "stone": 0.8,
	"asphalt": 0.9, "tile": 0.5, "metal": 0.4, "snow": 0.7,
}
const ROUGHNESS := {
	"grain": 0.95, "grass": 0.95, "wood": 0.82, "brick": 0.9, "stone": 0.9,
	"asphalt": 0.88, "tile": 0.55, "metal": 0.45, "snow": 0.8,
}

static var _albedo: Dictionary = {}
static var _normals: Dictionary = {}


static func has_style(style: String) -> bool:
	return STYLES.has(style)


static func albedo(style: String) -> Texture2D:
	## The greyscale detail map for a style. A lighting pass would have made this at
	## export; the greybox makes it at the first use.
	if not STYLES.has(style):
		style = DEFAULT_STYLE
	if not _albedo.has(style):
		_make(style)
	return _albedo[style]


static func normal_map(style: String) -> Texture2D:
	if not STYLES.has(style):
		style = DEFAULT_STYLE
	if not _normals.has(style):
		_make(style)
	return _normals[style]


static func apply(material: StandardMaterial3D, style: String = "") -> void:
	## Put a style on a material: detail colour, normal bumps, gloss and triplanar
	## tiling. The material keeps its own albedo colour, so one texture serves every
	## colour of grass, wood or stone.
	if not STYLES.has(style):
		style = DEFAULT_STYLE
	material.albedo_texture = albedo(style)
	material.normal_enabled = true
	material.normal_texture = normal_map(style)
	material.normal_scale = float(NORMAL_SCALE[style])
	material.uv1_triplanar = true
	material.uv1_world_triplanar = false
	material.uv1_scale = Vector3.ONE * float(UV_SCALE[style])
	material.uv1_triplanar_sharpness = 2.0
	material.roughness = float(ROUGHNESS[style])


static func _make(style: String) -> void:
	var n := SIZE
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash("surface_" + style))
	var height := PackedFloat32Array()
	height.resize(n * n)
	var tone := PackedFloat32Array()
	tone.resize(n * n)
	match style:
		"grass":
			var clumps := _fbm(rng, n, [4, 8, 16], [4, 8, 16], [1.0, 0.6, 0.35])
			var blades := _fbm(rng, n, [32, 64], [32, 64], [1.0, 0.6])
			for i in n * n:
				height[i] = clumps[i] * 0.55 + blades[i] * 0.45
				tone[i] = clampf(0.45 + clumps[i] * 0.5 + (blades[i] - 0.5) * 0.5, 0.0, 1.0)
		"wood":
			var grain := _fbm(rng, n, [6, 12, 24], [32, 32, 24], [1.0, 0.6, 0.3])
			var planks := 8
			var plank_h := n / planks
			var plank_tone: Array[float] = []
			for p in planks:
				plank_tone.append(-0.08 + rng.randf() * 0.16)
			for y in n:
				var plank := y / plank_h
				var seam_row := (y % plank_h) == 0
				var joint_x := (plank * 29 + 11) % n
				for x in n:
					var i := y * n + x
					var seam := seam_row or absi(x - joint_x) < 1
					height[i] = 0.12 if seam else 0.45 + grain[i] * 0.55
					tone[i] = clampf(0.5 if seam else 0.82 + grain[i] * 0.25 + plank_tone[plank], 0.0, 1.0)
		"brick":
			var courses := 8
			var per_row := 4
			var row_h := n / courses
			var brick_w := n / per_row
			var grit := _fbm(rng, n, [32, 64], [32, 64], [1.0, 0.6])
			for y in n:
				var row := y / row_h
				var in_row := y % row_h
				var shift := (row % 2) * (brick_w / 2)
				for x in n:
					var i := y * n + x
					var bx := (x + shift) % n
					var brick := bx / brick_w
					var in_col := bx % brick_w
					var mortar := in_row < 1 or in_col < 1
					var brick_tone := -0.1 + float((row * 7 + brick * 13) % 5) * 0.05
					height[i] = 0.1 if mortar else 0.7 + grit[i] * 0.3
					tone[i] = 0.3 if mortar else clampf(0.8 + brick_tone + (grit[i] - 0.5) * 0.3, 0.0, 1.0)
		"stone":
			var broad := _fbm(rng, n, [4, 8, 16], [4, 8, 16], [1.0, 0.7, 0.4])
			var speck := _fbm(rng, n, [32, 64], [32, 64], [1.0, 0.6])
			for i in n * n:
				height[i] = broad[i] * 0.7 + speck[i] * 0.3
				tone[i] = clampf(0.55 + broad[i] * 0.35 + (speck[i] - 0.5) * 0.35, 0.0, 1.0)
		"asphalt":
			var grit := _fbm(rng, n, [64, 48], [64, 48], [1.0, 0.7])
			var patch := _fbm(rng, n, [8, 16], [8, 16], [1.0, 0.7])
			for i in n * n:
				height[i] = grit[i] * 0.8 + patch[i] * 0.2
				tone[i] = clampf(0.5 + (grit[i] - 0.5) * 0.6 + (patch[i] - 0.5) * 0.35, 0.0, 1.0)
		"tile":
			var tiles := 4
			var cell := n / tiles
			var grit := _fbm(rng, n, [32, 64], [32, 64], [1.0, 0.6])
			for y in n:
				var ty := y / cell
				for x in n:
					var tx := x / cell
					var i := y * n + x
					var grout := (y % cell) < 1 or (x % cell) < 1
					var tile_tone := -0.08 + float((tx * 3 + ty * 5) % 4) * 0.05
					height[i] = 0.2 if grout else 0.75 + grit[i] * 0.2
					tone[i] = 0.35 if grout else clampf(0.84 + tile_tone + (grit[i] - 0.5) * 0.12, 0.0, 1.0)
		"metal":
			var streak := _fbm(rng, n, [4, 8], [32, 64], [1.0, 0.6])
			var dent := _fbm(rng, n, [8, 16], [8, 16], [1.0, 0.6])
			for i in n * n:
				height[i] = streak[i] * 0.5 + dent[i] * 0.5
				tone[i] = clampf(0.7 + (streak[i] - 0.5) * 0.45 + (dent[i] - 0.5) * 0.15, 0.0, 1.0)
		"snow":
			var drift := _fbm(rng, n, [4, 8, 16], [4, 8, 16], [1.0, 0.6, 0.35])
			var sparkle := _fbm(rng, n, [32, 64], [32, 64], [1.0, 0.6])
			for i in n * n:
				height[i] = drift[i] * 0.8 + sparkle[i] * 0.2
				tone[i] = clampf(0.72 + drift[i] * 0.25 + (sparkle[i] - 0.5) * 0.1, 0.0, 1.0)
		_:
			# "grain": painted plaster, stucco and the general run of blocks.
			var fine := _fbm(rng, n, [32, 24, 16], [32, 24, 16], [1.0, 0.7, 0.5])
			var patch := _fbm(rng, n, [4, 8], [4, 8], [1.0, 0.6])
			for i in n * n:
				height[i] = fine[i] * 0.7 + patch[i] * 0.3
				tone[i] = clampf(0.62 + (fine[i] - 0.5) * 0.5 + (patch[i] - 0.5) * 0.25, 0.0, 1.0)

	var detail := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var level := 0.64 + 0.36 * tone[y * n + x]
			detail.set_pixel(x, y, Color(level, level, level))
	_albedo[style] = ImageTexture.create_from_image(detail)

	var strength := float(NORMAL_STRENGTH[style])
	var normal := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		var y_down := (y - 1 + n) % n
		var y_up := (y + 1) % n
		for x in n:
			var x_left := (x - 1 + n) % n
			var x_right := (x + 1) % n
			var dx := (height[y * n + x_right] - height[y * n + x_left]) * strength
			var dy := (height[y_up * n + x] - height[y_down * n + x]) * strength
			var v := Vector3(-dx, dy, 1.0).normalized()
			normal.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5))
	_normals[style] = ImageTexture.create_from_image(normal)


static func _fbm(rng: RandomNumberGenerator, size: int, periods_x: Array, periods_y: Array,
		weights: Array) -> PackedFloat32Array:
	## Wrapping value noise: each octave is a lattice of random values sampled with a
	## smooth step, and the lattice wraps at the edge so the texture tiles. Noise
	## stretched along one axis gives wood grain, metal streaks or a brushed look.
	var out := PackedFloat32Array()
	out.resize(size * size)
	var grids: Array = []
	for i in periods_x.size():
		var px: int = periods_x[i]
		var py: int = periods_y[i]
		var grid := PackedFloat32Array()
		grid.resize(px * py)
		for k in grid.size():
			grid[k] = rng.randf()
		grids.append({"grid": grid, "px": px, "py": py})
	for y in size:
		var v := float(y) / float(size)
		for x in size:
			var u := float(x) / float(size)
			var sum := 0.0
			var total := 0.0
			for i in grids.size():
				var g: Dictionary = grids[i]
				sum += _sample(g.grid, g.px, g.py, u, v) * float(weights[i])
				total += float(weights[i])
			out[y * size + x] = sum / total
	return out


static func _sample(grid: PackedFloat32Array, px: int, py: int, u: float, v: float) -> float:
	var x := u * float(px)
	var y := v * float(py)
	var fx: float = x - floorf(x)
	var fy: float = y - floorf(y)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var x0 := floori(x) % px
	var y0 := floori(y) % py
	var x1 := (x0 + 1) % px
	var y1 := (y0 + 1) % py
	var a := grid[y0 * px + x0]
	var b := grid[y0 * px + x1]
	var c := grid[y1 * px + x0]
	var d := grid[y1 * px + x1]
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)
