class_name Market extends Node3D
## The open air market: a big 60 x 60 m winter market in the snow that Red or Green
## opens. It teaches Blue in three ways. Blue shatters glass at once and does double to
## ceramic. Metal and stone are immune to Blue. And a frozen monster takes double from
## the next hit. Sixteen stalls and a frozen fountain fill the square, and a north
## building adds an ice house and a bakery. Outside the old walls lie a gate square, a
## west lane, an east lane and a big open north yard. The north yard is the square of
## the second boss, the Snow Globe Queen: a tall witch in a glass and ceramic snow
## globe dress, with a glass staff. She has Blue affinity: Blue does half to her,
## Yellow does double, and Red, Green and Silver do full. Blue hits cannot freeze her. She freezes parts of the
## square with her staff, and a frozen boss takes double from the next hit. Break the
## glass lanterns and ceramic pots around the square to splash freezing water on her:
## a frozen Queen takes double from the next hit, then slides away
## and gets ready to freeze the square again. Metal and stone stalls stay as cover and
## as walls she must move around. Random
## clutter is scattered in the clear zones of the levels, so each run lays them out a
## little differently. It holds a few goblins, goods to try spells on, jars of blue
## glitter, and the gate leads back to suburbia.

const SIZE := Vector2(60.0, 60.0)
const ENTRY := Vector3(0.0, 0.2, 27.8)
const ENTRY_LOOK := Vector3(0.0, 1.4, -7.0)
const LEVEL_ID := "market"
const GOBLIN_COUNT := 6
## The north yard is the Snow Globe Queen's square. She wakes when she steps in.
const BOSS_SPOT := Vector3(0.0, 0.1, -26.2)
const GLASS_PROPS := 12
const CERAMIC_PROPS := 12
const METAL_PROPS := 8
const STONE_PROPS := 8
const WOOD_PROPS := 10
## How many random extra props the north rooms get, at least and at most.
const SCATTER_MIN := 5
const SCATTER_MAX := 8
## Clear snow or path areas where the random sticker finds and the potion bottle may lie.
const LOOT_ZONES := [
	Rect2(-8.0, 17.0, 2.6, 2.4),     # west of the gate
	Rect2(5.4, 17.0, 2.6, 2.4),      # east of the gate
	Rect2(-7.8, 9.8, 4.0, 3.2),      # west aisle south
	Rect2(3.8, 9.8, 4.0, 3.2),       # east aisle south
	Rect2(-7.8, 1.0, 4.4, 3.6),      # west aisle
	Rect2(3.4, 1.0, 4.4, 3.6),       # east aisle
	Rect2(-7.5, -8.8, 4.0, 2.8),     # west of the fountain
	Rect2(3.5, -8.8, 4.0, 2.8),      # east of the fountain
	Rect2(-8.6, -12.7, 2.4, 1.5),    # north-west stalls
	Rect2(6.2, -12.7, 2.4, 1.5),     # north-east stalls
	Rect2(-14.5, -18.9, 4.2, 2.4),   # ice house
	Rect2(4.6, -18.9, 4.2, 2.4),     # bakery
	Rect2(-7.5, 21.8, 2.4, 2.4),     # gate square, west of the path
	Rect2(5.1, 21.8, 2.4, 2.4),      # gate square, east of the path
	Rect2(-28.0, 7.0, 3.0, 2.2),     # west lane, by the old wall
	Rect2(-28.0, -8.5, 3.0, 2.2),    # west lane, south of the doorway
	Rect2(25.0, 7.0, 3.0, 2.2),      # east lane, by the old wall
	Rect2(25.0, -8.5, 3.0, 2.2),     # east lane, south of the doorway
	Rect2(-29.0, -27.2, 2.6, 2.0),   # north yard, west end
	Rect2(26.4, -27.2, 2.6, 2.0),    # north yard, east end
]
## Clear floor in the two north rooms where random extra goods may stand.
const SCATTER_ZONES := [
	Rect2(-9.6, -16.9, 3.2, 2.4),    # ice house, by the door
	Rect2(-2.6, -18.8, 2.0, 3.6),    # ice house, by the partition
	Rect2(1.4, -18.8, 2.4, 3.6),     # bakery, by the partition
	Rect2(12.8, -19.2, 2.4, 3.0),    # bakery, by the east wall
	Rect2(-24.0, 22.2, 4.0, 3.2),    # gate square, west corner
	Rect2(20.0, 22.2, 4.0, 3.2),     # gate square, east corner
	Rect2(-27.8, 0.0, 2.6, 3.0),     # west lane, north of the south doorway
	Rect2(-27.8, -21.8, 2.6, 3.0),   # west lane, south end
	Rect2(25.2, 0.0, 2.6, 3.0),      # east lane, north of the south doorway
	Rect2(25.2, -21.8, 2.6, 3.0),    # east lane, south end
	Rect2(-11.5, -27.6, 3.0, 2.0),   # north yard, west side
	Rect2(8.4, -25.4, 2.4, 1.8),     # north yard, east side
]

