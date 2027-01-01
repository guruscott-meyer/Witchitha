class_name Hallway extends Node3D
## The upstairs hallway between her room and the kitchen stairs. It runs straight from
## her bedroom door, turns right at the end, and the stairs go down from the landing.
##
## A high shelf runs along the left wall. The cat can reach it and the player cannot:
## that is the first lesson of the chapter, and the shelf holds her first glitter.

const LEVEL_ID := "hallway"

const FLOOR := Color(0.40, 0.30, 0.23)
const WALL := Color(0.56, 0.50, 0.44)
const BEAM := Color(0.31, 0.23, 0.17)
const PLANK := Color(0.52, 0.38, 0.26)
const SHADE := Color(0.10, 0.09, 0.12)

## Where she stands when she comes out of her room. Far enough from the end wall that
## the camera has room behind her.
const ENTRY := Vector3(0.0, 0.2, -0.6)
## What she looks at on the way in: the shelf, so she sees the cat go up and work it.
const ENTRY_LOOK := Vector3(-1.54, 2.9, -4.2)
## The foot of the stairs, for a goblin that runs up.
const STAIR_TOP := Vector3(3.4, 0.2, -11.6)

var player: Girl

var _shelf_items: Array[Pickup] = []
var _shelf_prop: Destructible
var _stairs: Array[Interact] = []
## The three things the opening chapter knocks down, in story order.
var silver_sticker: ComponentDrop
var glitter_jar: GlitterCache
var salt_sticker: ComponentDrop


func build(p_player: Girl) -> void:
	player = p_player
	_build_shell()
	_build_shelf()
	_build_stairs()
	_build_doors()
	_build_lights()


## ------------------------------------------------------------------ the room

func _build_shell() -> void:
	# the straight corridor
	Grey.static_box(self, Vector3(0.0, -0.1, -3.3), Vector3(3.6, 0.2, 11.4), FLOOR, Vector3.ZERO, "wood")
	for i in 13:
		var z := 2.2 - float(i) * 0.86
		Grey.mesh_box(self, Vector3(0.0, 0.004, z), Vector3(3.4, 0.008, 0.05), FLOOR.darkened(0.12), Vector3.ZERO, "wood")
	# The corridor opens into a wide foyer at the end, before the stairs. The left wall
	# runs all the way to the stair wall, so the whole end of the hall is one big room.
	Grey.static_box(self, Vector3(-1.9, 1.8, -4.95), Vector3(0.2, 3.6, 14.7), WALL)
	Grey.static_box(self, Vector3(1.9, 1.8, -2.2), Vector3(0.2, 3.6, 9.2), WALL)
	Grey.static_box(self, Vector3(0.0, -0.1, -10.65), Vector3(3.8, 0.2, 3.3), FLOOR, Vector3.ZERO, "wood")
	for i in 4:
		Grey.mesh_box(self, Vector3(0.0, 0.004, -9.4 - float(i) * 0.8), Vector3(3.4, 0.008, 0.05), FLOOR.darkened(0.12), Vector3.ZERO, "wood")
	# a solid wall behind her at the bedroom end, so the camera never looks out of the
	# room through the door
	Grey.static_box(self, Vector3(0.0, 1.8, 2.4), Vector3(3.8, 3.6, 0.2), WALL)
	Grey.static_box(self, Vector3(0.0, 3.65, -3.3), Vector3(3.8, 0.2, 11.4), BEAM.darkened(0.15), Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(0.0, 3.65, -10.65), Vector3(3.8, 0.2, 3.3), BEAM.darkened(0.15), Vector3.ZERO, "wood")

	# the bedroom door
	Grey.mesh_box(self, Vector3(0.0, 1.05, 2.28), Vector3(1.2, 2.1, 0.12), BEAM)
	Grey.mesh_sphere(self, Vector3(0.44, 1.0, 2.2), 0.045, Color(0.85, 0.72, 0.35))

	# the landing round the turn
	Grey.static_box(self, Vector3(3.65, -0.1, -9.5), Vector3(3.7, 0.2, 5.4), FLOOR, Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(5.52, 1.8, -9.5), Vector3(0.2, 3.6, 5.4), WALL)
	Grey.static_box(self, Vector3(3.65, 1.8, -6.7), Vector3(3.6, 3.6, 0.2), WALL)
	Grey.static_box(self, Vector3(3.65, 3.65, -9.5), Vector3(3.8, 0.2, 5.4), BEAM.darkened(0.15), Vector3.ZERO, "wood")
	# the wall across the wide end of the hall, on either side of the stair door
	Grey.static_box(self, Vector3(0.125, 1.8, -12.3), Vector3(4.05, 3.6, 0.2), WALL)
	Grey.static_box(self, Vector3(5.175, 1.8, -12.3), Vector3(0.65, 3.6, 0.2), WALL)

	# pictures on the wall, so the hall reads as a home and not a tunnel
	for i in 3:
		var z := -1.2 - float(i) * 2.6
		Grey.mesh_box(self, Vector3(1.78, 1.75, z), Vector3(0.04, 0.6, 0.8), BEAM.lightened(0.1))
		Grey.mesh_box(self, Vector3(1.75, 1.75, z), Vector3(0.03, 0.48, 0.66),
			Color(0.36, 0.44, 0.5).lerp(Color(0.6, 0.44, 0.36), float(i) / 3.0))


