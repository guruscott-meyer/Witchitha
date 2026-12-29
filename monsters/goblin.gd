class_name Goblin extends BaseMonster
## §8.3 Goblin: the playground kids. Swarms in packs of 4-8, cowardly when a neighbour
## is toaded. 30 HP: five Pinch shots, one Beanbag, or one well-aimed can of Alphabet Soup.
##
## Eight kinds turn up, and each one carries a tell you can read from far away:
## a thrower (no extra gear), a slingshot kid (a forked stick), a beanie-propeller kid
## (a spinning propeller, short flights), a bin-lid kid (a lid he holds in front), a
## pogo kid (a stick under him), a skipping-rope kid (a rope he swings), the paper-crown
## leader (a crown, more HP, faster throws around him) and the shy one (a satchel, hides
## behind props, bolts when the pack thins). The gear is the warning, so she can pick
## who to hit first.
##
## He is a little kid first and a goblin second: a big head on short legs, overalls
## that show his elemental affinity (white for none, else red, blue, yellow or green),
## and one shoe lost somewhere. The long pointed ears, the sharp teeth and the claws
## are what give him away.

enum Kind { THROWER, SLINGSHOT, FLYER, LID, POGO, SKIPPER, LEADER, SHY }

## Half of the goblins roll an elemental affinity when they spawn. The rest wear white.
const AFFINITY_CHANCE := 0.5
## Most of the pack throw gravel, and the rest is a thin slice each.
const KIND_WEIGHTS := [0.34, 0.12, 0.12, 0.12, 0.12, 0.08, 0.05, 0.05]
const KIND_NAMES := ["thrower", "slingshot", "propeller", "bin lid", "pogo", "skipping rope", "leader", "shy"]
## The look of each kind, one .tscn per kind in the same order as Kind. The main
## AnimationPlayer runs the idle/walk/ride clips, PropellerPlayer spins the beanie and
## RopePlayer swings the skipping rope.
const SCENES := [
	preload("res://scenes/creatures/goblin_thrower.tscn"),
	preload("res://scenes/creatures/goblin_slingshot.tscn"),
	preload("res://scenes/creatures/goblin_flyer.tscn"),
	preload("res://scenes/creatures/goblin_lid.tscn"),
	preload("res://scenes/creatures/goblin_pogo.tscn"),
	preload("res://scenes/creatures/goblin_skipper.tscn"),
	preload("res://scenes/creatures/goblin_leader.tscn"),
	preload("res://scenes/creatures/goblin_shy.tscn"),
]

const THROW_RANGE := 25.0
## The slingshot reaches as far as her spells do (SpellCaster.AIM_RANGE).
const SLINGSHOT_RANGE := SpellCaster.AIM_RANGE
const SLINGSHOT_SPEED := 21.0
const FLIGHT_TIME := 1.3
const FLIGHT_LIFT := 3.5
const FLIGHT_COOLDOWN := 4.5
## A flyer with a route crosses to the next spot at this speed, rests on landing,
## then goes on to the spot after it.
const ROUTE_SPEED := 4.6
const ROUTE_PAUSE := 0.9
## Enough lift to clear a low wall, not a shelf.
const HOP_LIFT := 8.0
const ROPE_RANGE := 2.4
const ROPE_TIME := 0.7
## Two ticks inside one swing.
const ROPE_HITS := [0.15, 0.45]
const ROPE_COOLDOWN := 2.8
const LEADER_HP := 45.0
const LEADER_GROUP := "goblin_leader"
const LEADER_RANGE := 10.0
## While the leader lives, his neighbours throw again this much sooner.
const LEADER_HASTE := 0.65
const SHY_CROWD := 3
const SHY_BOLT_TIME := 3.0
## A shot from the front keeps this much of its damage on the bin lid.
const LID_BLOCK := 0.2
## How fast one metre of walking turns the stride.
const WALK_RATE := 9.0
## How long a goblin holds his ground and attacks after he bumps a wall or a corner.
const CORNER_ATTACK_TIME := 0.9
## After the bump he walks along the wall for this long, so a corner does not hold him.
const WALL_SLIDE_TIME := 0.7
## Two goblins closer than this push each other apart, so a pack is a shape, not a pile.
const CROWD_SPACE := 1.3
const CROWD_PUSH := 0.8
## A goblin that touches another is shoved away for a moment, then cannot bump again for a while.
const BUMP_TOUCH := 0.55
const BUMP_SHOVE_TIME := 0.35
const BUMP_SHOVE_SPEED := 1.5
const BUMP_COOLDOWN := 0.7

