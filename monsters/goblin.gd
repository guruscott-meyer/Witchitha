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
## He is a little kid first and a goblin second: a big head on short legs, bright
## overalls in a different colour on each one, and one shoe lost somewhere. The long
## pointed ears, the sharp teeth and the claws are what give him away.

enum Kind { THROWER, SLINGSHOT, FLYER, LID, POGO, SKIPPER, LEADER, SHY }

const RIBBON_COLOURS := [
	Color(0.93, 0.35, 0.35), Color(0.35, 0.6, 0.93), Color(0.95, 0.82, 0.3),
	Color(0.5, 0.85, 0.45), Color(0.9, 0.5, 0.85),
]
## The overalls: the one thing every one of them wears, and never the same colour
## twice in one pack.
const OVERALL_COLOURS := [
	Color(0.3, 0.44, 0.76), Color(0.8, 0.3, 0.33), Color(0.88, 0.72, 0.3),
	Color(0.4, 0.68, 0.44), Color(0.82, 0.52, 0.7), Color(0.52, 0.42, 0.72),
	Color(0.85, 0.55, 0.28),
]
## The shirt under the overalls, so the straps read against it.
const SHIRT_COLOURS := [
	Color(0.92, 0.88, 0.78), Color(0.86, 0.76, 0.6), Color(0.72, 0.84, 0.9),
	Color(0.93, 0.82, 0.86), Color(0.78, 0.86, 0.68),
]
const HAIR_COLOURS := [
	Color(0.3, 0.2, 0.14), Color(0.55, 0.32, 0.16), Color(0.85, 0.7, 0.3),
	Color(0.18, 0.14, 0.12),
]
## Goblin green, a shade lighter or darker on each kid.
const SKIN := Color(0.55, 0.72, 0.42)
const CLAW := Color(0.94, 0.9, 0.78)
const TOOTH := Color(0.96, 0.94, 0.86)
const MOUTH := Color(0.26, 0.12, 0.12)
## Most of the pack throw gravel, and the rest is a thin slice each.
const KIND_WEIGHTS := [0.34, 0.12, 0.12, 0.12, 0.12, 0.08, 0.05, 0.05]
const KIND_NAMES := ["thrower", "slingshot", "propeller", "bin lid", "pogo", "skipping rope", "leader", "shy"]

const THROW_RANGE := 14.0
const SLINGSHOT_RANGE := 24.0
const SLINGSHOT_SPEED := 21.0
const FLIGHT_TIME := 1.3
const FLIGHT_LIFT := 3.5
const FLIGHT_COOLDOWN := 4.5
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
## How far the arms and legs swing at a run, and how fast one metre of walking turns
## the stride.
const WALK_SWING := 0.75
const WALK_RATE := 9.0

var kind := Kind.THROWER
var throw_timer := 0.0
var throw_cooldown := 2.4
var preferred_range := 5.0
var scared_timer := 0.0
## Seconds of flight left. Above zero, the propeller lifts him.
var flying := 0.0
## How few goblins must be left before the shy one bolts.
var shy_crowd := SHY_CROWD
var _flight_wait := 0.0
var _propeller: MeshInstance3D
var _rope_pivot: Node3D
var _rope_swing := 0.0
var _rope_wait := 0.0
var _rope_hits := 0
var _hide_wait := 0.0
var _hide_spot := Vector3.ZERO
var _bolt_wait := 0.0
var _wobble := 0.0
var _bob_phase := 0.0
## The arms and legs sit on hip and shoulder pivots, so they can swing.
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _walk := 0.0
var _swing := 0.0
var _shake := 0.0


func _init() -> void:
	## Rolled here, before the body is built, so the gear is on from the first frame.
	kind = SeedRNG.pick_weighted(KIND_WEIGHTS)


func _ready() -> void:
	max_hp = LEADER_HP if kind == Kind.LEADER else 30.0
	hp = max_hp
	move_speed = 2.3
	tags = ["goblin"]
	throw_cooldown = SeedRNG.randf_range(1.8, 3.2)
	_bob_phase = SeedRNG.randf_range(0.0, TAU)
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


func _build() -> void:
	super._build()
	_wobble = SeedRNG.randf_range(0.0, TAU)
	_build_kid()
	_build_gear()