func _build_shelf() -> void:
	## High on the left wall, out of her reach. The cat can walk the plank.
	var z := -4.2
	Grey.mesh_box(self, Vector3(-1.56, 2.85, z), Vector3(0.52, 0.06, 3.4), PLANK)
	for dz in [-1.4, 1.4]:
		Grey.mesh_box(self, Vector3(-1.45, 2.6, z + dz), Vector3(0.06, 0.5, 0.1), BEAM.lightened(0.1))
	# two pots on the plank for looks, and one the cat knocks off to break on the floor.
	# Everything is spaced out, so no two things stand on the same spot.
	var pot_spots := [-4.55, -5.65]
	for i in pot_spots.size():
		Grey.mesh_cylinder(self, Vector3(-1.54, 3.02, pot_spots[i]), 0.1, 0.28,
			Color(0.62, 0.72, 0.6).lerp(Color(0.74, 0.56, 0.7), float(i)))
	_shelf_prop = Destructible.make(self, Vector3(-1.54, 3.02, -4.0), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.32, 0.28), Color(0.84, 0.5, 0.4), true)

	# Her first spell: a jar of Silver glitter, the Silver glitter sticker and a Pinch of
	# Salt sticker, all up on the shelf. A potion needs a colour and a carrier, so both
	# stickers have to come down, or the goblins cannot be beaten.
	# The jar is a jar, and the two stickers stand in open tins rather than loose on the
	# plank. All of it is held on the shelf: she cannot pull it down from the floor, only
	# the cat's knock lets it go.
	# The jar stands at the near end and at the front of the plank, so nothing hides it
	# from the corridor. The two sticker tins are spread along the rest.
	var jar := GlitterCache.make(self, Vector3(-1.44, 3.02, -2.72), SpellSpec.Glitter.SILVER, 8)
	jar.hold_on_shelf()
	_shelf_items.append(jar)
	glitter_jar = jar
	var sticker := ComponentDrop.make(self, _on_shelf(-3.4), SpellSpec.Carrier.PINCH, -1,
		Vector3.ZERO, SpellSpec.Glitter.SILVER)
	sticker.hold_on_shelf()
	_shelf_items.append(sticker)
	silver_sticker = sticker
	_build_tin(_on_shelf(-3.4), 0.2, Color(0.84, 0.8, 0.7))
	var salt := ComponentDrop.make(self, _on_shelf(-5.15), SpellSpec.Carrier.PINCH, -1,
		Vector3.ZERO)
	salt.hold_on_shelf()
	_shelf_items.append(salt)
	salt_sticker = salt
	_build_tin(_on_shelf(-5.15), 0.2, Color(0.9, 0.88, 0.8))


