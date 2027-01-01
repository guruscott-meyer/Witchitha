class_name Playground extends Node3D
## §9.3 Chapter 2, in the order the document gives it: the fence, the party pavilion
## (Red), the swarm on the jungle gym, the soup tin in the shed, the barricade that
## needs two slots, the piñata, and the sandbox wall for Bounce.
##
## Every structure in the yard — the climbing frame, the piñata frame, the pavilion,
## the sandbox, the slide, the shed, the bell and the spare clusters — takes a seeded
## spot of its own (§10.1.5). Only the fence, the gate, the path, the shelf line, the
## lamp posts and her door stay put, because the chapter is built around them.

const LIVE_MONSTER_CAP := 32
## How much open ground two structures keep between their footprints. She has to be
## able to walk between them, so this is a floor, not a wish.
const STRUCTURE_GAP := 2.0
## How far from the yard's middle a structure may stand. The fence is at 30, so a big
## structure at 22 still leaves 2 m of grass before the fence.
const YARD_X := 22.0
const YARD_Z := 22.0
## Random tries before the planner sweeps the yard on a grid for a spot.
const LAYOUT_TRIES := 300

## The spawn director: the chapter holds a budget of goblins, and lets them out as it
## goes on. Progress is time or props broken, whichever is further, so a player who
## fights instead of breaking still meets the crowd before the bell.
const GOBLIN_BUDGET := 44
const LIVE_START := 6
const LIVE_END := 24
const DIRECTOR_TIME := 300.0
const DIRECTOR_GAP := 1.6
## A goblin never appears this close to her, unless every site is that close.
const SPAWN_SAFE_GAP := 8.0
## §8.3: monsters arrive in groups, not one by one. Three in four groups bring the
## paper-crown leader. Ogres are held back for later chapters: the playground is goblins
## only, and its last enemy is the goblin king.
## §10.1.3: what each cluster costs in difficulty. The cheap one fills the slot nearest
## the gate, so the yard never opens with its hardest dressing.
const MODULE_COST := [1, 2, 3, 2]
const GROUP_MIN := 2
const GROUP_MAX := 4
const GROUP_LEADER := 0.75
## How long the king waits after his group falls before another group runs out.
const ESCORT_WAVE_GAP := 1.6
## Demo mode only: how long the yard waits after the king falls before the goblins
## come back for another round.
const LOOP_RESET_DELAY := 1.0
## The yard pays its own dress and hat once every enemy in it is a toad.
const LEVEL_ID := "playground"

const GREEN := Color(0.30, 0.36, 0.22)
const TURF := Color(0.36, 0.44, 0.26)
const GRASS_BLADE := Color(0.31, 0.44, 0.21)
const WEED_BLADE := Color(0.40, 0.50, 0.23)
## How many clumps of grass and of weeds stand in the yard. A clump is three to five
## thin blades, drawn as one multi-mesh, and nothing has collision.
const GRASS_TUFTS := 420
const WEED_TUFTS := 90
## How many swarms of flies hang over the grass, and how far out from the middle of the
## yard they may hang. The yard is cut into FLY_GRID x FLY_GRID cells and each swarm
## gets a cell of its own, so they fan out over the whole park and never crowd together.
const FLY_SWARMS := 10
const FLY_GRID := 4
const FLY_REACH := 24.0
## Open ground a swarm needs under it: the foot of each structure plus this much air,
## so the flies turn away before they touch anything solid.
const FLY_AIR := 0.7
const WOOD := Color(0.52, 0.38, 0.26)
const METAL := Color(0.46, 0.48, 0.52)
const PAPER := Color(0.86, 0.79, 0.62)
const CERAMIC := Color(0.80, 0.45, 0.36)
const SAND := Color(0.80, 0.72, 0.52)
const SANDSTONE := Color(0.70, 0.62, 0.46)

var player: Girl
var pinata: Pinata
var bell: Node3D
## The playground bully: he comes out when every other goblin is vanquished.
var boss: GoblinKing
## The gate in the back fence. It stays shut until the king falls.
var back_gate: Interact
## The three stickers this run places: one new glitter colour, one new carrier, one new
## twist. -1 means none was left to give.
var chosen_glitter := -1
var chosen_carrier := -1
var chosen_twist := -1

var _prop_count := 0
## Where a goblin may come from. A site is a place, not a fixed pack: the director
## picks one each time it lets a goblin out.
var _sites: Array = []
var _structures: Array = []
## Where each structure stands this run: name -> spot on the ground.
var _at: Dictionary = {}
## Which way a building faces this run: name -> turn in radians.
var _yaw: Dictionary = {}
## The spots the spare clusters took. The kit fills them after the anchors are down.
var _module_slots: Array = []
var _spawn_root: Node3D
var _goblins_left := GOBLIN_BUDGET
var _director_timer := 0.0
var _announced := {}
## How many monsters this run of the yard let out, and how many toads it began with.
var _spawned := 0
var _toads_from := 0
var _cleared := false
var _boss_spawned := false
var _boss_defeated := false
## The goblins that came out with the king. More come when this group is gone.
var _escorts: Array = []
var _escort_delay := 0.0
## Seconds until the demo yard fills again after the king falls.
var _loop_reset_wait := 0.0
var _gate_left: Node3D
var _gate_right: Node3D
var _gate_block: StaticBody3D


func build(p_player: Girl) -> void:
	player = p_player
	_toads_from = GameState.toads_made
	_spawn_root = Node3D.new()
	_spawn_root.name = "Spawned"
	add_child(_spawn_root)

	_build_ground()
	_build_fence()
	# The whole yard is planned before a single structure goes down, so no structure can
	# trap another one or the gate.
	_plan_layout()
	_build_jungle_gym()
	_build_pinata()
	_build_pavilion()
	_build_sandbox()
	_build_slide()
	_build_shed()
	_build_lamp_posts()
	_build_bell()
	_build_modules()
	# Caches go down before the scatter, and each one reserves its spot, so a prop never
	# buries the loot (§10.1.4).
	_build_caches()
	_scatter_props(86)
	_build_shelf_line()
	_build_spawn_sites()
	_build_room_door()
	# Dressing goes on last, so it leaves the seeded plan of the yard untouched.
	_build_grass()
	_build_fly_swarms()


# ---------------------------------------------------------------- anchors

func _build_ground() -> void:
	Grey.static_box(self, Vector3(0, -0.5, 0), Vector3(90, 1, 90), GREEN, Vector3.ZERO, "grass")
	Grey.mesh_box(self, Vector3(0, 0.005, 0), Vector3(26, 0.01, 40), TURF, Vector3.ZERO, "grass")
	# A short path of paving slabs from the gate into the yard. It stops short of the
	# middle, because what stands there changes every run.
	for i in 4:
		Grey.static_box(self, Vector3(0 + sin(float(i)) * 0.6, 0.02, 14.0 - float(i) * 2.6),
			Vector3(2.2, 0.05, 1.6), SANDSTONE, Vector3.ZERO, "stone")


func _build_grass() -> void:
	## The yard is a lawn, not a sheet of green: grass and weeds stand in the open ground
	## between the structures. A blade is a thin box, so a whole lawn is two draws, and
	## none of it has collision: she walks through the grass as she should.
	var short: Array = []
	var tall: Array = []
	_scatter_blades(short, GRASS_TUFTS, 0.16, 0.30)
	_scatter_blades(tall, WEED_TUFTS, 0.34, 0.60)
	_grass_mesh("Grass", Vector3(0.045, 1.0, 0.08), GRASS_BLADE, short)
	_grass_mesh("Weeds", Vector3(0.032, 1.0, 0.06), WEED_BLADE, tall)


