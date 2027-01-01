class_name Backyard extends Node3D
## The back yard behind the kitchen. Two fences stand between her and the gate to the
## playground: a low one she can jump, and a tall one that needs the second jump.
##
## Eight metres past the tall fence the lawn breaks into a bottomless pit. Four floating
## platforms cross it to the gate side, each gap longer than the last; the last gap is
## too far for a double jump alone, so she has to glide (or dash) to it. The toad
## sticker rests on the third platform, and a propeller goblin flies from platform to
## platform over the pit.
##
## Goblins wait in every part of the yard, and the last two guard the gate.
##
## A trellis stands against the left fence, with a ledge on top. She cannot reach it;
## the cat climbs it and knocks the things on the ledge down into the grass.

const LEVEL_ID := "backyard"

const GRASS := Color(0.32, 0.42, 0.24)
const TURF := Color(0.38, 0.48, 0.28)
const WOOD := Color(0.52, 0.38, 0.26)
const LEAF := Color(0.28, 0.42, 0.26)
const STONE := Color(0.62, 0.6, 0.54)
const EARTH := Color(0.25, 0.19, 0.14)
const PLANK := Color(0.58, 0.43, 0.28)

## The two fences, and the gate she has to reach.
const LOW_FENCE_Z := -2.0
const LOW_FENCE_HEIGHT := 0.6
const TALL_FENCE_Z := -8.0
const TALL_FENCE_HEIGHT := 1.45
const GATE_Z := -34.0
const FAR_FENCE_Z := -35.0

## The bottomless pit past the tall fence. The grass stops at PIT_NEAR_Z and starts
## again at PIT_FAR_Z, just before the gate. The pit has no floor, so a fall sends her
## back to her checkpoint.
const PIT_NEAR_Z := -16.0
const PIT_FAR_Z := -31.5
const PIT_WALL_DROP := 4.0
## Half the width (x) and depth (z) of one platform, in metres.
const PLATFORM_HALF := Vector2(1.1, 0.8)
const PLATFORM_THICKNESS := 0.3
## Edge-to-edge gaps along the way to the gate. Each gap is longer than the one before,
## and the last one is out of reach of a double jump alone.
const PLATFORM_GAPS := [0.8, 1.2, 1.7, 4.7]
## The middle of each platform from left to right: x, and the height of its top.
const PLATFORM_SPOTS := [Vector2(0.4, 0.35), Vector2(-0.6, 0.5), Vector2(0.5, 0.45), Vector2(0.0, 0.4)]
## The short hop from the last platform to the grass again by the gate.
const PLATFORM_LANDING_GAP := 0.7
## The platform that carries the toad sticker.
const TOAD_PLATFORM := 2

## Where she stands when she comes out of the kitchen.
const ENTRY := Vector3(0.0, 0.2, 2.0)

var player: Girl
var toad_sticker: ComponentDrop
## The middle of the top of each platform over the pit, from her side to the gate.
var platforms: Array[Vector3] = []

var _goblins: Array[Node3D] = []


func build(p_player: Girl) -> void:
	player = p_player
	_build_ground()
	_build_house_wall()
	_build_fences()
	_build_pit()
	_build_plants()
	_build_trellis()
	_build_loot()
	_build_goblins()
	_build_door()
	_build_lights()


func _build_ground() -> void:
	## The lawn in two pieces, with the pit between them. The house side runs from the
	## wall to PIT_NEAR_Z; the gate side runs from PIT_FAR_Z to the far fence.
	var near_len: float = 5.0 - PIT_NEAR_Z
	Grey.static_box(self, Vector3(0.0, -0.5, 5.0 - near_len * 0.5), Vector3(18.4, 1.0, near_len), GRASS, Vector3.ZERO, "grass")
	Grey.mesh_box(self, Vector3(0.0, 0.005, 4.0 - (4.0 - PIT_NEAR_Z) * 0.5),
		Vector3(8.0, 0.01, 4.0 - PIT_NEAR_Z), TURF)
	var far_len: float = PIT_FAR_Z - FAR_FENCE_Z
	Grey.static_box(self, Vector3(0.0, -0.5, FAR_FENCE_Z + far_len * 0.5), Vector3(18.4, 1.0, far_len), GRASS, Vector3.ZERO, "grass")
	Grey.mesh_box(self, Vector3(0.0, 0.005, (GATE_Z + PIT_FAR_Z) * 0.5),
		Vector3(8.0, 0.01, PIT_FAR_Z - GATE_Z), TURF)
	# a path of slabs from the kitchen door to the gate, broken by the pit
	for i in 17:
		var z := 2.0 - float(i) * 2.1
		if z + 0.6 > PIT_FAR_Z and z - 0.6 < PIT_NEAR_Z:
			continue
		Grey.mesh_box(self, Vector3(sin(float(i) * 0.7) * 0.6, 0.02, z),
			Vector3(1.8, 0.04, 1.2), STONE)
	# one more slab by the gate, on the far side of the pit
	Grey.mesh_box(self, Vector3(0.0, 0.02, GATE_Z + 0.9), Vector3(1.8, 0.04, 1.2), STONE)