var kind := Kind.THROWER
var throw_timer := 0.0
var throw_cooldown := 2.4
var preferred_range := 5.0
var scared_timer := 0.0
## Seconds of flight left. Above zero, the propeller lifts him.
var flying := 0.0
## A sentry keeps his post: he turns to face her and throws, but never walks.
var sentry := false
## Spots to fly between, in order. Empty for a flyer with no beat to walk.
var flight_route: Array[Vector3] = []
## How few goblins must be left before the shy one bolts.
var shy_crowd := SHY_CROWD
var _flight_wait := 0.0
var _route_index := 0
var _route_dir := 1
var _route_wait := 0.0
var _flight_total := 0.0
var _flight_target := Vector3.ZERO
var _visual: Node3D
var _propeller: MeshInstance3D
var _rope_pivot: Node3D
var _prop_player: AnimationPlayer
var _rope_anim: AnimationPlayer
var _clip := ""
var _rope_swing := 0.0
var _rope_wait := 0.0
var _rope_hits := 0
var _hide_wait := 0.0
var _hide_spot := Vector3.ZERO
var _bolt_wait := 0.0
var _wobble := 0.0
## Seconds left in the corner attack stance. Above zero, he stops walking and throws.
var _corner_wait := 0.0
## The way along the wall he bumped, how long he walks it, and which side he picked.
var _wall_dir := Vector3.ZERO
var _wall_wait := 0.0
var _wall_side := 1.0
## The push away from a goblin he bumped, and the waits for the shove and the next one.
var _bump_dir := Vector3.ZERO
var _bump_time := 0.0
var _bump_wait := 0.0
## The way he meant to walk this frame, before the walls had a say.
var _move_intent := Vector3.ZERO


func _init() -> void:
	## Rolled here, before the body is built, so the gear is on from the first frame.
	kind = SeedRNG.pick_weighted(KIND_WEIGHTS)
	wears_overalls = true
	affinity_chance = AFFINITY_CHANCE


func _ready() -> void:
	max_hp = LEADER_HP if kind == Kind.LEADER else 30.0
	hp = max_hp
	move_speed = 2.3
	tags = ["goblin"]
	throw_cooldown = SeedRNG.randf_range(1.8, 3.2)
	match kind:
		Kind.SLINGSHOT:
			# he stands back and shoots from beyond the reach of a gravel throw
			preferred_range = 9.0
		Kind.SKIPPER:
			# he has to be close enough to swing the rope
			preferred_range = 1.8
		Kind.SHY:
			preferred_range = 8.0
	super._ready()
	add_to_group("goblin")
	if kind == Kind.LEADER:
		add_to_group(LEADER_GROUP)


func _look_scene() -> PackedScene:
	return SCENES[kind]


func set_flight_route(points: Array[Vector3]) -> void:
	## Send this flyer back and forth along the spots. He starts from points[0].
	flight_route = points.duplicate()
	_route_index = 0
	_route_dir = 1
	_route_wait = 0.0


func _build() -> void:
	super._build()
	_wobble = SeedRNG.randf_range(0.0, TAU)
	_wall_side = -1.0 if SeedRNG.randf() < 0.5 else 1.0
	_visual = _use_visual(_look_scene())
	_propeller = _visual.get_node_or_null("Propeller") as MeshInstance3D
	_rope_pivot = _visual.get_node_or_null("RopePivot") as Node3D
	_prop_player = _scene_root.get_node_or_null("PropellerPlayer") as AnimationPlayer
	_rope_anim = _scene_root.get_node_or_null("RopePlayer") as AnimationPlayer
	if kind == Kind.POGO:
		_anim.play("ride")
		_clip = "ride"
	else:
		_anim.play("idle")
		_clip = "idle"
	if _prop_player != null:
		_prop_player.speed_scale = 3.0 / TAU
		_prop_player.play("spin")


