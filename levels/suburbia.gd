class_name Suburbia extends Node3D
## The hub world: the streets of suburbia. Main Street runs across the map, High Street
## runs north from it to the town square, and the way back to the playground is on the
## south side of Main Street. Ogres spawn on a timer, and some bring goblins along.
## No spell stickers are placed here, though breaks can throw out a random one; jars
## of glitter stand about the town. The hospital, the open air market, the school and
## the laundromat and fire station each have a gate with two colour locks: break
## either lock with the right colour and that gate opens for good. The town hall and
## the hidden lane open with the story.

const ENTRY := Vector3(0.0, 0.2, 4.9)
const ENTRY_LOOK := Vector3(0.0, 1.2, -8.0)
## The middle of the town square, at the north end of High Street.
const SQUARE_Z := -32.0

## Ogres arrive one at a time, on a timer, until this many have come out this visit.
const OGRE_BUDGET := 8
const OGRE_FIRST_DELAY := 6.0
const OGRE_GAP := 8.0
## How many monsters the town lets stand at once.
const LIVE_CAP := 6
## An ogre never comes out closer than this to her, unless every spot is that close.
const SPAWN_SAFE_GAP := 10.0
## The usual goblin group that follows an ogre: 2 to 4 kids, and three groups in four
## bring the paper-crown leader. An ogre brings a group half the time.
const GOBLIN_MIN := 2
const GOBLIN_MAX := 4
const GOBLIN_LEADER_CHANCE := 0.75
const OGRE_ESCORT_CHANCE := 0.5

const LAWN := Color(0.30, 0.42, 0.24)
const ASPHALT := Color(0.24, 0.24, 0.27)
const PAVEMENT := Color(0.62, 0.6, 0.56)
const SQUARE_STONE := Color(0.58, 0.54, 0.48)
const STONE := Color(0.7, 0.66, 0.58)
const BRICK := Color(0.62, 0.42, 0.34)
const GLASS := Color(0.42, 0.56, 0.68)
const ROCK := Color(0.52, 0.52, 0.5)
const WOOD := Color(0.52, 0.38, 0.26)
const LINE := Color(0.9, 0.86, 0.68)
const POT_COLOURS := [
	Color(0.82, 0.48, 0.36), Color(0.62, 0.66, 0.78), Color(0.78, 0.72, 0.5),
]
const JAR_COLOUR := Color(0.62, 0.82, 0.84)
const BODIES := [
	Color(0.78, 0.72, 0.6), Color(0.66, 0.74, 0.78), Color(0.82, 0.68, 0.6),
	Color(0.72, 0.78, 0.66),
]
const ROOFS := [
	Color(0.46, 0.3, 0.26), Color(0.34, 0.36, 0.42), Color(0.5, 0.34, 0.3),
	Color(0.4, 0.36, 0.32),
]
## What each exit says in a toast.
const EXIT_NAMES := {
	"hospital": "The hospital",
	"open_air_market": "The open air market",
	"school": "The school",
	"laundromat_fire_station": "The laundromat and fire station",
	"town_hall": "The town hall",
	"hidden_lane": "The hidden lane",
}
## What an open exit says on its prompt.
const EXIT_OPEN_TEXT := {
	"hospital": "enter the hospital",
	"open_air_market": "enter the open air market",
	"school": "enter the school",
	"laundromat_fire_station": "enter the laundromat and fire station",
	"town_hall": "enter the town hall",
	"hidden_lane": "enter the hidden lane",
}
## What a locked gate tells her it needs. Each gate opens with either of two colours.
const GATE_LOCK_HINTS := {
	"hospital": "This gate is locked. Burn the wood with Red, or charge the metal box with Yellow.",
	"open_air_market": "This gate is locked. Burn the wood with Red, or soften the stone with Green.",
	"school": "This gate is locked. Freeze the glass with Blue, or charge the metal bell with Yellow.",
	"laundromat_fire_station": "This gate is locked. Freeze the glass with Blue, or soften the stone with Green.",
}

var player: Girl
## The exits, by name: "hospital", "open_air_market", "school",
## "laundromat_fire_station", "town_hall", "hidden_lane". Each one is an Interact; a
## locked one says so when she tries it.
var locked_exits: Dictionary = {}
## The gate locks for each town exit, keyed by exit name: two Destructible props each.
var gate_locks: Dictionary = {}

