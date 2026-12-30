class_name Cat extends Node3D
## §4.2: the cat is not a companion and you never give her an order. She is an
## independent little agent with her own agenda: shelves, high places, toads, and
## anything that looks like it might fall.
##
## She does have one rule she will not break: she is not left behind. Past fifteen
## metres she stops whatever she was doing and trots after the player, then picks her
## own agenda back up once she is close.
##
## Two errands outrank the leash. If the witch is dire — low hearts or low glitter —
## she goes off to a far shelf and knocks it clear for her. If the witch has walked
## past something she needs, Mochi fetches it: she takes a sticker or a jar in her
## mouth, carries it to the player and sets it down near them. A thing she cannot
## carry, such as one still up on a shelf, she sits by and meows at instead, and maybe
## shoves a shelf prop off on the way back. `_check_errand()` is the one place to add
## another.
##
## A shelf is not one push and a trot away: she climbs up, stays up there and works
## along the shelf, pushing a few things off with a groom, a look round or a sit in
## between. Only then does she hop down.

const MOVE_SPEED := 2.8
## The leg length: the paw sits this far below the hip pivot, so a paw reaches y = 0
## and the body is not left hanging in the air.
const LEG_LENGTH := 0.14
## How much stride one metre of walking earns.
const STRIDE_RATE := 6.0
const PICK_INTERVAL_MIN := 6.0
const PICK_INTERVAL_MAX := 10.0
const KNOCK_RANGE := 1.25
const TOAD_INTEREST := 7.0
const TOAD_SIGHT := 9.0
## She is not hungry, so a toad is a game: creep in low, freeze, pounce, pat it about,
## then do it again until the play timer runs out.
const CREEP_SPEED := 1.6
const POUNCE_NEAR := 2.4
const POUNCE_HOLD_MIN := 0.35
const POUNCE_HOLD_MAX := 0.8
const POUNCE_TIME := 0.3
const POUNCE_SPEED := 6.0
const BAT_RANGE := 0.8
const BAT_TIME_MIN := 1.4
const BAT_TIME_MAX := 2.6
const SCARE_RANGE := 6.0
const SCARE_TIME := 3.0
## The leash. She never settles further than this from the player (§4.2).
const LEASH_DISTANCE := 15.0
## Close enough that she stops trailing and goes back to her own business.
const LEASH_COMFORT := 1.7
## She only works a shelf she can reach and come back from inside the leash. If she
## picks one further off, the leash hauls her back halfway there and she turns round,
## again and again, which looks like she is heading the wrong way.
const SHELF_RUN := LEASH_DISTANCE - KNOCK_RANGE - 0.6
## She stays on the floor until she is under the shelf, then climbs. Climbing from
## across the room made her rise into the air a long way from the shelf.
const CLIMB_UNDER := 0.6
## A climb is one hop: it takes this long and ends this far in front of the prop, so
## she lands on the board and not in the air beside it.
const CLIMB_TIME := 0.5
const CLIMB_LAND_SHORT := 0.18
## Faster than the player's run, so a dash widens the gap only for a moment.
const FOLLOW_SPEED := 5.0
const CATCH_UP_SPEED := 7.5
const CATCH_UP_DISTANCE := 6.0
## How long she remembers a toad or a goblin she has just let go of. Without this
## she hides, comes out, hides again, or stalks the same toad forever.
const TOAD_COOLDOWN_MIN := 8.0
const TOAD_COOLDOWN_MAX := 16.0
const SCARE_COOLDOWN_MIN := 4.0
const SCARE_COOLDOWN_MAX := 9.0
## Chance that a potter about turns into a stop and a groom.
const GROOM_CHANCE := 0.25
## A shelf run: how many things she pushes off before she hops down, how long she
## waits between them, and how far along the shelf she looks for the next one.
const SHELF_KNOCKS_MIN := 2
const SHELF_KNOCKS_MAX := 4
const SHELF_PAUSE_MIN := 1.4
const SHELF_PAUSE_MAX := 3.2
const SHELF_STAY := 24.0
const SHELF_LOOK := 5.5
const SHELF_WALK := 1.0
const SHELF_REACH := 0.5
const SHELF_FALL := 4.0
## A meow now and then while she potters or follows, so she is heard between hints.
const MEOW_GAP := 8.0
## Her look and every clip she plays live in this scene.
const CAT_SCENE := preload("res://scenes/creatures/cat.tscn")

## An errand is the only reason she steps outside the leash. Add one with a value in
## Errand, a test in `_check_errand()` and a branch in the state dispatch above.
## A rescue is the dire case: one heart or less, or almost no glitter left.
const RESCUE_RANGE := 40.0
const RESCUE_HEARTS := 1
const RESCUE_GLITTER := 2
## She waits this long after an errand before the next one can start, so she cannot
## spend the whole run rescuing or pointing at the same jar.
const ERRAND_COOLDOWN := 30.0
## A hint is only for a real need: a glitter colour the player is low on, or a sticker
## they have not found. LOW_GLITTER is counted against one full jar.
const LOW_GLITTER := 5
## A pickup the player has not come within HINT_NEAR of for HINT_PATIENCE seconds is
## something she thinks they have missed. She fetches the nearest one they need, or
## sits and meows at it when it is out of her reach.
const HINT_PATIENCE := 18.0
## Once she has pointed at a kind of thing, she leaves that whole kind alone for this
## long, so she does not trot off to another Blue jar thirty seconds later.
const HINT_REPEAT := 120.0
const HINT_NEAR := 6.0
const HINT_RANGE := 40.0
const HINT_SIT := 5.0
const HINT_SIT_GAP := 1.1
const HINT_SCAN := 0.5
## She will push a shelf prop off as she leaves a hint, if a shelf is this close.
const HINT_SHELF_RANGE := 8.0
## A thing up on a shelf is behind a counter or a fence. She stands this far out from it,
## on the player's side, so she is on open floor and looks up at what she means.
const HINT_SHELF_STAND := 1.5
## How close she must get to that standing spot before she sits down.
const HINT_STAND_NEAR := 0.4
## Fetching: a sticker or a jar the player needs, left on the floor. She takes it in
## her mouth when she is this close, carries it to the player and sets it down a
## little way off. That is still outside the magnet, so the player walks over and
## takes it, as they would any other pickup.
const FETCH_GRAB := 0.45
const FETCH_SET_DOWN := 3.2
const FETCH_PLACE_AHEAD := 0.45
## Where the thing sits in her mouth: a little ahead of her nose and up off the floor.
const CARRY_AHEAD := 0.38
const CARRY_UP := 0.16
## The most a pickup may be lifted off the floor when she puts it down. The highest a
## pickup rests on open floor is a little over 0.3, so a floor find keeps its height.
## A jar on a counter comes down to the floor, not back up onto the counter.
const CARRY_LIFT_MAX := 0.35

