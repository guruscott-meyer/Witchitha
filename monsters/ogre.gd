class_name Ogre extends BaseMonster
## §8.3 Ogre: a transformed grown-up. He is the size of an adult, with adult
## proportions: a long body, long arms and legs, and a head that fits his frame
## instead of the goblins' overgrown kid head.
##
## He is pale, nearly hairless and always muscular, with huge hands and big flat
## teeth. He has no claws and no pointed ears: the teeth are blunt and the ears are
## round, so at a glance he is a man and not a goblin.
##
## He hates his clothing. A bib pair of overalls is common, worn sloppy: one strap
## over the shoulder and one hanging loose. Some wear a tie, always loosened and
## pulled crooked.
##
## He carries a big club in one hand and swings it when she comes close. From further
## off he picks up a rock and throws it. He is slow, so the club is easy to back away
## from, and the rock is slow enough to step aside.
##
## His body is built from capsules, spheres and discs, not boxes, so he reads as soft
## flesh and cloth rather than a stack of crates. A neck holds his head up above his
## shoulders.

const SKIN := Color(0.86, 0.84, 0.79)
const TOOTH := Color(0.95, 0.93, 0.84)
const MOUTH := Color(0.22, 0.13, 0.13)
const TROUSER := Color(0.4, 0.4, 0.44)
## Bib overalls on most of them, in the colours an adult would pick: worn, drab.
const OVERALL_COLOURS := [
	Color(0.34, 0.42, 0.56), Color(0.46, 0.4, 0.32), Color(0.3, 0.34, 0.38),
	Color(0.5, 0.44, 0.4), Color(0.38, 0.46, 0.42),
]
const SHIRT_COLOURS := [
	Color(0.72, 0.7, 0.62), Color(0.6, 0.64, 0.68), Color(0.68, 0.6, 0.52),
]
const TIE_COLOURS := [
	Color(0.55, 0.18, 0.2), Color(0.2, 0.28, 0.42), Color(0.3, 0.32, 0.3),
]
## Big hands, a thick club: he hurts worse than a goblin's gravel.
const CLUB_REACH := 3.2
const CLUB_TIME := 0.62
const CLUB_COOLDOWN := 2.4
## The club lands about halfway through the swing.
const CLUB_HIT_AT := 0.55
const ROCK_RANGE := 17.0
const ROCK_TIME := 0.72
const ROCK_COOLDOWN := 3.4
const ROCK_SPEED := 15.0
const ROCK_RADIUS := 0.22
## Two pieces of a heart, for the club and for the rock.
const HIT_PIECES := 2.0

const WALK_SWING := 0.55
const WALK_RATE := 6.5
## The hand in the shoulder pivot's space. Rocks leave from here.
const HAND_AT := Vector3(0.0, -0.88, 0.04)
const LEFT_HAND := Vector3(-0.06, -0.88, 0.06)

var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _club: Node3D
var _walk := 0.0
var _swing := 0.0
var _wobble := 0.0
var _attack_time := 0.0
var _struck := false
var _club_wait := 0.0
var _throw_time := 0.0
var _loosed := false
var _rock_wait := 0.0


func _ready() -> void:
	max_hp = 120.0
	hp = max_hp
	move_speed = 1.7
	tags = ["ogre"]
	_wobble = SeedRNG.randf_range(0.0, TAU)
	_club_wait = SeedRNG.randf_range(0.6, 1.6)
	_rock_wait = SeedRNG.randf_range(1.2, 2.4)
	super._ready()
	add_to_group("ogre")


func _build() -> void:
	## An adult's body needs a bigger capsule than the base one, which is sized for a
	## goblin kid. Unlike a goblin, he is not the kind of enemy she can walk through.
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	_build_body()


