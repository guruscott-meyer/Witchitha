class_name Hospital extends Node3D
## The hospital: a 60 x 60 m town level that Green opens. It teaches Green in two ways.
## Green softens stone: the benches, planters and statues in the healing garden and
## the physio room take one Green hit to soften, then break much faster. And Green
## makes monsters sick: sick air and Green spells poison them, and a sick monster
## moves slower and attacks less often. Green overalls shrug the poison off. The core still holds a wider reception, a
## four-bed ward, a bigger pharmacy, the healing garden, a physio room and a
## laboratory. A large entrance hall lies to the south, a therapy garden to the west,
## a pharmacy store to the east and a wide north ward to the north, so the level has
## room for a boss fight. Random clutter is scattered in the back rooms and new
## wings, so each run lays them out a little differently. It holds a few goblins,
## hospital props, jars of green glitter, and the doors lead back to suburbia.
##
## The north ward is the arena of the hospital boss, the Quarantine Matron: a giant
## nurse in a pale uniform with a green cross and a glowing green flask. She has Green
## affinity: Green does half to her, Red does double, and Blue, Yellow and Silver do
## full. Green also cannot poison her. She throws flasks that make the witch sick and lays clouds of sick air on the
## floor. Red burns the clouds away. If the witch leaves the north ward, the Matron
## goes home, clears her clouds and heals to full hearts.

const ENTRY := Vector3(0.0, 0.2, 27.8)
const ENTRY_LOOK := Vector3(0.0, 1.5, -6.0)
## The interior floor is 60 x 60 m, the same size as the playground.
const SIZE := Vector2(60.0, 60.0)
const LEVEL_ID := "hospital"
const GOBLIN_COUNT := 6
const MIASMAS := 4
## The north ward is the Quarantine Matron's arena. She wakes when she steps in.
const BOSS_SPOT := Vector3(0.0, 0.1, -23.8)
const STONE_PROPS := 8
const GLASS_PROPS := 12
const CERAMIC_PROPS := 8
const PAPER_PROPS := 7
const WOOD_PROPS := 9
## How many random extra props the back rooms and new wings get, at least and at most.
const SCATTER_MIN := 5
const SCATTER_MAX := 8
## Clear floor areas where the random sticker finds and the potion bottle may lie.
const LOOT_ZONES := [
	Rect2(-11.0, 11.0, 4.2, 2.2),   # west side of the waiting room
	Rect2(5.5, 11.0, 4.2, 2.2),     # east side of the waiting room
	Rect2(-10.5, 5.4, 5.0, 1.8),    # south of the ward
	Rect2(4.0, 5.4, 5.0, 1.8),      # south of the pharmacy
	Rect2(-1.7, 5.0, 3.4, 1.8),     # south corridor
	Rect2(-1.7, -1.6, 3.4, 2.2),    # middle corridor
	Rect2(-9.0, -0.5, 4.5, 2.0),    # middle of the ward
	Rect2(-9.5, -9.4, 4.2, 2.0),    # garden west
	Rect2(-1.6, -9.4, 3.2, 1.6),    # garden middle
	Rect2(5.3, -9.4, 4.2, 2.0),     # garden east
	Rect2(3.4, 0.0, 4.5, 3.0),      # pharmacy west
	Rect2(12.0, -6.4, 2.4, 1.8),    # pharmacy north-east
	Rect2(-15.4, -15.8, 4.4, 1.8),  # physio room
	Rect2(4.8, -13.6, 4.2, 1.8),    # laboratory south
	Rect2(5.2, -15.6, 2.8, 1.8),    # laboratory north
	Rect2(-19.0, 16.0, 4.5, 2.0),   # entrance hall west
	Rect2(8.5, 16.0, 4.0, 1.8),     # entrance hall east
	Rect2(-8.5, 25.5, 3.5, 2.0),    # entrance hall by the door
	Rect2(-24.0, 6.0, 3.0, 1.8),    # therapy garden south
	Rect2(-20.5, -13.0, 3.0, 1.8),  # therapy garden north
	Rect2(18.5, -1.0, 2.6, 3.0),    # pharmacy store west
	Rect2(19.5, 9.0, 3.0, 2.0),     # pharmacy store south-east
	Rect2(-14.0, -24.5, 4.0, 2.0),  # north ward west
	Rect2(9.0, -24.5, 4.0, 2.0),    # north ward east
	Rect2(5.0, -29.4, 4.0, 1.6),    # north ward north wall
]
## Clear floor in the back rooms and new wings where random extra props may stand.
const SCATTER_ZONES := [
	Rect2(-10.5, -16.6, 4.2, 2.2),  # physio room, by the north wall
	Rect2(-4.9, -14.4, 2.4, 1.8),   # physio room, by the partition
	Rect2(1.4, -16.4, 2.6, 4.2),    # laboratory, by the partition
	Rect2(15.0, -14.4, 1.8, 2.4),   # laboratory, by the east wall
	Rect2(-27.0, 18.5, 3.0, 5.0),   # entrance hall, west wall
	Rect2(24.5, 18.0, 3.5, 5.5),    # entrance hall, east wall
	Rect2(-29.0, 2.0, 2.4, 3.5),    # therapy garden, west wall
	Rect2(-21.5, 0.0, 2.8, 4.0),    # therapy garden, middle
	Rect2(25.0, -1.0, 2.8, 3.5),    # pharmacy store, middle
	Rect2(19.5, -14.5, 3.0, 2.5),   # pharmacy store, north-west
	Rect2(-29.0, -29.0, 2.8, 4.0),  # north ward, west wall
	Rect2(26.2, -29.0, 2.8, 4.0),   # north ward, east wall
]

