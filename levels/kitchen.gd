class_name Kitchen extends Node3D
## Her kitchen, at the foot of the stairs. The soup is on the table: the second sticker
## of the chapter, and the one that turns a jar of glitter into a potion.
##
## A shelf sits over the sink, out of her reach. The cat climbs to it and works along
## it, and what she pushes off lands on the kitchen floor.

const LEVEL_ID := "kitchen"

const FLOOR := Color(0.47, 0.36, 0.27)
const WALL := Color(0.68, 0.62, 0.52)
const BEAM := Color(0.34, 0.26, 0.19)
const TABLE := Color(0.56, 0.40, 0.27)
const BOARD := Color(0.62, 0.46, 0.32)
const SOUP := Color(0.88, 0.62, 0.32)

## Where she stands when she comes down the stairs. Off to the left, so the staircase
## is not right beside the camera, and far enough in that the camera has room.
const ENTRY := Vector3(-1.2, 0.2, 2.2)
## Three goblins burst in once she takes the soup sticker from the bowl.
const SOUP_GOBLIN_SPOTS := [
	Vector3(-2.9, 0.1, -2.8),
	Vector3(2.9, 0.1, -3.2),
	Vector3(0.1, 0.1, -3.4),
]
const SOUP_GOBLIN_KINDS := [Goblin.Kind.THROWER, Goblin.Kind.SLINGSHOT, Goblin.Kind.THROWER]

var player: Girl
var soup_sticker: ComponentDrop

var _goblins: Array[Node3D] = []


func build(p_player: Girl) -> void:
	player = p_player
	_build_shell()
	_build_table()
	_build_counter()
	_build_sink_shelf()
	_build_stairs()
	_build_doors()
	_build_lights()


func _build_shell() -> void:
	Grey.static_box(self, Vector3(0.0, -0.1, 0.0), Vector3(10.4, 0.2, 9.6), FLOOR, Vector3.ZERO, "wood")
	for i in 10:
		var z := 4.2 - float(i) * 0.84
		Grey.mesh_box(self, Vector3(0.0, 0.004, z), Vector3(10.1, 0.008, 0.05), FLOOR.darkened(0.12), Vector3.ZERO, "wood")
	Grey.static_box(self, Vector3(0.0, 1.45, 4.7), Vector3(10.4, 3.1, 0.2), WALL)
	Grey.static_box(self, Vector3(-5.1, 1.45, 0.0), Vector3(0.2, 3.1, 9.6), WALL)
	Grey.static_box(self, Vector3(5.1, 1.45, 0.0), Vector3(0.2, 3.1, 9.6), WALL)
	Grey.static_box(self, Vector3(0.0, 1.45, -4.7), Vector3(10.4, 3.1, 0.2), WALL)
	Grey.static_box(self, Vector3(0.0, 3.0, 0.0), Vector3(10.4, 0.2, 9.6), BEAM, Vector3.ZERO, "wood")
	# a window over the sink, with the night sky beyond it. It stops below the shelf
	# line, so the board over the sink does not cut across the glass.
	Grey.mesh_box(self, Vector3(-5.0, 1.68, 1.6), Vector3(0.05, 0.74, 1.8),
		Color(0.42, 0.52, 0.62)).material_override = Grey.mat(Color(0.2, 0.27, 0.44), false, 0.9)
	Grey.mesh_box(self, Vector3(-4.96, 1.68, 1.6), Vector3(0.04, 0.86, 0.1), BEAM)
	Grey.mesh_box(self, Vector3(-4.96, 1.68, 1.6), Vector3(0.04, 0.1, 1.9), BEAM)


