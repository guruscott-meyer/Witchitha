class_name Puddle extends Node3D
## A shallow puddle on the floor. Any monster that stands in it gets wet for a few
## seconds, and a Yellow hit on a wet monster does double damage. It has no collision:
## she and the monsters walk straight through it.

## How long a monster stays wet after leaving the puddle.
const WET_TIME := 5.0
## How far above the puddle a monster may be and still stand in it.
const WET_HEIGHT := 1.2
## How often the puddle looks for monsters in it, in seconds.
const CHECK_TIME := 0.12

var radius := 1.4
var _check := 0.0


static func make(parent: Node, pos: Vector3, p_radius: float = 1.4) -> Puddle:
	var puddle := Puddle.new()
	puddle.radius = p_radius
	parent.add_child(puddle)
	puddle.global_position = pos
	return puddle


func _ready() -> void:
	add_to_group("puddle")
	# Flat blue discs: a wide base with two lighter patches, so it reads as water on
	# the floor and not as a hole.
	Grey.mesh_cylinder(self, Vector3(0, 0.025, 0), radius, 0.03, Color(0.36, 0.58, 0.72))
	Grey.mesh_cylinder(self, Vector3(0.12 * radius, 0.04, 0.08 * radius), radius * 0.55, 0.012, Color(0.5, 0.72, 0.84))
	Grey.mesh_cylinder(self, Vector3(-0.34 * radius, 0.04, -0.22 * radius), radius * 0.22, 0.012, Color(0.56, 0.78, 0.88))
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
		if monster == null or monster.dead:
			continue
		var gap := Vector2(monster.global_position.x - global_position.x,
			monster.global_position.z - global_position.z).length()
		if gap > radius + 0.25:
			continue
		if absf(monster.global_position.y - global_position.y) > WET_HEIGHT:
			continue
		if monster.apply_wet(WET_TIME) and not GameState.puddle_hint_shown:
			GameState.puddle_hint_shown = true
			GameState.toast.emit("Wet monsters take double damage from Yellow!")
