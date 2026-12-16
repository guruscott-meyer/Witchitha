class_name Bedroom extends Node3D
## Her room. The big black cauldron stands in the middle, the bed is in the corner,
## and the wardrobe on the left wall opens the clothes screen. The chalk circle in the
## corner starts a practice fight, so she can try a new outfit and a new spell against
## monsters without walking back out to the yard.
##
## The room pays its own dress and hat when every enemy of the practice fight is a toad.
## A fight that leaves some of them as people pays nothing, the same rule as the yard.

const LEVEL_ID := "bedroom"
const CIRCLE := Vector3(3.2, 0.0, -2.2)
## The practice fight: three goblins and one ogre who goes down faster than the
## grown ones in the yard.
const TRIAL_GOBLINS := 3
const PRACTICE_OGRE_HP := 60.0

const FLOOR := Color(0.44, 0.31, 0.23)
const WALL := Color(0.56, 0.48, 0.44)
const BEAM := Color(0.34, 0.25, 0.19)
const BLACK := Color(0.08, 0.08, 0.1)
const BREW := Color(0.34, 0.66, 0.32)

var player: Girl

var _spawn_root: Node3D
var _bubbles: Array[MeshInstance3D] = []
var _flames: Array[MeshInstance3D] = []
var _brew: MeshInstance3D
var _fire_light: OmniLight3D
var _circle_interact: Interact
var _time := 0.0

var _spawned := 0
var _toads_from := 0
var _trial_running := false
var _cleared := false


func build(p_player: Girl) -> void:
	player = p_player
	_toads_from = GameState.toads_made
	_spawn_root = Node3D.new()
	_spawn_root.name = "Spawned"
	add_child(_spawn_root)
	_build_shell()
	_build_bed()
	_build_wardrobe()
	_build_mirror()
	_build_cauldron()
	_build_shelf()
	_build_hat_stand()
	_build_circle()
	_build_door()
	_build_lights()


## ------------------------------------------------------------------ the room

func _build_shell() -> void:
	Grey.static_box(self, Vector3(0.0, -0.1, 0.0), Vector3(12.4, 0.2, 10.4), FLOOR)
	# floorboards, so the floor reads as a wooden room and not a slab
	for i in 12:
		var z := -4.8 + float(i) * 0.86
		Grey.mesh_box(self, Vector3(0.0, 0.004, z), Vector3(12.1, 0.008, 0.05),
			FLOOR.darkened(0.12))
	Grey.static_box(self, Vector3(0.0, 1.5, -5.0), Vector3(12.2, 3.0, 0.2), WALL)
	Grey.static_box(self, Vector3(-6.0, 1.5, 0.0), Vector3(0.2, 3.0, 10.2), WALL)
	Grey.static_box(self, Vector3(6.0, 1.5, 0.0), Vector3(0.2, 3.0, 10.2), WALL)
	# the front wall, with the doorway she came in by
	Grey.static_box(self, Vector3(-3.35, 1.5, 5.0), Vector3(5.3, 3.0, 0.2), WALL)
	Grey.static_box(self, Vector3(3.35, 1.5, 5.0), Vector3(5.3, 3.0, 0.2), WALL)
	Grey.static_box(self, Vector3(0.0, 2.75, 5.0), Vector3(1.4, 0.5, 0.2), WALL)
	Grey.static_box(self, Vector3(0.0, 3.05, 0.0), Vector3(12.2, 0.2, 10.2), BEAM)
	for x in [-6.0, 6.0]:
		Grey.mesh_box(self, Vector3(x, 1.5, 5.0), Vector3(0.22, 3.0, 0.22), BEAM)
	Grey.mesh_box(self, Vector3(0.0, 3.0, -5.0), Vector3(12.2, 0.2, 0.22), BEAM)

	# the window in the back wall, with the moon beyond it
	Grey.mesh_box(self, Vector3(0.0, 1.9, -4.88), Vector3(2.3, 1.4, 0.05),
		Color(0.32, 0.4, 0.56))
	Grey.mesh_sphere(self, Vector3(0.3, 2.05, -5.06), 0.22, Color(0.96, 0.94, 0.8))
	for x in [-1.2, 0.0, 1.2]:
		Grey.mesh_box(self, Vector3(x, 1.9, -4.84), Vector3(0.1, 1.5, 0.06), BEAM)
	Grey.mesh_box(self, Vector3(0.0, 1.9, -4.84), Vector3(2.5, 0.1, 0.06), BEAM)
	Grey.mesh_box(self, Vector3(0.0, 1.18, -4.74), Vector3(2.7, 0.1, 0.28), BEAM)

	# the rug under the cauldron, with a worn ring round it
	Grey.mesh_cylinder(self, Vector3(0.0, 0.012, 0.0), 2.5, 0.02, Color(0.42, 0.22, 0.3))
	Grey.mesh_cylinder(self, Vector3(0.0, 0.014, 0.0), 2.2, 0.02, Color(0.5, 0.28, 0.36))