var _exit_tags: Dictionary = {}
var _exit_locked_text: Dictionary = {}
var _spawn_root: Node3D
var _sites: Array[Vector3] = []
var _ogres_left := OGRE_BUDGET
var _spawn_timer := OGRE_FIRST_DELAY
var _spawned := 0


func build(p_player: Girl) -> void:
	player = p_player
	_spawn_root = Node3D.new()
	_spawn_root.name = "Spawned"
	add_child(_spawn_root)
	_build_ground()
	_build_houses()
	_build_street_furniture()
	_build_hospital()
	_build_town_hall()
	_build_hidden_lane()
	_build_market()
	_build_school()
	_build_laundromat()
	_build_gate_locks()
	_build_door()
	_build_glitter()
	_build_spawn_sites()
	_refresh_exits()


func entry_look() -> Vector3:
	## She comes out of the playground looking down the street.
	return ENTRY_LOOK


func _build_ground() -> void:
	# One wide lawn under the whole town, from Main Street out to the town hall.
	Grey.static_box(self, Vector3(0, -0.5, -10), Vector3(96, 1, 88), LAWN, Vector3.ZERO, "grass")
	# the road across the middle of the map, with a dashed line down it
	Grey.mesh_box(self, Vector3(0, 0.012, 0), Vector3(64, 0.024, 8.0), ASPHALT, Vector3.ZERO, "asphalt")
	for i in 16:
		Grey.mesh_box(self, Vector3(-30.0 + float(i) * 4.0, 0.03, 0.0), Vector3(1.8, 0.01, 0.16), LINE)
	# a pavement on each side of the road
	for z in [-5.0, 5.0]:
		Grey.mesh_box(self, Vector3(0, 0.03, z), Vector3(64, 0.06, 1.8), PAVEMENT, Vector3.ZERO, "stone")
	# High Street runs north from Main Street to the town square
	Grey.mesh_box(self, Vector3(0, 0.012, -13.0), Vector3(8.0, 0.024, 18.0), ASPHALT, Vector3.ZERO, "asphalt")
	for i in 4:
		Grey.mesh_box(self, Vector3(0.0, 0.03, -6.0 - float(i) * 4.0), Vector3(0.16, 0.01, 1.8), LINE)
	for x in [-5.0, 5.0]:
		Grey.mesh_box(self, Vector3(x, 0.03, -13.95), Vector3(1.8, 0.06, 16.1), PAVEMENT, Vector3.ZERO, "stone")
	# the town square at the top of High Street
	Grey.mesh_box(self, Vector3(0, 0.02, SQUARE_Z), Vector3(24.0, 0.04, 20.0), SQUARE_STONE, Vector3.ZERO, "stone")


func _build_houses() -> void:
	# Far side: only the corner houses, so High Street can run north between them.
	# Near side: four more, with a gap in the middle for the gate back to the playground.
	var index := 0
	for x in [-18.0, 18.0]:
		_house(Vector3(x, 0.0, -12.0), index, 1.0)
		index += 1
	for x in [-22.0, -10.0, 10.0, 22.0]:
		_house(Vector3(x, 0.0, 13.0), index, -1.0)
		index += 1


func _house(at: Vector3, index: int, facing: float) -> void:
	var body: Color = BODIES[index % BODIES.size()]
	var roof: Color = ROOFS[index % ROOFS.size()]
	Grey.static_box(self, at + Vector3(0, 2.25, 0), Vector3(8.0, 4.5, 6.0), body, Vector3.ZERO, "brick")
	Grey.mesh_box(self, at + Vector3(0, 5.0, 0), Vector3(9.2, 0.7, 7.2), roof, Vector3.ZERO, "tile")
	Grey.mesh_box(self, at + Vector3(1.8, 5.8, 0.8), Vector3(0.8, 1.4, 0.8), roof.darkened(0.2))
	# the door and the windows face the road
	var face := at.z + facing * 3.03
	Grey.mesh_box(self, Vector3(at.x - 1.2, 1.15, face), Vector3(1.1, 2.1, 0.08), WOOD.darkened(0.15))
	Grey.mesh_box(self, Vector3(at.x + 1.4, 2.1, face), Vector3(1.5, 1.1, 0.06), Color(0.42, 0.56, 0.68))
	Grey.mesh_box(self, Vector3(at.x - 2.4, 2.1, face), Vector3(1.5, 1.1, 0.06), Color(0.42, 0.56, 0.68))
	Grey.mesh_sphere(self, Vector3(at.x - 0.8, 1.15, face + facing * 0.08), 0.05, Color(0.85, 0.72, 0.35))
	_windowsills(at, facing, index)