enum State { IDLE, APPROACH, STALK_TOAD, HIDE, ON_SHELF, DESCEND, HINT, FETCH }
## What she does between two pushes. Every one is a different shape on the same body.
enum Pose { NONE, LOOK, GROOM, SIT, STRETCH }
## The reasons she leaves her own business. `NONE` means she is her own cat.
enum Errand { NONE, RESCUE, HINT, FETCH }
## The parts of the toad game: creep, freeze, pounce, pat, and round again.
enum Stalk { CREEP, HOLD, POUNCE, BAT }

var player: Girl
var state: int = State.IDLE
var target: Node3D = null
var toad: Node3D = null
## True while the leash is pulling her back to the player.
var following := false

var _pick_timer := 2.0
var _state_timer := 0.0
var _legs: Array[Node3D] = []
## The legs hang under LegsRoot, not under the body: a pose may lower the body, but
## the paws stay on the floor or the shelf.
var _legs_root: Node3D
var _height_node: Node3D
var _walk_anim: AnimationPlayer
var _pose_anim: AnimationPlayer
var _tail_anim: AnimationPlayer
var _walk_clip := ""
var _pose_clip := ""
var _last_pos := Vector3.ZERO
## The floor under her paws, found once at the start. She has no body to fall, so
## nothing else would ever put her down.
var _ground_y := 0.0
var _grounded := false
var _height := 0.0
var _scared_by: Node3D = null
var _wander_dir := Vector3.ZERO
var _wander_timer := 0.0
## Instance id -> ticks when she may show interest again. Shelves, toads and goblins
## all go in here, so a lost interest is not an endless loop.
var _ignored := {}
var _groom_timer := 0.0
## A little different every trip: pace, and how near the shelf she stops.
var _speed_scale := 1.0
var _reach := KNOCK_RANGE
var _wander_speed := 0.35
## The shelf run. `shelf_knocks` counts the pushes of the run she is on now, so a test
## and the HUD can read how much she did before she came down.
var shelf_knocks := 0
## How many meows she has made this run, and how many were just before a shelf
## push, for the smoke test.
var meow_count := 0
var shelf_meows := 0
var _meow_timer := MEOW_GAP
## True once she has meowed at the prop she is about to push off the shelf.
var _shelf_meowed := false
var _shelf_y := 0.0
var _shelf_timer := 0.0
var _shelf_pause := 0.0
var _shelf_wanted := 3
## True when the run is not a few pushes but a sweep: she stays up until the shelf is
## empty, which the hallway once asked for.
var _shelf_clear := false
## True while the opening chapter works the shelf one knock at a time: she stays up on
## the shelf and waits until the script names the next thing to push.
var _shelf_hold := false
## The toad game: which part she is in, and the two timers that run it.
var _stalk_phase: int = Stalk.CREEP
var _stalk_timer := 0.0
var _pounce_timer := 0.0
var _pose := 0
var _pose_timer := 0.0
var _tail_rate := 0.004

## The errand she is on now, what it is about, and when she may start the next one.
var errand: int = Errand.NONE
var errand_target: Node3D = null
var _errand_timer := 0.0
var _errand_cool := 0.0
## Pickup id -> seconds it has sat away from the player without being taken.
var _waited := {}
## Item id and need key -> seconds left before she may point at that again.
var _hinted_ids := {}
var _hinted_kinds := {}
var _hint_scan := 0.0
var _meowed := false
## Where she sits to point, and whether that spot is out in front of a shelf rather
## than on the thing itself. Worked out once, when the errand starts.
var _hint_spot := Vector3.ZERO
var _hint_up := false
## The pickup in her mouth while she fetches, and how high off the floor it rested
## before she took it, so she sets it down at that same height.
var _carried: Pickup = null
var _carry_lift := 0.0
## The hop up onto a shelf: where it starts and ends, and how far it has got.
var _climbing := false
var _climb_t := 0.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _climb_from_height := 0.0
var _climb_to_height := 0.0


func _ready() -> void:
	add_to_group("cat")
	_meow_timer = MEOW_GAP
	player = get_tree().get_first_node_in_group("player") as Girl
	_build()
	_last_pos = global_position
	if player != null:
		global_position = player.global_position + Vector3(1.6, 0, 1.2)


func _build() -> void:
	## The look and every clip she plays live in scenes/creatures/cat.tscn.
	var look := CAT_SCENE.instantiate()
	add_child(look)
	_walk_anim = look.get_node("WalkPlayer") as AnimationPlayer
	_pose_anim = look.get_node("PosePlayer") as AnimationPlayer
	_tail_anim = look.get_node("TailPlayer") as AnimationPlayer
	var visual := look.get_node("Visual") as Node3D
	_legs_root = visual.get_node("LegsRoot") as Node3D
	_legs = [
		_legs_root.get_node("Leg0") as Node3D,
		_legs_root.get_node("Leg1") as Node3D,
		_legs_root.get_node("Leg2") as Node3D,
		_legs_root.get_node("Leg3") as Node3D,
	]
	_height_node = visual.get_node("Height") as Node3D
	_walk_clip = ""
	_pose_clip = ""
	_use_pose("rest", 0.0)
	_walk_anim.play("stand")
	_walk_clip = "stand"
	_tail_anim.play("sway")


func _physics_process(delta: float) -> void:
	if not _grounded:
		_settle_on_floor()
	_pick_timer -= delta
	_state_timer -= delta
	_errand_cool = maxf(_errand_cool - delta, 0.0)
	_scan_hints(delta)
	_check_errand()
	_meow_timer -= delta
	if _meow_timer <= 0.0:
		_meow_timer = MEOW_GAP
		# A quiet meow while she is about her own business or trotting after the player.
		if errand == Errand.NONE and state == State.IDLE:
			_say_meow()

	if state != State.APPROACH:
		_climbing = false
	# The leash outranks the agenda: everything else waits until she is back in range.
	# An errand outranks the leash: she may leave it while the errand lasts.
	if errand == Errand.NONE and _check_leash():
		_follow(delta)
	elif not _landing():
		match state:
			State.IDLE:
				_idle(delta)
			State.APPROACH:
				_approach(delta)
			State.STALK_TOAD:
				_stalk_toad(delta)
			State.HIDE:
				_hide(delta)
			State.ON_SHELF:
				_on_shelf(delta)
			State.DESCEND:
				_descend(delta)
			State.HINT:
				_hint(delta)
			State.FETCH:
				_fetch(delta)

	# The one fall, for every state that does not own her height. A slow glide looked
	# like floating, so this drops her at a fixed speed.
	if _landing():
		_height = maxf(_height - SHELF_FALL * delta, 0.0)

	if _tail_anim != null:
		_tail_anim.speed_scale = _tail_rate * 1000.0 / TAU
	var moved := Vector2(global_position.x - _last_pos.x, global_position.z - _last_pos.z).length()
	_last_pos = global_position
	_walk_cycle(delta, moved)
	_legs_root.position.y = _height
	_height_node.position.y = _height


