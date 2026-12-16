class_name MirrorScreen extends CanvasLayer
## The mirror in her room. It changes her name and the cat's, and it shows her: a small
## stage in the glass holds a copy of her body, so every dress, hat, hair, skin and face
## can be seen before she leaves the room. A drag on the glass, or A and D, turns her
## round. A close-up button brings the camera to her face.
##
## An old name comes from the drop-down, and any other name is typed into the field
## beside it. A name is applied as it is typed and written down when the page closes.
##
## The page pauses the room, like the wardrobe, and it closes with Esc or Space. A field
## keeps E to itself while it has the caret, so a name can have an E in it.

const PAGE := Rect2(240.0, 110.0, 1120.0, 680.0)
## The glass, in the page's own coordinates. It is the widest thing on the page.
const GLASS := Rect2(624.0, 100.0, 452.0, 468.0)
const FIELD_WIDTH := 480.0
const FIELD_HEIGHT := 46.0
const TURN_SPEED := 2.0

const INK := Color(0.3, 0.23, 0.26)
const INK_DIM := Color(0.52, 0.46, 0.47)
const RULE := Color(0.85, 0.35, 0.45)
const TITLE := Color(0.72, 0.24, 0.36)
const GLASS_TINT := Color(0.84, 0.89, 0.91)
const FIELD_PAPER := Color(0.99, 0.97, 0.9)

var player: Girl

var _open := false
var _page: Control
var _witch_field: LineEdit
var _cat_field: LineEdit
var _names_box: OptionButton
var _filling := false
var _note := ""
var _offers: Array = []

## The stage in the glass: a camera, a plain light rig and a body built from Wardrobe.
var _preview: SubViewport
var _camera: Camera3D
var _pivot: Node3D
var _body: WitchBody
var _glass: TextureRect
## Where the camera is looking and how far away it sits. Both ease to their target.
var _look := Vector3(0.0, 0.5, 0.0)
var _distance := 1.85
var _close_up := false
var _close_button: Button
## How far round she is turned, in radians.
var _yaw := 0.0
var _skin_buttons: Array[Button] = []
var _face_buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 7
	visible = false
	add_to_group("mirror_screen")
	_build()


func is_open() -> bool:
	return _open


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.theme = BookStyle.theme()
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.08, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	# The paper is a sister of the page, not a child: a child would draw over the
	# page's own words and leave a blank sheet.
	var paper := PaperSheet.new()
	paper.position = PAGE.position
	paper.size = PAGE.size
	root.add_child(paper)

	_page = Control.new()
	_page.position = PAGE.position
	_page.size = PAGE.size
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_page)
	_page.draw.connect(_draw_page)
	_page.gui_input.connect(_on_page_input)

	_build_stage()

	_witch_field = _make_field("her name", Vector2(44.0, 138.0))
	_cat_field = _make_field("the cat's name", Vector2(44.0, 348.0))

	_names_box = OptionButton.new()
	_names_box.position = Vector2(44.0, 218.0)
	_names_box.size = Vector2(FIELD_WIDTH, FIELD_HEIGHT)
	_names_box.add_theme_font_override("font", BookStyle.font())
	_names_box.add_theme_font_size_override("font_size", 22)
	_names_box.add_theme_color_override("font_color", INK)
	_names_box.add_theme_color_override("font_hover_color", INK)
	_names_box.add_theme_color_override("font_pressed_color", INK)
	_names_box.add_theme_color_override("font_focus_color", INK)
	for state in ["normal", "hover", "pressed", "focus"]:
		_names_box.add_theme_stylebox_override(state,
			_field_box(RULE if state == "focus" else INK_DIM))
	_names_box.add_item("pick an old name")
	_names_box.set_item_disabled(0, true)
	_names_box.item_selected.connect(_on_suggestion)
	_names_box.focus_exited.connect(_refill)
	_page.add_child(_names_box)

	_build_choice_buttons()
	_close_button = _make_small_button("close-up", Vector2(GLASS.position.x, 580.0), 150.0)
	_close_button.pressed.connect(_toggle_close_up)


## ------------------------------------------------------------------ the stage