const FLOOR := Color(0.76, 0.8, 0.78)
const HALL := Color(0.8, 0.82, 0.8)
const WARD := Color(0.68, 0.77, 0.74)
const PHARM := Color(0.82, 0.84, 0.78)
const GARDEN_FLOOR := Color(0.45, 0.58, 0.4)
const PHYSIO := Color(0.72, 0.8, 0.74)
const LAB := Color(0.78, 0.82, 0.88)
const WALL := Color(0.84, 0.87, 0.84)
const PARTITION := Color(0.72, 0.78, 0.76)
const WHITE := Color(0.93, 0.95, 0.95)
const DESK := Color(0.64, 0.72, 0.74)
const WOOD := Color(0.58, 0.46, 0.34)
const WOOD_LIGHT := Color(0.68, 0.56, 0.42)
const STONE := Color(0.58, 0.6, 0.6)
const STONE_LIGHT := Color(0.7, 0.72, 0.7)
const METAL := Color(0.62, 0.66, 0.68)
const GLASS := Color(0.64, 0.86, 0.9)
const PILL := Color(0.72, 0.9, 0.84)
const CERAMIC := Color(0.86, 0.58, 0.46)
const CERAMIC_COOL := Color(0.56, 0.68, 0.82)
const CREAM := Color(0.9, 0.84, 0.7)
const PAPER := Color(0.9, 0.88, 0.8)
const CURTAIN := Color(0.66, 0.84, 0.76)
const SEAT := Color(0.5, 0.68, 0.68)
const LEAF := Color(0.34, 0.52, 0.34)

var player: Girl
var loot := {}
var extra_props: Array[Vector3] = []
var _goblins: Array[Goblin] = []
var boss: QuarantineMatron
var _boss_spawned := false
var _boss_defeated := false
var _cleared := false


func build(p_player: Girl) -> void:
	player = p_player
	_build_shell()
	_build_reception()
	_build_ward()
	_build_pharmacy()
	_build_garden()
	_build_physio()
	_build_lab()
	_build_entrance_hall()
	_build_therapy_garden()
	_build_pharmacy_store()
	_build_north_ward()
	_build_lights()
	_build_extra_props()
	_build_loot()
	loot = LevelLoot.fill(self, LOOT_ZONES)
	_build_goblins()
	_build_door()


func entry_look() -> Vector3:
	## She steps in from suburbia and looks down the hall toward the garden.
	return ENTRY_LOOK