func _build_house_wall() -> void:
	## The kitchen wall she comes out of, with the door in it.
	Grey.static_box(self, Vector3(0.0, 1.6, 4.9), Vector3(18.4, 3.2, 0.3), Color(0.66, 0.6, 0.5), Vector3.ZERO, "brick")
	Grey.mesh_box(self, Vector3(0.0, 1.05, 4.72), Vector3(1.2, 2.1, 0.12), WOOD.darkened(0.15), Vector3.ZERO, "wood")
	Grey.mesh_sphere(self, Vector3(0.44, 1.0, 4.64), 0.045, Color(0.85, 0.72, 0.35))
	# a window, and the roof edge
	Grey.mesh_box(self, Vector3(3.2, 1.9, 4.72), Vector3(1.6, 1.0, 0.06),
		Color(0.4, 0.5, 0.6)).material_override = Grey.mat(Color(0.22, 0.3, 0.5), false, 0.7)
	Grey.mesh_box(self, Vector3(-3.4, 1.9, 4.72), Vector3(1.6, 1.0, 0.06),
		Color(0.4, 0.5, 0.6)).material_override = Grey.mat(Color(0.22, 0.3, 0.5), false, 0.7)
	Grey.mesh_box(self, Vector3(0.0, 3.35, 4.9), Vector3(18.4, 0.24, 0.6), WOOD.darkened(0.2), Vector3.ZERO, "wood")


func _build_fences() -> void:
	## The yard fences. The two across the path are the ones she has to jump; the low one
	## is one jump, the tall one is two.
	Grey.static_box(self, Vector3(0.0, LOW_FENCE_HEIGHT * 0.5, LOW_FENCE_Z),
		Vector3(18.0, LOW_FENCE_HEIGHT, 0.16), WOOD, Vector3.ZERO, "wood")
	Grey.mesh_box(self, Vector3(0.0, LOW_FENCE_HEIGHT - 0.06, LOW_FENCE_Z), Vector3(18.0, 0.1, 0.22),
		WOOD.lightened(0.1), Vector3.ZERO, "wood")
	for i in 12:
		Grey.mesh_box(self, Vector3(-8.2 + float(i) * 1.5, LOW_FENCE_HEIGHT * 0.5, LOW_FENCE_Z + 0.11),
			Vector3(0.1, LOW_FENCE_HEIGHT, 0.05), WOOD.darkened(0.15), Vector3.ZERO, "wood")

	Grey.static_box(self, Vector3(0.0, TALL_FENCE_HEIGHT * 0.5, TALL_FENCE_Z),
		Vector3(18.0, TALL_FENCE_HEIGHT, 0.16), WOOD.darkened(0.08), Vector3.ZERO, "wood")
	for rail in 2:
		Grey.mesh_box(self, Vector3(0.0, 0.55 + float(rail) * 0.6, TALL_FENCE_Z + 0.11),
			Vector3(18.0, 0.1, 0.05), WOOD.lightened(0.08))
	for i in 12:
		Grey.mesh_box(self, Vector3(-8.2 + float(i) * 1.5, TALL_FENCE_HEIGHT * 0.5, TALL_FENCE_Z + 0.11),
			Vector3(0.1, TALL_FENCE_HEIGHT, 0.05), WOOD.darkened(0.18))

	# the side fences, and the far fence with the gate in it
	var side_len: float = 5.0 - FAR_FENCE_Z
	for x in [-9.1, 9.1]:
		Grey.static_box(self, Vector3(x, 0.9, 5.0 - side_len * 0.5), Vector3(0.16, 1.8, side_len), WOOD.darkened(0.1), Vector3.ZERO, "wood")
	# the far fence, in two pieces with the gate between them
	Grey.static_box(self, Vector3(-5.3, 0.9, GATE_Z), Vector3(7.6, 1.8, 0.16), WOOD.darkened(0.1), Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(5.3, 0.9, GATE_Z), Vector3(7.6, 1.8, 0.16), WOOD.darkened(0.1), Vector3.ZERO, "wood")
	# the gate itself, shut and solid across the whole gap, so she goes through with
	# Space or Esc and cannot walk out of the yard into open air
	Grey.static_box(self, Vector3(0.0, 0.9, GATE_Z), Vector3(3.0, 1.8, 0.16), WOOD.lightened(0.12), Vector3.ZERO, "wood")
	for x in [-0.75, 0.0, 0.75]:
		Grey.mesh_box(self, Vector3(x, 0.9, GATE_Z + 0.09), Vector3(0.12, 1.7, 0.05), WOOD.darkened(0.15))
	Grey.mesh_box(self, Vector3(0.0, 1.5, GATE_Z + 0.11), Vector3(2.9, 0.12, 0.1), WOOD.darkened(0.2))
	Grey.label(self, "playground", Vector3(0.0, 2.5, GATE_Z + 0.3), 40, Color(1, 0.94, 0.8))