const SNOW := Color(0.88, 0.92, 0.97)
const SNOW_SHADE := Color(0.76, 0.83, 0.92)
const PATH := Color(0.62, 0.66, 0.72)
const WALL := Color(0.56, 0.6, 0.66)
const ICE_FLOOR := Color(0.74, 0.86, 0.92)
const BAKERY_FLOOR := Color(0.78, 0.68, 0.56)
const WOOD := Color(0.5, 0.36, 0.24)
const WOOD_LIGHT := Color(0.64, 0.48, 0.32)
const GLASS := Color(0.64, 0.86, 0.94)
const ICE := Color(0.72, 0.92, 1.0)
const CERAMIC := Color(0.86, 0.52, 0.38)
const CERAMIC_COOL := Color(0.55, 0.66, 0.82)
const CREAM := Color(0.9, 0.82, 0.7)
const IRON := Color(0.4, 0.42, 0.46)
const TIN := Color(0.66, 0.69, 0.73)
const STONE := Color(0.55, 0.57, 0.6)
const STONE_LIGHT := Color(0.68, 0.7, 0.72)
const BULB := Color(1.0, 0.82, 0.45)
const DARK := Color(0.2, 0.2, 0.22)
const ROOF_COLOURS := [
	Color(0.68, 0.3, 0.28), Color(0.3, 0.5, 0.58),
	Color(0.64, 0.5, 0.3), Color(0.42, 0.52, 0.4),
]

var player: Girl
var loot := {}
var extra_props: Array[Vector3] = []
var _goblins: Array[Goblin] = []
var boss: SnowGlobeQueen
var _boss_spawned := false
var _boss_defeated := false
var arena_lanterns: Array[Destructible] = []
var arena_pots: Array[Destructible] = []
var arena_covers: Array[StaticBody3D] = []
var _cleared := false


func build(p_player: Girl) -> void:
	player = p_player
	_build_ground()
	_build_boundary()
	_build_arch()
	_build_fountain()
	_build_stalls()
	_build_ice_house()
	_build_bakery()
	_build_wood_props()
	_build_outer_stalls()
	_build_north_yard()
	_build_extra_props()
	_build_snowman()
	_build_snow()
	_build_lights()
	_build_loot()
	loot = LevelLoot.fill(self, LOOT_ZONES)
	_build_goblins()
	_build_door()


func entry_look() -> Vector3:
	## She steps in from suburbia and looks down the snowy aisle to the frozen fountain.
	return ENTRY_LOOK


func _build_ground() -> void:
	## Snow covers the whole square. A cleared cobble path runs from the gate up the
	## aisle and across in front of the fountain, with a cross path before the rooms.
	Grey.static_box(self, Vector3(0, -0.5, 0), Vector3(60.0, 1.0, 60.0), SNOW, Vector3.ZERO, "snow")
	Grey.mesh_box(self, Vector3(0, 0.01, 3.5), Vector3(4.2, 0.02, 33.0), PATH, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(0, 0.01, -7.0), Vector3(35.4, 0.02, 3.0), PATH, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(0, 0.01, -12.6), Vector3(20.0, 0.02, 2.4), PATH, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(0, 0.01, 25.5), Vector3(4.2, 0.02, 9.0), PATH, Vector3.ZERO, "stone")
	# snow piles along the walls
	var drifts := [
		Vector3(-16.5, 0.15, 16.5), Vector3(-16.7, 0.1, 8.0), Vector3(-16.5, 0.2, -1.0),
		Vector3(-16.6, 0.15, -11.0), Vector3(16.5, 0.15, 16.5), Vector3(16.7, 0.1, 8.0),
		Vector3(16.5, 0.2, -1.0), Vector3(16.6, 0.15, -11.0), Vector3(-11.0, 0.12, 20.0),
		Vector3(11.0, 0.12, 20.0), Vector3(-11.0, 0.12, -13.0), Vector3(11.0, 0.12, -13.0),
		Vector3(-6.5, 0.12, 20.1), Vector3(6.5, 0.12, 20.1),
	]
	var radii := [1.6, 1.8, 1.5, 1.6, 1.6, 1.9, 1.5, 1.6, 1.4, 1.4, 1.3, 1.3, 1.2, 1.2]
	for i in drifts.size():
		Grey.mesh_sphere(self, drifts[i], radii[i], SNOW_SHADE, "snow")


func _build_boundary() -> void:
	## Tall stone walls hold the 60 m square, with snow along the top. The old market
	## walls are now inner walls with doorways out to the gate square and the lanes.
	Grey.static_box(self, Vector3(-11.225, 1.8, 21.15), Vector3(14.45, 3.6, 0.3), WALL, Vector3.ZERO, "stone")
	Grey.static_box(self, Vector3(11.225, 1.8, 21.15), Vector3(14.45, 3.6, 0.3), WALL, Vector3.ZERO, "stone")
	Grey.static_box(self, Vector3(0, 1.8, -23.15), Vector3(36.9, 3.6, 0.3), WALL, Vector3.ZERO, "stone")
	for side in [-1.0, 1.0]:
		var wx: float = side * 18.15
		Grey.static_box(self, Vector3(wx, 1.8, -16.65), Vector3(0.3, 3.6, 13.3), WALL)
		Grey.static_box(self, Vector3(wx, 1.8, -2.0), Vector3(0.3, 3.6, 8.0), WALL)
		Grey.static_box(self, Vector3(wx, 1.8, 13.65), Vector3(0.3, 3.6, 15.3), WALL)
	Grey.mesh_box(self, Vector3(-11.225, 3.66, 21.15), Vector3(14.55, 0.12, 0.5), SNOW)
	Grey.mesh_box(self, Vector3(11.225, 3.66, 21.15), Vector3(14.55, 0.12, 0.5), SNOW)
	Grey.mesh_box(self, Vector3(0, 3.66, -23.15), Vector3(37.0, 0.12, 0.5), SNOW)
	for side in [-1.0, 1.0]:
		var cx: float = side * 18.15
		Grey.mesh_box(self, Vector3(cx, 3.66, -16.65), Vector3(0.5, 0.12, 13.4), SNOW)
		Grey.mesh_box(self, Vector3(cx, 3.66, -2.0), Vector3(0.5, 0.12, 8.1), SNOW)
		Grey.mesh_box(self, Vector3(cx, 3.66, 13.65), Vector3(0.5, 0.12, 15.4), SNOW)
	# new outer walls of the 60 m square
	Grey.static_box(self, Vector3(0, 1.8, 30.15), Vector3(60.6, 3.6, 0.3), WALL)
	Grey.static_box(self, Vector3(0, 1.8, -30.15), Vector3(60.6, 3.6, 0.3), WALL)
	Grey.static_box(self, Vector3(-30.15, 1.8, 0), Vector3(0.3, 3.6, 60.6), WALL)
	Grey.static_box(self, Vector3(30.15, 1.8, 0), Vector3(0.3, 3.6, 60.6), WALL)
	Grey.mesh_box(self, Vector3(0, 3.66, 30.15), Vector3(60.7, 0.12, 0.5), SNOW)
	Grey.mesh_box(self, Vector3(0, 3.66, -30.15), Vector3(60.7, 0.12, 0.5), SNOW)
	Grey.mesh_box(self, Vector3(-30.15, 3.66, 0), Vector3(0.5, 0.12, 60.7), SNOW)
	Grey.mesh_box(self, Vector3(30.15, 3.66, 0), Vector3(0.5, 0.12, 60.7), SNOW)