func _build_bed() -> void:
	var at := Vector3(-4.2, 0.0, -3.1)
	Grey.static_box(self, at + Vector3(0.0, 0.42, 0.0), Vector3(1.4, 0.16, 2.2), BEAM)
	Grey.mesh_box(self, at + Vector3(0.0, 0.53, 0.0), Vector3(1.3, 0.14, 2.05),
		Color(0.86, 0.83, 0.76))
	Grey.mesh_box(self, at + Vector3(0.0, 0.62, -0.72), Vector3(0.9, 0.12, 0.5),
		Color(0.95, 0.92, 0.86))
	Grey.mesh_box(self, at + Vector3(0.0, 0.66, 0.35), Vector3(1.32, 0.1, 1.3),
		Color(0.52, 0.36, 0.52))
	Grey.static_box(self, at + Vector3(0.0, 1.15, -1.12), Vector3(1.4, 1.2, 0.12), BEAM)
	Grey.mesh_box(self, at + Vector3(0.0, 1.68, -1.12), Vector3(0.1, 0.06, 0.1),
		Color(0.85, 0.72, 0.35))


func _build_wardrobe() -> void:
	var at := Vector3(-5.55, 0.0, 1.6)
	Grey.static_box(self, at + Vector3(0.0, 1.1, 0.0), Vector3(0.7, 2.2, 1.7), BEAM)
	for z in [-0.43, 0.43]:
		Grey.mesh_box(self, at + Vector3(0.35, 1.15, z), Vector3(0.06, 1.9, 0.78),
			BEAM.lightened(0.1))
		Grey.mesh_sphere(self, at + Vector3(0.42, 1.1, z * 0.12), 0.035,
			Color(0.82, 0.68, 0.34))
	Grey.mesh_box(self, at + Vector3(0.0, 2.28, 0.0), Vector3(0.85, 0.16, 1.84),
		BEAM.darkened(0.1))
	Grey.mesh_box(self, at + Vector3(0.05, 1.5, 0.0), Vector3(0.06, 0.1, 0.06),
		Color(0.85, 0.72, 0.35))

	var clothes := Interact.new()
	clothes.text = "change clothes"
	clothes.reach = 2.1
	clothes.position = Vector3(-4.55, 0.0, 1.6)
	add_child(clothes)
	clothes.used.connect(_open_wardrobe)


func _build_mirror() -> void:
	## The mirror on the right wall. It changes her name and the cat's.
	var at := Vector3(5.86, 0.0, 0.8)
	Grey.static_box(self, at + Vector3(0.0, 1.6, 0.0), Vector3(0.1, 1.7, 1.06), BEAM)
	Grey.mesh_box(self, at + Vector3(-0.05, 1.6, 0.0), Vector3(0.02, 1.44, 0.82),
		Color(0.62, 0.72, 0.78))
	# a small shelf under it, with a candle and a comb
	Grey.mesh_box(self, at + Vector3(-0.18, 0.72, 0.0), Vector3(0.26, 0.06, 0.94),
		BEAM.lightened(0.12))
	Grey.mesh_cylinder(self, at + Vector3(-0.18, 0.81, 0.3), 0.05, 0.12,
		Color(0.92, 0.88, 0.72))
	Grey.mesh_box(self, at + Vector3(-0.18, 0.8, -0.26), Vector3(0.05, 0.1, 0.28),
		Color(0.62, 0.48, 0.34))

	var mirror := Interact.new()
	mirror.text = "look in the mirror"
	mirror.reach = 2.2
	mirror.position = Vector3(4.9, 0.0, 0.8)
	add_child(mirror)
	mirror.used.connect(_open_mirror)


