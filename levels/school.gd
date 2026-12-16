class_name School extends Node3D
## The school: a big town level that Red opens. It teaches Red with wood and paper.
## Paper breaks at once, and both paper and wood catch fire. Fire spreads to nearby
## paper and wood, so a row of desks and books can burn down together. Metal, stone,
## glass and ceramic do not burn. The 60 x 60 m school has a nine-desk classroom, a
## three-table art room, a library and a science and music room, with an assembly
## hall at the south, a sports hall to the west, a canteen to the east and a big hall
## across the north. Random clutter is scattered in the back rooms and the new wings,
## so each run lays them out a little differently. It holds a few goblins, classroom
## and art props, jars of red glitter, and the door leads back to suburbia.
##
## The north hall is the arena of the fourth boss, the Paper Headmaster: a giant
## goblin teacher in armour made of books, posters and wooden desks. She hides behind
## stacks of books and desks. The witch lights a paper trail with Red, and the fire
## spreads to the boss's armour; a burning boss keeps taking damage and runs across
## the hall while the witch keeps the fire on her. She throws paper planes and rolls
## a globe across the floor. Metal cabinets, glass cases and stone busts never burn
## and break the line of fire, so each stage needs a new trail. Each stage burns off
## a layer: first paper, then wood, then her desk throne.

const SIZE := Vector2(60.0, 60.0)
const ENTRY := Vector3(0.0, 0.2, 27.8)
const ENTRY_LOOK := Vector3(0.0, 1.4, -7.0)
const LEVEL_ID := "school"
const GOBLIN_COUNT := 6
## The north hall is the Paper Headmaster's arena. She wakes when she steps in.
const BOSS_SPOT := Vector3(-15.0, 0.1, -27.0)
## The arena has three stage stations and three trails, and ten non-burning blockers:
## two columns of two metal cabinets, a glass case and a stone bust, plus two corners.
const ARENA_COVER_GROUPS := 3
const ARENA_TRAILS := 3
const ARENA_BLOCKERS := 10
const WOOD_PROPS := 32
const PAPER_PROPS := 26
const CERAMIC_PROPS := 6
const GLASS_PROPS := 5
const METAL_PROPS := 4
## How many random extra props the back rooms get, at least and at most.
const SCATTER_MIN := 5
const SCATTER_MAX := 8
## Clear floor areas where the random sticker finds and the potion bottle may lie.
const LOOT_ZONES := [
	Rect2(-13.0, 8.2, 3.2, 1.4),    # entry hall west
	Rect2(-8.5, 8.2, 3.4, 1.4),     # entry hall middle-west
	Rect2(5.8, 8.2, 3.4, 1.4),      # entry hall middle-east
	Rect2(9.8, 8.2, 3.2, 1.4),      # entry hall east
	Rect2(-14.6, -5.9, 4.8, 1.3),   # classroom north aisle
	Rect2(-14.6, 2.5, 4.8, 1.3),    # classroom south aisle
	Rect2(-8.3, 2.5, 2.6, 1.3),     # classroom by the teacher's desk
	Rect2(3.2, 2.6, 4.0, 1.3),      # art room south of the tables
	Rect2(9.5, 2.4, 4.0, 1.4),      # art room south-east
	Rect2(3.4, -5.9, 3.8, 1.2),     # art room north of the tables
	Rect2(10.6, -5.6, 2.8, 1.4),    # art room north-east
	Rect2(-9.5, -8.6, 3.0, 1.6),    # library west
	Rect2(-4.2, -9.6, 2.2, 1.6),    # library west of the reading table
	Rect2(2.0, -9.6, 2.2, 1.6),     # library east of the reading table
	Rect2(6.5, -8.6, 3.0, 1.6),     # library east
	Rect2(-8.2, -14.6, 3.0, 2.0),   # science room
	Rect2(5.6, -14.6, 2.8, 1.8),    # music room south
	Rect2(10.5, -13.8, 2.0, 1.6),   # music room east
	Rect2(-10.0, 20.5, 4.0, 2.0),   # assembly hall west
	Rect2(6.0, 20.5, 4.0, 2.0),     # assembly hall east
	Rect2(-2.0, 25.0, 4.0, 2.0),    # assembly hall by the door
	Rect2(-24.0, -7.5, 4.0, 2.0),   # sports hall middle
	Rect2(-28.0, -8.0, 3.0, 2.0),   # sports hall west side
	Rect2(20.0, -7.5, 4.0, 2.0),    # canteen middle
	Rect2(22.0, 5.0, 4.0, 1.8),     # canteen south aisle
	Rect2(-21.5, -22.4, 3.0, 1.2),  # north hall west lane
	Rect2(18.5, -22.4, 3.0, 1.2),   # north hall east lane
]
## Clear floor in the two back rooms where random extra props may stand.
const SCATTER_ZONES := [
	Rect2(-8.5, -19.4, 4.5, 1.5),   # science room, north side
	Rect2(-15.2, -14.8, 2.4, 1.8),  # science room, west side
	Rect2(1.4, -19.4, 4.0, 1.5),    # music room, north side
	Rect2(12.8, -14.8, 2.4, 1.8),   # music room, east side
	Rect2(-28.0, 14.0, 2.2, 4.0),   # assembly hall, west side
	Rect2(25.2, 14.0, 2.2, 4.0),    # assembly hall, east side
	Rect2(-28.0, -7.8, 2.2, 2.2),   # sports hall, west side
	Rect2(18.5, -17.0, 2.0, 2.2),   # canteen, north-west
	Rect2(-28.0, -27.0, 2.0, 3.0),  # north hall, west side
	Rect2(24.5, -27.0, 2.0, 2.5),   # north hall, east side
]