func _settle_on_floor() -> void:
	## One ray at the start finds the ground under her paws. Every later height, a shelf
	## or a hop down, lives on the visual body, so the root stays on this floor.
	var from := global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 4.0, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	_ground_y = hit.position.y
	global_position.y = _ground_y
	_last_pos = global_position
	_grounded = true


func enter_room(point: Vector3) -> void:
	## She comes into a new room with the player. Her own business starts over, and a
	## shelf run from the room behind her is dropped.
	_let_go_of_carry()
	global_position = Vector3(point.x + 1.4, point.y + 0.4, point.z + 0.6)
	state = State.IDLE
	errand = Errand.NONE
	target = null
	toad = null
	following = false
	_shelf_hold = false
	_height = 0.0
	_use_pose("rest", 0.1)
	_hint_spot = Vector3.ZERO
	_hint_up = false
	_climbing = false
	_meow_timer = MEOW_GAP
	_clear_shelf_run()
	_last_pos = global_position
	_grounded = false


func _say_meow() -> void:
	meow_count += 1
	DestructionManager.meow(global_position + Vector3.UP * 0.35)


func go_to_shelf(prop: Node3D, clear_all: bool = false) -> void:
	## Walk to this shelf and work it. `clear_all` keeps her up there until nothing is
	## left.
	if prop == null or not is_instance_valid(prop):
		return
	if not prop.has_method("is_high_shelf") or not prop.is_high_shelf():
		return
	_let_go_of_carry()
	errand = Errand.NONE
	toad = null
	target = prop
	_shelf_clear = clear_all
	_shelf_hold = false
	shelf_knocks = 0
	_speed_scale = SeedRNG.randf_range(0.9, 1.15)
	_reach = KNOCK_RANGE
	state = State.APPROACH


func start_shelf_story(prop: Node3D) -> void:
	## The opening chapter's shelf beat: climb up to this thing, push it off, then stay
	## on the shelf until the script names the next thing. No timer, no own choice.
	if prop == null or not is_instance_valid(prop):
		return
	if not prop.has_method("is_high_shelf") or not prop.is_high_shelf():
		return
	_let_go_of_carry()
	errand = Errand.NONE
	toad = null
	target = prop
	_shelf_clear = false
	_shelf_hold = true
	shelf_knocks = 0
	_speed_scale = 1.0
	_reach = KNOCK_RANGE
	_pose = Pose.NONE
	_pose_timer = 0.0
	state = State.APPROACH


func knock_item(prop: Node3D) -> void:
	## While she holds on the shelf, send her to the next named thing.
	if prop == null or not is_instance_valid(prop):
		return
	if not prop.has_method("is_high_shelf") or not prop.is_high_shelf():
		return
	if not _shelf_hold:
		return
	target = prop
	_shelf_meowed = false
	_shelf_pause = 0.45
	_pose_timer = 0.0
	_pose = Pose.NONE


func finish_shelf_story() -> void:
	## Done with the shelf beat: let her hop back down.
	_shelf_hold = false
	_shelf_timer = 0.0


func _walk_cycle(delta: float, moved: float) -> void:
	## Walk and stand are clips on WalkPlayer. The clip's speed follows the ground she
	## covers, so the stride keeps step with every state that moves her: a trot after
	## the player, a potter about, a stalk, the walk along a shelf. When she stands, the
	## clip blends back to the still pose.
	var speed := moved / maxf(delta, 0.0001)
	var want := clampf(speed / MOVE_SPEED, 0.0, 1.0)
	if _walk_anim == null:
		return
	if want > 0.02:
		if _walk_clip != "walk":
			_walk_anim.play("walk", 0.12)
			_walk_clip = "walk"
		_walk_anim.speed_scale = clampf(speed * STRIDE_RATE / TAU, 0.05, 10.0)
	elif _walk_clip != "stand":
		_walk_anim.play("stand", 0.12)
		_walk_anim.speed_scale = 1.0
		_walk_clip = "stand"


func _use_pose(clip: String, blend: float = 0.15, restart: bool = false) -> void:
	## Poses are clips on PosePlayer: rest, the shelf shapes, and the toad-game crouches.
	if _pose_anim == null:
		return
	if _pose_clip == clip and not restart:
		return
	_pose_anim.play(clip, blend)
	_pose_clip = clip


func lowest_paw() -> float:
	## The height of the lowest paw in the world, for the floor checks.
	var low := INF
	for leg in _legs:
		low = minf(low, (leg.global_transform * Vector3(0.0, -LEG_LENGTH, 0.0)).y)
	return low


func ground_gap() -> float:
	## A paw against the surface she stands on this moment: the floor, or a shelf.
	return lowest_paw() - (_ground_y + _height)


func _idle(delta: float) -> void:
	if _check_scare():
		return
	if _check_toad():
		return
	if _pick_timer <= 0.0:
		_pick_target()
	if target != null:
		state = State.APPROACH
		return
	# now and then she stops in her tracks to groom, because she is a cat
	if _groom_timer > 0.0:
		_groom_timer -= delta
		return
	# with nothing worth pushing she potters about, because she is a cat
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = SeedRNG.randf_range(1.8, 4.0)
		_wander_dir = Vector3(SeedRNG.randf_range(-1.0, 1.0), 0.0, SeedRNG.randf_range(-1.0, 1.0)).normalized()
		_wander_speed = SeedRNG.randf_range(0.2, 0.55)
		# she potters around the player rather than drifting off and yanking her own leash
		if player != null and is_instance_valid(player) and _flat_gap(player.global_position) > LEASH_DISTANCE * 0.6:
			var home := player.global_position - global_position
			_wander_dir = (_wander_dir * 0.35 + Vector3(home.x, 0.0, home.z).normalized()).normalized()
		elif SeedRNG.randf() < GROOM_CHANCE:
			_groom_timer = SeedRNG.randf_range(1.0, 2.5)
			return
	global_position += _wander_dir * MOVE_SPEED * _wander_speed * delta
	if _wander_dir.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(_wander_dir.x, _wander_dir.z), delta * 4.0)


