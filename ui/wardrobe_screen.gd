class_name WardrobeScreen extends CanvasLayer
## Her wardrobe: every dress, every hat and every hairstyle in one page. A piece she has
## is worn with a click; a piece she has not is grey, and the line under it says what
## earns it.
##
## The page pauses the room, like the spellbook, and it closes with Esc or Space. The main
## scene puts its player in before it opens; the bedroom opens it from the wardrobe.

const PAGE := Rect2(240.0, 110.0, 1120.0, 680.0)
const COLUMN_X := [40.0, 400.0, 760.0]
const ROW_TOP := 158.0
const ROW_HEIGHT := 78.0
const ROW_WIDTH := 344.0
const ROW_BOX := 66.0

const INK := Color(0.3, 0.23, 0.26)
const INK_DIM := Color(0.52, 0.46, 0.47)
const RULE := Color(0.85, 0.35, 0.45)
const WON := Color(0.32, 0.5, 0.3)
const SKIN := Color(0.95, 0.8, 0.66)

var player: Girl

var _open := false
var _page: Control
var _note := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 7
	visible = false
	add_to_group("wardrobe_screen")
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
	# page's own text and leave a blank sheet.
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


## ------------------------------------------------------------------ drawing

func _draw_page() -> void:
	var font := BookStyle.font()
	_page.draw_string(font, Vector2(44.0, 58.0), "her wardrobe",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.72, 0.24, 0.36))
	_page.draw_string(font, Vector2(46.0, 88.0),
		"click a dress, a hat or a hairstyle to wear it · it changes on her at once",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK_DIM)
	for i in 3:
		var head: String = ["DRESSES", "HATS", "HAIRSTYLES"][i]
		_page.draw_string(font, Vector2(COLUMN_X[i] + 4.0, 132.0), head,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK_DIM)

	for i in Wardrobe.DRESSES.size():
		_draw_dress_row(i, font)
	for i in Wardrobe.HATS.size():
		_draw_hat_row(i, font)
	for i in Wardrobe.HAIR.size():
		_draw_hair_row(i, font)

	if not _note.is_empty():
		_page.draw_string(font, Vector2(44.0, 566.0), _note, HORIZONTAL_ALIGNMENT_LEFT,
			760.0, 17, RULE)
	_page.draw_string(font, Vector2(44.0, 626.0),
		"Esc or Space closes the wardrobe · toad every enemy in a level to earn the next pieces",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK_DIM)


func _draw_dress_row(index: int, font: Font) -> void:
	var entry: Dictionary = Wardrobe.DRESSES[index]
	var id := String(entry.id)
	var box := _row_rect(0, index)
	var cloth: Color = entry.cloth
	var trim: Color = entry.trim
	var c := box.position + Vector2(34.0, 30.0)
	# a swatch of the dress: a bodice and a skirt
	_page.draw_circle(c, 21.0, cloth)
	_page.draw_arc(c, 21.0, 0.0, TAU, 24, trim, 3.0)
	_page.draw_colored_polygon(PackedVector2Array([
		box.position + Vector2(24.0, 40.0),
		box.position + Vector2(44.0, 40.0),
		box.position + Vector2(52.0, 62.0),
		box.position + Vector2(16.0, 62.0),
	]), cloth)
	_page.draw_line(box.position + Vector2(16.0, 62.0), box.position + Vector2(52.0, 62.0),
		trim, 3.0)
	_row_text(box, font, String(entry.name), id, id == Wardrobe.dress_id())


func _draw_hat_row(index: int, font: Font) -> void:
	var entry: Dictionary = Wardrobe.HATS[index]
	var id := String(entry.id)
	var box := _row_rect(1, index)
	var cloth: Color = entry.cloth
	var band: Color = entry.band
	var style := int(entry.style)
	# a small hat of the same shape as the one she wears
	var centre := box.position + Vector2(34.0, 44.0)
	if style == 1:
		_page.draw_line(centre + Vector2(-24.0, 6.0), centre + Vector2(24.0, 6.0), cloth, 5.0)
		_page.draw_colored_polygon(PackedVector2Array([
			centre + Vector2(-14.0, 6.0), centre + Vector2(14.0, 6.0),
			centre + Vector2(9.0, -14.0), centre + Vector2(-9.0, -14.0),
		]), cloth)
	else:
		_page.draw_line(centre + Vector2(-18.0, 6.0), centre + Vector2(18.0, 6.0), cloth, 5.0)
		_page.draw_colored_polygon(PackedVector2Array([
			centre + Vector2(-12.0, 6.0), centre + Vector2(12.0, 6.0),
			centre + Vector2(3.0, -22.0),
		]), cloth)
	_page.draw_line(centre + Vector2(-10.0, 2.0), centre + Vector2(10.0, 2.0), band, 3.0)
	if style == 2:
		_page.draw_circle(centre + Vector2(3.0, -25.0), 3.0, Color(0.95, 0.9, 0.7))
	_row_text(box, font, String(entry.name), id, id == Wardrobe.hat_id())