func _physics_process(delta: float) -> void:
	_move_intent = Vector3.ZERO
	super._physics_process(delta)
	_notice_corner()
	_corner_wait = maxf(_corner_wait - delta, 0.0)
	_wall_wait = maxf(_wall_wait - delta, 0.0)
	_animate(delta)


func _notice_corner() -> void:
	## He only gets cornered when he was walking and a wall stopped him. A bump turns
	## him back to attacking for a moment, then he walks along the wall to get round it
	## instead of pushing at it for ever.
	if dead or flying > 0.0 or _corner_wait > 0.0 or _move_intent.length_squared() < 0.04 or not is_on_wall():
		return
	var normal := get_wall_normal()
	normal.y = 0.0
	if normal.length_squared() < 0.01:
		return
	var n := normal.normalized()
	if _move_intent.dot(n) >= -0.5 * _move_intent.length():
		return
	_corner_wait = CORNER_ATTACK_TIME
	var along := Vector3(-n.z, 0.0, n.x)
	# Take the way round the wall that leads toward her. In a true corner the second
	# bump flips him, so he turns away from the corner instead of back again.
	if _wall_wait > 0.0:
		_wall_side = -_wall_side
	elif player != null and is_instance_valid(player):
		var toward := player.global_position - global_position
		toward.y = 0.0
		var lead := along.dot(toward)
		if absf(lead) > 0.3:
			_wall_side = 1.0 if lead > 0.0 else -1.0
	_wall_dir = along * _wall_side
	_wall_wait = CORNER_ATTACK_TIME + WALL_SLIDE_TIME


