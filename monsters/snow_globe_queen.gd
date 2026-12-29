class_name SnowGlobeQueen extends BaseMonster
## The second boss: the Snow Globe Queen of the winter market. She is a tall witch in
## a gown shaped like a snow globe: a ceramic base and a glass globe skirt edged with
## glass shards and ceramic plates, a ceramic bodice, and a tall glass staff.
##
## Her dress is glass and ceramic, so Blue breaks her gown piece by piece as the fight
## goes on, and every other colour does half damage. She fights in two steps:
## - She raises her glass staff and freezes parts of the square: three rings of ice
##   grow on the floor, then burst and hurt her if she stands in them.
## - Break a glass lantern or a ceramic pot near her and freezing water splashes over
##   her, freezing her. A frozen boss takes double from the next hit. When a Blue hit
##   lands on her while she is frozen, it does double, the freeze breaks, and she
##   slides away and gets ready to freeze the square again.
##
## Metal and stone stalls in the square are not hers to break with Blue: they stay as
## cover and as walls she must move around. If she leaves the square, the Queen glides
## home and her gown reforms to full hearts. When she falls, the fight is won.

signal defeated

const SCENE := preload("res://scenes/creatures/snow_globe_queen.tscn")

const BOSS_HP := 900.0
const BOSS_SPEED := 2.3
## The Queen is tall and slender, so she towers over the goblins.
const BODY_SCALE := 1.25
## Every colour except Blue does only this much of its hit to her glass and ceramic gown.
const OTHER_DAMAGE_TAKEN := 0.5
const KEEP_RANGE := 7.0
## The north yard of the winter market.
const ARENA_MIN_X := -29.3
const ARENA_MAX_X := 29.3
const ARENA_MIN_Z := -29.8
const ARENA_MAX_Z := -23.15

const CAST_RANGE := 26.0
const CAST_COOLDOWN := 4.6
const CAST_RECOVER := 0.9
## How long the ice rings show before they burst.
const FREEZE_WARN := 0.95
const FREEZE_RADIUS := 2.4
## How long a burst ice ring lingers on the floor before it fades.
const FREEZE_LINGER := 1.2
## How far round a broken lantern or pot the freezing water splashes.
const SPLASH_RADIUS := 4.2
const SPLASH_HEIGHT := 2.2
const SPLASH_FREEZE := 4.0
const SLIDE_SPEED := 11.0
const SLIDE_MAX := 0.9
const DRESS_PIECES := 12

const GLASS_LIGHT := Color(0.82, 0.95, 1.0)
const CERAMIC := Color(0.86, 0.52, 0.38)
const ICE := Color(0.72, 0.92, 1.0)

var display_name := "Snow Globe Queen"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.45, 0.75, 0.95)
## The spot she glides back to when she leaves the square.
var home := Vector3.ZERO

var _visual: Node3D
var _staff: Node3D
var _staff_anim: AnimationPlayer
var _frozen_mark: Node3D
var _dress_pieces: Array[MeshInstance3D] = []
var _dress_kept := 0
var _attack_wait := 1.0
var _cast_wait := 1.8
var _wobble := 0.0
var _sliding := false
var _slide_time := 0.0
var _slide_length := 0.0
var _slide_dir := Vector3.ZERO
var _patches: Array[Dictionary] = []
var _splash_hint_shown := false
## The goblin henchmen that come out while she lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	tags = ["boss", "snow_globe_queen"]
	add_to_group("boss")
	_henchmen = BossHenchmen.new()
	_henchmen.set_arena(ARENA_MIN_X, ARENA_MAX_X, ARENA_MIN_Z, ARENA_MAX_Z)
	if _wet_mark != null:
		_wet_mark.scale = Vector3(2.2, 1.0, 2.2)
	if _sick_mark != null:
		_sick_mark.position.y = 3.05
		_sick_mark.scale = Vector3(1.6, 1.6, 1.6)
	if home == Vector3.ZERO:
		home = global_position