func _build_pit() -> void:
	## A wide hole in the lawn with no floor. Earth walls run down into the dark, and
	## wooden platforms float across it at the spots the gaps define.
	var mid_z: float = (PIT_NEAR_Z + PIT_FAR_Z) * 0.5
	var length: float = PIT_NEAR_Z - PIT_FAR_Z
	Grey.mesh_box(self, Vector3(0.0, -PIT_WALL_DROP * 0.5, PIT_NEAR_Z),
		Vector3(18.4, PIT_WALL_DROP, 0.2), EARTH, Vector3.ZERO, "stone")
	Grey.mesh_box(self, Vector3(0.0, -PIT_WALL_DROP * 0.5, PIT_FAR_Z),
		Vector3(18.4, PIT_WALL_DROP, 0.2), EARTH, Vector3.ZERO, "stone")
	for x in [-9.1, 9.1]:
		Grey.static_box(self, Vector3(x, -PIT_WALL_DROP * 0.5, mid_z),
			Vector3(0.2, PIT_WALL_DROP, length), EARTH.darkened(0.15))
	platforms.clear()
	var edge: float = PIT_NEAR_Z
	for i in PLATFORM_GAPS.size():
		var gap: float = PLATFORM_GAPS[i]
		var spot: Vector2 = PLATFORM_SPOTS[i]
		var center_z: float = edge - gap - PLATFORM_HALF.y
		edge = center_z - PLATFORM_HALF.y
		platforms.append(Vector3(spot.x, spot.y, center_z))
		Grey.static_box(self, Vector3(spot.x, spot.y - PLATFORM_THICKNESS * 0.5, center_z),
			Vector3(PLATFORM_HALF.x * 2.0, PLATFORM_THICKNESS, PLATFORM_HALF.y * 2.0), PLANK)
		# a pale top board, so the edge reads from far off
		Grey.mesh_box(self, Vector3(spot.x, spot.y + 0.01, center_z),
			Vector3(PLATFORM_HALF.x * 2.0 - 0.3, 0.02, PLATFORM_HALF.y * 2.0 - 0.3), STONE)