func _windowsills(at: Vector3, facing: float, index: int) -> void:
	## A sill under each front window, above her head. The cat jumps up and knocks the
	## pots and jars off, and they break on the pavement and lawn below.
	var face := at.z + facing * 3.03
	var sill_z := face + facing * 0.14
	for i in 2:
		var wx: float = at.x + (1.4 if i == 0 else -2.4)
		Grey.static_box(self, Vector3(wx, 1.5, sill_z), Vector3(1.8, 0.1, 0.36), PAVEMENT.darkened(0.1))
		var ceramic := (index + i) % 2 == 0
		var material: int = SpellSpec.PropMaterial.CERAMIC if ceramic else SpellSpec.PropMaterial.GLASS
		var size := Vector3(0.26, 0.32, 0.26) if ceramic else Vector3(0.2, 0.34, 0.2)
		var colour: Color = POT_COLOURS[(index * 2 + i) % POT_COLOURS.size()] if ceramic else JAR_COLOUR
		Destructible.make(self, Vector3(wx, 1.55 + size.y * 0.5, sill_z + facing * 0.04),
			material, size, colour, true)
		# a second small pot on every other sill, set to one side
		if ceramic:
			Destructible.make(self, Vector3(wx + 0.5, 1.55 + 0.13, sill_z + facing * 0.04),
				SpellSpec.PropMaterial.CERAMIC, Vector3(0.2, 0.26, 0.2),
				POT_COLOURS[(index * 2 + i + 1) % POT_COLOURS.size()], true)


func _build_street_furniture() -> void:
	Grey.label(self, "STREETS OF SUBURBIA", Vector3(0.0, 3.4, -8.2), 64, Color(1.0, 0.92, 0.75))
	# lamp posts along the pavements, High Street and the town square
	for at in [
		Vector3(-12.0, 0.0, 5.6), Vector3(12.0, 0.0, 5.6),
		Vector3(-12.0, 0.0, -5.6), Vector3(12.0, 0.0, -5.6),
		Vector3(-5.2, 0.0, -12.0), Vector3(5.2, 0.0, -12.0),
		Vector3(-5.2, 0.0, -19.0), Vector3(5.2, 0.0, -19.0),
		Vector3(-10.8, 0.0, -23.6), Vector3(10.8, 0.0, -23.6),
		Vector3(-10.8, 0.0, -40.4), Vector3(10.8, 0.0, -40.4),
	]:
		_lamp(at)
	# low garden walls in front of the two far houses
	for x in [-18.0, 18.0]:
		Grey.mesh_box(self, Vector3(x, 0.4, -7.6), Vector3(8.4, 0.8, 0.24), Color(0.72, 0.68, 0.6))
	# slabs from the gate back to the playground to the pavement
	for i in 4:
		Grey.mesh_box(self, Vector3(0.0, 0.035, 7.2 + float(i) * 1.6), Vector3(1.8, 0.04, 1.2), PAVEMENT.darkened(0.08))
	# a round bed and a stone in the middle of the town square
	Grey.mesh_cylinder(self, Vector3(0.0, 0.08, SQUARE_Z), 2.4, 0.16, LAWN)
	Grey.static_box(self, Vector3(0.0, 0.85, SQUARE_Z), Vector3(1.0, 1.5, 1.0), ROCK)
	Grey.mesh_box(self, Vector3(0.0, 1.7, SQUARE_Z), Vector3(1.3, 0.2, 1.3), ROCK.darkened(0.15))
	Grey.label(self, "town square", Vector3(0.0, 2.6, SQUARE_Z), 34, Color(1.0, 0.94, 0.8))


func _lamp(at: Vector3) -> void:
	## A streetlamp: a dark post, a warm glowing bulb and a wide pool of shadowed light.
	## At night these are the main light on the streets.
	Grey.static_box(self, at + Vector3(0, 1.7, 0), Vector3(0.14, 3.4, 0.14), Color(0.3, 0.3, 0.34), Vector3.ZERO, "metal")
	var bulb := Grey.mesh_sphere(self, at + Vector3(0, 3.5, 0), 0.22, Night.BULB_COLOUR)
	bulb.material_override = Grey.mat(Night.BULB_COLOUR, false, 2.4)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Night.street_lamp(self, at + Vector3(0, 3.3, 0))


