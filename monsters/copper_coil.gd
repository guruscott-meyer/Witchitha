class_name CopperCoil extends BaseMonster
## The first boss: the Copper Coil of the laundromat and fire station. It is a giant
## live electric coil: stacked copper windings round a dark iron core, pale ceramic
## insulators, and two bright sparking electrodes on its head.
##
## It has Yellow affinity: Yellow does nothing to it, Red does half, Blue and Green
## do full, and Silver does half. It fights with two attacks:
## - a fan of three fast stun bolts fired from its coil, which stun the witch;
## - a charge-up discharge that stuns and hurts her if she stays close.
##
## It is too big to scare. If she leaves the north store room, it rolls home and
## cools down to full hearts. When it falls, the fight is won.

signal defeated

const BOSS_HP := 900.0
const BOSS_SPEED := 2.0
const BODY_SCALE := 1.35
const KEEP_RANGE := 6.0
## The north store room arena in the laundromat.
const ARENA_MIN_X := -29.0
const ARENA_MAX_X := 29.0
const ARENA_MIN_Z := -29.5
const ARENA_MAX_Z := -15.5

const VOLLEY_RANGE := 22.0
const VOLLEY_SPEED := 16.0
const VOLLEY_SPREAD := 0.24
const VOLLEY_COOLDOWN := 3.6
const ATTACK_GAP := 0.5
const VOLT_DAMAGE := 4.0
## The discharge hits her up close.
const ZAP_RANGE := 5.2
const ZAP_COOLDOWN := 4.6
## How long the coil glows before the discharge goes off.
const ZAP_WARN := 0.55

const COPPER := Color(0.86, 0.48, 0.22)
const COPPER_LIGHT := Color(1.0, 0.68, 0.36)
const IRON := Color(0.3, 0.3, 0.34)
const CERAMIC := Color(0.86, 0.84, 0.76)
const SPARK := Color(1.0, 0.95, 0.55)

var display_name := "Copper Coil"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.98, 0.82, 0.3)
## The spot it rolls back to when she leaves the arena.
var home := Vector3.ZERO

var _visual: Node3D
var _attack_wait := 1.0
var _volley_wait := 1.6
var _zap_wait := 2.8
var _zap_charge := 0.0
var _zap_hint_shown := false
var _wobble := 0.0
## The goblin henchmen that come out while it lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	# Yellow affinity: Yellow does nothing, Red does half, Blue and Green do full.
	wears_overalls = true
	affinity = SpellSpec.Glitter.YELLOW
	tags = ["boss", "copper_coil"]
	add_to_group("boss")
	_henchmen = BossHenchmen.new()
	_henchmen.set_arena(ARENA_MIN_X, ARENA_MAX_X, ARENA_MIN_Z, ARENA_MAX_Z)
	if _wet_mark != null:
		_wet_mark.scale = Vector3(2.2, 1.0, 2.2)
	if _sick_mark != null:
		_sick_mark.position.y = 3.0
		_sick_mark.scale = Vector3(1.6, 1.6, 1.6)
	if home == Vector3.ZERO:
		home = global_position