const FLOOR := Color(0.72, 0.66, 0.56)
const CLASSROOM := Color(0.75, 0.69, 0.57)
const ART := Color(0.7, 0.72, 0.66)
const SCIENCE := Color(0.68, 0.74, 0.68)
const MUSIC := Color(0.76, 0.68, 0.62)
const LIBRARY := Color(0.6, 0.5, 0.4)
const HALL := Color(0.76, 0.7, 0.58)
const GYM := Color(0.69, 0.72, 0.66)
const CANTEEN := Color(0.77, 0.7, 0.64)
const NORTH_HALL := Color(0.66, 0.62, 0.54)
const WALL := Color(0.82, 0.78, 0.68)
const PARTITION := Color(0.68, 0.62, 0.5)
const WOOD := Color(0.56, 0.42, 0.28)
const WOOD_LIGHT := Color(0.7, 0.56, 0.38)
const WOOD_DARK := Color(0.44, 0.32, 0.22)
const PAPER := Color(0.92, 0.89, 0.8)
const BOOK_COLOURS := [
	Color(0.7, 0.32, 0.28), Color(0.3, 0.48, 0.62),
	Color(0.4, 0.58, 0.36), Color(0.78, 0.62, 0.32),
]
const CERAMIC := Color(0.86, 0.58, 0.46)
const CERAMIC_COOL := Color(0.6, 0.7, 0.8)
const GLASS := Color(0.64, 0.86, 0.9)
const METAL := Color(0.52, 0.58, 0.62)
const LOCKER := Color(0.5, 0.62, 0.66)
const CHALKBOARD := Color(0.16, 0.24, 0.2)
const STONE := Color(0.58, 0.6, 0.6)
const STONE_LIGHT := Color(0.7, 0.72, 0.7)

var player: Girl
var loot := {}
var extra_props: Array[Vector3] = []
var _goblins: Array[Goblin] = []
var boss: PaperHeadmaster
var _boss_spawned := false
var _boss_defeated := false
## The Paper Headmaster's arena: the cover stacks for each stage, the trails that lead
## to them, and the metal, glass and stone blockers that never burn.
var stage_covers: Array = []
var stage_trails: Array = []
var arena_blockers: Array[Destructible] = []
var _cleared := false


func build(p_player: Girl) -> void:
	player = p_player
	_build_shell()
	_build_hall()
	_build_classroom()
	_build_art_room()
	_build_library()
	_build_science_room()
	_build_music_room()
	_build_assembly_hall()
	_build_sports_hall()
	_build_canteen()
	_build_north_hall()
	_build_extra_props()
	_build_loot()
	loot = LevelLoot.fill(self, LOOT_ZONES)
	_build_goblins()
	_build_door()


func entry_look() -> Vector3:
	## She steps in from suburbia and looks down the hall toward the library.
	return ENTRY_LOOK


