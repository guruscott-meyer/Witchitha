class_name HUD extends CanvasLayer
## §13: heart row, glitter jars, the sticker list, three slot icons showing the
## assembled spell, and a reticle that says what the cast will do. That's it — no
## minimap, no objective text.

const W := 1600.0
const H := 900.0
const JAR_W := 46.0
const JAR_H := 62.0
const HEART := 26.0
const BOTTLE := Vector2(44.0, 60.0)
const POTION_ROW_Y := 640.0
const STATUS_ROW_Y := 112.0
const STATUS_PILL := Vector2(150.0, 36.0)

var player: Girl
var help_visible := false
## One line from the guided opening, drawn at the bottom of the screen until it ends.
var guide_text := ""
## What E does where she stands, from a door, her wardrobe or her mirror.
var prompt_text := ""

var _canvas: Control
var _toast := ""
var _toast_time := 0.0
var _seed_label := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_on_draw)
	GameState.toast.connect(_on_toast)
	_seed_label = str(SeedRNG.seed_value)


func _process(delta: float) -> void:
	_toast_time = maxf(_toast_time - delta, 0.0)
	_canvas.queue_redraw()


func _on_toast(text: String) -> void:
	_toast = text
	_toast_time = 3.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		restart()
	elif event.is_action_pressed("toggle_mode"):
		toggle_mode()
	elif event.is_action_pressed("help"):
		help_visible = not help_visible
	elif not get_tree().paused and not GameState.finished and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SeedRNG.reseed(Time.get_ticks_usec())
	get_tree().reload_current_scene()


func toggle_mode() -> void:
	## Switch between demo mode and the full game, then restart at the new start point.
	GameState.demo_mode = not GameState.demo_mode
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().reload_current_scene()


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(pos: Vector2, text: String, size: int, colour: Color, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(_font(), pos, text, align, width, size, colour)


func _on_draw() -> void:
	if player == null:
		return
	_draw_hearts()
	_draw_status()
	_draw_potions()
	_draw_jars()
	_draw_slots()
	_draw_stickers()
	_draw_stats()
	_draw_boss()
	_draw_reticle()
	_draw_toast()
	_draw_prompt()
	_draw_guide()
	if help_visible:
		_draw_help()


func _draw_hearts() -> void:
	## One heart container sticker per heart. Each is cut into four pieces, and the
	## pieces left by the damage she has taken are the only ones drawn in red.
	var x := 44.0
	for i in GameState.max_hearts:
		_heart_sticker(Vector2(x + HEART, 52), HEART, GameState.pieces_in_heart(i))
		x += HEART + 12.0
	if GameState.is_invulnerable():
		_text(Vector2(44, 96), "BONK", 18, Color(1, 0.6, 0.5))


func player_statuses() -> Array:
	## One row [name, colour, seconds left, full seconds] for each status on the witch,
	## so the HUD can show what she has and how long it will last.
	var rows: Array = []
	if player == null:
		return rows
	if player.poisoned > 0.0:
		rows.append(["Sick", Color(0.62, 0.92, 0.4), player.poisoned, player.poison_total])
	if player.burning > 0.0:
		rows.append(["Burning", Color(1.0, 0.55, 0.2), player.burning, player.burn_total])
	if player.stunned > 0.0:
		rows.append(["Stunned", Color(1.0, 0.92, 0.35), player.stunned, player.stun_total])
	if player.frozen > 0.0:
		rows.append(["Frozen", Color(0.65, 0.88, 1.0), player.frozen, player.freeze_total])
	return rows


func _draw_status() -> void:
	## A small pill for each status on the witch, in the top left under her hearts.
	## The number is the seconds left, and the bar empties as the status wears off.
	var rows := player_statuses()
	if rows.is_empty():
		return
	var x := 44.0
	for row in rows:
		var tint: Color = row[1]
		var left := maxf(float(row[2]), 0.0)
		var total := float(row[3])
		var rect := Rect2(Vector2(x, STATUS_ROW_Y), STATUS_PILL)
		_canvas.draw_rect(rect, Color(0.06, 0.05, 0.09, 0.74), true)
		_canvas.draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.75), false, 2.0)
		_canvas.draw_circle(Vector2(x + 15.0, STATUS_ROW_Y + 15.0), 6.0, tint)
		_text(Vector2(x + 28.0, STATUS_ROW_Y + 21.0), row[0], 18, tint.lightened(0.35))
		_text(Vector2(x + STATUS_PILL.x - 10.0, STATUS_ROW_Y + 21.0), "%.1fs" % left, 18,
			Color(0.95, 0.92, 0.86), -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var bar := Rect2(Vector2(x + 6.0, STATUS_ROW_Y + STATUS_PILL.y - 7.0),
			Vector2(STATUS_PILL.x - 12.0, 3.0))
		_canvas.draw_rect(bar, Color(0.25, 0.23, 0.3, 0.8), true)
		var frac := clampf(left / total, 0.0, 1.0) if total > 0.0 else 0.0
		if frac > 0.0:
			_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), tint, true)
		x += STATUS_PILL.x + 10.0


