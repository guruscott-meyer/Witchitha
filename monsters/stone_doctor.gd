class_name StoneDoctor extends BaseMonster
## The third boss: the Stone Doctor of the hospital's north ward. He is a huge stone
## golem doctor in stone armour: a blocky body of grey slabs, pale stone coat plates,
## big round pauldrons and a doctor's head mirror on his brow, with a stone mortar
## bowl held in one hand.
##
## His stone armour is hard: Green softens it with one hit, and then every hit breaks
## it faster (Green best of all). Sick air hangs in the ward, and Green hits make him
## sick; a sick boss takes 50% more damage from every hit.
##
## He fights with two attacks:
## - he rolls the stone mortar across the floor: it bounces off walls and hurts her if
##   it touches her;
## - he throws a fan of three glass pill bottles on an arc.
##
## When he is hurt he steps onto a clean-air pad to heal and to clear his sickness.
## Each pad is kept clean by a ceramic jar; break the jar and sick air spills over the
## pad, so he gets sick again and can no longer heal there.
##
## Later, below half hearts, he hides at the north wall behind three garden statues.
## While any statue stands, hits do nothing; she must soften the statues with Green
## and break them to reach him. If she leaves the ward, he walks home, his armour
## hardens and he heals to full hearts. When he falls, the fight is won.

signal defeated

const BOSS_HP := 1000.0
const BOSS_SPEED := 2.0
## The doctor is built at this scale, so he towers over the goblins.
const BODY_SCALE := 1.35
## Hard stone armour turns most of a hit away; Green softens it with one hit.
const HARD_ARMOUR_GREEN := 0.75
const HARD_ARMOUR_OTHER := 0.4
## Soft stone breaks much faster.
const SOFT_ARMOUR_GREEN := 1.25
const SOFT_ARMOUR_OTHER := 1.0
const KEEP_RANGE := 6.0
## The north ward arena of the hospital.
const ARENA_MIN_X := -29.3
const ARENA_MAX_X := 29.3
const ARENA_MIN_Z := -29.7
const ARENA_MAX_Z := -17.4

## Healing: below this share of hearts he looks for a clean-air pad.
const HEAL_BELOW := 0.75
## He heals up to this share of hearts, then goes back to the fight.
const HEAL_TOP := 0.95
const HEAL_RATE := 14.0
## How close to the middle of a pad he must stand to heal there.
const HEAL_PAD_STAND := 0.65
## Below this share of hearts he hides behind the garden statues.
const HIDE_BELOW := 0.5
## The hiding place behind the three garden statues at the north wall, and the open
## way round to it. Keep these in step with the statues in Hospital._build_north_ward.
const HIDE_SPOT := Vector3(0.0, 0.1, -28.6)
const HIDE_GATE := Vector3(5.5, 0.1, -22.2)
const HIDE_SIDE := Vector3(5.5, 0.1, -28.6)

const ROLL_RANGE := 18.0
const ROLL_COOLDOWN := 5.2
const ROLL_SPEED := 9.5
const BOTTLE_RANGE := 24.0
const BOTTLE_COOLDOWN := 3.4
const BOTTLE_SPEED := 12.0
## Sideways spacing of the three pill bottles, in metres either side of her.
const BOTTLE_SPREAD := 1.3
## GlassBottle inherits Gravel, which falls at this rate.
const PROJECTILE_GRAVITY := 22.0
const ATTACK_GAP := 0.6

const STONE := Color(0.58, 0.6, 0.6)
const STONE_LIGHT := Color(0.7, 0.72, 0.7)
const STONE_DARK := Color(0.42, 0.44, 0.46)
const COAT := Color(0.88, 0.9, 0.86)
const MOSS := Color(0.42, 0.62, 0.38)
const GLASS := Color(0.64, 0.86, 0.9)
const EYE := Color(0.65, 0.95, 0.5)
const METAL := Color(0.7, 0.72, 0.76)
const DARK := Color(0.18, 0.2, 0.2)

var display_name := "Stone Doctor"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.55, 0.78, 0.45)
## The spot he walks back to when she leaves the ward.
var home := Vector3.ZERO
## True once a Green hit has softened his stone armour.
var armour_softened := false
## The clean-air pads in the ward. The Hospital fills and updates this list.
var clean_pads: Array[Vector3] = []
## The garden statues in front of his hiding place.
var guard_statues: Array[Destructible] = []