func _build_cauldron() -> void:
	## Big and black, in the middle of the room, open at the top, with green brew
	## in it. No lid: a ring round the mouth and a dark inside you can see into.
	var wall := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.bottom_radius = 0.62
	tube.top_radius = 0.95
	tube.height = 1.06
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 20
	wall.mesh = tube
	# both sides show, so the inside of the pot is a wall and not a hole
	var black_both: StandardMaterial3D = Grey.mat(BLACK).duplicate()
	black_both.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = black_both
	wall.position = Vector3(0.0, 0.59, 0.0)
	add_child(wall)

	# the rim is a ring, so the mouth stays open
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.02
	torus.rings = 20
	torus.ring_segments = 8
	rim.mesh = torus
	rim.material_override = Grey.mat(BLACK.darkened(0.15))
	rim.position = Vector3(0.0, 1.13, 0.0)
	add_child(rim)

	# the floor inside, so nothing shows through under the brew
	Grey.mesh_cylinder(self, Vector3(0.0, 0.8, 0.0), 0.84, 0.04, BLACK.darkened(0.35))
	# the brew, a hand's width below the rim
	_brew = Grey.mesh_cylinder(self, Vector3(0.0, 0.98, 0.0), 0.86, 0.04, BREW)
	# three stubby legs, and a ring of stones so the fire sits inside it
	for i in 3:
		var a := TAU * float(i) / 3.0
		Grey.mesh_cylinder(self, Vector3(cos(a) * 0.7, 0.25, sin(a) * 0.7), 0.09, 0.5,
			BLACK, Vector3(0.3 * cos(a), 0.0, -0.3 * sin(a)))
	for i in 10:
		var a := TAU * float(i) / 10.0
		Grey.mesh_sphere(self, Vector3(cos(a) * 1.25, 0.06, sin(a) * 1.25), 0.14,
			Color(0.32, 0.31, 0.3))
	# two handles on the rim
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		Grey.mesh_box(self, Vector3(side_f * 0.98, 1.05, 0.0), Vector3(0.16, 0.1, 0.3),
			BLACK.darkened(0.1))

	# the fire under it: a few logs and two low flames
	for i in 3:
		var a := TAU * float(i) / 3.0
		Grey.mesh_cylinder(self, Vector3(cos(a) * 0.4, 0.1, sin(a) * 0.4), 0.07, 0.7,
			Color(0.36, 0.24, 0.16), Vector3(PI * 0.5, a, 0.0))
	for i in 4:
		var a := TAU * float(i) / 4.0
		var flame := Grey.mesh_sphere(self, Vector3(cos(a) * 0.42, 0.18, sin(a) * 0.42),
			0.12, Color(0.95, 0.55, 0.2))
		flame.scale = Vector3(0.8, 1.8, 0.8)
		_flames.append(flame)
	# the bubbles in the brew
	for i in 7:
		var a := TAU * float(i) / 7.0
		var bubble := Grey.mesh_sphere(self,
			Vector3(cos(a) * 0.5, 0.99, sin(a) * 0.5), 0.07, BREW.lightened(0.25))
		_bubbles.append(bubble)


func _build_shelf() -> void:
	## A cluttered shelf of jars and books: the room is lived in.
	var at := Vector3(5.62, 0.0, -3.4)
	Grey.static_box(self, at + Vector3(0.0, 1.3, 0.0), Vector3(0.2, 2.6, 2.6), BEAM)
	for i in 3:
		Grey.mesh_box(self, at + Vector3(-0.12, 0.5 + float(i) * 0.62, 0.0),
			Vector3(0.28, 0.06, 2.4), BEAM.lightened(0.1))
	for i in 8:
		var z := -4.3 + float(i) * 0.32
		var y := 0.68 if i < 4 else 1.3
		if i < 5:
			Grey.mesh_cylinder(self, Vector3(5.45, y + 0.15, z), 0.08, 0.3,
				Color(0.62, 0.72, 0.6).lerp(Color(0.72, 0.55, 0.7), float(i) / 8.0))
		else:
			Grey.mesh_box(self, Vector3(5.45, y + 0.11, z), Vector3(0.16, 0.24, 0.09),
				Color(0.5, 0.32, 0.3).lerp(Color(0.3, 0.4, 0.45), float(i) / 8.0))


func _build_hat_stand() -> void:
	var at := Vector3(-4.9, 0.0, 3.2)
	Grey.mesh_cylinder(self, at + Vector3(0.0, 0.8, 0.0), 0.05, 1.6, BEAM)
	Grey.mesh_cylinder(self, at + Vector3(0.0, 0.03, 0.0), 0.3, 0.06, BEAM)
	for i in 3:
		var a := TAU * float(i) / 3.0
		Grey.mesh_cylinder(self, at + Vector3(cos(a) * 0.12, 1.45, sin(a) * 0.12), 0.02,
			0.3, BEAM, Vector3(0.9 * cos(a), 0.0, -0.9 * sin(a)))
	var spare := Grey.mesh_cylinder(self, at + Vector3(0.0, 1.72, 0.0), 0.16, 0.1,
		Color(0.3, 0.2, 0.4))
	spare.scale = Vector3(1.0, 0.4, 1.0)


