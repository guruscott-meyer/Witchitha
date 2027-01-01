class_name Laundromat extends Node3D
## The laundromat and fire station: a town level that Blue or Green opens. It teaches
## Yellow in two ways. The washing machines, dryers, lockers and boilers are metal:
## Yellow breaks metal and other colours barely scratch it. And goblins that stand in
## a puddle get wet, so a Yellow hit on them does double damage. The whole floor is
## 60 x 60 m, as big as the playground, so a boss fight has room. The core holds the
## laundry, the fire bay, a boiler room and a gear room; a ring of outer wings adds
## an entrance hall, a drying yard, an engine yard and a big store room. Random
## clutter is scattered through the wings and back rooms, so each run lays them out a
## little differently. The open north store room is the arena of the first boss, the
## Copper Coil, a giant live electric coil. It has Yellow affinity: Yellow does
## half to it, Green does double, and Red and Blue do full. Yellow cannot stun it. It wakes when she steps
## in, throws stun bolts and discharges a shock up close. It holds a few
## goblins, props, jars of yellow glitter, and the door leads back to suburbia.

## The playable floor is 60 x 60 m, the same size as the playground.
const SIZE := Vector2(60.0, 60.0)
const ENTRY := Vector3(0.0, 0.2, 27.8)
const ENTRY_LOOK := Vector3(0.0, 1.4, -6.0)
const LEVEL_ID := "laundromat"
const GOBLIN_COUNT := 6
## The north store room is the boss arena. It wakes when she crosses this line.
const BOSS_TRIGGER_Z := -16.0
const BOSS_SPOT := Vector3(0.0, 0.1, -25.0)
const PUDDLES := 4
const METAL_PROPS := 16
## How many random extra props the back rooms get, at least and at most.
const SCATTER_MIN := 4
const SCATTER_MAX := 7
## Clear floor areas where the random sticker finds and the potion bottle may lie.
const LOOT_ZONES := [
	Rect2(-9.5, 11.0, 4.2, 2.2),    # west of the entry
	Rect2(5.3, 11.0, 4.2, 2.2),     # east of the entry
	Rect2(-8.0, 3.6, 4.5, 2.4),     # middle of the laundry
	Rect2(-12.5, 9.0, 3.0, 2.4),    # south-west of the laundry
	Rect2(3.0, 1.0, 4.8, 2.2),      # middle of the fire bay
	Rect2(-9.5, -11.8, 4.5, 2.4),   # middle of the boiler room
	Rect2(5.5, -12.0, 4.5, 2.4),    # middle of the gear room
	Rect2(-9.5, 24.0, 3.0, 2.0),    # entrance hall, west of the path
	Rect2(6.5, 24.0, 3.0, 2.0),     # entrance hall, east of the path
	Rect2(-25.5, -6.0, 3.0, 2.0),   # drying yard
	Rect2(22.0, 10.0, 2.8, 2.0),    # engine yard
	Rect2(-10.0, -22.5, 4.0, 3.0),  # store room west
	Rect2(6.0, -22.5, 4.0, 3.0),    # store room east
]
## Clear floor in the back rooms where random extra props may stand.
const SCATTER_ZONES := [
	Rect2(-16.4, -11.0, 3.0, 5.0),  # boiler room, west side
	Rect2(-4.2, -11.0, 2.8, 5.0),   # boiler room, east side
	Rect2(1.4, -11.0, 2.8, 5.0),    # gear room, west side
	Rect2(13.6, -11.0, 2.8, 4.0),   # gear room, east side
	Rect2(-28.0, 18.0, 3.0, 3.0),   # entrance hall, west side
	Rect2(6.5, 18.5, 2.5, 2.5),     # entrance hall, east side
	Rect2(-27.0, 10.0, 2.4, 3.0),   # drying yard, north side
	Rect2(26.0, -6.0, 2.5, 2.5),    # engine yard, north side
	Rect2(-14.0, -27.0, 3.0, 3.0),  # store room, west side
	Rect2(14.0, -27.0, 3.0, 3.0),   # store room, east side
]