var _visual: Node3D
var _armour_meshes: Array[MeshInstance3D] = []
var _attack_wait := 1.0
var _roll_wait := 2.0
var _bottle_wait := 1.4
var _wobble := 0.0
var _bob_phase := 0.0
var _heal_pad := -1
var _heal_fx := 0.0
var _hidden_phase := false
var _heading_hide := false
var _hiding := false
var _hide_wp := 0
var _soften_hint_shown := false
var _shield_hint_shown := false
## The goblin henchmen that come out while he lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	tags = ["boss", "stone_doctor"]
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
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45 * BODY_SCALE
	capsule.height = 1.7 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_build_body()


func _armour_piece(mi: MeshInstance3D, colour: Color) -> MeshInstance3D:
	## Stone armour plates darken when Green softens them, the same tell as stone props.
	register_mesh(mi, colour)
	mi.set_meta("armour", true)
	_armour_meshes.append(mi)
	return mi


func _base_colour_for(mi: MeshInstance3D) -> Color:
	var base: Color = super._base_colour_for(mi)
	if armour_softened and bool(mi.get_meta("armour", false)):
		return base.darkened(0.25)
	return base


func _build_body() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.scale = Vector3.ONE * BODY_SCALE

	# Heavy stone feet and thick legs with knee plates.
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.27, 0.11, 0.07),
			Vector3(0.42, 0.22, 0.54), STONE_DARK), STONE_DARK)
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.27, 0.42, 0.0),
			Vector3(0.27, 0.44, 0.3), STONE), STONE)
		_armour_piece(Grey.mesh_box(_visual, Vector3(sx * 0.27, 0.5, 0.17),
			Vector3(0.29, 0.2, 0.06), STONE_LIGHT), STONE_LIGHT)

	# Pelvis block, belt and a stone doctor's coat of pale slabs over the hips.
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 0.73, 0.0),
		Vector3(0.68, 0.24, 0.4), STONE_DARK), STONE_DARK)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.85, 0.0),
		Vector3(0.84, 0.12, 0.52), STONE_LIGHT), STONE_LIGHT)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.67, 0.22),
		Vector3(0.54, 0.62, 0.06), COAT), COAT)
	for side in [-1.0, 1.0]:
		var sx: float = side
		_armour_piece(Grey.mesh_box(_visual, Vector3(sx * 0.3, 0.68, 0.08),
			Vector3(0.07, 0.52, 0.32), COAT), COAT)

	# Massive torso, chest plate and belly plate, with rivets and moss.
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.26, 0.0),
		Vector3(0.86, 0.78, 0.58), STONE), STONE)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.4, 0.31),
		Vector3(0.78, 0.46, 0.09), STONE_LIGHT), STONE_LIGHT)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.04, 0.31),
		Vector3(0.66, 0.16, 0.07), STONE_DARK), STONE_DARK)
	for rx in [-0.28, 0.28]:
		for ry in [1.24, 1.56]:
			Grey.mesh_sphere(_visual, Vector3(rx, ry, 0.37), 0.03, STONE_DARK)
	Grey.mesh_sphere(_visual, Vector3(-0.42, 1.6, -0.18), 0.11, MOSS)
	Grey.mesh_sphere(_visual, Vector3(-0.22, 0.36, -0.14), 0.08, MOSS)

	# Big round pauldrons: the largest plates on his stone armour.
	for side in [-1.0, 1.0]:
		var sx: float = side
		_armour_piece(Grey.mesh_sphere(_visual, Vector3(sx * 0.62, 1.57, 0.0),
			0.26, STONE_LIGHT), STONE_LIGHT)
		_armour_piece(Grey.mesh_box(_visual, Vector3(sx * 0.62, 1.44, 0.0),
			Vector3(0.3, 0.26, 0.34), STONE), STONE)

	# Right arm ends in a heavy stone fist.
	register_mesh(Grey.mesh_box(_visual, Vector3(0.68, 1.25, 0.02),
		Vector3(0.26, 0.44, 0.28), STONE), STONE)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.68, 0.98, 0.04),
		Vector3(0.28, 0.2, 0.3), STONE_LIGHT), STONE_LIGHT)
	register_mesh(Grey.mesh_sphere(_visual, Vector3(0.68, 0.78, 0.08),
		0.19, STONE_DARK), STONE_DARK)

	# Left arm holds a stone mortar bowl with a pestle in it.
	register_mesh(Grey.mesh_box(_visual, Vector3(-0.68, 1.25, 0.02),
		Vector3(0.26, 0.44, 0.28), STONE), STONE)
	_armour_piece(Grey.mesh_box(_visual, Vector3(-0.68, 0.99, 0.05),
		Vector3(0.28, 0.2, 0.3), STONE_LIGHT), STONE_LIGHT)
	register_mesh(Grey.mesh_sphere(_visual, Vector3(-0.7, 0.83, 0.2),
		0.15, STONE_DARK), STONE_DARK)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(-0.72, 0.98, 0.26),
		0.27, 0.3, STONE_LIGHT, Vector3.ZERO, 0.31), STONE_LIGHT)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(-0.72, 1.13, 0.26),
		0.22, 0.04, STONE_DARK), STONE_DARK)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(-0.62, 1.17, 0.42),
		0.04, 0.36, STONE, Vector3(0.5, 0.0, -0.3)), STONE)

	# Blocky head, heavy brow, dark mouth and two glowing green eyes.
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.88, 0.02),
		Vector3(0.44, 0.38, 0.4), STONE), STONE)
	_armour_piece(Grey.mesh_box(_visual, Vector3(0.0, 2.0, 0.2),
		Vector3(0.46, 0.1, 0.07), STONE_LIGHT), STONE_LIGHT)
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.76, 0.2),
		Vector3(0.28, 0.07, 0.06), STONE_DARK), STONE_DARK)
	for side in [-1.0, 1.0]:
		var sx: float = side
		var eye := Grey.mesh_sphere(_visual, Vector3(sx * 0.1, 1.9, 0.2), 0.045, EYE)
		eye.material_override = Grey.mat(EYE, true, 1.4)

	# The doctor's head mirror on his brow: a metal ring around a bright mirror.
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 2.17, 0.14),
		0.13, 0.05, METAL, Vector3(PI * 0.5, 0.0, 0.0)), METAL)
	var mirror := Grey.mesh_cylinder(_visual, Vector3(0.0, 2.17, 0.17),
		0.1, 0.02, GLASS, Vector3(PI * 0.5, 0.0, 0.0))
	mirror.material_override = Grey.mat(Color(0.86, 0.96, 1.0), true, 0.8)
	Grey.mesh_box(_visual, Vector3(0.0, 2.03, 0.21),
		Vector3(0.08, 0.04, 0.03), DARK)