func _scatter_blades(into: Array, clumps: int, low: float, high: float) -> void:
	## A clump of blades on open ground. Each blade stands a little apart and leans a
	## little, so a clump is a tuft and not a flat cross.
	var placed := 0
	var tries := 0
	while placed < clumps and tries < clumps * 12:
		tries += 1
		var at := Vector3(SeedRNG.randf_range(-28.0, 28.0), 0.0, SeedRNG.randf_range(-28.0, 28.0))
		if not _bare_ground(at, 1.1):
			continue
		placed += 1
		for i in SeedRNG.randi_range(3, 5):
			var height := SeedRNG.randf_range(low, high)
			var spot := at + Vector3(
				SeedRNG.randf_range(-0.2, 0.2), height * 0.5, SeedRNG.randf_range(-0.2, 0.2))
			var basis := Basis(Vector3.UP, SeedRNG.randf_range(0.0, TAU))
			basis = basis.rotated(Vector3.RIGHT, SeedRNG.randf_range(-0.18, 0.18))
			into.append(Transform3D(basis.scaled(Vector3(1.0, height, 1.0)), spot))


func _grass_mesh(which: String, blade: Vector3, colour: Color, transforms: Array) -> void:
	if transforms.is_empty():
		return
	var box := BoxMesh.new()
	box.size = blade
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = transforms.size()
	for i in transforms.size():
		many.set_instance_transform(i, transforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = which
	mi.multimesh = many
	mi.material_override = Grey.mat(colour)
	# Thin blades cast no useful shadow, and a lawn of shadows is only cost.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _bare_ground(at: Vector3, pad: float) -> bool:
	## Ground that grass may stand on: inside the fence, off the gate apron, the path and
	## the foot of every structure.
	if absf(at.x) > 28.4 or absf(at.z) > 28.4:
		return false
	if Vector2(at.x, at.z - 17.0).length() < 4.5:
		return false
	if absf(at.x) < 2.2 and at.z > 4.0 and at.z < 16.0:
		return false
	for structure in _structures:
		if at.distance_to(structure.pos) < float(structure.radius) + pad:
			return false
	return true


func _build_fly_swarms() -> void:
	## Flies hang over the grass all across the yard. They are not props: a toad sees a
	## swarm, turns to it and shoots out its tongue, and that is the whole of their use.
	var cells: Array[Vector2i] = []
	for cx in FLY_GRID:
		for cz in FLY_GRID:
			cells.append(Vector2i(cx, cz))
	var step := FLY_REACH * 2.0 / float(FLY_GRID)
	var made := 0
	while made < FLY_SWARMS and not cells.is_empty():
		var cell: Vector2i = cells.pop_at(SeedRNG.randi_range(0, cells.size() - 1))
		var at := Vector3.ZERO
		var found := false
		for _try in 24:
			at = Vector3(
				-FLY_REACH + (float(cell.x) + SeedRNG.randf_range(0.12, 0.88)) * step, 0.0,
				-FLY_REACH + (float(cell.y) + SeedRNG.randf_range(0.12, 0.88)) * step)
			# A spot with room all round, so the swarm has open ground to roam.
			if _bare_ground(at, FLY_AIR + FlySwarm.MIN_ROAM):
				found = true
				break
		if not found:
			continue
		FlySwarm.make(self, at + Vector3.UP * FlySwarm.FLY_HEIGHT, _fly_open)


func _fly_open(at: Vector3) -> bool:
	## True when a swarm may hang over this spot: open ground, off the path, the gate
	## apron and the foot of every structure.
	return _bare_ground(at, FLY_AIR)


func _build_fence() -> void:
	var half := 30.0
	var height := 2.2
	# The back fence stops at the gate posts, so the back gate is a real opening.
	var gate_half := 1.85
	var back_piece := half - gate_half
	for x in [-(gate_half + back_piece * 0.5), gate_half + back_piece * 0.5]:
		Grey.static_box(self, Vector3(x, height * 0.5, -half), Vector3(back_piece, height, 0.2), WOOD, Vector3.ZERO, "wood")
		for rail in 2:
			Grey.mesh_box(self, Vector3(x, 0.7 + float(rail) * 1.1, -half),
				Vector3(back_piece, 0.12, 0.26), WOOD.darkened(0.15), Vector3.ZERO, "wood")
	for side in 3:
		var pos: Vector3
		var size: Vector3
		match side:
			0:
				pos = Vector3(0, height * 0.5, half)
				size = Vector3(half * 2.0, height, 0.2)
			1:
				pos = Vector3(-half, height * 0.5, 0)
				size = Vector3(0.2, height, half * 2.0)
			_:
				pos = Vector3(half, height * 0.5, 0)
				size = Vector3(0.2, height, half * 2.0)
		Grey.static_box(self, pos, size, WOOD, Vector3.ZERO, "wood")
		# rails read as a fence instead of a wall
		for rail in 2:
			var rail_size := size
			rail_size.y = 0.12
			Grey.mesh_box(self, Vector3(pos.x, 0.7 + float(rail) * 1.1, pos.z), rail_size, WOOD.darkened(0.15), Vector3.ZERO, "wood")

	# the gate she came in through
	Grey.mesh_box(self, Vector3(0, 0.9, half + 0.02), Vector3(2.6, 1.8, 0.1), METAL.darkened(0.2), Vector3.ZERO, "metal")
	_build_back_gate()


func _build_back_gate() -> void:
	## The gate in the back fence to the streets of suburbia. It starts shut: the panels
	## are closed, a solid block fills the gap, and the interact stays off until the
	## goblin king falls.
	for x in [-1.85, 1.85]:
		Grey.static_box(self, Vector3(x, 1.2, -29.8), Vector3(0.24, 2.4, 0.32), WOOD.darkened(0.18), Vector3.ZERO, "wood")
	_gate_left = Node3D.new()
	_gate_left.position = Vector3(-1.73, 0.0, -29.78)
	add_child(_gate_left)
	_gate_right = Node3D.new()
	_gate_right.position = Vector3(1.73, 0.0, -29.78)
	add_child(_gate_right)
	for door in [[_gate_left, 1.0], [_gate_right, -1.0]]:
		var hinge: Node3D = door[0]
		var side: float = door[1]
		Grey.mesh_box(hinge, Vector3(side * 0.85, 0.95, 0.0), Vector3(1.7, 1.7, 0.1), WOOD.lightened(0.1), Vector3.ZERO, "wood")
		for rail in 2:
			Grey.mesh_box(hinge, Vector3(side * 0.85, 0.4 + float(rail) * 1.1, 0.06),
				Vector3(1.62, 0.12, 0.05), WOOD.darkened(0.18), Vector3.ZERO, "wood")
	Grey.label(self, "streets of suburbia", Vector3(0.0, 2.85, -29.6), 36, Color(1.0, 0.92, 0.78))
	# slabs on the far side, so the way out reads as a path
	for i in 4:
		Grey.mesh_box(self, Vector3(sin(float(i)) * 0.4, 0.02, -31.0 - float(i) * 2.4),
			Vector3(2.0, 0.04, 1.5), SANDSTONE, Vector3.ZERO, "stone")
	_gate_block = StaticBody3D.new()
	_gate_block.position = Vector3(0.0, 1.1, -30.0)
	_gate_block.collision_layer = Grey.LAYER_WORLD
	_gate_block.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.5, 2.2, 0.2)
	shape.shape = box
	_gate_block.add_child(shape)
	add_child(_gate_block)
	back_gate = Interact.new()
	back_gate.text = "go out to the streets of suburbia"
	back_gate.reach = 2.6
	back_gate.position = Vector3(0.0, 0.1, -28.9)
	back_gate.enabled = false
	add_child(back_gate)
	back_gate.used.connect(_go_suburbia)