func _build_plants() -> void:
	## A few trees and bushes, so the yard has cover and depth. The bushes are solid
	## cover: shy goblins hide behind them.
	var trees := [Vector3(-6.4, 0.0, -10.5), Vector3(6.4, 0.0, -12.6),
		Vector3(7.2, 0.0, -32.8), Vector3(-7.2, 0.0, -32.8)]
	for at in trees:
		Grey.static_box(self, at + Vector3(0.0, 1.4, 0.0), Vector3(0.5, 2.8, 0.5), WOOD.darkened(0.2))
		Grey.mesh_sphere(self, at + Vector3(0.0, 3.3, 0.0), 1.8, LEAF)
		Grey.mesh_sphere(self, at + Vector3(0.7, 2.9, 0.4), 1.2, LEAF.lightened(0.06))
		Grey.mesh_sphere(self, at + Vector3(-0.8, 3.0, -0.3), 1.1, LEAF.darkened(0.05))
	for i in 5:
		var at := Vector3(-7.0 + float(i) * 3.4, 0.0, -5.0 - float(i % 2) * 1.2)
		_bush(at + Vector3(0.0, 0.4, 0.0))
	# a few pots by the house, for something to break
	for i in 3:
		Destructible.make(self, Vector3(-2.6 + float(i) * 0.9, 0.24, 3.8),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.36, 0.46, 0.36),
			Color(0.82, 0.5, 0.38).lerp(Color(0.6, 0.52, 0.4), float(i) / 3.0))


func _bush(at: Vector3) -> StaticBody3D:
	## A low bush, solid and plain so a shy goblin can hide behind it.
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = Grey.LAYER_WORLD
	body.collision_mask = 0
	body.add_to_group("cover")
	add_child(body)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	shape.shape = sphere
	body.add_child(shape)
	Grey.mesh_sphere(body, Vector3.ZERO, 0.55, LEAF.lightened(0.08))
	return body


func _build_trellis() -> void:
	## A garden trellis on the left fence, taller than the fence, with a ledge across
	## the top. The cat climbs it; what she pushes off falls on the grass.
	var x := -8.86
	var z := -4.6
	for dz in [-0.95, 0.95]:
		Grey.mesh_box(self, Vector3(x, 1.15, z + dz), Vector3(0.1, 2.3, 0.1), WOOD.darkened(0.05))
	for i in 4:
		Grey.mesh_box(self, Vector3(x, 0.45 + float(i) * 0.55, z), Vector3(0.06, 0.06, 2.0),
			WOOD.lightened(0.06))
	for i in 5:
		Grey.mesh_box(self, Vector3(x + 0.03, 1.15, z - 0.8 + float(i) * 0.4), Vector3(0.05, 2.2, 0.05),
			WOOD.lightened(0.02))
	# the ledge across the top, and two braces under it
	Grey.mesh_box(self, Vector3(x + 0.14, 2.32, z), Vector3(0.5, 0.06, 2.1), WOOD.lightened(0.12))
	for dz in [-0.9, 0.9]:
		Grey.mesh_box(self, Vector3(x + 0.3, 2.14, z + dz), Vector3(0.06, 0.34, 0.06), WOOD.darkened(0.08))
	# a few pale leaves on the lattice, so it reads as a garden and not a ladder
	for i in 3:
		Grey.mesh_sphere(self, Vector3(x + 0.12, 0.6 + float(i) * 0.6, z - 0.5 + float(i) * 0.45),
			0.16, LEAF.lightened(0.1))
	# a crate for the cat to push off. The only sticker in the yard is the toad one, in
	# the grass at the end of the path.
	Destructible.make(self, _on_trellis(-5.15), SpellSpec.PropMaterial.WOOD,
		Vector3(0.3, 0.3, 0.3), Color(0.62, 0.46, 0.3), true)


func _on_trellis(z: float) -> Vector3:
	return Vector3(-8.72, 2.48, z)


func _build_loot() -> void:
	## The toad sticker rests on the third platform over the pit.
	var spot: Vector3 = platforms[TOAD_PLATFORM]
	toad_sticker = ComponentDrop.make(self, spot + Vector3(0.0, 0.5, 0.0),
		SpellSpec.Carrier.PINCH, SpellSpec.Twist.TOAD, Vector3.ZERO)