func _build() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38 * BODY_SCALE
	capsule.height = 1.9 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_visual = _use_visual(SCENE)
	_staff = _visual.get_node("Staff") as Node3D
	_frozen_mark = _scene_root.get_node("Frozen") as Node3D
	_staff_anim = _scene_root.get_node("StaffPlayer") as AnimationPlayer
	_dress_pieces.clear()
	for node in _scene_root.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta("dress_piece"):
			_dress_pieces.append(node as MeshInstance3D)
	_dress_pieces.sort_custom(_by_dress_index)
	_dress_kept = _dress_pieces.size()
	_anim.play("bob")
	_anim.speed_scale = 1.0


func _by_dress_index(a: MeshInstance3D, b: MeshInstance3D) -> bool:
	return int(a.get_meta("dress_index", 0)) < int(b.get_meta("dress_index", 0))


func _update_statuses(delta: float) -> void:
	super._update_statuses(delta)
	if dead:
		return
	if _henchmen != null:
		_henchmen.update(delta, self)
	# The ice rings and her frozen mark keep going even while she is frozen or stunned.
	_update_patches(delta)
	_sync_frozen_mark()


func _sync_frozen_mark() -> void:
	if _frozen_mark != null:
		_frozen_mark.visible = frozen > 0.0 and not dead


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if _sliding:
		_slide_time += delta
		velocity.x = _slide_dir.x * SLIDE_SPEED
		velocity.z = _slide_dir.z * SLIDE_SPEED
		if _slide_time >= _slide_length or _slide_time > SLIDE_MAX \
				or (is_on_wall() and _slide_time > 0.08):
			_end_slide()
		return

	_attack_wait = maxf(_attack_wait - delta, 0.0)
	_cast_wait = maxf(_cast_wait - delta, 0.0)

	# The square is the north yard. Out of it, she loses interest and glides home.
	if not in_arena(player.global_position):
		_return_home()
		return

	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3(0.0, 0.0, 1.0)

	if _attack_wait <= 0.0 and _cast_wait <= 0.0 and dist <= CAST_RANGE:
		_cast_freeze()
		_cast_wait = CAST_COOLDOWN
		_attack_wait = CAST_RECOVER
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y = atan2(dir.x, dir.z)
		return

	# Glide: keep her distance, circle slowly, and stay inside the square.
	var approach := 0.0
	if dist < KEEP_RANGE - 1.2:
		approach = -1.0
	elif dist > KEEP_RANGE + 1.5:
		approach = 1.0
	var strafe := Vector3(-dir.z, 0.0, dir.x) * sin(_wobble) * 0.55
	_wobble += delta * 1.2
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


func henchmen_left() -> int:
	if _henchmen == null:
		return 0
	return _henchmen.live_count()


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _return_home() -> void:
	## Glide back to the middle of the square. At home her gown reforms and she heals.
	_clear_patches()
	_sliding = false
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
	_cast_wait = 1.8
	if _staff_anim != null:
		_staff_anim.stop()
	if _staff != null:
		_staff.position = Vector3(0.54, 0.0, 0.2)
		_staff.rotation = Vector3.ZERO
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
		if _sick_mark != null:
			_sick_mark.visible = false
		_reform_dress()
		_sync_frozen_mark()


func _reform_dress() -> void:
	for piece in _dress_pieces:
		if piece != null and is_instance_valid(piece):
			piece.visible = true
	_dress_kept = _dress_pieces.size()


func dress_pieces_left() -> int:
	return _dress_kept