func _build_jungle_gym() -> void:
	var at: Vector3 = _at["JungleGym"]
	var root := Node3D.new()
	root.name = "JungleGym"
	root.position = at
	root.rotation.y = float(_yaw.get("JungleGym", 0.0))
	add_child(root)
	_structures.append({"pos": at, "radius": 6.0, "name": "JungleGym"})

	for x in [-2.0, 2.0]:
		for z in [-2.0, 2.0]:
			Grey.mesh_cylinder(root, Vector3(x, 1.6, z), 0.08, 3.2, METAL)
			Grey.static_box(root, Vector3(x, 1.6, z), Vector3(0.18, 3.2, 0.18), METAL)

	# the platform the swarm sits on, 2.6 m up: out of reach of a thrown beanbag
	Grey.static_box(root, Vector3(0, 2.6, 0), Vector3(4.4, 0.2, 4.4), WOOD, Vector3.ZERO, "wood")
	Grey.mesh_box(root, Vector3(0, 2.72, 0), Vector3(4.4, 0.04, 4.4), TURF, Vector3.ZERO, "grass")
	Grey.static_box(root, Vector3(0, 1.4, 2.4), Vector3(2.4, 0.2, 2.4), WOOD, Vector3.ZERO, "wood")

	# rope net: paper-tier, burnable, and the first "the level is the weapon" moment
	for i in 7:
		Grey.static_box(root, Vector3(-2.2, 2.2, -1.8 + float(i) * 0.6), Vector3(0.06, 2.2, 0.06), Color(0.7, 0.62, 0.45))
	for j in 4:
		Grey.static_box(root, Vector3(-2.2, 1.2 + float(j) * 0.55, 0), Vector3(0.06, 0.06, 3.6), Color(0.7, 0.62, 0.45))

	# Monkey bars reaching out from the platform. Two side rails lie on top of the deck
	# and run out to the far posts, and the rungs hang between them at deck height. The
	# rails start a metre in from the deck edge, so the row is plainly part of the deck
	# and not a frame standing on its own.
	for x in [-0.9, 0.9]:
		Grey.mesh_box(root, Vector3(x, 2.785, 3.45), Vector3(0.1, 0.09, 4.5), METAL)
	for i in 7:
		Grey.mesh_box(root, Vector3(0, 2.785, 2.4 + float(i) * 0.55), Vector3(1.8, 0.08, 0.08), METAL)
	Grey.mesh_cylinder(root, Vector3(0.9, 1.4, 5.7), 0.09, 2.8, METAL)
	Grey.mesh_cylinder(root, Vector3(-0.9, 1.4, 5.7), 0.09, 2.8, METAL)

	# a route up for a 0.9 m child: boxes, a chair, a plank
	Grey.static_box(root, Vector3(2.8, 0.2, 1.4), Vector3(0.8, 0.4, 0.8), PAPER)
	Grey.static_box(root, Vector3(3.4, 0.55, 0.9), Vector3(0.8, 0.3, 0.8), PAPER)
	Grey.static_box(root, Vector3(3.4, 1.1, 1.9), Vector3(1.8, 0.08, 0.7), WOOD, Vector3(0, 0, -0.18))


func _build_pinata() -> void:
	## A frame of its own: the monkey bars are for climbing, and a donkey hanging among
	## the rungs read as a mistake.
	var at: Vector3 = _at["Pinata"]
	var root := Node3D.new()
	root.name = "Pinata"
	root.position = at
	root.rotation.y = float(_yaw.get("Pinata", 0.0))
	add_child(root)
	for x in [-3.1, 3.1]:
		Grey.static_box(root, Vector3(x, 1.8, 0), Vector3(0.3, 3.6, 0.3), METAL, Vector3.ZERO, "metal")
	Grey.static_box(root, Vector3(0, 3.5, 0), Vector3(6.5, 0.18, 0.2), METAL, Vector3.ZERO, "metal")
	pinata = Pinata.new()
	root.add_child(pinata)
	pinata.position = Vector3(0.0, 1.62, 0.0)
	pinata.rotation.y = 0.15
	# The beam is 6.5 m long, so its ends sit 3.25 m from the middle. The footprint has
	# to cover that, because a turn can point either end at a neighbour.
	_structures.append({"pos": at, "radius": 3.3, "name": "Pinata"})
	Grey.label(root, "PIÑATA", Vector3(0.0, 4.1, 0.0), 40, Color(1, 0.9, 0.6))


func _build_pavilion() -> void:
	var at: Vector3 = _at["Pavilion"]
	var root := Node3D.new()
	root.name = "Pavilion"
	root.position = at
	root.rotation.y = float(_yaw.get("Pavilion", 0.0))
	add_child(root)
	_structures.append({"pos": at, "radius": 3.4, "name": "Pavilion"})

	for x in [-1.8, 1.8]:
		for z in [-1.8, 1.8]:
			Grey.static_box(root, Vector3(x, 1.2, z), Vector3(0.14, 2.4, 0.14), WOOD, Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(0, 2.5, 0), Vector3(4.6, 0.16, 4.6), Color(0.72, 0.36, 0.32), Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(0, 0.8, 0), Vector3(3.0, 0.12, 1.4), WOOD, Vector3.ZERO, "wood")
	for x in [-1.2, 1.2]:
		Grey.mesh_box(root, Vector3(x, 0.4, 0), Vector3(0.12, 0.8, 0.12), WOOD)

	# the birthday candles: Red, and the tutorial row of paper decorations
	for i in 4:
		Grey.mesh_cylinder(root, Vector3(-0.8 + float(i) * 0.5, 0.92, 0.2), 0.05, 0.22, Color(0.95, 0.35, 0.3))
	Grey.label(root, "birthday candles", Vector3(0, 1.35, 0.2), 28, Color(1, 0.82, 0.7))

	var banner_colour := Color(0.95, 0.55, 0.45)
	for i in 6:
		# each streamer is a burnable link to the next (§6.4)
		var streamer := Destructible.make(root, Vector3(-2.0 + float(i) * 0.8, 1.85, 2.3),
			SpellSpec.PropMaterial.PAPER, Vector3(0.55, 0.5, 0.04), banner_colour.lerp(PAPER, float(i) / 7.0))
		streamer.loot_bonus = 0
		_prop_count += 1

	Grey.label(root, "PARTY", Vector3(0, 3.0, 0), 44, Color(1, 0.85, 0.75))