func _build_hospital() -> void:
	## West side of the town square. A small hospital with a green cross, shut until
	## she burns the wooden boards or charges the metal box.
	var face := -11.97
	Grey.static_box(self, Vector3(-16.0, 3.0, SQUARE_Z), Vector3(8.0, 6.0, 14.0), Color(0.78, 0.82, 0.8), Vector3.ZERO, "brick")
	Grey.mesh_box(self, Vector3(-16.0, 6.35, SQUARE_Z), Vector3(9.0, 0.7, 15.0), ROOFS[1], Vector3.ZERO, "tile")
	# the front faces the square: doors, windows, a low step and a green cross
	Grey.mesh_box(self, Vector3(face, 1.2, SQUARE_Z), Vector3(0.08, 2.4, 1.4), WOOD.darkened(0.2))
	for z in [SQUARE_Z - 4.0, SQUARE_Z + 4.0]:
		Grey.mesh_box(self, Vector3(face, 3.2, z), Vector3(0.06, 1.6, 2.4), GLASS)
	var cross := Color(0.4, 0.78, 0.42)
	Grey.mesh_box(self, Vector3(face, 3.25, SQUARE_Z), Vector3(0.1, 0.9, 0.28), cross)
	Grey.mesh_box(self, Vector3(face, 3.25, SQUARE_Z), Vector3(0.1, 0.28, 0.9), cross)
	Grey.mesh_box(self, Vector3(-11.55, 0.085, SQUARE_Z), Vector3(0.9, 0.17, 2.0), PAVEMENT)
	Grey.label(self, "HOSPITAL", Vector3(-11.6, 5.1, SQUARE_Z), 48, Color(0.86, 0.98, 0.84))
	_exit_tag("hospital", Vector3(-11.6, 4.45, SQUARE_Z), 26)
	_locked_exit("hospital", Vector3(-11.0, 0.1, SQUARE_Z), "try the hospital doors (locked)", 2.6)


func _build_town_hall() -> void:
	## North end of the town square. The boss is in there, later.
	var front := -42.0
	Grey.static_box(self, Vector3(0.0, 4.0, -46.5), Vector3(16.0, 8.0, 9.0), STONE, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(0.0, 8.4, -46.5), Vector3(17.6, 0.8, 10.6), ROOFS[1], Vector3.ZERO, "tile")
	# the porch: four columns, a header, the door and two windows
	for x in [-5.6, -2.4, 2.4, 5.6]:
		Grey.mesh_cylinder(self, Vector3(x, 2.6, front + 0.6), 0.34, 5.2, STONE.lightened(0.1))
	Grey.mesh_box(self, Vector3(0.0, 5.35, front + 0.5), Vector3(13.0, 0.7, 1.4), STONE.lightened(0.12))
	Grey.mesh_box(self, Vector3(0.0, 1.5, front + 0.05), Vector3(2.0, 3.0, 0.1), WOOD.darkened(0.2))
	for x in [-5.0, 5.0]:
		Grey.mesh_box(self, Vector3(x, 2.6, front + 0.05), Vector3(1.6, 2.2, 0.06), GLASS)
	Grey.mesh_box(self, Vector3(0.0, 0.08, front + 1.05), Vector3(4.8, 0.16, 1.3), PAVEMENT)
	Grey.mesh_box(self, Vector3(0.0, 0.24, front + 0.3), Vector3(4.0, 0.16, 0.9), PAVEMENT)
	Grey.label(self, "TOWN HALL", Vector3(0.0, 6.75, front + 1.1), 60, Color(1.0, 0.93, 0.78))
	_exit_tag("town_hall", Vector3(0.0, 6.1, front + 1.1), 28)
	_locked_exit("town_hall", Vector3(0.0, 0.1, front + 1.4), "try the town hall doors (locked)", 2.8)