func _build_arch() -> void:
	## A wooden welcome arch where the path enters the stalls.
	for x in [-2.9, 2.9]:
		Grey.static_box(self, Vector3(x, 1.7, 15.6), Vector3(0.3, 3.4, 0.3), WOOD)
		Grey.mesh_box(self, Vector3(x, 3.42, 15.6), Vector3(0.42, 0.1, 0.42), SNOW)
	Grey.static_box(self, Vector3(0, 3.35, 15.6), Vector3(6.4, 0.3, 0.36), WOOD.darkened(0.08))
	Grey.mesh_box(self, Vector3(0, 3.56, 15.6), Vector3(6.5, 0.12, 0.46), SNOW)
	Grey.label(self, "WINTER MARKET", Vector3(0, 4.0, 15.6), 52, Color(0.9, 0.96, 1.0))


func _build_fountain() -> void:
	## A frozen fountain in the middle. Its basin is stone, and the ice on top is a
	## glass prop: one Blue hit shatters it.
	var at := Vector3(0.0, 0.0, -7.0)
	Grey.static_box(self, at + Vector3(0, 0.125, 0), Vector3(5.0, 0.25, 5.0), STONE_LIGHT)
	Grey.static_box(self, at + Vector3(0, 0.45, 0), Vector3(3.9, 0.5, 3.9), STONE)
	Grey.static_box(self, at + Vector3(0, 1.05, 0), Vector3(0.9, 1.2, 0.9), STONE_LIGHT)
	Grey.static_box(self, at + Vector3(0, 1.72, 0), Vector3(1.3, 0.18, 1.3), STONE)
	for s in [-1.7, 1.7]:
		Grey.mesh_box(self, at + Vector3(s, 0.76, 0), Vector3(0.3, 0.1, 3.8), SNOW)
		Grey.mesh_box(self, at + Vector3(0, 0.76, s), Vector3(3.8, 0.1, 0.3), SNOW)
	Destructible.make(self, at + Vector3(0, 2.3, 0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.8, 1.0, 0.8), ICE)
	Grey.label(self, "frozen fountain", at + Vector3(0, 3.2, 0), 30, Color(0.86, 0.94, 1.0))


func _build_stalls() -> void:
	## Ten wooden stalls ring the aisle. Their goods are the lesson: glass shatters at
	## once, ceramic takes double, and metal and stone ignore Blue. Roof colours come
	## from the room seed, so the market looks a little different each run.
	# West side, facing the aisle
	_stall(-9.7, 14.2, true, "LANTERNS", ROOF_COLOURS[1])
	_place_goods(-9.7, 14.2, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.32, 0.52, 0.32), Vector3(0.28, 0.4, 0.28), Vector3(0.34, 0.58, 0.34)],
		[ICE, GLASS, Color(0.92, 0.84, 0.6)])
	_stall(-9.7, 8.0, true, "GLASS", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(-9.7, 8.0, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.3, 0.44, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.5, 0.3)],
		[GLASS, GLASS.lightened(0.12), GLASS.darkened(0.06)])
	_stall(-9.7, 3.2, true, "POTTERY", ROOF_COLOURS[1])
	_place_goods(-9.7, 3.2, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.34, 0.3), Vector3(0.32, 0.46, 0.32), Vector3(0.28, 0.3, 0.28), Vector3(0.3, 0.4, 0.3)],
		[CERAMIC, Color(0.88, 0.8, 0.68), CERAMIC_COOL, CERAMIC.lightened(0.1)])
	_stall(-9.7, -2.0, true, "IRONWARE", ROOF_COLOURS[2])
	_place_goods(-9.7, -2.0, true, SpellSpec.PropMaterial.METAL,
		[Vector3(0.48, 0.4, 0.48), Vector3(0.3, 0.6, 0.3), Vector3(0.36, 0.36, 0.36)],
		[IRON, TIN, IRON.lightened(0.1)])
	# East side, facing the aisle
	_stall(9.7, 14.2, true, "POTTERY", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(9.7, 14.2, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.4, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.36, 0.3)],
		[CERAMIC_COOL, CERAMIC, Color(0.9, 0.82, 0.7)])
	_stall(9.7, 8.0, true, "STONE", ROOF_COLOURS[3])
	_place_goods(9.7, 8.0, true, SpellSpec.PropMaterial.STONE,
		[Vector3(0.4, 0.42, 0.4), Vector3(0.3, 0.66, 0.3), Vector3(0.34, 0.34, 0.34)],
		[STONE, STONE_LIGHT, STONE.darkened(0.08)])
	_stall(9.7, 3.2, true, "LANTERNS", ROOF_COLOURS[0])
	_place_goods(9.7, 3.2, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.32, 0.52, 0.32), Vector3(0.28, 0.4, 0.28), Vector3(0.34, 0.58, 0.34)],
		[ICE, GLASS, Color(0.92, 0.84, 0.6)])
	_stall(9.7, -2.0, true, "POTTERY", ROOF_COLOURS[1])
	_place_goods(9.7, -2.0, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.4, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.36, 0.3)],
		[CERAMIC_COOL, CERAMIC, Color(0.9, 0.82, 0.7)])
	# North side, facing down the aisle
	_stall(-4.2, -13.0, false, "IRONWARE", ROOF_COLOURS[2])
	_place_goods(-4.2, -13.0, false, SpellSpec.PropMaterial.METAL,
		[Vector3(0.46, 0.42, 0.46), Vector3(0.3, 0.58, 0.3), Vector3(0.36, 0.36, 0.36)],
		[IRON.lightened(0.06), TIN.darkened(0.08), IRON])
	_stall(4.2, -13.0, false, "STONE", ROOF_COLOURS[3])
	_place_goods(4.2, -13.0, false, SpellSpec.PropMaterial.STONE,
		[Vector3(0.34, 0.7, 0.34), Vector3(0.42, 0.44, 0.42), Vector3(0.34, 0.36, 0.34)],
		[STONE_LIGHT.darkened(0.05), STONE, STONE_LIGHT])