func _cast_freeze() -> void:
	## Raise the glass staff and mark parts of the square. After a beat the ice rings
	## burst, and anything standing in one takes a hit.
	if player == null or not is_instance_valid(player):
		return
	if _staff_anim != null:
		_staff_anim.play("raise")
	if _staff != null:
		DestructionManager.spawn_flash(_staff.to_global(Vector3(0.0, 2.56, 0.0)), GLASS_LIGHT, 0.35)
	var target := player.global_position
	var line := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if line.length_squared() < 0.01:
		line = Vector3(0.0, 0.0, 1.0)
	line = line.normalized()
	var side := Vector3(-line.z, 0.0, line.x)
	var spots: Array[Vector3] = [
		target,
		target + side * 3.2,
		target - side * 3.2,
	]
	for spot in spots:
		_add_patch(_clamp_to_arena(spot))
	while _patches.size() > 9:
		var old: Dictionary = _patches.pop_front()
		var old_node: Node3D = old.get("node")
		if old_node != null and is_instance_valid(old_node):
			old_node.queue_free()


func _clamp_to_arena(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, ARENA_MIN_X + 1.2, ARENA_MAX_X - 1.2),
		0.04,
		clampf(point.z, ARENA_MIN_Z + 1.2, ARENA_MAX_Z - 1.2))


func _add_patch(pos: Vector3) -> void:
	if get_parent() == null:
		return
	var node := Node3D.new()
	node.position = pos
	get_parent().add_child(node)
	var glow := Grey.mat(ICE, true, 0.7)
	var disc := Grey.mesh_cylinder(node, Vector3.ZERO, FREEZE_RADIUS, 0.02, ICE)
	disc.material_override = glow
	var core := Grey.mesh_cylinder(node, Vector3(0.0, 0.004, 0.0), FREEZE_RADIUS * 0.55, 0.02, GLASS_LIGHT)
	core.material_override = Grey.mat(GLASS_LIGHT, true, 0.9)
	node.scale = Vector3(0.35, 1.0, 0.35)
	_patches.append({
		"node": node,
		"pos": pos,
		"age": -FREEZE_WARN,
		"burst": false,
		"left": FREEZE_LINGER,
	})


func _update_patches(delta: float) -> void:
	for i in range(_patches.size() - 1, -1, -1):
		var patch: Dictionary = _patches[i]
		var node: Node3D = patch.get("node")
		patch["age"] = float(patch.get("age", 0.0)) + delta
		var age: float = patch["age"]
		if age < 0.0:
			if node != null and is_instance_valid(node):
				var k := clampf(1.0 + age / FREEZE_WARN, 0.0, 1.0)
				var grow := 0.35 + 0.65 * k
				node.scale = Vector3(grow, 1.0, grow)
		elif not bool(patch.get("burst", false)):
			patch["burst"] = true
			if node != null and is_instance_valid(node):
				node.scale = Vector3.ONE
			var burst_pos: Vector3 = patch.get("pos", Vector3.ZERO)
			_burst_patch(burst_pos)
		else:
			patch["left"] = float(patch.get("left", 0.0)) - delta
			if float(patch["left"]) <= 0.0:
				if node != null and is_instance_valid(node):
					node.queue_free()
				_patches.remove_at(i)


func _burst_patch(pos: Vector3) -> void:
	DestructionManager.spawn_flash(pos + Vector3.UP * 0.2, ICE, 0.5)
	DestructionManager.spawn_debris(pos + Vector3.UP * 0.15, ICE, 8, 0.8)
	if player == null or not is_instance_valid(player):
		return
	var gap := Vector2(player.global_position.x - pos.x, player.global_position.z - pos.z).length()
	if gap <= FREEZE_RADIUS and absf(player.global_position.y - pos.y) < 1.8:
		# Her freezing burst freezes the witch too.
		player.take_damage(GameState.PIECE_HP, ReactionTable.monster_status(SpellSpec.Glitter.BLUE), SpellSpec.Glitter.BLUE)


func _clear_patches() -> void:
	for patch in _patches:
		var node: Node3D = patch.get("node")
		if node != null and is_instance_valid(node):
			node.queue_free()
	_patches.clear()


