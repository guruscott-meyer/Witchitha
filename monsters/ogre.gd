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
## His look is scenes/creatures/ogre.tscn: the body, the club and the clips for idling,
## walking, swinging the club and throwing a rock. The script plays those clips.

const SCENE := preload("res://scenes/creatures/ogre.tscn")

const CLUB_REACH := 3.2
const CLUB_TIME := 0.62
const CLUB_COOLDOWN := 2.4
## The club lands about halfway through the swing.
const CLUB_HIT_AT := 0.55
## The rock reaches as far as her spells do (SpellCaster.AIM_RANGE).
const ROCK_RANGE := SpellCaster.AIM_RANGE
const ROCK_TIME := 0.72
const ROCK_COOLDOWN := 3.4
const ROCK_SPEED := 15.0
const ROCK_RADIUS := 0.22
## Two pieces of a heart, for the club and for the rock.
const HIT_PIECES := 2.0

const WALK_RATE := 6.5
## The left hand in the shoulder pivot's space. Rocks leave from here.
const LEFT_HAND := Vector3(-0.06, -0.88, 0.06)

var _visual: Node3D
var _arms: Array[Node3D] = []
var _clip := ""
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
	# He wears overalls but rolls no elemental affinity, so his overalls are white.
	wears_overalls = true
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
	_visual = _use_visual(SCENE)
	_arms = [_visual.get_node("ArmLeft"), _visual.get_node("ArmRight")]
	if _anim != null:
		_anim.play("idle")
		_clip = "idle"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_animate(delta)


func _animate(_delta: float) -> void:
	## His limbs and club are clips in the Ogre scene. The walk swings in step with the
	## ground he covers, and a swing or a throw plays its own clip before the walk
	## picks him up again.
	if dead or _anim == null:
		return
	if _attack_time > 0.0:
		_play_clip("club_swing")
	elif _throw_time > 0.0:
		_play_clip("throw")
	else:
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed > 0.05:
			_play_clip("walk")
			_anim.speed_scale = clampf(speed * WALK_RATE / TAU, 0.05, 10.0)
		else:
			_play_clip("idle")


func _play_clip(clip: String) -> void:
	if _clip == clip:
		return
	_clip = clip
	_anim.speed_scale = 1.0
	_anim.play(clip, 0.12)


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

	if dist > ROCK_RANGE:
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
	# The club is a heavy blow: it stuns her for a moment.
	player.take_damage(GameState.PIECE_HP * HIT_PIECES, ReactionTable.monster_status(SpellSpec.Glitter.YELLOW), SpellSpec.Glitter.YELLOW)
	DestructionManager.spawn_flash(player.global_position + Vector3.UP * 0.5, Color(0.95, 0.82, 0.62), 0.3)


func _hurl_rock() -> void:
	if player == null or not is_instance_valid(player):
		return
	# the rock comes out of the left hand, which is up at the top of the wind-up
	var hand := _arms[0].to_global(LEFT_HAND)
	var target := player.global_position + Vector3.UP * 0.5
	# The rock falls in flight, so it leaves on the arc that lands on her, however far.
	var velocity := SpellResolver.lob_velocity(hand, target, Gravel.GRAVITY, ROCK_SPEED)
	Gravel.spawn(get_parent(), hand, velocity, player, ROCK_RADIUS,
		GameState.PIECE_HP * HIT_PIECES, {}, SpellSpec.Glitter.YELLOW)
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