func _build_kid() -> void:
	## Short legs, a round belly and a head too big for the body: the proportions of a
	## kid in a playground, not a small adult.
	var skin := SKIN.lightened(SeedRNG.randf_range(-0.08, 0.1))
	var overall: Color = SeedRNG.pick(OVERALL_COLOURS)
	var shirt: Color = SeedRNG.pick(SHIRT_COLOURS)
	var hair: Color = SeedRNG.pick(HAIR_COLOURS)

	# the overall shorts, then each leg on its own hip pivot so it can swing
	register_mesh(Grey.mesh_box(self, Vector3(0.0, 0.35, 0.0), Vector3(0.38, 0.18, 0.3), overall), overall)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var hip := Node3D.new()
		hip.position = Vector3(side_f * 0.1, 0.36, 0.0)
		add_child(hip)
		_legs.append(hip)
		Grey.mesh_box(hip, Vector3(0.0, -0.06, 0.0), Vector3(0.15, 0.14, 0.18), overall)
		Grey.mesh_box(hip, Vector3(0.0, -0.2, 0.0), Vector3(0.11, 0.2, 0.12), skin)
		if side_f < 0.0:
			Grey.mesh_box(hip, Vector3(0.0, -0.31, 0.03), Vector3(0.14, 0.1, 0.21), Color(0.34, 0.26, 0.24))
			Grey.mesh_box(hip, Vector3(0.0, -0.26, 0.0), Vector3(0.12, 0.04, 0.15), Color(0.22, 0.17, 0.16))
		else:
			# the foot he walks on instead: claws over the toes
			Grey.mesh_box(hip, Vector3(0.0, -0.325, 0.05), Vector3(0.13, 0.07, 0.2), skin)
			for toe in 3:
				Grey.mesh_cylinder(hip, Vector3((float(toe) - 1.0) * 0.04, -0.335, 0.155),
					0.012, 0.04, CLAW, Vector3(PI * 0.5, 0.0, 0.0), 0.0)

	# a round shirt belly, then the overall bib and its straps over the shoulders
	register_mesh(Grey.mesh_box(self, Vector3(0.0, 0.53, 0.0), Vector3(0.36, 0.3, 0.28), shirt), shirt)
	Grey.mesh_box(self, Vector3(0.0, 0.54, 0.145), Vector3(0.25, 0.21, 0.04), overall)
	Grey.mesh_box(self, Vector3(0.0, 0.51, 0.168), Vector3(0.13, 0.1, 0.015), overall.darkened(0.14))
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		Grey.mesh_box(self, Vector3(side_f * 0.1, 0.67, 0.0), Vector3(0.055, 0.03, 0.26), overall, Vector3(0.2, 0.0, 0.0))
		Grey.mesh_cylinder(self, Vector3(side_f * 0.09, 0.63, 0.168), 0.022, 0.02,
			Color(0.96, 0.9, 0.6), Vector3(PI * 0.5, 0.0, 0.0))

	# short arms on shoulder pivots, out of short sleeves, with clawed hands
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side_f * 0.23, 0.62, 0.0)
		shoulder.rotation.z = -side_f * 0.12
		add_child(shoulder)
		_arms.append(shoulder)
		Grey.mesh_box(shoulder, Vector3(0.0, -0.06, 0.0), Vector3(0.1, 0.13, 0.11), shirt)
		Grey.mesh_box(shoulder, Vector3(side_f * 0.045, -0.17, 0.02), Vector3(0.08, 0.16, 0.09),
			skin, Vector3(0.0, 0.0, side_f * 0.3))
		var hand_at := Vector3(side_f * 0.075, -0.25, 0.03)
		register_mesh(Grey.mesh_sphere(shoulder, hand_at, 0.062, skin), skin)
		# three claws a hand, so a swipe reads as a scratch and not a slap
		for claw in 3:
			Grey.mesh_cylinder(shoulder, hand_at + Vector3((float(claw) - 1.0) * 0.035, -0.05, 0.03),
				0.014, 0.06, CLAW, Vector3(PI, 0.0, side_f * 0.2), 0.0)

	# the big head, with long pointed ears, a pointed nose and a mouth full of teeth
	register_mesh(Grey.mesh_sphere(self, Vector3(0.0, 0.83, 0.0), 0.22, skin), skin)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var ear_base := Vector3(side_f * 0.19, 0.86, -0.01)
		var out := Vector3(0.87 * side_f, 0.5, 0.0)
		var tilt := Vector3(0.0, 0.0, -side_f * 1.05)
		register_mesh(Grey.mesh_cylinder(self, ear_base + out * 0.16, 0.075, 0.32, skin, tilt, 0.0), skin)
		Grey.mesh_cylinder(self, ear_base + out * 0.15 + Vector3(0.0, 0.0, 0.035), 0.04, 0.24,
			Color(0.86, 0.55, 0.52), tilt, 0.0)

	# eyes under steep brows, so the grin comes with a look to match it
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		Grey.mesh_sphere(self, Vector3(side_f * 0.085, 0.87, 0.19), 0.05, Color(0.95, 0.9, 0.45))
		Grey.mesh_sphere(self, Vector3(side_f * 0.085, 0.87, 0.225), 0.024, Color(0.1, 0.09, 0.08))
		Grey.mesh_box(self, Vector3(side_f * 0.09, 0.935, 0.19), Vector3(0.1, 0.03, 0.03), hair,
			Vector3(0.0, 0.0, side_f * 0.35))
	# a long pointed nose over a wide mouth: upper fangs down, lower ones up
	Grey.mesh_cylinder(self, Vector3(0.0, 0.8, 0.24), 0.05, 0.1, skin.darkened(0.06), Vector3(PI * 0.5, 0.0, 0.0), 0.0)
	Grey.mesh_sphere(self, Vector3(0.0, 0.8, 0.29), 0.022, skin.darkened(0.02))
	Grey.mesh_box(self, Vector3(0.0, 0.745, 0.185), Vector3(0.15, 0.05, 0.03), MOUTH)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		Grey.mesh_cylinder(self, Vector3(side_f * 0.055, 0.735, 0.2), 0.018, 0.05, TOOTH, Vector3(PI, 0.0, 0.0), 0.0)
		Grey.mesh_cylinder(self, Vector3(side_f * 0.028, 0.742, 0.2), 0.012, 0.035, TOOTH, Vector3.ZERO, 0.0)

	# three spikes of hair, then the tell: a hair ribbon
	for spike in 3:
		var lean := (float(spike) - 1.0) * 0.3
		Grey.mesh_cylinder(self, Vector3(lean * 0.1, 1.0, -0.02), 0.05, 0.12, hair,
			Vector3(lean * 0.5, 0.0, -lean * 0.7), 0.0)
	var ribbon_colour: Color = SeedRNG.pick(RIBBON_COLOURS)
	register_mesh(Grey.mesh_box(self, Vector3(0.14, 0.98, 0.08), Vector3(0.13, 0.07, 0.07), ribbon_colour), ribbon_colour)