func _build_shell() -> void:
	## One big 60 x 60 m hall with an open top. The old core still holds the ward on
	## the west, the pharmacy on the east, a reception at the south, a healing garden
	## across the middle, and a physio room and a laboratory beyond it. Around it sit
	## an entrance hall to the south, a therapy garden to the west, a pharmacy store
	## to the east and a wide north ward.
	Grey.static_box(self, Vector3(0, -0.25, 0), Vector3(60.0, 0.5, 60.0), FLOOR, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(0, 0.006, 22.5), Vector3(59.4, 0.012, 14.4), HALL, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(-23.5, 0.006, -1.0), Vector3(12.4, 0.012, 31.6), GARDEN_FLOOR, Vector3.ZERO, "grass")
	Grey.mesh_box(self, Vector3(23.5, 0.006, -1.0), Vector3(12.4, 0.012, 31.6), PHARM, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(0, 0.006, -23.5), Vector3(59.4, 0.012, 12.4), WARD, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(-9.575, 0.006, -1.5), Vector3(14.85, 0.012, 11.0), WARD, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(9.575, 0.006, -1.5), Vector3(14.85, 0.012, 11.0), PHARM, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(0, 0.008, -9.25), Vector3(33.8, 0.016, 4.5), GARDEN_FLOOR, Vector3.ZERO, "grass")
	Grey.mesh_box(self, Vector3(-8.575, 0.006, -14.4), Vector3(16.85, 0.012, 5.2), PHYSIO, Vector3.ZERO, "tile")
	Grey.mesh_box(self, Vector3(8.575, 0.006, -14.4), Vector3(16.85, 0.012, 5.2), LAB, Vector3.ZERO, "tile")
	# new outer walls of the 60 x 60 m building
	Grey.static_box(self, Vector3(0, 2.2, 30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(0, 2.2, -30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(-30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	Grey.static_box(self, Vector3(30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	# the old core walls are now inner walls, with doorways into the new wings
	Grey.static_box(self, Vector3(-10.65, 1.6, 15.15), Vector3(13.3, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(10.65, 1.6, 15.15), Vector3(13.3, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 1.6, -13.65), Vector3(0.3, 3.2, 7.3), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 1.6, 0.5), Vector3(0.3, 3.2, 13.0), PARTITION)
	Grey.static_box(self, Vector3(-17.15, 1.6, 13.65), Vector3(0.3, 3.2, 3.3), PARTITION)
	Grey.static_box(self, Vector3(17.15, 1.6, -13.65), Vector3(0.3, 3.2, 7.3), PARTITION)
	Grey.static_box(self, Vector3(17.15, 1.6, 2.5), Vector3(0.3, 3.2, 17.0), PARTITION)
	Grey.static_box(self, Vector3(17.15, 1.6, 14.65), Vector3(0.3, 3.2, 1.3), PARTITION)
	Grey.static_box(self, Vector3(-12.65, 1.6, -17.15), Vector3(9.3, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(-0.5, 1.6, -17.15), Vector3(7.0, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(12.15, 1.6, -17.15), Vector3(10.3, 3.2, 0.3), PARTITION)
	# partitions between the corridor and the two rooms, each with a 3 m doorway
	Grey.static_box(self, Vector3(-2.3, 1.6, -4.5), Vector3(0.3, 3.2, 5.0), PARTITION)
	Grey.static_box(self, Vector3(-2.3, 1.6, 2.5), Vector3(0.3, 3.2, 3.0), PARTITION)
	Grey.static_box(self, Vector3(2.3, 1.6, -4.5), Vector3(0.3, 3.2, 5.0), PARTITION)
	Grey.static_box(self, Vector3(2.3, 1.6, 2.5), Vector3(0.3, 3.2, 3.0), PARTITION)
	# a wall across the north of the garden with a doorway into each back room
	Grey.static_box(self, Vector3(-13.25, 1.6, -11.65), Vector3(7.5, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(0.0, 1.6, -11.65), Vector3(11.0, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(13.25, 1.6, -11.65), Vector3(7.5, 3.2, 0.3), PARTITION)
	# a partition between the physio room and the laboratory
	Grey.static_box(self, Vector3(0.0, 1.6, -14.4), Vector3(0.3, 3.2, 5.2), PARTITION)
	Grey.label(self, "ward", Vector3(-9.5, 3.4, -6.6), 36, Color(0.86, 0.98, 0.86))
	Grey.label(self, "pharmacy", Vector3(9.5, 3.4, -6.6), 36, Color(0.86, 0.96, 0.94))
	Grey.label(self, "healing garden", Vector3(0.0, 3.4, -9.2), 36, Color(0.86, 0.98, 0.8))
	Grey.label(self, "physio room", Vector3(-8.5, 3.3, -16.4), 30, Color(0.88, 0.96, 0.88))
	Grey.label(self, "laboratory", Vector3(8.5, 3.3, -16.4), 30, Color(0.9, 0.94, 1.0))
	Grey.label(self, "HOSPITAL", Vector3(0.0, 3.35, 29.9), 46, Color(0.84, 0.98, 0.84))
	Grey.label(self, "entrance hall", Vector3(-10.5, 3.2, 24.0), 32, Color(0.92, 0.96, 0.94))
	Grey.label(self, "therapy garden", Vector3(-23.5, 3.2, -5.0), 32, Color(0.86, 0.98, 0.8))
	Grey.label(self, "pharmacy store", Vector3(23.5, 3.2, -5.0), 32, Color(0.86, 0.96, 0.94))
	Grey.label(self, "north ward", Vector3(0.0, 3.3, -22.0), 32, Color(0.86, 0.98, 0.86))


func _build_lights() -> void:
	## Night lamps through the hospital, a little cooler over the laboratory and the
	## theatre rooms.
	var warm := Color(1.0, 0.88, 0.7)
	var cool := Color(0.86, 0.94, 1.0)
	for spot in [
		[Vector3(0.0, 3.4, 24.0), 1.3, warm], [Vector3(-16.0, 3.4, 24.0), 1.0, warm],
		[Vector3(16.0, 3.4, 24.0), 1.0, warm], [Vector3(0.0, 3.4, 9.0), 1.3, warm],
		[Vector3(-9.5, 3.4, -1.5), 1.5, warm], [Vector3(9.5, 3.4, -1.5), 1.5, warm],
		[Vector3(0.0, 3.4, -9.2), 1.3, warm], [Vector3(-8.5, 3.4, -14.4), 1.3, warm],
		[Vector3(8.5, 3.4, -14.4), 1.3, cool], [Vector3(-23.5, 3.4, 7.0), 1.2, warm],
		[Vector3(-23.5, 3.4, -10.0), 1.2, warm], [Vector3(23.5, 3.4, 7.0), 1.2, warm],
		[Vector3(23.5, 3.4, -10.0), 1.2, warm], [Vector3(0.0, 3.4, -23.5), 1.1, warm],
		[Vector3(-17.0, 3.4, -23.5), 1.0, warm], [Vector3(17.0, 3.4, -23.5), 1.0, warm],
	]:
		var at: Vector3 = spot[0]
		Night.room_lamp(self, at, spot[2], float(spot[1]), 15.0)


func _build_reception() -> void:
	## Reception desk with paper files and a mug, and waiting chairs along the east wall.
	Grey.static_box(self, Vector3(-6.5, 0.55, 9.0), Vector3(4.2, 1.1, 1.0), DESK)
	Grey.mesh_box(self, Vector3(-6.5, 1.13, 9.0), Vector3(4.34, 0.08, 1.14), WHITE)
	Grey.label(self, "reception", Vector3(-6.5, 2.0, 9.0), 28, Color(0.94, 0.98, 0.96))
	for x in [-7.8, -6.9, -6.0]:
		Destructible.make(self, Vector3(x, 1.21, 8.9), SpellSpec.PropMaterial.PAPER,
			Vector3(0.34, 0.08, 0.26), PAPER)
	Destructible.make(self, Vector3(-5.0, 1.31, 8.9), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.26, 0.28, 0.26), CERAMIC_COOL)
	for z in [5.6, 6.8, 8.0, 9.2, 10.4]:
		Grey.static_box(self, Vector3(16.2, 0.23, z), Vector3(0.7, 0.46, 0.7), SEAT)
		Grey.static_box(self, Vector3(16.55, 0.75, z), Vector3(0.1, 0.7, 0.7), SEAT)
	Grey.label(self, "waiting room", Vector3(12.6, 2.2, 8.0), 26, Color(0.92, 0.96, 0.94))


func _build_ward() -> void:
	## West half. Four beds, bedside cabinets (wood) with glass or ceramic on top,
	## IV stands and privacy curtains. Sick air hangs around two of the beds.
	var bed_z := [-5.2, -2.4, 0.4, 3.2]
	for z in bed_z:
		Grey.static_box(self, Vector3(-15.7, 0.28, z), Vector3(2.2, 0.5, 1.15), WHITE.darkened(0.08))
		Grey.mesh_box(self, Vector3(-15.65, 0.62, z), Vector3(2.0, 0.18, 1.0), WHITE)
		Grey.mesh_box(self, Vector3(-16.4, 0.77, z), Vector3(0.4, 0.12, 0.7), Color(0.92, 0.94, 0.98))
		Grey.mesh_box(self, Vector3(-15.3, 0.735, z), Vector3(1.2, 0.05, 0.98), CURTAIN)
		Grey.mesh_box(self, Vector3(-16.75, 0.78, z), Vector3(0.12, 1.0, 1.15), WHITE.darkened(0.04))
	var cab_z := [-3.8, -1.0, 1.8]
	for i in cab_z.size():
		Destructible.make(self, Vector3(-14.0, 0.32, cab_z[i]), SpellSpec.PropMaterial.WOOD,
			Vector3(0.5, 0.64, 0.5), WOOD_LIGHT.lerp(WOOD, float(i % 2)))
	Destructible.make(self, Vector3(-14.0, 0.8, cab_z[0]), SpellSpec.PropMaterial.GLASS,
		Vector3(0.18, 0.32, 0.18), GLASS)
	Destructible.make(self, Vector3(-14.0, 0.8, cab_z[1]), SpellSpec.PropMaterial.GLASS,
		Vector3(0.18, 0.32, 0.18), PILL)
	Destructible.make(self, Vector3(-14.0, 0.76, cab_z[2]), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.2, 0.24, 0.2), CERAMIC)
	for z in bed_z:
		Grey.mesh_cylinder(self, Vector3(-14.25, 0.03, z - 0.85), 0.16, 0.06, METAL)
		Grey.mesh_cylinder(self, Vector3(-14.25, 1.0, z - 0.85), 0.025, 1.9, METAL.lightened(0.1))
		Grey.mesh_box(self, Vector3(-14.25, 1.65, z - 0.85), Vector3(0.14, 0.26, 0.08), PILL)
	for z in [-3.8, -1.0]:
		Grey.mesh_box(self, Vector3(-13.1, 1.35, z), Vector3(0.06, 2.0, 1.6), CURTAIN)
		Grey.mesh_cylinder(self, Vector3(-13.1, 2.37, z), 0.025, 1.8, METAL, Vector3(PI * 0.5, 0, 0))
	Miasma.make(self, Vector3(-11.6, 0.0, -3.8), 1.8)
	Miasma.make(self, Vector3(-10.8, 0.0, 1.2), 1.8)


func _build_pharmacy() -> void:
	## East half. A longer counter and a small table hold glass bottles and ceramic jars.
	## Wooden crates, paper boxes, shelves and a third cloud of sick air fill the room.
	Grey.static_box(self, Vector3(12.0, 0.55, -1.5), Vector3(1.4, 1.1, 6.0), DESK)
	Grey.mesh_box(self, Vector3(12.0, 1.13, -1.5), Vector3(1.54, 0.08, 6.14), WHITE)
	var goods := [
		[Vector3(0.28, 0.52, 0.28), GLASS, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.42, 0.36), CERAMIC, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.26, 0.4, 0.26), GLASS.lightened(0.1), SpellSpec.PropMaterial.GLASS],
		[Vector3(0.34, 0.4, 0.34), CERAMIC_COOL, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.28, 0.56, 0.28), PILL, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.44, 0.36), CREAM, SpellSpec.PropMaterial.CERAMIC],
	]
	for i in goods.size():
		var g_size: Vector3 = goods[i][0]
		var g_colour: Color = goods[i][1]
		var g_material: int = goods[i][2]
		Destructible.make(self, Vector3(12.0, 1.17 + g_size.y * 0.5, -3.6 + float(i) * 0.9),
			g_material, g_size, g_colour)
	Grey.static_box(self, Vector3(15.4, 0.45, 2.6), Vector3(1.6, 0.9, 1.8), DESK)
	Grey.mesh_box(self, Vector3(15.4, 0.93, 2.6), Vector3(1.74, 0.08, 1.94), WHITE)
	Destructible.make(self, Vector3(15.4, 1.22, 2.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.28, 0.5, 0.28), GLASS)
	Destructible.make(self, Vector3(15.4, 1.17, 2.6), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.4, 0.34), CERAMIC)
	Destructible.make(self, Vector3(15.4, 1.15, 3.2), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.36, 0.24), PILL)
	# shelves of stock against the east wall
	Grey.static_box(self, Vector3(16.6, 1.1, -1.5), Vector3(0.7, 2.2, 5.0), WOOD.darkened(0.1))
	for sy in [0.6, 1.2, 1.8]:
		Grey.mesh_box(self, Vector3(16.2, sy, -1.5), Vector3(0.12, 0.06, 4.8), WOOD_LIGHT)
		for k in 4:
			var stock_colour: Color = [GLASS, CERAMIC_COOL, PILL, CREAM][(k + int(sy * 10.0)) % 4]
			Grey.mesh_box(self, Vector3(16.12, sy + 0.19, -3.3 + float(k) * 1.2),
				Vector3(0.16, 0.3, 0.26), stock_colour)
	Destructible.make(self, Vector3(4.0, 0.35, -5.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(4.8, 0.35, -5.9), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(10.8, 0.35, -5.6), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(3.8, 0.3, -3.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(4.5, 0.3, -3.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Miasma.make(self, Vector3(10.0, 0.0, -1.5), 1.8)
	Grey.label(self, "medicine", Vector3(12.0, 2.2, -0.2), 26, Color(0.92, 0.98, 0.96))


func _build_garden() -> void:
	## Middle strip. Stone benches, planters, a statue and a birdbath: Green softens stone.
	Destructible.make(self, Vector3(-8.0, 0.28, -10.4), SpellSpec.PropMaterial.STONE,
		Vector3(2.2, 0.55, 0.65), STONE)
	Destructible.make(self, Vector3(8.0, 0.28, -10.4), SpellSpec.PropMaterial.STONE,
		Vector3(2.2, 0.55, 0.65), STONE)
	Destructible.make(self, Vector3(-11.0, 0.4, -10.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(11.0, 0.4, -10.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(0.0, 0.72, -10.4), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 1.44, 0.7), STONE_LIGHT)
	Destructible.make(self, Vector3(3.6, 0.6, -9.4), SpellSpec.PropMaterial.STONE,
		Vector3(0.5, 1.2, 0.5), STONE)
	Destructible.make(self, Vector3(-2.8, 0.28, -8.4), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.55, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(2.8, 0.28, -8.4), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.55, 0.9), STONE_LIGHT)
	for at in [
		Vector3(-15.8, 0.35, -11.0), Vector3(-4.0, 0.32, -11.0), Vector3(4.0, 0.32, -11.0),
		Vector3(15.8, 0.35, -11.0), Vector3(-10.4, 0.28, -7.8), Vector3(10.4, 0.28, -7.8),
		Vector3(-15.8, 0.32, -7.8), Vector3(15.8, 0.32, -7.8),
	]:
		Grey.mesh_sphere(self, at, 0.45, LEAF)


func _build_physio() -> void:
	## North-west room. A table of glass and ceramic, stone therapy blocks and wooden
	## crates, with a doorway from the garden.
	Grey.static_box(self, Vector3(-14.2, 0.42, -12.5), Vector3(2.2, 0.84, 0.9), DESK)
	Grey.mesh_box(self, Vector3(-14.2, 0.87, -12.5), Vector3(2.34, 0.06, 1.04), WHITE)
	Destructible.make(self, Vector3(-14.8, 1.06, -12.5), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.32, 0.24), GLASS)
	Destructible.make(self, Vector3(-14.2, 1.05, -12.5), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), CERAMIC)
	Destructible.make(self, Vector3(-13.6, 1.09, -12.5), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.38, 0.24), PILL)
	Destructible.make(self, Vector3(-12.6, 0.35, -13.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 0.7, 0.7), STONE)
	Destructible.make(self, Vector3(-11.9, 0.35, -13.3), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 0.7, 0.7), STONE_LIGHT)
	Destructible.make(self, Vector3(-12.8, 0.35, -16.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-12.1, 0.35, -16.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)


func _build_lab() -> void:
	## North-east room. A long counter and a table of glass and ceramic, wooden crates
	## and paper boxes. A fourth cloud of sick air hangs in the room.
	Grey.static_box(self, Vector3(12.5, 0.55, -16.4), Vector3(5.0, 1.1, 0.9), DESK)
	Grey.mesh_box(self, Vector3(12.5, 1.13, -16.4), Vector3(5.14, 0.08, 1.04), WHITE)
	var goods := [
		[Vector3(0.28, 0.52, 0.28), GLASS, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.42, 0.36), CERAMIC, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.26, 0.48, 0.26), GLASS.lightened(0.1), SpellSpec.PropMaterial.GLASS],
		[Vector3(0.34, 0.4, 0.34), CERAMIC_COOL, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.28, 0.56, 0.28), PILL, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.44, 0.36), CREAM, SpellSpec.PropMaterial.CERAMIC],
	]
	for i in goods.size():
		var g_size: Vector3 = goods[i][0]
		var g_colour: Color = goods[i][1]
		var g_material: int = goods[i][2]
		Destructible.make(self, Vector3(10.6 + float(i) * 0.84, 1.17 + g_size.y * 0.5, -16.4),
			g_material, g_size, g_colour)
	Grey.static_box(self, Vector3(12.5, 0.42, -13.4), Vector3(2.6, 0.84, 1.0), DESK)
	Grey.mesh_box(self, Vector3(12.5, 0.87, -13.4), Vector3(2.74, 0.06, 1.14), WHITE)
	Destructible.make(self, Vector3(11.8, 1.04, -13.4), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.28, 0.22), GLASS)
	Destructible.make(self, Vector3(12.4, 0.95, -13.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.4, 0.1, 0.3), PAPER)
	Destructible.make(self, Vector3(13.0, 1.08, -13.4), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.36, 0.22), PILL)
	Destructible.make(self, Vector3(16.3, 0.35, -16.4), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(15.6, 0.35, -16.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(13.9, 0.3, -15.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(14.5, 0.3, -15.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Miasma.make(self, Vector3(8.8, 0.0, -15.4), 1.6)


func _build_entrance_hall() -> void:
	## South wing. A large entrance hall with an information desk, waiting seats,
	## stone benches and planters, and a table of glass and ceramic on each side.
	Grey.static_box(self, Vector3(-12.0, 0.55, 21.0), Vector3(5.0, 1.1, 1.2), DESK)
	Grey.mesh_box(self, Vector3(-12.0, 1.13, 21.0), Vector3(5.14, 0.08, 1.34), WHITE)
	Grey.label(self, "information", Vector3(-12.0, 2.0, 21.0), 28, Color(0.94, 0.98, 0.96))
	for x in [-13.6, -12.6, -11.6]:
		Destructible.make(self, Vector3(x, 1.21, 20.9), SpellSpec.PropMaterial.PAPER,
			Vector3(0.34, 0.08, 0.26), PAPER)
	Destructible.make(self, Vector3(-10.4, 1.31, 20.9), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.26, 0.28, 0.26), CERAMIC_COOL)
	for z in [17.6, 19.4, 21.2, 23.0]:
		Grey.static_box(self, Vector3(-28.6, 0.23, z), Vector3(0.7, 0.46, 1.6), SEAT)
		Grey.static_box(self, Vector3(-28.95, 0.75, z), Vector3(0.1, 0.7, 1.6), SEAT)
		Grey.static_box(self, Vector3(28.6, 0.23, z), Vector3(0.7, 0.46, 1.6), SEAT)
		Grey.static_box(self, Vector3(28.95, 0.75, z), Vector3(0.1, 0.7, 1.6), SEAT)
	Destructible.make(self, Vector3(-22.0, 0.28, 16.2), SpellSpec.PropMaterial.STONE,
		Vector3(2.2, 0.55, 0.65), STONE)
	Destructible.make(self, Vector3(-22.0, 0.4, 18.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Grey.static_box(self, Vector3(16.0, 0.42, 18.0), Vector3(2.2, 0.84, 0.9), DESK)
	Grey.mesh_box(self, Vector3(16.0, 0.87, 18.0), Vector3(2.34, 0.06, 1.04), WHITE)
	Destructible.make(self, Vector3(15.3, 1.06, 18.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.32, 0.24), GLASS)
	Destructible.make(self, Vector3(16.0, 1.05, 18.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), CERAMIC)
	Destructible.make(self, Vector3(16.7, 1.09, 18.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.38, 0.24), PILL)
	Destructible.make(self, Vector3(22.0, 0.28, 22.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.65, 0.55, 2.2), STONE)
	Destructible.make(self, Vector3(22.0, 0.4, 26.5), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(26.5, 0.35, 24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(26.5, 1.05, 24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(25.8, 0.3, 24.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(25.0, 0.3, 25.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)


func _build_therapy_garden() -> void:
	## West wing. A therapy garden with stone benches, planters and statues, glass
	## lanterns, a few crates and one more cloud of sick air.
	Destructible.make(self, Vector3(-25.5, 0.28, 10.0), SpellSpec.PropMaterial.STONE,
		Vector3(2.2, 0.55, 0.65), STONE)
	Destructible.make(self, Vector3(-25.0, 0.72, 0.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 1.44, 0.7), STONE_LIGHT)
	Destructible.make(self, Vector3(-25.0, 0.28, -8.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.65, 0.55, 2.2), STONE)
	Destructible.make(self, Vector3(-25.5, 0.4, 4.5), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(-25.5, 0.4, -4.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(-25.5, 0.4, 13.0), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(-28.0, 0.4, 12.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.34, 0.8, 0.34), GLASS)
	Destructible.make(self, Vector3(-28.0, 0.4, -2.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.34, 0.8, 0.34), PILL)
	Destructible.make(self, Vector3(-28.0, 0.4, -14.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.34, 0.8, 0.34), GLASS)
	Destructible.make(self, Vector3(-28.0, 0.35, 6.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-28.0, 1.05, 6.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	for at in [
		Vector3(-29.0, 0.35, 14.0), Vector3(-29.0, 0.35, 2.0), Vector3(-29.0, 0.35, -8.0),
		Vector3(-19.5, 0.32, 14.0), Vector3(-19.5, 0.32, 6.0),
	]:
		Grey.mesh_sphere(self, at, 0.45, LEAF)
	Miasma.make(self, Vector3(-23.0, 0.0, -13.5), 1.8)


func _build_pharmacy_store() -> void:
	## East wing. A pharmacy store and staff room: wooden shelves of stock along the
	## east wall, a long counter and a small table with glass and ceramic goods, and
	## wooden crates and paper boxes in the corner.
	Grey.static_box(self, Vector3(22.5, 0.55, 5.0), Vector3(1.4, 1.1, 5.0), DESK)
	Grey.mesh_box(self, Vector3(22.5, 1.13, 5.0), Vector3(1.54, 0.08, 5.14), WHITE)
	Grey.label(self, "pharmacy store", Vector3(22.5, 2.2, 5.0), 26, Color(0.92, 0.98, 0.96))
	var goods := [
		[Vector3(0.28, 0.52, 0.28), GLASS, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.42, 0.36), CERAMIC, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.26, 0.4, 0.26), GLASS.lightened(0.1), SpellSpec.PropMaterial.GLASS],
		[Vector3(0.34, 0.4, 0.34), CERAMIC_COOL, SpellSpec.PropMaterial.CERAMIC],
		[Vector3(0.28, 0.56, 0.28), PILL, SpellSpec.PropMaterial.GLASS],
		[Vector3(0.36, 0.44, 0.36), CREAM, SpellSpec.PropMaterial.CERAMIC],
	]
	for i in goods.size():
		var g_size: Vector3 = goods[i][0]
		var g_colour: Color = goods[i][1]
		var g_material: int = goods[i][2]
		Destructible.make(self, Vector3(22.5, 1.17 + g_size.y * 0.5, 2.7 + float(i) * 0.85),
			g_material, g_size, g_colour)
	Grey.static_box(self, Vector3(26.0, 0.42, 12.5), Vector3(1.6, 0.84, 0.9), DESK)
	Grey.mesh_box(self, Vector3(26.0, 0.87, 12.5), Vector3(1.74, 0.06, 1.04), WHITE)
	Destructible.make(self, Vector3(25.5, 1.03, 12.5), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.3, 0.22), GLASS)
	Destructible.make(self, Vector3(26.0, 1.05, 12.5), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), CERAMIC)
	Destructible.make(self, Vector3(26.5, 1.07, 12.5), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), PILL)
	for sz in [7.0, -1.0, -12.5]:
		Grey.static_box(self, Vector3(29.6, 1.1, sz), Vector3(0.7, 2.2, 5.0), WOOD.darkened(0.1))
		for sy in [0.6, 1.2, 1.8]:
			Grey.mesh_box(self, Vector3(29.2, sy, sz), Vector3(0.12, 0.06, 4.8), WOOD_LIGHT)
			for k in 4:
				var stock_colour: Color = [GLASS, CERAMIC_COOL, PILL, CREAM][(k + int(sy * 10.0)) % 4]
				Grey.mesh_box(self, Vector3(29.12, sy + 0.19, sz - 1.8 + float(k) * 1.2),
					Vector3(0.16, 0.3, 0.26), stock_colour)
	Grey.static_box(self, Vector3(26.0, 0.23, -6.0), Vector3(0.7, 0.46, 1.8), SEAT)
	Grey.static_box(self, Vector3(26.35, 0.75, -6.0), Vector3(0.1, 0.7, 1.8), SEAT)
	Destructible.make(self, Vector3(24.0, 0.35, -14.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(24.7, 0.35, -14.1), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(24.0, 1.05, -14.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(27.5, 0.3, -15.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(28.1, 0.3, -15.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(20.2, 0.3, 4.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(20.8, 0.3, 5.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)


func _build_north_ward() -> void:
	## North wing. A wide ward and atrium with beds along the north wall and stone
	## seats, statues, supply tables and crates to the sides. The middle stays open
	## for a later boss fight.
	for x in [-24.0, -20.0, 20.0, 24.0]:
		Grey.static_box(self, Vector3(x, 0.28, -28.6), Vector3(2.2, 0.5, 1.15), WHITE.darkened(0.08))
		Grey.mesh_box(self, Vector3(x, 0.62, -28.6), Vector3(2.0, 0.18, 1.0), WHITE)
		Grey.mesh_box(self, Vector3(x - 0.55, 0.735, -28.6), Vector3(1.2, 0.05, 0.98), CURTAIN)
		Grey.mesh_box(self, Vector3(x, 0.78, -29.08), Vector3(2.2, 1.0, 0.1), WHITE.darkened(0.04))
	Destructible.make(self, Vector3(-14.0, 0.28, -28.8), SpellSpec.PropMaterial.STONE,
		Vector3(2.2, 0.55, 0.65), STONE)
	Destructible.make(self, Vector3(14.5, 0.4, -28.7), SpellSpec.PropMaterial.STONE,
		Vector3(0.9, 0.8, 0.9), STONE_LIGHT)
	Destructible.make(self, Vector3(-28.5, 0.72, -23.5), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 1.44, 0.7), STONE_LIGHT)
	Destructible.make(self, Vector3(28.5, 0.72, -23.5), SpellSpec.PropMaterial.STONE,
		Vector3(0.7, 1.44, 0.7), STONE_LIGHT)
	Grey.static_box(self, Vector3(-24.0, 0.42, -21.0), Vector3(2.2, 0.84, 0.9), DESK)
	Grey.mesh_box(self, Vector3(-24.0, 0.87, -21.0), Vector3(2.34, 0.06, 1.04), WHITE)
	Destructible.make(self, Vector3(-24.7, 1.06, -21.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.32, 0.24), GLASS)
	Destructible.make(self, Vector3(-24.0, 1.05, -21.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), CERAMIC)
	Destructible.make(self, Vector3(-23.3, 1.09, -21.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.38, 0.24), PILL)
	Grey.static_box(self, Vector3(24.0, 0.42, -21.0), Vector3(2.2, 0.84, 0.9), DESK)
	Grey.mesh_box(self, Vector3(24.0, 0.87, -21.0), Vector3(2.34, 0.06, 1.04), WHITE)
	Destructible.make(self, Vector3(23.3, 1.06, -21.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.32, 0.24), GLASS)
	Destructible.make(self, Vector3(24.0, 1.05, -21.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), CERAMIC)
	Destructible.make(self, Vector3(24.7, 1.09, -21.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.24, 0.38, 0.24), PILL)
	Destructible.make(self, Vector3(-24.5, 0.35, -24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-24.5, 1.05, -24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(24.5, 0.35, -24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(24.5, 1.05, -24.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(-18.0, 0.3, -28.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-17.3, 0.3, -28.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(17.3, 0.3, -28.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(18.0, 0.3, -28.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)


func _build_boss_arena() -> void:
	## The Quarantine Matron's arena in the north ward. The middle stays open for the
	## fight; she lays her own sick clouds on the floor.
	pass


func _build_extra_props() -> void:
	## Random clutter in the back rooms and new wings. Count and spots come from the
	## room seed, so each run lays the level out a little differently.
	var count := SeedRNG.randi_range(SCATTER_MIN, SCATTER_MAX)
	extra_props = LevelLoot.scatter(self, SCATTER_ZONES, count, _make_extra_prop)


func _make_extra_prop(at: Vector3, _index: int) -> void:
	var choices := [
		[SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD_LIGHT],
		[SpellSpec.PropMaterial.PAPER, Vector3(0.6, 0.55, 0.5), PAPER],
		[SpellSpec.PropMaterial.CERAMIC, Vector3(0.34, 0.48, 0.34), CERAMIC_COOL],
		[SpellSpec.PropMaterial.GLASS, Vector3(0.26, 0.46, 0.26), GLASS],
		[SpellSpec.PropMaterial.STONE, Vector3(0.6, 0.6, 0.6), STONE_LIGHT],
	]
	var pick: Array = SeedRNG.pick(choices)
	var prop_size: Vector3 = pick[1]
	Destructible.make(self, Vector3(at.x, prop_size.y * 0.5, at.z), pick[0],
		prop_size, pick[2])


func _build_loot() -> void:
	## Jars of green glitter, so the lesson can be practised, and one of Silver while she
	## needs Silver.
	GlitterCache.make(self, Vector3(-5.0, 0.12, 11.2), SpellSpec.Glitter.GREEN, 8)
	GlitterCache.make(self, Vector3(5.0, 0.12, 11.2), SpellSpec.Glitter.GREEN, 8)
	GlitterCache.make(self, Vector3(10.0, 0.12, 6.8), SpellSpec.Glitter.GREEN, 8)
	if GlitterPouch.needs_silver():
		GlitterCache.make(self, Vector3(0.0, 0.12, 8.4), SpellSpec.Glitter.SILVER, 6)


func _build_goblins() -> void:
	## A few goblins: three start in sick air, one waits by the garden, and two are in
	## the back rooms.
	var spots := [
		Vector3(-11.6, 0.1, -3.8), Vector3(-10.8, 0.1, 1.2),
		Vector3(10.0, 0.1, -1.5), Vector3(1.6, 0.1, -6.4),
		Vector3(8.8, 0.1, -15.4), Vector3(-6.0, 0.1, -14.6),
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
	GameState.toast.emit("The hospital is quiet.")


func _in_boss_arena(point: Vector3) -> bool:
	return point.x >= QuarantineMatron.ARENA_MIN_X and point.x <= QuarantineMatron.ARENA_MAX_X \
		and point.z >= QuarantineMatron.ARENA_MIN_Z and point.z <= QuarantineMatron.ARENA_MAX_Z


func _spawn_boss() -> void:
	## The Quarantine Matron waits in the north ward. She wakes when she walks in.
	if _boss_spawned:
		return
	_boss_spawned = true
	boss = QuarantineMatron.new()
	add_child(boss)
	boss.global_position = BOSS_SPOT
	boss.home = BOSS_SPOT
	boss.defeated.connect(_on_boss_defeated)
	GameState.toast.emit("The Quarantine Matron wheels out! Green does half to her. Red hurts her double, and Yellow and Blue hurt her full, and Red burns her sick clouds away.")


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead and not boss.is_queued_for_deletion()


func _on_boss_defeated() -> void:
	if _boss_defeated:
		return
	_boss_defeated = true
	DestructionManager.fanfare()
	GameState.toast.emit("The Quarantine Matron is beaten! The north ward is quiet.")
	# A prize in the middle of the ward: one heart container, one shield sticker and two jars of Green.
	HeartContainer.make(self, Vector3(BOSS_SPOT.x, 0.32, BOSS_SPOT.z), 2)
	ShieldSticker.make(self, Vector3(BOSS_SPOT.x + 1.3, 0.32, BOSS_SPOT.z))
	GlitterCache.make(self, Vector3(BOSS_SPOT.x - 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.GREEN, 10)
	GlitterCache.make(self, Vector3(BOSS_SPOT.x + 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.GREEN, 10)


func _build_door() -> void:
	Grey.mesh_box(self, Vector3(0.0, 1.05, 29.83), Vector3(1.8, 2.1, 0.12), WOOD)
	Grey.mesh_box(self, Vector3(0.0, 1.7, 29.76), Vector3(0.7, 0.3, 0.05), GLASS)
	Grey.mesh_sphere(self, Vector3(-0.65, 1.0, 29.72), 0.05, Color(0.85, 0.72, 0.35))
	Grey.label(self, "suburbia", Vector3(0.0, 2.55, 29.6), 30, Color(1.0, 0.94, 0.8))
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
