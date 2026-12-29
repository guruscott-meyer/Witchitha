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

const SCENE := preload("res://scenes/creatures/boiler_golem.tscn")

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
	_visual = _use_visual(SCENE)
	_anim.play("bob")
	_anim.speed_scale = 6.0


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _anim != null:
		_anim.speed_scale = 6.0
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
	if _anim != null:
		_anim.speed_scale = 8.0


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
		if _anim != null:
			_anim.speed_scale = 8.0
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
			player, 0.14, 0.0, {}, SpellSpec.Glitter.RED)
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
			# The hot slam sets her alight.
			player.take_damage(GameState.PIECE_HP, ReactionTable.monster_status(SpellSpec.Glitter.RED), SpellSpec.Glitter.RED)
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