func _update_statuses(delta: float) -> void:
	super._update_statuses(delta)
	if dead:
		return
	if _henchmen != null:
		_henchmen.update(delta, self)
	# A heavy stone body sways a little, even while frozen or stunned.
	if _visual != null:
		_bob_phase += delta * 2.2
		_visual.position.y = absf(sin(_bob_phase)) * 0.03


func set_arena(p_pads: Array[Vector3], p_statues: Array[Destructible]) -> void:
	## The Hospital hands over the clean-air pads and the garden statues it built.
	clean_pads.clear()
	for pad in p_pads:
		clean_pads.append(pad)
	guard_statues.clear()
	for statue in p_statues:
		guard_statues.append(statue)
	_heal_pad = -1


func contaminate_clean_pad(at: Vector3) -> void:
	## A ceramic jar broke nearby: sick air spills over that pad, so it is clean no more.
	for i in range(clean_pads.size() - 1, -1, -1):
		if clean_pads[i].distance_to(at) < 0.2:
			clean_pads.remove_at(i)
	_heal_pad = -1


func henchmen_left() -> int:
	if _henchmen == null:
		return 0
	return _henchmen.live_count()


func is_healing() -> bool:
	return _heal_pad >= 0 and not _heading_hide and not _hiding


func is_hiding() -> bool:
	return _hiding


func is_shielded() -> bool:
	return _shielded()


func statues_standing() -> int:
	return _statues_standing()


func _statues_standing() -> int:
	var standing := 0
	for statue in guard_statues:
		if statue != null and is_instance_valid(statue) and not statue.broken \
				and not statue.is_queued_for_deletion():
			standing += 1
	return standing


