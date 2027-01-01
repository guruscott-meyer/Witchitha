extends Node3D
## Entry point. Builds a room, puts her in it, and wires the UI.
##
## Demo mode is the default: the playground on its own, with every sticker, every heart
## container and all five potion bottles. Full game mode starts by her bedroom door and
## walks forward: the hallway, the kitchen, the back yard, then the playground and the
## town. Each room is swapped in place, so her hearts, her stickers and her clothes
## carry across. The tutorial script owns the story beats. F2 switches mode and restarts.

const GATE := Vector3(0.0, 0.2, 17.0)
## By her bedroom door (the door is at z = 4.7), so one press of Space or Esc goes out
## to the hallway. She faces the door, so the camera sits behind her inside the room.
const BEDROOM_SPAWN := Vector3(0.0, 0.2, 3.6)

var player: Girl
var level: Playground
var room_node: Node3D
var room := ""
var cat: Cat
var hud: HUD
var dialog: Dialog
var spellbook: Spellbook
var rank_screen: RankScreen
var wardrobe_screen: WardrobeScreen
var mirror_screen: MirrorScreen
var opening: Opening
var tutorial: Tutorial

var _yard_checkpoint := GATE
var _prompt: Interact = null
## The seed this run started with. Every room lays itself out from it (§10.3).
var _run_seed := 0


func _ready() -> void:
	add_to_group("room_router")
	# A launch option, "--full-game" after "--", starts in full game mode as well.
	if OS.get_cmdline_user_args().has("--full-game"):
		GameState.demo_mode = false
	GameState.reset_run()
	_run_seed = SeedRNG.seed_value
	if GameState.demo_mode:
		# The demo gives her the whole book, all five potions and every heart container.
		ComponentPocket.fill_book()
		GlitterPouch.refill()
	else:
		# An empty book and an empty pouch: the shelf in the hallway gives her the first
		# sticker and the first jar.
		ComponentPocket.reset_level(false, false)
		# The opening chapter gives only Silver glitter, salt, soup and toad.
		ComponentPocket.intro_only = true
		GlitterPouch.clear()

	_build_environment()

	player = Girl.new()
	player.name = Names.witch
	add_child(player)
	player.global_position = GATE
	player.spawn_point = GATE
	_spawn_cat()

	hud = HUD.new()
	hud.player = player
	add_child(hud)

	dialog = Dialog.new()
	dialog.name = "Dialog"
	add_child(dialog)

	spellbook = Spellbook.new()
	spellbook.player = player
	add_child(spellbook)

	rank_screen = RankScreen.new()
	rank_screen.player = player
	add_child(rank_screen)

	# Added last, so its page takes Esc and Space before the spellbook sees them.
	wardrobe_screen = WardrobeScreen.new()
	wardrobe_screen.player = player
	add_child(wardrobe_screen)

	# The mirror sits on top of the wardrobe page, so its fields get the keys first.
	mirror_screen = MirrorScreen.new()
	mirror_screen.player = player
	add_child(mirror_screen)

	if GameState.demo_mode:
		_set_room("playground")
		# The guided opening: walk, aim, cast, break, using the props already in the level.
		opening = Opening.new()
		opening.name = "Opening"
		opening.player = player
		opening.hud = hud
		add_child(opening)
	else:
		_set_room("bedroom")
		tutorial = Tutorial.new()
		tutorial.name = "Tutorial"
		tutorial.player = player
		tutorial.hud = hud
		tutorial.dialog = dialog
		tutorial.spellbook = spellbook
		tutorial.cat = cat
		tutorial.router = self
		add_child(tutorial)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	GameState.toast.emit("Seed %d — press F1 for the controls" % SeedRNG.seed_value)
	await get_tree().process_frame
	if GameState.demo_mode:
		GameState.toast.emit("Demo mode: the playground. F2 switches to the full game. F1 for controls.")
	else:
		GameState.toast.emit("Full game: her room. F2 switches to the demo. F1 for controls.")


func _spawn_cat() -> void:
	cat = Cat.new()
	cat.name = Names.cat
	add_child(cat)
	cat.global_position = player.global_position + Vector3(2.0, 0.1, 0.5)


## ------------------------------------------------------------------ the rooms

func enter_room(which: String) -> void:
	## Swap one room for another. The player and the UI stay, so hearts, glitter and
	## clothes carry across.
	if which == room or GameState.finished:
		return
	if room == "playground":
		_yard_checkpoint = GameState.checkpoint
		if opening != null and is_instance_valid(opening):
			opening.queue_free()
			opening = null
	_set_room(which)
	DestructionManager.door(player.global_position)
	match which:
		"bedroom":
			GameState.toast.emit("%s's room. The wardrobe is on the left wall, the mirror on the right." % Names.witch)
		"hallway":
			GameState.toast.emit("The upstairs hall.")
		"kitchen":
			GameState.toast.emit("The kitchen.")
		"backyard":
			GameState.toast.emit("The back yard.")
		"suburbia":
			_announce_suburbia()
		"laundromat":
			GameState.toast.emit("The laundromat and fire station.")
		"market":
			GameState.toast.emit("The winter market. Blue breaks glass and ceramic, not metal or stone.")
		"hospital":
			GameState.toast.emit("The hospital. Sick air makes monsters and the witch slow.")
		"school":
			GameState.toast.emit("The school. Red sets paper and wood on fire!")
		_:
			GameState.toast.emit("The playground.")