func _build_sandbox() -> void:
	var at: Vector3 = _at["Sandbox"]
	var root := Node3D.new()
	root.name = "Sandbox"
	root.position = at
	root.rotation.y = float(_yaw.get("Sandbox", 0.0))
	add_child(root)
	_structures.append({"pos": at, "radius": 5.8, "name": "Sandbox"})

	Grey.mesh_box(root, Vector3(0, 0.02, 0), Vector3(8.0, 0.04, 8.0), SAND, Vector3.ZERO, "snow")
	Grey.static_box(root, Vector3(0, 0.005, 0), Vector3(8.0, 0.02, 8.0), SAND, Vector3.ZERO, "snow")
	# the low wall eight goblins hide behind: Bounce's tutorial
	for side in 4:
		var pos: Vector3
		var size: Vector3
		if side == 0:
			pos = Vector3(0, 0.18, -4.0)
			size = Vector3(8.2, 0.36, 0.2)
		elif side == 1:
			pos = Vector3(0, 0.18, 4.0)
			size = Vector3(8.2, 0.36, 0.2)
		elif side == 2:
			pos = Vector3(-4.0, 0.18, 0)
			size = Vector3(0.2, 0.36, 8.2)
		else:
			pos = Vector3(4.0, 0.18, 0)
			size = Vector3(0.2, 0.36, 8.2)
		Grey.static_box(root, pos, size, Color(0.72, 0.62, 0.44), Vector3.ZERO, "wood")

	# a sandcastle worth breaking, and the bucket that made it
	Destructible.make(root, Vector3(-2.0, 0.28, -1.5), SpellSpec.PropMaterial.PAPER, Vector3(0.5, 0.55, 0.5), SAND)
	Grey.mesh_cylinder(root, Vector3(1.8, 0.16, 2.2), 0.18, 0.32, Color(0.35, 0.6, 0.85))
	Grey.label(root, "sandbox", Vector3(0, 1.2, 0), 30, Color(1, 0.94, 0.75))


func _build_slide() -> void:
	var at: Vector3 = _at["Slide"]
	var root := Node3D.new()
	root.name = "Slide"
	root.position = at
	root.rotation.y = float(_yaw.get("Slide", 0.0))
	add_child(root)
	# The footprint is round and wider than the slide's longest part, so the turn never
	# shortens the 2 m of grass round it.
	_structures.append({"pos": at, "radius": 6.0, "name": "Slide"})

	Grey.static_box(root, Vector3(0, 1.6, 0), Vector3(1.8, 0.16, 1.8), METAL.darkened(0.1), Vector3.ZERO, "metal")
	for x in [-0.8, 0.8]:
		for z in [-0.8, 0.8]:
			Grey.static_box(root, Vector3(x, 0.8, z), Vector3(0.12, 1.6, 0.12), METAL, Vector3.ZERO, "metal")
	# High end at the deck, low end on the grass. The sign of the tilt is the slide.
	Grey.static_box(root, Vector3(0, 0.75, -3.2), Vector3(1.4, 0.12, 5.2), Color(0.6, 0.62, 0.66), Vector3(-0.32, 0, 0), "metal")
	Grey.static_box(root, Vector3(0, 1.9, 0), Vector3(1.9, 0.1, 0.1), Color(0.95, 0.75, 0.3))

	# The combination gate (§9.3): a wall of cardboard that Alphabet Soup alone
	# cannot be bothered with, but Red + Soup lights the whole stack.
	for i in 3:
		var box := Destructible.make(root, Vector3(2.4, 0.3 + float(i) * 0.6, 0.2),
			SpellSpec.PropMaterial.WOOD, Vector3(1.2, 0.58, 0.9), Color(0.76, 0.6, 0.4))
		box.loot_bonus = 1
		_prop_count += 1
	Grey.label(root, "slide", Vector3(0, 2.6, 0), 30, Color(0.9, 0.95, 1.0))


func _build_shed() -> void:
	var at: Vector3 = _at["Shed"]
	var root := Node3D.new()
	root.name = "Shed"
	root.position = at
	root.rotation.y = float(_yaw.get("Shed", 0.0))
	add_child(root)
	_structures.append({"pos": at, "radius": 3.5, "name": "Shed"})

	var wall := Color(0.42, 0.46, 0.4)
	Grey.static_box(root, Vector3(0, 1.3, -2.2), Vector3(4.6, 2.6, 0.16), wall, Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(0, 1.3, 2.2), Vector3(4.6, 2.6, 0.16), wall, Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(-2.3, 1.3, 0), Vector3(0.16, 2.6, 4.4), wall, Vector3.ZERO, "wood")
	# The open side, with a door in the middle: two panels, not one long fin, so the shed
	# stays inside its roof and she can walk in.
	Grey.static_box(root, Vector3(2.3, 1.3, -1.4), Vector3(0.16, 2.6, 1.6), wall, Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(2.3, 1.3, 1.4), Vector3(0.16, 2.6, 1.6), wall, Vector3.ZERO, "wood")
	Grey.static_box(root, Vector3(0, 2.7, 0), Vector3(5.0, 0.16, 4.8), Color(0.36, 0.34, 0.3), Vector3.ZERO, "wood")
	Grey.mesh_box(root, Vector3(2.3, 2.0, 1.4), Vector3(0.2, 0.2, 1.2), Color(0.55, 0.55, 0.5))

	# paint cans: ceramic, so the shed is the room you break to reload
	for i in 6:
		var can := Destructible.make(root, Vector3(-1.4 + float(i) * 0.55, 0.22, 1.4),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.4, 0.44, 0.4),
			Color(0.35 + 0.1 * float(i), 0.5, 0.7 - 0.05 * float(i)))
		_prop_count += 1
	Grey.label(root, "shed · paint cans", Vector3(0, 3.1, 0), 30, Color(0.9, 1, 0.9))


func _build_lamp_posts() -> void:
	# The posts are not walls the scatter knows about, so keep a clear ring round each one.
	for at in [Vector3(3.8, 0.05, 14.6), Vector3(-5.5, 0.05, 0)]:
		LampPost.make(self, at)
		_structures.append({"pos": Vector3(at.x, 0.0, at.z), "radius": 0.9})
	# Extra streetlamps in the clear aprons round the gate, her door, the porch and the
	# back gate, so the dark yard has pools of light beyond the two checkpoint lamps.
	for at in [Vector3(-3.4, 0.05, 18.0), Vector3(2.0, 0.05, 25.6),
			Vector3(2.2, 0.05, -28.0), Vector3(-6.2, 0.05, 23.2)]:
		LampPost.decor(self, at)


func _build_bell() -> void:
	var at: Vector3 = _at["Bell"]
	var root := Node3D.new()
	root.name = "Bell"
	root.position = at
	add_child(root)
	_structures.append({"pos": at, "radius": 1.2, "name": "Bell"})
	Grey.mesh_cylinder(root, Vector3(0, 1.4, 0), 0.08, 2.8, WOOD)
	# make() places the bell in world space, so it takes the post's own spot.
	bell = SchoolBell.make(self, at + Vector3(0, 2.9, 0))
	Grey.label(root, "the bell", Vector3(0, 3.6, 0), 40, Color(1, 1, 0.85))


# ---------------------------------------------------------------- the layout

