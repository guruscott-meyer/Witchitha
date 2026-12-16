class_name Spellbook extends CanvasLayer
## §5.6: her spiral notebook. Esc or Space opens it and pauses the chapter — it is the
## menu. Holding Tab opens the same book on 25% time, so a sticker can be
## picked while a goblin closes in.
##
## One potion vial for each bottle she has found (she starts with one and can hold
## four), with a stack of three sticker spaces under each. Drag a sticker from the
## shoebox into a stack: the stack sorts itself, glitter then carrier then twist.
## Drag one back to the shoebox to put it away.
##
## The shoebox holds the glitter colours and the carrier and twist stickers she has
## found. The greybox demo starts with Silver glitter and Pinch of Salt only. A sticker
## is never used up.
##
## The book has two pages: the stickers, and the options (mouse, sound, reticle). Esc is
## the only pause key. Esc or Space opens and closes the book.

## A sticker left its box or a stack and landed in a potion stack. The tutorial waits
## for this, so it can tell her to put the first sticker down.
signal sticker_placed(kind: int, value: int)
## The book is shut again, by Esc, by Space or by Tab.
signal closed

const SLOW_SCALE := 0.25
const PAGE := Rect2(200.0, 126.0, 1200.0, 720.0)
const VIAL_SIZE := Vector2(74.0, 92.0)
## Three one-inch stickers in a pile taller than the old cards, so the page is
## measured out again: vial, pile, shoebox, hearts, one line of text.
const STACK_SIZE := Vector2(208.0, 208.0)
const BOX_RECT := Rect2(24.0, 396.0, 1152.0, 228.0)
const COLUMN_WIDTH := 264.0
const COLUMN_STEP := 288.0
const SLOT_COUNT := 4

var player: Girl
var stacks: Array[RecipeStack] = []
var stack_recipes: Array[Vector3i] = []
var selected := 0
var box: Shoebox
var hearts: HeartContainers

var _open := false
var _pauses := false
var _syncing := false

var _vials: Array[PotionVial] = []
var _captions: Array[Label] = []
var _info: Label
var _hint: Label
var _stickers_tab: HandTab
var _options_tab: HandTab
var _sticker_page: Control
var _options_page: OptionsPage
var _page := 0
var _note: NewStickerNote
var _new_sticker: SpellSticker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	visible = false
	add_to_group("spellbook")
	GameState.new_sticker_found.connect(_on_new_sticker_found)
	_build()


func _on_new_sticker_found(kind: int, value: int) -> void:
	## Picking up a new sticker opens the book at once, so she sees what she found,
	## and a note rings the new sticker. Heart stickers never send this signal.
	if GameState.finished or not GameState.running:
		return
	if not _open:
		open(true)
	if not _open:
		return
	show_page(0)
	var sticker := find_sticker(_sticker_kind(kind), value)
	if sticker == null:
		return
	_clear_note()
	_note = NewStickerNote.new()
	_note.position = Vector2.ZERO
	_note.size = PAGE.size
	_note.dismissed.connect(_clear_note)
	_sticker_page.add_child(_note)
	var to_page := _sticker_page.get_global_transform().affine_inverse()
	var box_rect := sticker.get_global_rect()
	_note.aim(to_page * box_rect.get_center(), box_rect.size)
	_new_sticker = sticker
	_refresh()


func _sticker_kind(pocket_kind: int) -> int:
	## The pocket numbers its stickers in another order, so translate before the look.
	match pocket_kind:
		ComponentPocket.KIND_CARRIER:
			return SpellSticker.Kind.CARRIER
		ComponentPocket.KIND_TWIST:
			return SpellSticker.Kind.TWIST
		_:
			return SpellSticker.Kind.GLITTER


func _clear_note() -> void:
	if _note != null and is_instance_valid(_note):
		_note.queue_free()
	_note = null
	_new_sticker = null


func noted_sticker() -> SpellSticker:
	## The sticker the open note points at, or null when there is no note.
	return _new_sticker


