class_name Backyard extends Node3D
## The back yard behind the kitchen. Two fences stand between her and the gate to the
## playground: a low one she can jump, and a tall one that needs the second jump.
##
## Goblins wait beyond the tall fence, with a toad sticker in the grass.
##
## A trellis stands against the left fence, with a ledge on top. She cannot reach it;
## the cat climbs it and knocks the things on the ledge down into the grass.

const LEVEL_ID := "backyard"

const GRASS := Color(0.32, 0.42, 0.24)
const TURF := Color(0.38, 0.48, 0.28)
const WOOD := Color(0.52, 0.38, 0.26)
const LEAF := Color(0.28, 0.42, 0.26)
const STONE := Color(0.62, 0.6, 0.54)

## The two fences, and the gate she has to reach.
const LOW_FENCE_Z := -2.0
const LOW_FENCE_HEIGHT := 0.6
const TALL_FENCE_Z := -8.0
const TALL_FENCE_HEIGHT := 1.45
const GATE_Z := -30.0

## Where she stands when she comes out of the kitchen.
const ENTRY := Vector3(0.0, 0.2, 2.0)

var player: Girl
var toad_sticker: ComponentDrop

var _goblins: Array[Node3D] = []


func build(p_player: Girl) -> void:
	player = p_player
	_build_ground()
	_build_house_wall()
	_build_fences()
	_build_plants()
	_build_trellis()
	_build_loot()
	_build_goblins()
	_build_door()
	_build_lights()


func _build_ground() -> void:
	Grey.static_box(self, Vector3(0.0, -0.5, -13.0), Vector3(18.4, 1.0, 36.0), GRASS)
	Grey.mesh_box(self, Vector3(0.0, 0.005, -13.0), Vector3(8.0, 0.01, 34.0), TURF)
	# a path of slabs from the kitchen door to the gate
	for i in 15:
		Grey.mesh_box(self, Vector3(sin(float(i) * 0.7) * 0.6, 0.02, 2.0 - float(i) * 2.1),
			Vector3(1.8, 0.04, 1.2), STONE)


func _build_house_wall() -> void:
	## The kitchen wall she comes out of, with the door in it.
	Grey.static_box(self, Vector3(0.0, 1.6, 4.9), Vector3(18.4, 3.2, 0.3), Color(0.66, 0.6, 0.5))
	Grey.mesh_box(self, Vector3(0.0, 1.05, 4.72), Vector3(1.2, 2.1, 0.12), WOOD.darkened(0.15))
	Grey.mesh_sphere(self, Vector3(0.44, 1.0, 4.64), 0.045, Color(0.85, 0.72, 0.35))
	# a window, and the roof edge
	Grey.mesh_box(self, Vector3(3.2, 1.9, 4.72), Vector3(1.6, 1.0, 0.06), Color(0.4, 0.5, 0.6))
	Grey.mesh_box(self, Vector3(-3.4, 1.9, 4.72), Vector3(1.6, 1.0, 0.06), Color(0.4, 0.5, 0.6))
	Grey.mesh_box(self, Vector3(0.0, 3.35, 4.9), Vector3(18.4, 0.24, 0.6), WOOD.darkened(0.2))


func _build_fences() -> void:
	## The yard fences. The two across the path are the ones she has to jump; the low one
	## is one jump, the tall one is two.
	Grey.static_box(self, Vector3(0.0, LOW_FENCE_HEIGHT * 0.5, LOW_FENCE_Z),
		Vector3(18.0, LOW_FENCE_HEIGHT, 0.16), WOOD)
	Grey.mesh_box(self, Vector3(0.0, LOW_FENCE_HEIGHT - 0.06, LOW_FENCE_Z), Vector3(18.0, 0.1, 0.22),
		WOOD.lightened(0.1))
	for i in 12:
		Grey.mesh_box(self, Vector3(-8.2 + float(i) * 1.5, LOW_FENCE_HEIGHT * 0.5, LOW_FENCE_Z + 0.11),
			Vector3(0.1, LOW_FENCE_HEIGHT, 0.05), WOOD.darkened(0.15))

	Grey.static_box(self, Vector3(0.0, TALL_FENCE_HEIGHT * 0.5, TALL_FENCE_Z),
		Vector3(18.0, TALL_FENCE_HEIGHT, 0.16), WOOD.darkened(0.08))
	for rail in 2:
		Grey.mesh_box(self, Vector3(0.0, 0.55 + float(rail) * 0.6, TALL_FENCE_Z + 0.11),
			Vector3(18.0, 0.1, 0.05), WOOD.lightened(0.08))
	for i in 12:
		Grey.mesh_box(self, Vector3(-8.2 + float(i) * 1.5, TALL_FENCE_HEIGHT * 0.5, TALL_FENCE_Z + 0.11),
			Vector3(0.1, TALL_FENCE_HEIGHT, 0.05), WOOD.darkened(0.18))

	# the side fences, and the far fence with the gate in it
	for x in [-9.1, 9.1]:
		Grey.static_box(self, Vector3(x, 0.9, -13.0), Vector3(0.16, 1.8, 36.0), WOOD.darkened(0.1))
	# the far fence, in two pieces with the gate between them
	Grey.static_box(self, Vector3(-5.3, 0.9, GATE_Z), Vector3(7.6, 1.8, 0.16), WOOD.darkened(0.1))
	Grey.static_box(self, Vector3(5.3, 0.9, GATE_Z), Vector3(7.6, 1.8, 0.16), WOOD.darkened(0.1))
	# the gate itself, with a gap under the latch so it reads as a way out
	Grey.mesh_box(self, Vector3(0.0, 0.9, GATE_Z + 0.02), Vector3(2.4, 1.7, 0.1), WOOD.lightened(0.12))
	Grey.mesh_box(self, Vector3(0.0, 1.5, GATE_Z + 0.09), Vector3(2.5, 0.12, 0.1), WOOD.darkened(0.2))
	Grey.label(self, "playground", Vector3(0.0, 2.5, GATE_Z + 0.3), 40, Color(1, 0.94, 0.8))


