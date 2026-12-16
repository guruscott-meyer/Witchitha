class_name Girl extends CharacterBody3D
## §7: she is 90 cm tall and the world is built at real scale. Every number below is
## the first-pass tunable table; the level geometry is authored against them.

const RUN_SPEED := 4.5
const ACCEL := 48.0
const DECEL := 40.0
const AIR_SPEED := 4.2
const AIR_ACCEL := 20.0

const GRAVITY_RISE := 26.0
const GRAVITY_FALL := 34.0
const JUMP_VELOCITY := 8.4
const DOUBLE_JUMP_VELOCITY := 7.3
const GLIDE_GRAVITY := 9.0
const GLIDE_FALL_CAP := 4.0

const DASH_SPEED := 12.0
const DASH_TIME := 0.18
const DASH_COOLDOWN := 0.8

const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.10
const TERMINAL_VELOCITY := 40.0

## The wand swing. It costs nothing, so it only reaches what is already close.
const MELEE_RANGE := 1.35
const MELEE_DAMAGE := 8.0
const MELEE_COOLDOWN := 0.45
const SWING_TIME := 0.22

const MOUSE_SENSITIVITY := 0.0024
const CAMERA_HEIGHT := 1.1
const SPRING_LENGTH := 3.2
const FOV := 95.0
## A break kicks the view up a little and it settles back over about a quarter second.
const KICK_SETTLE := 9.0
const KICK_MAX := 0.07

## She turns at this rate, both when she walks and when she stands and aims.
const TURN_RATE := 12.0

var caster: SpellCaster
var camera: Camera3D
var cam_pivot: Node3D

var spawn_point := Vector3(0, 0.1, 0)

var _spring: SpringArm3D
var _yaw := 0.0
var _pitch := -0.22
var _coyote := 0.0
var _buffer := 0.0
var _jumps_used := 0
var _dash_time := 0.0
var _dash_cooldown := 0.0
var _gliding := false
var _facing := 0.0
var _body: WitchBody
var _melee_cooldown := 0.0
var _bonk := 0.0
var _kick := 0.0
## Time to the next footstep.
var _step_timer := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = Grey.LAYER_PLAYER
	collision_mask = Grey.LAYER_WORLD
	floor_snap_length = 0.25
	floor_max_angle = deg_to_rad(50.0)

	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.17
	capsule.height = 0.9
	shape.shape = capsule
	shape.position = Vector3(0, 0.45, 0)
	add_child(shape)

	_build_visual()
	_build_camera()

	caster = SpellCaster.new()
	caster.girl = self
	caster.cast_fired.connect(_on_cast_fired)
	add_child(caster)

	GameState.player_died.connect(_on_died)


func _build_visual() -> void:
	# Her body is a small skeleton with real joints, built in WitchBody. The dress and
	# hat come from the wardrobe, so what she wears is not baked into this scene.
	_body = WitchBody.new()
	_body.name = "Body"
	add_child(_body)


func _on_cast_fired() -> void:
	## Every cast lifts the rake, so the spell leaves the hand that holds it.
	if _body != null:
		_body.raise_wand()


func _build_camera() -> void:
	cam_pivot = Node3D.new()
	cam_pivot.top_level = true
	add_child(cam_pivot)

	_spring = SpringArm3D.new()
	_spring.spring_length = SPRING_LENGTH
	_spring.collision_mask = Grey.LAYER_WORLD
	_spring.margin = 0.25
	var probe := SphereShape3D.new()
	probe.radius = 0.2
	_spring.shape = probe
	_spring.rotation = Vector3(0, 0, 0)
	cam_pivot.add_child(_spring)
	_spring.position = Vector3(0.18, 0, 0)

	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.05
	camera.far = 220.0
	_spring.add_child(camera)
	camera.current = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and GameState.running:
		var turn := look_delta(event.relative)
		_yaw += turn.x
		_pitch = clampf(_pitch + turn.y, deg_to_rad(-72.0), deg_to_rad(52.0))


func look_delta(relative: Vector2) -> Vector2:
	## How far a mouse move turns her: yaw first, pitch second. The saved sensitivity
	## scales it and invert Y turns the pitch around.
	var look := MOUSE_SENSITIVITY * Settings.sensitivity
	var down := -1.0 if Settings.invert_y else 1.0
	return Vector2(-relative.x * look, -relative.y * look * down)


