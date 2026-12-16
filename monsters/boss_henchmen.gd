class_name BossHenchmen extends RefCounted
## The goblin henchmen of a chapter boss. A group of goblins comes out when the boss
## wakes, and a new group comes every interval while the boss is alive, up to the cap.
## The boss drives it from _update_statuses, so a frozen or stunned boss still has its
## gang. When the boss falls, the rest of the gang turns back into townspeople.

const GROUP_SIZE := 3
## At most two groups stand at once.
const MAX_ALIVE := 6
## How long between replenishing groups, in seconds.
const GROUP_INTERVAL := 10.0
## A henchman never appears this close to her, unless no other spot is free.
const SPAWN_SAFE_GAP := 4.0
## Keep henchmen clear of the boss's feet.
const SPAWN_MIN_FROM_BOSS := 2.2
## How far apart a new group stands.
const SPOT_GAP := 1.2
const SPOT_RADIUS := 0.45
const KINDS := [
	Goblin.Kind.THROWER, Goblin.Kind.THROWER, Goblin.Kind.LID,
	Goblin.Kind.POGO, Goblin.Kind.SLINGSHOT, Goblin.Kind.SKIPPER,
]

var group_size := GROUP_SIZE
var max_alive := MAX_ALIVE
var interval := GROUP_INTERVAL

var _min_x := -29.0
var _max_x := 29.0
var _min_z := -29.0
var _max_z := -20.0
var _members: Array[Goblin] = []
var _timer := 0.0
var _started := false


func set_arena(min_x: float, max_x: float, min_z: float, max_z: float) -> void:
	_min_x = min_x
	_max_x = max_x
	_min_z = min_z
	_max_z = max_z


func update(delta: float, boss: BaseMonster) -> void:
	## Called every physics tick by the boss. The first call brings out the first group;
	## after that a replenishing group arrives each time the timer runs out.
	if boss == null or not is_instance_valid(boss) or boss.dead:
		return
	if not _started:
		_started = true
		_timer = interval
		spawn_group(boss)
		return
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = interval
	if live_count() < max_alive:
		spawn_group(boss)


func spawn_group(boss: BaseMonster) -> int:
	## Spawn a group of goblins inside the arena, up to the cap. Returns how many.
	if boss == null or not is_instance_valid(boss) or boss.dead:
		return 0
	var parent := boss.get_parent()
	if parent == null or not boss.is_inside_tree():
		return 0
	var want := mini(group_size, max_alive - live_count())
	if want <= 0:
		return 0
	var spots := _pick_spots(boss, want)
	var spawned := 0
	for spot in spots:
		var goblin := Goblin.new()
		goblin.kind = int(KINDS[SeedRNG.randi_range(0, KINDS.size() - 1)])
		parent.add_child(goblin)
		goblin.global_position = spot
		goblin.add_to_group("boss_henchman")
		goblin.throw_timer = SeedRNG.randf_range(1.4, 2.6)
		goblin.throw_cooldown = SeedRNG.randf_range(2.8, 4.0)
		_members.append(goblin)
		spawned += 1
	return spawned


func live_count() -> int:
	## How many henchmen still stand.
	var live: Array[Goblin] = []
	for goblin in _members:
		if goblin != null and is_instance_valid(goblin) and not goblin.dead \
				and not goblin.is_queued_for_deletion():
			live.append(goblin)
	_members = live
	return _members.size()


func members() -> Array[Goblin]:
	live_count()
	return _members


func dismiss() -> void:
	## The boss has fallen: the rest of the gang turns back into townspeople.
	for goblin in _members:
		if goblin != null and is_instance_valid(goblin) and not goblin.dead \
				and not goblin.is_queued_for_deletion():
			goblin._defeat(null)
	_members.clear()
	_started = false
	_timer = 0.0


func _pick_spots(boss: BaseMonster, count: int) -> Array[Vector3]:
	## Find clear floor spots in the arena, away from her and the boss.
	var chosen: Array[Vector3] = []
	var player_pos := Vector3.ZERO
	var has_player := boss.player != null and is_instance_valid(boss.player)
	if has_player:
		player_pos = boss.player.global_position
	var space: PhysicsDirectSpaceState3D = null
	if boss.is_inside_tree():
		space = boss.get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = SPOT_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.collision_mask = Grey.LAYER_WORLD
	query.collide_with_bodies = true
	var attempts := 0
	while chosen.size() < count and attempts < 90:
		attempts += 1
		var x := SeedRNG.randf_range(_min_x + 1.2, _max_x - 1.2)
		var z := SeedRNG.randf_range(_min_z + 1.2, _max_z - 1.2)
		var spot := Vector3(x, 0.1, z)
		if Vector2(x - boss.global_position.x, z - boss.global_position.z).length() < SPAWN_MIN_FROM_BOSS:
			continue
		if has_player and Vector2(x - player_pos.x, z - player_pos.z).length() < SPAWN_SAFE_GAP:
			continue
		var clear := true
		for other in chosen:
			if other.distance_to(spot) < SPOT_GAP:
				clear = false
				break
		if not clear:
			continue
		if space != null:
			query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.6)
			if not space.intersect_shape(query, 1).is_empty():
				continue
		chosen.append(spot)
	while chosen.size() < count:
		# Fallback: a ring around the boss, inside the arena.
		var angle := TAU * float(chosen.size()) / float(maxi(count, 1)) + 0.7
		var fx := clampf(boss.global_position.x + cos(angle) * 2.5, _min_x + 1.0, _max_x - 1.0)
		var fz := clampf(boss.global_position.z + sin(angle) * 2.5, _min_z + 1.0, _max_z - 1.0)
		chosen.append(Vector3(fx, 0.1, fz))
	return chosen