func _plan_layout() -> void:
	## §10.1.5: every structure takes a seeded spot with open ground around it. The
	## planner runs before anything is built, so no structure can trap another one, the
	## gate, the path or her door.
	## The gap rule: two footprints keep STRUCTURE_GAP metres of grass between them, so a
	## 90 cm child can always walk through.
	var blocks: Array = [
		{"pos": Vector3(0, 0, 17), "radius": 5.0},      # the gate and its apron
		{"pos": Vector3(0, 0, -29.5), "radius": 4.0},  # the back gate and its apron
		{"pos": Vector3(2.4, 0, 21.5), "radius": 1.2},  # where the salt tin lands
		{"pos": Vector3(3.6, 0, 27.5), "radius": 3.0},  # the way to her door
		{"pos": Vector3(-4, 0, 22), "radius": 3.6},     # the porch wall
		{"pos": Vector3(3.8, 0, 14.6), "radius": 1.4},  # the near lamp post
		{"pos": Vector3(-5.5, 0, 0), "radius": 1.4},    # the far lamp post
	]
	# The path stays clear, so she always has somewhere to walk in from the gate.
	for i in 4:
		blocks.append({"pos": Vector3(sin(float(i)) * 0.6, 0, 14.0 - float(i) * 2.6), "radius": 1.6})

	_place_structure("JungleGym", 6.0, blocks)
	_place_structure("Pinata", 3.3, blocks)
	_place_structure("Pavilion", 3.4, blocks)
	_place_structure("Sandbox", 5.8, blocks)
	_place_structure("Slide", 6.0, blocks)
	_place_structure("Shed", 3.5, blocks)
	# The bell stays in the far half: the tutorial says "the bell at the far end", and a
	# bell by the gate would end the chapter in the first ten seconds.
	_place_structure("Bell", 1.2, blocks, 2.0)

	# A building turns a new way each seed, so the yard reads differently even when one
	# lands near the same spot. The turn is in eighths of a circle: eight clear ways to
	# face, and the footprint is round, so the 2 m gap holds whatever the turn.
	_yaw["JungleGym"] = _seed_yaw()
	_yaw["Pinata"] = _seed_yaw()
	_yaw["Pavilion"] = _seed_yaw()
	_yaw["Sandbox"] = _seed_yaw()
	_yaw["Slide"] = _seed_yaw()
	_yaw["Shed"] = _seed_yaw()

	# The spare clusters are structures too, so they follow the same gap rule and take
	# their own turn.
	_module_slots.clear()
	for i in SeedRNG.randi_range(2, 3):
		var at := _open_point(5.0, blocks)
		_module_slots.append({"at": at, "yaw": _seed_yaw()})
		blocks.append({"pos": at, "radius": 5.0})


func _place_structure(which: String, radius: float, blocks: Array, far_z: float = YARD_Z) -> void:
	var at := _open_point(radius, blocks, far_z)
	_at[which] = at
	blocks.append({"pos": at, "radius": radius})


func _open_point(radius: float, blocks: Array, far_z: float = YARD_Z) -> Vector3:
	## A random spot with room around it. The seed decides where it tries, so one seed
	## always builds the same yard. If the yard is crowded, a grid sweep finds a home
	## rather than leaving a structure at the middle.
	for _try in LAYOUT_TRIES:
		var at := Vector3(SeedRNG.randf_range(-YARD_X, YARD_X), 0.0,
			SeedRNG.randf_range(-YARD_Z, far_z))
		if _open_at(at, radius, blocks):
			return at
	var z := -YARD_Z
	while z <= far_z:
		var x := -YARD_X
		while x <= YARD_X:
			var at := Vector3(x, 0.0, z)
			if _open_at(at, radius, blocks):
				return at
			x += 2.0
		z += 2.0
	return Vector3(0, 0, 0)


func _open_at(at: Vector3, radius: float, blocks: Array) -> bool:
	for block in blocks:
		if at.distance_to(block.pos) < radius + float(block.radius) + STRUCTURE_GAP:
			return false
	return true


func _seed_yaw() -> float:
	## A building faces one of eight ways. The seed picks which.
	return TAU * float(SeedRNG.randi_range(0, 7)) / 8.0


func _turned(which: String, offset: Vector3) -> Vector3:
	## A spot written in a building's own space, turned with the building.
	return _at[which] + offset.rotated(Vector3.UP, float(_yaw.get(which, 0.0)))


# ---------------------------------------------------------------- seeded dressing

func _build_modules() -> void:
	## §10.1.3: fill the spare slots from the kit with the seed. How many clusters come,
	## which ones, and where they stand all change every run.
	## The cheaper cluster takes the spot nearest the gate, so the difficulty ramp never
	## runs backwards.
	var count := _module_slots.size()
	var kinds := [0, 1, 2, 3]
	var chosen: Array = []
	for i in count:
		var kind: int = SeedRNG.randi_range(0, kinds.size() - 1)
		chosen.append(kinds[kind])
		kinds.remove_at(kind)

	chosen.sort_custom(func(a, b): return MODULE_COST[a] < MODULE_COST[b])
	var slots: Array = _module_slots.duplicate()
	slots.sort_custom(func(a, b): return _gate_gap(a["at"]) < _gate_gap(b["at"]))
	for i in chosen.size():
		_place_module(chosen[i], slots[i]["at"], slots[i]["yaw"])


func _gate_gap(point: Vector3) -> float:
	## How far a slot sits from the gate she walks in at.
	return Vector2(point.x, point.z - 17.0).length()


func _place_module(kind: int, at: Vector3, yaw: float = 0.0) -> void:
	var root := Node3D.new()
	root.name = "module_%d" % kind
	root.position = at
	root.rotation.y = yaw
	root.add_to_group("module_cluster")
	root.set_meta("kind", kind)
	root.set_meta("cost", MODULE_COST[kind])
	add_child(root)
	_structures.append({"pos": at, "radius": 5.0})
	match kind:
		0:
			# a driveway of flowerpots and a mailbox
			Grey.label(root, "driveway", Vector3(0, 1.6, 0), 30, Color(0.9, 0.85, 0.95))
			for i in 5:
				Destructible.make(root, Vector3(-2.0 + float(i) * 1.0, 0.21, 0),
					SpellSpec.PropMaterial.CERAMIC, Vector3(0.4, 0.42, 0.4),
					CERAMIC.lerp(Color(0.55, 0.4, 0.65), float(i) / 5.0))
				_prop_count += 1
			Grey.static_box(root, Vector3(2.6, 0.7, 0.4), Vector3(0.3, 1.4, 0.3), METAL)
			Grey.static_box(root, Vector3(2.6, 1.5, 0.4), Vector3(0.5, 0.35, 0.7), METAL)
		1:
			# a hedge cross she can wilt with Green
			Grey.label(root, "hedges", Vector3(0, 1.7, 0), 30, Color(0.8, 0.95, 0.8))
			for i in 4:
				Destructible.make(root, Vector3(-3.0 + float(i) * 2.0, 0.5, 0),
					SpellSpec.PropMaterial.PAPER, Vector3(1.6, 1.0, 0.9), Color(0.3, 0.45, 0.28))
				_prop_count += 1
			for i in 3:
				Destructible.make(root, Vector3(0, 0.5, -2.4 + float(i) * 1.4),
					SpellSpec.PropMaterial.PAPER, Vector3(0.9, 1.0, 1.2), Color(0.28, 0.42, 0.26))
				_prop_count += 1
		2:
			# the tool corner: crates and a wheelbarrow
			Grey.label(root, "tool corner", Vector3(0, 2.2, 0), 30, Color(1, 0.92, 0.8))
			for i in 6:
				Destructible.make(root, Vector3(-1.5 + float(i % 3) * 1.2, 0.36 + float(i / 3) * 0.72, 0.4),
					SpellSpec.PropMaterial.WOOD, Vector3(0.9, 0.7, 0.7), Color(0.58, 0.42, 0.28))
				_prop_count += 1
			Grey.static_box(root, Vector3(1.8, 0.4, -1.2), Vector3(1.0, 0.5, 0.6), METAL)
			Grey.mesh_cylinder(root, Vector3(1.8, 0.25, -1.2), 0.22, 0.1, Color(0.2, 0.2, 0.22), Vector3(PI * 0.5, 0, 0))
		3:
			# a party table left out in the rain
			Grey.label(root, "party table", Vector3(0, 1.9, 0), 30, Color(1, 0.85, 0.9))
			Grey.static_box(root, Vector3(0, 0.8, 0), Vector3(2.6, 0.12, 1.2), WOOD)
			for x in [-1.1, 1.1]:
				Grey.static_box(root, Vector3(x, 0.4, 0), Vector3(0.12, 0.8, 0.12), WOOD)
			for i in 4:
				Destructible.make(root, Vector3(-0.9 + float(i) * 0.6, 1.06, 0),
					SpellSpec.PropMaterial.GLASS, Vector3(0.2, 0.4, 0.2), Color(0.6, 0.85, 0.85))
				_prop_count += 1
			for i in 2:
				Destructible.make(root, Vector3(-1.6 + float(i) * 3.2, 0.35, 0.9),
					SpellSpec.PropMaterial.CERAMIC, Vector3(0.32, 0.7, 0.32), Color(0.5, 0.62, 0.4))
				_prop_count += 1