func _build_goblins() -> void:
	## Ten goblins in every part of the yard: three throwers before the low fence,
	## three shy goblins between the two fences, and four past the tall fence. Of those
	## last four, a skipping kid waits on the 8 m lawn before the pit, the flyer starts
	## on the first platform and hops from platform to platform, and two slingshot
	## sentries guard the gate across the pit.
	var spots := [
		Vector3(-3.2, 0.1, 1.0), Vector3(3.2, 0.1, 0.8), Vector3(0.6, 0.1, -0.8),
		Vector3(-2.8, 0.1, -3.4), Vector3(2.8, 0.1, -3.6), Vector3(4.6, 0.1, -6.6),
		Vector3(2.6, 0.1, -11.8), platforms[0] + Vector3(0.0, 0.1, 0.0),
		Vector3(4.2, 0.1, -32.5), Vector3(0.0, 0.1, -32.9),
	]
	var kinds := [
		Goblin.Kind.THROWER, Goblin.Kind.THROWER, Goblin.Kind.THROWER,
		Goblin.Kind.SHY, Goblin.Kind.SHY, Goblin.Kind.SHY,
		Goblin.Kind.SKIPPER, Goblin.Kind.FLYER,
		Goblin.Kind.SLINGSHOT, Goblin.Kind.SLINGSHOT,
	]
	for i in spots.size():
		var goblin := Goblin.new()
		goblin.kind = kinds[i]
		add_child(goblin)
		goblin.global_position = spots[i]
		# a long first throw, so the fences can be learned without a barrage
		goblin.throw_timer = 3.0
		goblin.throw_cooldown = 4.0
		if goblin.kind == Goblin.Kind.FLYER:
			# the flyer works the platforms, so the pit is his beat
			goblin.set_flight_route(platforms)
		if spots[i].z < PIT_FAR_Z:
			# the gate guards hold their post, so they do not walk into the pit
			goblin.sentry = true
		# a goblin past the tall fence that falls into the pit comes back to his spot
		if spots[i].z < TALL_FENCE_Z:
			goblin.has_return_spot = true
			goblin.return_spot = spots[i]
		_goblins.append(goblin)


func _physics_process(_delta: float) -> void:
	_update_checkpoint()


func _update_checkpoint() -> void:
	## Falling into the pit puts her back on the last platform she stood on, not at
	## the kitchen door.
	if player == null or not is_instance_valid(player) or not player.is_on_floor() or GameState.finished:
		return
	var p: Vector3 = player.global_position
	for platform in platforms:
		if absf(p.x - platform.x) < PLATFORM_HALF.x - 0.2 \
				and absf(p.z - platform.z) < PLATFORM_HALF.y - 0.2 \
				and absf(p.y - platform.y) < 0.2:
			GameState.set_checkpoint(Vector3(platform.x, platform.y + 0.1, platform.z))
			return
	if p.z < TALL_FENCE_Z and p.z > PIT_NEAR_Z:
		GameState.set_checkpoint(Vector3(0.0, 0.1, PIT_NEAR_Z + 0.8))
	elif p.z < PIT_FAR_Z and p.y > -0.5:
		GameState.set_checkpoint(Vector3(-2.0, 0.1, PIT_FAR_Z - 0.9))


func goblins_left() -> int:
	var left := 0
	for goblin in _goblins:
		if is_instance_valid(goblin) and not goblin.is_queued_for_deletion():
			left += 1
	return left


func _build_door() -> void:
	var back := Interact.new()
	back.text = "go back into the kitchen"
	back.reach = 1.9
	back.position = Vector3(0.0, 0.0, 4.4)
	add_child(back)
	back.used.connect(_go_kitchen)

	var gate := Interact.new()
	gate.text = "go out to the playground"
	gate.reach = 2.2
	gate.position = Vector3(0.0, 0.0, GATE_Z + 0.6)
	add_child(gate)
	gate.used.connect(_go_playground)


func _go_kitchen() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "kitchen")


func _go_playground() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "playground")


func _build_lights() -> void:
	## Night in the back yard: a cold moon fill high over the pit, warm light from the
	## kitchen door and four streetlamps along the fences.
	var moon_fill := OmniLight3D.new()
	moon_fill.position = Vector3(0.0, 4.0, -6.0)
	moon_fill.light_color = Night.MOON_COLOUR
	moon_fill.light_energy = 0.35
	moon_fill.omni_range = 22.0
	add_child(moon_fill)

	var door_light := OmniLight3D.new()
	door_light.position = Vector3(0.0, 2.2, 4.1)
	door_light.light_color = Color(1.0, 0.8, 0.55)
	door_light.light_energy = 1.3
	door_light.omni_range = 7.0
	add_child(door_light)

	LampPost.decor(self, Vector3(-7.6, 0.05, -0.6))
	LampPost.decor(self, Vector3(7.6, 0.05, -33.2))
	LampPost.decor(self, Vector3(7.6, 0.05, 3.0))
