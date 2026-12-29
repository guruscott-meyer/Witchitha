class_name SpellSticker extends Control
## One sticker in the spellbook: a glitter, a carrier or a twist. Every sticker is one
## inch square and shows a picture — a sticker never carries a word.
##
## A glitter sticker is puffy: a full-bleed scene in that colour, with a thick white
## die-cut rim and a soft gloss, like a raised sticker. A carrier or twist sticker is
## flat: a hand-drawn picture on white paper with a thin edge.

enum Kind { GLITTER = 0, CARRIER = 1, TWIST = 2 }

const STICKER_SIZE := Vector2(96.0, 96.0)

## One picture file for each sticker, under assets/stickers/.
const GLITTER_ART := ["silver", "red", "blue", "yellow", "green", "rainbow"]
const CARRIER_ART := ["salt", "soup", "beanbag", "bubbles", "ribbon", "yoyo"]
const TWIST_ART := ["", "toad", "bouncy", "homing", "split", "chain", "sticky", "balloon", "twin"]

signal clicked(sticker: SpellSticker)

var kind := Kind.GLITTER
var value := 0
var tint := Color(0.8, 0.8, 0.85)
var pattern := ""
var art := ""
var texture: Texture2D = null
var puffy := false
var in_box := true

var _shadow: StyleBoxFlat
var _paper: StyleBoxFlat
var _rim: StyleBoxFlat
var _gloss: StyleBoxFlat

static var _art_cache: Dictionary = {}


func _ready() -> void:
	size = STICKER_SIZE
	custom_minimum_size = STICKER_SIZE
	pivot_offset = STICKER_SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_shadow = StyleBoxFlat.new()
	_shadow.bg_color = Color(0.2, 0.12, 0.1, 0.24)
	_shadow.set_corner_radius_all(16)
	_paper = StyleBoxFlat.new()
	_paper.bg_color = Color(0.995, 0.985, 0.955)
	_paper.border_color = Color(0.8, 0.76, 0.7, 0.9)
	_paper.set_border_width_all(1)
	_paper.set_corner_radius_all(10)
	_rim = StyleBoxFlat.new()
	_rim.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	_rim.border_color = Color(1.0, 1.0, 1.0, 0.96)
	_rim.set_border_width_all(5)
	_rim.set_corner_radius_all(18)
	_gloss = StyleBoxFlat.new()
	_gloss.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	_gloss.border_color = Color(1.0, 1.0, 1.0, 0.35)
	_gloss.set_border_width_all(2)
	_gloss.set_corner_radius_all(14)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	queue_redraw()


func setup(p_kind: int, p_value: int) -> void:
	kind = clampi(p_kind, 0, 2)
	value = p_value
	puffy = kind == Kind.GLITTER
	match kind:
		Kind.GLITTER:
			tint = SpellSpec.glitter_colour(value)
			pattern = SpellSpec.GLITTER_PATTERNS[clampi(value, 0, 5)]
		Kind.CARRIER:
			tint = Color(0.62, 0.55, 0.8)
		Kind.TWIST:
			tint = Color(0.93, 0.64, 0.3)
	art = art_id(kind, value)
	texture = art_texture(kind, value)
	queue_redraw()


static func art_id(p_kind: int, p_value: int) -> String:
	## The same picture is used in the book and on a sticker lying in the world.
	match clampi(p_kind, 0, 2):
		Kind.GLITTER:
			return "glitter_" + GLITTER_ART[clampi(p_value, 0, GLITTER_ART.size() - 1)]
		Kind.CARRIER:
			return "carrier_" + CARRIER_ART[clampi(p_value, 0, CARRIER_ART.size() - 1)]
		_:
			return "twist_" + TWIST_ART[clampi(p_value, 1, TWIST_ART.size() - 1)]


static func art_texture(p_kind: int, p_value: int) -> Texture2D:
	return _load_art(art_id(p_kind, p_value))


static func _load_art(id: String) -> Texture2D:
	## Pictures stay loaded for the whole run: a level makes the same stickers again.
	if _art_cache.has(id):
		return _art_cache[id]
	var tex: Texture2D = null
	var path := "res://assets/stickers/%s.png" % id
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_art_cache[id] = tex
	return tex