func _check_leash() -> bool:
	## An errand is the one thing a leash cannot stop. The scripted shelf beat holds her
	## on the shelf too.
	if errand != Errand.NONE or _shelf_hold:
		following = false
		return false
	## Hysteresis, so she does not flicker between following and her own business at the
	## three-metre line: she starts trailing past LEASH_DISTANCE, stops inside LEASH_COMFORT.
	if player == null or not is_instance_valid(player):
		following = false
		return false
	var gap := _flat_gap(player.global_position)
	if gap > LEASH_DISTANCE:
		following = true
	elif gap <= LEASH_COMFORT:
		following = false
	return following


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _landing() -> bool:
	## True while she is off the floor in a state that does not own her height. Every walk
	## waits for the floor, so a hint or a toad that starts while she is coming down a
	## shelf cannot make her glide to it. Only the climb up, the shelf walk and the hop
	## down move her height themselves.
	if _height <= 0.0:
		return false
	return state != State.APPROACH and state != State.ON_SHELF and state != State.DESCEND


func _follow(delta: float) -> void:
	## A trot, not a scramble: she eases off as she arrives so she does not shove the
	## player around, and speeds up when the gap is wide enough to need it.
	# Off the shelf and down before she runs: a cat does not trot through the air.
	if state == State.ON_SHELF or state == State.DESCEND:
		_clear_shelf_run()
		state = State.IDLE
	# A toad is only a game, so the leash ends it at once.
	if state == State.STALK_TOAD:
		_let_toad_go()
	if _landing():
		return
	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var gap := flat.length()
	if gap > 0.01:
		var dir := flat / gap
		var speed := FOLLOW_SPEED
		if gap > CATCH_UP_DISTANCE:
			speed = CATCH_UP_SPEED
		elif gap < LEASH_DISTANCE:
			speed *= clampf((gap - LEASH_COMFORT) / (LEASH_DISTANCE - LEASH_COMFORT), 0.4, 1.0)
		global_position += dir * speed * delta
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)


func _check_scare() -> bool:
	if player == null or player.get_tree() == null:
		return false
	for node in get_tree().get_nodes_in_group("goblin"):
		var monster := node as Node3D
		if monster == null:
			continue
		if _is_ignored(monster.get_instance_id()):
			continue
		if monster.global_position.distance_to(global_position) < SCARE_RANGE:
			_finish_errand()
			state = State.HIDE
			_state_timer = SeedRNG.randf_range(SCARE_TIME * 0.8, SCARE_TIME * 1.2)
			_scared_by = monster
			return true
	return false


func _may_play_with_toads() -> bool:
	## Play is the lowest thing on her list. A shelf she is working, an errand, or a
	## dire need all come first, so a toad never pulls her off any of them.
	if errand != Errand.NONE or _shelf_clear or _shelf_hold:
		return false
	if state != State.IDLE and state != State.STALK_TOAD and state != State.HIDE:
		return false
	if target != null and is_instance_valid(target):
		return false
	if _dire_need():
		return false
	return true


func _check_toad() -> bool:
	## A toad is play, never a job. She only takes one on when nothing more important
	## is waiting, and she lets it go after a few seconds.
	if not _may_play_with_toads():
		return false
	var nearest: Node3D = null
	var best := TOAD_SIGHT
	for node in get_tree().get_nodes_in_group("toad"):
		var t := node as Node3D
		if t == null:
			continue
		if _is_ignored(t.get_instance_id()):
			continue
		var d := t.global_position.distance_to(global_position)
		if d < best:
			best = d
			nearest = t
	if nearest != null:
		toad = nearest
		state = State.STALK_TOAD
		_stalk_phase = Stalk.CREEP
		_stalk_timer = 0.0
		_pounce_timer = 0.0
		_state_timer = SeedRNG.randf_range(TOAD_INTEREST, TOAD_INTEREST * 1.6)
		return true
	return false


func _pick_target() -> void:
	_pick_timer = SeedRNG.randf_range(PICK_INTERVAL_MIN, PICK_INTERVAL_MAX)
	var candidates: Array = []
	for node in _shelf_props():
		var prop := node as Node3D
		if prop == null:
			continue
		if prop.has_method("is_high_shelf") and not prop.is_high_shelf():
			continue
		if _is_ignored(prop.get_instance_id()):
			continue
		if _shelf_in_range(prop):
			candidates.append(prop)
	if candidates.is_empty():
		target = null
		return
	target = SeedRNG.pick(candidates) as Node3D
	_speed_scale = SeedRNG.randf_range(0.85, 1.25)
	_reach = KNOCK_RANGE * SeedRNG.randf_range(0.55, 1.0)


func _shelf_in_range(prop: Node3D) -> bool:
	## Measured from the player, not from her: this is a shelf she can finish before the
	## leash calls her back.
	if player == null or not is_instance_valid(player):
		return false
	return prop.global_position.distance_to(player.global_position) <= SHELF_RUN


func _approach(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		_climbing = false
		state = State.IDLE
		return
	if _check_scare():
		_climbing = false
		return
	if target.has_method("is_high_shelf") and not target.is_high_shelf():
		target = null
		_climbing = false
		state = State.IDLE
		return

	var to_target := target.global_position - global_position
	var flat := Vector3(to_target.x, 0.0, to_target.z)
	var dir := flat.normalized()
	var flat_len := flat.length()
	if _climbing:
		# One hop up: rise quickly and step in over the board, then settle on it.
		_climb_t = minf(_climb_t + delta, CLIMB_TIME)
		var k := _climb_t / CLIMB_TIME
		var rise := 1.0 - (1.0 - k) * (1.0 - k)
		var pos := _climb_from.lerp(_climb_to, k)
		global_position = Vector3(pos.x, global_position.y, pos.z)
		_height = lerpf(_climb_from_height, _climb_to_height, rise)
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 10.0)
		if _climb_t >= CLIMB_TIME:
			_climbing = false
			global_position = Vector3(_climb_to.x, global_position.y, _climb_to.z)
			_mount_shelf(_climb_to_height)
		return
	# She walks up to the shelf on the floor, then hops. She does not push from the
	# floor, and she does not rise into the air a metre short of the shelf.
	if flat_len <= CLIMB_UNDER:
		_climbing = true
		_climb_t = 0.0
		_climb_from = Vector3(global_position.x, 0.0, global_position.z)
		var land_back := minf(flat_len, CLIMB_LAND_SHORT)
		_climb_to = Vector3(target.global_position.x - dir.x * land_back, 0.0,
			target.global_position.z - dir.z * land_back)
		_climb_from_height = _height
		_climb_to_height = _shelf_top(target)
		return
	global_position += dir * MOVE_SPEED * _speed_scale * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
	_height = maxf(_height - SHELF_FALL * delta, 0.0)