func _build_stage() -> void:
	_preview = SubViewport.new()
	_preview.size = Vector2i(int(GLASS.size.x), int(GLASS.size.y))
	_preview.transparent_bg = true
	_preview.own_world_3d = true
	_preview.msaa_3d = Viewport.MSAA_4X
	_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_preview)

	# A plain three-point rig, so she reads the same as she does in a room. The world is
	# her own: this body must never show up in the room behind the page.
	var world := _preview.world_3d
	if world == null:
		world = World3D.new()
		_preview.world_3d = world
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.76, 0.84)
	env.ambient_light_energy = 0.55
	world.environment = env

	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-34.0), deg_to_rad(-28.0), 0.0)
	key.light_energy = 1.25
	_preview.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-14.0), deg_to_rad(48.0), 0.0)
	fill.light_energy = 0.5
	_preview.add_child(fill)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(170.0), 0.0)
	rim.light_energy = 0.6
	_preview.add_child(rim)

	_pivot = Node3D.new()
	_preview.add_child(_pivot)
	# Her body from the player's own rig: every wardrobe change reaches this copy too.
	_body = WitchBody.new()
	_pivot.add_child(_body)

	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.near = 0.03
	_preview.add_child(_camera)
	_camera.position = Vector3(0.0, _look.y, _distance)
	_camera.look_at(_look)
	_camera.current = true

	_glass = TextureRect.new()
	_glass.texture = _preview.get_texture()
	_glass.position = GLASS.position
	_glass.size = GLASS.size
	_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_glass)

	# A pad over the glass takes the drag. It sits above the picture, so a drag never
	# reaches the page behind it.
	var pad := Control.new()
	pad.position = GLASS.position
	pad.size = GLASS.size
	pad.mouse_filter = Control.MOUSE_FILTER_STOP
	pad.mouse_default_cursor_shape = Control.CURSOR_DRAG
	pad.tooltip_text = "drag to turn her round"
	pad.gui_input.connect(_on_glass_input)
	_page.add_child(pad)


func _on_glass_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_yaw = wrapf(_yaw - motion.relative.x * 0.012, -PI, PI)
		_pivot.rotation.y = _yaw
		return
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		_release_fields()


func _toggle_close_up() -> void:
	_close_up = not _close_up
	_close_button.text = "whole witch" if _close_up else "close-up"
	_page.queue_redraw()


## ------------------------------------------------------------------ the choices

func _build_choice_buttons() -> void:
	for i in Wardrobe.SKINS.size():
		var entry: Dictionary = Wardrobe.SKINS[i]
		var button := Button.new()
		button.position = Vector2(44.0 + float(i) * 64.0, 472.0)
		button.size = Vector2(50.0, 46.0)
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = String(entry.get("name", ""))
		button.pressed.connect(_on_skin.bind(i))
		_page.add_child(button)
		_skin_buttons.append(button)
	for i in Wardrobe.FACES.size():
		var entry: Dictionary = Wardrobe.FACES[i]
		var button := _make_small_button(String(entry.get("name", "")),
			Vector2(44.0 + float(i) * 136.0, 558.0), 130.0)
		button.pressed.connect(_on_face.bind(i))
		_face_buttons.append(button)
	_refresh_choices()


func _refresh_choices() -> void:
	for i in _skin_buttons.size():
		var entry: Dictionary = Wardrobe.SKINS[i]
		var worn := String(entry.id) == Wardrobe.skin_id()
		var colour: Color = entry.get("colour", Color.WHITE)
		var button := _skin_buttons[i]
		for state in ["normal", "hover", "pressed", "focus"]:
			var border := RULE if worn else (INK if state != "normal" else INK_DIM)
			button.add_theme_stylebox_override(state, _swatch_box(colour, border,
				4 if worn else 2))
	for i in _face_buttons.size():
		var entry: Dictionary = Wardrobe.FACES[i]
		var button := _face_buttons[i]
		var worn := String(entry.id) == Wardrobe.face_id()
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state,
				_field_box(RULE if worn else (INK if state != "normal" else INK_DIM)))
		button.add_theme_color_override("font_color", RULE if worn else INK)


func _on_skin(index: int) -> void:
	var entry: Dictionary = Wardrobe.SKINS[index]
	var name := String(entry.get("name", ""))
	if Wardrobe.equip_skin(String(entry.id)):
		_note = "She has %s skin." % name
	else:
		_note = "That skin did not go on."
	_refresh_choices()
	_page.queue_redraw()


func _on_face(index: int) -> void:
	var entry: Dictionary = Wardrobe.FACES[index]
	var name := String(entry.get("name", ""))
	if Wardrobe.equip_face(String(entry.id)):
		_note = "Her new face: %s." % name
	else:
		_note = "That face did not go on."
	_refresh_choices()
	_page.queue_redraw()


func _make_small_button(text: String, at: Vector2, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 34.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", BookStyle.font())
	button.add_theme_font_size_override("font_size", 17)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state,
			_field_box(RULE if state != "normal" else INK_DIM))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", TITLE)
	button.add_theme_color_override("font_pressed_color", TITLE)
	_page.add_child(button)
	return button