func _set_room(which: String) -> void:
	if room_node != null and is_instance_valid(room_node):
		remove_child(room_node)
		room_node.queue_free()
	room_node = null
	level = null
	_prompt = null
	if hud != null:
		hud.prompt_text = ""
	# Reaching the playground ends the opening chapter's short sticker list.
	if which == "playground":
		ComponentPocket.intro_only = false

	# Each chapter has its own toad limit.
	Toad.set_chapter(which)
	var node := _make_room(which)
	node.name = which.capitalize()
	add_child(node)
	room_node = node
	if node is Playground:
		level = node as Playground
	# §10.3: the room's own stream starts from the run seed, so the same room comes back
	# the same way however long the run has been going.
	SeedRNG.begin_room(_run_seed, which)
	node.call("build", player)
	room = which

	var point := _spawn_for(which)
	_place_player(point)
	# A room may name what she should see first: the hallway names the shelf.
	if node.has_method("entry_look"):
		var look: Vector3 = node.call("entry_look")
		player.face_and_look(look)
	GameState.checkpoint = point
	GameState.has_checkpoint = true
	if cat != null and is_instance_valid(cat):
		cat.enter_room(point)


func _announce_suburbia() -> void:
	## Say which town exits are open, if any.
	var open_names := PackedStringArray()
	for which in GameState.open_exits:
		open_names.append(String(Suburbia.EXIT_NAMES.get(which, which)))
	if open_names.is_empty():
		GameState.toast.emit("The streets of suburbia.")
	else:
		GameState.toast.emit("The streets of suburbia. Open: %s." % ", ".join(open_names))


func _make_room(which: String) -> Node3D:
	match which:
		"bedroom":
			return Bedroom.new()
		"hallway":
			return Hallway.new()
		"kitchen":
			return Kitchen.new()
		"backyard":
			return Backyard.new()
		"suburbia":
			return Suburbia.new()
		"laundromat":
			return Laundromat.new()
		"market":
			return Market.new()
		"hospital":
			return Hospital.new()
		"school":
			return School.new()
		_:
			return Playground.new()


func _spawn_for(which: String) -> Vector3:
	match which:
		"bedroom":
			return BEDROOM_SPAWN
		"hallway":
			return Hallway.ENTRY
		"kitchen":
			return Kitchen.ENTRY
		"backyard":
			return Backyard.ENTRY
		"suburbia":
			return Suburbia.ENTRY
		"laundromat":
			return Laundromat.ENTRY
		"market":
			return Market.ENTRY
		"hospital":
			return Hospital.ENTRY
		"school":
			return School.ENTRY
		_:
			return _yard_checkpoint if _yard_checkpoint != GATE else GATE


func _place_player(point: Vector3) -> void:
	player.global_position = point
	player.velocity = Vector3.ZERO


## ------------------------------------------------------------------ what Space or Esc does

func _process(_delta: float) -> void:
	_update_prompt()


func _update_prompt() -> void:
	if hud == null or player == null:
		return
	var best: Interact = null
	var best_gap := 999.0
	for node in get_tree().get_nodes_in_group("interact"):
		var thing := node as Interact
		if thing == null or not thing.enabled or not is_instance_valid(thing) or not thing.is_inside_tree():
			continue
		if thing.global_position.distance_to(player.global_position) > thing.reach:
			continue
		var gap := thing.global_position.distance_to(player.global_position)
		if gap < best_gap:
			best_gap = gap
			best = thing
	_prompt = best
	hud.prompt_text = "" if best == null else best.prompt_text()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("use"):
		return
	if not GameState.running or GameState.finished or Dialog.any_open(get_tree()):
		return
	if _prompt != null:
		if not is_instance_valid(_prompt):
			_prompt = null
			return
		_prompt.interact(player)
		get_viewport().set_input_as_handled()
		return
	# With nothing to activate, Esc or Space opens the book.
	if spellbook != null and not spellbook.is_open():
		spellbook.open(true)
		get_viewport().set_input_as_handled()


## ------------------------------------------------------------------ the sky

func _build_environment() -> void:
	## Night over Witchy Hollow: a dark sky, thin blue fog and a faint cold moon. The
	## streets and rooms are lit by their own streetlamps and lamps, with glowing
	## bulbs and warm pools of light in the dark.
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.012, 0.018, 0.045)
	sky_material.sky_horizon_color = Color(0.06, 0.08, 0.15)
	sky_material.ground_bottom_color = Color(0.008, 0.01, 0.02)
	sky_material.ground_horizon_color = Color(0.04, 0.055, 0.1)
	sky_material.sky_energy_multiplier = 0.6
	sky_material.sun_angle_max = 0.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.background_energy_multiplier = 0.7
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.16
	environment.ambient_light_sky_contribution = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.045, 0.06, 0.11)
	environment.fog_light_energy = 1.0
	environment.fog_density = 0.012
	environment.fog_sky_affect = 0.3
	environment.fog_aerial_perspective = 0.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.6
	environment.glow_strength = 0.9
	environment.glow_bloom = 0.1
	environment.glow_hdr_threshold = 0.9
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.environment = environment
	add_child(env)

	# A faint cold moon straight down, so a shadow sits under the witch and shows where
	# she will land. The streetlamps do the real lighting.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	moon.light_energy = 0.22
	moon.light_color = Night.MOON_COLOUR
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 60.0
	add_child(moon)

	# A whisper of cool fill from one side, so dark walls still have an edge.
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 130.0, 0.0)
	fill.light_energy = 0.06
	fill.light_color = Night.MOON_COLOUR
	fill.shadow_enabled = false
	add_child(fill)