func _shielded() -> bool:
	## While he hides, the garden statues take every hit until they are all broken.
	return _hiding and _statues_standing() > 0


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_attack_wait = maxf(_attack_wait - delta, 0.0)
	_roll_wait = maxf(_roll_wait - delta, 0.0)
	_bottle_wait = maxf(_bottle_wait - delta, 0.0)
	_heal_fx = maxf(_heal_fx - delta, 0.0)

	# The ward is his arena. Out of it, he loses interest and walks home.
	if not in_arena(player.global_position):
		_return_home()
		return

	# Later he hides behind the garden statues at the north wall.
	if not _hidden_phase and hp <= max_hp * HIDE_BELOW:
		_begin_hide()
	if _heading_hide:
		_think_hide_approach()
		return

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3(0.0, 0.0, 1.0)

	if _hiding:
		if _statues_standing() == 0:
			_hiding = false
			GameState.toast.emit("The garden statues are broken — the Stone Doctor is open to attack!")
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			rotation.y = atan2(dir.x, dir.z)
			_try_attacks(dist, true)
			return

	# Clean air: step onto a clean pad to heal, while its ceramic jar stays whole.
	if _heal_pad >= 0 and (hp >= max_hp * HEAL_TOP or _heal_pad >= clean_pads.size()):
		_heal_pad = -1
	if _heal_pad < 0 and hp <= max_hp * HEAL_BELOW:
		_heal_pad = _nearest_clean_pad()
	if _heal_pad >= 0:
		var pad_pos: Vector3 = clean_pads[_heal_pad]
		var to_pad := Vector3(pad_pos.x - global_position.x, 0.0, pad_pos.z - global_position.z)
		if to_pad.length() > HEAL_PAD_STAND:
			var pad_dir := to_pad.normalized()
			velocity.x = pad_dir.x * move_speed * 1.2
			velocity.z = pad_dir.z * move_speed * 1.2
			rotation.y = atan2(pad_dir.x, pad_dir.z)
			return
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)
		# Clean air clears his sickness and heals him.
		if poisoned > 0.0:
			poisoned = 0.0
			if _sick_mark != null:
				_sick_mark.visible = false
		hp = minf(hp + HEAL_RATE * delta, max_hp * HEAL_TOP)
		if _heal_fx <= 0.0:
			_heal_fx = 0.35
			DestructionManager.spawn_flash(global_position + Vector3.UP * 0.35, Color(0.86, 0.98, 0.9), 0.32)
		return

	if _try_attacks(dist, false):
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)
		return

	# Heavy walk: close in, circle a little, and stay inside the ward.
	var approach := 0.0
	if dist < KEEP_RANGE - 1.0:
		approach = -0.7
	elif dist > KEEP_RANGE + 1.5:
		approach = 1.0
	var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.35
	_wobble += delta * 1.3
	var edge := Vector3.ZERO
	if global_position.x < ARENA_MIN_X + 1.4:
		edge.x += 1.0
	elif global_position.x > ARENA_MAX_X - 1.4:
		edge.x -= 1.0
	if global_position.z < ARENA_MIN_Z + 1.4:
		edge.z += 1.0
	elif global_position.z > ARENA_MAX_Z - 1.4:
		edge.z -= 1.0
	velocity.x = (dir.x * approach + strafe.x + edge.x) * move_speed
	velocity.z = (dir.z * approach + strafe.z + edge.z) * move_speed
	if flat.length_squared() > 0.01:
		rotation.y = atan2(dir.x, dir.z)


func _try_attacks(dist: float, from_hiding: bool) -> bool:
	if _attack_wait > 0.0:
		return false
	if _roll_wait <= 0.0 and dist > 1.8 and dist <= ROLL_RANGE and is_on_floor():
		_roll_mortar()
		_roll_wait = ROLL_COOLDOWN
		_attack_wait = ATTACK_GAP
		return true
	if _bottle_wait <= 0.0 and dist > 3.0 and dist <= BOTTLE_RANGE \
			and (from_hiding or has_line_of_sight()):
		_throw_bottles()
		_bottle_wait = BOTTLE_COOLDOWN
		_attack_wait = ATTACK_GAP
		return true
	return false


func _nearest_clean_pad() -> int:
	var best := -1
	var best_gap := 1.0e9
	for i in clean_pads.size():
		var pad: Vector3 = clean_pads[i]
		var gap := Vector2(pad.x - global_position.x, pad.z - global_position.z).length()
		if gap < best_gap:
			best_gap = gap
			best = i
	return best


func _begin_hide() -> void:
	_hidden_phase = true
	_heal_pad = -1
	_hide_wp = 0
	if _statues_standing() == 0:
		# She broke the garden statues already: there is nothing left to hide behind.
		_heading_hide = false
		return
	_heading_hide = true
	GameState.toast.emit("The Stone Doctor hides behind the garden statues! Soften them with Green and break them to reach him.")


func _think_hide_approach() -> void:
	## He walks round to the north wall by the open east side and steps in behind the
	## three garden statues.
	var goal := HIDE_SPOT
	if _hide_wp == 0:
		goal = HIDE_GATE
		if _flat_gap(goal) < 0.9:
			_hide_wp = 1
	elif _hide_wp == 1:
		goal = HIDE_SIDE
		if _flat_gap(goal) < 0.9:
			_hide_wp = 2
	var to_goal := Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z)
	if _hide_wp >= 2 and to_goal.length() < 0.7:
		_heading_hide = false
		velocity.x = 0.0
		velocity.z = 0.0
		if _statues_standing() > 0:
			_hiding = true
			GameState.toast.emit("The garden statues shield him! Soften them with Green, then break them.")
		return
	if to_goal.length() > 0.05:
		var step := to_goal.normalized()
		velocity.x = step.x * move_speed * 1.2
		velocity.z = step.z * move_speed * 1.2
		rotation.y = atan2(step.x, step.z)