func _animate(_delta: float) -> void:
	## The idle, walk and ride clips swing the arms and legs. The clip follows his speed,
	## and its speed follows the ground he covers, so his feet keep step with the walk.
	if dead:
		return
	if kind == Kind.POGO:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.05:
		if _clip != "walk":
			_anim.play("walk", 0.2)
			_clip = "walk"
		_anim.speed_scale = clampf(speed * WALK_RATE / TAU, 0.05, 10.0)
	elif _clip != "idle":
		_anim.play("idle", 0.2)
		_anim.speed_scale = 1.0
		_clip = "idle"


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _prop_player != null:
		_prop_player.speed_scale = (30.0 if flying > 0.0 else 3.0) / TAU
	_tick_rope(delta)
	scared_timer = maxf(scared_timer - delta, 0.0)
	_rope_wait = maxf(_rope_wait - delta, 0.0)
	throw_timer += delta

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized()

	if sentry:
		# He holds his post: stand still, face her, and throw when he can.
		velocity.x = 0.0
		velocity.z = 0.0
		if flat.length_squared() > 0.001:
			rotation.y = atan2(dir.x, dir.z)
		_try_throw(dist)
		return

	if flying > 0.0:
		# The propeller carries him a short way: up first, then a slow glide.
		flying -= delta
		if not flight_route.is_empty():
			_fly_along_route(delta)
			return
		velocity.x = dir.x * move_speed * 1.6
		velocity.z = dir.z * move_speed * 1.6
		if flying > FLIGHT_TIME * 0.45:
			velocity.y = FLIGHT_LIFT
		else:
			velocity.y = maxf(velocity.y - 12.0 * delta, -3.0)
		_move_intent = Vector3(velocity.x, 0.0, velocity.z)
		_face_motion()
		return

	if kind == Kind.FLYER and not flight_route.is_empty():
		_think_route(delta, dist, dir)
		return

	if _tick_crowd(delta):
		return

	if kind == Kind.POGO and is_on_floor():
		# he leaves the floor the moment he lands, so he is always over a low wall
		velocity.y = HOP_LIFT

	_flight_wait = maxf(_flight_wait - delta, 0.0)
	if kind == Kind.FLYER and _flight_wait <= 0.0 and is_on_floor():
		var too_far := dist > preferred_range + 4.0
		var too_high := player.global_position.y > global_position.y + 1.2
		if too_far or too_high:
			# shut the gap instead of waddling round a wall
			flying = FLIGHT_TIME
			_flight_wait = FLIGHT_COOLDOWN

	if kind == Kind.SKIPPER and dist <= rope_range() and _rope_wait <= 0.0:
		_start_rope()

	if kind == Kind.SHY:
		_bolt_wait = maxf(_bolt_wait - delta, 0.0)
		if _bolt_wait <= 0.0 and wants_to_bolt():
			# the pack is thin: he breaks and runs, then comes back
			_bolt_wait = SHY_BOLT_TIME
			scare()

	if scared_timer > 0.0:
		var flee_push := _crowd_push()
		velocity.x = -dir.x * move_speed * 1.4 + flee_push.x
		velocity.z = -dir.z * move_speed * 1.4 + flee_push.z
		_move_intent = Vector3(velocity.x, 0.0, velocity.z)
		_face_motion()
		return

	if kind == Kind.SHY:
		_think_shy(delta, dir)
		_move_intent = Vector3(velocity.x, 0.0, velocity.z)
		_try_throw(dist)
		return

	if _corner_wait > 0.0:
		# Cornered: stop pushing at the wall and go back into attack mode.
		velocity.x = 0.0
		velocity.z = 0.0
		if flat.length_squared() > 0.001:
			rotation.y = atan2(dir.x, dir.z)
		_try_throw(dist)
		return

	if _wall_wait > 0.0:
		# Walk along the wall he bumped, so a corner or a closed box does not hold him.
		velocity.x = _wall_dir.x * move_speed
		velocity.z = _wall_dir.z * move_speed
		_move_intent = Vector3(velocity.x, 0.0, velocity.z)
		_face_motion()
		_try_throw(dist)
		return

	if dist > (SLINGSHOT_RANGE if kind == Kind.SLINGSHOT else 18.0):
		# idle wobble when the player is far away, so the playground still looks alive
		var idle_push := _crowd_push()
		velocity.x = cos(_wobble) * 0.45 + idle_push.x
		velocity.z = sin(_wobble * 0.8) * 0.45 + idle_push.z
		_wobble += delta
		_move_intent = Vector3(velocity.x, 0.0, velocity.z)
		return

	# Keep a throwing distance and circle a little, so a crowd is a shape and not a pile.
	var want := preferred_range
	var approach := 1.0
	if dist < want - 1.0:
		approach = -0.8
	elif dist > want + 1.5:
		approach = 1.0
	else:
		approach = 0.0
	# the pogo kid swerves wide, because his feet are never planted
	var sway := 1.4 if kind == Kind.POGO else 0.5
	var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * sway
	_wobble += delta * (3.2 if kind == Kind.POGO else 1.6)
	var crowd := _crowd_push()
	velocity.x = (dir.x * approach + strafe.x) * move_speed + crowd.x
	velocity.z = (dir.z * approach + strafe.z) * move_speed + crowd.z
	_move_intent = Vector3(velocity.x, 0.0, velocity.z)

	if flat.length_squared() > 0.01:
		# He keeps his throwing stance while he holds his ground or steps in. When his
		# feet carry him away from her he turns and runs, like she and the cat do:
		# facing her while backing off read as the wrong way round.
		if velocity.x * dir.x + velocity.z * dir.z < -0.05:
			_face_motion()
		else:
			rotation.y = atan2(dir.x, dir.z)

	_try_throw(dist)


func _tick_crowd(delta: float) -> bool:
	## When two goblins bump, each is shoved away for a moment, so a pack spreads out
	## instead of standing in one spot. Returns true while he is being shoved.
	_bump_time = maxf(_bump_time - delta, 0.0)
	_bump_wait = maxf(_bump_wait - delta, 0.0)
	if _bump_time <= 0.0 and _bump_wait <= 0.0:
		for node in get_tree().get_nodes_in_group("goblin"):
			var other := node as Goblin
			if other == null or other == self or not is_instance_valid(other) or other.dead:
				continue
			var away := global_position - other.global_position
			if absf(away.y) > 1.2:
				continue
			away.y = 0.0
			if away.length() >= BUMP_TOUCH:
				continue
			_bump_dir = away.normalized() if away.length() > 0.05 else Vector3(cos(_wobble), 0.0, sin(_wobble))
			_bump_time = BUMP_SHOVE_TIME
			_bump_wait = BUMP_COOLDOWN + BUMP_SHOVE_TIME
	if _bump_time <= 0.0:
		return false
	velocity.x = _bump_dir.x * move_speed * BUMP_SHOVE_SPEED
	velocity.z = _bump_dir.z * move_speed * BUMP_SHOVE_SPEED
	_move_intent = Vector3(velocity.x, 0.0, velocity.z)
	_face_motion()
	return true