func _heart(centre: Vector2, size: float, colour: Color) -> void:
	_canvas.draw_colored_polygon(HeartShape.points(centre, size), colour)


func _heart_sticker(centre: Vector2, size: float, filled: int) -> void:
	HeartShape.pieces(_canvas, centre, size, filled, Color(0.94, 0.32, 0.42), Color(0.24, 0.2, 0.24))


func _draw_potions() -> void:
	## One bottle for each saved potion. The level of the liquid is the glitter she has
	## left in that colour; the colour of the liquid is the colour of glitter.
	var caster := player.caster
	if caster == null:
		return
	var x := 44.0
	var owned := potion_bottles()
	_text(Vector2(x, POTION_ROW_Y - 10.0), "POTIONS · 1-%d or scroll · each bottle adds one" % owned, 14, Color(0.62, 0.6, 0.7))
	for i in owned:
		var recipe := _potion_recipe(i)
		var colour := recipe.x
		var tint := SpellSpec.glitter_colour(colour) if colour >= 0 else Color(0.62, 0.65, 0.7)
		var count := GlitterPouch.count(colour) if colour >= 0 else 0
		var fill := clampf(float(count) / float(GlitterPouch.CAP_PER_COLOUR), 0.0, 1.0)
		var rect := Rect2(Vector2(x, POTION_ROW_Y), BOTTLE)
		_bottle(rect, tint, fill, colour, i == caster.potion, str(i + 1))
		_text(Vector2(x, POTION_ROW_Y + BOTTLE.y + 16.0), str(count), 14,
			Color(0.92, 0.9, 0.85) if colour >= 0 else Color(0.55, 0.53, 0.6))
		x += BOTTLE.x + 16.0


func potion_bottles() -> int:
	## One bottle in the row for each potion she can carry, so the HUD and the book
	## always agree on how many she has.
	return GameState.potions


func _potion_recipe(index: int) -> Vector3i:
	## The potion she is holding shows the live spell, which the book sets. The other
	## bottles show the spell saved in the book.
	var caster := player.caster
	if caster == null:
		return Vector3i(-1, -1, -1)
	if index == caster.potion:
		if caster.carrier < 0:
			return Vector3i(-1, -1, -1)
		return Vector3i(caster.glitter, caster.carrier, caster.twist)
	return GameState.recipes[index]


func _bottle(rect: Rect2, tint: Color, fill: float, colour: int, chosen: bool, number: String) -> void:
	var cx := rect.position.x + rect.size.x * 0.5
	if chosen:
		_canvas.draw_rect(rect.grow(5.0), Color(tint.r, tint.g, tint.b, 0.14), true)
		_canvas.draw_rect(rect.grow(5.0), tint, false, 2.0)
	_canvas.draw_rect(Rect2(Vector2(cx - 6.0, rect.position.y + 4.0), Vector2(12.0, 7.0)), Color(0.55, 0.4, 0.26), true)
	var neck := Rect2(Vector2(cx - 6.0, rect.position.y + 11.0), Vector2(12.0, 10.0))
	_canvas.draw_rect(neck, Color(0.86, 0.92, 0.95, 0.5), true)
	_canvas.draw_rect(neck, Color(0.5, 0.55, 0.6, 0.7), false, 1.0)
	var body := Rect2(Vector2(cx - 15.0, rect.position.y + 21.0), Vector2(30.0, rect.size.y - 21.0))
	_canvas.draw_rect(body, Color(0.86, 0.92, 0.95, 0.3), true)
	if fill > 0.0:
		var inner := body.size - Vector2(4.0, 4.0)
		var liquid := Rect2(body.position + Vector2(2.0, 2.0 + inner.y * (1.0 - fill)),
			Vector2(inner.x, inner.y * fill))
		_canvas.draw_rect(liquid, Color(tint.r, tint.g, tint.b, 0.9), true)
		_canvas.draw_rect(liquid, Color(tint.r, tint.g, tint.b, 0.4), false, 1.5)
		_pattern(body, SpellSpec.GLITTER_PATTERNS[colour], tint.lightened(0.35))
	_canvas.draw_rect(body, tint.darkened(0.25) if fill > 0.0 else Color(0.5, 0.54, 0.6, 0.7), false, 2.0)
	_text(Vector2(rect.position.x - 8.0, rect.position.y + 4.0), number, 16,
		tint.lightened(0.2) if chosen else Color(0.82, 0.8, 0.86))