func _scatter_props(target: int) -> void:
	## §6: a third of what she can break is ceramic, because colour only comes from
	## ceramic and colour is the thing that can run dry.
	var materials: Array[int] = []
	var weights := [
		[SpellSpec.PropMaterial.CERAMIC, 0.32],
		[SpellSpec.PropMaterial.WOOD, 0.20],
		[SpellSpec.PropMaterial.PAPER, 0.16],
		[SpellSpec.PropMaterial.GLASS, 0.14],
		[SpellSpec.PropMaterial.METAL, 0.09],
		[SpellSpec.PropMaterial.STONE, 0.09],
	]
	var weight_values: Array = []
	for w in weights:
		weight_values.append(w[1])
	while materials.size() < target:
		var index := SeedRNG.pick_weighted(weight_values)
		materials.append(weights[index][0])

	var placed: Array[Vector3] = []
	var attempts := 0
	for material in materials:
		var size := _size_for(material)
		var pos := Vector3.ZERO
		var ok := false
		while attempts < 900 and not ok:
			attempts += 1
			pos = Vector3(SeedRNG.randf_range(-27.0, 27.0), 0.0, SeedRNG.randf_range(-27.0, 27.0))
			if pos.distance_to(Vector3(0, 0, 17)) < 3.5:
				continue
			var blocked := false
			for structure in _structures:
				# The footprint plus a strip of grass, so the ground round a structure stays
				# open and the loot beside it is easy to see.
				if pos.distance_to(structure.pos) < float(structure.radius) + 0.8:
					blocked = true
					break
			if blocked:
				continue
			for other in placed:
				if pos.distance_to(other) < 1.5:
					blocked = true
					break
			if blocked:
				continue
			ok = true
		if not ok:
			continue
		placed.append(pos)
		var colour := _colour_for(material)
		var prop := Destructible.make(self, pos + Vector3.UP * size.y * 0.5, material, size, colour)
		prop.rotation.y = SeedRNG.randf_range(0.0, TAU)
		prop.add_to_group("scattered")
		_prop_count += 1


func _size_for(material: int) -> Vector3:
	match material:
		SpellSpec.PropMaterial.PAPER:
			return Vector3(0.55, 0.72, 0.06)
		SpellSpec.PropMaterial.WOOD:
			return Vector3(0.7, 0.66, 0.7)
		SpellSpec.PropMaterial.CERAMIC:
			return Vector3(0.36, 0.42, 0.36)
		SpellSpec.PropMaterial.GLASS:
			return Vector3(0.26, 0.46, 0.26)
		SpellSpec.PropMaterial.METAL:
			return Vector3(0.26, 0.36, 0.26)
		_:
			return Vector3(0.8, 0.52, 0.8)


func _colour_for(material: int) -> Color:
	match material:
		SpellSpec.PropMaterial.PAPER:
			return Color(0.86, 0.78, 0.6).lightened(SeedRNG.randf_range(-0.05, 0.1))
		SpellSpec.PropMaterial.WOOD:
			return WOOD.lightened(SeedRNG.randf_range(-0.08, 0.1))
		SpellSpec.PropMaterial.CERAMIC:
			return CERAMIC.lerp(Color(0.6, 0.45, 0.7), SeedRNG.randf())
		SpellSpec.PropMaterial.GLASS:
			return Color(0.6, 0.82, 0.86).lightened(SeedRNG.randf_range(-0.05, 0.12))
		SpellSpec.PropMaterial.METAL:
			return METAL.lightened(SeedRNG.randf_range(-0.08, 0.12))
		_:
			return Color(0.52, 0.52, 0.55)


func _build_shelf_line() -> void:
	## §10.1: every room needs a shelf line — knockable props above head height that the
	## cat can reach and Mira cannot. A knock pays double, so this is where the room's
	## best components are. The back fence carries its own shelf, or the row would hang
	## in mid-air.
	## The back fence carries its own shelf, split round the back gate so the way out
	## stays clear. The pavilion and gym carry a row each as well.
	for x in [-14.5, 14.5]:
		Grey.static_box(self, Vector3(x, 2.14, -29.5), Vector3(25.0, 0.12, 0.8), WOOD, Vector3.ZERO, "wood")
	for x in [-24.0, -14.4, -4.8, 4.8, 14.4, 24.0]:
		Grey.static_box(self, Vector3(x, 2.0, -29.7), Vector3(0.16, 0.16, 0.7), WOOD, Vector3.ZERO, "wood")
	var shelf_xs := [-26.0, -21.4, -16.8, -12.2, -7.6, 6.2, 10.8, 15.4, 20.0, 24.6]
	for i in shelf_xs.size():
		var x: float = shelf_xs[i]
		var material := SpellSpec.PropMaterial.CERAMIC if i % 3 != 2 else SpellSpec.PropMaterial.GLASS
		var size := _size_for(material)
		var prop := Destructible.make(self, Vector3(x, 2.2 + size.y * 0.5, -29.4),
			material, size, _colour_for(material), true)
		prop.rotation.y = SeedRNG.randf_range(0.0, TAU)
		_prop_count += 1

	# Keep the row on the pavilion roof, not hanging over its edges.
	for i in 5:
		var prop := Destructible.make(self, _turned("Pavilion", Vector3(-2.0 + float(i) * 1.0, 2.72, 0.0)),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.36, 0.3), CERAMIC.lightened(0.1 * float(i)), true)
		_prop_count += 1

	for i in 4:
		var prop := Destructible.make(self, _turned("JungleGym", Vector3(-1.2 + float(i) * 0.8, 2.9, 0.0)),
			SpellSpec.PropMaterial.GLASS, Vector3(0.22, 0.4, 0.22), Color(0.7, 0.9, 0.85), true)
		_prop_count += 1

	# A low porch wall by the gate, so the cat has something to knock down in the
	# first ten seconds and teaches the player what a shelf line is worth.
	Grey.static_box(self, Vector3(-4.0, 0.6, 22.0), Vector3(6.0, 1.2, 0.24), Color(0.62, 0.56, 0.46))
	_structures.append({"pos": Vector3(-4.0, 0.0, 22.0), "radius": 3.2})
	for i in 4:
		var prop := Destructible.make(self, Vector3(-6.2 + float(i) * 1.5, 1.38, 22.0),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.36, 0.3), CERAMIC.lerp(Color(0.55, 0.45, 0.7), 0.25 * float(i)), true)
		_prop_count += 1