func _build() -> void:
	## A tall coil of copper windings round an iron core, with a sparking electrode on
	## each side. It is built from primitives, so it needs no scene.
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.58 * BODY_SCALE
	capsule.height = 1.75 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_visual = Node3D.new()
	add_child(_visual)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 0.16, 0.0), 0.78, 0.32, IRON)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 1.25, 0.0), 0.24, 2.3, IRON)
	for i in 6:
		var y := 0.42 + float(i) * 0.3
		var r := 0.54 - float(i) * 0.035
		Grey.mesh_cylinder(_visual, Vector3(0.0, y, 0.0), r, 0.17, COPPER if i % 2 == 0 else COPPER_LIGHT)
		Grey.mesh_cylinder(_visual, Vector3(0.0, y + 0.15, 0.0), r * 0.62, 0.11, CERAMIC)
	Grey.mesh_cylinder(_visual, Vector3(-0.62, 1.55, 0.0), 0.1, 1.9, COPPER)
	Grey.mesh_cylinder(_visual, Vector3(0.62, 1.55, 0.0), 0.1, 1.9, COPPER)
	var left_spark := Grey.mesh_sphere(_visual, Vector3(-0.62, 2.55, 0.0), 0.22, SPARK)
	left_spark.material_override = Grey.mat(SPARK, true, 0.9)
	var right_spark := Grey.mesh_sphere(_visual, Vector3(0.62, 2.55, 0.0), 0.22, SPARK)
	right_spark.material_override = Grey.mat(SPARK, true, 0.9)
	Grey.mesh_sphere(_visual, Vector3(0.0, 2.42, 0.0), 0.28, COPPER_LIGHT)


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_attack_wait = maxf(_attack_wait - delta, 0.0)
	_volley_wait = maxf(_volley_wait - delta, 0.0)
	if _zap_charge > 0.0:
		_zap_charge = maxf(_zap_charge - delta, 0.0)
		velocity.x = 0.0
		velocity.z = 0.0
		if _zap_charge <= 0.0:
			_release_zap()
		return
	_zap_wait = maxf(_zap_wait - delta, 0.0)

	if not in_arena(player.global_position):
		_return_home()
		return

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3(0.0, 0.0, 1.0)

	if _attack_wait <= 0.0:
		if _zap_wait <= 0.0 and dist <= ZAP_RANGE:
			_start_zap()
			return
		if _volley_wait <= 0.0 and dist > 3.4 and dist <= VOLLEY_RANGE and has_line_of_sight():
			_fire_volley()
			_volley_wait = VOLLEY_COOLDOWN
			_attack_wait = ATTACK_GAP
			velocity.x = 0.0
			velocity.z = 0.0
			rotation.y = atan2(dir.x, dir.z)
			return

	# Roll in, circle a little, and face her.
	var approach := 0.0
	if dist < KEEP_RANGE - 1.0:
		approach = -0.7
	elif dist > KEEP_RANGE + 1.5:
		approach = 1.0
	var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.35
	_wobble += delta * 1.4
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


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _return_home() -> void:
	## Roll back to the middle of the store room. At home it cools down and heals.
	_zap_charge = 0.0
	var to_home := Vector3(home.x - global_position.x, 0.0, home.z - global_position.z)
	if to_home.length() > 0.7:
		var dir := to_home.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		rotation.y = atan2(dir.x, dir.z)
		return
	velocity.x = 0.0
	velocity.z = 0.0
	_attack_wait = 1.0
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
	var from := global_position + Vector3.UP * 1.9
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _fire_volley() -> void:
	## Three fast stun bolts from the coil: one on her, one on either side.
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector3.UP * 2.15
	var target := player.global_position + Vector3.UP * 0.35
	var aim := (target - origin).normalized()
	var stun := ReactionTable.monster_status(SpellSpec.Glitter.YELLOW)
	for angle in [-VOLLEY_SPREAD, 0.0, VOLLEY_SPREAD]:
		var shot_dir: Vector3 = aim.rotated(Vector3.UP, float(angle))
		Gravel.spawn(get_parent(), origin, shot_dir * VOLLEY_SPEED + Vector3.UP * 0.4,
			player, 0.15, VOLT_DAMAGE, stun, SpellSpec.Glitter.YELLOW)
	DestructionManager.spawn_flash(origin, SPARK, 0.3)
	_hit_flash = 0.08


func _start_zap() -> void:
	## Glow and hum for a beat, then discharge.
	_zap_charge = ZAP_WARN
	_zap_wait = ZAP_COOLDOWN
	_attack_wait = ZAP_WARN + ATTACK_GAP
	velocity.x = 0.0
	velocity.z = 0.0
	if player != null and is_instance_valid(player):
		var to_player := player.global_position - global_position
		rotation.y = atan2(to_player.x, to_player.z)
	DestructionManager.spawn_flash(global_position + Vector3.UP * 2.4, SPARK, 0.5)
	if not _zap_hint_shown:
		_zap_hint_shown = true
		GameState.toast.emit("The Copper Coil is charging! Step away before it zaps.")


func _release_zap() -> void:
	## The discharge: hurts and stuns her if she is close.
	DestructionManager.spawn_flash(global_position + Vector3.UP * 2.4, SPARK, 0.7)
	DestructionManager.spawn_debris(global_position + Vector3.UP * 2.4, SPARK, 8, 0.8)
	if player == null or not is_instance_valid(player):
		return
	var gap := Vector2(player.global_position.x - global_position.x,
		player.global_position.z - global_position.z).length()
	if gap <= ZAP_RANGE and absf(player.global_position.y - global_position.y) < 1.8:
		player.take_damage(GameState.PIECE_HP, ReactionTable.monster_status(SpellSpec.Glitter.YELLOW),
			SpellSpec.Glitter.YELLOW)
	_attack_wait = ATTACK_GAP


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	_zap_charge = 0.0
	defeated.emit()
	super._defeat(info)