func _draw_jars() -> void:
	var y := H - 148.0
	var x := 44.0
	var caster := player.caster
	# A jar only appears once she has its colour sticker.
	for colour in ComponentPocket.found_glitter:
		var jar := Rect2(x, y, JAR_W, JAR_H)
		var tint := SpellSpec.glitter_colour(colour)
		var count := GlitterPouch.count(colour)
		var fill := clampf(float(count) / 30.0, 0.0, 1.0)
		_canvas.draw_rect(jar, Color(0.10, 0.09, 0.13, 0.75), true)
		if fill > 0.0:
			var inner := Rect2(jar.position.x + 3, jar.position.y + 3 + (JAR_H - 6) * (1.0 - fill), JAR_W - 6, (JAR_H - 6) * fill)
			_canvas.draw_rect(inner, Color(tint.r, tint.g, tint.b, 0.9), true)
		var selected := caster != null and caster.glitter == colour
		_canvas.draw_rect(jar, tint if selected else Color(0.35, 0.33, 0.4), false, 3.0 if selected else 1.0)
		_pattern(jar, SpellSpec.GLITTER_PATTERNS[colour], tint.lightened(0.35))
		_text(Vector2(x, y + JAR_H + 20), str(count), 18, Color(0.92, 0.9, 0.85))
		_text(Vector2(x, y + JAR_H + 38), SpellSpec.glitter_name(colour), 14, tint.lightened(0.2))
		x += JAR_W + 12.0


func _pattern(jar: Rect2, pattern: String, colour: Color) -> void:
	var c := jar.get_center()
	match pattern:
		"flame":
			for i in 3:
				var p := c + Vector2(-9.0 + float(i) * 9.0, 8.0 - float(i % 2) * 10.0)
				_canvas.draw_circle(p, 2.6, colour)
		"snowflake":
			for i in 3:
				var a := PI * float(i) / 3.0
				var d := Vector2(cos(a), sin(a)) * 11.0
				_canvas.draw_line(c - d, c + d, colour, 1.6)
		"zigzag":
			var pts := PackedVector2Array()
			for i in 5:
				pts.append(c + Vector2(-12.0 + float(i) * 6.0, 5.0 if i % 2 == 0 else -5.0))
			_canvas.draw_polyline(pts, colour, 1.8)
		"bubble":
			_canvas.draw_circle(c + Vector2(-6, -4), 3.4, colour)
			_canvas.draw_circle(c + Vector2(4, 2), 2.6, colour)
			_canvas.draw_circle(c + Vector2(-2, 7), 2.0, colour)
		"heart":
			_heart(c, 14.0, colour)
		"rainbow":
			for i in SpellSpec.RAINBOW_ARCS.size():
				_canvas.draw_arc(c, 11.0 - float(i) * 2.6, PI * 1.06, PI * 1.94, 12,
					SpellSpec.RAINBOW_ARCS[i], 2.0)
		_:
			pass