func _draw_hair_row(index: int, font: Font) -> void:
	var entry: Dictionary = Wardrobe.HAIR[index]
	var id := String(entry.id)
	var box := _row_rect(2, index)
	var colour: Color = entry.colour
	var style := int(entry.style)
	var face := box.position + Vector2(34.0, 34.0)
	# a head with the hair of this style
	_page.draw_circle(face, 17.0, colour)
	_page.draw_circle(face + Vector2(0.0, 6.0), 13.0, SKIN)
	if style == 1:
		for side in [-1.0, 1.0]:
			var x := face.x + float(side) * 16.0
			_page.draw_line(Vector2(x, face.y - 4.0), Vector2(x + float(side) * 2.0, face.y + 24.0),
				colour, 6.0)
			_page.draw_circle(Vector2(x + float(side) * 2.0, face.y + 24.0), 4.0,
				Color(0.82, 0.72, 0.46))
	elif style == 2:
		_page.draw_circle(face + Vector2(0.0, -20.0), 8.0, colour)
	elif style == 3:
		for side in [-1.0, 1.0]:
			_page.draw_circle(face + Vector2(float(side) * 15.0, 2.0), 8.0, colour)
	else:
		for side in [-1.0, 1.0]:
			var x := face.x + float(side) * 15.0
			_page.draw_line(Vector2(x, face.y - 2.0), Vector2(x + float(side) * 3.0, face.y + 22.0),
				colour, 5.0)
	_row_text(box, font, String(entry.name), id, id == Wardrobe.hair_id())


func _row_text(box: Rect2, font: Font, name: String, id: String, worn: bool) -> void:
	_page.draw_string(font, box.position + Vector2(70.0, 32.0), name,
		HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 76.0, 21, INK)
	var status := ""
	var tint := INK_DIM
	if worn:
		status = "wearing it"
		tint = WON
	elif Wardrobe.is_unlocked(id):
		status = "click to wear it"
	else:
		status = "locked · " + Wardrobe.goal_text(id)
	_page.draw_string(font, box.position + Vector2(70.0, 54.0), status,
		HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 76.0, 13, tint)
	if worn:
		# a small ring right after the name she is wearing
		var name_width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		BookStyle.scribble_ring(_page, box.position + Vector2(70.0 + name_width + 14.0, 24.0),
			Vector2(8.0, 8.0), RULE, 2.0, 71)


## ------------------------------------------------------------------ choosing

func _row_rect(column: int, index: int) -> Rect2:
	return Rect2(float(COLUMN_X[column]), ROW_TOP + float(index) * ROW_HEIGHT, ROW_WIDTH,
		ROW_BOX)


func _on_page_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	for column in 3:
		var list: Array = [Wardrobe.DRESSES, Wardrobe.HATS, Wardrobe.HAIR][column]
		for i in list.size():
			if _row_rect(column, i).has_point(button.position):
				_pick(column, i)
				return


func _pick(column: int, index: int) -> void:
	var list: Array = [Wardrobe.DRESSES, Wardrobe.HATS, Wardrobe.HAIR][column]
	var entry: Dictionary = list[index]
	var id := String(entry.id)
	var name := String(entry.name)
	if not Wardrobe.is_unlocked(id):
		_note = "Still locked. To earn it, %s." % Wardrobe.goal_text(id)
		_page.queue_redraw()
		return
	if column == 0:
		Wardrobe.equip_dress(id)
	elif column == 1:
		Wardrobe.equip_hat(id)
	else:
		Wardrobe.equip_hair(id)
	_note = "She is wearing the %s." % name
	_page.queue_redraw()


## ------------------------------------------------------------------ opening and closing

func _input(event: InputEvent) -> void:
	if not _open:
		return
	# A dialog over the page takes the keys, so Esc never closes both at once.
	if Dialog.any_open(get_tree()):
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("use") \
			or event.is_action_pressed("spellbook"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	if _open or player == null:
		return
	_open = true
	_note = ""
	visible = true
	_page.queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if player.caster != null:
		player.caster.suppressed = true
	Engine.time_scale = 1.0
	get_tree().paused = true


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0
	if player != null and player.caster != null:
		player.caster.suppressed = false
	if not GameState.finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