func _build_hidden_lane() -> void:
	## A narrow lane off the east side of the square, shut behind a gate until the
	## secret is found. A dark wall closes the far end.
	for side in [-2.3, 2.3]:
		Grey.static_box(self, Vector3(19.0, 1.2, SQUARE_Z + side), Vector3(14.0, 2.4, 0.3), BRICK.darkened(0.15), Vector3.ZERO, "brick")
	Grey.mesh_box(self, Vector3(19.0, 0.02, SQUARE_Z), Vector3(14.0, 0.04, 4.3), SQUARE_STONE.darkened(0.12), Vector3.ZERO, "stone")
	for dz in [-2.1, 2.1]:
		Grey.static_box(self, Vector3(14.6, 1.3, SQUARE_Z + dz), Vector3(0.34, 2.6, 0.34), ROCK.darkened(0.1))
	Grey.static_box(self, Vector3(14.6, 1.1, SQUARE_Z), Vector3(0.18, 2.2, 4.0), WOOD.darkened(0.22))
	for rail in 2:
		Grey.mesh_box(self, Vector3(14.7, 0.5 + float(rail) * 1.1, SQUARE_Z), Vector3(0.06, 0.12, 3.9), WOOD.darkened(0.3))
	Grey.static_box(self, Vector3(26.0, 1.2, SQUARE_Z), Vector3(0.3, 2.4, 4.9), ROCK.darkened(0.3))
	Grey.label(self, "hidden lane", Vector3(14.4, 3.25, SQUARE_Z), 40, Color(1.0, 0.9, 0.72))
	_exit_tag("hidden_lane", Vector3(14.4, 2.72, SQUARE_Z), 24)
	_locked_exit("hidden_lane", Vector3(13.8, 0.1, SQUARE_Z), "try the hidden lane gate (locked)", 2.4)


func _build_market() -> void:
	## The west end of Main Street. A wooden gate with two stalls beyond it, shut until
	## she burns the wooden barricade or softens the stone boulder.
	var x := -32.8
	for z in [-4.3, 4.3]:
		Grey.static_box(self, Vector3(x, 1.3, z), Vector3(0.4, 2.6, 0.4), WOOD.darkened(0.12), Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(x, 1.1, 0.0), Vector3(0.26, 2.2, 8.2), WOOD.darkened(0.2), Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(x, 3.05, 0.0), Vector3(0.4, 0.3, 9.4), WOOD.darkened(0.12), Vector3.ZERO, "wood")
	# two stalls past the gate, so the sign points at a market
	for z in [-2.4, 2.4]:
		Grey.static_box(self, Vector3(x - 2.4, 0.55, z), Vector3(1.6, 1.1, 1.6), WOOD.lightened(0.06), Vector3.ZERO, "wood")
		Grey.mesh_box(self, Vector3(x - 2.4, 1.3, z), Vector3(2.0, 0.14, 2.0),
			Color(0.84, 0.5, 0.38).lerp(Color(0.42, 0.6, 0.72), 0.5))
	Grey.label(self, "OPEN AIR MARKET", Vector3(x + 0.5, 3.85, 0.0), 46, Color(1.0, 0.93, 0.78))
	_exit_tag("open_air_market", Vector3(x + 0.5, 3.25, 0.0), 26)
	_locked_exit("open_air_market", Vector3(x + 0.9, 0.1, 0.0), "try the market gate (locked)", 2.6)


func _build_school() -> void:
	## The east end of Main Street. A brick gate and a low school building behind it,
	## shut until she freezes the glass lock or charges the metal bell.
	var x := 32.8
	for z in [-4.3, 4.3]:
		Grey.static_box(self, Vector3(x, 1.3, z), Vector3(0.4, 2.6, 0.4), BRICK.darkened(0.1), Vector3.ZERO, "brick")
	Grey.static_box(self, Vector3(x, 1.1, 0.0), Vector3(0.26, 2.2, 8.2), BRICK.darkened(0.2), Vector3.ZERO, "brick")
	Grey.static_box(self, Vector3(x, 3.05, 0.0), Vector3(0.4, 0.3, 9.4), BRICK.darkened(0.1), Vector3.ZERO, "brick")
	for rail in 2:
		Grey.mesh_box(self, Vector3(x + 0.1, 0.5 + float(rail) * 1.0, 0.0), Vector3(0.08, 0.1, 7.6), WOOD.darkened(0.25))
	Grey.label(self, "SCHOOL", Vector3(x - 0.4, 3.85, 0.0), 52, Color(1.0, 0.93, 0.78))
	_exit_tag("school", Vector3(x - 0.4, 3.25, 0.0), 26)
	_locked_exit("school", Vector3(x - 0.9, 0.1, 0.0), "try the school gate (locked)", 2.6)
	Grey.static_box(self, Vector3(x + 4.6, 2.2, 0.0), Vector3(4.0, 4.4, 9.0), BRICK, Vector3.ZERO, "brick")
	Grey.mesh_box(self, Vector3(x + 4.6, 4.6, 0.0), Vector3(4.6, 0.5, 9.8), ROOFS[0], Vector3.ZERO, "tile")