static func _capsule(parent: Node, pos: Vector3, radius: float, height: float, colour: Color,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	## A rounded limb or trunk. Height is the whole length, caps included.
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.0)
	cap.radial_segments = 16
	cap.rings = 6
	mi.mesh = cap
	mi.material_override = Grey.mat(colour)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _disc(parent: Node, pos: Vector3, radius: float, height: float, colour: Color,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	## A short round slab, for a boot sole, a hem or a button.
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.bottom_radius = radius
	cyl.top_radius = radius
	cyl.height = height
	cyl.radial_segments = 16
	mi.mesh = cyl
	mi.material_override = Grey.mat(colour)
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _build_body() -> void:
	var skin := SKIN.lightened(SeedRNG.randf_range(-0.06, 0.08))
	var overall: Color = SeedRNG.pick(OVERALL_COLOURS)
	var shirt: Color = SeedRNG.pick(SHIRT_COLOURS)
	var hair_colour := Color(0.3, 0.28, 0.26)

	# long bare legs under lop-sided overall shorts: each on a hip pivot, so they swing
	var shorts := _disc(self, Vector3(0.0, 1.02, 0.0), 0.3, 0.36, overall)
	shorts.scale = Vector3(1.0, 1.0, 0.8)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var hip := Node3D.new()
		hip.position = Vector3(side_f * 0.17, 0.9, 0.0)
		add_child(hip)
		_legs.append(hip)
		# the trousers stop short of the knee, so the rolled-up leg shows
		_capsule(hip, Vector3(0.0, -0.24, 0.0), 0.14, 0.5, TROUSER.darkened(0.08))
		Grey.mesh_sphere(hip, Vector3(0.0, -0.47, 0.01), 0.115, skin)
		_capsule(hip, Vector3(0.0, -0.62, 0.0), 0.1, 0.46, skin)
		var ankle := -0.85
		if side_f < 0.0:
			# one boot kept on, one foot bare: he does not like being dressed
			var boot := Grey.mesh_sphere(hip, Vector3(0.0, ankle + 0.02, 0.05), 0.14,
				Color(0.26, 0.22, 0.2))
			boot.scale = Vector3(0.9, 0.55, 1.5)
			_disc(hip, Vector3(0.0, ankle - 0.04, 0.06), 0.15, 0.04, Color(0.18, 0.15, 0.14),
				Vector3.ZERO).scale = Vector3(1.0, 1.0, 1.5)
		else:
			var foot := Grey.mesh_sphere(hip, Vector3(0.0, ankle + 0.01, 0.1), 0.13, skin)
			foot.scale = Vector3(0.95, 0.5, 1.5)
			for toe in 3:
				Grey.mesh_sphere(hip, Vector3((float(toe) - 1.0) * 0.06, ankle - 0.02, 0.27),
					0.035, skin)

	# the chest: muscular, pale, and out in the air because the shirt hangs open
	var chest := _capsule(self, Vector3(0.0, 1.26, 0.0), 0.25, 0.72, skin)
	chest.scale = Vector3(1.14, 1.0, 0.86)
	register_mesh(chest, skin)
	var belly := Grey.mesh_sphere(self, Vector3(0.0, 1.11, 0.03), 0.22, skin)
	belly.scale = Vector3(1.05, 0.8, 0.95)
	register_mesh(belly, skin)
	# ribcage, trapezius and shoulders, so the muscle reads from the side as well as the front
	var traps := Grey.mesh_sphere(self, Vector3(0.0, 1.54, -0.05), 0.13, skin)
	traps.scale = Vector3(1.4, 0.8, 1.0)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var pec := Grey.mesh_sphere(self, Vector3(side_f * 0.13, 1.4, 0.16), 0.15, skin)
		pec.scale = Vector3(1.0, 0.72, 0.45)
		var deltoid := Grey.mesh_sphere(self, Vector3(side_f * 0.31, 1.47, 0.0), 0.135, skin)
		deltoid.scale = Vector3(1.0, 0.95, 1.0)
	# the short neck holds his head up clear of the chest
	_capsule(self, Vector3(0.0, 1.62, -0.01), 0.085, 0.24, skin.darkened(0.04))
	# the shirt, open down the front and hanging out at the back
	var shirt_back := _capsule(self, Vector3(0.0, 1.28, -0.18), 0.18, 0.5, shirt)
	shirt_back.scale = Vector3(2.0, 1.0, 0.45)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var panel := _capsule(self, Vector3(side_f * 0.29, 1.3, 0.0), 0.09, 0.46, shirt)
		panel.scale = Vector3(0.9, 1.0, 2.2)
	var hem := _disc(self, Vector3(0.0, 1.06, -0.01), 0.32, 0.12, shirt.darkened(0.1))
	hem.scale = Vector3(1.0, 1.0, 0.85)

	# the bib, one strap over the shoulder, and the other strap hanging loose
	register_mesh(Grey.mesh_box(self, Vector3(0.0, 1.36, 0.225), Vector3(0.4, 0.34, 0.04),
		overall), overall)
	Grey.mesh_box(self, Vector3(-0.14, 1.5, 0.0), Vector3(0.1, 0.06, 0.5), overall)
	Grey.mesh_box(self, Vector3(0.17, 1.2, 0.26), Vector3(0.09, 0.36, 0.04), overall,
		Vector3(0.0, 0.0, 0.35))
	_disc(self, Vector3(-0.14, 1.45, 0.25), 0.03, 0.02, Color(0.85, 0.82, 0.7),
		Vector3(PI * 0.5, 0.0, 0.0))

	# a tie, loosened: the knot sits low and the tie hangs crooked. Half of them wear
	# one and the rest just have the open collar.
	if SeedRNG.randf() < 0.5:
		var tie: Color = SeedRNG.pick(TIE_COLOURS)
		var knot := Grey.mesh_sphere(self, Vector3(0.0, 1.52, 0.14), 0.055, tie)
		knot.scale = Vector3(1.0, 0.9, 0.8)
		Grey.mesh_box(self, Vector3(0.03, 1.36, 0.235), Vector3(0.11, 0.34, 0.03), tie,
			Vector3(0.0, 0.0, 0.22))

	# long arms on shoulder pivots, with hands far too big for the wrists
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side_f * 0.33, 1.46, 0.0)
		shoulder.rotation.z = -side_f * 0.08
		add_child(shoulder)
		_arms.append(shoulder)
		Grey.mesh_sphere(shoulder, Vector3(0.0, -0.03, 0.0), 0.14, skin)
		# a rolled shirt sleeve on the upper arm
		var sleeve := _capsule(shoulder, Vector3(side_f * 0.02, -0.2, 0.0), 0.11, 0.32, shirt)
		sleeve.scale = Vector3(1.0, 1.0, 1.0)
		_capsule(shoulder, Vector3(side_f * 0.02, -0.28, 0.0), 0.085, 0.32, skin)
		Grey.mesh_sphere(shoulder, Vector3(side_f * 0.03, -0.46, 0.01), 0.095, skin)
		_capsule(shoulder, Vector3(side_f * 0.04, -0.63, 0.02), 0.08, 0.32, skin)
		var palm := HAND_AT + Vector3(side_f * 0.01, 0.0, 0.0)
		var hand := Grey.mesh_sphere(shoulder, palm, 0.13, skin)
		hand.scale = Vector3(1.05, 0.95, 1.15)
		if side_f > 0.0:
			register_mesh(hand, skin)
		# four blunt fingers: thick and round, not claws
		for finger in 4:
			_capsule(shoulder, palm + Vector3((float(finger) - 1.5) * 0.055, -0.14, 0.06),
				0.026, 0.16, skin, Vector3(0.3, 0.0, 0.0))

	# the head: a grown man's head, bald, with a heavy brow and a wide ugly jaw
	var head := Grey.mesh_sphere(self, Vector3(0.0, 1.85, 0.0), 0.2, skin)
	head.scale = Vector3(0.96, 1.06, 0.96)
	register_mesh(head, skin)
	var jaw := Grey.mesh_sphere(self, Vector3(0.0, 1.735, 0.075), 0.15, skin)
	jaw.scale = Vector3(1.0, 0.75, 0.9)
	for side in [-1.0, 1.0]:
		var side_f := float(side)
		# cheekbones, so the jaw looks wide and the eyes sit in a deep hollow
		var cheek := Grey.mesh_sphere(self, Vector3(side_f * 0.11, 1.83, 0.11), 0.08, skin)
		cheek.scale = Vector3(0.9, 0.8, 0.9)
		# small round ears
		var ear := Grey.mesh_sphere(self, Vector3(side_f * 0.19, 1.85, -0.01), 0.075, skin)
		ear.scale = Vector3(0.45, 1.0, 0.8)
		# deep-set eyes: a dark socket and a small pale eye
		Grey.mesh_sphere(self, Vector3(side_f * 0.085, 1.895, 0.165), 0.055, skin.darkened(0.22))
		Grey.mesh_sphere(self, Vector3(side_f * 0.085, 1.89, 0.195), 0.026, Color(0.95, 0.92, 0.75))
	# one heavy brow, low and flat over both eyes
	var brow := Grey.mesh_sphere(self, Vector3(0.0, 1.94, 0.15), 0.09, skin.darkened(0.06))
	brow.scale = Vector3(2.1, 0.55, 0.7)
	# a broad flat nose, then the mouth with big blunt teeth showing
	var nose := Grey.mesh_sphere(self, Vector3(0.0, 1.83, 0.175), 0.07, skin.darkened(0.04))
	nose.scale = Vector3(1.0, 0.9, 1.1)
	var mouth := Grey.mesh_sphere(self, Vector3(0.0, 1.75, 0.17), 0.075, MOUTH)
	mouth.scale = Vector3(1.4, 0.35, 0.5)
	for tooth in 4:
		Grey.mesh_box(self, Vector3((float(tooth) - 1.5) * 0.05, 1.752, 0.19),
			Vector3(0.04, 0.07, 0.025), TOOTH)
	# nearly hairless: three thin hairs left on the crown
	for spike in 3:
		Grey.mesh_cylinder(self, Vector3((float(spike) - 1.0) * 0.05, 2.03, -0.02), 0.008, 0.08,
			hair_colour, Vector3(0.2, 0.0, (float(spike) - 1.0) * 0.4), 0.0)
	# no eyebrows, no stubble: just a heavy brow over the eyes

	# the club, in the right hand. It hangs off the arm, so the arm swing carries it.
	_club = Node3D.new()
	_club.position = Vector3(0.06, -0.88, 0.04)
	_club.rotation.x = 0.45
	_arms[1].add_child(_club)
	_capsule(_club, Vector3(0.0, 0.34, 0.0), 0.042, 0.74, Color(0.42, 0.32, 0.22))
	var club_head := _disc(_club, Vector3(0.0, 0.84, 0.0), 0.135, 0.34, Color(0.46, 0.35, 0.24))
	club_head.scale = Vector3(1.0, 1.0, 1.0)
	register_mesh(club_head, Color(0.46, 0.35, 0.24))
	Grey.mesh_sphere(_club, Vector3(0.0, 1.0, 0.0), 0.135, Color(0.46, 0.35, 0.24))
	for knob in 4:
		var angle := TAU * float(knob) / 4.0
		Grey.mesh_sphere(_club, Vector3(cos(angle) * 0.125, 0.84, sin(angle) * 0.125), 0.05,
			Color(0.38, 0.28, 0.2))


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)


