class_name Toad extends CharacterBody3D
## §8.3: a toad stays a toad. It hops about harmlessly, knocks props over, and gives
## the cat something to chase. Capped in number and on a slower tick (§14.6).
##
## It has two modes. Passive is a toad left alone: it hops about, croaks now and then,
## and catches flies. Defensive is a toad that has seen the cat: it turns, jumps away in
## long jumps and stays out of reach until it has lost the cat again. The first toad to
## see the cat lets out a long, loud croak, and every toad in earshot goes defensive
## with it.

const MAX_TOADS := 40
## Each chapter caps how many toads it holds. A new toad past the cap makes the
## oldest toad in the chapter vanish. A chapter not in this table uses MAX_TOADS.
const CHAPTER_LIMITS := {
	"playground": 20,
}
static var chapter_limit := MAX_TOADS
## Spawn order, so the limit always removes the oldest toad. The group order is not
## promised, so the number is kept on the toad itself.
static var _next_order := 0
var _order := 0
const HOP_INTERVAL := 1.3
## Now and then a hop comes with a croak, so a crowd of toads is heard as well as seen.
## The gap stops a toad croaking on every hop it takes.
const CROAK_CHANCE := 0.45
const CROAK_GAP := 1.2

## The only two modes. See the note at the top.
enum Mode { PASSIVE, DEFENSIVE }

## How far a toad sees the cat, and how long it stays wary after the last sighting.
const CAT_SIGHT := 4.0
const WARY_TIME := 6.0
## The alarm. One toad raises it, and every toad within earshot goes defensive too.
const ALERT_RANGE := 12.0
## A toad raises the alarm at most this often, so a crowd does not croak in a chain.
const ALERT_GAP := 8.0
## The jump away is longer and faster than a hop, so it reads as a jump, not a hop.
const FLEE_SPEED := 3.0
const FLEE_LIFT := 2.6
const FLEE_PAUSE_MIN := 0.35
const FLEE_PAUSE_MAX := 0.75
## A toad the cat has landed beside throws itself clear.
const PANIC_SPEED := 4.2
const PANIC_LIFT := 3.4

## Flies. A toad sees a swarm this far off, turns to it and shoots out its tongue. The
## flick is quick and the toad never walks to a fly: it only takes what passes near.
const FLY_SIGHT := 2.2
## A tongue longer than this reads as a straw, not a tongue, so a toad only takes a fly
## that comes close and never stretches past this.
const SNAP_REACH := 1.4
## How often a toad looks round for a swarm, so a lawn of forty is not a scan a frame.
const FLY_SCAN := 0.5
const SNAP_TIME := 0.22
const SNAP_GAP_MIN := 1.8
const SNAP_GAP_MAX := 4.5

var mode: int = Mode.PASSIVE
var _hop_timer := 0.0
var _croak_wait := 0.0
var _facing := 0.0
## Seconds left of being wary of the cat. Above zero means defensive.
var _wary := 0.0
var _alert_wait := 0.0
var _flee_timer := 0.0
var _cat: Node3D = null
var _body: MeshInstance3D
## The tongue: a hinge at the mouth with the tongue laid out along +Z, so one scale on
## Z is the whole flick out and back.
var _tongue: Node3D
var _snap_time := 0.0
var _snap_len := 0.0
var _snap_wait := 0.0
var _fly_scan := 0.0


static func set_chapter(which: String) -> void:
	## main.gd calls this when it builds a room, so the cap follows the chapter.
	chapter_limit = int(CHAPTER_LIMITS.get(which, MAX_TOADS))


static func spawn(parent: Node, point: Vector3) -> void:
	if parent == null:
		return
	var tree := Engine.get_main_loop() as SceneTree
	var existing: Array = tree.get_nodes_in_group("toad") if tree != null else []
	if existing.size() >= chapter_limit:
		var oldest: Toad = null
		for node in existing:
			var other := node as Toad
			if other != null and is_instance_valid(other) and (oldest == null or other._order < oldest._order):
				oldest = other
		if oldest != null:
			oldest.remove_from_group("toad")
			oldest.queue_free()
	var toad := Toad.new()
	toad._order = _next_order
	_next_order += 1
	parent.add_child(toad)
	toad.global_position = point + Vector3.UP * 0.1