func _shelf_top(node: Node3D) -> float:
	## The surface she stands on: the prop sits on the shelf, so the top of the prop is
	## just above her feet for a thin thing and well above for a tall one.
	var top := node.global_position.y - 0.3
	if node is Destructible:
		top = node.global_position.y - (node as Destructible).size.y * 0.5
	return maxf(top, 0.0)


func _mount_shelf(top: float) -> void:
	_shelf_y = top
	_height = top
	shelf_knocks = 0
	_shelf_wanted = 99 if _shelf_clear or _shelf_hold else SeedRNG.randi_range(SHELF_KNOCKS_MIN, SHELF_KNOCKS_MAX)
	_shelf_timer = SHELF_STAY
	_shelf_pause = SeedRNG.randf_range(0.45, 1.1)
	_pose = Pose.NONE
	_pose_timer = 0.0
	_tail_rate = 0.004
	_use_pose("rest", 0.15)
	_shelf_meowed = false
	state = State.ON_SHELF
	_say_meow()
	GameState.toast.emit("%s is up on the shelf." % Names.cat)


func _shelf_props() -> Array:
	## Everything she may push: props, and pickups still held up on a shelf. The room
	## decides which things on a shelf only a cat can reach.
	var shelves: Array = []
	for node in get_tree().get_nodes_in_group("high_shelf"):
		shelves.append(node)
	for node in get_tree().get_nodes_in_group("shelf_pickup"):
		shelves.append(node)
	return shelves


func _next_shelf_prop() -> Node3D:
	## The nearest thing still up on her own shelf, so she works her way along it.
	var best: Node3D = null
	var best_gap := SHELF_LOOK
	for node in _shelf_props():
		var prop := node as Node3D
		if prop == null or not is_instance_valid(prop):
			continue
		if not prop.has_method("is_high_shelf") or not prop.is_high_shelf():
			continue
		if absf(_shelf_top(prop) - _shelf_y) > 0.7:
			continue
		var gap := _flat_gap(prop.global_position)
		if gap < best_gap:
			best_gap = gap
			best = prop
	return best


func _on_shelf(delta: float) -> void:
	## She stays up here for a while: a pause, a pose, a push, then the next one along.
	_shelf_timer -= delta
	_height = lerpf(_height, _shelf_y, delta * 10.0)

	if _pose_timer > 0.0:
		_pose_timer -= delta
		_run_pose(delta)
		return
	# the pose is over: blend back to rest, and keep the pose name so the next differs
	_use_pose("rest", 0.2)
	_tail_rate = 0.004

	if (_shelf_timer <= 0.0 or shelf_knocks >= _shelf_wanted) and not _shelf_hold:
		_leave_shelf()
		return
	if target == null or not is_instance_valid(target) or not target.has_method("is_high_shelf") or not target.is_high_shelf():
		if _shelf_hold:
			# Held for the next named thing: stay up here and wait.
			return
		target = _next_shelf_prop()
		if target == null:
			_leave_shelf()
			return
		# a small stop before the next push, so it reads as looking at it first
		_shelf_pause = SeedRNG.randf_range(0.35, 0.9)
		_shelf_meowed = false

	var flat := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z)
	if flat.length() > SHELF_REACH:
		var dir := flat.normalized()
		global_position += dir * SHELF_WALK * delta
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 6.0)
		return
	if not _shelf_meowed:
		# She meows first, then waits a beat and shoves it off.
		_shelf_meowed = true
		_shelf_pause = maxf(_shelf_pause, 0.35)
		shelf_meows += 1
		_say_meow()
	_shelf_pause -= delta
	if _shelf_pause > 0.0:
		return
	_push_off_shelf()


func _push_off_shelf() -> void:
	if target != null and target.has_method("knock_down"):
		# Push it towards the player, out over the floor, so the fall is in view rather
		# than behind the shelf line.
		var push := Vector3.ZERO
		if player != null and is_instance_valid(player):
			push = Vector3(player.global_position.x - target.global_position.x, 0.0,
				player.global_position.z - target.global_position.z)
		target.knock_down(push)
		shelf_knocks += 1
		GameState.toast.emit("%s knocked something off a shelf." % Names.cat)
	target = null
	_shelf_meowed = false
	_shelf_pause = 0.0
	_start_pose()


func _start_pose() -> void:
	## A different little something each time, so a shelf run is not one push after another.
	_pose = _pose + 1
	if _pose > Pose.STRETCH:
		_pose = Pose.LOOK
	_pose_timer = SeedRNG.randf_range(SHELF_PAUSE_MIN, SHELF_PAUSE_MAX)


func _run_pose(delta: float) -> void:
	## Each shelf pose is a looping clip on PosePlayer; only the tail pace is set here.
	match _pose:
		Pose.LOOK:
			# head up, a slow look left and right, tail high and still
			_use_pose("pose_look", 0.2)
			_tail_rate = 0.002
		Pose.GROOM:
			# head down at her shoulder, a quick lick, tail curled round
			_use_pose("pose_groom", 0.2)
			_tail_rate = 0.0015
		Pose.SIT:
			# a crouch, tail swinging slowly round her feet
			_use_pose("pose_sit", 0.2)
			_tail_rate = 0.0018
		Pose.STRETCH:
			# a long stretch, then the tail lifts straight out behind
			_use_pose("pose_stretch", 0.2)
			_tail_rate = 0.006
		_:
			pass


func _leave_shelf() -> void:
	_clear_shelf_run()
	state = State.DESCEND


func _clear_shelf_run() -> void:
	_shelf_clear = false
	_shelf_hold = false
	target = null
	_shelf_meowed = false
	_shelf_pause = 0.0
	_pose = Pose.NONE
	_pose_timer = 0.0
	_use_pose("rest", 0.2)
	_tail_rate = 0.004


func _descend(delta: float) -> void:
	## A hop down and a step forward, then her own business again.
	_height = maxf(_height - SHELF_FALL * delta, 0.0)
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	global_position += fwd * 1.2 * delta
	if _height <= 0.01:
		_height = 0.0
		state = State.IDLE
		_finish_errand()
		_pick_timer = SeedRNG.randf_range(PICK_INTERVAL_MIN, PICK_INTERVAL_MAX)



func _forget_goblins_near() -> void:
	## The whole pack, not only the one that scared her: a crowd of goblins would
	## otherwise keep her crouched for ever.
	var until := Time.get_ticks_msec() + int(SeedRNG.randf_range(SCARE_COOLDOWN_MIN, SCARE_COOLDOWN_MAX) * 1000.0)
	for node in get_tree().get_nodes_in_group("goblin"):
		var monster := node as Node3D
		if monster == null:
			continue
		if monster.global_position.distance_to(global_position) < SCARE_RANGE:
			_ignored[monster.get_instance_id()] = until


