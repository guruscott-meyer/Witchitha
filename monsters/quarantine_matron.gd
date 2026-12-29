class_name QuarantineMatron extends BaseMonster
## The third boss: the Quarantine Matron of the hospital's north ward. She is a giant
## nurse in a pale uniform: a long white dress, a green cross on her apron and cap, a
## round head and a glowing green flask in one hand.
##
## She has Green affinity: Green does nothing to her, Blue does half, and Red, Yellow
## and Silver do full. She fights with two attacks:
## - a fan of three green flasks that make the witch sick;
## - clouds of sick air laid on the floor at the witch's feet. A cloud makes her sick
##   for a while. She keeps three clouds at most, and clears them when she goes home.
##
## She is too big to scare. If the witch leaves the north ward, she walks home, clears
## her clouds and heals to full hearts. When she falls, the fight is won.

signal defeated

const BOSS_HP := 1000.0
const BOSS_SPEED := 1.9
const BODY_SCALE := 1.3
const KEEP_RANGE := 6.5
## The north ward arena in the hospital.
const ARENA_MIN_X := -29.3
const ARENA_MAX_X := 29.3
const ARENA_MIN_Z := -29.7
const ARENA_MAX_Z := -17.4

const FLASK_RANGE := 22.0
const FLASK_SPEED := 15.0
const FLASK_SPREAD := 0.24
const FLASK_COOLDOWN := 3.8
const ATTACK_GAP := 0.55
const FLASK_DAMAGE := 4.0
## How often she lays a fresh cloud, and how many she may keep at once.
const CLOUD_COOLDOWN := 5.0
const CLOUD_RADIUS := 2.2
const MAX_CLOUDS := 3

const WHITE := Color(0.93, 0.94, 0.9)
const WHITE_SHADE := Color(0.78, 0.82, 0.8)
const GREEN_CROSS := Color(0.32, 0.76, 0.4)
const SKIN := Color(0.94, 0.8, 0.68)
const FLASK := Color(0.52, 0.9, 0.45)
const SHOE := Color(0.36, 0.38, 0.42)

var display_name := "The Quarantine Matron"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.45, 0.86, 0.48)
## The spot she walks back to when she leaves the arena.
var home := Vector3.ZERO

var _visual: Node3D
var _flask_wait := 1.6
var _flask_anim := 0.0
var _cloud_wait := 3.2
var _flask_hint_shown := false
var _wobble := 0.0
var _clouds: Array[Miasma] = []
## The goblin henchmen that come out while she lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	# Green affinity: Green does nothing, Blue does half, Red and Yellow do full.
	wears_overalls = true
	affinity = SpellSpec.Glitter.GREEN
	tags = ["boss", "quarantine_matron"]
	add_to_group("boss")
	_henchmen = BossHenchmen.new()
	_henchmen.set_arena(ARENA_MIN_X, ARENA_MAX_X, ARENA_MIN_Z, ARENA_MAX_Z)
	if _wet_mark != null:
		_wet_mark.scale = Vector3(2.2, 1.0, 2.2)
	if _sick_mark != null:
		_sick_mark.position.y = 3.15
		_sick_mark.scale = Vector3(1.7, 1.7, 1.7)
	if home == Vector3.ZERO:
		home = global_position


func _build() -> void:
	## A tall nurse in a pale uniform with a green cross and a glowing flask. Built
	## from primitives, so she needs no scene.
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5 * BODY_SCALE
	capsule.height = 1.95 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	# Shoes, long dress and apron with a green cross.
	Grey.mesh_box(_visual, Vector3(-0.2, 0.08, 0.06), Vector3(0.26, 0.16, 0.4), SHOE)
	Grey.mesh_box(_visual, Vector3(0.2, 0.08, 0.06), Vector3(0.26, 0.16, 0.4), SHOE)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 0.95, 0.0), 0.62, 1.7, WHITE, Vector3.ZERO, 0.34)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 0.85, 0.05), 0.42, 1.2, WHITE_SHADE, Vector3.ZERO, 0.3)
	Grey.mesh_box(_visual, Vector3(0.0, 1.15, 0.37), Vector3(0.14, 0.46, 0.06), GREEN_CROSS)
	Grey.mesh_box(_visual, Vector3(0.0, 1.15, 0.37), Vector3(0.44, 0.14, 0.06), GREEN_CROSS)
	# Arms: the right one holds the flask up.
	Grey.mesh_cylinder(_visual, Vector3(-0.66, 1.35, 0.0), 0.13, 1.0, WHITE)
	Grey.mesh_cylinder(_visual, Vector3(0.68, 1.55, 0.16), 0.13, 1.0, WHITE, Vector3(deg_to_rad(-38.0), 0.0, 0.0))
	Grey.mesh_sphere(_visual, Vector3(-0.68, 0.8, 0.0), 0.15, SKIN)
	Grey.mesh_sphere(_visual, Vector3(0.68, 1.08, 0.5), 0.15, SKIN)
	var flask := Grey.mesh_sphere(_visual, Vector3(0.68, 1.36, 0.66), 0.24, FLASK)
	flask.material_override = Grey.mat(FLASK, true, 0.7)
	Grey.mesh_cylinder(_visual, Vector3(0.68, 1.64, 0.66), 0.07, 0.24, GREEN_CROSS)
	# Head, white cap, and the green cross on the cap.
	Grey.mesh_sphere(_visual, Vector3(0.0, 2.18, 0.0), 0.34, SKIN)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 2.46, 0.0), 0.35, 0.24, WHITE, Vector3.ZERO, 0.3)
	Grey.mesh_box(_visual, Vector3(0.0, 2.46, 0.33), Vector3(0.09, 0.2, 0.05), GREEN_CROSS)
	Grey.mesh_box(_visual, Vector3(0.0, 2.46, 0.33), Vector3(0.22, 0.07, 0.05), GREEN_CROSS)


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_flask_wait = maxf(_flask_wait - delta, 0.0)
	_cloud_wait = maxf(_cloud_wait - delta, 0.0)
	_flask_anim = maxf(_flask_anim - delta, 0.0)

	if not in_arena(player.global_position):
		_return_home()
		return

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3(0.0, 0.0, 1.0)

	if _cloud_wait <= 0.0:
		_drop_cloud()
		_cloud_wait = CLOUD_COOLDOWN
	if _flask_wait <= 0.0 and dist > 3.2 and dist <= FLASK_RANGE and has_line_of_sight():
		_fire_flasks()
		_flask_wait = FLASK_COOLDOWN
		rotation.y = atan2(dir.x, dir.z)
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# Walk in, circle slowly, and face her.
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