func _build_tin(at: Vector3, radius: float, colour: Color) -> void:
	## An open tin on the shelf. The sticker stands inside it with its picture above the
	## rim, so it reads as put away and not spilled. The cat knocks out the sticker, not
	## the tin.
	Grey.mesh_cylinder(self, at + Vector3(0.0, -0.05, 0.0), radius, 0.16, colour)
	Grey.mesh_cylinder(self, at + Vector3(0.0, 0.028, 0.0), radius + 0.015, 0.025,
		colour.lightened(0.2))


func _on_shelf(z: float) -> Vector3:
	return Vector3(-1.54, 3.02, z)


func shelf_prop() -> Destructible:
	## The pot the cat goes for first. Null once it has been knocked down.
	return _shelf_prop if _shelf_prop != null and is_instance_valid(_shelf_prop) and _shelf_prop.is_high_shelf() else null


func entry_look() -> Vector3:
	## What she sees first: the shelf, where the cat is about to work.
	return ENTRY_LOOK


func send_cat(cat: Cat) -> void:
	## Point the cat at the shelf for the opening chapter. She climbs up to the Silver
	## sticker first, pushes it, and stays up until the script names the next thing.
	if cat == null or not is_instance_valid(cat):
		return
	if silver_sticker != null and is_instance_valid(silver_sticker) and silver_sticker.is_high_shelf():
		cat.start_shelf_story(silver_sticker)
	else:
		cat.go_to_shelf(shelf_prop(), true)


func shelf_clear() -> bool:
	## True once the pot and everything beside it are off the shelf and falling.
	if shelf_prop() != null:
		return false
	for item in _shelf_items:
		if item != null and is_instance_valid(item) and item.locked:
			return false
	return true


func release_shelf_items() -> void:
	## A fallback: anything the cat left up there comes down anyway, so the beat cannot
	## stall if she walks off. Each one falls just as it would under her paw.
	for item in _shelf_items:
		if item == null or not is_instance_valid(item) or not item.locked:
			continue
		item.knock_down(Vector3(1.0, 0.0, 0.2))


## ------------------------------------------------------------------ stairs and doors