func _start_slide() -> void:
	## Knock free of the ice and slide across the square, away from her.
	if player == null or not is_instance_valid(player):
		return
	_attack_wait = maxf(_attack_wait, 0.35)
	_cast_wait = minf(_cast_wait, 0.9)
	var away := signf(global_position.x - player.global_position.x)
	if is_zero_approx(away):
		away = 1.0 if SeedRNG.randf() < 0.5 else -1.0
	var target := Vector3(
		clampf(global_position.x + away * 12.0, ARENA_MIN_X + 2.0, ARENA_MAX_X - 2.0),
		global_position.y,
		clampf(global_position.z + SeedRNG.randf_range(-1.4, 1.4), ARENA_MIN_Z + 1.2, ARENA_MAX_Z - 1.2))
	var step := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if step.length() < 1.5:
		# Already against that side: slide back across the square instead.
		target.x = clampf(global_position.x - away * 12.0, ARENA_MIN_X + 2.0, ARENA_MAX_X - 2.0)
		step = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if step.length() < 0.4:
		return
	_slide_dir = step.normalized()
	_slide_length = minf(step.length() / SLIDE_SPEED, SLIDE_MAX)
	_slide_time = 0.0
	_sliding = true
	rotation.y = atan2(_slide_dir.x, _slide_dir.z)
	DestructionManager.spawn_flash(global_position + Vector3.UP * 0.6, ICE, 0.45)
	DestructionManager.spawn_debris(global_position + Vector3.UP * 0.4, ICE, 10, 1.0)


func _end_slide() -> void:
	_sliding = false
	_slide_time = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	_cast_wait = minf(_cast_wait, 1.0)


func freeze_from_splash(at: Vector3, seconds: float = SPLASH_FREEZE) -> bool:
	## Freezing water from a broken lantern or pot. True when it catches her.
	if dead:
		return false
	var gap := Vector2(global_position.x - at.x, global_position.z - at.z).length()
	if gap > SPLASH_RADIUS or absf(global_position.y - at.y) > SPLASH_HEIGHT:
		return false
	frozen = maxf(frozen, seconds)
	_sync_frozen_mark()
	DestructionManager.spawn_flash(global_position + Vector3.UP * 1.2, ICE, 0.5)
	if not _splash_hint_shown:
		_splash_hint_shown = true
		GameState.toast.emit("Frozen! Blue does double to the Snow Globe Queen while she is frozen.")
	return true


func hit_multiplier(info: DamageInfo) -> float:
	## Her gown is glass and ceramic: Blue breaks both. Every other colour does half.
	if info.element == SpellSpec.Glitter.BLUE:
		return 1.0
	return OTHER_DAMAGE_TAKEN


func _update_dress() -> void:
	## The gown is glass and ceramic. As she loses hearts, outer pieces break away.
	if _dress_pieces.is_empty():
		return
	var want := int(floor(clampf(hp / max_hp, 0.0, 1.0) * float(_dress_pieces.size())))
	while _dress_kept > want:
		_dress_kept -= 1
		var piece := _dress_pieces[_dress_kept]
		if piece == null or not is_instance_valid(piece):
			continue
		var at := piece.global_position
		piece.visible = false
		DestructionManager.spawn_flash(at, GLASS_LIGHT, 0.2)
		DestructionManager.spawn_debris(at, GLASS_LIGHT if _dress_kept % 2 == 0 else CERAMIC, 4, 0.7)


func take_hit(info: DamageInfo) -> void:
	if dead:
		return
	var was_frozen := frozen > 0.0
	var was_blue := info != null and info.element == SpellSpec.Glitter.BLUE
	super.take_hit(info)
	if dead:
		return
	_update_dress()
	_sync_frozen_mark()
	if was_frozen and was_blue:
		# The doubled Blue hit shatters the ice. She slides away, and must be frozen
		# again before Blue does double once more.
		frozen = 0.0
		_sync_frozen_mark()
		_start_slide()


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	_clear_patches()
	_sliding = false
	if _frozen_mark != null:
		_frozen_mark.visible = false
	defeated.emit()
	super._defeat(info)