func cloud_count() -> int:
	var live := 0
	for cloud in _clouds:
		if cloud != null and is_instance_valid(cloud) and not cloud.is_queued_for_deletion():
			live += 1
	return live


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _clamp_to_arena(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, ARENA_MIN_X + 1.4, ARENA_MAX_X - 1.4),
		0.0,
		clampf(point.z, ARENA_MIN_Z + 1.4, ARENA_MAX_Z - 1.4))


func _drop_cloud() -> void:
	## Lay a cloud of sick air on the floor at the witch's feet.
	if get_parent() == null or player == null or not is_instance_valid(player):
		return
	var spot := _clamp_to_arena(player.global_position)
	var cloud := Miasma.make(get_parent(), spot, CLOUD_RADIUS)
	_clouds.append(cloud)
	var live: Array[Miasma] = []
	for old in _clouds:
		if old != null and is_instance_valid(old) and not old.is_queued_for_deletion():
			live.append(old)
	_clouds = live
	while _clouds.size() > MAX_CLOUDS:
		var stale: Miasma = _clouds.pop_front()
		if is_instance_valid(stale):
			stale.queue_free()
	DestructionManager.spawn_flash(spot + Vector3.UP * 0.5, FLASK, 0.4)


func _clear_clouds() -> void:
	for cloud in _clouds:
		if cloud != null and is_instance_valid(cloud):
			cloud.queue_free()
	_clouds.clear()


func _return_home() -> void:
	## Walk back to the middle of the ward. At home she clears her clouds and heals.
	_clear_clouds()
	var to_home := Vector3(home.x - global_position.x, 0.0, home.z - global_position.z)
	if to_home.length() > 0.7:
		var dir := to_home.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = atan2(dir.x, dir.z)
		return
	velocity.x = 0.0
	velocity.z = 0.0
	_flask_wait = 1.6
	_cloud_wait = 3.2
	if hp < max_hp or wet > 0.0 or burning > 0.0 or poisoned > 0.0 or frozen > 0.0 \
			or stunned > 0.0 or toading > 0.0:
		hp = max_hp
		wet = 0.0
		burning = 0.0
		poisoned = 0.0
		frozen = 0.0
		stunned = 0.0
		toading = 0.0
		if _wet_mark != null:
			_wet_mark.visible = false
		_sync_marks()


func has_line_of_sight() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3.UP * 1.7
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _fire_flasks() -> void:
	## Three green flasks on an arc: one on her, one on either side.
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector3.UP * 1.7 + Vector3(0.45, 0.0, 0.3)
	var target := player.global_position + Vector3.UP * 0.35
	var aim := (target - origin).normalized()
	var sick := ReactionTable.monster_status(SpellSpec.Glitter.GREEN)
	for angle in [-FLASK_SPREAD, 0.0, FLASK_SPREAD]:
		var shot_dir: Vector3 = aim.rotated(Vector3.UP, float(angle))
		Gravel.spawn(get_parent(), origin, shot_dir * FLASK_SPEED + Vector3.UP * 2.2,
			player, 0.16, FLASK_DAMAGE, sick, SpellSpec.Glitter.GREEN)
	DestructionManager.throw_stone(origin)
	_flask_anim = 0.3
	_hit_flash = 0.08
	if not _flask_hint_shown:
		_flask_hint_shown = true
		GameState.toast.emit("Her green flasks make you sick! Red and Yellow hurt the Quarantine Matron full.")


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	_clear_clouds()
	defeated.emit()
	super._defeat(info)