func _draw_slots() -> void:
	if player.caster == null:
		return
	var caster := player.caster
	var base := Vector2(W * 0.5 - 300.0, H - 108.0)
	var size := Vector2(190.0, 78.0)
	var carrier_found := ComponentPocket.has_carrier(caster.carrier)
	var twist_found := caster.twist == SpellSpec.Twist.NONE or ComponentPocket.has_twist(caster.twist)
	var labels := [
		["GLITTER", SpellSpec.glitter_name(caster.glitter), str(GlitterPouch.count(caster.glitter))],
		["CARRIER", SpellSpec.CARRIER_SHORT[caster.carrier] if caster.carrier >= 0 else "empty",
			"sticker" if carrier_found else "not found"],
		["TWIST", SpellSpec.twist_name(caster.twist) if caster.twist != SpellSpec.Twist.NONE else "—",
			"—" if caster.twist == SpellSpec.Twist.NONE else ("sticker" if twist_found else "not found")],
	]
	for i in 3:
		var rect := Rect2(base + Vector2(float(i) * (size.x + 12.0), 0), size)
		var tint := SpellSpec.glitter_colour(caster.glitter) if i == 0 else Color(0.75, 0.72, 0.8)
		if i == 1 and not carrier_found:
			tint = Color(0.5, 0.35, 0.35)
		if i == 2 and not twist_found:
			tint = Color(0.5, 0.35, 0.35)
		_canvas.draw_rect(rect, Color(0.09, 0.08, 0.12, 0.8), true)
		_canvas.draw_rect(rect, Color(tint.r, tint.g, tint.b, 0.55), false, 2.0)
		_text(rect.position + Vector2(12, 20), labels[i][0], 12, Color(0.65, 0.62, 0.7))
		_text(rect.position + Vector2(12, 46), labels[i][1], 24, tint.lightened(0.2))
		_text(rect.position + Vector2(size.x - 16, 62), labels[i][2], 22, Color(0.95, 0.92, 0.85), -1.0, HORIZONTAL_ALIGNMENT_RIGHT)

	var paid := GlitterPouch.colour_for_cast(caster.glitter)
	var cost_text := "costs %d %s glitter" % [SpellSpec.SPELL_COST, SpellSpec.glitter_name(paid if paid >= 0 else caster.glitter)]
	if not carrier_found:
		cost_text = "no carrier sticker yet — bare sparkle, 1 glitter"
	_text(Vector2(base.x, base.y + 102), cost_text, 16, Color(0.78, 0.75, 0.82))