func _animate(delta: float) -> void:
	## He walks with a heavy swing and holds the club in his right hand. A swing or a
	## throw takes over his arms for its few frames, and then the walk picks it up.
	if dead:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	var target := clampf(speed / maxf(move_speed, 0.01), 0.0, 1.0)
	_swing = move_toward(_swing, target, delta * 4.0)
	_walk += delta * speed * WALK_RATE
	var amp := WALK_SWING * _swing + 0.03
	for i in _legs.size():
		_legs[i].rotation.x = sin(_walk + PI * float(i)) * amp
	# the left arm swings against the left leg, the right keeps the club steady
	_arms[0].rotation.x = -sin(_walk) * amp * 0.8
	_arms[1].rotation.x = -0.2 + sin(_walk) * amp * 0.15
	if _throw_time > 0.0:
		var p := 1.0 - _throw_time / ROCK_TIME
		_arms[0].rotation.x = lerpf(lerpf(0.2, -2.3, clampf(p / 0.4, 0.0, 1.0)), -0.2,
			clampf((p - 0.5) / 0.5, 0.0, 1.0))
	if _attack_time > 0.0:
		var p := 1.0 - _attack_time / CLUB_TIME
		# the club comes up behind him, then down in front: the whole arc is the tell
		_club.rotation.x = lerpf(-0.9, 1.9, clampf(p / 0.7, 0.0, 1.0))
	else:
		_club.rotation.x = 0.45


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_club_wait = maxf(_club_wait - delta, 0.0)
	_rock_wait = maxf(_rock_wait - delta, 0.0)

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized()

	if _attack_time > 0.0:
		# Both feet plant while the club is in the air, so the swing reads as one move.
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)
		_attack_time -= delta
		if not _struck and _attack_time <= CLUB_TIME * (1.0 - CLUB_HIT_AT):
			_struck = true
			_club_strike()
		return

	if _throw_time > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)
		_throw_time -= delta
		if not _loosed and _throw_time <= ROCK_TIME * 0.5:
			_loosed = true
			_hurl_rock()
		return

	if dist > 20.0:
		# a slow shuffle on the spot, so a far ogre still looks alive
		velocity.x = cos(_wobble) * 0.3
		velocity.z = sin(_wobble * 0.8) * 0.3
		_wobble += delta
		return

	if dist <= CLUB_REACH and _club_wait <= 0.0:
		_attack_time = CLUB_TIME
		_club_wait = CLUB_COOLDOWN
		_struck = false
		return

	if dist > CLUB_REACH + 0.5 and dist <= ROCK_RANGE and _rock_wait <= 0.0 and has_line_of_sight():
		_throw_time = ROCK_TIME
		_rock_wait = ROCK_COOLDOWN
		_loosed = false
		return

	# Close in for the club. Once he is inside its reach he stops and turns to face her.
	if dist > CLUB_REACH - 0.6:
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
	else:
		var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.25
		velocity.x = strafe.x * move_speed
		velocity.z = strafe.z * move_speed
	_wobble += delta * 1.2

	if velocity.x * dir.x + velocity.z * dir.z < -0.05:
		_face_motion()
	else:
		rotation.y = atan2(dir.x, dir.z)