func _build_stairs() -> void:
	## Down from the landing, round the turn. The interact at the top and the one at the
	## bottom both go to the kitchen.
	var root := Node3D.new()
	root.name = "Stairs"
	add_child(root)
	var steps := 9
	for i in steps:
		var y := -0.09 - float(i) * 0.18
		var z := -12.4 - float(i) * 0.38
		Grey.static_box(root, Vector3(3.5, y, z), Vector3(2.6, 0.18, 0.4), PLANK.darkened(0.08))
	# a closed shaft. The side walls reach the ceiling and the wall above the stair door
	# fills the space up to it, so no sky shows beside the top of the stairs.
	Grey.static_box(root, Vector3(2.2, 0.4, -14.3), Vector3(0.2, 6.4, 4.4), WALL.darkened(0.2))
	Grey.static_box(root, Vector3(4.8, 0.4, -14.3), Vector3(0.2, 6.4, 4.4), WALL.darkened(0.2))
	Grey.static_box(root, Vector3(3.5, 3.65, -14.35), Vector3(2.6, 0.2, 4.3), BEAM.darkened(0.15))
	Grey.static_box(root, Vector3(3.5, 2.55, -12.3), Vector3(2.7, 2.1, 0.2), WALL)
	Grey.static_box(root, Vector3(3.5, -2.0, -14.3), Vector3(2.6, 0.2, 4.4), FLOOR.darkened(0.3))
	# the foot of the stairs opens into the kitchen: two jambs, a header and the dark
	# doorway behind them
	Grey.static_box(root, Vector3(2.48, -0.7, -16.4), Vector3(0.56, 4.2, 0.2), WALL.darkened(0.3))
	Grey.static_box(root, Vector3(4.52, -0.7, -16.4), Vector3(0.56, 4.2, 0.2), WALL.darkened(0.3))
	Grey.static_box(root, Vector3(3.5, 0.55, -16.4), Vector3(1.5, 1.7, 0.2), WALL.darkened(0.3))
	Grey.static_box(root, Vector3(3.5, 2.5, -16.4), Vector3(2.6, 2.2, 0.2), WALL.darkened(0.3))
	# a short lit passage behind the opening, so the door leads somewhere and is not a
	# wall with a frame on it
	Grey.static_box(root, Vector3(3.5, -2.0, -17.4), Vector3(1.5, 0.2, 2.0), FLOOR.darkened(0.2))
	Grey.static_box(root, Vector3(2.74, -1.1, -17.4), Vector3(0.1, 1.6, 2.0), WALL.darkened(0.15))
	Grey.static_box(root, Vector3(4.26, -1.1, -17.4), Vector3(0.1, 1.6, 2.0), WALL.darkened(0.15))
	Grey.static_box(root, Vector3(3.5, -0.25, -17.4), Vector3(1.6, 0.1, 2.0), BEAM.darkened(0.2))
	Grey.static_box(root, Vector3(3.5, -1.1, -18.4), Vector3(1.6, 1.8, 0.2), Color(0.24, 0.18, 0.13))
	Grey.mesh_box(root, Vector3(3.5, -1.88, -16.1), Vector3(1.4, 0.04, 0.5), FLOOR.lightened(0.15))

	var top := Interact.new()
	top.text = "go down to the kitchen"
	top.reach = 2.2
	top.position = Vector3(3.5, 0.0, -11.8)
	add_child(top)
	top.used.connect(_go_kitchen)
	_stairs.append(top)

	var bottom := Interact.new()
	bottom.text = "go down to the kitchen"
	bottom.reach = 2.2
	bottom.position = Vector3(3.5, -1.9, -15.4)
	add_child(bottom)
	bottom.used.connect(_go_kitchen)
	_stairs.append(bottom)
	for stair in _stairs:
		stair.enabled = false


func open_stairs() -> void:
	## The way down opens once the goblins on the landing are dealt with.
	for stair in _stairs:
		stair.enabled = true


func _build_doors() -> void:
	var back := Interact.new()
	back.text = "go back to her room"
	back.reach = 2.0
	back.position = Vector3(0.0, 0.0, 1.9)
	add_child(back)
	back.used.connect(_go_bedroom)


func _go_kitchen() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "kitchen")


func _go_bedroom() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "bedroom")


## ------------------------------------------------------------------ light

func _build_lights() -> void:
	var hall := OmniLight3D.new()
	hall.position = Vector3(0.0, 3.1, -3.0)
	hall.light_color = Color(1.0, 0.86, 0.62)
	hall.light_energy = 1.4
	hall.omni_range = 10.0
	hall.shadow_enabled = true
	hall.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	add_child(hall)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(3.6, 2.6, -9.4)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.0
	lamp.omni_range = 7.0
	add_child(lamp)

	var below := OmniLight3D.new()
	below.position = Vector3(3.5, -0.8, -14.6)
	below.light_color = Color(1.0, 0.74, 0.45)
	below.light_energy = 1.4
	below.omni_range = 6.0
	add_child(below)

	# the kitchen light spills through the door at the foot of the stairs
	var kitchen_door := OmniLight3D.new()
	kitchen_door.position = Vector3(3.5, -0.9, -17.6)
	kitchen_door.light_color = Color(1.0, 0.82, 0.55)
	kitchen_door.light_energy = 1.8
	kitchen_door.omni_range = 5.0
	add_child(kitchen_door)