func _build_laundromat() -> void:
	## West side of High Street: a laundromat at the front and a fire station garage
	## beside it, in one building. Shut until she freezes the glass lock or softens
	## the stone block.
	var x := -10.1
	var front := -7.5
	Grey.static_box(self, Vector3(x, 2.5, -14.0), Vector3(5.2, 5.0, 8.0), Color(0.74, 0.68, 0.58), Vector3.ZERO, "brick")
	Grey.mesh_box(self, Vector3(x, 5.2, -14.0), Vector3(6.0, 0.5, 8.8), ROOFS[2], Vector3.ZERO, "tile")
	# the laundromat door, and a big glass window with the machines behind it
	Grey.mesh_box(self, Vector3(front + 0.07, 1.15, -15.6), Vector3(0.08, 2.1, 1.1), WOOD.darkened(0.2))
	Grey.mesh_box(self, Vector3(front + 0.07, 2.25, -17.4), Vector3(0.06, 1.1, 1.5), GLASS)
	# the fire station garage door, with a red band over it
	Grey.mesh_box(self, Vector3(front + 0.07, 1.35, -12.0), Vector3(0.08, 2.5, 2.6), BRICK.darkened(0.05))
	for i in 4:
		Grey.mesh_box(self, Vector3(front + 0.12, 0.5 + float(i) * 0.55, -12.0), Vector3(0.04, 0.08, 2.5), PAVEMENT.darkened(0.2))
	Grey.mesh_box(self, Vector3(front + 0.08, 3.45, -14.0), Vector3(0.06, 0.28, 7.6), Color(0.82, 0.36, 0.3))
	Grey.label(self, "LAUNDROMAT & FIRE STATION", Vector3(front + 0.25, 4.35, -14.0), 40, Color(1.0, 0.93, 0.78))
	_exit_tag("laundromat_fire_station", Vector3(front + 0.25, 3.8, -14.0), 24)
	_locked_exit("laundromat_fire_station", Vector3(front + 0.8, 0.1, -14.0),
		"try the laundromat and fire station door (locked)", 2.6)


func _build_gate_locks() -> void:
	## Two colour locks at each town gate. Break either lock with the right colour and
	## that gate opens for good. Red burns wood, Green softens stone, Blue shatters
	## glass and Yellow charges metal.
	# Open air market: a wooden barricade (Red) and a stone boulder (Green).
	_gate_lock("open_air_market", Vector3(-31.4, 0.5, -2.8), SpellSpec.PropMaterial.WOOD,
		Vector3(1.2, 1.0, 0.9), WOOD.lightened(0.08))
	_gate_lock("open_air_market", Vector3(-31.4, 0.6, 2.8), SpellSpec.PropMaterial.STONE,
		Vector3(1.1, 1.2, 1.1), STONE)
	Grey.label(self, "red or green", Vector3(-31.4, 2.2, 0.0), 26, Color(1.0, 0.92, 0.78))
	# Laundromat and fire station: a glass pane (Blue) and a stone block (Green).
	_gate_lock("laundromat_fire_station", Vector3(-6.7, 0.65, -16.2), SpellSpec.PropMaterial.GLASS,
		Vector3(0.25, 1.3, 1.1), Color(0.62, 0.86, 0.95))
	_gate_lock("laundromat_fire_station", Vector3(-6.7, 0.55, -11.8), SpellSpec.PropMaterial.STONE,
		Vector3(1.0, 1.1, 1.0), STONE)
	Grey.label(self, "blue or green", Vector3(-6.7, 2.4, -14.0), 24, Color(1.0, 0.92, 0.78))
	# Hospital: wooden boards (Red) and a metal fuse box (Yellow).
	_gate_lock("hospital", Vector3(-11.2, 0.6, SQUARE_Z - 3.2), SpellSpec.PropMaterial.WOOD,
		Vector3(0.3, 1.2, 1.1), WOOD.lightened(0.08))
	_gate_lock("hospital", Vector3(-11.2, 0.5, SQUARE_Z + 3.2), SpellSpec.PropMaterial.METAL,
		Vector3(0.45, 1.0, 0.85), Color(0.68, 0.7, 0.74))
	Grey.label(self, "red or yellow", Vector3(-11.2, 2.7, SQUARE_Z), 26, Color(1.0, 0.92, 0.78))
	# School: a glass pane (Blue) and a metal bell box (Yellow).
	_gate_lock("school", Vector3(31.4, 0.65, -2.8), SpellSpec.PropMaterial.GLASS,
		Vector3(0.25, 1.3, 1.1), Color(0.62, 0.86, 0.95))
	_gate_lock("school", Vector3(31.4, 0.5, 2.8), SpellSpec.PropMaterial.METAL,
		Vector3(0.8, 1.0, 0.8), Color(0.72, 0.68, 0.48))
	Grey.label(self, "blue or yellow", Vector3(31.4, 2.2, 0.0), 26, Color(1.0, 0.92, 0.78))