func _build_table() -> void:
	## A round kitchen table with a bowl of soup on it, right in front of the stairs.
	var at := Vector3(0.0, 0.0, 0.2)
	Grey.static_box(self, at + Vector3(0.0, 0.9, 0.0), Vector3(2.4, 0.12, 1.5), TABLE, Vector3.ZERO, "wood")
	Grey.mesh_cylinder(self, at + Vector3(0.0, 0.9, 0.0), 0.72, 0.06, Color(0.86, 0.82, 0.7))
	for side in [Vector2(-0.95, -0.55), Vector2(0.95, -0.55), Vector2(-0.95, 0.55), Vector2(0.95, 0.55)]:
		Grey.mesh_box(self, at + Vector3(side.x, 0.44, side.y), Vector3(0.12, 0.88, 0.12), BEAM)

	# the bowl, and the soup in it
	var bowl := at + Vector3(0.35, 0.99, 0.05)
	Grey.mesh_cylinder(self, bowl + Vector3(0.0, 0.09, 0.0), 0.32, 0.18, Color(0.9, 0.88, 0.8))
	Grey.mesh_cylinder(self, bowl + Vector3(0.0, 0.16, 0.0), 0.28, 0.04, SOUP)
	# alphabet letters floating in the soup, cut from paper
	for i in 5:
		var a := TAU * float(i) / 5.0
		Grey.mesh_box(self, bowl + Vector3(cos(a) * 0.16, 0.19, sin(a) * 0.16),
			Vector3(0.06, 0.01, 0.06), Color(0.92, 0.9, 0.8), Vector3(0.0, a, 0.0))
	# a spoon and a second chair, so the table is used
	Grey.mesh_cylinder(self, at + Vector3(-0.3, 0.96, 0.3), 0.04, 0.28, Color(0.8, 0.82, 0.84),
		Vector3(0.0, 0.0, 1.1))
	Grey.static_box(self, at + Vector3(-1.6, 0.45, 0.2), Vector3(0.5, 0.9, 0.5), TABLE)
	Grey.static_box(self, at + Vector3(-1.6, 0.94, 0.2), Vector3(0.5, 0.08, 0.5), TABLE.lightened(0.1))

	# the soup sticker sits in the bowl until she takes it
	soup_sticker = ComponentDrop.make(self, bowl + Vector3(0.0, 0.42, 0.0),
		SpellSpec.Carrier.ALPHABET_SOUP, -1, Vector3.ZERO)


func _build_counter() -> void:
	## A counter along the left wall, with a sink and a few jars on it.
	Grey.static_box(self, Vector3(-4.4, 0.45, 0.6), Vector3(1.0, 0.9, 5.2), TABLE.darkened(0.1))
	Grey.mesh_box(self, Vector3(-4.4, 0.92, 0.6), Vector3(1.1, 0.06, 5.3), Color(0.72, 0.68, 0.6))
	Grey.mesh_box(self, Vector3(-4.4, 0.95, 1.6), Vector3(0.7, 0.04, 1.0), Color(0.62, 0.66, 0.68))
	Grey.mesh_cylinder(self, Vector3(-4.4, 1.12, 1.2), 0.04, 0.34, Color(0.74, 0.76, 0.78))
	for i in 3:
		Grey.mesh_cylinder(self, Vector3(-4.5, 1.08, -1.2 + float(i) * 0.5), 0.09, 0.3,
			Color(0.6, 0.72, 0.58).lerp(Color(0.74, 0.6, 0.42), float(i) / 3.0))
	# a kettle
	Grey.mesh_sphere(self, Vector3(-4.4, 1.05, -2.4), 0.2, Color(0.55, 0.58, 0.6))
	Grey.mesh_cylinder(self, Vector3(-4.4, 1.25, -2.4), 0.06, 0.16, Color(0.4, 0.42, 0.44))


func _build_sink_shelf() -> void:
	## A board over the sink, above the window. She cannot reach it; the cat climbs the
	## counter and walks the board. Its things sit at the front edge, so a push sends
	## them over the counter and onto the floor.
	var z := 1.6
	Grey.mesh_box(self, Vector3(-4.52, 2.16, z), Vector3(0.86, 0.06, 2.1), BOARD)
	for dz in [-0.8, 0.8]:
		Grey.mesh_box(self, Vector3(-4.9, 1.94, z + dz), Vector3(0.08, 0.42, 0.08), BEAM)
		Grey.mesh_box(self, Vector3(-4.6, 2.06, z + dz), Vector3(0.6, 0.05, 0.08), BEAM)
	# a pot and a glass jar, for the cat to knock down
	Destructible.make(self, _on_sink_shelf(1.02), SpellSpec.PropMaterial.CERAMIC,
		Vector3(0.28, 0.3, 0.28), Color(0.66, 0.74, 0.62), true)
	Destructible.make(self, _on_sink_shelf(2.16), SpellSpec.PropMaterial.GLASS,
		Vector3(0.22, 0.28, 0.22), Color(0.74, 0.84, 0.82), true)
	# The only sticker the kitchen gives is the soup one, on the table. The cat still
	# works this board for the pot and the glass jar.