func note_text() -> String:
	## What the open note says, or an empty line when no note is up.
	return NewStickerNote.MESSAGE if _new_sticker != null else ""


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

	var panel := Panel.new()
	panel.position = PAGE.position
	panel.size = PAGE.size
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	root.add_child(panel)

	# The page is one rough sheet of paper, drawn under everything else.
	var paper := PaperSheet.new()
	paper.position = Vector2.ZERO
	paper.size = PAGE.size
	panel.add_child(paper)

	var title := _label(panel, Vector2(36.0, 4.0), Vector2(500.0, 50.0), "my spellbook", 38, Color(0.2, 0.15, 0.25))
	title.add_theme_color_override("font_color", Color(0.72, 0.24, 0.36))
	_hint = _label(panel, Vector2(36.0, 48.0), Vector2(800.0, 20.0),
		"drag a sticker into a stack — it sorts itself: glitter, carrier, twist",
		14, Color(0.48, 0.42, 0.44))
	_sticker_page = Control.new()
	_sticker_page.position = Vector2.ZERO
	_sticker_page.size = PAGE.size
	_sticker_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_sticker_page)

	for i in SLOT_COUNT:
		var col_x: float = 24.0 + float(i) * COLUMN_STEP
		var caption := _label(panel, Vector2(col_x, 68.0), Vector2(COLUMN_WIDTH, 16.0),
			"POTION %d" % (i + 1), 12, Color(0.55, 0.49, 0.5))
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_captions.append(caption)

		var vial := PotionVial.new()
		vial.index = i
		vial.position = Vector2(col_x + (COLUMN_WIDTH - VIAL_SIZE.x) * 0.5, 86.0)
		vial.size = VIAL_SIZE
		vial.clicked.connect(select_stack)
		_sticker_page.add_child(vial)
		_vials.append(vial)

		var stack := RecipeStack.new()
		stack.index = i
		stack.position = Vector2(col_x + (COLUMN_WIDTH - STACK_SIZE.x) * 0.5, 182.0)
		stack.size = STACK_SIZE
		stack.picked.connect(select_stack)
		stack.sticker_dropped.connect(_on_stack_drop)
		_sticker_page.add_child(stack)
		stacks.append(stack)
		stack_recipes.append(Vector3i(-1, -1, -1))

	box = Shoebox.new()
	box.position = BOX_RECT.position
	box.size = BOX_RECT.size
	box.sticker_dropped.connect(_on_box_drop)
	_sticker_page.add_child(box)

	# The heart containers sit under the shoebox. They are cards, not stickers: they
	# never go into a potion, so they are drawn rather than dragged.
	hearts = HeartContainers.new()
	hearts.position = Vector2(24.0, 632.0)
	hearts.size = Vector2(1152.0, 58.0)
	_sticker_page.add_child(hearts)

	_info = _label(_sticker_page, Vector2(24.0, 692.0), Vector2(1152.0, 22.0), "", 15, Color(0.28, 0.22, 0.26))

	_options_page = OptionsPage.new()
	_options_page.position = Vector2.ZERO
	_options_page.size = PAGE.size
	panel.add_child(_options_page)

	# The tabs sit above both pages so a click always switches the page.
	_stickers_tab = _tab(panel, "stickers", 0, Vector2(PAGE.size.x - 260.0, 18.0))
	_options_tab = _tab(panel, "options", 1, Vector2(PAGE.size.x - 140.0, 18.0))
	GameState.potions_changed.connect(_refresh_bottles)
	GlitterPouch.changed.connect(_refresh_glitter)
	_refresh_bottles()
	show_page(0)


func _refresh_bottles() -> void:
	## One page per bottle she owns. A bottle she has not found has no vial and no
	## sticker spaces, so the book only shows what she can build in.
	var owned := GameState.potions
	for i in SLOT_COUNT:
		var held := i < owned
		_captions[i].visible = held
		_vials[i].visible = held
		stacks[i].visible = held
	if selected >= owned:
		selected = owned - 1


func _tab(panel: Control, text: String, index: int, at: Vector2) -> HandTab:
	var tab := HandTab.new()
	tab.text = text
	tab.position = at
	tab.picked.connect(show_page.bind(index))
	panel.add_child(tab)
	return tab


func show_page(index: int) -> void:
	var changed := _page != clampi(index, 0, 1)
	_page = clampi(index, 0, 1)
	_sticker_page.visible = _page == 0
	_options_page.visible = _page == 1
	if _page == 0:
		_hint.text = "drag a sticker into a stack — it sorts itself: glitter, carrier, twist"
	else:
		_hint.text = "changes save at once · close the book with Esc or Space to go back to the chapter"
	_style_tab(_stickers_tab, _page == 0)
	_style_tab(_options_tab, _page == 1)
	if _page == 1:
		_options_page.refresh()
	if changed:
		DestructionManager.page_turn()


func _style_tab(tab: HandTab, chosen: bool) -> void:
	tab.chosen = chosen
	tab.queue_redraw()


func page_index() -> int:
	return _page


func options_page() -> OptionsPage:
	return _options_page


