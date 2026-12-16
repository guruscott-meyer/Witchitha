class_name BoilerGolem extends BaseMonster
## The first boss: the Boiler Golem of the laundromat and fire station. It is a living
## boiler built from tanks, pipes, flanges and rivets: a big upright boiler for a body,
## a furnace door in its chest, a firebox visor for eyes, a tank on its back and pipe
## arms and legs. It waits in the open north store room and wakes when she steps into
## the arena.
##
## It fights with two attacks:
## - a fan of three hot embers from its furnace, fired from far away;
## - a stomp leap that comes down on her head and leaves a scalding puddle where it
##   lands. That puddle soaks the golem too, so Yellow hits it for double while it is wet.
##
## It is huge and too big to scare. Boiler iron shrugs off Silver, Red, Blue and Green:
## they do half damage, while Yellow does full damage (and double while it is wet). If
## she leaves the north arena, it walks home and cools down to full hearts. When it
## falls, the fight is won.

signal defeated

const BOSS_HP := 900.0
const BOSS_SPEED := 2.1
## The golem is built at this scale, so it towers over the goblins.
const BODY_SCALE := 1.4
## Every colour except Yellow does only this much of its hit to the golem.
const OTHER_DAMAGE_TAKEN := 0.5
const KEEP_RANGE := 5.0
## The north wing arena in the laundromat.
const ARENA_MIN_X := -29.0
const ARENA_MAX_X := 29.0
const ARENA_MIN_Z := -29.5
const ARENA_MAX_Z := -15.5

const VOLLEY_RANGE := 22.0
const VOLLEY_SPEED := 18.0
const VOLLEY_SPREAD := 0.22
const VOLLEY_COOLDOWN := 4.0
const ATTACK_GAP := 0.55
const SLAM_RANGE := 12.0
## Flight time of the stomp leap, in seconds.
const SLAM_AIR := 0.85
const SLAM_HIT_RADIUS := 3.0
const SLAM_COOLDOWN := 5.2
const PUDDLE_RADIUS := 3.0
const MAX_PUDDLES := 3

const IRON := Color(0.5, 0.56, 0.63)
const IRON_DARK := Color(0.31, 0.35, 0.41)
const PLATE := Color(0.6, 0.66, 0.72)
const RUST := Color(0.66, 0.38, 0.26)
const COPPER := Color(0.78, 0.56, 0.34)
const BRASS := Color(0.88, 0.72, 0.36)
const COAL := Color(0.15, 0.14, 0.15)
const DIAL := Color(0.94, 0.92, 0.84)
const NEEDLE := Color(0.8, 0.22, 0.2)
const EMBER := Color(1.0, 0.5, 0.2)

var display_name := "Boiler Golem"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.95, 0.55, 0.22)
## The spot it walks back to when she leaves the arena.
var home := Vector3.ZERO

var _visual: Node3D
var _attack_wait := 1.0
var _volley_wait := 1.6
var _slam_wait := 2.4
var _slam_air := false
var _slam_time := 0.0
var _wobble := 0.0
var _bob_phase := 0.0
var _puddles: Array[Puddle] = []
## The goblin henchmen that come out while it lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	tags = ["boss", "boiler_golem"]
	add_to_group("boss")
	_henchmen = BossHenchmen.new()
	_henchmen.set_arena(ARENA_MIN_X, ARENA_MAX_X, ARENA_MIN_Z, ARENA_MAX_Z)
	if _wet_mark != null:
		_wet_mark.scale = Vector3(2.4, 1.0, 2.4)
	if _sick_mark != null:
		_sick_mark.position.y = 3.45
		_sick_mark.scale = Vector3(1.8, 1.8, 1.8)
	if home == Vector3.ZERO:
		home = global_position


func _build() -> void:
	## A bulky body of iron plates and pipes, wider than a goblin kid.
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45 * BODY_SCALE
	capsule.height = 1.7 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_build_body()