func _build_gear() -> void:
	match kind:
		Kind.SLINGSHOT:
			# a forked stick held out in front, so the longer reach is visible
			var wood := Color(0.45, 0.32, 0.2)
			Grey.mesh_box(self, Vector3(0.26, 0.55, 0.22), Vector3(0.04, 0.28, 0.04), wood, Vector3(0.0, 0.0, 0.45))
			Grey.mesh_box(self, Vector3(0.26, 0.55, 0.22), Vector3(0.04, 0.28, 0.04), wood, Vector3(0.0, 0.0, -0.45))
			Grey.mesh_box(self, Vector3(0.26, 0.68, 0.22), Vector3(0.2, 0.02, 0.02), Color(0.85, 0.5, 0.35))
		Kind.FLYER:
			# a rounded wool beanie pulled down over the ears, with a propeller on top:
			# it spins slowly at rest and fast in the air
			var cap_colour := Color(0.9, 0.4, 0.45)
			register_mesh(Grey.mesh_cylinder(self, Vector3(0, 0.9, 0), 0.235, 0.07, cap_colour), cap_colour)
			var dome := Grey.mesh_sphere(self, Vector3(0, 0.94, 0), 0.225, cap_colour)
			dome.scale = Vector3(1.0, 0.9, 1.0)
			register_mesh(dome, cap_colour)
			Grey.mesh_sphere(self, Vector3(0, 1.15, 0), 0.035, Color(0.35, 0.3, 0.28))
			_propeller = Grey.mesh_box(self, Vector3(0, 1.19, 0), Vector3(0.36, 0.02, 0.07), Color(0.95, 0.85, 0.3))
			register_mesh(_propeller, Color(0.95, 0.85, 0.3))
		Kind.LID:
			# a dustbin lid held up in front, the size of his chest
			var lid_colour := Color(0.72, 0.75, 0.78)
			var lid := Grey.mesh_cylinder(self, Vector3(0.0, 0.52, 0.32), 0.3, 0.05, lid_colour, Vector3(PI * 0.5, 0.0, 0.0))
			register_mesh(lid, lid_colour)
		Kind.POGO:
			# a pogo stick he rides: the handlebar sits where his raised hands land and the
			# footplate sits under his swung-forward feet, so he hangs on instead of walking
			var metal := Color(0.72, 0.72, 0.75)
			Grey.mesh_cylinder(self, Vector3(0.0, 0.35, 0.28), 0.03, 0.6, metal)
			Grey.mesh_box(self, Vector3(0.0, 0.59, 0.28), Vector3(0.5, 0.05, 0.06), Color(0.3, 0.3, 0.34))
			Grey.mesh_sphere(self, Vector3(0.0, 0.66, 0.28), 0.035, Color(0.3, 0.3, 0.34))
			for ring in 4:
				Grey.mesh_cylinder(self, Vector3(0.0, 0.13 + float(ring) * 0.045, 0.28), 0.06, 0.035,
					Color(0.62, 0.64, 0.68))
			Grey.mesh_box(self, Vector3(0.0, 0.08, 0.28), Vector3(0.3, 0.045, 0.18), Color(0.34, 0.34, 0.37))
			Grey.mesh_cylinder(self, Vector3(0.0, 0.03, 0.28), 0.035, 0.06, Color(0.22, 0.2, 0.2))
		Kind.SKIPPER:
			# the rope lives on a pivot, so one spin sweeps a full circle
			_rope_pivot = Node3D.new()
			_rope_pivot.position = Vector3(0.0, 0.55, 0.0)
			add_child(_rope_pivot)
			Grey.mesh_box(_rope_pivot, Vector3(0.0, 0.0, 0.9), Vector3(0.05, 0.04, 1.8), Color(0.85, 0.4, 0.42))
			_rope_pivot.visible = false
		Kind.LEADER:
			# the paper crown the whole pack listens to
			var crown_colour := Color(0.95, 0.82, 0.3)
			register_mesh(Grey.mesh_cylinder(self, Vector3(0, 1.06, 0), 0.17, 0.06, crown_colour, Vector3.ZERO, 0.2), crown_colour)
			for i in 3:
				var angle := TAU * float(i) / 3.0
				Grey.mesh_box(self, Vector3(sin(angle) * 0.15, 1.12, cos(angle) * 0.15),
					Vector3(0.05, 0.08, 0.05), crown_colour)
		Kind.SHY:
			# a satchel he clutches, and no other gear at all
			var satchel := Color(0.35, 0.45, 0.55)
			register_mesh(Grey.mesh_box(self, Vector3(0.0, 0.4, -0.22), Vector3(0.26, 0.22, 0.1), satchel), satchel)
			Grey.mesh_box(self, Vector3(0.13, 0.57, -0.03), Vector3(0.05, 0.3, 0.05), satchel, Vector3(0.25, 0.0, 0.5))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)