func _label(panel: Control, at: Vector2, box_size: Vector2, text: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.size = box_size
	label.clip_text = false
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return label


## ------------------------------------------------------------------ the book

func _load() -> void:
	# A potion keeps the stickers it was given, so the stacks are never cleared here.
	for i in SLOT_COUNT:
		stack_recipes[i] = stacks[i].recipe()
	# Every colour sticker she has found goes in the book, and every carrier and twist
	# she has found. The demo starts with Silver and Pinch of Salt only.
	for colour in ComponentPocket.found_glitter:
		_ensure_sticker(SpellSticker.Kind.GLITTER, colour)
	for carrier in ComponentPocket.found_carriers:
		_ensure_sticker(SpellSticker.Kind.CARRIER, carrier)
	for twist in ComponentPocket.found_twists:
		_ensure_sticker(SpellSticker.Kind.TWIST, twist)
	hearts.queue_redraw()
	_sync_caster()


func _ensure_sticker(kind: int, value: int) -> void:
	if find_sticker(kind, value) == null:
		box.place(_make_sticker(kind, value))


func _make_sticker(kind: int, value: int) -> SpellSticker:
	var sticker := SpellSticker.new()
	sticker.setup(kind, value)
	sticker.clicked.connect(_on_sticker_clicked)
	return sticker


func set_hint(text: String) -> void:
	## One line at the top of the sticker page. The tutorial uses it for its own step.
	if _hint != null:
		_hint.text = text


func _on_sticker_clicked(sticker: SpellSticker) -> void:
	var parent := sticker.get_parent()
	if parent is RecipeStack:
		select_stack((parent as RecipeStack).index)


func _write_recipe(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	var recipe: Vector3i = stacks[index].recipe()
	stack_recipes[index] = recipe
	if recipe.x >= 0 and recipe.y >= 0:
		GameState.recipes[index] = Vector3i(recipe.x, recipe.y, maxi(recipe.z, 0))


func _refresh() -> void:
	if _vials.is_empty():
		return
	for i in SLOT_COUNT:
		var recipe: Vector3i = stack_recipes[i]
		_vials[i].set_recipe(recipe, i == selected)
		stacks[i].selected = i == selected
		stacks[i].queue_redraw()
	_refresh_glitter()
	_refresh_info()


func _refresh_glitter() -> void:
	## Each phial writes how much glitter of its own colour is left in the jars.
	if _vials.is_empty() or stack_recipes.is_empty():
		return
	for i in SLOT_COUNT:
		var colour: int = stack_recipes[i].x
		_vials[i].set_amount(GlitterPouch.count(colour) if colour >= 0 else -1)


func glitter_shown(index: int) -> int:
	## The number one phial shows, for a check and for reading the page.
	if index < 0 or index >= _vials.size():
		return -1
	return _vials[index].amount


func _refresh_info() -> void:
	var recipe: Vector3i = stack_recipes[selected]
	if recipe.x < 0 or recipe.y < 0:
		_info.text = "Potion %d is empty. Drag a glitter and a carrier into its stack." % (selected + 1)
	else:
		var data := SpellResolver.resolve(recipe.x, recipe.y, maxi(recipe.z, 0))
		var text := "Potion %d: %s · %d damage — costs %d %s glitter" % [
			selected + 1, data.label(), int(data.damage), SpellSpec.SPELL_COST, SpellSpec.glitter_name(recipe.x)]
		if recipe.z > 0:
			text += ", plus the %s twist sticker" % SpellSpec.twist_name(recipe.z).to_lower()
		if GlitterPouch.colour_for_cast(recipe.x) < 0:
			text += ". The jars are empty."
		_info.text = text


## ------------------------------------------------------------------ moving stickers

func _on_stack_drop(stack: RecipeStack, sticker: SpellSticker) -> void:
	move_sticker_to_stack(sticker, stack.index)
	DestructionManager.sticker_place()


func _on_box_drop(sticker: SpellSticker) -> void:
	move_sticker_to_box(sticker)


func move_sticker_to_stack(sticker: SpellSticker, index: int) -> void:
	if sticker == null or index < 0 or index >= SLOT_COUNT or index >= GameState.potions:
		return
	var target: RecipeStack = stacks[index]
	var slot: int = sticker.kind
	var displaced: SpellSticker = target.slot_sticker(slot)
	if displaced == sticker:
		select_stack(index)
		return
	var parent := sticker.get_parent()
	var source_stack: RecipeStack = null
	if parent is RecipeStack:
		source_stack = parent as RecipeStack
		source_stack.take(sticker)
	elif parent is Shoebox:
		box.release(sticker)
	if displaced != null:
		target.take(displaced)
		if source_stack != null and source_stack != target and source_stack.slot_sticker(slot) == null:
			source_stack.attach(displaced)
		else:
			box.place(displaced)
	target.attach(sticker)
	_write_recipe(index)
	if source_stack != null and source_stack != target:
		_write_recipe(source_stack.index)
	select_stack(index)
	sticker_placed.emit(sticker.kind, sticker.value)


func move_sticker_to_box(sticker: SpellSticker) -> void:
	if sticker == null:
		return
	var parent := sticker.get_parent()
	if parent is RecipeStack:
		var stack := parent as RecipeStack
		stack.take(sticker)
		_write_recipe(stack.index)
		box.place(sticker)
		_refresh()
	elif parent == null:
		box.place(sticker)
		_refresh()


func find_sticker(kind: int, value: int) -> SpellSticker:
	for sticker in box.stickers():
		if sticker.kind == kind and sticker.value == value:
			return sticker
	for stack in stacks:
		for slot in 3:
			var held: SpellSticker = stack.slot_sticker(slot)
			if held != null and held.kind == kind and held.value == value:
				return held
	return null


func move_value_to_stack(index: int, kind: int, value: int) -> bool:
	var sticker := find_sticker(kind, value)
	if sticker == null:
		return false
	move_sticker_to_stack(sticker, index)
	return true


func sticker_total() -> int:
	var total := box.stickers().size()
	for stack in stacks:
		total += stack.count()
	return total


func stickers_of_kind(kind: int) -> int:
	var total := 0
	for sticker in box.stickers():
		if sticker.kind == kind:
			total += 1
	for stack in stacks:
		for slot in 3:
			var held: SpellSticker = stack.slot_sticker(slot)
			if held != null and held.kind == kind:
				total += 1
	return total


func stack_recipe(index: int) -> Vector3i:
	if index < 0 or index >= SLOT_COUNT:
		return Vector3i(-1, -1, -1)
	return stack_recipes[index]


## ------------------------------------------------------------------ choosing and casting

func select_stack(index: int) -> void:
	var owned := clampi(GameState.potions, 1, SLOT_COUNT)
	if not _open:
		selected = clampi(index, 0, owned - 1)
		return
	selected = ((index % owned) + owned) % owned
	_sync_caster()
	_refresh()


func _sync_caster() -> void:
	if player == null or player.caster == null:
		return
	var recipe: Vector3i = stack_recipes[selected]
	_syncing = true
	player.caster.potion = selected
	if recipe.x >= 0:
		player.caster.glitter = recipe.x
	if recipe.y >= 0:
		player.caster.carrier = recipe.y
	player.caster.twist = recipe.z if recipe.z >= 0 else SpellSpec.Twist.NONE
	player.caster.selection_changed.emit()
	_syncing = false


func _on_selection_changed() -> void:
	if not _open or _syncing or player == null or player.caster == null:
		return
	var caster := player.caster
	_syncing = true
	move_value_to_stack(selected, SpellSticker.Kind.GLITTER, caster.glitter)
	move_value_to_stack(selected, SpellSticker.Kind.CARRIER, caster.carrier)
	if caster.twist != SpellSpec.Twist.NONE:
		move_value_to_stack(selected, SpellSticker.Kind.TWIST, caster.twist)
	_syncing = false
	_refresh()


## ------------------------------------------------------------------ opening and closing

func is_open() -> bool:
	return _open


func _input(event: InputEvent) -> void:
	# A dialog takes the keys: Esc reads the line, so it must not shut the book under it.
	if Dialog.any_open(get_tree()):
		return
	if event.is_action_pressed("pause") or (_open and event.is_action_pressed("use")):
		if _open:
			close()
		else:
			open(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("spellbook"):
		if _open:
			close()
		else:
			open(false)
		get_viewport().set_input_as_handled()
	elif event.is_action_released("spellbook") and _open and not _pauses:
		close()
	elif _open and _page == 0 and event.is_action_pressed("potion_next"):
		select_stack(selected + 1)
		get_viewport().set_input_as_handled()
	elif _open and _page == 0 and event.is_action_pressed("potion_prev"):
		select_stack(selected - 1)
		get_viewport().set_input_as_handled()
	elif _open and _page == 0:
		for i in GameState.potions:
			if event.is_action_pressed("potion_%d" % (i + 1)):
				select_stack(i)
				get_viewport().set_input_as_handled()
				return


func open(pauses: bool = true) -> void:
	if _open or player == null or player.caster == null or GameState.finished:
		return
	_connect_caster()
	selected = player.caster.potion
	_load()
	_open = true
	_pauses = pauses
	visible = true
	show_page(0)
	_refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.caster.suppressed = true
	DestructionManager.book_open()
	if pauses:
		Engine.time_scale = 1.0
		get_tree().paused = true
	else:
		Engine.time_scale = SLOW_SCALE


func close() -> void:
	if not _open:
		return
	_clear_note()
	_open = false
	visible = false
	Settings.save_settings()
	DestructionManager.book_close()
	get_tree().paused = false
	Engine.time_scale = 1.0
	if player != null and player.caster != null:
		player.caster.suppressed = false
	if not GameState.finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _connect_caster() -> void:
	if player == null or player.caster == null:
		return
	if not player.caster.selection_changed.is_connected(_on_selection_changed):
		player.caster.selection_changed.connect(_on_selection_changed)