func _ignore_for(id: int, seconds: float) -> void:
	_ignored[id] = Time.get_ticks_msec() + int(seconds * 1000.0)


func _is_ignored(id: int) -> bool:
	var until: int = _ignored.get(id, 0)
	if until == 0:
		return false
	if Time.get_ticks_msec() < until:
		return true
	_ignored.erase(id)
	return false


func _stalk_toad(delta: float) -> void:
	## She is not hungry, so this is a game: creep low, freeze, pounce, pat the toad
	## about, then do it again until she has had enough and lets it go.
	if toad == null or not is_instance_valid(toad):
		_let_toad_go()
		return
	if _state_timer <= 0.0:
		_let_toad_go()
		return
	var to_toad := toad.global_position - global_position
	var flat := Vector3(to_toad.x, 0.0, to_toad.z)
	var gap := flat.length()
	# She keeps her eyes on it whatever part she is in, and the turn is slow.
	if gap > 0.001:
		var dir := flat / gap
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 6.0)
	match _stalk_phase:
		Stalk.CREEP:
			_creep(delta, flat, gap)
		Stalk.HOLD:
			_hold(delta)
		Stalk.POUNCE:
			_pounce(delta, flat, gap)
		Stalk.BAT:
			_bat(delta, gap)


func _creep(delta: float, flat: Vector3, gap: float) -> void:
	## Low to the floor and slow, so the toad has a chance to bolt. That is the game.
	_use_pose("creep", 0.25)
	_tail_rate = 0.008
	if gap > 0.001:
		global_position += (flat / gap) * CREEP_SPEED * delta
	if gap <= POUNCE_NEAR:
		_stalk_phase = Stalk.HOLD
		_stalk_timer = SeedRNG.randf_range(POUNCE_HOLD_MIN, POUNCE_HOLD_MAX)


func _hold(delta: float) -> void:
	## The freeze before the leap: as still as she can be, with only the tail moving.
	_use_pose("hold", 0.15)
	_tail_rate = 0.014
	_stalk_timer -= delta
	if _stalk_timer <= 0.0:
		_start_pounce()


func _start_pounce() -> void:
	_stalk_phase = Stalk.POUNCE
	_pounce_timer = POUNCE_TIME
	_use_pose("pounce", 0.04, true)
	_tail_rate = 0.004


func _pounce(delta: float, flat: Vector3, gap: float) -> void:
	## One fast leap. She is playing, so she lands beside the toad and does not eat it.
	_pounce_timer -= delta
	if gap > 0.001:
		global_position += (flat / gap) * POUNCE_SPEED * delta
	# the "pounce" clip gives the shallow arc over the leap
	if _pounce_timer <= 0.0 or gap <= BAT_RANGE:
		_stalk_phase = Stalk.BAT
		_stalk_timer = SeedRNG.randf_range(BAT_TIME_MIN, BAT_TIME_MAX)
		# the toad throws itself clear, which is the start of the next round
		if toad != null and is_instance_valid(toad) and toad.has_method("bolt"):
			toad.call("bolt", global_position)


func _bat(delta: float, gap: float) -> void:
	## She sits by it and pats it, and the toad jumps away. When it is clear again she
	## creeps back in for the next pounce.
	_use_pose("bat", 0.12)
	_tail_rate = 0.008
	_stalk_timer -= delta
	if gap > POUNCE_NEAR * 1.4:
		_stalk_phase = Stalk.CREEP
		return
	if _stalk_timer <= 0.0:
		_start_pounce()


func _let_toad_go() -> void:
	## She was never hungry. After a while the game is over, and she wanders off to
	## find something to push.
	if toad != null and is_instance_valid(toad):
		GameState.toast.emit("%s lets the toad go." % Names.cat)
	_drop_toad_play()
	_pick_timer = 0.4


func _drop_toad_play() -> void:
	## She leaves the toad where it is, and remembers it for a while, so the same one
	## cannot hold her again straight away.
	if toad != null and is_instance_valid(toad):
		_ignore_for(toad.get_instance_id(), SeedRNG.randf_range(TOAD_COOLDOWN_MIN, TOAD_COOLDOWN_MAX))
	toad = null
	_stalk_phase = Stalk.CREEP
	_stalk_timer = 0.0
	_pounce_timer = 0.0
	_use_pose("rest", 0.15)
	_tail_rate = 0.004
	if state == State.STALK_TOAD:
		state = State.IDLE


func _hide(_delta: float) -> void:
	_use_pose("crouch", 0.2)
	if _state_timer <= 0.0:
		# She comes out even if the goblins are still there, and stays out for a
		# moment. Without this she crouches and stands up in a loop.
		_use_pose("rest", 0.15)
		_forget_goblins_near()
		_scared_by = null
		state = State.IDLE
		_check_toad()
		_check_scare()


## ---------------------------------------------------------------- errands


func _check_errand() -> void:
	## The one place that decides whether she steps outside her own business. A new
	## errand goes here as one more test, plus a case in the state dispatch.
	if errand != Errand.NONE or _errand_cool > 0.0 or _shelf_hold:
		return
	# Toad play is only a game, so a real need stops it. Every other state is busy
	# with something that already outranks an errand.
	if state != State.IDLE and state != State.STALK_TOAD:
		return
	if _need_rescue():
		return
	_need_hint()


func _dire_need() -> bool:
	## One heart's worth left, or half of a short bar: the demo starts on a single
	## heart. Low glitter counts as dire too.
	if GameState.finished or not GameState.running:
		return false
	var low_hearts := GameState.hp <= minf(float(RESCUE_HEARTS) * GameState.HP_PER_HEART, GameState.max_hp() * 0.5)
	var low_glitter := GlitterPouch.total() <= RESCUE_GLITTER
	return low_hearts or low_glitter


func _need_rescue() -> bool:
	## Dire means one heart or less, or almost no glitter. She goes hunting for a shelf
	## she can knock clear, which pays out stickers and glitter for the player.
	if not _dire_need():
		return false
	var shelf := _nearest_shelf(RESCUE_RANGE)
	if shelf == null:
		return false
	var low_hearts := GameState.hp <= minf(float(RESCUE_HEARTS) * GameState.HP_PER_HEART, GameState.max_hp() * 0.5)
	_drop_toad_play()
	_start_errand(Errand.RESCUE, shelf)
	target = shelf
	_reach = KNOCK_RANGE * 0.8
	_speed_scale = 1.25
	state = State.APPROACH
	GameState.toast.emit("Low on %s. %s is off to find something." % [
		"hearts" if low_hearts else "glitter", Names.cat])
	return true