func _build_plants() -> void:
	## A few trees and bushes, so the yard has cover and depth.
	var trees := [Vector3(-6.2, 0.0, -12.0), Vector3(6.4, 0.0, -18.0), Vector3(-5.6, 0.0, -24.5)]
	for at in trees:
		Grey.static_box(self, at + Vector3(0.0, 1.4, 0.0), Vector3(0.5, 2.8, 0.5), WOOD.darkened(0.2))
		Grey.mesh_sphere(self, at + Vector3(0.0, 3.3, 0.0), 1.8, LEAF)
		Grey.mesh_sphere(self, at + Vector3(0.7, 2.9, 0.4), 1.2, LEAF.lightened(0.06))
		Grey.mesh_sphere(self, at + Vector3(-0.8, 3.0, -0.3), 1.1, LEAF.darkened(0.05))
	for i in 5:
		var at := Vector3(-7.0 + float(i) * 3.4, 0.0, -5.0 - float(i % 2) * 1.2)
		Grey.mesh_sphere(self, at + Vector3(0.0, 0.4, 0.0), 0.55, LEAF.lightened(0.08))
	# a few pots by the house, for something to break
	for i in 3:
		Destructible.make(self, Vector3(-2.6 + float(i) * 0.9, 0.24, 3.8),
			SpellSpec.PropMaterial.CERAMIC, Vector3(0.36, 0.46, 0.36),
			Color(0.82, 0.5, 0.38).lerp(Color(0.6, 0.52, 0.4), float(i) / 3.0))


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
	## The toad sticker waits in the grass past the tall fence.
	toad_sticker = ComponentDrop.make(self, Vector3(1.2, 0.5, -21.0),
		SpellSpec.Carrier.PINCH, SpellSpec.Twist.TOAD, Vector3.ZERO)


func _build_goblins() -> void:
	## Goblins in every part of the yard: three before the low fence, three between the
	## two fences, and three past the tall fence. No pogo kids this early.
	var spots := [
		Vector3(-3.2, 0.1, 1.0), Vector3(3.2, 0.1, 0.8), Vector3(0.6, 0.1, -0.8),
		Vector3(-2.8, 0.1, -3.4), Vector3(2.8, 0.1, -3.6), Vector3(4.6, 0.1, -6.6),
		Vector3(2.4, 0.1, -13.0), Vector3(-2.6, 0.1, -16.0), Vector3(1.1, 0.1, -19.0),
	]
	var kinds := [
		Goblin.Kind.THROWER, Goblin.Kind.THROWER, Goblin.Kind.THROWER,
		Goblin.Kind.THROWER, Goblin.Kind.SLINGSHOT, Goblin.Kind.THROWER,
		Goblin.Kind.THROWER, Goblin.Kind.THROWER, Goblin.Kind.SLINGSHOT,
	]
	for i in spots.size():
		var goblin := Goblin.new()
		goblin.kind = kinds[i]
		add_child(goblin)
		goblin.global_position = spots[i]
		# a long first throw, so the fences can be learned without a barrage
		goblin.throw_timer = 3.0
		goblin.throw_cooldown = 4.0
		_goblins.append(goblin)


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
	var sun_fill := OmniLight3D.new()
	sun_fill.position = Vector3(0.0, 4.0, -6.0)
	sun_fill.light_color = Color(1.0, 0.9, 0.72)
	sun_fill.light_energy = 0.7
	sun_fill.omni_range = 18.0
	add_child(sun_fill)

	var door_light := OmniLight3D.new()
	door_light.position = Vector3(0.0, 2.2, 4.1)
	door_light.light_color = Color(1.0, 0.8, 0.55)
	door_light.light_energy = 1.0
	door_light.omni_range = 5.0
	add_child(door_light)