const FLOOR := Color(0.6, 0.62, 0.58)
const TILE := Color(0.74, 0.76, 0.72)
const BAY := Color(0.52, 0.54, 0.56)
const BOILER_FLOOR := Color(0.5, 0.52, 0.55)
const GEAR_FLOOR := Color(0.58, 0.6, 0.6)
const WALL := Color(0.72, 0.7, 0.64)
const PARTITION := Color(0.62, 0.6, 0.56)
const METAL := Color(0.64, 0.66, 0.7)
const METAL_BLUE := Color(0.56, 0.64, 0.74)
const RED := Color(0.78, 0.32, 0.28)
const DARK := Color(0.32, 0.32, 0.34)
const WOOD := Color(0.52, 0.38, 0.26)
const CERAMIC := Color(0.85, 0.55, 0.42)
const PAPER := Color(0.86, 0.8, 0.62)

var player: Girl
var loot := {}
var extra_props: Array[Vector3] = []
var _goblins: Array[Goblin] = []
var boss: CopperCoil
var _boss_spawned := false
var _boss_defeated := false
var _cleared := false


func build(p_player: Girl) -> void:
	player = p_player
	_build_shell()
	_build_laundromat()
	_build_fire_bay()
	_build_boiler_room()
	_build_gear_room()
	_build_south_wing()
	_build_west_wing()
	_build_east_wing()
	_build_north_wing()
	_build_lights()
	_build_extra_props()
	_build_loot()
	loot = LevelLoot.fill(self, LOOT_ZONES)
	_build_goblins()
	_build_door()


func entry_look() -> Vector3:
	## She steps in from suburbia looking across the machines and the bay.
	return ENTRY_LOOK


