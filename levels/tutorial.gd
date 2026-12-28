class_name Tutorial extends Node
## The opening chapter, from her bedroom to the playground.
##
## It is a straight list of beats, one after another: Space at her bedroom door, the
## cat works the hallway shelf and each thing she knocks down is picked up at once,
## the goblins on the stairs, the soup in the kitchen, the goblins there, the back
## door, the yard full of goblins, the two fences, and the saltshaker by the
## playground gate. Some beats wait on a signal and some wait on where she stands, and
## every dialog pauses the game while she reads it.
##
## The whole script stops on its own when the saltshaker is in her book. After that the
## playground is an ordinary chapter.

## A beat before the cat is sent to the shelf, so the hallway is not silent on arrival.
const CAT_DELAY := 0.5
## The lowest fence is at z = -2 and the tall one at z = -8 in the back yard.
const LOW_FENCE_NEAR := -0.8
const LOW_FENCE_PAST := -3.2
const TALL_FENCE_NEAR := -6.6
const TALL_FENCE_PAST := -8.8
## She is told about the toad sticker when she gets to the pit edge, not at the fence.
const PIT_EDGE_NEAR := Backyard.PIT_NEAR_Z + 1.0
## The saltshaker the playground gives her: a tin by the gate.
const SALT_AT := Vector3(2.4, 0.3, 21.5)
const SALT_TEXT := "Salt! Now the playground. Ring the bell at the far end."

## The lines of the opening, word for word.
const LINE_HALLWAY := "Oh, no %s! You're always getting up there and knocking things off!"
const LINE_FIRST_STICKER := "I should add this to my sticker book! It will let me use silver glitter in my spells!"
const LINE_GLITTER := "I love glitter! It will make my spells so shiny!"
const LINE_SECOND_STICKER := "Good! A second sticker! Now I can cast a spell! (LEFT CLICK TO CAST)"
const LINE_HALLWAY_GOBLINS := "Goblins? Here? At home?"
const LINE_SOUP := "Alphabet soup! Yuck! Mom's idea of a good lunch. I can use that sticker, though."
const LINE_SOUP_STICK := "I'll just stick this one over the old one. I wonder what it will do."
const LINE_YARD_GOBLINS := "More goblins! I'll have to jump the fence! (RIGHT CLICK TO JUMP, RIGHT CLICK AGAIN TO DOUBLE JUMP, HOLD TO GLIDE)"

var player: Girl
var hud: HUD
var dialog: Dialog
var spellbook: Spellbook
var cat: Cat
## The main scene, which owns the rooms. It is untyped so the tutorial can read the
## router's own `room` and `room_node`.
var router