func _ready() -> void:
	add_to_group("toad")
	add_to_group("monster_adjacent")
	collision_layer = 0
	collision_mask = Grey.LAYER_WORLD
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.12
	capsule.height = 0.22
	shape.shape = capsule
	shape.position.y = 0.11
	add_child(shape)

	var colour := Color(0.45, 0.66, 0.36).lightened(SeedRNG.randf_range(-0.12, 0.12))
	_body = Grey.mesh_sphere(self, Vector3(0, 0.11, 0), 0.13, colour)
	_body.scale = Vector3(1.15, 0.75, 1.25)
	# Eyes sit on +Z: the hop turns +Z along the jump, so the eyes lead, as the girl,
	# the cat and the goblin do.
	Grey.mesh_sphere(self, Vector3(-0.05, 0.2, 0.1), 0.03, Color(0.9, 0.9, 0.75))
	Grey.mesh_sphere(self, Vector3(0.05, 0.2, 0.1), 0.03, Color(0.9, 0.9, 0.75))
	# The tongue. It sits at the front of the head, and the mesh runs out from the hinge
	# so the tip reaches whatever the tongue is pointed at.
	_tongue = Node3D.new()
	_tongue.position = Vector3(0.0, 0.13, 0.12)
	_tongue.visible = false
	add_child(_tongue)
	Grey.mesh_box(_tongue, Vector3(0.0, 0.0, 0.5), Vector3(0.03, 0.018, 1.0), Color(0.84, 0.42, 0.48))
	Grey.mesh_sphere(_tongue, Vector3(0.0, 0.0, 1.0), 0.022, Color(0.9, 0.5, 0.55))
	_cat = get_tree().get_first_node_in_group("cat") as Node3D
	_hop_timer = SeedRNG.randf_range(0.2, HOP_INTERVAL)
	_snap_wait = SeedRNG.randf_range(0.0, SNAP_GAP_MAX)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 26.0 * delta
	velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)

	_hop_timer -= delta
	_croak_wait = maxf(_croak_wait - delta, 0.0)
	_alert_wait = maxf(_alert_wait - delta, 0.0)
	_flee_timer = maxf(_flee_timer - delta, 0.0)
	_wary = maxf(_wary - delta, 0.0)
	if _sees_cat():
		_wary = WARY_TIME
		_alert()
	mode = Mode.DEFENSIVE if _wary > 0.0 else Mode.PASSIVE
	if mode == Mode.DEFENSIVE:
		_stop_snap()
		_flee()
	else:
		_snap(delta)
		_hop()

	move_and_slide()


func _sees_cat() -> bool:
	## The cat is the one danger a toad knows.
	if _cat == null or not is_instance_valid(_cat):
		_cat = get_tree().get_first_node_in_group("cat") as Node3D
		if _cat == null:
			return false
	return _cat.global_position.distance_to(global_position) < CAT_SIGHT


func _alert() -> void:
	## The long croak of a toad that has seen the cat. Every toad within earshot turns
	## and runs with it, so one sighting scatters a whole crowd.
	if _alert_wait > 0.0:
		return
	_alert_wait = ALERT_GAP
	DestructionManager.croak_alert(global_position + Vector3.UP * 0.15)
	for node in get_tree().get_nodes_in_group("toad"):
		var other := node as Toad
		if other == null or other == self:
			continue
		if other.global_position.distance_to(global_position) < ALERT_RANGE:
			other.warn()


func warn() -> void:
	## A neighbour has called the alarm: go defensive now, without seeing the cat.
	_wary = maxf(_wary, WARY_TIME)
	mode = Mode.DEFENSIVE
	_flee_timer = minf(_flee_timer, 0.05)


func _flee() -> void:
	## Turn away from the cat and jump. She lands, looks round, and jumps again, so
	## every landing is a pause the cat can use.
	if _cat != null and is_instance_valid(_cat):
		var away := global_position - _cat.global_position
		away.y = 0.0
		if away.length_squared() > 0.0004:
			_facing = atan2(away.x, away.z) + SeedRNG.randf_range(-0.5, 0.5)
	rotation.y = _facing
	if _flee_timer > 0.0 or not is_on_floor():
		return
	_flee_timer = SeedRNG.randf_range(FLEE_PAUSE_MIN, FLEE_PAUSE_MAX)
	velocity = Vector3(sin(_facing) * FLEE_SPEED, FLEE_LIFT, cos(_facing) * FLEE_SPEED)