func _gate_lock(which: String, pos: Vector3, material: int, size: Vector3, colour: Color) -> void:
	var lock := Destructible.make(self, pos, material, size, colour)
	# Stone and metal locks are trimmed, so a few right-colour hits open the gate.
	if material == SpellSpec.PropMaterial.STONE or material == SpellSpec.PropMaterial.METAL:
		lock.hp = 24.0
		lock.max_hp = 24.0
	lock.shattered.connect(_on_gate_lock_broken.bind(which))
	if not gate_locks.has(which):
		gate_locks[which] = []
	gate_locks[which].append(lock)


func _on_gate_lock_broken(which: String) -> void:
	## One of a gate's two locks broke: open that gate for good.
	if not GameState.open_town_exit(which):
		return
	var door := locked_exits.get(which) as Interact
	var at: Vector3 = door.global_position if door != null else Vector3.ZERO
	DestructionManager.spawn_flash(at + Vector3.UP * 0.8, Color(0.95, 0.92, 0.7), 0.5)
	GameState.toast.emit("%s is open!" % EXIT_NAMES.get(which, "That way"))
	_refresh_exits()


func _build_glitter() -> void:
	## Glitter is the one thing she can take from the town. Jars stand about the streets
	## and the square: a found colour, with Silver picked as often as the others.
	var spots := [
		Vector3(-9.0, 0.12, 5.0), Vector3(9.0, 0.12, 5.0), Vector3(9.0, 0.12, -5.0),
		Vector3(-5.0, 0.12, -16.0), Vector3(5.0, 0.12, -10.0),
		Vector3(-7.0, 0.12, -27.0), Vector3(7.5, 0.12, -36.0), Vector3(-7.5, 0.12, -37.0),
	]
	for i in spots.size():
		GlitterCache.make(self, spots[i], GlitterPouch.loot_colour(), 5)


func _build_spawn_sites() -> void:
	## Open spots on Main Street, High Street and the square, away from the playground gate.
	_sites = [
		Vector3(-24.0, 0.1, 0.0), Vector3(24.0, 0.1, 0.0),
		Vector3(-14.0, 0.1, 0.5), Vector3(14.0, 0.1, -0.5),
		Vector3(0.0, 0.1, -14.0), Vector3(1.5, 0.1, -9.6),
		Vector3(-8.5, 0.1, -29.0), Vector3(8.5, 0.1, -35.0),
		Vector3(-7.0, 0.1, -37.0), Vector3(7.0, 0.1, -27.0),
	]


func _process(delta: float) -> void:
	## Ogres come out one at a time while the town is quiet enough. Once the budget is
	## spent, no more arrive this visit.
	if not GameState.running or GameState.finished:
		return
	if _ogres_left <= 0:
		return
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = OGRE_GAP
	if get_tree().get_nodes_in_group("monster").size() >= LIVE_CAP:
		return
	_spawn_wave(_pick_site())