func _draw() -> void:
	var picture := Rect2(Vector2(5.0, 5.0), STICKER_SIZE - Vector2(10.0, 10.0))
	if not puffy:
		# The drawing is cut out of its sheet, so no square shows behind it.
		if texture != null:
			draw_texture_rect(texture, Rect2(Vector2.ZERO, STICKER_SIZE), false)
		else:
			_sketch(Rect2(Vector2.ZERO, STICKER_SIZE))
		return
	draw_style_box(_shadow, Rect2(Vector2(2.0, 3.0), STICKER_SIZE))
	draw_style_box(_paper, Rect2(Vector2.ZERO, STICKER_SIZE))
	if texture != null:
		draw_texture_rect(texture, picture, false)
	else:
		_sketch(picture)
	# A thick white cut edge and a soft gloss line make the sticker look raised.
	draw_style_box(_rim, Rect2(Vector2(1.0, 1.0), STICKER_SIZE - Vector2(2.0, 2.0)))
	draw_style_box(_gloss, Rect2(Vector2(7.0, 7.0), STICKER_SIZE - Vector2(14.0, 14.0)))


func _sketch(area: Rect2) -> void:
	## A drawn stand-in for a picture that is missing, so the book never shows a hole.
	var c := area.get_center()
	draw_circle(c, area.size.x * 0.34, Color(tint.r, tint.g, tint.b, 0.55))
	var ink := Color(0.2, 0.16, 0.18)
	match pattern:
		"flame":
			for i in 3:
				draw_circle(c + Vector2(-10.0 + float(i) * 10.0, 8.0 - float(i % 2) * 12.0), 4.4, ink)
		"snowflake":
			for i in 3:
				var a := PI * float(i) / 3.0
				var d := Vector2(cos(a), sin(a)) * 16.0
				draw_line(c - d, c + d, ink, 2.4)
		"zigzag":
			var pts := PackedVector2Array()
			for i in 5:
				pts.append(c + Vector2(-16.0 + float(i) * 8.0, 6.0 if i % 2 == 0 else -6.0))
			draw_polyline(pts, ink, 2.4)
		"bubble":
			draw_circle(c + Vector2(-8.0, -6.0), 5.2, ink)
			draw_circle(c + Vector2(6.0, 3.0), 4.0, ink)
		"heart":
			draw_circle(c + Vector2(-5.0, -2.0), 5.0, ink)
			draw_circle(c + Vector2(5.0, -2.0), 5.0, ink)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-10.0, -2.0), c + Vector2(10.0, -2.0), c + Vector2(0.0, 12.0)]), ink)
		"rainbow":
			for i in 3:
				draw_arc(c, 16.0 - float(i) * 4.6, PI * 1.06, PI * 1.94, 12,
					SpellSpec.RAINBOW_ARCS[i], 3.0)
		"square":
			draw_rect(Rect2(c - Vector2(9.0, 9.0), Vector2(18.0, 18.0)), ink, false, 3.0)
		"diamond":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -12.0), c + Vector2(10.0, 0.0),
				c + Vector2(0.0, 12.0), c + Vector2(-10.0, 0.0)]), ink)
		_:
			draw_circle(c, 6.0, ink)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
			clicked.emit(self)


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	## A sticker in a potion stack is a drop target too: it takes the place of the
	## sticker that is already there, so no slot has to be aimed at exactly.
	if not (data is Dictionary):
		return false
	var dict: Dictionary = data
	var dragged := dict.get("sticker") as SpellSticker
	if dragged == null or dragged == self:
		return false
	return get_parent() is RecipeStack or get_parent() is AffinitySlot


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var dict: Dictionary = data
	var dragged := dict.get("sticker") as SpellSticker
	if dragged == null:
		return
	var stack := get_parent() as RecipeStack
	if stack != null:
		stack.sticker_dropped.emit(stack, dragged)
	var slot := get_parent() as AffinitySlot
	if slot != null:
		slot.sticker_dropped.emit(slot, dragged)


func _get_drag_data(_at_position: Vector2) -> Variant:
	## A sticker on a potion page is stuck there and cannot be dragged out.
	if not in_box:
		return null
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ghost := SpellSticker.new()
	ghost.kind = kind
	ghost.value = value
	ghost.tint = tint
	ghost.pattern = pattern
	ghost.art = art
	ghost.texture = texture
	ghost.puffy = puffy
	ghost.position = -STICKER_SIZE * 0.5
	ghost.modulate = Color(1.0, 1.0, 1.0, 0.9)
	holder.add_child(ghost)
	set_drag_preview(holder)
	return {"sticker": self}


func _on_mouse_entered() -> void:
	_scale_to(Vector2(1.05, 1.05))


func _on_mouse_exited() -> void:
	_scale_to(Vector2.ONE)


func _scale_to(target: Vector2) -> void:
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_property(self, "scale", target, 0.1)