func _build_circle() -> void:
	## The chalk circle. Use it to bring out monsters and test a spell on them.
	Grey.mesh_cylinder(self, CIRCLE + Vector3(0.0, 0.02, 0.0), 1.5, 0.02,
		Color(0.26, 0.2, 0.34))
	Grey.mesh_cylinder(self, CIRCLE + Vector3(0.0, 0.025, 0.0), 1.32, 0.02,
		Color(0.32, 0.25, 0.4))
	for i in 10:
		var a := TAU * float(i) / 10.0
		Grey.mesh_box(self, CIRCLE + Vector3(cos(a) * 1.4, 0.035, sin(a) * 1.4),
			Vector3(0.22, 0.01, 0.04), Color(0.9, 0.86, 0.7), Vector3(0.0, -a, 0.0))

	_circle_interact = Interact.new()
	_circle_interact.text = "test myself against monsters"
	_circle_interact.reach = 2.2
	_circle_interact.position = CIRCLE + Vector3(0.0, 0.0, 1.9)
	add_child(_circle_interact)
	_circle_interact.used.connect(_start_trial)


func _build_door() -> void:
	## The way out to the upstairs hall, through the doorway she came in by.
	Grey.mesh_box(self, Vector3(0.0, 0.012, 4.2), Vector3(1.3, 0.02, 0.9),
		Color(0.36, 0.3, 0.26))
	var door := Interact.new()
	door.text = "go out to the hallway"
	door.reach = 1.6
	door.position = Vector3(0.0, 0.0, 4.7)
	add_child(door)
	door.used.connect(_leave_room)


func _build_lights() -> void:
	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(0.0, 0.5, 0.0)
	_fire_light.light_color = Color(0.5, 0.9, 0.4)
	_fire_light.light_energy = 1.6
	_fire_light.omni_range = 5.0
	add_child(_fire_light)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.6, 1.5)
	lamp.light_color = Color(1.0, 0.82, 0.58)
	lamp.light_energy = 1.1
	lamp.omni_range = 8.0
	add_child(lamp)


## ------------------------------------------------------------------ the practice fight

func _start_trial() -> void:
	if _trial_running:
		return
	if not get_tree().get_nodes_in_group("monster").is_empty():
		GameState.toast.emit("Finish the fight you started first.")
		return
	_trial_running = true
	_cleared = false
	_spawned = 0
	_toads_from = GameState.toads_made
	var kinds: Array[int] = [Goblin.Kind.POGO, Goblin.Kind.FLYER, Goblin.Kind.LEADER]
	for i in TRIAL_GOBLINS:
		var a := TAU * float(i) / float(TRIAL_GOBLINS + 1)
		var goblin := Goblin.new()
		goblin.kind = kinds[i]
		_spawn_root.add_child(goblin)
		goblin.global_position = CIRCLE + Vector3(cos(a), 0.0, sin(a)) * 1.1 + Vector3.UP * 0.1
		_spawned += 1
	var ogre := Ogre.new()
	_spawn_root.add_child(ogre)
	ogre.global_position = CIRCLE + Vector3(0.0, 0.1, -1.0)
	ogre.max_hp = PRACTICE_OGRE_HP
	ogre.hp = PRACTICE_OGRE_HP
	_spawned += 1
	GameState.toast.emit("A practice fight. Toad every one of them.")


func _check_all_toaded() -> void:
	if _cleared or not _trial_running or _spawned <= 0:
		return
	if not get_tree().get_nodes_in_group("monster").is_empty():
		return
	_cleared = true
	_trial_running = false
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


func _process(delta: float) -> void:
	_time += delta
	# the brew breathes and the bubbles come up through it
	if _brew != null:
		_brew.position.y = 0.98 + sin(_time * 1.4) * 0.012
	for i in _bubbles.size():
		var bubble := _bubbles[i]
		var phase := _time * 1.6 + float(i) * 1.3
		var rise := fmod(phase, 2.2) / 2.2
		var a := TAU * float(i) / float(_bubbles.size())
		var radius := 0.5 - rise * 0.2
		bubble.position = Vector3(cos(a) * radius, 0.99 + rise * 0.1, sin(a) * radius)
		bubble.scale = Vector3.ONE * (0.5 + rise * 0.7)
	for i in _flames.size():
		var flame := _flames[i]
		var a := TAU * float(i) / float(_flames.size())
		flame.position = Vector3(cos(a) * 0.42, 0.18 + sin(_time * 7.0 + float(i)) * 0.03,
			sin(a) * 0.42)
		flame.scale = Vector3(0.8, 1.5 + sin(_time * 9.0 + float(i) * 1.7) * 0.35, 0.8)
	if _fire_light != null:
		_fire_light.light_energy = 1.4 + sin(_time * 8.0) * 0.25
	if _circle_interact != null:
		_circle_interact.enabled = not _trial_running
	_check_all_toaded()


## ------------------------------------------------------------------ doors

func _open_wardrobe() -> void:
	var screen := get_tree().get_first_node_in_group("wardrobe_screen")
	if screen != null and screen.has_method("open"):
		screen.call("open")


func _open_mirror() -> void:
	var screen := get_tree().get_first_node_in_group("mirror_screen")
	if screen != null and screen.has_method("open"):
		screen.call("open")


func _leave_room() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "hallway")