var _goblins: Array[Node3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if player == null or hud == null or dialog == null or spellbook == null or router == null:
		set_process(false)
		return
	# The cat's own errands wait while the story is being told, so she is always on the
	# shelf when the script needs her there.
	if cat != null and is_instance_valid(cat):
		cat._errand_cool = 1000000.0
	_run()


## ------------------------------------------------------------------ the beats

func _run() -> void:
	await _space_to_hallway()
	if not _alive():
		return
	await _hallway_shelf()
	if not _alive():
		return
	await _hallway_goblins()
	if not _alive():
		return
	await _down_to_the_kitchen()
	if not _alive():
		return
	await _out_to_the_yard()
	if not _alive():
		return
	await _over_the_fences()
	if not _alive():
		return
	await _to_the_playground()
	if not _alive():
		return
	_finish()


func _space_to_hallway() -> void:
	## She starts by her bedroom door: one press of Space or Esc goes out.
	hud.guide_text = "Space or Esc at the door goes out to the hallway."
	while router.room != "hallway":
		if not await _frame():
			return
	hud.guide_text = ""


func _hallway_shelf() -> void:
	## The cat goes up the shelf. She knocks off the first sticker, then the jar of
	## glitter, then the second sticker. Each one is picked up at once, and each new
	## sticker opens her book. Between the knocks the whole script waits on her.
	await _wait(CAT_DELAY)
	if not _alive():
		return
	var room: Hallway = router.room_node as Hallway
	if room == null or cat == null or not is_instance_valid(cat):
		return
	room.send_cat(cat)
	# The first line comes once she is up on the shelf.
	while is_instance_valid(cat) and cat.state != Cat.State.ON_SHELF:
		if not await _frame():
			return
	_say(LINE_HALLWAY % Names.cat)
	await dialog.finished
	if not _alive():
		return

	# The Silver glitter sticker comes down first. She drags it into potion 1 herself.
	await _shelf_knock(cat, room.silver_sticker)
	if not _alive():
		return
	_say(LINE_FIRST_STICKER)
	await dialog.finished
	if not _alive():
		return
	await _drag_to_potion("Drag the silver glitter sticker into potion 1.", 0,
		SpellSticker.Kind.GLITTER, SpellSpec.Glitter.SILVER)
	if not _alive():
		return
	await _close_book()
	if not _alive():
		return

	# The jar of Silver glitter comes down next.
	await _shelf_knock(cat, room.glitter_jar)
	if not _alive():
		return
	_say(LINE_GLITTER)
	await dialog.finished
	if not _alive():
		return

	# The Pinch of Salt sticker comes down last. She drags it into potion 1 as well,
	# so she has a spell ready the moment the book shuts.
	await _shelf_knock(cat, room.salt_sticker)
	if not _alive():
		return
	_say(LINE_SECOND_STICKER)
	await dialog.finished
	if not _alive():
		return
	await _drag_to_potion("Drag the salt sticker into potion 1.", 0,
		SpellSticker.Kind.CARRIER, SpellSpec.Carrier.PINCH)
	if not _alive():
		return
	await _close_book()
	if not _alive():
		return
	if is_instance_valid(cat):
		cat.finish_shelf_story()


func _hallway_goblins() -> void:
	## Goblins come up the stairs while she is still holding her first potion.
	_spawn_goblins()
	_say(LINE_HALLWAY_GOBLINS)
	await dialog.finished
	if not _alive():
		return
	hud.guide_text = "Left click casts. With a goblin close, it swings the wand instead."
	while _goblins_alive():
		if not await _frame():
			return
	var room: Hallway = router.room_node as Hallway
	if room != null:
		room.open_stairs()
	hud.guide_text = "Go down the stairs to the kitchen."


func _down_to_the_kitchen() -> void:
	while router.room != "kitchen":
		if not await _frame():
			return
	hud.guide_text = ""
	_say(LINE_SOUP)
	await dialog.finished
	if not _alive():
		return
	hud.guide_text = "Pick up the soup sticker from the table."
	while not ComponentPocket.has_carrier(SpellSpec.Carrier.ALPHABET_SOUP):
		if not await _frame():
			return
	hud.guide_text = ""
	# Picking up the new soup sticker opens her book. She drags the soup over the salt
	# in potion 1, which is the one old sticker this chapter covers.
	_say(LINE_SOUP_STICK)
	await dialog.finished
	if not _alive():
		return
	await _drag_to_potion("Drag the alphabet soup sticker into potion 1. It will replace the salt.",
		0, SpellSticker.Kind.CARRIER, SpellSpec.Carrier.ALPHABET_SOUP)
	if not _alive():
		return
	await _close_book()
	if not _alive():
		return

	# Three goblins come into the kitchen, none of them pogo kids.
	var kitchen: Kitchen = router.room_node as Kitchen
	if kitchen != null:
		kitchen.spawn_story_goblins()
		hud.guide_text = "Left click casts. Clear the goblins from the kitchen."
		while is_instance_valid(kitchen) and kitchen.goblins_left() > 0:
			if not await _frame():
				return
	hud.guide_text = "Go to the back door. Space or Esc opens it."
	while router.room != "backyard":
		if not await _frame():
			return
	hud.guide_text = ""


func _out_to_the_yard() -> void:
	while router.room != "backyard":
		if not await _frame():
			return
	hud.guide_text = ""
	_say(LINE_YARD_GOBLINS)
	await dialog.finished
	if not _alive():
		return
	hud.guide_text = "Jump the fence: right click."


func _over_the_fences() -> void:
	## The low fence she can jump with one click. The tall one needs the second jump,
	## and she is told so before she gets there.
	while player.global_position.z > LOW_FENCE_NEAR:
		if not await _frame():
			return
	hud.guide_text = "A fence. Right click to jump over it."
	while player.global_position.z > LOW_FENCE_PAST:
		if not await _frame():
			return
	while player.global_position.z > TALL_FENCE_NEAR:
		if not await _frame():
			return
	hud.guide_text = "A taller fence. Jump, then right click again in the air."
	while player.global_position.z > TALL_FENCE_PAST:
		if not await _frame():
			return
	hud.guide_text = ""
	while player.global_position.z > PIT_EDGE_NEAR:
		if not await _frame():
			return
	hud.guide_text = "And look, a toad sticker."
	_say("And look, a toad sticker.")
	await dialog.finished
	if not _alive():
		return
	hud.guide_text = "Go on through the gate to the playground."


func _to_the_playground() -> void:
	while router.room != "playground":
		if not await _frame():
			return
	hud.guide_text = ""
	if not ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
		var room: Node3D = router.room_node
		if room != null:
			ComponentCache.make(room, SALT_AT, SpellSpec.Carrier.PINCH)
		hud.guide_text = "The saltshaker is by the gate. Pick it up."
		while not ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
			if not await _frame():
				return
	_say(SALT_TEXT)
	await dialog.finished


func _finish() -> void:
	hud.guide_text = ""
	if cat != null and is_instance_valid(cat):
		cat._errand_cool = 0.0
	queue_free()


## ------------------------------------------------------------------ the shelf

func _shelf_knock(cat_ref: Cat, item: Pickup) -> void:
	## Ask the cat for the next thing on the shelf, wait for it to come down, then take
	## it at once. It is hers before it has stopped bouncing.
	if cat_ref == null or not is_instance_valid(cat_ref) or item == null or not is_instance_valid(item):
		return
	if item.is_high_shelf():
		cat_ref.knock_item(item)
	while is_instance_valid(item) and item.is_high_shelf():
		if not await _frame():
			return
	while is_instance_valid(item) and item.is_falling():
		if not await _frame():
			return
	if _alive() and is_instance_valid(item) and not item.is_collected():
		item.collect_now()


func _drag_to_potion(guide: String, index: int, kind: int, value: int) -> void:
	## She drags the sticker from the shoebox into the potion stack herself. The book
	## stays open on the stickers page until the sticker is in place. If she shuts the
	## book first, it opens again for her.
	hud.guide_text = guide
	spellbook.set_hint(guide)
	while true:
		if not _alive():
			return
		var recipe: Vector3i = spellbook.stack_recipe(index)
		var placed: int = recipe.x if kind == SpellSticker.Kind.GLITTER else recipe.y
		if placed == value:
			break
		if not spellbook.is_open():
			spellbook.open(true)
			spellbook.show_page(0)
			spellbook.set_hint(guide)
		if not await _frame():
			return
	spellbook.set_hint("")
	hud.guide_text = ""


func _close_book() -> void:
	## The witch closes the book herself. Esc or Space does it, and the beat goes on.
	hud.guide_text = "Esc or Space closes the book."
	while spellbook.is_open():
		if not await _frame():
			return
	hud.guide_text = ""


func _say(line: String) -> void:
	dialog.say_line(Names.witch, line)


## ------------------------------------------------------------------ the fight

func _spawn_goblins() -> void:
	var room: Node3D = router.room_node
	if room == null:
		return
	var root := Node3D.new()
	root.name = "Goblins"
	room.add_child(root)
	## Two throwers: they keep their distance and stand still to throw, so the first fight
	## is about aiming. The pogo goblins wait for a later level.
	var spots := [Vector3(3.0, 0.1, -11.4), Vector3(4.0, 0.1, -10.4)]
	for i in spots.size():
		var goblin := Goblin.new()
		goblin.kind = Goblin.Kind.THROWER
		root.add_child(goblin)
		goblin.global_position = spots[i]
		_goblins.append(goblin)


func _goblins_alive() -> bool:
	for goblin in _goblins:
		if goblin != null and is_instance_valid(goblin) and not goblin.is_queued_for_deletion():
			return true
	return false


## ------------------------------------------------------------------ waiting

func _alive() -> bool:
	## False once the scene is being torn down for a restart.
	return is_inside_tree()


func _frame() -> bool:
	## Wait one frame. False when the tutorial has left the tree, so a restart
	## stops the story cleanly instead of waking a freed script.
	if not is_inside_tree():
		return false
	await get_tree().process_frame
	return is_inside_tree()


func _wait(seconds: float) -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(seconds).timeout