func _build_body() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.scale = Vector3.ONE * BODY_SCALE

	# heavy flat feet: boiler base plates, with a pipe shin and a copper knee
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.26, 0.08, 0.06),
			Vector3(0.36, 0.16, 0.5), IRON_DARK), IRON_DARK)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.26, 0.2, 0.02),
			0.19, 0.08, RUST), RUST)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.26, 0.4, 0.0),
			0.13, 0.36, IRON), IRON)
		register_mesh(Grey.mesh_sphere(_visual, Vector3(sx * 0.26, 0.63, 0.0),
			0.16, COPPER), COPPER)

	# a wide pipe manifold for hips, with a rusted flange at each end
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 0.74, 0.0),
		0.16, 0.68, IRON_DARK, Vector3(0.0, 0.0, PI * 0.5)), IRON_DARK)
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.33, 0.74, 0.0),
			0.19, 0.07, RUST, Vector3(0.0, 0.0, PI * 0.5)), RUST)

	# the big upright boiler: belly and chest, with riveted bands and a capped top
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.16, 0.0),
		0.4, 0.86, PLATE, Vector3.ZERO, 0.34), PLATE)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 0.88, 0.0),
		0.43, 0.08, RUST), RUST)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.42, 0.0),
		0.38, 0.07, RUST), RUST)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.64, 0.0),
		0.3, 0.12, IRON_DARK, Vector3.ZERO, 0.22), IRON_DARK)
	for rx in [-0.3, -0.18, -0.06, 0.06, 0.18, 0.3]:
		var rz := sqrt(maxf(0.38 * 0.38 - rx * rx, 0.0))
		Grey.mesh_sphere(_visual, Vector3(rx, 1.42, rz + 0.01), 0.026, IRON_DARK)

	# the furnace door on its chest, glowing hot behind iron grate bars
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.1, 0.375),
		Vector3(0.44, 0.38, 0.07), IRON_DARK), IRON_DARK)
	var fire := Grey.mesh_box(_visual, Vector3(0.0, 1.1, 0.415),
		Vector3(0.3, 0.22, 0.03), EMBER)
	fire.material_override = Grey.mat(EMBER, true, 1.4)
	for gy in [1.03, 1.1, 1.17]:
		Grey.mesh_box(_visual, Vector3(0.0, gy, 0.435),
			Vector3(0.32, 0.035, 0.03), IRON_DARK)
	for rx in [-0.18, 0.18]:
		for ry in [0.96, 1.24]:
			Grey.mesh_sphere(_visual, Vector3(rx, ry, 0.375), 0.026, PLATE)
	# a brass pressure gauge beside the door and a copper maker's plate
	Grey.mesh_cylinder(_visual, Vector3(0.24, 1.4, 0.3),
		0.085, 0.06, BRASS, Vector3(PI * 0.5, 0.0, 0.0))
	Grey.mesh_cylinder(_visual, Vector3(0.24, 1.4, 0.335),
		0.065, 0.02, DIAL, Vector3(PI * 0.5, 0.0, 0.0))
	Grey.mesh_box(_visual, Vector3(0.24, 1.41, 0.35),
		Vector3(0.02, 0.075, 0.015), NEEDLE, Vector3(0.0, 0.0, 0.55))
	register_mesh(Grey.mesh_box(_visual, Vector3(-0.22, 1.42, 0.29),
		Vector3(0.14, 0.08, 0.02), BRASS), BRASS)

	# a short pipe neck and a small round boiler for a head
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.71, 0.0),
		0.11, 0.12, IRON_DARK), IRON_DARK)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.87, 0.0),
		0.23, 0.36, PLATE, Vector3.ZERO, 0.2), PLATE)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.7, 0.0),
		0.25, 0.06, RUST), RUST)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 2.06, 0.0),
		0.2, 0.07, IRON_DARK, Vector3.ZERO, 0.12), IRON_DARK)
	# a dark visor slot with two hot ember eyes
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.93, 0.19),
		Vector3(0.32, 0.11, 0.06), COAL), COAL)
	for side in [-1.0, 1.0]:
		var sx: float = side
		var eye := Grey.mesh_sphere(_visual, Vector3(sx * 0.09, 1.93, 0.215), 0.048, EMBER)
		eye.material_override = Grey.mat(EMBER, true, 1.5)
	# a riveted mouth hatch with one glowing slit
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.79, 0.19),
		Vector3(0.2, 0.1, 0.05), IRON_DARK), IRON_DARK)
	var mouth_slit := Grey.mesh_box(_visual, Vector3(0.0, 1.79, 0.22),
		Vector3(0.13, 0.03, 0.02), EMBER)
	mouth_slit.material_override = Grey.mat(EMBER, true, 1.3)
	# a short chimney on top of its head, with a glowing coal
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.09, 2.18, -0.04),
		0.08, 0.24, IRON_DARK), IRON_DARK)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.09, 2.31, -0.04),
		0.11, 0.05, RUST), RUST)
	var top_coal := Grey.mesh_sphere(_visual, Vector3(0.09, 2.33, -0.04), 0.055, EMBER)
	top_coal.material_override = Grey.mat(EMBER, true, 1.5)

	# round flange shoulders and pipe arms with copper elbow joints
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_sphere(_visual, Vector3(sx * 0.47, 1.5, 0.0),
			0.2, IRON_DARK), IRON_DARK)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.62, 1.5, 0.0),
			0.16, 0.08, RUST, Vector3(0.0, 0.0, PI * 0.5)), RUST)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.64, 1.27, 0.02),
			0.1, 0.44, IRON), IRON)
		register_mesh(Grey.mesh_sphere(_visual, Vector3(sx * 0.64, 1.04, 0.03),
			0.14, COPPER), COPPER)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.64, 0.86, 0.13),
			0.11, 0.4, IRON_DARK, Vector3(0.45, 0.0, 0.0)), IRON_DARK)
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.64, 0.65, 0.23),
			Vector3(0.22, 0.16, 0.22), IRON_DARK), IRON_DARK)

	# the left hand is a two-prong pipe clamp
	for fz in [-0.07, 0.07]:
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(-0.64, 0.55, 0.24 + fz),
			0.045, 0.2, IRON, Vector3.ZERO, 0.03), IRON)
	# the right hand grips a heavy pipe club with a rusted coupling at the end
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.68, 0.78, 0.32),
		0.065, 1.05, IRON_DARK, Vector3(PI * 0.38, 0.0, 0.18)), IRON_DARK)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.75, 1.06, 0.46),
		0.13, 0.05, COPPER, Vector3(PI * 0.38, 0.0, 0.18)), COPPER)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.78, 1.14, 0.53),
		0.11, 0.18, RUST, Vector3(PI * 0.38, 0.0, 0.18)), RUST)

	# a heavy tank across its back, with rivet flanges and two smoking chimneys
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.28, -0.42),
		0.25, 0.74, IRON_DARK, Vector3(0.0, 0.0, PI * 0.5)), IRON_DARK)
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.39, 1.28, -0.42),
			0.28, 0.08, RUST, Vector3(0.0, 0.0, PI * 0.5)), RUST)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.2, 1.62, -0.42),
			0.06, 0.3, IRON_DARK), IRON_DARK)
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.2, 1.78, -0.42),
			0.08, 0.05, RUST), RUST)
		var coal := Grey.mesh_sphere(_visual, Vector3(sx * 0.2, 1.8, -0.42), 0.05, EMBER)
		coal.material_override = Grey.mat(EMBER, true, 1.5)
		# copper pipes run from the back tank down to the hips
		register_mesh(Grey.mesh_cylinder(_visual, Vector3(sx * 0.32, 0.95, -0.3),
			0.045, 0.52, COPPER), COPPER)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.6, -0.3),
		0.045, 0.42, COPPER), COPPER)


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_bob_phase += delta * 6.0
	if _visual != null:
		_visual.position.y = absf(sin(_bob_phase)) * 0.06
	_attack_wait = maxf(_attack_wait - delta, 0.0)
	_volley_wait = maxf(_volley_wait - delta, 0.0)
	_slam_wait = maxf(_slam_wait - delta, 0.0)

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized()

	if _slam_air:
		_slam_time += delta
		var remaining := maxf(SLAM_AIR - _slam_time, 0.16)
		velocity.x = lerpf(velocity.x, flat.x / remaining, clampf(delta * 2.2, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, flat.z / remaining, clampf(delta * 2.2, 0.0, 1.0))
		if flat.length_squared() > 0.001:
			rotation.y = atan2(dir.x, dir.z)
		if _slam_time > 0.12 and is_on_floor():
			_land_slam()
		return

	# The arena is the north store room. Out of it, it loses interest and cools down.
	if not in_arena(player.global_position):
		_return_home()
		return

	if _attack_wait <= 0.0:
		if _slam_wait <= 0.0 and is_on_floor() and dist > 2.2 and dist <= SLAM_RANGE:
			_start_slam()
			return
		if _volley_wait <= 0.0 and dist > 4.2 and dist <= VOLLEY_RANGE and has_line_of_sight():
			_fire_volley()
			_volley_wait = VOLLEY_COOLDOWN
			_attack_wait = ATTACK_GAP
			velocity.x = 0.0
			velocity.z = 0.0
			rotation.y = atan2(dir.x, dir.z)
			return

	# Heavy waddle: close in, circle a little, and face her while attacking.
	var approach := 0.0
	if dist < KEEP_RANGE - 1.0:
		approach = -0.7
	elif dist > KEEP_RANGE + 1.5:
		approach = 1.0
	var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.35
	_wobble += delta * 1.3
	velocity.x = (dir.x * approach + strafe.x) * move_speed
	velocity.z = (dir.z * approach + strafe.z) * move_speed
	if flat.length_squared() > 0.01:
		rotation.y = atan2(dir.x, dir.z)
	if is_on_floor():
		velocity.y = 2.4
	_bob_phase += delta * 2.0


func _update_statuses(delta: float) -> void:
	super._update_statuses(delta)
	if dead:
		return
	if _henchmen != null:
		_henchmen.update(delta, self)


func henchmen_left() -> int:
	if _henchmen == null:
		return 0
	return _henchmen.live_count()


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _return_home() -> void:
	## Walk back to the middle of the arena. At home it cools down and heals.
	var to_home := Vector3(home.x - global_position.x, 0.0, home.z - global_position.z)
	if to_home.length() > 0.7:
		var dir := to_home.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = atan2(dir.x, dir.z)
		_bob_phase += 0.2
		return
	velocity.x = 0.0
	velocity.z = 0.0
	_slam_air = false
	_slam_time = 0.0
	_attack_wait = 1.0
	if hp < max_hp or wet > 0.0 or burning > 0.0 or poisoned > 0.0 or frozen > 0.0:
		hp = max_hp
		wet = 0.0
		burning = 0.0
		poisoned = 0.0
		frozen = 0.0
		stunned = 0.0
		toading = 0.0
		if _wet_mark != null:
			_wet_mark.visible = false
		if _sick_mark != null:
			_sick_mark.visible = false


func has_line_of_sight() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3.UP * (1.2 * BODY_SCALE)
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _fire_volley() -> void:
	## Three hot embers from the furnace: one on her, one on either side.
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector3.UP * (1.15 * BODY_SCALE)
	var target := player.global_position + Vector3.UP * 0.35
	var aim := (target - origin).normalized()
	for angle in [-VOLLEY_SPREAD, 0.0, VOLLEY_SPREAD]:
		var shot_dir: Vector3 = aim.rotated(Vector3.UP, float(angle))
		Gravel.spawn(get_parent(), origin, shot_dir * VOLLEY_SPEED + Vector3.UP * 0.5,
			player, 0.14)
	DestructionManager.throw_stone(origin)
	_hit_flash = 0.08


func _start_slam() -> void:
	## A heavy stomp leap that tries to land on her and leaves a puddle behind.
	_slam_air = true
	_slam_time = 0.0
	_slam_wait = SLAM_COOLDOWN
	_attack_wait = SLAM_AIR + ATTACK_GAP
	if player == null or not is_instance_valid(player):
		return
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	velocity = Vector3(to_player.x / SLAM_AIR, GRAVITY * SLAM_AIR * 0.5, to_player.z / SLAM_AIR)
	rotation.y = atan2(to_player.x, to_player.z)
	DestructionManager.spawn_flash(global_position + Vector3.UP * 0.2, EMBER, 0.45)


func _land_slam() -> void:
	_slam_air = false
	_slam_time = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	DestructionManager.thunk(global_position)
	DestructionManager.spawn_flash(global_position + Vector3.UP * 0.1, EMBER, 0.55)
	if player != null and is_instance_valid(player):
		var gap := Vector2(player.global_position.x - global_position.x,
			player.global_position.z - global_position.z).length()
		if gap <= SLAM_HIT_RADIUS and absf(player.global_position.y - global_position.y) < 1.8:
			player.take_damage()
	_spawn_puddle()
	_slam_wait = SLAM_COOLDOWN
	_attack_wait = ATTACK_GAP


func _spawn_puddle() -> void:
	## A scalding puddle where it lands. It soaks the golem too, opening a Yellow double hit.
	if get_parent() == null:
		return
	var spot := Vector3(global_position.x, 0.0, global_position.z)
	var puddle := Puddle.make(get_parent(), spot, PUDDLE_RADIUS)
	_puddles.append(puddle)
	var live: Array[Puddle] = []
	for p in _puddles:
		if p != null and is_instance_valid(p) and not p.is_queued_for_deletion():
			live.append(p)
	_puddles = live
	while _puddles.size() > MAX_PUDDLES:
		var old: Puddle = _puddles.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func puddle_count() -> int:
	var live := 0
	for puddle in _puddles:
		if puddle != null and is_instance_valid(puddle) and not puddle.is_queued_for_deletion():
			live += 1
	return live


func hit_multiplier(info: DamageInfo) -> float:
	## Boiler iron shrugs off Silver, Red, Blue and Green. Only Yellow hits it full.
	if info.element == SpellSpec.Glitter.YELLOW:
		return 1.0
	return OTHER_DAMAGE_TAKEN


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	defeated.emit()
	super._defeat(info)