func _snap(delta: float) -> void:
	## The other half of a passive toad's day: catching flies. It turns to the nearest
	## swarm, shoots its tongue out towards it and pulls it back, then hops on.
	_snap_wait = maxf(_snap_wait - delta, 0.0)
	if _snap_time > 0.0:
		_snap_time = maxf(_snap_time - delta, 0.0)
		# Out and back on one sine: the tip is farthest out at the middle of the flick.
		var out := sin(clampf(1.0 - _snap_time / SNAP_TIME, 0.0, 1.0) * PI)
		_tongue.visible = out > 0.03
		_tongue.scale = Vector3(1.0, 1.0, maxf(_snap_len * out, 0.001))
		return
	_fly_scan -= delta
	if _fly_scan > 0.0 or _snap_wait > 0.0 or not is_on_floor():
		return
	_fly_scan = FLY_SCAN
	var swarm := _nearest_swarm()
	if swarm == null:
		return
	var to_fly := swarm.global_position - global_position
	var flat := Vector2(to_fly.x, to_fly.z).length()
	if flat > FLY_SIGHT:
		return
	_facing = atan2(to_fly.x, to_fly.z)
	rotation.y = _facing
	_snap_len = minf(to_fly.length(), SNAP_REACH)
	# Aim the hinge at the swarm: a swarm hangs about a metre up, so the tongue lifts.
	_tongue.rotation.x = -atan2(to_fly.y - 0.13, maxf(flat, 0.05))
	_snap_time = SNAP_TIME
	_snap_wait = SeedRNG.randf_range(SNAP_GAP_MIN, SNAP_GAP_MAX)
	_hop_timer = maxf(_hop_timer, SNAP_TIME + 0.2)
	DestructionManager.fly_snap(global_position + Vector3.UP * 0.15)


func _stop_snap() -> void:
	## A toad in danger has no time for flies.
	_snap_time = 0.0
	if _tongue != null:
		_tongue.visible = false


func _nearest_swarm() -> Node3D:
	var best: Node3D = null
	var best_gap := FLY_SIGHT
	for node in get_tree().get_nodes_in_group("fly_swarm"):
		var swarm := node as Node3D
		if swarm == null or not is_instance_valid(swarm):
			continue
		var gap := swarm.global_position.distance_to(global_position)
		if gap < best_gap:
			best_gap = gap
			best = swarm
	return best


func _hop() -> void:
	## Passive: the same potter about as always, with the odd croak. A toad in the middle
	## of a flick stays where it is.
	if _snap_time > 0.0 or _hop_timer > 0.0 or not is_on_floor():
		return
	_hop_timer = HOP_INTERVAL * SeedRNG.randf_range(0.7, 1.4)
	_facing += SeedRNG.randf_range(-1.4, 1.4)
	velocity = Vector3(sin(_facing) * 1.5, 2.1, cos(_facing) * 1.5)
	rotation.y = _facing
	if _croak_wait <= 0.0 and SeedRNG.randf() < CROAK_CHANCE:
		_croak_wait = CROAK_GAP
		DestructionManager.croak(global_position + Vector3.UP * 0.15)


func bolt(from: Vector3) -> void:
	## The cat has landed beside her: one big jump clear, and she stays wary after it.
	_wary = WARY_TIME
	mode = Mode.DEFENSIVE
	var away := global_position - from
	away.y = 0.0
	if away.length_squared() > 0.0004:
		_facing = atan2(away.x, away.z)
	else:
		_facing += PI
	rotation.y = _facing
	velocity = Vector3(sin(_facing) * PANIC_SPEED, PANIC_LIFT, cos(_facing) * PANIC_SPEED)
	_flee_timer = SeedRNG.randf_range(FLEE_PAUSE_MIN, FLEE_PAUSE_MAX)