func _stall(cx: float, cz: float, sideways: bool, title: String, roof: Color) -> void:
	## A simple wooden stall: counter, four posts, a roof with snow on top and a sign.
	var counter := Vector3(1.2, 1.0, 2.6) if sideways else Vector3(2.6, 1.0, 1.2)
	var plank := Vector3(1.34, 0.08, 2.74) if sideways else Vector3(2.74, 0.08, 1.34)
	var canopy := Vector3(2.6, 0.14, 3.2) if sideways else Vector3(3.2, 0.14, 2.6)
	var snow_cap := Vector3(2.7, 0.14, 3.3) if sideways else Vector3(3.3, 0.14, 2.7)
	Grey.static_box(self, Vector3(cx, 0.5, cz), counter, WOOD)
	Grey.mesh_box(self, Vector3(cx, 0.99, cz), plank, WOOD_LIGHT)
	var across := 0.85 if sideways else 1.35
	var along := 1.35 if sideways else 0.85
	for sx in [-across, across]:
		for sz in [-along, along]:
			Grey.mesh_box(self, Vector3(cx + sx, 1.35, cz + sz), Vector3(0.12, 2.6, 0.12), WOOD.darkened(0.15))
	Grey.mesh_box(self, Vector3(cx, 2.68, cz), canopy, roof)
	Grey.mesh_box(self, Vector3(cx, 2.8, cz), snow_cap, SNOW)
	Grey.label(self, title, Vector3(cx, 2.2, cz), 30, Color(0.95, 0.98, 1.0))
	if sideways:
		var front := 1.15 if cx < 0.0 else -1.15
		_bulb(Vector3(cx + front, 2.48, cz - 0.9))
		_bulb(Vector3(cx + front, 2.48, cz + 0.9))
	else:
		_bulb(Vector3(cx - 0.9, 2.48, cz + 1.15))
		_bulb(Vector3(cx + 0.9, 2.48, cz + 1.15))


func _place_goods(cx: float, cz: float, sideways: bool, material: int, sizes: Array, colours: Array) -> void:
	for i in sizes.size():
		var sz: Vector3 = sizes[i]
		var col: Color = colours[i]
		var offset := -0.8 + float(i) * 0.8 if sizes.size() == 3 else -0.9 + float(i) * 0.6
		Destructible.make(self, _on_counter(cx, cz, sideways, offset, sz.y), material, sz, col)


func _on_counter(cx: float, cz: float, sideways: bool, offset: float, height: float) -> Vector3:
	## A point on the stall counter, resting on the top plank.
	if sideways:
		return Vector3(cx, 1.03 + height * 0.5, cz + offset)
	return Vector3(cx + offset, 1.03 + height * 0.5, cz)


func _bulb(pos: Vector3) -> void:
	var bulb := Grey.mesh_sphere(self, pos, 0.09, BULB)
	bulb.material_override = Grey.mat(BULB, true, 1.6)