func _physics_process(delta: float) -> void:
	_update_camera(delta)

	_melee_cooldown = maxf(_melee_cooldown - delta, 0.0)

	if not GameState.running:
		velocity = Vector3.ZERO
		move_and_slide()
		_body.animate(delta, 0.0, true, false)
		return

	_dash_cooldown = maxf(_dash_cooldown - delta, 0.0)

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := cam_pivot.global_transform.basis
	var forward := -basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := basis.x
	right.y = 0.0
	right = right.normalized()
	var wish := (right * input.x + forward * -input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()

	# Dash: horizontal only, so it can never replace jumping (§7.2).
	if Input.is_action_just_pressed("dash") and _dash_cooldown <= 0.0 and _dash_time <= 0.0:
		_dash_time = DASH_TIME
		_dash_cooldown = DASH_COOLDOWN
		var dir := wish if wish.length_squared() > 0.01 else Vector3(sin(_facing), 0, cos(_facing))
		velocity.x = dir.x * DASH_SPEED
		velocity.z = dir.z * DASH_SPEED
		velocity.y = 0.0
		_body.flare(1.4)
		DestructionManager.dash(global_position)

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity.y = 0.0
		move_and_slide()
		_update_facing(delta, velocity)
		_body.animate(delta, DASH_SPEED, is_on_floor(), false)
		return

	# Horizontal: snappy acceleration, a little slide on the way down.
	var target := wish * (RUN_SPEED if is_on_floor() else AIR_SPEED)
	var rate := ACCEL if is_on_floor() else AIR_ACCEL
	if wish.length_squared() < 0.01 and is_on_floor():
		rate = DECEL
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)

	# Horizontal floor state for coyote time.
	if is_on_floor():
		_coyote = COYOTE_TIME
		_jumps_used = 0
	else:
		_coyote = maxf(_coyote - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_buffer = JUMP_BUFFER
	else:
		_buffer = maxf(_buffer - delta, 0.0)

	var jumped := false
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_VELOCITY
		_buffer = 0.0
		_coyote = 0.0
		_jumps_used = 1
		jumped = true
	elif _buffer > 0.0 and _jumps_used == 1 and not is_on_floor():
		velocity.y = DOUBLE_JUMP_VELOCITY
		_buffer = 0.0
		_jumps_used = 2
		jumped = true
		_body.flare(1.5)
		DestructionManager.spawn_flash(global_position + Vector3.UP * 0.4, Color(0.9, 0.85, 1.0), 0.22)

	# Glide: hold jump while falling. Cape out, gravity gentle, fall capped.
	_gliding = false
	if jumped:
		pass
	elif not is_on_floor() and velocity.y < 0.0 and Input.is_action_pressed("jump") and _jumps_used >= 1:
		_gliding = true
		velocity.y = maxf(velocity.y - GLIDE_GRAVITY * delta, -GLIDE_FALL_CAP)
		_body.flare(1.8)
	elif not is_on_floor():
		var gravity := GRAVITY_FALL if velocity.y < 0.0 else GRAVITY_RISE
		velocity.y -= gravity * delta
		velocity.y = maxf(velocity.y, -TERMINAL_VELOCITY)
	else:
		velocity.y = 0.0

	var was_on_floor := is_on_floor()
	move_and_slide()
	_update_facing(delta, wish)
	# The walk, the jump and the cape all come from the rig, driven by what she is doing.
	_body.animate(delta, Vector2(velocity.x, velocity.z).length(), is_on_floor(), _gliding)
	# Feet: one thud when she lands, and a soft step while she walks.
	if is_on_floor() and not was_on_floor:
		DestructionManager.land(global_position)
		_step_timer = 0.0
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 1.5:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.28
			DestructionManager.footstep(global_position)
	else:
		_step_timer = 0.0
	if _bonk > 0.0:
		_bonk = maxf(_bonk - delta, 0.0)
		_body.rotation.z = sin(_bonk * 40.0) * 0.2
	else:
		_body.rotation.z = 0.0


func _update_facing(delta: float, direction: Vector3) -> void:
	var wanted := direction
	if wanted.length_squared() <= 0.01:
		# Standing still she turns with the camera, so the player can aim without walking.
		wanted = -cam_pivot.global_transform.basis.z
	wanted.y = 0.0
	if wanted.length_squared() > 0.01:
		var target := atan2(wanted.x, wanted.z)
		_facing = lerp_angle(_facing, target, delta * TURN_RATE)
	_body.rotation.y = _facing


func camera_direction() -> Vector3:
	## The line the camera looks along, tilt included.
	return -cam_pivot.global_transform.basis.z.normalized()


func aim_line() -> Vector3:
	## The line the spell and the reticle follow. It keeps the camera's heading and its
	## rise, but not its drop: looking down levels the line instead of aiming at her feet.
	var dir := camera_direction()
	if dir.y >= 0.0:
		return dir
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()


func _update_camera(delta: float) -> void:
	cam_pivot.global_position = global_position + Vector3.UP * CAMERA_HEIGHT
	_kick = lerpf(_kick, 0.0, clampf(delta * KICK_SETTLE, 0.0, 1.0))
	cam_pivot.rotation = Vector3(_pitch + _kick, _yaw, _kick * 0.6)


func kick(amount: float) -> void:
	## A small jolt of the view. The destruction manager sends it when a prop breaks
	## near her, so a break has weight in the hands.
	_kick = clampf(_kick + amount, -KICK_MAX, KICK_MAX)


func aim_basis() -> Basis:
	return cam_pivot.global_transform.basis


func aim_origin() -> Vector3:
	## The hand, not the camera: casts start low and slightly forward.
	return global_position + Vector3.UP * 0.62 + aim_line() * 0.32


func aim_direction() -> Vector3:
	return self.caster.aim_direction()


func face_toward(point: Vector3) -> void:
	var flat := point - global_position
	flat.y = 0.0
	if flat.length_squared() > 0.001:
		_facing = atan2(flat.x, flat.z)


func face_and_look(point: Vector3) -> void:
	## She turns, and the camera turns with her, to face a point. A room calls this when
	## she comes in, so the first thing on screen is the thing worth seeing. The pitch
	## is left alone: the view is wide enough to hold a cat up on a shelf.
	var flat := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if flat.length_squared() <= 0.001:
		return
	_facing = atan2(flat.x, flat.z)
	_body.rotation.y = _facing
	# the camera looks the way she faces, so it sits behind her and turns the same way
	_yaw = wrapf(_facing + PI, -PI, PI)


func has_melee_target() -> bool:
	## A click is a swing, not a spell, while something is close enough to hit.
	return melee_target() != null


func melee() -> bool:
	## One rake swing. She turns to the nearest enemy or prop in reach and hits it.
	if not GameState.running or _melee_cooldown > 0.0:
		return false
	_melee_cooldown = MELEE_COOLDOWN
	_body.swing_rake()
	DestructionManager.swing(global_position + Vector3.UP * 0.5)
	var target := melee_target()
	if target == null:
		return false
	face_toward(target.global_position)
	_body.rotation.y = _facing
	var point := target.global_position + Vector3.UP * 0.3
	var info := DamageInfo.make(MELEE_DAMAGE, SpellSpec.Glitter.SILVER, point, self)
	info.direction = (target.global_position - global_position).normalized()
	info.impulse = info.direction * 6.0
	target.take_hit(info)
	DestructionManager.spawn_flash(point, Color(0.98, 0.94, 0.82), 0.16)
	return true


func melee_target() -> Node3D:
	## Nearest goblin or breakable prop that is close and not behind her.
	var best: Node3D = null
	var best_gap := MELEE_RANGE
	var ahead := Vector3(sin(_facing), 0.0, cos(_facing))
	for group in ["monster", "breakable"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or not body.has_method("take_hit"):
				continue
			# A shelf prop is the cat's job, so the wand never turns toward one.
			if body.is_in_group("high_shelf"):
				continue
			var to := body.global_position - global_position
			to.y = 0.0
			var gap := to.length()
			if gap > best_gap:
				continue
			if gap > 0.2 and ahead.dot(to / gap) < 0.0:
				continue
			best_gap = gap
			best = body
	return best


func take_damage(amount: float = GameState.PIECE_HP) -> void:
	## amount is in hit points. The default is one piece of a heart sticker.
	if GameState.is_invulnerable():
		return
	GameState.hurt(amount)
	_bonk = 0.45
	DestructionManager.hurt(global_position + Vector3.UP * 0.6)
	DestructionManager.spawn_flash(global_position + Vector3.UP * 0.5, Color(1.0, 0.4, 0.4), 0.35)


func respawn() -> void:
	var point := GameState.checkpoint if GameState.has_checkpoint else spawn_point
	global_position = point + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	GameState.revive_at_checkpoint()


func _on_died() -> void:
	GameState.running = false
	DestructionManager.faint(global_position + Vector3.UP * 0.5)
	# §9.4: a bad layout is never a run-ender. The seed is hers to reroll.
	GameState.toast.emit("Seed %d. Press R for a new yard." % SeedRNG.seed_value)
	await get_tree().create_timer(1.1).timeout
	respawn()
	GameState.running = true
