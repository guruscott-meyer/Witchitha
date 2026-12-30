class_name Miasma extends Node3D
## A cloud of sick air. Any monster or the witch that stands in it gets sick for a few
## seconds. A sick monster moves slower and attacks less often, and a sick witch
## moves and casts slower. It has no collision.

## How long a monster stays sick after leaving the cloud.
const SICK_TIME := 6.0
## How far above the cloud a monster may be and still breathe it in.
const SICK_HEIGHT := 1.6
## How often the cloud looks for monsters in it, in seconds.
const CHECK_TIME := 0.12
const SCENE := preload("res://scenes/props/miasma.tscn")

var radius := 2.0
var _check := 0.0
var _scene_root: Node3D


static func make(parent: Node, pos: Vector3, p_radius: float = 2.0) -> Miasma:
	var miasma := Miasma.new()
	miasma.radius = p_radius
	parent.add_child(miasma)
	miasma.global_position = pos
	return miasma


func _ready() -> void:
	add_to_group("miasma")
	# Three soft balls of green mist, flattened so they hug the floor. They live in
	# scenes/props/miasma.tscn at one metre of reach and stretch with this cloud's
	# radius: wider apart across the floor, and bigger in every direction.
	_scene_root = SCENE.instantiate() as Node3D
	add_child(_scene_root)
	for node in _scene_root.get_node("Visual").get_children():
		var blob := node as Node3D
		if blob != null:
			blob.scale *= radius
			blob.position.x *= radius
			blob.position.z *= radius
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not GameState.running or GameState.finished:
		return
	_check -= delta
	if _check > 0.0:
		return
	_check = CHECK_TIME
	for node in get_tree().get_nodes_in_group("monster"):
		var monster := node as BaseMonster
		if monster == null or monster.dead or not _in_cloud(monster.global_position):
			continue
		if monster.apply_poison(SICK_TIME) and not GameState.sick_hint_shown:
			GameState.sick_hint_shown = true
			GameState.toast.emit("Sick monsters move slower and attack less often!")
	var girl := get_tree().get_first_node_in_group("player") as Girl
	if girl != null and _in_cloud(girl.global_position):
		var was_well := girl.poisoned <= 0.0
		girl.apply_poison(SICK_TIME)
		if was_well and not GameState.player_sick_hint_shown:
			GameState.player_sick_hint_shown = true
			GameState.toast.emit("You are sick! You move and cast slower.")


func _in_cloud(at: Vector3) -> bool:
	## True for a point inside the cloud's reach: wide, but only near the floor.
	var gap := Vector2(at.x - global_position.x, at.z - global_position.z).length()
	if gap > radius:
		return false
	return absf(at.y - global_position.y) <= SICK_HEIGHT