func _build_ice_house() -> void:
	## North-west room. Ice blocks are glass (one Blue hit), frozen urns are ceramic,
	## and the stone and metal stores ignore Blue. The front wall has a 4 m doorway.
	Grey.mesh_box(self, Vector3(-9.075, 0.006, -18.55), Vector3(17.85, 0.012, 8.6), ICE_FLOOR)
	Grey.mesh_box(self, Vector3(9.075, 0.006, -18.55), Vector3(17.85, 0.012, 8.6), BAKERY_FLOOR)
	Grey.static_box(self, Vector3(-14.0, 1.6, -14.15), Vector3(8.0, 3.2, 0.3), WALL)
	Grey.static_box(self, Vector3(0.0, 1.6, -14.15), Vector3(12.0, 3.2, 0.3), WALL)
	Grey.static_box(self, Vector3(14.0, 1.6, -14.15), Vector3(8.0, 3.2, 0.3), WALL)
	Grey.static_box(self, Vector3(0.0, 1.6, -18.575), Vector3(0.3, 3.2, 8.55), WALL)
	Grey.label(self, "ice house", Vector3(-9.0, 3.4, -14.6), 34, Color(0.86, 0.94, 1.0))
	Grey.label(self, "bakery", Vector3(9.0, 3.4, -14.6), 34, Color(1.0, 0.92, 0.8))
	Destructible.make(self, Vector3(-12.5, 0.6, -21.6), SpellSpec.PropMaterial.GLASS,
		Vector3(0.7, 1.2, 0.7), ICE)
	Destructible.make(self, Vector3(-10.8, 0.5, -21.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.6, 1.0, 0.6), GLASS)
	Destructible.make(self, Vector3(-5.5, 0.55, -20.8), SpellSpec.PropMaterial.GLASS,
		Vector3(0.5, 1.1, 0.5), ICE.lightened(0.06))
	Destructible.make(self, Vector3(-5.0, 0.28, -16.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.3, 0.56, 0.3), CERAMIC_COOL)
	Destructible.make(self, Vector3(-5.9, 0.28, -16.6), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.3, 0.56, 0.3), CREAM)
	Destructible.make(self, Vector3(-15.4, 0.3, -18.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.6, 0.34), CERAMIC)
	Destructible.make(self, Vector3(-15.8, 0.45, -21.4), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.9, 0.9), STONE)
	Destructible.make(self, Vector3(-8.0, 0.5, -21.6), SpellSpec.PropMaterial.STONE,
		Vector3(0.8, 1.0, 0.8), STONE_LIGHT)
	Destructible.make(self, Vector3(-2.0, 0.28, -21.4), SpellSpec.PropMaterial.METAL,
		Vector3(0.36, 0.55, 0.36), IRON)
	Destructible.make(self, Vector3(-2.8, 0.28, -21.8), SpellSpec.PropMaterial.METAL,
		Vector3(0.36, 0.55, 0.36), TIN)


func _build_bakery() -> void:
	## North-east room. A warm oven and a table of glass jars, ceramic bowls and paper
	## bags, plus wooden crates. Ice house and bakery share the north wall and partition.
	Grey.static_box(self, Vector3(13.0, 0.6, -21.9), Vector3(4.2, 1.2, 1.4), DARK)
	Grey.mesh_box(self, Vector3(13.0, 1.24, -21.9), Vector3(4.3, 0.1, 1.5), STONE_LIGHT)
	for ox in [11.4, 13.0, 14.6]:
		Grey.static_box(self, Vector3(ox, 0.62, -21.14), Vector3(1.0, 0.9, 0.08), Color(0.28, 0.28, 0.3))
		Grey.mesh_box(self, Vector3(ox, 0.86, -21.09), Vector3(0.6, 0.06, 0.06), Color(0.95, 0.6, 0.3))
	Grey.static_box(self, Vector3(11.0, 0.42, -17.8), Vector3(2.6, 0.84, 1.0), WOOD)
	Grey.mesh_box(self, Vector3(11.0, 0.87, -17.8), Vector3(2.74, 0.06, 1.14), WOOD_LIGHT)
	Destructible.make(self, Vector3(10.3, 1.07, -17.8), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS)
	Destructible.make(self, Vector3(11.7, 1.07, -17.8), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS.lightened(0.12))
	Destructible.make(self, Vector3(10.9, 1.05, -17.8), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.3, 0.3, 0.3), CERAMIC)
	Destructible.make(self, Vector3(12.0, 1.07, -18.05), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.26, 0.34, 0.26), CREAM)
	Destructible.make(self, Vector3(15.8, 0.35, -15.2), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(15.0, 0.35, -15.6), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)


func _build_wood_props() -> void:
	## Wooden crates about the square. Blue only scratches wood, so they are slow to break.
	var crates := [
		Vector3(-14.8, 0.35, 12.8), Vector3(-14.1, 0.35, 13.1),
		Vector3(14.8, 0.35, 12.8), Vector3(14.1, 0.35, 13.1),
		Vector3(-6.4, 0.35, -4.0), Vector3(8.4, 0.35, -10.2),
		Vector3(-13.5, 0.35, 17.8), Vector3(13.5, 0.35, 17.8),
	]
	for i in crates.size():
		Destructible.make(self, crates[i], SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, float(i % 2)))