func _roll_mortar() -> void:
	## Shove the stone mortar across the floor toward her. It bounces off walls and
	## hurts her once if it touches her.
	if player == null or not is_instance_valid(player):
		return
	var dir := player.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3(0.0, 0.0, 1.0)
	dir = dir.normalized()
	var origin := global_position + dir * 1.05
	MortarRoll.spawn(get_parent(), origin, dir, ROLL_SPEED, player)
	DestructionManager.throw_stone(global_position + Vector3.UP * (1.0 * BODY_SCALE))
	_hit_flash = 0.08


func _throw_bottles() -> void:
	## Three glass pill bottles arcing toward her: one on her, one on either side.
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector3.UP * (1.15 * BODY_SCALE)
	var target := player.global_position + Vector3.UP * 0.35
	var line := target - global_position
	line.y = 0.0
	if line.length_squared() < 0.0001:
		line = Vector3(0.0, 0.0, 1.0)
	var side := Vector3(-line.z, 0.0, line.x).normalized()
	for offset in [-BOTTLE_SPREAD, 0.0, BOTTLE_SPREAD]:
		var spot: Vector3 = target + side * float(offset)
		var shot := SpellResolver.lob_velocity(origin, spot, PROJECTILE_GRAVITY, BOTTLE_SPEED)
		GlassBottle.throw(get_parent(), origin, shot, player)
	DestructionManager.throw_stone(origin)
	_hit_flash = 0.08


func _soften_armour() -> void:
	armour_softened = true
	DestructionManager.spawn_flash(global_position + Vector3.UP * (1.3 * BODY_SCALE),
		Color(0.62, 0.92, 0.52), 0.45)
	DestructionManager.spawn_debris(global_position + Vector3.UP * (1.2 * BODY_SCALE),
		STONE, 8, 0.9)
	if not _soften_hint_shown:
		_soften_hint_shown = true
		GameState.toast.emit("Green softens the Stone Doctor's armour! Soft stone breaks faster.")


func hit_multiplier(info: DamageInfo) -> float:
	## Hard stone armour turns most of a hit away. Green softens it with one hit, and
	## then every hit lands much harder; Green hits land hardest of all.
	var green := info != null and info.element == SpellSpec.Glitter.GREEN
	if armour_softened:
		return SOFT_ARMOUR_GREEN if green else SOFT_ARMOUR_OTHER
	return HARD_ARMOUR_GREEN if green else HARD_ARMOUR_OTHER


func take_hit(info: DamageInfo) -> void:
	if dead:
		return
	if _shielded():
		# The garden statues stand between her and him: the hit does nothing.
		_hit_flash = 0.09
		DestructionManager.thunk(global_position + Vector3.UP * (1.2 * BODY_SCALE))
		if not _shield_hint_shown:
			_shield_hint_shown = true
			GameState.toast.emit("The garden statues block her hits! Soften them with Green, then break them.")
		return
	var was_soft := armour_softened
	var green_hit := info != null and info.element == SpellSpec.Glitter.GREEN
	super.take_hit(info)
	if dead:
		return
	if green_hit and not was_soft:
		_soften_armour()
	if _hiding and _statues_standing() == 0:
		_hiding = false
		GameState.toast.emit("The garden statues are broken — the Stone Doctor is open to attack!")


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _return_home() -> void:
	## Walk back to the middle of the ward. At home his armour hardens and he heals.
	_heal_pad = -1
	_heading_hide = false
	_hiding = false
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
	_roll_wait = 2.0
	_bottle_wait = 1.4
	if hp < max_hp or wet > 0.0 or burning > 0.0 or poisoned > 0.0 or frozen > 0.0 \
			or stunned > 0.0 or toading > 0.0 or armour_softened or _hidden_phase:
		hp = max_hp
		wet = 0.0
		burning = 0.0
		poisoned = 0.0
		frozen = 0.0
		stunned = 0.0
		toading = 0.0
		_hidden_phase = false
		_hide_wp = 0
		armour_softened = false
		if _wet_mark != null:
			_wet_mark.visible = false
		if _sick_mark != null:
			_sick_mark.visible = false
		_set_tint(_tint)


func has_line_of_sight() -> bool:
	if player == null:
		return false
	var from := global_position + Vector3.UP * (1.2 * BODY_SCALE)
	var to := player.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	_heal_pad = -1
	_heading_hide = false
	_hiding = false
	defeated.emit()
	super._defeat(info)