func _animate(delta: float) -> void:
	## His arms and legs swing on their pivots, faster the further he walks and still
	## when he stands. Without this a pack on the move read as a row of dolls.
	if dead:
		return
	if kind == Kind.POGO:
		_hang_on(delta)
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	var target := clampf(speed / maxf(move_speed, 0.01), 0.0, 1.0)
	_swing = move_toward(_swing, target, delta * 5.0)
	_walk += delta * speed * WALK_RATE
	var amp := WALK_SWING * _swing + 0.05
	for i in _legs.size():
		_legs[i].rotation.x = sin(_walk + PI * float(i)) * amp
	for i in _arms.size():
		# arms swing against the leg on the same side, as a walking person does
		_arms[i].rotation.x = -sin(_walk + PI * float(i)) * amp * 0.8


func _hang_on(delta: float) -> void:
	## The pogo kid does not walk. Both hands are clamped to the handlebar and both
	## feet are on the footplate, and he shakes as the stick bounces under him.
	_shake += delta * 16.0
	for i in _arms.size():
		var side := -1.0 if i == 0 else 1.0
		_arms[i].rotation.z = -side * 0.25
		_arms[i].rotation.x = -1.35 + sin(_shake) * 0.03
	for i in _legs.size():
		var side := -1.0 if i == 0 else 1.0
		_legs[i].rotation.z = side * 0.12
		_legs[i].rotation.x = -0.4


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _propeller != null:
		_propeller.rotation.y += delta * (30.0 if flying > 0.0 else 3.0)
	_tick_rope(delta)
	scared_timer = maxf(scared_timer - delta, 0.0)
	_rope_wait = maxf(_rope_wait - delta, 0.0)
	throw_timer += delta

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized()

	if flying > 0.0:
		# The propeller carries him a short way: up first, then a slow glide.
		flying -= delta
		velocity.x = dir.x * move_speed * 1.6
		velocity.z = dir.z * move_speed * 1.6
		if flying > FLIGHT_TIME * 0.45:
			velocity.y = FLIGHT_LIFT
		else:
			velocity.y = maxf(velocity.y - 12.0 * delta, -3.0)
		_face_motion()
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
		velocity.x = -dir.x * move_speed * 1.4
		velocity.z = -dir.z * move_speed * 1.4
		_bob_phase += delta * 12.0
		_face_motion()
		return

	if kind == Kind.SHY:
		_think_shy(delta, dir)
		_try_throw(dist)
		return

	if dist > 18.0:
		# idle wobble when the player is far away, so the playground still looks alive
		velocity.x = cos(_wobble) * 0.45
		velocity.z = sin(_wobble * 0.8) * 0.45
		_wobble += delta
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
	velocity.x = (dir.x * approach + strafe.x) * move_speed
	velocity.z = (dir.z * approach + strafe.z) * move_speed

	if flat.length_squared() > 0.01:
		# He keeps his throwing stance while he holds his ground or steps in. When his
		# feet carry him away from her he turns and runs, like she and the cat do:
		# facing her while backing off read as the wrong way round.
		if velocity.x * dir.x + velocity.z * dir.z < -0.05:
			_face_motion()
		else:
			rotation.y = atan2(dir.x, dir.z)

	_bob_phase += delta * 7.0

	_try_throw(dist)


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
	## The far side of the nearest prop, so the prop stands between him and her.
	if player == null or not is_instance_valid(player):
		return global_position
	var best: Node3D = null
	var best_dist := 9.0
	for node in get_tree().get_nodes_in_group("breakable"):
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


func _tick_rope(delta: float) -> void:
	if _rope_swing <= 0.0:
		return
	_rope_swing -= delta
	_rope_pivot.rotation.y += delta * rope_spin_speed()
	var swung := rope_time() - _rope_swing
	var times := rope_hit_times()
	while _rope_hits < times.size() and swung >= float(times[_rope_hits]):
		_rope_hits += 1
		_rope_strike()
	if _rope_swing <= 0.0:
		_rope_pivot.visible = false


func _rope_strike() -> void:
	if player == null or not is_instance_valid(player):
		return
	if global_position.distance_to(player.global_position) > rope_range() + 0.4:
		return
	player.take_damage()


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
		# a stone on a straight, fast line, so the extra reach reads as reach
		Gravel.spawn(get_parent(), origin, dir * SLINGSHOT_SPEED + Vector3.UP * 0.6, player)
	else:
		Gravel.spawn(get_parent(), origin, dir * 13.0 + Vector3.UP * 2.0, player)
	DestructionManager.throw_stone(origin)
	# a little wind-up, so the throw is readable
	_hit_flash = 0.06


func scare() -> void:
	scared_timer = maxf(scared_timer, 2.6)