func _build_spawn_sites() -> void:
	## §8.3: a chapter is crowded. The director keeps these places in reserve, and the
	## platform swarm is one of them. Each site moves with the structure it belongs to.
	var gym: Vector3 = _at["JungleGym"]
	var sandbox: Vector3 = _at["Sandbox"]
	var pinata_at: Vector3 = _at["Pinata"]
	var pavilion: Vector3 = _at["Pavilion"]
	_sites = [
		{"pos": gym + Vector3(0, 2.75, 0), "spread": 1.7, "platform": true},
		{"pos": sandbox + Vector3(0, 0.1, 0), "spread": 2.4, "platform": false},
		{"pos": pinata_at + Vector3(0, 0.1, 0), "spread": 2.0, "platform": false},
		{"pos": pavilion + Vector3(0, 0.1, 0), "spread": 1.5, "platform": false},
		{"pos": _turned("Shed", Vector3(0, 0.1, 3.4)), "spread": 1.0, "platform": false},
	]


func _build_caches() -> void:
	## The level gives exactly three stickers: one new glitter colour, one new carrier
	## and one new twist. The seed picks which three and which authored spot each one
	## takes, so no roll can softlock the level. Breaks and monsters can throw out random
	## stickers of their own, mostly carriers and twists.
	var rolled := ComponentPocket.roll_playground_stickers()
	chosen_glitter = int(rolled.get("glitter", -1))
	chosen_carrier = int(rolled.get("carrier", -1))
	chosen_twist = int(rolled.get("twist", -1))
	# The new glitter colour lies near the gate path.
	if chosen_glitter >= 0:
		var glitter_at := _free_spot([Vector3(2.2, 0.32, 6.0), Vector3(-1.8, 0.32, 8.8), Vector3(5.2, 0.32, 3.0)])
		ComponentDrop.make(self, glitter_at, -1, -1, Vector3.ZERO, chosen_glitter)
		_reserve(glitter_at, 1.2)
	# The new carrier sits by the party pavilion.
	if chosen_carrier >= 0:
		var carrier_at := _free_spot([_turned("Pavilion", Vector3(0.6, 1.0, 0.1)),
			_turned("Pavilion", Vector3(-3.4, 0.32, -2.6)), _turned("Pavilion", Vector3(3.4, 0.32, 3.4))], "Pavilion")
		ComponentCache.make(self, carrier_at, chosen_carrier)
		_reserve(carrier_at, 1.2)
	# The new twist sits by the piñata.
	if chosen_twist >= 0:
		var twist_at := _free_spot([_turned("Pinata", Vector3(2.6, 0.32, 0.9)),
			_turned("Pinata", Vector3(-2.2, 0.32, 2.4)), _turned("Pinata", Vector3(0.4, 0.32, -2.6))], "Pinata")
		ComponentCache.make(self, twist_at, -1, chosen_twist)
		_reserve(twist_at, 1.2)
	# The yard holds a jar of Silver only while she needs Silver.
	if GlitterPouch.needs_silver():
		var jar := _free_spot([_turned("Pavilion", Vector3(-0.6, 1.0, 0.0)), _turned("Pavilion", Vector3(-3.6, 0.32, 2.0)),
			_turned("Pavilion", Vector3(4.6, 0.32, -2.4))], "Pavilion")
		GlitterCache.make(self, jar, SpellSpec.Glitter.SILVER, 6)
		_reserve(jar, 1.2)
	# A potion bottle: rare, and the only way to a second potion here.
	var bottle := _free_spot([Vector3(0.9, 0.36, 12.6), Vector3(-6.2, 0.36, 8.4), Vector3(6.4, 0.36, 4.6)])
	PotionBottle.make(self, bottle)
	_reserve(bottle, 1.2)


func _free_spot(spots: Array, skip: String = "") -> Vector3:
	## A cache is no use inside a wall. Take the authored spots that stand on open ground
	## near their own structure, and pick one with the seed. If the yard is crowded, the
	## first spot still wins: a sticker on the floor is better than none.
	var open: Array = []
	for spot in spots:
		if _spot_open(spot, skip):
			open.append(spot)
	if open.is_empty():
		return spots[0]
	return open[SeedRNG.randi_range(0, open.size() - 1)]


func _spot_open(spot: Vector3, skip: String = "") -> bool:
	if absf(spot.x) > 27.0 or spot.z < -27.0 or spot.z > 27.0:
		return false
	if Vector2(spot.x, spot.z - 17.0).length() < 2.0:
		return false
	for structure in _structures:
		if String(structure.get("name", "")) == skip:
			continue
		if spot.distance_to(structure.pos) < float(structure.radius) + 0.6:
			return false
	return true


func _reserve(at: Vector3, radius: float) -> void:
	## Keep the scatter clear of a spot that holds something worth walking to.
	_structures.append({"pos": at, "radius": radius})


# ---------------------------------------------------------------- runtime

func _process(delta: float) -> void:
	## One group at a time, only while the crowd is below the target for this point in
	## the chapter, and only while the budget lasts. When the budget is spent and the
	## yard is clear, the goblin king comes out with his gang. While he lives, another
	## standard group runs out whenever his escorts are gone.
	if not GameState.running or GameState.finished:
		return
	if not _boss_spawned:
		if _goblins_left > 0:
			_director_timer -= delta
			if _director_timer > 0.0:
				return
			_director_timer = DIRECTOR_GAP
			if get_tree().get_nodes_in_group("monster").size() >= target_live():
				return
			_spawn_group(_pick_site())
			return
		if get_tree().get_nodes_in_group("monster").is_empty():
			_spawn_boss()
		return
	if _boss_defeated:
		_check_all_toaded()
		if GameState.demo_mode:
			_loop_reset_wait -= delta
			if _loop_reset_wait <= 0.0:
				_reset_enemy_loop()
		return
	if not boss_alive():
		return
	if escorts_left() > 0:
		_escort_delay = ESCORT_WAVE_GAP
		return
	_escort_delay -= delta
	if _escort_delay <= 0.0:
		_escort_delay = ESCORT_WAVE_GAP
		_spawn_escorts(_pick_site())


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead and not boss.is_queued_for_deletion()


func escorts_left() -> int:
	## How many of the king's goblins still stand.
	var live: Array = []
	for node in _escorts:
		if is_instance_valid(node) and not node.dead and not node.is_queued_for_deletion():
			live.append(node)
	_escorts = live
	return _escorts.size()


func _pick_boss_site() -> Dictionary:
	## The king and his gang take a ground site, never the climbing frame.
	var far: Array = []
	var ground: Array = []
	for site in _sites:
		if bool(site.platform):
			continue
		ground.append(site)
		if site.pos.distance_to(player.global_position) >= SPAWN_SAFE_GAP:
			far.append(site)
	var choices: Array = far if not far.is_empty() else ground
	if choices.is_empty():
		return _pick_site()
	return choices[SeedRNG.randi_range(0, choices.size() - 1)]


func _spawn_boss() -> void:
	## The playground bully steps out when the last of the yard's goblins is gone.
	if _boss_spawned:
		return
	_boss_spawned = true
	var site := _pick_boss_site()
	boss = GoblinKing.new()
	_spawn_root.add_child(boss)
	boss.global_position = site.pos + Vector3.UP * 0.1
	boss.defeated.connect(_on_boss_defeated)
	_spawned += 1
	_spawn_escorts(site)
	_escort_delay = ESCORT_WAVE_GAP
	GameState.toast.emit("The Goblin King, the playground bully, is out with his gang!")


