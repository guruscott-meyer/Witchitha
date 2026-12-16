class_name Tutorial extends Node
## The opening chapter, from her bedroom to the playground.
##
## It is a straight list of beats, one after another: walk to the door, the cat knocks
## the glitter off the shelf, she places her first sticker, goblins come up the stairs,
## the soup in the kitchen, the two fences in the back yard, and the saltshaker by the
## playground gate. Some beats wait on a signal and some wait on where she stands, and
## every dialog pauses the game while she reads it.
##
## The whole script stops on its own when the saltshaker is in her book. After that the
## playground is an ordinary chapter.

## How far she has to walk in her room before the guide moves on.
const WALK_DISTANCE := 2.5
## A beat before the cat is sent to the shelf, so the hallway is not silent on arrival.
const CAT_DELAY := 1.4
## The lowest fence is at z = -2 and the tall one at z = -8 in the back yard.
const LOW_FENCE_NEAR := -0.8
const LOW_FENCE_PAST := -3.2
const TALL_FENCE_NEAR := -6.6
const TALL_FENCE_PAST := -9.2
## The saltshaker the playground gives her: a tin by the gate.
const SALT_AT := Vector3(2.4, 0.3, 21.5)
const SALT_TEXT := "Salt! Now the playground. Ring the bell at the far end."

var player: Girl
var hud: HUD
var dialog: Dialog
var spellbook: Spellbook
var cat: Cat
## The main scene, which owns the rooms. It is untyped so the tutorial can read the
## router's own `room` and `room_node`.
var router

var _placed := false
var _goblins: Array[Node3D] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if player == null or hud == null or dialog == null or spellbook == null or router == null:
		set_process(false)
		return
	if spellbook.has_signal("sticker_placed"):
		spellbook.sticker_placed.connect(_on_sticker_placed)
	_run()


func _on_sticker_placed(_kind: int, _value: int) -> void:
	_placed = true


## ------------------------------------------------------------------ the beats

func _run() -> void:
	await _walk_to_door()
	await _hallway_knock()
	await _first_sticker()
	await _goblins_on_the_stairs()
	await _down_to_the_kitchen()
	await _out_to_the_yard()
	await _over_the_fences()
	await _to_the_playground()
	_finish()


func _walk_to_door() -> void:
	## Walk, then the door. The hallway is one Space press away.
	hud.guide_text = "WASD to walk. Move a few steps."
	var from := player.global_position
	while player.global_position.distance_to(from) < WALK_DISTANCE:
		await get_tree().process_frame
	hud.guide_text = "Turn round. Space at the door goes out to the hallway."
	while router.room != "hallway":
		await get_tree().process_frame
	hud.guide_text = ""


func _hallway_knock() -> void:
	## The cat goes up the shelf and knocks the pot off. The glitter comes down with it.
	await _wait(CAT_DELAY)
	var room: Hallway = router.room_node as Hallway
	if room == null:
		return
	var before := cat.shelf_knocks if cat != null and is_instance_valid(cat) else 0
	room.send_cat(cat)
	# The loop also ends if the pot is already down: her own rescue errand can beat the
	# script to the shelf, and the glitter still has to come down.
	while cat == null or not is_instance_valid(cat) or (cat.shelf_knocks <= before and room.shelf_prop() != null):
		await get_tree().process_frame
	# She sweeps the whole shelf, not one pot: the jar of glitter and the two sticker
	# tins all have to come down, or there is no spell to fight the goblins with.
	while not room.shelf_clear():
		if cat == null or not is_instance_valid(cat):
			break
		await get_tree().process_frame
	hud.guide_text = ""
	room.release_shelf_items()
	dialog.say_line(Names.witch, "Oh, no, %s! Always knocking things off!" % Names.cat)
	await dialog.finished
	hud.guide_text = "Pick up the glitter jar and the two stickers."


func _first_sticker() -> void:
	## The Silver sticker is the first one in her book, so the book opens on it. She
	## drags it into potion 1, and that is a spell she can cast.
	while not ComponentPocket.has_glitter(SpellSpec.Glitter.SILVER):
		await get_tree().process_frame
	dialog.say_line(Names.witch, "I love glitter! I use it in all my spells!")
	await dialog.finished
	if not spellbook.is_open():
		spellbook.open(true)
	spellbook.set_hint("drag the silver sticker and the salt sticker into potion 1")
	hud.guide_text = ""
	while not _placed and spellbook.is_open():
		await get_tree().process_frame
	_placed = false
	spellbook.set_hint("")


func _goblins_on_the_stairs() -> void:
	## Goblins come up the stairs while she is still holding her first potion.
	_spawn_goblins()
	dialog.say_line(Names.witch, "Goblins! At home!")
	await dialog.finished
	hud.guide_text = "Left click casts. With a goblin close, it swings the wand instead."
	while _goblins_alive():
		await get_tree().process_frame
	var room: Hallway = router.room_node as Hallway
	if room != null:
		room.open_stairs()
	hud.guide_text = "Go down the stairs to the kitchen."


func _down_to_the_kitchen() -> void:
	while router.room != "kitchen":
		await get_tree().process_frame
	hud.guide_text = ""
	dialog.say(Names.witch, [
		"Alphabet soup! Yuck!",
		"Mom's idea of a good lunch. Add some glitter, though, and I can make a potion.",
	])
	await dialog.finished
	hud.guide_text = "Pick up the soup sticker from the table."
	while not ComponentPocket.has_carrier(SpellSpec.Carrier.ALPHABET_SOUP):
		await get_tree().process_frame
	dialog.say_line(Names.witch, "I wonder what it will do.")
	await dialog.finished
	hud.guide_text = "Esc or Space closes the book. Then go out the back door."


func _out_to_the_yard() -> void:
	while router.room != "backyard":
		await get_tree().process_frame
	hud.guide_text = ""
	dialog.say(Names.witch, [
		"Goblins! In my own back yard!",
		"Right click jumps. Right click again in the air is the second jump.",
	])
	await dialog.finished
	hud.guide_text = "Jump the fence: right click."


func _over_the_fences() -> void:
	## The low fence she can jump with one click. The tall one needs the second jump,
	## and she is told so before she gets there.
	while player.global_position.z > LOW_FENCE_NEAR:
		await get_tree().process_frame
	dialog.say_line(Names.witch, "A fence. Right click to jump over it.")
	await dialog.finished
	while player.global_position.z > LOW_FENCE_PAST:
		await get_tree().process_frame
	while player.global_position.z > TALL_FENCE_NEAR:
		await get_tree().process_frame
	dialog.say_line(Names.witch, "A taller fence. Jump, then right click again in the air.")
	await dialog.finished
	while player.global_position.z > TALL_FENCE_PAST:
		await get_tree().process_frame
	dialog.say_line(Names.witch, "More goblins! And look, a toad sticker.")
	await dialog.finished
	hud.guide_text = "Go on through the gate to the playground."


func _to_the_playground() -> void:
	while router.room != "playground":
		await get_tree().process_frame
	hud.guide_text = ""
	if not ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
		var room: Node3D = router.room_node
		if room != null:
			ComponentCache.make(room, SALT_AT, SpellSpec.Carrier.PINCH)
		hud.guide_text = "The saltshaker is by the gate. Pick it up."
		while not ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
			await get_tree().process_frame
	dialog.say_line(Names.witch, SALT_TEXT)
	await dialog.finished


func _finish() -> void:
	hud.guide_text = ""
	queue_free()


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

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