func _crowd_push() -> Vector3:
	## A gentle push away from neighbours while there is room, so a nearby pair drifts apart
	## on its own instead of waiting for a bump.
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("goblin"):
		var other := node as Goblin
		if other == null or other == self or not is_instance_valid(other) or other.dead:
			continue
		var away := global_position - other.global_position
		if absf(away.y) > 1.2:
			continue
		away.y = 0.0
		var gap := away.length()
		if gap >= CROWD_SPACE:
			continue
		if gap < 0.05:
			away = Vector3(cos(_wobble), 0.0, sin(_wobble))
			gap = 0.0
		push += away.normalized() * (1.0 - gap / CROWD_SPACE)
	return push * move_speed * CROWD_PUSH


func _fly_along_route(_delta: float) -> void:
	## Steer for the spot he is flying to. The lift carries him up and over the gap;
	## the horizontal speed shuts to zero as he gets there.
	var to := _flight_target - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	if flying <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_route_wait = ROUTE_PAUSE
	elif flat.length() > 0.08:
		var speed := minf(flat.length() / maxf(flying, 0.12), ROUTE_SPEED * 1.6)
		velocity.x = flat.normalized().x * speed
		velocity.z = flat.normalized().z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	if flying > _flight_total * 0.35:
		velocity.y = FLIGHT_LIFT
	elif global_position.y > _flight_target.y + 0.05:
		velocity.y = maxf(velocity.y - 12.0 * _delta, -3.0)
	else:
		velocity.y = maxf(velocity.y, 0.0)
	_move_intent = Vector3(velocity.x, 0.0, velocity.z)
	_face_motion()


func _think_route(delta: float, dist: float, dir: Vector3) -> void:
	## On a platform he holds still, faces her and throws, then hops to the next spot.
	velocity.x = 0.0
	velocity.z = 0.0
	if dir.length_squared() > 0.01:
		rotation.y = atan2(dir.x, dir.z)
	if not is_on_floor():
		return
	_route_wait = maxf(_route_wait - delta, 0.0)
	_try_throw(dist)
	if _route_wait > 0.0:
		return
	if _route_index <= 0:
		_route_dir = 1
	elif _route_index >= flight_route.size() - 1:
		_route_dir = -1
	_route_index += _route_dir
	_flight_target = flight_route[_route_index]
	var to := _flight_target - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	_flight_total = clampf(flat.length() / ROUTE_SPEED, 0.7, 1.6)
	flying = _flight_total
	_route_wait = 0.0
	velocity.y = 0.0


func _think_shy(delta: float, dir: Vector3) -> void:
	## He creeps to the far side of the nearest prop and throws from cover.
	_hide_wait -= delta
	if _hide_wait <= 0.0:
		_hide_wait = 1.2
		_hide_spot = find_hide_spot()
	var to_spot := _hide_spot - global_position
	to_spot.y = 0.0
	if to_spot.length() > 0.5:
		velocity.x = to_spot.normalized().x * move_speed * 0.9
		velocity.z = to_spot.normalized().z * move_speed * 0.9
		_face_motion()
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)


func find_hide_spot() -> Vector3:
	## The far side of the nearest prop or bush, so it stands between him and her.
	if player == null or not is_instance_valid(player):
		return global_position
	var best: Node3D = null
	var best_dist := 9.0
	for group in ["breakable", "cover"]:
		for node in get_tree().get_nodes_in_group(group):
			var prop := node as Node3D
			if prop == null or not is_instance_valid(prop) or prop.is_in_group("high_shelf"):
				continue
			var d := global_position.distance_to(prop.global_position)
			if d < best_dist:
				best_dist = d
				best = prop
	if best == null:
		return global_position
	var away := best.global_position - player.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		return best.global_position
	return best.global_position + away.normalized()


func wants_to_bolt() -> bool:
	if kind != Kind.SHY:
		return false
	return get_tree().get_nodes_in_group("goblin").size() <= shy_crowd


func throw_range() -> float:
	return SLINGSHOT_RANGE if kind == Kind.SLINGSHOT else THROW_RANGE