func _draw_stickers() -> void:
	var x := W - 250.0
	var y := H - 336.0
	_text(Vector2(x, y), "STICKERS", 14, Color(0.6, 0.58, 0.68))
	y += 22.0
	for carrier in 6:
		var found := ComponentPocket.has_carrier(carrier)
		var tint := Color(0.85, 0.83, 0.9) if found else Color(0.45, 0.42, 0.5)
		_text(Vector2(x, y), SpellSpec.CARRIER_SHORT[carrier], 16, tint)
		_text(Vector2(x + 190.0, y), "found" if found else "—", 14, tint, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 20.0
	y += 8.0
	for twist in GameState.unlocked_twists:
		var twist_found := ComponentPocket.has_twist(twist)
		var tint := Color(0.9, 0.85, 0.7) if twist_found else Color(0.45, 0.42, 0.5)
		_text(Vector2(x, y), SpellSpec.twist_name(twist), 14, tint)
		_text(Vector2(x + 190.0, y), "found" if twist_found else "—", 14, tint, -1.0, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 17.0


func _draw_stats() -> void:
	var x := W - 44.0
	var y := 44.0
	var alive := GameState.monsters_uncursed
	_text(Vector2(x - 300, y), "seed %s" % _seed_label, 16, Color(0.7, 0.68, 0.75), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 24
	_text(Vector2(x - 300, y), "props broken %d" % GameState.props_broken, 18, Color(0.95, 0.9, 0.8), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 22
	_text(Vector2(x - 300, y), "un-cursed %d" % alive, 18, Color(0.85, 0.95, 0.85), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 22
	_text(Vector2(x - 300, y), "toads %d" % GameState.toads_made, 18, Color(0.9, 0.9, 0.7), 300, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 22
	var minutes := int(GameState.elapsed) / 60
	var seconds := int(GameState.elapsed) % 60
	_text(Vector2(x - 300, y), "%d:%02d" % [minutes, seconds], 18, Color(0.8, 0.8, 0.9), 300, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_boss() -> void:
	## A boss bar at the top centre, shown only while a living boss is in the room.
	var target: Node3D = null
	for node in get_tree().get_nodes_in_group("boss"):
		var body := node as Node3D
		if body == null or body.is_queued_for_deletion():
			continue
		if bool(body.get("dead")):
			continue
		target = body
		break
	if target == null:
		return
	var max_health := float(target.get("max_hp"))
	var health := float(target.get("hp"))
	if max_health <= 0.0:
		return
	var title := "BOSS"
	var named: Variant = target.get("display_name")
	if named != null and not String(named).is_empty():
		title = String(named)
	var bar_tint := Color(0.95, 0.55, 0.22)
	var custom_tint: Variant = target.get("bar_colour")
	if custom_tint != null:
		bar_tint = custom_tint
	var bar := Rect2(W * 0.5 - 260.0, 34.0, 520.0, 22.0)
	_text(Vector2(bar.position.x, bar.position.y - 8.0), title.to_upper(), 18,
		Color(1.0, 0.9, 0.65), bar.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_canvas.draw_rect(bar, Color(0.06, 0.05, 0.09, 0.8), true)
	var fill := clampf(health / max_health, 0.0, 1.0)
	if fill > 0.0:
		_canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)),
			bar_tint, true)
	_canvas.draw_rect(bar, Color(0.98, 0.84, 0.5, 0.7), false, 2.0)


func _to_screen(pixel: Vector2) -> Vector2:
	## The camera projects in window pixels; the HUD draws in its own 1600x900 space.
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return pixel
	return pixel * Vector2(_canvas.size.x / view.x, _canvas.size.y / view.y)


func _draw_reticle() -> void:
	var caster := player.caster
	var camera := player.camera
	if caster == null or camera == null:
		return
	# The reticle sits on the thing the click will hit, not on the middle of the screen.
	var point := caster.reticle_point()
	if camera.is_position_behind(point):
		return
	var at := _to_screen(camera.unproject_position(point))
	at.x = clampf(at.x, 60.0, W - 60.0)
	at.y = clampf(at.y, 60.0, H - 60.0)
	# A swing spends no glitter, so the reticle goes pale while something is in reach.
	var swing := player.has_melee_target()
	var tint := Color(0.96, 0.93, 0.84) if swing else SpellSpec.glitter_colour(caster.glitter)
	var size := clampf(Settings.reticle_size, Settings.RETICLE_MIN, Settings.RETICLE_MAX)
	_canvas.draw_arc(at, 11.0 * size, 0.0, TAU, 24, Color(tint.r, tint.g, tint.b, 0.9), 2.0)
	for i in 4:
		var a := TAU * float(i) / 4.0
		var dir := Vector2(cos(a), sin(a))
		_canvas.draw_line(at + dir * 15.0 * size, at + dir * 22.0 * size, Color(tint.r, tint.g, tint.b, 0.7), 2.0)
	_canvas.draw_circle(at, 1.8 * size, Color(0.98, 0.98, 0.94))

	var text := caster.preview_text()
	var left := clampf(at.x - 320.0, 8.0, W - 648.0)
	_canvas.draw_multiline_string(_font(), Vector2(left, at.y + 52.0), text,
		HORIZONTAL_ALIGNMENT_CENTER, 640.0, 18, 3, Color(0.96, 0.94, 0.88, 0.92))


func _draw_toast() -> void:
	## A short line of news, on paper, so it reads against any wall behind it.
	if _toast_time <= 0.0 or Dialog.any_open(get_tree()):
		return
	var alpha := clampf(_toast_time, 0.0, 1.0)
	var box := Rect2(W * 0.5 - 430.0, H - 276.0, 860.0, 62.0)
	_canvas.draw_rect(box, Color(0.06, 0.05, 0.09, 0.72 * alpha), true)
	_canvas.draw_rect(box, Color(0.98, 0.84, 0.5, 0.45 * alpha), false, 2.0)
	_canvas.draw_multiline_string(_font(), Vector2(box.position.x + 20.0, box.position.y + 38.0), _toast,
		HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 40.0, 28, 2, Color(1.0, 0.96, 0.86, alpha))


func _draw_prompt() -> void:
	## The line that says what Space does right here. It sits above the guided opening.
	if prompt_text.is_empty() or GameState.finished or Dialog.any_open(get_tree()):
		return
	var box := Rect2(W * 0.5 - 330.0, H - 196.0, 660.0, 44.0)
	_canvas.draw_rect(box, Color(0.06, 0.05, 0.09, 0.6), true)
	_text(Vector2(box.position.x, box.position.y + 30.0), prompt_text, 24,
		Color(1.0, 0.95, 0.8), box.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_guide() -> void:
	## The one line that says what to do now. Big, on a dark bar, so it is easy to read.
	if guide_text.is_empty() or Dialog.any_open(get_tree()):
		return
	var box := Rect2(W * 0.5 - 560.0, 194.0, 1120.0, 62.0)
	_canvas.draw_rect(box, Color(0.06, 0.05, 0.09, 0.78), true)
	_canvas.draw_rect(box, Color(0.98, 0.84, 0.5, 0.5), false, 2.0)
	_text(Vector2(box.position.x + 18.0, box.position.y + 42.0), guide_text, 30,
		Color(1.0, 0.95, 0.84), box.size.x - 36.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_help() -> void:
	var panel := Rect2(W * 0.5 - 420.0, 140.0, 840.0, 620.0)
	_canvas.draw_rect(panel, Color(0.07, 0.06, 0.1, 0.92), true)
	_canvas.draw_rect(panel, Color(0.95, 0.82, 0.45, 0.5), false, 2.0)
	var lines := [
		["WITCHY-HOO · WITCHY HOLLOW — greybox demo", 24, Color(1, 0.9, 0.6)],
		["F2 switches mode and restarts: demo (playground, every sticker, heart and potion) or", 16, Color(0.95, 0.9, 0.7)],
		["full game (her room, the opening and the town). Demo mode is the default.", 16, Color(0.95, 0.9, 0.7)],
		["", 8, Color.WHITE],
		["WASD walk · Right click jump (again in the air: flutter jump) · hold Right click to glide", 17, Color(0.92, 0.9, 0.85)],
		["Shift dash (horizontal only) · Mouse look", 17, Color(0.92, 0.9, 0.85)],
		["Left click casts where the camera faces. With a goblin or prop in reach it swings the wand instead,", 17, Color(0.92, 0.9, 0.85)],
		["and that swing costs no glitter.", 17, Color(0.92, 0.9, 0.85)],
		["The reticle sits on the thing the click will hit. The cast rises with the camera, but it never aims at the floor.", 17, Color(0.92, 0.9, 0.85)],
		[		"1-5 or the scroll wheel: pick a potion · a bottle you find adds another potion", 17, Color(0.92, 0.9, 0.85)],
		["Esc or Space: spellbook (pauses) · hold Tab: spellbook in slow motion", 17, Color(0.92, 0.9, 0.85)],
		["Space or Esc: activate a thing, else open the spellbook · a click also reads a dialog line", 17, Color(0.92, 0.9, 0.85)],
		["F1 help · F2 demo / full game · R new seed · options are in the spellbook (Tab, Esc or Space)", 17, Color(0.92, 0.9, 0.85)],
		["", 8, Color.WHITE],
		["A potion holds a glitter, a carrier and a twist. Drag stickers into its stack", 16, Color(0.85, 0.85, 0.8)],
		["in the spellbook. Its bottle shows the glitter colour and how much she has left.", 16, Color(0.85, 0.85, 0.8)],
		["A cast spends glitter and nothing else. Carriers and twists are stickers:", 16, Color(0.85, 0.85, 0.8)],
		["A sticker on a potion page stays there; a new one covers the old one for good.", 16, Color(0.85, 0.85, 0.8)],
		["Break props for stickers and a little glitter. The cat knocks high props down for extras.", 16, Color(0.85, 0.85, 0.8)],
		["She always keeps a little Silver back when the jars run dry.", 16, Color(0.85, 0.85, 0.8)],
		["", 8, Color.WHITE],
		["Chapter beats: burn the streamers (Red) · light the cardboard wall with Red + Soup", 15, Color(0.8, 0.9, 0.85)],
		["clear the sandbox with Bounce · break the piñata · ring the bell to end the run.", 15, Color(0.8, 0.9, 0.85)],
		["", 8, Color.WHITE],
		["Her room: the cauldron in the middle, the wardrobe on the left wall and the mirror", 14, Color(0.7, 0.68, 0.75)],
		["on the right. Toad every enemy in a level to earn a dress and a hat.", 14, Color(0.7, 0.68, 0.75)],
	]
	var y := panel.position.y + 52.0
	for line in lines:
		_text(Vector2(panel.position.x + 36.0, y), line[0], line[1], line[2], panel.size.x - 72.0)
		y += line[1] + 10.0