func _need_hint() -> bool:
	## A thing the player needs and has missed, or a marker in group "hint" for a
	## direction. A marker can give its own words with a hint_text() method. A pickup
	## she can carry is always taken before one she cannot, so she fetches a jar on the
	## floor rather than sitting by a jar on a shelf.
	var carry: Node3D = null
	var carry_gap := HINT_RANGE
	var carry_need := ""
	var stuck: Node3D = null
	var stuck_gap := HINT_RANGE
	var stuck_need := ""
	for node in get_tree().get_nodes_in_group("pickup"):
		var item := node as Node3D
		if item == null or not is_instance_valid(item):
			continue
		var id := item.get_instance_id()
		if float(_waited.get(id, 0.0)) < HINT_PATIENCE:
			continue
		if _hinted_ids.has(id):
			continue
		var need := _hint_need(item)
		if need == "" or _hinted_kinds.has(need):
			continue
		var gap := _flat_gap(item.global_position)
		if _can_carry(item):
			if gap < carry_gap:
				carry_gap = gap
				carry = item
				carry_need = need
		elif gap < stuck_gap:
			stuck_gap = gap
			stuck = item
			stuck_need = need
	var best: Node3D = carry if carry != null else stuck
	var best_need: String = carry_need if carry != null else stuck_need
	if best == null:
		var mark_best: Node3D = null
		var mark_gap := HINT_RANGE
		var mark_need := ""
		for node in get_tree().get_nodes_in_group("hint"):
			var mark := node as Node3D
			if mark == null or not is_instance_valid(mark):
				continue
			var mark_id := mark.get_instance_id()
			if _hinted_ids.has(mark_id):
				continue
			if _flat_gap(mark.global_position) < HINT_NEAR:
				continue
			var gap := _flat_gap(mark.global_position)
			if gap < mark_gap:
				mark_gap = gap
				mark_best = mark
				mark_need = "mark:%d" % mark_id
		best = mark_best
		best_need = mark_need
	if best == null:
		return false
	_mark_hinted(best, best_need)
	_drop_toad_play()
	if carry != null:
		_start_errand(Errand.FETCH, best)
		state = State.FETCH
		return true
	_start_errand(Errand.HINT, best)
	state = State.HINT
	return true


func _can_carry(item: Node3D) -> bool:
	## True when the cat may pick it up and carry it: on the floor and not locked on a
	## shelf, already taken, falling, or in her mouth now.
	return item is Pickup and (item as Pickup).can_be_carried()


func _hint_need(item: Node3D) -> String:
	## The key of what this thing would fix, or "" when the player does not need it.
	## Only two things count: a colour that is nearly empty and a sticker still missing.
	if item is GlitterCache:
		var colour := (item as GlitterCache).colour
		if not ComponentPocket.has_glitter(colour):
			return ""
		if GlitterPouch.count(colour) > LOW_GLITTER:
			return ""
		return "glitter:%d" % colour
	if item is ComponentDrop:
		var drop := item as ComponentDrop
		var kind := ComponentPocket.KIND_CARRIER
		var value: int = drop.carrier
		if drop.colour >= 0:
			kind = ComponentPocket.KIND_GLITTER
			value = drop.colour
		elif drop.twist >= 0:
			kind = ComponentPocket.KIND_TWIST
			value = drop.twist
		if ComponentPocket.is_found(kind, value):
			return ""
		return "sticker:%d:%d" % [kind, value]
	if item is ComponentCache:
		var cache := item as ComponentCache
		if cache.carrier >= 0 and not ComponentPocket.is_found(ComponentPocket.KIND_CARRIER, cache.carrier):
			return "sticker:%d:%d" % [ComponentPocket.KIND_CARRIER, cache.carrier]
		if cache.twist != SpellSpec.Twist.NONE and not ComponentPocket.is_found(ComponentPocket.KIND_TWIST, cache.twist):
			return "sticker:%d:%d" % [ComponentPocket.KIND_TWIST, cache.twist]
		return ""
	return ""


func _mark_hinted(item: Node3D, need: String) -> void:
	## Both the thing and its kind go quiet for a while. Without the kind check a level
	## with ten Blue jars would walk her to a new one every errand.
	_hinted_ids[item.get_instance_id()] = HINT_REPEAT
	if need != "":
		_hinted_kinds[need] = HINT_REPEAT


func _nearest_shelf(limit: float) -> Node3D:
	var best: Node3D = null
	var best_gap := limit
	for node in _shelf_props():
		var prop := node as Node3D
		if prop == null or not is_instance_valid(prop):
			continue
		if not prop.has_method("is_high_shelf") or not prop.is_high_shelf():
			continue
		var gap := _flat_gap(prop.global_position)
		if gap < best_gap:
			best_gap = gap
			best = prop
	return best


func _start_errand(kind: int, thing: Node3D) -> void:
	errand = kind
	errand_target = thing
	following = false
	target = null
	_errand_timer = HINT_SIT
	_meowed = false
	# The standing spot is worked out once, from where the player stands when the errand
	# starts, so it cannot wander under her own feet while she walks to it.
	_hint_up = kind == Errand.HINT and _up_on_shelf(thing)
	_hint_spot = global_position
	if thing != null and is_instance_valid(thing):
		_hint_spot = _hint_stand(thing)


func _finish_errand() -> void:
	_let_go_of_carry()
	if errand == Errand.NONE:
		return
	errand = Errand.NONE
	errand_target = null
	_meowed = false
	_errand_timer = 0.0
	_errand_cool = ERRAND_COOLDOWN
	_pose = Pose.NONE
	_pose_timer = 0.0
	_use_pose("rest", 0.15)
	_hint_spot = Vector3.ZERO
	_hint_up = false
	state = State.IDLE
	_pick_timer = SeedRNG.randf_range(PICK_INTERVAL_MIN, PICK_INTERVAL_MAX)


func _scan_hints(delta: float) -> void:
	## Twice a second, count how long each pickup has sat away from the player. An item
	## nobody has walked near for HINT_PATIENCE seconds becomes a hint.
	_age_hints(delta)
	_hint_scan -= delta
	if _hint_scan > 0.0:
		return
	_hint_scan = HINT_SCAN
	if player == null or not is_instance_valid(player):
		return
	var seen := {}
	for node in get_tree().get_nodes_in_group("pickup"):
		var item := node as Node3D
		if item == null or not is_instance_valid(item):
			continue
		var id := item.get_instance_id()
		var waited: float = _waited.get(id, 0.0)
		if item.global_position.distance_to(player.global_position) < HINT_NEAR:
			waited = 0.0
		else:
			waited += HINT_SCAN
		seen[id] = waited
	_waited = seen