func rope_range() -> float:
	return ROPE_RANGE


func rope_time() -> float:
	return ROPE_TIME


func rope_hit_times() -> Array:
	return ROPE_HITS


func rope_spin_speed() -> float:
	return 15.0


func _start_rope() -> void:
	_rope_swing = rope_time()
	_rope_wait = ROPE_COOLDOWN
	_rope_hits = 0
	_rope_pivot.visible = true
	if _rope_anim != null:
		_rope_anim.speed_scale = rope_spin_speed() / TAU
		_rope_anim.play("spin")


func _tick_rope(delta: float) -> void:
	if _rope_swing <= 0.0:
		return
	_rope_swing -= delta
	var swung := rope_time() - _rope_swing
	var times := rope_hit_times()
	while _rope_hits < times.size() and swung >= float(times[_rope_hits]):
		_rope_hits += 1
		_rope_strike()
	if _rope_swing <= 0.0:
		_rope_pivot.visible = false
		if _rope_anim != null:
			_rope_anim.stop()


func _rope_strike() -> void:
	if player == null or not is_instance_valid(player):
		return
	if global_position.distance_to(player.global_position) > rope_range() + 0.4:
		return
	player.take_damage(GameState.PIECE_HP, attack_status(), attack_element())


func hit_multiplier(info: DamageInfo) -> float:
	## The bin lid turns a shot away, but only one that comes at his front.
	if kind != Kind.LID or info.direction.length_squared() < 0.01:
		return 1.0
	var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	var coming := -info.direction
	coming.y = 0.0
	if coming.length_squared() < 0.01:
		return 1.0
	if coming.normalized().dot(forward) > 0.35:
		DestructionManager.spawn_flash(global_position + Vector3.UP * 0.55, Color(0.85, 0.92, 0.98), 0.22)
		return LID_BLOCK
	return 1.0


func leader_near() -> bool:
	## A living paper-crown leader within earshot makes the pack throw faster.
	if kind == Kind.LEADER:
		return false
	for node in get_tree().get_nodes_in_group(LEADER_GROUP):
		var leader := node as Node3D
		if leader == null or leader == self or not is_instance_valid(leader):
			continue
		if global_position.distance_to(leader.global_position) < LEADER_RANGE:
			return true
	return false


func _face_motion() -> void:
	## He turns to the way he moves, the same rule the girl and the cat follow.
	if Vector2(velocity.x, velocity.z).length_squared() > 0.0001:
		rotation.y = atan2(velocity.x, velocity.z)


func has_line_of_sight() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3.UP * 0.8
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _try_throw(dist: float) -> bool:
	## Returns true when a stone leaves his hand.
	if kind == Kind.SKIPPER:
		# the rope is his whole attack
		return false
	if kind == Kind.POGO and not is_on_floor():
		# both hands are on the stick
		return false
	var wait := throw_cooldown * (LEADER_HASTE if leader_near() else 1.0)
	if throw_timer < wait or dist > throw_range() or not has_line_of_sight():
		return false
	throw_timer = 0.0
	# the slingshot hits further, so it comes round slower
	throw_cooldown = SeedRNG.randf_range(1.9, 3.1) * (1.5 if kind == Kind.SLINGSHOT else 1.0)
	throw_gravel()
	return true


func throw_gravel() -> void:
	if player == null:
		return
	var origin := global_position + Vector3.UP * 0.8
	var target := player.global_position + Vector3.UP * 0.35
	var dir := (target - origin).normalized()
	if kind == Kind.SLINGSHOT:
		# The stone falls in flight, so it leaves on the arc that lands on her, however far.
		var sling := SpellResolver.lob_velocity(origin, target, Gravel.GRAVITY, SLINGSHOT_SPEED)
		Gravel.spawn(get_parent(), origin, sling, player, 0.1, 0.0, attack_status(),
			attack_element())
	else:
		Gravel.spawn(get_parent(), origin, dir * 13.0 + Vector3.UP * 2.0, player, 0.1, 0.0,
			attack_status(), attack_element())
	DestructionManager.throw_stone(origin)
	# a little wind-up, so the throw is readable
	_hit_flash = 0.06


func scare() -> void:
	scared_timer = maxf(scared_timer, 2.6)