func _on_sink_shelf(z: float) -> Vector3:
	return Vector3(-4.24, 2.32, z)


func spawn_story_goblins() -> void:
	## Three goblins come in for the soup. None of them are pogo kids. The flag lives in
	## GameState, so coming back into the kitchen does not spawn them again.
	if GameState.soup_goblins_spawned:
		return
	GameState.soup_goblins_spawned = true
	_spawn_soup_goblins()


func _spawn_soup_goblins() -> void:
	for i in SOUP_GOBLIN_SPOTS.size():
		var goblin := Goblin.new()
		goblin.kind = SOUP_GOBLIN_KINDS[i]
		add_child(goblin)
		goblin.global_position = SOUP_GOBLIN_SPOTS[i]
		goblin.throw_timer = 2.0
		goblin.throw_cooldown = 4.0
		_goblins.append(goblin)


func goblins_left() -> int:
	var left := 0
	for goblin in _goblins:
		if is_instance_valid(goblin) and not goblin.is_queued_for_deletion():
			left += 1
	return left


func _build_stairs() -> void:
	## Up to the hallway, in the back-right corner. The stairs are the way she came in.
	var root := Node3D.new()
	root.name = "Stairs"
	add_child(root)
	# a closed block under the steps, so the staircase reads as solid from the kitchen
	Grey.static_box(root, Vector3(3.4, 0.7, 3.0), Vector3(2.0, 1.4, 2.2), TABLE.darkened(0.2))
	for i in 6:
		Grey.static_box(root, Vector3(3.4, 0.14 + float(i) * 0.28, 4.0 - float(i) * 0.4),
			Vector3(2.0, 0.28, 0.42), TABLE.darkened(0.12))
	Grey.mesh_box(root, Vector3(3.4, 1.9, 1.55), Vector3(1.1, 2.0, 0.12), BEAM)
	Grey.mesh_sphere(root, Vector3(2.95, 1.0, 1.48), 0.045, Color(0.85, 0.72, 0.35))


func _build_doors() -> void:
	var up := Interact.new()
	up.text = "go up to the hallway"
	up.reach = 2.0
	up.position = Vector3(3.4, 0.0, 1.2)
	add_child(up)
	up.used.connect(_go_hallway)

	# the back door, out to the yard
	Grey.mesh_box(self, Vector3(2.4, 1.05, -4.58), Vector3(1.2, 2.1, 0.12), BEAM)
	Grey.mesh_sphere(self, Vector3(1.9, 1.0, -4.5), 0.045, Color(0.85, 0.72, 0.35))
	var out := Interact.new()
	out.text = "go out to the back yard"
	out.reach = 1.9
	out.position = Vector3(2.4, 0.0, -4.1)
	add_child(out)
	out.used.connect(_go_yard)


func _go_hallway() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "hallway")


func _go_yard() -> void:
	var router := get_tree().get_first_node_in_group("room_router")
	if router != null and router.has_method("enter_room"):
		router.call("enter_room", "backyard")


func _build_lights() -> void:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.5, 0.6)
	lamp.light_color = Color(1.0, 0.86, 0.64)
	lamp.light_energy = 1.6
	lamp.omni_range = 11.0
	lamp.shadow_enabled = true
	lamp.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	add_child(lamp)

	var door := OmniLight3D.new()
	door.position = Vector3(2.4, 2.0, -4.0)
	door.light_color = Color(0.9, 0.94, 0.8)
	door.light_energy = 0.8
	door.omni_range = 4.0
	add_child(door)