func _build_outer_stalls() -> void:
	## Six more stalls ring the new gate square and lanes. Their goods teach Blue the
	## same way: glass shatters and ceramic takes double, while metal and stone hold.
	_stall(-10.5, 25.0, true, "LANTERNS", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(-10.5, 25.0, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.32, 0.52, 0.32), Vector3(0.28, 0.4, 0.28), Vector3(0.34, 0.58, 0.34)],
		[ICE, GLASS, Color(0.92, 0.84, 0.6)])
	_stall(10.5, 25.0, true, "POTTERY", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(10.5, 25.0, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.34, 0.3), Vector3(0.32, 0.46, 0.32), Vector3(0.28, 0.3, 0.28)],
		[CERAMIC, Color(0.88, 0.8, 0.68), CERAMIC_COOL])
	_stall(-24.2, 14.0, true, "GLASS", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(-24.2, 14.0, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.3, 0.44, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.5, 0.3)],
		[GLASS, GLASS.lightened(0.12), GLASS.darkened(0.06)])
	_stall(-24.2, -16.0, true, "POTTERY", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(-24.2, -16.0, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.4, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.36, 0.3)],
		[CERAMIC_COOL, CERAMIC, Color(0.9, 0.82, 0.7)])
	_stall(24.2, 14.0, true, "POTTERY", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(24.2, 14.0, true, SpellSpec.PropMaterial.CERAMIC,
		[Vector3(0.3, 0.4, 0.3), Vector3(0.3, 0.34, 0.3), Vector3(0.3, 0.36, 0.3)],
		[CERAMIC, Color(0.9, 0.82, 0.7), CERAMIC_COOL])
	_stall(24.2, -16.0, true, "GLASS", SeedRNG.pick(ROOF_COLOURS))
	_place_goods(24.2, -16.0, true, SpellSpec.PropMaterial.GLASS,
		[Vector3(0.32, 0.52, 0.32), Vector3(0.28, 0.4, 0.28), Vector3(0.34, 0.58, 0.34)],
		[ICE, GLASS, Color(0.92, 0.84, 0.6)])
	# snow piles along the new gate square and lane walls
	var drifts := [
		Vector3(-27.0, 0.15, 28.0), Vector3(27.0, 0.15, 28.0),
		Vector3(-17.0, 0.12, 28.8), Vector3(17.0, 0.12, 28.8),
		Vector3(-28.5, 0.15, 18.5), Vector3(-28.5, 0.1, 5.0),
		Vector3(-28.5, 0.15, -12.0), Vector3(28.5, 0.15, 18.5),
		Vector3(28.5, 0.1, 5.0), Vector3(28.5, 0.15, -12.0),
	]
	var radii := [1.5, 1.5, 1.2, 1.2, 1.3, 1.1, 1.3, 1.3, 1.1, 1.3]
	for i in drifts.size():
		Grey.mesh_sphere(self, drifts[i], radii[i], SNOW_SHADE)


func _build_north_yard() -> void:
	## The open north yard, and the square of the Snow Globe Queen. The middle stays
	## open for the fight. Metal and stone stalls stand as cover that Blue cannot
	## break, and glass lanterns and ceramic pots ring the square: break one near her
	## to splash freezing water and freeze her.
	Grey.label(self, "snow globe queen's square", Vector3(0.0, 3.3, -26.4), 34, Color(0.86, 0.94, 1.0))
	var drifts := [
		Vector3(-28.5, 0.15, -27.0), Vector3(28.5, 0.15, -27.0),
		Vector3(-16.0, 0.1, -29.2), Vector3(16.0, 0.1, -29.2),
	]
	var radii := [1.4, 1.4, 1.0, 1.0]
	for i in drifts.size():
		Grey.mesh_sphere(self, drifts[i], radii[i], SNOW_SHADE)
	# Cover: metal and stone stalls hold against Blue, so they stay as walls and cover.
	arena_covers.append(_arena_cover(-16.0, -26.6, true, "IRONWARE"))
	arena_covers.append(_arena_cover(-5.5, -25.2, false, "STONE"))
	arena_covers.append(_arena_cover(5.5, -27.8, true, "IRONWARE"))
	arena_covers.append(_arena_cover(16.0, -26.6, false, "STONE"))
	# Glass lanterns along the back wall and ceramic pots along the old north wall.
	var lantern_x := [-25.5, -11.5, 11.5, 25.5]
	for i in 4:
		var spot_x: float = lantern_x[i]
		arena_lanterns.append(_arena_lantern(Vector3(spot_x, 0.0, -28.55)))
		arena_pots.append(_arena_pot(Vector3(spot_x, 0.0, -24.35),
			CERAMIC_COOL if i % 2 == 0 else CERAMIC))
	# A few old statues and wooden crates in the corners.
	Destructible.make(self, Vector3(-19.2, 0.5, -28.7), SpellSpec.PropMaterial.STONE,
		Vector3(0.8, 1.0, 0.8), STONE)
	Destructible.make(self, Vector3(19.2, 0.5, -28.7), SpellSpec.PropMaterial.STONE,
		Vector3(0.8, 1.0, 0.8), STONE_LIGHT)
	for at in [
		Vector3(-28.4, 0.35, -28.7), Vector3(-27.6, 0.35, -29.0),
		Vector3(28.4, 0.35, -28.7), Vector3(27.6, 0.35, -29.0),
	]:
		Destructible.make(self, at, SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)


func _arena_cover(cx: float, cz: float, metal: bool, title: String) -> StaticBody3D:
	## A stall of solid metal or stone. Blue cannot break it, so it stays as cover and
	## as a wall for the whole fight.
	var body_col := IRON if metal else STONE
	var top_col := TIN if metal else STONE_LIGHT
	var leg_col := IRON.darkened(0.1) if metal else STONE.darkened(0.08)
	var body := Grey.static_box(self, Vector3(cx, 0.7, cz), Vector3(3.2, 1.4, 1.5), body_col)
	Grey.mesh_box(self, Vector3(cx, 1.44, cz), Vector3(3.36, 0.1, 1.66), top_col)
	for sx in [-1.45, 1.45]:
		for sz in [-0.66, 0.66]:
			Grey.mesh_box(self, Vector3(cx + sx, 1.9, cz + sz), Vector3(0.14, 0.9, 0.14), leg_col)
	Grey.mesh_box(self, Vector3(cx, 2.4, cz), Vector3(3.5, 0.14, 1.8),
		Color(0.68, 0.3, 0.28) if metal else Color(0.3, 0.5, 0.58))
	Grey.mesh_box(self, Vector3(cx, 2.53, cz), Vector3(3.6, 0.14, 1.9), SNOW)
	Grey.label(self, title, Vector3(cx, 2.12, cz + 0.8), 28, Color(0.95, 0.98, 1.0))
	return body


func _arena_lantern(at: Vector3) -> Destructible:
	## A glass lantern on a short iron post. Blue shatters the glass at once, and the
	## freezing water inside splashes out.
	Grey.mesh_cylinder(self, at + Vector3(0, 0.24, 0), 0.16, 0.1, IRON)
	Grey.mesh_cylinder(self, at + Vector3(0, 0.5, 0), 0.055, 0.55, IRON)
	Grey.mesh_cylinder(self, at + Vector3(0, 1.24, 0), 0.2, 0.07, TIN)
	var finial := Grey.mesh_sphere(self, at + Vector3(0, 1.31, 0), 0.055, BULB)
	finial.material_override = Grey.mat(BULB, true, 1.4)
	var lantern := Destructible.make(self, at + Vector3(0, 0.9, 0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.4, 0.56, 0.4), ICE)
	lantern.shattered.connect(_on_arena_prop_shattered.bind(at + Vector3(0, 0.9, 0)))
	return lantern


func _arena_pot(at: Vector3, colour: Color) -> Destructible:
	## A big ceramic pot full of freezing water. Blue does double to ceramic, so one
	## solid Blue hit breaks it too.
	var pot := Destructible.make(self, at + Vector3(0, 0.36, 0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.62, 0.72, 0.62), colour)
	pot.shattered.connect(_on_arena_prop_shattered.bind(at + Vector3(0, 0.36, 0)))
	return pot


func _on_arena_prop_shattered(at: Vector3) -> void:
	## A lantern or pot breaks: freezing water bursts out. If the Queen is close, it
	## freezes her, so the next hit does double.
	DestructionManager.spawn_flash(at, Color(0.72, 0.9, 1.0), 0.5)
	DestructionManager.spawn_debris(at, Color(0.7, 0.9, 1.0), 10, 1.1)
	if boss_alive():
		boss.freeze_from_splash(at)


func _build_extra_props() -> void:
	## Random goods in the two north rooms. Count and spots come from the room seed, so
	## each run lays the rooms out a little differently.
	var count := SeedRNG.randi_range(SCATTER_MIN, SCATTER_MAX)
	extra_props = LevelLoot.scatter(self, SCATTER_ZONES, count, _make_extra_prop)


func _make_extra_prop(at: Vector3, _index: int) -> void:
	var choices := [
		[SpellSpec.PropMaterial.GLASS, Vector3(0.26, 0.44, 0.26), GLASS],
		[SpellSpec.PropMaterial.CERAMIC, Vector3(0.32, 0.42, 0.32), CERAMIC_COOL],
		[SpellSpec.PropMaterial.METAL, Vector3(0.38, 0.54, 0.38), TIN],
		[SpellSpec.PropMaterial.STONE, Vector3(0.6, 0.6, 0.6), STONE_LIGHT],
		[SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD_LIGHT],
	]
	var pick: Array = SeedRNG.pick(choices)
	var prop_size: Vector3 = pick[1]
	Destructible.make(self, Vector3(at.x, prop_size.y * 0.5, at.z), pick[0],
		prop_size, pick[2])


func _build_snowman() -> void:
	var at := Vector3(-5.4, 0.0, 14.2)
	Grey.mesh_sphere(self, at + Vector3(0, 0.55, 0), 0.6, SNOW)
	Grey.mesh_sphere(self, at + Vector3(0, 1.35, 0), 0.42, SNOW)
	Grey.mesh_sphere(self, at + Vector3(0, 1.95, 0), 0.3, SNOW)
	for dz in [-0.1, 0.1]:
		Grey.mesh_sphere(self, at + Vector3(0.27, 2.02, dz), 0.035, DARK)
	Grey.mesh_cylinder(self, at + Vector3(0.2, 1.95, 0), 0.05, 0.3, Color(0.95, 0.55, 0.25),
		Vector3(0, 0, PI * 0.5), 0.0)


func _build_snow() -> void:
	## Snow curtains over the whole 60 m square and its yard.
	_snow_layer(Vector3(0.0, 9.0, 18.0), Vector3(56.0, 0.5, 22.0), 110)
	_snow_layer(Vector3(0.0, 9.0, 0.0), Vector3(56.0, 0.5, 20.0), 110)
	_snow_layer(Vector3(0.0, 9.0, -18.0), Vector3(56.0, 0.5, 22.0), 110)


func _snow_layer(centre: Vector3, extent: Vector3, amount: int) -> void:
	var cloud := GPUParticles3D.new()
	cloud.amount = amount
	cloud.lifetime = 8.0
	cloud.preprocess = 8.0
	cloud.local_coords = true
	cloud.emitting = true
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.visibility_aabb = AABB(
		Vector3(-extent.x * 0.5 - 1.0, -13.0, -extent.z * 0.5 - 1.0),
		Vector3(extent.x + 2.0, 17.0, extent.z + 2.0))
	cloud.position = centre
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(extent.x * 0.5, 0.3, extent.z * 0.5)
	process.direction = Vector3(0.15, -1.0, 0.05)
	process.spread = 10.0
	process.initial_velocity_min = 1.2
	process.initial_velocity_max = 2.0
	process.gravity = Vector3(0.2, -0.5, 0.08)
	process.scale_min = 0.035
	process.scale_max = 0.075
	process.color = Color(0.95, 0.97, 1.0)
	cloud.process_material = process
	var flake := QuadMesh.new()
	flake.size = Vector2(1.0, 1.0)
	var speck := StandardMaterial3D.new()
	speck.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	speck.albedo_color = Color.WHITE
	speck.vertex_color_use_as_albedo = true
	speck.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	speck.billboard_keep_scale = true
	flake.material = speck
	cloud.draw_pass_1 = flake
	cloud.add_to_group("snow")
	add_child(cloud)


func _build_lights() -> void:
	## Warm lantern light along the aisle and in the north rooms, so the snow reads
	## cold against it.
	for pos in [
		Vector3(0.0, 3.0, 18.0), Vector3(-10.0, 3.0, 14.0), Vector3(10.0, 3.0, 14.0),
		Vector3(-8.0, 3.0, 5.5), Vector3(8.0, 3.0, 5.5), Vector3(-8.0, 3.0, -5.0),
		Vector3(8.0, 3.0, -5.0), Vector3(0.0, 3.2, -10.0),
		Vector3(-9.0, 3.0, -18.5), Vector3(9.0, 3.0, -18.5),
		Vector3(-10.5, 3.0, 25.0), Vector3(10.5, 3.0, 25.0),
		Vector3(-24.0, 3.0, 14.0), Vector3(-24.0, 3.0, -16.0),
		Vector3(24.0, 3.0, 14.0), Vector3(24.0, 3.0, -16.0),
		Vector3(0.0, 3.2, -26.5), Vector3(-20.0, 3.0, -26.5), Vector3(20.0, 3.0, -26.5),
	]:
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = BULB
		light.light_energy = 1.3
		light.omni_range = 10.0
		add_child(light)


func _build_loot() -> void:
	## Jars of blue glitter, so the lesson can be practised, and one of Silver while she
	## needs Silver.
	GlitterCache.make(self, Vector3(-3.3, 0.12, 17.8), SpellSpec.Glitter.BLUE, 8)
	GlitterCache.make(self, Vector3(3.3, 0.12, 17.8), SpellSpec.Glitter.BLUE, 8)
	GlitterCache.make(self, Vector3(3.0, 0.12, -20.6), SpellSpec.Glitter.BLUE, 8)
	if GlitterPouch.needs_silver():
		GlitterCache.make(self, Vector3(13.8, 0.12, 15.0), SpellSpec.Glitter.SILVER, 6)


func _build_goblins() -> void:
	## A few goblins about the stalls and in the two north rooms. Long first throws, so
	## the lesson comes first.
	var spots := [
		Vector3(4.8, 0.1, 7.0), Vector3(4.2, 0.1, -3.1),
		Vector3(2.6, 0.1, -10.5), Vector3(-4.5, 0.1, 6.5),
		Vector3(-8.0, 0.1, -19.5), Vector3(12.0, 0.1, -19.5),
	]
	var kinds: Array[int] = [
		Goblin.Kind.THROWER, Goblin.Kind.THROWER, Goblin.Kind.POGO,
		Goblin.Kind.LID, Goblin.Kind.POGO, Goblin.Kind.THROWER,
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
	GameState.toast.emit("The winter market is quiet.")


func _in_boss_arena(point: Vector3) -> bool:
	return point.x >= SnowGlobeQueen.ARENA_MIN_X and point.x <= SnowGlobeQueen.ARENA_MAX_X \
		and point.z >= SnowGlobeQueen.ARENA_MIN_Z and point.z <= SnowGlobeQueen.ARENA_MAX_Z


func _spawn_boss() -> void:
	## The Snow Globe Queen waits in the north yard. She wakes when she walks in.
	if _boss_spawned:
		return
	_boss_spawned = true
	boss = SnowGlobeQueen.new()
	add_child(boss)
	boss.global_position = BOSS_SPOT
	boss.home = BOSS_SPOT
	boss.defeated.connect(_on_boss_defeated)
	GameState.toast.emit("The Snow Globe Queen wakes! Blue does half to her. Yellow hurts her double, and Red and Green hurt her full. Break a lantern or pot to freeze her, then hit her for double.")


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead and not boss.is_queued_for_deletion()


func _on_boss_defeated() -> void:
	if _boss_defeated:
		return
	_boss_defeated = true
	DestructionManager.fanfare()
	GameState.toast.emit("The Snow Globe Queen is beaten! The square is quiet.")
	# A prize in the middle of the square: one heart container, one shield sticker and two jars of Blue.
	HeartContainer.make(self, Vector3(BOSS_SPOT.x, 0.32, BOSS_SPOT.z), 2)
	ShieldSticker.make(self, Vector3(BOSS_SPOT.x + 1.3, 0.32, BOSS_SPOT.z))
	GlitterCache.make(self, Vector3(BOSS_SPOT.x - 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.BLUE, 10)
	GlitterCache.make(self, Vector3(BOSS_SPOT.x + 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.BLUE, 10)


func _build_door() -> void:
	Grey.mesh_box(self, Vector3(0.0, 1.05, 29.83), Vector3(1.8, 2.1, 0.12), WOOD.darkened(0.15))
	Grey.mesh_sphere(self, Vector3(-0.65, 1.0, 29.72), 0.05, Color(0.85, 0.72, 0.35))
	Grey.label(self, "suburbia", Vector3(0.0, 2.9, 29.6), 36, Color(1.0, 0.94, 0.8))
	var out := Interact.new()
	out.text = "go back out to suburbia"
	out.reach = 2.4
	out.position = Vector3(0.0, 0.1, 28.8)
	add_child(out)
	out.used.connect(_go_suburbia)


func _go_suburbia() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "suburbia")