func _build_shell() -> void:
	## One bigger school with an open top: classroom on the west, art room on the
	## east, the library across the middle, the entry hall at the south and a science
	## room and music room across the north end.
	Grey.static_box(self, Vector3(0, -0.25, 0), Vector3(60.0, 0.5, 60.0), FLOOR)
	Grey.mesh_box(self, Vector3(-9.075, 0.006, -1.0), Vector3(13.85, 0.012, 10.0), CLASSROOM)
	Grey.mesh_box(self, Vector3(9.075, 0.006, -1.0), Vector3(13.85, 0.012, 10.0), ART)
	Grey.mesh_box(self, Vector3(0, 0.008, -8.75), Vector3(31.8, 0.016, 5.5), LIBRARY)
	Grey.mesh_box(self, Vector3(-8.075, 0.006, -15.9), Vector3(15.85, 0.012, 8.2), SCIENCE)
	Grey.mesh_box(self, Vector3(8.075, 0.006, -15.9), Vector3(15.85, 0.012, 8.2), MUSIC)
	# The new wings round the old school, each with its own floor colour.
	Grey.mesh_box(self, Vector3(0, 0.006, 21.0), Vector3(59.6, 0.012, 17.6), HALL)
	Grey.mesh_box(self, Vector3(-23.0, 0.006, -4.0), Vector3(13.6, 0.012, 31.6), GYM)
	Grey.mesh_box(self, Vector3(23.0, 0.006, -4.0), Vector3(13.6, 0.012, 31.6), CANTEEN)
	Grey.mesh_box(self, Vector3(0, 0.006, -25.0), Vector3(59.6, 0.012, 9.6), NORTH_HALL)
	# Outer walls of the 60 x 60 m school.
	Grey.static_box(self, Vector3(0, 2.2, 30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(0, 2.2, -30.15), Vector3(60.6, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(-30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	Grey.static_box(self, Vector3(30.15, 2.2, 0), Vector3(0.3, 4.4, 60.6), WALL)
	# Old outer walls become inner walls, each cut with doorways into the new wings.
	# South wall: an opening x -4..4 into the assembly hall.
	Grey.static_box(self, Vector3(-10.15, 2.2, 12.15), Vector3(12.3, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(10.15, 2.2, 12.15), Vector3(12.3, 4.4, 0.3), WALL)
	# North wall: openings x -10..-6 and x 6..10 into the north hall.
	Grey.static_box(self, Vector3(-13.15, 2.2, -20.15), Vector3(6.3, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(0, 2.2, -20.15), Vector3(12.0, 4.4, 0.3), WALL)
	Grey.static_box(self, Vector3(13.15, 2.2, -20.15), Vector3(6.3, 4.4, 0.3), WALL)
	# West wall: openings z 6..10 and z -9..-5 into the sports hall.
	Grey.static_box(self, Vector3(-16.15, 2.2, -14.65), Vector3(0.3, 4.4, 11.3), WALL)
	Grey.static_box(self, Vector3(-16.15, 2.2, 0.5), Vector3(0.3, 4.4, 11.0), WALL)
	Grey.static_box(self, Vector3(-16.15, 2.2, 11.15), Vector3(0.3, 4.4, 2.3), WALL)
	# East wall: openings z 8.8..11.3 and z -9..-5 into the canteen.
	Grey.static_box(self, Vector3(16.15, 2.2, -14.65), Vector3(0.3, 4.4, 11.3), WALL)
	Grey.static_box(self, Vector3(16.15, 2.2, 1.9), Vector3(0.3, 4.4, 13.8), WALL)
	Grey.static_box(self, Vector3(16.15, 2.2, 11.8), Vector3(0.3, 4.4, 1.0), WALL)
	# corridor walls, each with a 3 m doorway into its room
	Grey.static_box(self, Vector3(-2.3, 1.6, -3.5), Vector3(0.3, 3.2, 5.0), PARTITION)
	Grey.static_box(self, Vector3(-2.3, 1.6, 3.0), Vector3(0.3, 3.2, 2.0), PARTITION)
	Grey.static_box(self, Vector3(2.3, 1.6, -3.5), Vector3(0.3, 3.2, 5.0), PARTITION)
	Grey.static_box(self, Vector3(2.3, 1.6, 3.0), Vector3(0.3, 3.2, 2.0), PARTITION)
	# a wall across the north of the library with a doorway into each back room
	Grey.static_box(self, Vector3(-12.75, 1.6, -11.65), Vector3(6.5, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(0.0, 1.6, -11.65), Vector3(11.0, 3.2, 0.3), PARTITION)
	Grey.static_box(self, Vector3(12.75, 1.6, -11.65), Vector3(6.5, 3.2, 0.3), PARTITION)
	# a partition between the science room and the music room
	Grey.static_box(self, Vector3(0.0, 1.6, -15.9), Vector3(0.3, 3.2, 8.2), PARTITION)
	Grey.label(self, "SCHOOL", Vector3(0.0, 3.45, 29.6), 44, Color(1.0, 0.94, 0.82))
	Grey.label(self, "classroom", Vector3(-9.0, 3.3, -5.2), 34, Color(1.0, 0.95, 0.84))
	Grey.label(self, "art room", Vector3(9.0, 3.3, -5.2), 34, Color(1.0, 0.95, 0.84))
	Grey.label(self, "library", Vector3(0.0, 3.3, -10.6), 34, Color(1.0, 0.95, 0.84))
	Grey.label(self, "science room", Vector3(-8.0, 3.4, -19.2), 30, Color(0.92, 1.0, 0.92))
	Grey.label(self, "music room", Vector3(8.0, 3.4, -19.2), 30, Color(1.0, 0.9, 0.84))


func _build_hall() -> void:
	## Entry hall: wooden benches, paper posters on the wall, a ceramic vase, a metal
	## bin and metal lockers.
	for x in [-10.0, -6.4, 6.4, 10.0]:
		Destructible.make(self, Vector3(x, 0.21, 6.6), SpellSpec.PropMaterial.WOOD,
			Vector3(1.8, 0.42, 0.5), WOOD_LIGHT)
	for x in [-10.0, -6.0, 6.0, 10.0]:
		Destructible.make(self, Vector3(x, 1.8, 11.94), SpellSpec.PropMaterial.PAPER,
			Vector3(0.9, 1.1, 0.06), PAPER)
	Destructible.make(self, Vector3(14.3, 0.4, 10.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.5, 0.8, 0.5), CERAMIC)
	Destructible.make(self, Vector3(3.0, 0.3, 5.2), SpellSpec.PropMaterial.METAL,
		Vector3(0.5, 0.6, 0.5), METAL)
	for z in [5.8, 6.65, 7.5, 8.35]:
		Grey.static_box(self, Vector3(15.6, 1.0, z), Vector3(0.5, 2.0, 0.75), LOCKER)


func _build_classroom() -> void:
	## West side. Nine wooden desks with wooden chairs, three paper stacks on the floor,
	## a teacher's desk with books and a mug, and the blackboard on the west wall.
	for z in [-4.2, -1.4, 1.4]:
		for x in [-13.6, -11.6, -9.6]:
			Destructible.make(self, Vector3(x, 0.35, z), SpellSpec.PropMaterial.WOOD,
				Vector3(1.0, 0.7, 0.55), WOOD)
			Destructible.make(self, Vector3(x, 0.25, z + 0.62), SpellSpec.PropMaterial.WOOD,
				Vector3(0.42, 0.5, 0.42), WOOD_LIGHT)
	Destructible.make(self, Vector3(-12.6, 0.14, -2.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.5, 0.28, 0.4), BOOK_COLOURS[0].lerp(PAPER, 0.5))
	Destructible.make(self, Vector3(-10.5, 0.14, -2.8), SpellSpec.PropMaterial.PAPER,
		Vector3(0.5, 0.28, 0.4), BOOK_COLOURS[1].lerp(PAPER, 0.5))
	Destructible.make(self, Vector3(-8.4, 0.14, 0.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.5, 0.28, 0.4), BOOK_COLOURS[2].lerp(PAPER, 0.5))
	Grey.static_box(self, Vector3(-5.6, 0.42, 1.6), Vector3(2.2, 0.84, 0.9), WOOD_DARK)
	Grey.mesh_box(self, Vector3(-5.6, 0.87, 1.6), Vector3(2.34, 0.06, 1.04), WOOD_LIGHT)
	for x in [-6.4, -5.6, -4.8]:
		Destructible.make(self, Vector3(x, 0.95, 1.6), SpellSpec.PropMaterial.PAPER,
			Vector3(0.34, 0.1, 0.26), PAPER)
	Destructible.make(self, Vector3(-4.8, 0.98, 1.95), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.22, 0.16, 0.22), CERAMIC)
	Grey.mesh_box(self, Vector3(-15.94, 1.8, -1.0), Vector3(0.06, 1.4, 4.6), CHALKBOARD)
	Grey.mesh_box(self, Vector3(-15.86, 1.07, -1.0), Vector3(0.18, 0.06, 4.6), WOOD_LIGHT)


func _build_art_room() -> void:
	## East side. Three art tables hold paper, ceramic pots and glass jars. Wooden
	## stools sit at the table ends, wooden crates are stacked in the corner, and two
	## metal filing cabinets show what does not burn.
	for tz in [-3.9, -1.1, 1.7]:
		Grey.static_box(self, Vector3(8.8, 0.42, tz), Vector3(2.6, 0.84, 1.1), WOOD_DARK)
		Grey.mesh_box(self, Vector3(8.8, 0.87, tz), Vector3(2.74, 0.06, 1.24), WOOD_LIGHT)
	var top := 0.9
	var table_i := 0
	for tz in [-3.9, -1.1, 1.7]:
		Destructible.make(self, Vector3(7.8, top + 0.05, tz), SpellSpec.PropMaterial.PAPER,
			Vector3(0.4, 0.1, 0.3), PAPER)
		Destructible.make(self, Vector3(8.45, top + 0.15, tz), SpellSpec.PropMaterial.CERAMIC,
			Vector3(0.3, 0.3, 0.3), CERAMIC if table_i % 2 == 0 else CERAMIC_COOL)
		Destructible.make(self, Vector3(9.15, top + 0.17, tz), SpellSpec.PropMaterial.GLASS,
			Vector3(0.22, 0.34, 0.22), GLASS)
		Destructible.make(self, Vector3(9.8, top + 0.05, tz), SpellSpec.PropMaterial.PAPER,
			Vector3(0.4, 0.1, 0.3), BOOK_COLOURS[(table_i + 3) % BOOK_COLOURS.size()].lerp(PAPER, 0.4))
		table_i += 1
	for tz in [-3.9, -1.1, 1.7]:
		for sx in [7.1, 10.5]:
			Destructible.make(self, Vector3(sx, 0.24, tz), SpellSpec.PropMaterial.WOOD,
				Vector3(0.42, 0.48, 0.42), WOOD_LIGHT.lerp(WOOD, 0.4))
	for at in [
		Vector3(14.0, 0.35, -4.8), Vector3(14.7, 0.35, -4.4), Vector3(14.0, 1.05, -4.8),
	]:
		Destructible.make(self, at, SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
	Destructible.make(self, Vector3(3.4, 0.3, -2.5), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(4.1, 0.3, -2.1), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(15.3, 0.75, 0.6), SpellSpec.PropMaterial.METAL,
		Vector3(0.8, 1.5, 0.55), METAL)
	Destructible.make(self, Vector3(15.3, 0.75, -1.2), SpellSpec.PropMaterial.METAL,
		Vector3(0.8, 1.5, 0.55), METAL)
	Grey.static_box(self, Vector3(15.65, 1.0, -3.6), Vector3(0.6, 2.0, 2.4), WOOD_DARK)


func _build_library() -> void:
	## North-middle band. Wooden bookshelves along the wall, a reading table with
	## books and a glass jar, and two paper stacks on the floor.
	for sx in [-13.8, -11.1, -2.5, 2.5, 11.1, 13.8]:
		Grey.static_box(self, Vector3(sx, 1.0, -11.25), Vector3(2.6, 2.0, 0.5), WOOD_DARK)
		for i in 5:
			var spine: Color = BOOK_COLOURS[(i + absi(int(sx))) % BOOK_COLOURS.size()]
			Grey.mesh_box(self, Vector3(sx - 0.9 + float(i) * 0.45, 1.25, -10.95),
				Vector3(0.14, 0.34, 0.06), spine)
	Grey.static_box(self, Vector3(0.0, 0.4, -8.2), Vector3(2.6, 0.8, 0.9), WOOD_DARK)
	Grey.mesh_box(self, Vector3(0.0, 0.83, -8.2), Vector3(2.74, 0.06, 1.04), WOOD_LIGHT)
	for x in [-0.8, 0.0, 0.8]:
		Destructible.make(self, Vector3(x, 0.92, -8.2), SpellSpec.PropMaterial.PAPER,
			Vector3(0.34, 0.12, 0.26), BOOK_COLOURS[absi(int(x * 10.0)) % BOOK_COLOURS.size()].lerp(PAPER, 0.45))
	Destructible.make(self, Vector3(1.1, 1.03, -8.2), SpellSpec.PropMaterial.GLASS,
		Vector3(0.2, 0.34, 0.2), GLASS)
	Destructible.make(self, Vector3(-4.6, 0.14, -10.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.5, 0.28, 0.4), BOOK_COLOURS[1].lerp(PAPER, 0.5))
	Destructible.make(self, Vector3(4.6, 0.14, -10.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.5, 0.28, 0.4), BOOK_COLOURS[2].lerp(PAPER, 0.5))


func _build_science_room() -> void:
	## North-west room. Two benches with paper, glass and ceramic, three wooden crates
	## and two paper boxes.
	Grey.static_box(self, Vector3(-12.5, 0.42, -17.2), Vector3(3.2, 0.84, 1.0), WOOD_DARK)
	Grey.mesh_box(self, Vector3(-12.5, 0.87, -17.2), Vector3(3.34, 0.06, 1.14), WOOD_LIGHT)
	Destructible.make(self, Vector3(-13.3, 0.95, -17.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.4, 0.1, 0.3), PAPER)
	Destructible.make(self, Vector3(-12.4, 1.07, -17.2), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS)
	Destructible.make(self, Vector3(-11.5, 1.04, -17.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.28, 0.28), CERAMIC)
	Grey.static_box(self, Vector3(-2.8, 0.42, -16.0), Vector3(2.8, 0.84, 1.0), WOOD_DARK)
	Grey.mesh_box(self, Vector3(-2.8, 0.87, -16.0), Vector3(2.94, 0.06, 1.14), WOOD_LIGHT)
	Destructible.make(self, Vector3(-3.4, 0.95, -16.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.4, 0.1, 0.3), BOOK_COLOURS[1].lerp(PAPER, 0.4))
	Destructible.make(self, Vector3(-2.3, 1.07, -16.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS.lightened(0.1))
	for at in [
		Vector3(-14.8, 0.35, -12.3), Vector3(-14.1, 0.35, -12.3), Vector3(-14.8, 1.05, -12.3),
	]:
		Destructible.make(self, at, SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
	Destructible.make(self, Vector3(-11.0, 0.3, -14.5), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-10.4, 0.3, -14.9), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)


func _build_music_room() -> void:
	## North-east room. Two benches with paper, glass and ceramic, a metal music stand,
	## three wooden crates and two paper sheet-music boxes.
	Grey.static_box(self, Vector3(8.5, 0.42, -17.2), Vector3(3.2, 0.84, 1.0), WOOD_DARK)
	Grey.mesh_box(self, Vector3(8.5, 0.87, -17.2), Vector3(3.34, 0.06, 1.14), WOOD_LIGHT)
	Destructible.make(self, Vector3(7.7, 0.95, -17.2), SpellSpec.PropMaterial.PAPER,
		Vector3(0.4, 0.1, 0.3), BOOK_COLOURS[2].lerp(PAPER, 0.4))
	Destructible.make(self, Vector3(8.8, 1.04, -17.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.28, 0.28), CERAMIC_COOL)
	Destructible.make(self, Vector3(9.7, 1.07, -17.2), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS)
	Grey.static_box(self, Vector3(3.0, 0.42, -16.0), Vector3(2.8, 0.84, 1.0), WOOD_DARK)
	Grey.mesh_box(self, Vector3(3.0, 0.87, -16.0), Vector3(2.94, 0.06, 1.14), WOOD_LIGHT)
	Destructible.make(self, Vector3(3.8, 0.95, -16.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.4, 0.1, 0.3), PAPER)
	Destructible.make(self, Vector3(2.6, 1.07, -16.0), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.34, 0.22), GLASS.lightened(0.1))
	for at in [
		Vector3(14.2, 0.35, -12.4), Vector3(14.9, 0.35, -12.0), Vector3(14.2, 1.05, -12.4),
	]:
		Destructible.make(self, at, SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
	Destructible.make(self, Vector3(11.4, 0.3, -14.6), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(12.0, 0.3, -15.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), BOOK_COLOURS[0].lerp(PAPER, 0.5))
	Destructible.make(self, Vector3(15.0, 0.7, -16.4), SpellSpec.PropMaterial.METAL,
		Vector3(0.6, 1.4, 0.5), METAL)


func _build_assembly_hall() -> void:
	## South wing. Rows of wooden benches down each side, paper posters on the south
	## wall, ceramic trophies on a table, metal lockers and a bin. The middle path
	## from the door to the old school stays clear.
	for x in [-24.0, -19.0, -14.0, -9.0, 9.0, 14.0, 19.0, 24.0]:
		for z in [16.5, 19.5, 23.0]:
			Destructible.make(self, Vector3(x, 0.21, z), SpellSpec.PropMaterial.WOOD,
				Vector3(1.8, 0.42, 0.5), WOOD_LIGHT)
	for x in [-14.0, -8.0, 8.0, 14.0]:
		Destructible.make(self, Vector3(x, 1.8, 29.85), SpellSpec.PropMaterial.PAPER,
			Vector3(0.9, 1.1, 0.06), PAPER)
	Grey.static_box(self, Vector3(-16.0, 0.42, 27.5), Vector3(3.0, 0.84, 0.9), WOOD_DARK)
	Grey.mesh_box(self, Vector3(-16.0, 0.87, 27.5), Vector3(3.14, 0.06, 1.04), WOOD_LIGHT)
	for i in 3:
		Destructible.make(self, Vector3(-17.0 + float(i), 1.05, 27.5),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.3, 0.3),
			CERAMIC if i % 2 == 0 else CERAMIC_COOL)
	Destructible.make(self, Vector3(-6.0, 0.3, 28.5), SpellSpec.PropMaterial.METAL,
		Vector3(0.5, 0.6, 0.5), METAL)
	for z in [15.5, 16.35, 17.2, 18.05]:
		Grey.static_box(self, Vector3(29.6, 1.0, z), Vector3(0.5, 2.0, 0.75), LOCKER)
	Grey.label(self, "assembly hall", Vector3(-12.0, 3.3, 12.5), 30, Color(1.0, 0.95, 0.84))


func _build_sports_hall() -> void:
	## West wing. Benches, crates, paper boxes, metal lockers and bins, and a few
	## ceramic cups. The paths to the two doorways stay clear.
	for z in [-0.85, 0.0, 0.85]:
		Grey.static_box(self, Vector3(-29.6, 1.0, z), Vector3(0.5, 2.0, 0.75), LOCKER)
	for z in [-1.5, 1.5]:
		Destructible.make(self, Vector3(-25.0, 0.21, z), SpellSpec.PropMaterial.WOOD,
			Vector3(1.8, 0.42, 0.5), WOOD_LIGHT)
	for z in [-2.0, 2.0]:
		Destructible.make(self, Vector3(-21.0, 0.35, z), SpellSpec.PropMaterial.WOOD,
			Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
		Destructible.make(self, Vector3(-19.5, 0.3, z), SpellSpec.PropMaterial.PAPER,
			Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-28.5, 0.35, -12.5), SpellSpec.PropMaterial.METAL,
		Vector3(0.5, 0.7, 0.5), METAL)
	Destructible.make(self, Vector3(-28.5, 0.22, -11.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.3, 0.44, 0.3), CERAMIC)
	Destructible.make(self, Vector3(-28.5, 0.22, -11.8), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.3, 0.44, 0.3), CERAMIC_COOL)
	Destructible.make(self, Vector3(-27.0, 0.35, -16.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(-27.0, 1.05, -16.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(-26.3, 0.35, -16.0), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
	for z in [-13.0, -17.0]:
		Destructible.make(self, Vector3(-24.0, 0.21, z), SpellSpec.PropMaterial.WOOD,
			Vector3(1.8, 0.42, 0.5), WOOD_LIGHT)
	Destructible.make(self, Vector3(-21.0, 0.3, -14.0), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(-20.2, 0.3, -14.6), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), BOOK_COLOURS[1].lerp(PAPER, 0.5))
	Grey.label(self, "sports hall", Vector3(-23.0, 3.3, -11.0), 30, Color(1.0, 0.95, 0.84))


func _build_canteen() -> void:
	## East wing. Four wooden tables with paper trays, ceramic plates and glass cups,
	## plus crates, bins, paper boxes, a glass jar and ceramic pots in the north part.
	for tx in [21.5, 26.0]:
		for tz in [0.0, 3.2]:
			Grey.static_box(self, Vector3(tx, 0.42, tz), Vector3(2.6, 0.84, 1.1), WOOD_DARK)
			Grey.mesh_box(self, Vector3(tx, 0.87, tz), Vector3(2.74, 0.06, 1.24), WOOD_LIGHT)
			Destructible.make(self, Vector3(tx - 0.8, 0.96, tz), SpellSpec.PropMaterial.PAPER,
				Vector3(0.4, 0.12, 0.3), PAPER)
			Destructible.make(self, Vector3(tx, 0.99, tz), SpellSpec.PropMaterial.CERAMIC,
				Vector3(0.3, 0.18, 0.3), CERAMIC if tz < 1.0 else CERAMIC_COOL)
			Destructible.make(self, Vector3(tx + 0.8, 1.05, tz), SpellSpec.PropMaterial.GLASS,
				Vector3(0.18, 0.3, 0.18), GLASS)
	Destructible.make(self, Vector3(27.5, 0.35, -17.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD)
	Destructible.make(self, Vector3(27.5, 1.05, -17.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT.lerp(WOOD, 0.3))
	Destructible.make(self, Vector3(26.8, 0.35, -17.5), SpellSpec.PropMaterial.WOOD,
		Vector3(0.7, 0.7, 0.7), WOOD_LIGHT)
	Destructible.make(self, Vector3(28.0, 0.3, -13.5), SpellSpec.PropMaterial.METAL,
		Vector3(0.5, 0.6, 0.5), METAL)
	Destructible.make(self, Vector3(27.2, 0.25, -13.9), SpellSpec.PropMaterial.METAL,
		Vector3(0.4, 0.5, 0.4), METAL)
	Destructible.make(self, Vector3(22.0, 0.3, -15.5), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), PAPER)
	Destructible.make(self, Vector3(22.8, 0.3, -15.4), SpellSpec.PropMaterial.PAPER,
		Vector3(0.6, 0.6, 0.6), BOOK_COLOURS[1].lerp(PAPER, 0.5))
	Destructible.make(self, Vector3(24.3, 0.23, -14.6), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.46, 0.22), GLASS)
	Destructible.make(self, Vector3(25.2, 0.24, -14.2), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC)
	Destructible.make(self, Vector3(25.2, 0.24, -13.6), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.34, 0.48, 0.34), CERAMIC_COOL)
	Grey.label(self, "canteen", Vector3(23.0, 3.3, -10.8), 30, Color(1.0, 0.95, 0.84))


func _build_north_hall() -> void:
	## North wing. The Paper Headmaster's arena: three stage stations, each with a
	## hiding place and its own paper trail led by a wooden crate. Metal cabinets,
	## glass cases and stone busts stand between the stations and never burn.
	_build_boss_arena()
	Grey.label(self, "north hall", Vector3(0.0, 3.4, -29.5), 30, Color(1.0, 0.95, 0.84))


func _build_boss_arena() -> void:
	# Stage 0 (paper): three tall stacks of books at the west station, and a trail of
	# paper sheets from a wooden crate in the west lane to the stacks.
	var west: Vector3 = PaperHeadmaster.STAGE_SPOTS[0]
	var paper_cover: Array[Destructible] = []
	for i in 3:
		var dx: float = float(i - 1) * 1.1
		var stack_colour: Color = BOOK_COLOURS[i % BOOK_COLOURS.size()]
		stack_colour = stack_colour.lerp(PAPER, 0.35)
		var stack := Destructible.make(self, Vector3(west.x + dx, 0.75, -25.6),
			SpellSpec.PropMaterial.PAPER, Vector3(0.75, 1.5, 0.6), stack_colour)
		paper_cover.append(stack)
	stage_covers.append(paper_cover)
	stage_trails.append(_build_trail(Vector3(-23.2, 0.35, -25.4),
		[Vector3(-21.2, 0.05, -25.7), Vector3(-19.4, 0.05, -25.9), Vector3(-18.0, 0.05, -24.7)]))

	# Stage 1 (wood): three stacks of wooden desks at the east station, and its trail.
	var east: Vector3 = PaperHeadmaster.STAGE_SPOTS[1]
	var wood_cover: Array[Destructible] = []
	for i in 3:
		var dx: float = float(i - 1) * 1.1
		var desk_colour: Color = WOOD if i % 2 == 0 else WOOD_LIGHT
		var desk := Destructible.make(self, Vector3(east.x + dx, 0.6, -25.6),
			SpellSpec.PropMaterial.WOOD, Vector3(0.9, 1.2, 0.62), desk_colour)
		wood_cover.append(desk)
	stage_covers.append(wood_cover)
	stage_trails.append(_build_trail(Vector3(23.2, 0.35, -25.4),
		[Vector3(21.2, 0.05, -25.7), Vector3(19.4, 0.05, -25.9), Vector3(18.0, 0.05, -24.7)]))

	# Stage 2 (desk throne): one big wooden desk throne in the centre, and its trail.
	var centre: Vector3 = PaperHeadmaster.STAGE_SPOTS[2]
	var throne_cover: Array[Destructible] = []
	throne_cover.append(Destructible.make(self, Vector3(centre.x, 0.75, -25.55),
		SpellSpec.PropMaterial.WOOD, Vector3(2.2, 1.5, 0.85), WOOD_DARK))
	stage_covers.append(throne_cover)
	stage_trails.append(_build_trail(Vector3(4.2, 0.35, -24.2),
		[Vector3(1.7, 0.05, -24.7), Vector3(0.5, 0.05, -24.85)]))

	# Non-burning blockers: two columns between the stations, plus one in each corner.
	# They never burn and break the line of fire.
	for bx in [-7.4, 7.4]:
		_arena_blocker(Vector3(bx, 1.0, -28.0), SpellSpec.PropMaterial.METAL, Vector3(1.3, 2.0, 0.7), LOCKER)
		_arena_blocker(Vector3(bx, 1.0, -26.7), SpellSpec.PropMaterial.METAL, Vector3(1.3, 2.0, 0.7), METAL)
		_arena_blocker(Vector3(bx, 0.55, -25.6), SpellSpec.PropMaterial.GLASS, Vector3(0.9, 1.1, 0.65), GLASS)
		_arena_blocker(Vector3(bx, 0.45, -24.5), SpellSpec.PropMaterial.STONE, Vector3(0.8, 0.9, 0.8), STONE)
	_arena_blocker(Vector3(-27.0, 0.6, -28.8), SpellSpec.PropMaterial.STONE, Vector3(0.7, 1.2, 0.7), STONE_LIGHT)
	_arena_blocker(Vector3(27.0, 0.55, -28.6), SpellSpec.PropMaterial.GLASS, Vector3(0.8, 1.1, 0.6), GLASS)


func _build_trail(head_pos: Vector3, sheet_spots: Array) -> Array[Destructible]:
	## A trail: a wooden crate at the head (Red sets wood burning) followed by paper
	## sheets on the floor, close enough for fire to spread from one to the next.
	var trail: Array[Destructible] = []
	trail.append(Destructible.make(self, head_pos, SpellSpec.PropMaterial.WOOD,
		Vector3(0.8, 0.7, 0.6), WOOD_LIGHT.lerp(WOOD, 0.3)))
	for i in sheet_spots.size():
		var spot: Vector3 = sheet_spots[i]
		var sheet_colour: Color = PAPER
		if i % 2 != 0:
			sheet_colour = BOOK_COLOURS[i % BOOK_COLOURS.size()]
			sheet_colour = sheet_colour.lerp(PAPER, 0.45)
		trail.append(Destructible.make(self, spot, SpellSpec.PropMaterial.PAPER,
			Vector3(0.42, 0.08, 0.34), sheet_colour))
	return trail


func _arena_blocker(pos: Vector3, material: int, size: Vector3, colour: Color) -> void:
	var prop := Destructible.make(self, pos, material, size, colour)
	arena_blockers.append(prop)


func _build_extra_props() -> void:
	## Random clutter in the back rooms and the new wings. Count and spots come from
	## the room seed, so each run lays the rooms out a little differently.
	var count := SeedRNG.randi_range(SCATTER_MIN, SCATTER_MAX)
	extra_props = LevelLoot.scatter(self, SCATTER_ZONES, count, _make_extra_prop)


func _make_extra_prop(at: Vector3, _index: int) -> void:
	var choices := [
		[SpellSpec.PropMaterial.WOOD, Vector3(0.7, 0.7, 0.7), WOOD_LIGHT],
		[SpellSpec.PropMaterial.WOOD, Vector3(0.45, 0.55, 0.45), WOOD],
		[SpellSpec.PropMaterial.PAPER, Vector3(0.6, 0.55, 0.5), PAPER],
		[SpellSpec.PropMaterial.PAPER, Vector3(0.5, 0.3, 0.4), BOOK_COLOURS[1].lerp(PAPER, 0.5)],
		[SpellSpec.PropMaterial.CERAMIC, Vector3(0.34, 0.48, 0.34), CERAMIC],
		[SpellSpec.PropMaterial.GLASS, Vector3(0.26, 0.46, 0.26), GLASS],
	]
	var pick: Array = SeedRNG.pick(choices)
	var prop_size: Vector3 = pick[1]
	Destructible.make(self, Vector3(at.x, prop_size.y * 0.5, at.z), pick[0],
		prop_size, pick[2])


func _build_loot() -> void:
	## Jars of red glitter, so the lesson can be practised, and one of Silver while she
	## needs Silver.
	GlitterCache.make(self, Vector3(-4.5, 0.12, 8.0), SpellSpec.Glitter.RED, 8)
	GlitterCache.make(self, Vector3(4.5, 0.12, 8.0), SpellSpec.Glitter.RED, 8)
	GlitterCache.make(self, Vector3(11.9, 0.12, 5.0), SpellSpec.Glitter.RED, 8)
	if GlitterPouch.needs_silver():
		GlitterCache.make(self, Vector3(0.0, 0.12, 5.6), SpellSpec.Glitter.SILVER, 6)


func _build_goblins() -> void:
	## A few goblins: in the classroom, the art room, the corridor, the library and
	## the two back rooms. Long first throws, so the lesson comes first.
	var spots := [
		Vector3(-4.2, 0.1, -3.2), Vector3(-15.3, 0.1, 3.2),
		Vector3(9.0, 0.1, -2.5), Vector3(0.0, 0.1, -9.6),
		Vector3(-12.0, 0.1, -15.4), Vector3(7.2, 0.1, -15.4),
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
	GameState.toast.emit("The school is quiet.")


func _in_boss_arena(point: Vector3) -> bool:
	return point.x >= PaperHeadmaster.ARENA_MIN_X and point.x <= PaperHeadmaster.ARENA_MAX_X \
		and point.z >= PaperHeadmaster.ARENA_MIN_Z and point.z <= PaperHeadmaster.ARENA_MAX_Z


func _spawn_boss() -> void:
	## The Paper Headmaster waits in the north hall. She wakes when the witch walks in.
	if _boss_spawned:
		return
	_boss_spawned = true
	boss = PaperHeadmaster.new()
	add_child(boss)
	boss.global_position = BOSS_SPOT
	boss.home = BOSS_SPOT
	boss.set_stage_covers(stage_covers)
	boss.defeated.connect(_on_boss_defeated)
	GameState.toast.emit("The Paper Headmaster wakes! Light a paper trail with Red so the fire spreads to her armour. Metal, glass and stone break the line of fire.")


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and not boss.dead and not boss.is_queued_for_deletion()


func _on_boss_defeated() -> void:
	if _boss_defeated:
		return
	_boss_defeated = true
	DestructionManager.fanfare()
	GameState.toast.emit("The Paper Headmaster is beaten! The north hall is quiet.")
	# A prize at the west station: one heart container and two jars of Red.
	HeartContainer.make(self, Vector3(BOSS_SPOT.x, 0.32, BOSS_SPOT.z), 2)
	GlitterCache.make(self, Vector3(BOSS_SPOT.x - 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.RED, 10)
	GlitterCache.make(self, Vector3(BOSS_SPOT.x + 2.2, 0.12, BOSS_SPOT.z), SpellSpec.Glitter.RED, 10)


func _build_door() -> void:
	Grey.mesh_box(self, Vector3(0.0, 1.05, 29.83), Vector3(1.8, 2.1, 0.12), WOOD_DARK)
	Grey.mesh_box(self, Vector3(0.0, 1.7, 29.72), Vector3(0.7, 0.3, 0.05), GLASS)
	Grey.mesh_sphere(self, Vector3(-0.65, 1.0, 29.72), 0.05, Color(0.85, 0.72, 0.35))
	Grey.label(self, "suburbia", Vector3(0.0, 2.55, 29.6), 28, Color(1.0, 0.94, 0.8))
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