func _pick_site() -> Vector3:
	## Never drop an ogre on her. If every spot is close, the nearest is still better
	## than none at all.
	var far: Array[Vector3] = []
	for site in _sites:
		if site.distance_to(player.global_position) >= SPAWN_SAFE_GAP:
			far.append(site)
	var choices: Array[Vector3] = far if not far.is_empty() else _sites
	return choices[SeedRNG.randi_range(0, choices.size() - 1)]


func _spawn_wave(site: Vector3) -> void:
	## One ogre steps out. Half the time the usual goblin group comes with him.
	var ogre := Ogre.new()
	_spawn_root.add_child(ogre)
	ogre.global_position = site + Vector3(SeedRNG.randf_range(-0.8, 0.8), 0.0, SeedRNG.randf_range(-0.8, 0.8))
	_ogres_left -= 1
	_spawned += 1
	if SeedRNG.randf() < OGRE_ESCORT_CHANCE:
		_spawn_goblins(site)


func _spawn_goblins(site: Vector3) -> void:
	## The usual group: 2 to 4 goblins, and three groups in four bring the paper-crown
	## leader.
	var count := SeedRNG.randi_range(GOBLIN_MIN, GOBLIN_MAX)
	var leader := SeedRNG.randf() < GOBLIN_LEADER_CHANCE
	for i in count:
		var goblin := Goblin.new()
		if leader and i == 0:
			goblin.kind = Goblin.Kind.LEADER
		_spawn_root.add_child(goblin)
		goblin.global_position = site + Vector3(
			SeedRNG.randf_range(-1.6, 1.6), 0.0, SeedRNG.randf_range(-1.6, 1.6))


func _locked_exit(which: String, at: Vector3, text: String, reach: float = 2.4) -> Interact:
	## A door or gate that is shut for now. It keeps its place and its prompt, and tells
	## her it is locked when she tries it.
	var door := Interact.new()
	door.name = "Locked_" + which
	door.text = text
	door.reach = reach
	door.position = at
	add_child(door)
	door.used.connect(_on_locked_exit.bind(which))
	locked_exits[which] = door
	_exit_locked_text[which] = text
	return door


func _exit_tag(which: String, at: Vector3, size: int) -> void:
	## The small word under an exit's name: "locked" until the exit opens, then "open".
	var tag := Grey.label(self, "locked", at, size, Color(1.0, 0.78, 0.5))
	_exit_tags[which] = tag


func _refresh_exits() -> void:
	## Mark each town exit that is open. All other exits stay shut.
	for which in locked_exits.keys():
		var door: Interact = locked_exits[which]
		var is_open := GameState.is_town_exit_open(String(which))
		if is_open:
			door.text = String(EXIT_OPEN_TEXT.get(which, "go in"))
		else:
			door.text = String(_exit_locked_text.get(which, "try the door (locked)"))
		var tag: Label3D = _exit_tags.get(which)
		if tag != null:
			tag.text = "open" if is_open else "locked"
			tag.modulate = Color(0.72, 0.95, 0.62) if is_open else Color(1.0, 0.78, 0.5)


func _on_locked_exit(which: String) -> void:
	if not GameState.is_town_exit_open(String(which)):
		GameState.toast.emit(String(GATE_LOCK_HINTS.get(which,
			"%s is locked for now." % EXIT_NAMES.get(which, "That way"))))
		return
	# The hospital, the school, the laundromat and fire station and the open air market
	# are built: their open doors lead in.
	var room := ""
	match String(which):
		"hospital":
			room = "hospital"
		"school":
			room = "school"
		"laundromat_fire_station":
			room = "laundromat"
		"open_air_market":
			room = "market"
	if not room.is_empty():
		var router := get_tree().get_first_node_in_group("room_router")
		if router != null and router.has_method("enter_room"):
			router.call("enter_room", room)
		return
	GameState.toast.emit("%s is open. The way in comes later." % EXIT_NAMES.get(which, "That way"))


func _build_door() -> void:
	var gate := Interact.new()
	gate.text = "go back to the playground"
	gate.reach = 2.4
	gate.position = Vector3(0.0, 0.0, 13.0)
	add_child(gate)
	gate.used.connect(_go_playground)
	Grey.mesh_box(self, Vector3(0.0, 1.0, 13.6), Vector3(2.4, 2.0, 0.16), WOOD.darkened(0.12))
	Grey.label(self, "playground", Vector3(0.0, 2.5, 13.4), 36, Color(1.0, 0.94, 0.8))


func _go_playground() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "playground")