func _club_strike() -> void:
	## The club only counts if she is still in front of him when it lands.
	DestructionManager.club_swing(global_position + Vector3.UP * 1.2)
	if player == null or not is_instance_valid(player):
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length() > CLUB_REACH + 0.3:
		return
	var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	if to_player.normalized().dot(forward) < 0.2:
		return
	player.take_damage(GameState.PIECE_HP * HIT_PIECES)
	DestructionManager.spawn_flash(player.global_position + Vector3.UP * 0.5, Color(0.95, 0.82, 0.62), 0.3)


func _hurl_rock() -> void:
	if player == null or not is_instance_valid(player):
		return
	# the rock comes out of the left hand, which is up at the top of the wind-up
	var hand := _arms[0].to_global(LEFT_HAND)
	var target := player.global_position + Vector3.UP * 0.5
	var dir := (target - hand).normalized()
	Gravel.spawn(get_parent(), hand, dir * ROCK_SPEED + Vector3.UP * 3.0, player, ROCK_RADIUS,
		GameState.PIECE_HP * HIT_PIECES)
	DestructionManager.hurl(hand)
	# a small flash at the hand, so the throw is easy to see coming
	DestructionManager.spawn_flash(hand, Color(0.7, 0.66, 0.58), 0.14)


func _face_motion() -> void:
	if Vector2(velocity.x, velocity.z).length_squared() > 0.0001:
		rotation.y = atan2(velocity.x, velocity.z)


func has_line_of_sight() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3.UP * 1.4
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()