func _swatch_box(colour: Color, border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(12)
	return box


func _make_field(hint: String, at: Vector2) -> LineEdit:
	var field := LineEdit.new()
	field.position = at
	field.size = Vector2(FIELD_WIDTH, FIELD_HEIGHT)
	field.placeholder_text = hint
	field.max_length = Names.MAX_LENGTH
	field.add_theme_font_override("font", BookStyle.font())
	field.add_theme_font_size_override("font_size", 22)
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_uneditable_color", INK_DIM)
	field.add_theme_color_override("font_placeholder_color", INK_DIM)
	field.add_theme_color_override("caret_color", RULE)
	for state in ["normal", "read_only"]:
		field.add_theme_stylebox_override(state, _field_box(INK_DIM))
	field.add_theme_stylebox_override("focus", _field_box(RULE))
	field.text_changed.connect(_on_typed)
	field.text_submitted.connect(_on_submitted)
	field.focus_exited.connect(_refill)
	_page.add_child(field)
	return field


func _field_box(colour: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = FIELD_PAPER
	box.border_color = colour
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 8.0
	box.content_margin_bottom = 8.0
	return box


## ------------------------------------------------------------------ drawing

func _draw_page() -> void:
	var font := BookStyle.font()
	_page.draw_string(font, Vector2(44.0, 52.0), "the mirror", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 40, TITLE)
	_page.draw_string(font, Vector2(46.0, 84.0),
		"a name shows at once · a skin or a face shows on her in the glass",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK_DIM)

	_page.draw_string(font, Vector2(44.0, 126.0), "her name", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 18, INK)
	_page.draw_string(font, Vector2(44.0, 206.0), "an old name", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 18, INK)
	_book_mirror(Vector2(1052.0, 52.0), 28.0)

	BookStyle.wobble_line(_page, Vector2(44.0, 302.0), Vector2(584.0, 302.0), RULE, 1.5, 51)

	_page.draw_string(font, Vector2(44.0, 336.0), "the cat's name", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 18, INK)

	BookStyle.wobble_line(_page, Vector2(44.0, 432.0), Vector2(584.0, 432.0), RULE, 1.5, 53)

	_page.draw_string(font, Vector2(44.0, 462.0), "her skin", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 18, INK)
	_page.draw_string(font, Vector2(44.0, 548.0), "her face", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 18, INK)

	if not _note.is_empty():
		_page.draw_string(font, Vector2(44.0, 622.0), _note, HORIZONTAL_ALIGNMENT_LEFT,
			520.0, 19, RULE)
	_page.draw_string(font, Vector2(44.0, 654.0),
		"Esc or Space closes the mirror · she keeps this look for the next visit",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK_DIM)

	_draw_glass_frame()
	_page.draw_string(font, Vector2(790.0, 604.0),
		"drag the glass, or A and D, to turn her", HORIZONTAL_ALIGNMENT_LEFT, 286.0, 15,
		INK_DIM)


func _draw_glass_frame() -> void:
	## A hand-drawn mirror frame: a pale sheet of glass and a wobbly rim.
	BookStyle.fill_rect(_page, GLASS, Color(GLASS_TINT, 0.92), 26.0, 57, 1.0)
	BookStyle.wobble_rect(_page, GLASS.grow(4.0), INK, 3.0, 59, 28.0)
	BookStyle.wobble_rect(_page, GLASS, INK_DIM, 1.2, 61, 26.0)
	# two pencil highlights, the way a mirror is drawn in a picture book
	for i in 2:
		var from := GLASS.position + Vector2(26.0 + float(i) * 14.0, 40.0 + float(i) * 16.0)
		_page.draw_line(from, from + Vector2(-14.0, 44.0), Color(1, 1, 1, 0.55), 4.0)
		_page.draw_line(from + Vector2(-7.0, 47.0), from + Vector2(-16.0, 76.0),
			Color(1, 1, 1, 0.35), 3.0)
	# a small sparkle in each top corner
	for side in [0.0, 1.0]:
		var at := Vector2(GLASS.position.x + 26.0 + side * (GLASS.size.x - 52.0),
			GLASS.position.y + 26.0)
		for arm in 2:
			var d := Vector2(9.0, 0.0).rotated(float(arm) * PI * 0.5)
			_page.draw_line(at - d, at + d, Color(1, 1, 1, 0.7), 2.0)


func _book_mirror(centre: Vector2, radius: float) -> void:
	## A little hand mirror in the corner, drawn the way the book draws everything.
	_page.draw_circle(centre, radius, GLASS_TINT)
	BookStyle.scribble_ring(_page, centre, Vector2(radius, radius), INK, 2.0, 61)
	BookStyle.scribble_ring(_page, centre, Vector2(radius - 7.0, radius - 7.0), INK_DIM,
		1.2, 63)
	_page.draw_line(centre + Vector2(0.0, radius), centre + Vector2(0.0, radius + 26.0),
		INK, 4.0)
	for side in [-1.0, 1.0]:
		var x := centre.x + float(side) * radius * 0.4
		_page.draw_line(Vector2(x, centre.y - radius * 0.6),
			Vector2(x - 10.0, centre.y - radius * 0.25), Color(1, 1, 1, 0.7), 3.0)
		_page.draw_line(Vector2(x - 10.0, centre.y - radius * 0.25),
			Vector2(x - 16.0, centre.y + radius * 0.05), Color(1, 1, 1, 0.5), 2.0)


## ------------------------------------------------------------------ the names

func _fill_offers() -> void:
	## Each opening shows a new handful of old names, never the same as before.
	for i in range(_names_box.item_count - 1, 0, -1):
		_names_box.remove_item(i)
	_offers = Names.offer_names()
	for name_text in _offers:
		_names_box.add_item(String(name_text))
	_names_box.select(0)


func _refill() -> void:
	_filling = true
	_witch_field.text = Names.witch
	_cat_field.text = Names.cat
	_names_box.select(0)
	_filling = false
	_update_note()


func _update_note() -> void:
	_note = "She is %s, and the cat is %s." % [Names.witch, Names.cat]
	if _page != null:
		_page.queue_redraw()


func _on_typed(_text: String) -> void:
	if _filling:
		return
	Names.set_witch_name(_witch_field.text, false)
	Names.set_cat_name(_cat_field.text, false)
	_update_note()


func _on_submitted(_text: String) -> void:
	_on_typed("")
	_refill()


func _release_fields() -> void:
	_witch_field.release_focus()
	_cat_field.release_focus()


func _on_page_input(event: InputEvent) -> void:
	## A click on the paper lets the fields go, so Space closes the page again.
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_release_fields()


func _on_suggestion(index: int) -> void:
	if _filling or index <= 0 or index > _offers.size():
		return
	_witch_field.text = String(_offers[index - 1])
	_witch_field.caret_column = _witch_field.text.length()
	_names_box.select(0)
	_on_typed("")


## ------------------------------------------------------------------ each frame

func _process(delta: float) -> void:
	if not _open or _camera == null:
		return
	var turn := 0.0
	if Input.is_action_pressed("move_left"):
		turn += 1.0
	if Input.is_action_pressed("move_right"):
		turn -= 1.0
	if turn != 0.0:
		_yaw = wrapf(_yaw + turn * TURN_SPEED * delta, -PI, PI)
	_pivot.rotation.y = _yaw
	# the body breathes and shifts its weight, so the glass is not a still picture
	_body.animate(delta, 0.0, true, false)

	var look := Vector3(0.0, 0.74, 0.0) if _close_up else Vector3(0.0, 0.56, 0.0)
	var distance := 0.9 if _close_up else 1.85
	var ease := clampf(delta * 9.0, 0.0, 1.0)
	_look = _look.lerp(look, ease)
	_distance = lerpf(_distance, distance, ease)
	_camera.position = Vector3(0.0, _look.y, _distance)
	_camera.look_at(_look)


## ------------------------------------------------------------------ opening and closing

func _input(event: InputEvent) -> void:
	if not _open:
		return
	# A dialog over the page takes the keys, so Esc never closes both at once.
	if Dialog.any_open(get_tree()):
		return
	if event.is_action_pressed("pause"):
		close()
		get_viewport().set_input_as_handled()
		return
	# A field keeps the letter keys to itself while it has the caret.
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is OptionButton:
		return
	if event.is_action_pressed("use") or event.is_action_pressed("spellbook"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	_fill_offers()
	_refill()
	_refresh_choices()
	_yaw = 0.0
	if _pivot != null:
		_pivot.rotation.y = 0.0
	_close_up = false
	_close_button.text = "close-up"
	if _preview != null:
		_preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_page.queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player != null and player.caster != null:
		player.caster.suppressed = true
	Engine.time_scale = 1.0
	get_tree().paused = true


func close() -> void:
	if not _open:
		return
	_on_typed("")
	Names.save_names()
	_release_fields()
	if _preview != null:
		_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_open = false
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	if player != null and player.caster != null:
		player.caster.suppressed = false
	if not GameState.finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	GameState.toast.emit("She is %s, and the cat is %s." % [Names.witch, Names.cat])