func _up_on_shelf(node: Node3D) -> bool:
	## True while a thing is still held up where the player cannot reach it, on a shelf or
	## a trellis. Only the cat can bring it down.
	if node == null or not is_instance_valid(node):
		return false
	return node.has_method("is_high_shelf") and node.is_high_shelf()


func _hint_stand(item: Node3D) -> Vector3:
	## Where she sits to point at something. On the floor that is the thing itself. Up on
	## a shelf it is a spot out in front, on the player's side, past the counter or the
	## fence the shelf is fixed to: standing under it put her inside the woodwork, where
	## the player could not see her or what she was pointing at.
	if not _up_on_shelf(item):
		return item.global_position
	var point := item.global_position
	var out := Vector3.ZERO
	if player != null and is_instance_valid(player):
		out = Vector3(player.global_position.x - point.x, 0.0, player.global_position.z - point.z)
	if out.length_squared() < 0.25:
		out = Vector3(global_position.x - point.x, 0.0, global_position.z - point.z)
	if out.length_squared() < 0.25:
		out = Vector3(0.0, 0.0, 1.0)
	return point + out.normalized() * HINT_SHELF_STAND


func _hint(delta: float) -> void:
	## She walks to the thing, sits by it and meows. A thing up on a shelf is behind a
	## counter or a fence, so she stops on open floor in front of it and looks up: the
	## player sees what she means, and she does not walk into the woodwork. If a shelf is
	## close, she pushes something off it as she leaves: a crash carries further than a
	## meow.
	if errand_target == null or not is_instance_valid(errand_target):
		_finish_errand()
		return
	var to_spot := Vector3(_hint_spot.x - global_position.x, 0.0, _hint_spot.z - global_position.z)
	var gap := to_spot.length()
	# On the floor she stops a step beside the thing. For a shelf she walks to the whole
	# standing spot, because that spot is already the step out from the counter.
	var stop := HINT_STAND_NEAR if _hint_up else HINT_SIT_GAP
	if gap > stop:
		var dir := to_spot / gap
		global_position += dir * FOLLOW_SPEED * delta
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
		return
	# beside it: down on her haunches, facing the thing
	var look := Vector3(errand_target.global_position.x - global_position.x, 0.0,
		errand_target.global_position.z - global_position.z)
	_use_pose("hint", 0.2)
	if look.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.z), delta * 4.0)
	if not _meowed:
		_meowed = true
		_say_meow()
		GameState.toast.emit("%s meows at %s." % [Names.cat, _hint_name(errand_target)])
		return
	_errand_timer -= delta
	if _errand_timer > 0.0:
		return
	var shelf := _nearest_shelf(HINT_SHELF_RANGE)
	if shelf != null:
		target = shelf
		_reach = KNOCK_RANGE
		_use_pose("rest", 0.15)
		state = State.APPROACH
		return
	_finish_errand()


func _fetch(delta: float) -> void:
	## A thing the player needs and has walked away from. She walks to it, takes it in
	## her mouth, trots to the player and sets it down beside them, a little outside
	## the magnet so the player still takes it by hand.
	if _carried == null:
		var item := errand_target as Pickup
		if item == null or not is_instance_valid(item) or not item.can_be_carried():
			_finish_errand()
			return
		var rest := item.rest_position()
		_carry_lift = clampf(rest.y - _floor_under(rest), 0.0, CARRY_LIFT_MAX)
		var to_item := Vector3(item.global_position.x - global_position.x, 0.0,
			item.global_position.z - global_position.z)
		var gap := to_item.length()
		if gap > FETCH_GRAB:
			var dir := to_item / gap
			global_position += dir * FOLLOW_SPEED * delta
			rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
			_use_pose("rest", 0.15)
			return
		_carried = item
		_carried.pick_up()
		_carry_item()
		_say_meow()
		GameState.toast.emit("%s picks up %s." % [Names.cat, _hint_name(item)])
		return
	if not is_instance_valid(_carried):
		_carried = null
		_finish_errand()
		return
	if player == null or not is_instance_valid(player):
		_finish_errand()
		return
	var to_player := Vector3(player.global_position.x - global_position.x, 0.0,
		player.global_position.z - global_position.z)
	var gap := to_player.length()
	if gap > FETCH_SET_DOWN:
		var dir := to_player / gap
		global_position += dir * FOLLOW_SPEED * delta
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 8.0)
		_use_pose("rest", 0.15)
		_carry_item()
		return
	var ahead := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if gap > 0.001:
		ahead = to_player / gap
	_set_down_carried(ahead)


func _carry_item() -> void:
	if _carried == null or not is_instance_valid(_carried):
		return
	var fwd := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	_carried.global_position = global_position + fwd * CARRY_AHEAD + Vector3.UP * CARRY_UP


func _set_down_carried(ahead: Vector3) -> void:
	## Put the thing in her mouth on the floor a step in front of her, at the height it
	## rested at before she took it, so a jar neither sinks nor floats.
	var item := _carried
	_carried = null
	if item == null or not is_instance_valid(item):
		_finish_errand()
		return
	var point := global_position + ahead * FETCH_PLACE_AHEAD
	point.y = _floor_under(point) + _carry_lift
	item.set_down(point)
	_say_meow()
	GameState.toast.emit("%s sets %s down for you." % [Names.cat, _hint_name(item)])
	_finish_errand()


func _floor_under(point: Vector3) -> float:
	## The surface under a spot: the floor, or a low shelf or step. Used for setting a
	## carried pickup down, and for measuring how high its own resting spot sits.
	var from := point + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 2.5, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return point.y
	return hit.position.y


func _let_go_of_carry() -> void:
	## Let go of a carried pickup on the floor under it. An errand can end early (a
	## new room, a fright), and a jar must never stay stuck in the air.
	if _carried == null:
		return
	var item := _carried
	_carried = null
	if not is_instance_valid(item):
		return
	var point := item.global_position
	point.y = _floor_under(point) + _carry_lift
	item.set_down(point)


func _age_hints(delta: float) -> void:
	for table in [_hinted_ids, _hinted_kinds]:
		for key in table.keys():
			var left: float = table[key] - delta
			if left <= 0.0:
				table.erase(key)
			else:
				table[key] = left


func _hint_name(node: Node3D) -> String:
	if node is GlitterCache:
		return "a jar of %s glitter" % SpellSpec.glitter_name((node as GlitterCache).colour)
	if node is ComponentDrop or node is ComponentCache:
		return "a sticker"
	if node.has_method("hint_text"):
		return str(node.call("hint_text"))
	return "something you missed"