func _build_shell() -> void:
	## A bigger hall: linoleum across the whole floor, a tiled laundry half on the
	## west and a concrete fire station bay on the east. A wall across the north
	## opens into two back rooms. The top is open, so the greybox reads in daylight.
	Grey.static_box(self, Vector3(0, -0.25, 0), Vector3(60.0, 0.5, 60.0), FLOOR, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(-8.575, 0.006, 6.0), Vector3(16.85, 0.012, 18.0), TILE, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(8.575, 0.006, 6.0), Vector3(16.85, 0.012, 18.0), BAY, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(-8.575, 0.006, -9.0), Vector3(16.85, 0.012, 12.0), BOILER_FLOOR, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(8.575, 0.006, -9.0), Vector3(16.85, 0.012, 12.0), GEAR_FLOOR, Vector3.ZERO, "stone")
	# the outer shell of the bigger 60 x 60 m floor
	Grey.static_box(self, Vector3(0, 2.2, 30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(0, 2.2, -30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(-30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	Grey.static_box(self, Vector3(30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	# the old outer walls now divide the core from the ring of outer wings, with
	# a doorway in each side
	Grey.static_box(self, Vector3(-10.65, 2.2, 15.15), Vector3(13.3, 4.4, 0.3), PARTITION)
	Grey.static_box(self, Vector3(10.65, 2.2, 15.15), Vector3(13.3, 4.4, 0.3), PARTITION)
	Grey.static_box(self, Vector3(0, 2.2, -15.15), Vector3(34.6, 4.4, 0.3), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 2.2, -14.4), Vector3(0.3, 4.4, 1.8), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 2.2, -0.25), Vector3(0.3, 4.4, 18.5), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 2.2, 14.15), Vector3(0.3, 4.4, 2.3), PARTITION)
	Grey.static_box(self, Vector3(17.15, 2.2, -11.65), Vector3(0.3, 4.4, 7.3), PARTITION)
	Grey.static_box(self, Vector3(17.15, 2.2, -3.0), Vector3(0.3, 4.4, 2.0), PARTITION)
	Grey.static_box(self, Vector3(17.15, 2.2, 8.65), Vector3(0.3, 4.4, 13.3), PARTITION)
	# a partition between the laundry and the bay, with a 5 m doorway left open
	Grey.static_box(self, Vector3(0.0, 1.6, -0.5), Vector3(0.3, 3.2, 5.0), PARTITION)
	Grey.static_box(self, Vector3(0.0, 1.6, 11.0), Vector3(0.3, 3.2, 8.0), PARTITION)
	# a wall across the north with a doorway into each back room
	Grey.static_box(self, Vector3(-11.0, 1.6, -3.15), Vector3(12.0, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(0.0, 1.6, -3.15), Vector3(4.0, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(11.0, 1.6, -3.15), Vector3(12.0, 3.2, 0.3), PARTITION)
	# a partition between the two back rooms
	Grey.static_box(self, Vector3(0.0, 1.6, -9.075), Vector3(0.3, 3.2, 11.85), PARTITION)
	Grey.label(self, "laundromat", Vector3(-8.5, 3.4, -1.6), 44, Color(0.86, 0.94, 1.0))
	Grey.label(self, "fire station", Vector3(8.5, 3.4, -1.6), 44, Color(1.0, 0.86, 0.74))
	Grey.label(self, "boiler room", Vector3(-8.5, 3.4, -14.6), 34, Color(0.9, 0.94, 1.0))
	Grey.label(self, "gear room", Vector3(8.5, 3.4, -14.6), 34, Color(0.96, 0.94, 0.86))


func _build_lights() -> void:
	## Night lamps through the laundromat and the station, with a cold white strip over
	## the machines and a warm glow in the boiler room.
	for spot in [
		[Vector3(0.0, 3.4, 24.0), 1.3, Color(1.0, 0.86, 0.66)],
		[Vector3(-8.5, 3.4, 6.0), 1.6, Color(0.92, 0.96, 1.0)],
		[Vector3(8.5, 3.4, 6.0), 1.5, Color(1.0, 0.82, 0.6)],
		[Vector3(-8.5, 3.4, -9.0), 1.3, Color(1.0, 0.72, 0.5)],
		[Vector3(8.5, 3.4, -9.0), 1.4, Color(0.86, 0.94, 1.0)],
		[Vector3(-18.0, 3.4, -24.0), 1.0, Color(1.0, 0.86, 0.66)],
		[Vector3(0.0, 3.4, -24.0), 1.2, Color(1.0, 0.86, 0.66)],
		[Vector3(18.0, 3.4, -24.0), 1.0, Color(1.0, 0.86, 0.66)],
		[Vector3(-24.5, 3.4, -6.0), 1.2, Color(1.0, 0.86, 0.66)],
		[Vector3(23.0, 3.4, 8.0), 1.2, Color(1.0, 0.82, 0.6)],
	]:
		var at: Vector3 = spot[0]
		Night.room_lamp(self, at, spot[2], float(spot[1]), 15.0)


func _build_laundromat() -> void:
	## West half. The washers and dryers are metal, so Yellow breaks them and other
	## colours barely scratch them. Puddles lie where the machines leak.
	var washer_z := [-1.0, 0.6, 2.2, 3.8, 5.4]
	for i in washer_z.size():
		var colour := METAL if i % 2 == 0 else METAL_BLUE
		Destructible.make(self, Vector3(-16.25, 0.75, washer_z[i]), SpellSpec.PropMaterial.METAL,
			Vector3(1.3, 1.5, 1.4), colour)
	Grey.label(self, "washers", Vector3(-15.4, 2.0, 2.2), 26, Color(0.92, 0.96, 1.0))
	var dryer_x := [-14.6, -13.0, -11.4, -9.8]
	for i in dryer_x.size():
		Destructible.make(self, Vector3(dryer_x[i], 0.8, -2.3), SpellSpec.PropMaterial.METAL,
			Vector3(1.5, 1.6, 1.3), METAL.lightened(0.06))
	# detergent and softener bottles along the machines
	var bottle_z := [-0.8, 0.4, 1.6, 2.8]
	for i in bottle_z.size():
		Destructible.make(self, Vector3(-14.8, 0.21, bottle_z[i]), SpellSpec.PropMaterial.CERAMIC,
			Vector3(0.3, 0.42, 0.3), CERAMIC.lerp(Color(0.45, 0.62, 0.8), float(i) / 3.0))
	# a bench and three laundry baskets
	Destructible.make(self, Vector3(-13.8, 0.45, 8.6), SpellSpec.PropMaterial.WOOD,
		Vector3(2.4, 0.9, 0.6), WOOD)
	Destructible.make(self, Vector3(-3.2, 0.28, 1.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.7, 0.55, 0.5), PAPER)
	Destructible.make(self, Vector3(-9.5, 0.28, 8.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.7, 0.55, 0.5), Color(0.72, 0.8, 0.86))
	Destructible.make(self, Vector3(-12.6, 0.28, 6.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.7, 0.55, 0.5), Color(0.84, 0.78, 0.7))
	# puddles from the leaky machines, where goblins stand and where they walk
	Puddle.make(self, Vector3(-7.5, 0.0, -1.0), 1.8)
	Puddle.make(self, Vector3(-4.0, 0.0, 8.4), 2.4)


func _build_fire_bay() -> void:
	## East half. A greybox fire engine, metal lockers and hose water on the floor.
	Grey.static_box(self, Vector3(13.0, 1.15, 4.0), Vector3(5.4, 1.9, 2.3), RED)
	Grey.static_box(self, Vector3(15.9, 1.35, 4.0), Vector3(1.3, 2.3, 2.1), RED.darkened(0.12))
	for wx in [11.0, 14.8]:
		for wz in [3.0, 5.0]:
			Grey.mesh_cylinder(self, Vector3(wx, 0.45, wz), 0.45, 0.3, DARK, Vector3(PI * 0.5, 0, 0))
	Grey.mesh_box(self, Vector3(13.0, 2.2, 4.0), Vector3(5.0, 0.12, 0.5), METAL.lightened(0.1))
	Grey.mesh_box(self, Vector3(15.9, 2.62, 4.0), Vector3(0.5, 0.12, 0.8), Color(0.3, 0.55, 0.9))
	# a fire pole by the north wall of the bay
	Grey.mesh_cylinder(self, Vector3(3.0, 2.1, -1.6), 0.09, 4.2, METAL.lightened(0.08))
	Grey.static_box(self, Vector3(3.0, 0.05, -1.6), Vector3(0.5, 0.1, 0.5), DARK)
	# lockers on the east wall, all metal
	for lz in [8.6, 9.7, 10.8, 11.9]:
		Destructible.make(self, Vector3(16.6, 1.0, lz), SpellSpec.PropMaterial.METAL,
			Vector3(0.7, 2.0, 0.9), Color(0.62, 0.42, 0.38))
	# wooden crates and two metal canisters, for more to break
	Destructible.make(self, Vector3(13.5, 0.35, 11.5), SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(13.5, 1.05, 11.5), SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.06))
	Destructible.make(self, Vector3(14.2, 0.35, 11.9), SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD.darkened(0.05))
	Destructible.make(self, Vector3(15.8, 0.28, 13.8), SpellSpec.PropMaterial.METAL, Vector3(0.3, 0.55, 0.3), Color(0.82, 0.34, 0.28))
	Destructible.make(self, Vector3(15.0, 0.28, 14.2), SpellSpec.PropMaterial.METAL, Vector3(0.3, 0.55, 0.3), Color(0.82, 0.34, 0.28))
	# hose water across the bay floor
	Puddle.make(self, Vector3(6.5, 0.0, 6.0), 2.4)
	Puddle.make(self, Vector3(10.0, 0.0, -0.5), 1.8)


func _build_boiler_room() -> void:
	## North-west back room. Big boilers and pipes, all metal, with a puddle under a
	## leak and a few crates and boxes to break.
	Grey.mesh_cylinder(self, Vector3(-14.5, 1.2, -12.8), 1.1, 2.4, METAL_BLUE)
	Grey.mesh_cylinder(self, Vector3(-11.8, 1.0, -13.0), 0.9, 2.0, METAL)
	Grey.mesh_cylinder(self, Vector3(-14.5, 2.5, -12.8), 0.7, 0.2, METAL.lightened(0.12))
	Grey.mesh_box(self, Vector3(-12.5, 2.35, -14.5), Vector3(7.0, 0.24, 0.24), METAL.lightened(0.08))
	Grey.mesh_box(self, Vector3(-9.5, 2.35, -8.0), Vector3(0.24, 0.24, 12.0), METAL.lightened(0.08))
	Destructible.make(self, Vector3(-7.5, 0.85, -13.4), SpellSpec.PropMaterial.METAL,
		Vector3(1.2, 1.7, 1.2), METAL_BLUE.darkened(0.08))
	Destructible.make(self, Vector3(-5.6, 0.7, -13.5), SpellSpec.PropMaterial.METAL,
		Vector3(0.9, 1.4, 0.9), METAL)
	Destructible.make(self, Vector3(-11.4, 0.35, -8.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-12.1, 1.05, -8.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.06))
	Destructible.make(self, Vector3(-10.2, 0.3, -8.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Puddle.make(self, Vector3(-8.0, 0.0, -6.0), 2.2)


func _rack(at: Vector3, sheets: Array) -> void:
	## A wooden drying rack with paper sheets hung over its top bar.
	Grey.static_box(self, Vector3(at.x - 1.5, 1.0, at.z), Vector3(0.12, 2.0, 0.12), WOOD)
	Grey.static_box(self, Vector3(at.x + 1.5, 1.0, at.z), Vector3(0.12, 2.0, 0.12), WOOD)
	Grey.static_box(self, Vector3(at.x, 1.95, at.z), Vector3(3.12, 0.12, 0.12), WOOD)
	for sheet in sheets:
		var sheet_size: Vector3 = sheet[1]
		Destructible.make(self, Vector3(at.x + sheet[0], 1.85 - sheet_size.y * 0.5, at.z),
			SpellSpec.PropMaterial.PAPER, sheet_size, sheet[2])


func _build_south_wing() -> void:
	## Entrance hall across the new south strip, with a drying corner on the west and
	## an engine bay corner on the east. The middle stays clear from the door.
	Grey.mesh_box(self, Vector3(0, 0.02, 22.5), Vector3(4.2, 0.02, 15.0), BAY.lightened(0.16))
	Grey.label(self, "entrance hall", Vector3(0.0, 3.4, 20.0), 36, Color(0.92, 0.96, 1.0))
	_rack(Vector3(-23.0, 0.0, 20.0), [
		[-0.85, Vector3(0.7, 1.1, 0.08), Color(0.72, 0.8, 0.86)],
		[0.8, Vector3(0.6, 1.0, 0.08), Color(0.84, 0.78, 0.7)],
	])
	Destructible.make(self, Vector3(-27.0, 0.45, 23.5), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 0.9, 0.7), METAL)
	Destructible.make(self, Vector3(-12.0, 0.45, 24.5), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 0.9, 0.7), METAL_BLUE)
	Destructible.make(self, Vector3(-9.5, 0.35, 28.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-11.0, 0.3, 27.5), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-13.0, 0.24, 19.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC)
	Puddle.make(self, Vector3(-16.0, 0.0, 24.0), 2.2)
	Destructible.make(self, Vector3(9.5, 0.35, 20.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(10.2, 0.35, 20.3), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.06))
	Destructible.make(self, Vector3(9.0, 0.3, 27.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), Color(0.82, 0.78, 0.68))
	Destructible.make(self, Vector3(22.0, 1.0, 29.0), SpellSpec.PropMaterial.METAL,
		Vector3(0.7, 2.0, 0.9), Color(0.62, 0.42, 0.38))
	Destructible.make(self, Vector3(26.5, 0.45, 20.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.2, 0.9, 0.8), METAL_BLUE)
	Destructible.make(self, Vector3(27.0, 0.3, 27.5), SpellSpec.PropMaterial.METAL,
		Vector3(0.32, 0.6, 0.32), Color(0.82, 0.34, 0.28))
	Destructible.make(self, Vector3(27.8, 0.3, 26.8), SpellSpec.PropMaterial.METAL,
		Vector3(0.32, 0.6, 0.32), Color(0.82, 0.34, 0.28))
	Grey.static_box(self, Vector3(29.2, 1.0, 18.0), Vector3(0.6, 2.0, 2.4), DARK)


func _build_west_wing() -> void:
	## Drying yard along the new west strip: racks, sheets, carts and a press, with
	## doorways to the boiler room and the laundry.
	Grey.mesh_box(self, Vector3(-23.575, 0.006, 0.0), Vector3(12.85, 0.012, 30.0), TILE)
	Grey.label(self, "drying yard", Vector3(-23.575, 3.4, -6.0), 36, Color(0.92, 0.96, 1.0))
	_rack(Vector3(-23.5, 0.0, -9.0), [
		[-0.85, Vector3(0.7, 1.1, 0.08), Color(0.84, 0.78, 0.7)],
		[0.8, Vector3(0.6, 1.0, 0.08), Color(0.72, 0.8, 0.86)],
	])
	_rack(Vector3(-23.5, 0.0, 1.0), [
		[-0.8, Vector3(0.6, 1.0, 0.08), Color(0.86, 0.82, 0.74)],
		[0.85, Vector3(0.7, 1.1, 0.08), Color(0.78, 0.82, 0.72)],
	])
	Destructible.make(self, Vector3(-27.5, 0.45, 5.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 0.9, 0.7), METAL_BLUE)
	Destructible.make(self, Vector3(-28.0, 0.6, -3.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.0, 1.2, 0.8), METAL)
	Destructible.make(self, Vector3(-19.8, 0.35, 6.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-19.8, 0.3, -4.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-22.0, 0.24, 13.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC)
	Puddle.make(self, Vector3(-21.5, 0.0, 4.0), 2.0)


func _build_east_wing() -> void:
	## Engine yard along the new east strip: boiler tanks, metal cabinets, a cart and
	## crates, with doorways to the gear room and the fire bay.
	Grey.mesh_box(self, Vector3(23.575, 0.006, 0.0), Vector3(12.85, 0.012, 30.0), BAY)
	Grey.label(self, "engine yard", Vector3(23.575, 3.4, -6.0), 36, Color(1.0, 0.86, 0.74))
	Grey.mesh_cylinder(self, Vector3(27.5, 1.2, -8.0), 1.0, 2.4, METAL_BLUE)
	Grey.mesh_cylinder(self, Vector3(27.5, 1.0, 8.0), 0.9, 2.0, METAL)
	Destructible.make(self, Vector3(25.0, 0.85, -2.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 1.7, 1.0), METAL_BLUE)
	Destructible.make(self, Vector3(25.0, 0.85, 2.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 1.7, 1.0), METAL)
	Destructible.make(self, Vector3(20.5, 0.35, 9.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(21.2, 0.35, 9.3), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.06))
	Destructible.make(self, Vector3(21.5, 0.45, -11.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 0.9, 0.7), METAL)
	Destructible.make(self, Vector3(21.0, 0.3, 4.5), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(22.0, 0.24, 12.5), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC)
	Puddle.make(self, Vector3(23.0, 0.0, 5.5), 2.0)


func _build_north_wing() -> void:
	## Big store room across the new north strip, and the arena of the Boiler Golem. The
	## middle stays open; tanks, lockers and crates hug the walls, and two wide puddles
	## give her wet ground to use from the start.
	Grey.mesh_box(self, Vector3(-15.0, 0.006, -22.5), Vector3(29.8, 0.012, 15.0), BOILER_FLOOR)
	Grey.mesh_box(self, Vector3(15.0, 0.006, -22.5), Vector3(29.8, 0.012, 15.0), GEAR_FLOOR)
	Grey.label(self, "boiler golem's arena", Vector3(0.0, 3.5, -22.0), 36, Color(0.95, 0.9, 0.8))
	Puddle.make(self, Vector3(-7.0, 0.0, -23.0), 2.6)
	Puddle.make(self, Vector3(7.0, 0.0, -23.0), 2.6)
	Grey.mesh_cylinder(self, Vector3(-26.0, 1.2, -26.5), 1.0, 2.4, METAL_BLUE)
	Grey.mesh_cylinder(self, Vector3(-23.2, 1.0, -26.8), 0.8, 2.0, METAL)
	Destructible.make(self, Vector3(-20.0, 0.85, -28.0), SpellSpec.PropMaterial.METAL,
		Vector3(1.2, 1.7, 1.2), METAL_BLUE.darkened(0.08))
	Destructible.make(self, Vector3(-17.8, 0.7, -28.1), SpellSpec.PropMaterial.METAL,
		Vector3(0.9, 1.4, 0.9), METAL)
	for lz in [-20.0, -21.1, -22.2, -23.3]:
		Destructible.make(self, Vector3(29.0, 1.0, lz), SpellSpec.PropMaterial.METAL,
			Vector3(0.7, 2.0, 0.9), Color(0.62, 0.42, 0.38))
	Destructible.make(self, Vector3(24.0, 0.35, -27.8), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(24.7, 0.35, -28.1), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.lightened(0.06))
	Destructible.make(self, Vector3(24.0, 1.05, -27.8), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.darkened(0.05))
	Destructible.make(self, Vector3(18.0, 0.3, -28.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(18.6, 0.3, -27.6), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), Color(0.82, 0.78, 0.68))
	Destructible.make(self, Vector3(12.0, 0.24, -28.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC)
	Destructible.make(self, Vector3(8.0, 0.3, -28.0), SpellSpec.PropMaterial.METAL,
		Vector3(0.32, 0.6, 0.32), Color(0.82, 0.34, 0.28))
	Puddle.make(self, Vector3(-24.0, 0.0, -19.0), 2.2)


func _build_gear_room() -> void:
	## North-east back room. A rack of fire gear, metal cabinets and more crates and
	## boxes. The rack is fixed metal; the cabinets are metal to break.
	Grey.static_box(self, Vector3(8.5, 1.0, -14.55), Vector3(6.0, 2.0, 0.6), DARK)
	for sx in [-2.2, -0.7, 0.8, 2.3]:
		Grey.mesh_box(self, Vector3(8.5 + sx, 1.28, -14.2), Vector3(0.5, 0.9, 0.12), Color(0.78, 0.62, 0.3))
	Grey.mesh_cylinder(self, Vector3(15.8, 0.9, -13.8), 0.5, 1.8, METAL_BLUE.darkened(0.06))
	Destructible.make(self, Vector3(1.8, 0.85, -13.4), SpellSpec.PropMaterial.METAL,
		Vector3(1.1, 1.7, 1.0), METAL_BLUE)
	Destructible.make(self, Vector3(15.8, 0.35, -12.6), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(15.1, 0.35, -13.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD.darkened(0.05))
	Destructible.make(self, Vector3(11.5, 0.3, -12.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(10.9, 0.3, -13.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), Color(0.82, 0.78, 0.68))
	Destructible.make(self, Vector3(12.8, 0.28, -13.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.5, 0.34), CERAMIC)


func _build_extra_props() -> void:
	## Random clutter in the two back rooms: the count and the spots come from the
	## room seed, so the layout changes from run to run. Mixes wood, paper, ceramic
	## and metal.
	var count := SeedRNG.randi_range(SCATTER_MIN, SCATTER_MAX)
	extra_props = LevelLoot.scatter(self, SCATTER_ZONES, count, _make_extra_prop)


func _make_extra_prop(at: Vector3, _index: int) -> void:
	var choices := [
		[SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD],
		[SpellSpec.PropMaterial.PAPER, Vector3(0.6, 0.55, 0.5), PAPER],
		[SpellSpec.PropMaterial.CERAMIC, Vector3(0.34, 0.48, 0.34), CERAMIC],
		[SpellSpec.PropMaterial.METAL, Vector3(0.42, 0.6, 0.42), METAL_BLUE],
	]
	var pick: Array = SeedRNG.pick(choices)
	var prop_size: Vector3 = pick[1]
	Destructible.make(self, Vector3(at.x, prop_size.y * 0.5, at.z), pick[0],
		prop_size, pick[2])


func _build_loot() -> void:
	## Jars of yellow glitter, so the lesson can be practised, and one of Silver while she
	## needs Silver.
	GlitterCache.make(self, Vector3(-4.0, 0.12, 11.2), SpellSpec.Glitter.YELLOW, 8)
	GlitterCache.make(self, Vector3(4.0, 0.12, 11.2), SpellSpec.Glitter.YELLOW, 8)
	GlitterCache.make(self, Vector3(-13.0, 0.12, 4.5), SpellSpec.Glitter.YELLOW, 8)
	if GlitterPouch.needs_silver():
		GlitterCache.make(self, Vector3(12.0, 0.12, 12.6), SpellSpec.Glitter.SILVER, 6)


func _build_goblins() -> void:
	## A few goblins, three of them starting in a puddle. Long first throws, so the
	## lesson comes before the barrage.
	var spots := [
		Vector3(-7.5, 0.1, -1.0), Vector3(-4.5, 0.1, 9.6),
		Vector3(6.5, 0.1, 6.0), Vector3(10.0, 0.1, -0.5),
		Vector3(-8.0, 0.1, -6.0), Vector3(8.0, 0.1, -6.0),
	]
	var kinds: Array[int] = [
		Goblin.Kind.THROWER, Goblin.Kind.POGO, Goblin.Kind.THROWER,
		Goblin.Kind.LID, Goblin.Kind.THROWER, Goblin.Kind.POGO,
	]
	for i in spots.size():
		var goblin := Goblin.new()
		goblin.kind = kinds[i]
		add_child(goblin)
		goblin.global_position = spots[i]
		goblin.throw_timer = 3.0
		goblin.throw_cooldown = 4.0
		_goblins.append(goblin)


func goblins_left() -> int:
	var left := 0
	for goblin in _goblins:
		if is_instance_valid(goblin) and not goblin.is_queued_for_deletion():
			left += 1
	return left


func _process(_delta: float) -> void:
	if not _boss_spawned and not _boss_defeated and player != null and is_instance_valid(player):
		if _in_boss_arena(player.global_position):
			_spawn_boss()
	if _cleared or _goblins.is_empty():
		return
	if boss_alive():
		return
	if goblins_left() > 0:
		return
	if _boss_spawned and not _boss_defeated:
		return
	_cleared = true
	GameState.toast.emit("The laundromat and fire station are quiet.")


func _in_boss_arena(point: Vector3) -> bool:
	return point.z <= BOSS_TRIGGER_Z and point.z >= CopperCoil.ARENA_MIN_Z and absf(point.x) <= 29.2


func _spawn_boss() -> void:
	## The Copper Coil waits in the north store room. It wakes when she walks in.
	if _boss_spawned:
		return
	_boss_spawned = true
	boss = CopperCoil.new()
	add_child(boss)
	boss.global_position = BOSS_SPOT
	boss.home = BOSS_SPOT
	boss.defeated.connect(_on_boss_defeated)
	GameState.toast.emit("The Copper Coil hums awake! Yellow does half to it. Green hurts it double, and Red and Blue hurt it full.")


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead and not boss.is_queued_for_deletion()


func _on_boss_defeated() -> void:
	if _boss_defeated:
		return
	_boss_defeated = true
	DestructionManager.fanfare()
	GameState.toast.emit("The Copper Coil is beaten! The store room is quiet.")
	# A prize in the middle of the arena: one heart container, one shield sticker and two jars of Blue.
	HeartContainer.make(self, Vector3(0.0, 0.32, -24.0), 2)
	ShieldSticker.make(self, Vector3(1.3, 0.32, -24.0))
	GlitterCache.make(self, Vector3(-2.2, 0.12, -24.5), SpellSpec.Glitter.BLUE, 10)
	GlitterCache.make(self, Vector3(2.2, 0.12, -24.5), SpellSpec.Glitter.BLUE, 10)


func _build_door() -> void:
	Grey.mesh_box(self, Vector3(0.0, 1.05, 29.83), Vector3(1.6, 2.1, 0.12), WOOD.darkened(0.15))
	Grey.mesh_sphere(self, Vector3(-0.55, 1.0, 29.72), 0.05, Color(0.85, 0.72, 0.35))
	Grey.label(self, "suburbia", Vector3(0.0, 2.6, 29.6), 34, Color(1.0, 0.94, 0.8))
	var out := Interact.new()
	out.text = "go back out to suburbia"
	out.reach = 2.2
	out.position = Vector3(0.0, 0.1, 28.8)
	add_child(out)
	out.used.connect(_go_suburbia)


func _go_suburbia() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "suburbia")