func _spawn_escorts(site: Dictionary) -> void:
	## A standard group of goblins, like any group the director lets out, with one
	## slingshot kid in it as well.
	var spread: float = site.spread
	var count := SeedRNG.randi_range(GROUP_MIN, GROUP_MAX)
	var leader := SeedRNG.randf() < GROUP_LEADER
	var sling := SeedRNG.randi_range(1 if leader else 0, count - 1)
	for i in count:
		var goblin := Goblin.new()
		# set before the body is built, so he wears his gear from the first frame
		if leader and i == 0:
			goblin.kind = Goblin.Kind.LEADER
		elif i == sling:
			goblin.kind = Goblin.Kind.SLINGSHOT
		_spawn_root.add_child(goblin)
		var offset := Vector3(SeedRNG.randf_range(-spread, spread), 0.0, SeedRNG.randf_range(-spread, spread))
		goblin.global_position = site.pos + offset + Vector3.UP * 0.1
		if bool(site.platform):
			goblin.global_position.y = 2.85
		_escorts.append(goblin)
		_spawned += 1


func _on_boss_defeated() -> void:
	if _boss_defeated:
		return
	_boss_defeated = true
	DestructionManager.fanfare()
	if GameState.demo_mode:
		# Demo mode loops: the goblins come back for another round, with the same
		# budget and the king at the end again.
		_loop_reset_wait = LOOP_RESET_DELAY
		GameState.toast.emit("The Goblin King is beaten! The goblins come back for another round. F2 for the full game.")
		return
	_open_back_gate()
	GameState.toast.emit("The Goblin King is beaten! The back gate is open.")


func _reset_enemy_loop() -> void:
	## Demo mode only: the yard is an endless loop. The goblins still in the yard go,
	## and the budget starts again with the same count, so the king comes back at the
	## end. Everything else stays as it is: broken props, drops on the floor, caches
	## and toads.
	for child in _spawn_root.get_children():
		if child.is_in_group("monster") and not child.is_queued_for_deletion():
			child.queue_free()
	if boss != null and is_instance_valid(boss) and not boss.is_queued_for_deletion():
		boss.queue_free()
	boss = null
	_escorts.clear()
	_escort_delay = 0.0
	_boss_spawned = false
	_boss_defeated = false
	_goblins_left = GOBLIN_BUDGET
	_director_timer = 0.0
	_spawned = 0
	_toads_from = GameState.toads_made
	_loop_reset_wait = 0.0


func _open_back_gate() -> void:
	back_gate.enabled = true
	if _gate_block != null and is_instance_valid(_gate_block):
		_gate_block.queue_free()
		_gate_block = null
	if _gate_left == null or _gate_right == null:
		return
	var swing := create_tween()
	swing.set_parallel(true)
	swing.set_trans(Tween.TRANS_CUBIC)
	swing.set_ease(Tween.EASE_OUT)
	swing.tween_property(_gate_left, "rotation:y", 1.85, 0.8)
	swing.tween_property(_gate_right, "rotation:y", -1.85, 0.8)


func _go_suburbia() -> void:
	if GameState.demo_mode:
		GameState.toast.emit("The town is in full game mode. Press F2 for the full game.")
		return
	if not _boss_defeated:
		return
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "suburbia")


func target_live() -> int:
	## How many goblins the chapter wants alive right now. It rises with time, and props
	## broken can pull it up faster: a player who clears the yard is never left alone.
	var by_time := clampf(GameState.elapsed / DIRECTOR_TIME, 0.0, 1.0)
	var progress := maxf(by_time, props_broken_ratio())
	return clampi(LIVE_START + int(roundf(float(LIVE_END - LIVE_START) * progress)),
		LIVE_START, LIVE_MONSTER_CAP - 4)


func _pick_site() -> Dictionary:
	## Never drop a goblin on her. If every site is close, the nearest is still better
	## than no goblin at all.
	var far := []
	for site in _sites:
		var gap: float = site.pos.distance_to(player.global_position)
		if gap >= SPAWN_SAFE_GAP:
			far.append(site)
	var choices: Array = far if not far.is_empty() else _sites
	return choices[SeedRNG.randi_range(0, choices.size() - 1)]


func _spawn_group(site: Dictionary) -> void:
	## A group of goblins. Three groups in four bring the paper-crown leader, and every
	## group holds one slingshot kid, so the long-range threat always turns up.
	var count := SeedRNG.randi_range(GROUP_MIN, GROUP_MAX)
	var leader := SeedRNG.randf() < GROUP_LEADER
	var sling := SeedRNG.randi_range(1 if leader else 0, count - 1)
	for i in count:
		if _goblins_left <= 0:
			break
		# one goblin of the group wears the crown the others listen to
		_spawn_goblin(site, leader and i == 0, i == sling)


func _spawn_goblin(site: Dictionary, leader: bool, slingshot: bool = false) -> void:
	var spread: float = site.spread
	var offset := Vector3(SeedRNG.randf_range(-spread, spread), 0.0, SeedRNG.randf_range(-spread, spread))
	var goblin := Goblin.new()
	# set before the body is built, so he wears his gear from the first frame
	if leader:
		goblin.kind = Goblin.Kind.LEADER
	elif slingshot:
		goblin.kind = Goblin.Kind.SLINGSHOT
	_spawn_root.add_child(goblin)
	goblin.global_position = site.pos + offset + Vector3.UP * 0.1
	if site.platform:
		goblin.global_position.y = 2.85
	_goblins_left -= 1
	_spawned += 1


func props_broken_ratio() -> float:
	return float(GameState.props_broken) / maxf(float(_prop_count), 1.0)


func _build_room_door() -> void:
	## Her room is through this door by the gate. It is the one quiet place in the yard.
	var at := Vector3(3.6, 0.0, 29.2)
	Grey.mesh_box(self, at + Vector3(0.0, 1.0, 0.65), Vector3(1.3, 2.0, 0.12),
		Color(0.32, 0.24, 0.2))
	Grey.mesh_sphere(self, at + Vector3(-0.45, 1.0, 0.55), 0.05, Color(0.85, 0.72, 0.35))
	Grey.label(self, "her room", at + Vector3(0.0, 2.4, 0.0), 30, Color(1, 0.9, 0.75))
	var door := Interact.new()
	door.text = "go inside to her room"
	door.reach = 2.0
	door.position = at + Vector3(0.0, 0.1, 0.0)
	add_child(door)
	door.used.connect(_enter_room)


func _enter_room() -> void:
	if GameState.demo_mode:
		GameState.toast.emit("Her room is in full game mode. Press F2 for the full game.")
		return
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "bedroom")


func _check_all_toaded() -> void:
	## §8.3: the yard's own unlock. It pays only when the budget is spent, nothing is
	## left standing, and every monster the yard let out became a toad.
	if _cleared or _goblins_left > 0 or _spawned <= 0:
		return
	if not get_tree().get_nodes_in_group("monster").is_empty():
		return
	_cleared = true
	var here := GameState.toads_made - _toads_from
	if here < _spawned:
		GameState.toast.emit("%d of %d became toads. The wardrobe pays only for all of them." % [
			here, _spawned])
		return
	var fresh := Wardrobe.complete_level(LEVEL_ID)
	if fresh.is_empty():
		GameState.toast.emit("Every one a toad. There is nothing new left in the wardrobe.")
	else:
		GameState.toast.emit("Every one a toad! New clothes: %s" % ", ".join(PackedStringArray(fresh)))
