class_name ShieldStickers extends Control
## The row of shield stickers in her book, under the heart containers. Each shield is a
## card with a slot for one colour glitter sticker, and the colour in a shield is one of
## her affinities. Like a heart container card it is never dragged into a potion. A
## shield sticker she finds adds one more card.

signal sticker_dropped(slot: ShieldSlot, sticker: SpellSticker)

const CARD_GAP := 10.0
const CARD_FIRST_X := 250.0

var slots: Array[ShieldSlot] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.shields_changed.connect(_sync_count)


func _sync_count() -> void:
	## A shield sticker she finds adds one empty card. A colour set in a card changes it
	## in place, so the sticker already in that card stays where it is.
	var want := GameState.shield_colours.size()
	while slots.size() > want:
		var gone: ShieldSlot = slots.pop_back()
		remove_child(gone)
		gone.queue_free()
	while slots.size() < want:
		_add_slot(slots.size())
	queue_redraw()


func rebuild(colours: Array[int]) -> void:
	## Build the row again from the saved shield colours, for the book opening.
	for gone in slots:
		if is_instance_valid(gone):
			remove_child(gone)
			gone.queue_free()
	slots.clear()
	for i in colours.size():
		_add_slot(i)
		var colour: int = colours[i]
		if colour >= 0:
			var sticker := SpellSticker.new()
			sticker.setup(SpellSticker.Kind.GLITTER, colour)
			slots[i].add_child(sticker)
			slots[i].attach(sticker)
	queue_redraw()


func _add_slot(index: int) -> void:
	var slot := ShieldSlot.new()
	slot.index = index
	slot.position = Vector2(CARD_FIRST_X + float(index) * (ShieldSlot.CARD_SIZE.x + CARD_GAP), 0.0)
	slot.size = ShieldSlot.CARD_SIZE
	slot.sticker_dropped.connect(_on_slot_drop)
	add_child(slot)
	slots.append(slot)


func _on_slot_drop(slot: ShieldSlot, sticker: SpellSticker) -> void:
	sticker_dropped.emit(slot, sticker)


func _affinity_hint() -> String:
	## What the colours in her shields do, or what to drop in an empty shield.
	var affinities := GameState.shield_affinities()
	if affinities.is_empty():
		return "drop red, blue, yellow or green glitter in a shield: that colour does half, its counter does double"
	var parts: Array[String] = []
	for colour in affinities:
		var colour_name := SpellSpec.glitter_name(colour).to_lower()
		var weak_name := SpellSpec.glitter_name(ReactionTable.affinity_weak_element(colour)).to_lower()
		parts.append("%s: half %s, double %s, no %s" % [
			colour_name, colour_name, weak_name, ReactionTable.affinity_status(colour)])
	return "; ".join(parts)


func _draw() -> void:
	var font := BookStyle.font()
	draw_string(font, Vector2(0.0, 22.0), "SHIELD STICKERS", HORIZONTAL_ALIGNMENT_LEFT,
		220.0, 14, Color(0.45, 0.28, 0.3))
	draw_string(font, Vector2(0.0, 40.0), "one colour each", HORIZONTAL_ALIGNMENT_LEFT,
		220.0, 12, Color(0.55, 0.44, 0.45))
	var cards := maxi(GameState.shield_colours.size(), 1)
	var hint_x := CARD_FIRST_X + float(cards) * (ShieldSlot.CARD_SIZE.x + CARD_GAP) - CARD_GAP + 18.0
	var hint_width := size.x - hint_x
	if hint_width < 80.0:
		return
	if GameState.shield_colours.is_empty():
		draw_string(font, Vector2(CARD_FIRST_X, 36.0), "none yet — one is hidden in a big prize",
			HORIZONTAL_ALIGNMENT_LEFT, 500.0, 14, Color(0.58, 0.5, 0.47))
		return
	draw_string(font, Vector2(hint_x, 35.0), _affinity_hint(), HORIZONTAL_ALIGNMENT_LEFT,
		hint_width, 13, Color(0.36, 0.29, 0.34))
