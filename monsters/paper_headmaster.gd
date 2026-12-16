class_name PaperHeadmaster extends BaseMonster
## The fourth boss: the Paper Headmaster of the school's north hall. She is a giant
## goblin teacher with glasses and a hair bun, in armour built in three layers:
## - first a layer of books and posters (paper);
## - then a layer of wooden desks;
## - and last her high-backed desk throne.
##
## She hides behind stacks of books and desks, so direct hits do nothing while her
## cover stands. The witch lights a paper trail with Red: fire spreads from prop to
## prop to the burning cover, and from there to the boss's armour. While her armour
## burns she runs across the hall, and the burn keeps hurting her; fire from burning
## props nearby, or a fresh Red hit, keeps the burn going. When it goes out she runs
## back to hide behind whatever cover is left.
##
## Metal cabinets, glass cases and stone busts never burn. They stand between the
## stage stations and break the line of fire, so each layer needs a new trail lit.
## When one layer is burned off she runs to the next station: paper, then wood, then
## her desk throne. She throws paper planes and rolls a classroom globe across the
## floor. If the witch leaves the north hall, she returns to her first station, her
## paper armour is back and she is at full hearts. When the throne is burned off, the
## fight is won.

signal defeated

const BOSS_HP := 900.0
## Three layers of 300 hearts each: paper, wood, then the desk throne.
const LAYER_HP := 300.0
const BOSS_SPEED := 2.3
const RUN_SPEED := 3.8
## She is a giant goblin teacher, bigger than the goblin kids.
const BODY_SCALE := 1.35
## The north hall arena of the school.
const ARENA_MIN_X := -29.3
const ARENA_MAX_X := 29.3
const ARENA_MIN_Z := -29.7
const ARENA_MAX_Z := -20.6
## Where she hides for each layer: paper (west), wood (east), throne (centre).
const STAGE_SPOTS := [
	Vector3(-15.0, 0.1, -27.0),
	Vector3(15.0, 0.1, -27.0),
	Vector3(0.0, 0.1, -27.1),
]
## How far to the side of a station she steps out from behind its cover.
const SIDE_OUT := 2.8
## The clear lane south of the stations and blockers, used to run and walk about.
const SOUTH_LANE_Z := -22.4
## The open strip where she runs while her armour burns.
const RUN_MIN_X := -24.0
const RUN_MAX_X := 24.0
const RUN_MIN_Z := -23.0
const RUN_MAX_Z := -21.4

## How close a burning prop must be to set her armour alight.
const FIRE_REACH := 2.8
## Fire from burning props keeps her armour burning for this long.
const TRAIL_BURN_TIME := 2.6
## Extra burn damage per second while her armour is on fire (BaseMonster adds its own).
const ARMOUR_BURN_DPS := 52.0
## Speed she uses to run back to a station or on to the next one.
const PATH_SPEED := 4.6

const ROLL_RANGE := 18.0
const ROLL_COOLDOWN := 5.2
const GLOBE_SPEED := 9.5
## The globe starts this far ahead of her along the roll line, clear of her cover.
const GLOBE_START_AHEAD := 3.2
const PLANE_RANGE := 24.0
const PLANE_COOLDOWN := 3.4
const PLANE_SPEED := 15.0
const PLANE_SPREAD := 1.2
## PaperPlane glides down at this rate; lobbed paper planes use the same gravity.
const PLANE_GRAVITY := 6.0
const ATTACK_GAP := 0.55

const SKIN := Color(0.55, 0.7, 0.42)
const SKIN_DARK := Color(0.42, 0.56, 0.32)
const EAR_INNER := Color(0.78, 0.52, 0.48)
const CLAW := Color(0.94, 0.9, 0.78)
const CARDIGAN := Color(0.4, 0.32, 0.48)
const COLLAR := Color(0.92, 0.9, 0.82)
const HAIR := Color(0.36, 0.26, 0.18)
const FRAME := Color(0.16, 0.16, 0.18)
const EYE := Color(0.95, 0.9, 0.45)
const PAPER := Color(0.92, 0.89, 0.8)
const BOOK_A := Color(0.7, 0.32, 0.28)
const BOOK_B := Color(0.3, 0.48, 0.62)
const BOOK_C := Color(0.4, 0.58, 0.36)
const BOOK_D := Color(0.78, 0.62, 0.32)
const WOOD := Color(0.56, 0.42, 0.28)
const WOOD_LIGHT := Color(0.7, 0.56, 0.38)
const THRONE := Color(0.42, 0.3, 0.2)
const TRIM := Color(0.78, 0.62, 0.3)

var display_name := "Paper Headmaster"
## The HUD boss bar takes this colour.
var bar_colour := Color(0.92, 0.48, 0.3)
## The spot she walks back to when the witch leaves the arena (the paper station).
var home := Vector3.ZERO
## 0 = paper layer, 1 = wood layer, 2 = desk throne.
var layer := 0
## The cover props for each stage: books (paper), desks (wood), the desk throne.
## The School fills this list; each entry is an Array of Destructible.
var stage_covers: Array = []

var _visual: Node3D
var _paper_parts: Array[MeshInstance3D] = []
var _wood_parts: Array[MeshInstance3D] = []
var _throne_parts: Array[MeshInstance3D] = []
var _attack_wait := 1.0
var _roll_wait := 2.0
var _plane_wait := 1.4
var _bob_phase := 0.0
## Flammable props that were burning at her last check. A prop that breaks between
## two checks still counts as fire that reached her.
var _fire_seen: Array[Destructible] = []
var _hiding := true
var _running := false
var _transitioning := false
var _returning := false
var _going_home := false
var _run_wp := 0
var _run_wait := 0.0
var _run_target := Vector3.ZERO
var _path: Array[Vector3] = []
var _shield_hint_shown := false
var _burn_hint_shown := false
## The goblin henchmen that come out while she lives.
var _henchmen: BossHenchmen


func _ready() -> void:
	super._ready()
	max_hp = BOSS_HP
	hp = BOSS_HP
	move_speed = BOSS_SPEED
	tags = ["boss", "paper_headmaster"]
	add_to_group("boss")
	_henchmen = BossHenchmen.new()
	_henchmen.set_arena(ARENA_MIN_X, ARENA_MAX_X, ARENA_MIN_Z, ARENA_MAX_Z)
	if _wet_mark != null:
		_wet_mark.scale = Vector3(2.4, 1.0, 2.4)
	if _sick_mark != null:
		_sick_mark.position.y = 3.15
		_sick_mark.scale = Vector3(1.7, 1.7, 1.7)
	if home == Vector3.ZERO:
		var default_home: Vector3 = STAGE_SPOTS[0]
		home = default_home
	_hiding = true
	layer = 0
	_update_armour_visibility()


func _build() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45 * BODY_SCALE
	capsule.height = 1.7 * BODY_SCALE
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)
	_build_body()


func _track_piece(mi: MeshInstance3D, colour: Color, list: Array) -> MeshInstance3D:
	register_mesh(mi, colour)
	list.append(mi)
	return mi


func _build_body() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_visual.scale = Vector3.ONE * BODY_SCALE

	# Goblin legs and clawed feet.
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.25, 0.4, 0.0),
			Vector3(0.24, 0.44, 0.26), SKIN_DARK), SKIN_DARK)
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.25, 0.09, 0.08),
			Vector3(0.34, 0.18, 0.48), SKIN_DARK), SKIN_DARK)
		for toe in 3:
			Grey.mesh_box(_visual,
				Vector3(sx * 0.25 + (float(toe) - 1.0) * 0.09, 0.06, 0.34),
				Vector3(0.06, 0.07, 0.1), CLAW)

	# Teacher's cardigan down to the knees and a white collar.
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 0.85, 0.0),
		Vector3(0.72, 0.68, 0.46), CARDIGAN), CARDIGAN)
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.28, 0.0),
		Vector3(0.58, 0.44, 0.38), CARDIGAN), CARDIGAN)
	Grey.mesh_box(_visual, Vector3(0.0, 1.49, 0.2), Vector3(0.22, 0.09, 0.06), COLLAR)
	for bz in [1.12, 1.0, 0.88]:
		Grey.mesh_sphere(_visual, Vector3(0.0, bz, 0.24), 0.028, TRIM)

	# Green arms with big clawed hands.
	for side in [-1.0, 1.0]:
		var sx: float = side
		register_mesh(Grey.mesh_box(_visual, Vector3(sx * 0.48, 1.28, 0.02),
			Vector3(0.2, 0.46, 0.22), CARDIGAN), CARDIGAN)
		register_mesh(Grey.mesh_sphere(_visual, Vector3(sx * 0.48, 0.98, 0.08),
			0.16, SKIN), SKIN)
		for finger in 2:
			Grey.mesh_box(_visual, Vector3(sx * 0.48 + (float(finger) - 0.5) * 0.1, 0.88, 0.22),
				Vector3(0.05, 0.08, 0.1), CLAW)

	# Neck and a big goblin head with long pointed ears.
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.56, 0.02),
		0.1, 0.14, SKIN), SKIN)
	var head := Grey.mesh_sphere(_visual, Vector3(0.0, 1.83, 0.02), 0.27, SKIN)
	head.scale = Vector3(1.0, 0.95, 0.95)
	register_mesh(head, SKIN)
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.68, 0.13),
		Vector3(0.26, 0.14, 0.2), SKIN), SKIN)
	for side in [-1.0, 1.0]:
		var sx: float = side
		var ear_base := Vector3(sx * 0.22, 1.9, 0.0)
		var out := Vector3(0.87 * sx, 0.5, 0.0)
		var tilt := Vector3(0.0, 0.0, -sx * 1.05)
		register_mesh(Grey.mesh_cylinder(_visual, ear_base + out * 0.18,
			0.08, 0.36, SKIN, tilt, 0.0), SKIN)
		Grey.mesh_cylinder(_visual, ear_base + out * 0.17 + Vector3(0.0, 0.0, 0.035),
			0.04, 0.26, EAR_INNER, tilt, 0.0)

	# Eyes behind round dark glasses, a pointed nose and a toothy grin.
	for side in [-1.0, 1.0]:
		var sx: float = side
		var eye := Grey.mesh_sphere(_visual, Vector3(sx * 0.1, 1.87, 0.24), 0.05, EYE)
		eye.material_override = Grey.mat(EYE, true, 0.5)
		Grey.mesh_sphere(_visual, Vector3(sx * 0.1, 1.87, 0.278), 0.024, FRAME)
		Grey.mesh_cylinder(_visual, Vector3(sx * 0.1, 1.87, 0.27),
			0.095, 0.035, FRAME, Vector3(PI * 0.5, 0.0, 0.0))
		Grey.mesh_box(_visual, Vector3(sx * 0.2, 1.87, 0.14),
			Vector3(0.03, 0.03, 0.24), FRAME)
	Grey.mesh_box(_visual, Vector3(0.0, 1.87, 0.285), Vector3(0.07, 0.03, 0.03), FRAME)
	register_mesh(Grey.mesh_cylinder(_visual, Vector3(0.0, 1.79, 0.29),
		0.05, 0.14, SKIN_DARK, Vector3(PI * 0.5, 0.0, 0.0), 0.0), SKIN_DARK)
	register_mesh(Grey.mesh_box(_visual, Vector3(0.0, 1.69, 0.24),
		Vector3(0.22, 0.05, 0.04), CARDIGAN.darkened(0.3)), CARDIGAN.darkened(0.3))
	for side in [-1.0, 1.0]:
		var sx: float = side
		Grey.mesh_cylinder(_visual, Vector3(sx * 0.08, 1.68, 0.255),
			0.018, 0.06, CLAW, Vector3(PI, 0.0, 0.0), 0.0)

	# Hair bun on top with a pencil pushed through it, like a teacher's.
	register_mesh(Grey.mesh_sphere(_visual, Vector3(0.0, 2.0, -0.08), 0.16, HAIR), HAIR)
	Grey.mesh_sphere(_visual, Vector3(0.0, 2.12, -0.12), 0.11, HAIR)
	Grey.mesh_cylinder(_visual, Vector3(0.0, 2.14, -0.12), 0.026, 0.44, TRIM,
		Vector3(0.0, 0.0, PI * 0.5 - 0.25))
	Grey.mesh_cylinder(_visual, Vector3(0.21, 2.2, -0.12), 0.03, 0.07, PAPER,
		Vector3(0.0, 0.0, PI * 0.5 - 0.25), 0.0)

	# --- Layer 0: paper armour: books and posters. -------------------------------
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.27, 0.24),
		Vector3(0.68, 0.52, 0.08), PAPER), PAPER, _paper_parts)
	for i in 3:
		_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.4 - float(i) * 0.13, 0.29),
			Vector3(0.56, 0.1, 0.02), [BOOK_A, BOOK_B, BOOK_C][i]), [BOOK_A, BOOK_B, BOOK_C][i], _paper_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.76, 0.25),
		Vector3(0.62, 0.44, 0.06), BOOK_D), BOOK_D, _paper_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.76, 0.285),
		Vector3(0.44, 0.24, 0.02), PAPER), PAPER, _paper_parts)
	for side in [-1.0, 1.0]:
		var sx: float = side
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.38, 0.82, 0.02),
			Vector3(0.05, 0.42, 0.34), BOOK_B), BOOK_B, _paper_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.48, 1.55, 0.0),
			Vector3(0.3, 0.2, 0.26), BOOK_A if side < 0.0 else BOOK_C),
			BOOK_A if side < 0.0 else BOOK_C, _paper_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.48, 1.72, 0.0),
			Vector3(0.26, 0.16, 0.22), BOOK_B if side < 0.0 else BOOK_D),
			BOOK_B if side < 0.0 else BOOK_D, _paper_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.25, -0.25),
		Vector3(0.56, 0.52, 0.05), BOOK_C), BOOK_C, _paper_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.5, 0.14),
		Vector3(0.36, 0.1, 0.28), PAPER), PAPER, _paper_parts)

	# --- Layer 1: wooden desks strapped over her arms and body. ------------------
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.27, 0.28),
		Vector3(0.86, 0.56, 0.1), WOOD_LIGHT), WOOD_LIGHT, _wood_parts)
	for side in [-1.0, 1.0]:
		var sx: float = side
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.34, 1.27, 0.34),
			Vector3(0.06, 0.56, 0.04), WOOD), WOOD, _wood_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.43, 0.98, 0.03),
			Vector3(0.09, 0.5, 0.4), WOOD), WOOD, _wood_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.48, 1.2, 0.04),
			Vector3(0.26, 0.2, 0.28), WOOD_LIGHT), WOOD_LIGHT, _wood_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.3, 0.98, 0.3),
			Vector3(0.1, 0.52, 0.1), WOOD), WOOD, _wood_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.04, 0.35),
		Vector3(0.66, 0.14, 0.05), WOOD), WOOD, _wood_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.22, -0.27),
		Vector3(0.82, 0.52, 0.1), WOOD), WOOD, _wood_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.72, 0.27),
		Vector3(0.74, 0.46, 0.08), WOOD), WOOD, _wood_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.58, -0.18),
		Vector3(0.96, 0.12, 0.6), WOOD_LIGHT), WOOD_LIGHT, _wood_parts)

	# --- Layer 2: her high-backed desk throne, with gold trim and armrests. ------
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.42, -0.3),
		Vector3(0.94, 1.38, 0.14), THRONE), THRONE, _throne_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 2.16, -0.3),
		Vector3(0.62, 0.16, 0.18), TRIM), TRIM, _throne_parts)
	for ty in [2.06, 1.52]:
		_track_piece(Grey.mesh_box(_visual, Vector3(0.0, ty, -0.22),
			Vector3(0.82, 0.06, 0.04), TRIM), TRIM, _throne_parts)
	for side in [-1.0, 1.0]:
		var sx: float = side
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.52, 1.22, 0.05),
			Vector3(0.16, 0.14, 0.8), WOOD), WOOD, _throne_parts)
		_track_piece(Grey.mesh_sphere(_visual, Vector3(sx * 0.52, 1.31, 0.43),
			0.07, TRIM), TRIM, _throne_parts)
		_track_piece(Grey.mesh_box(_visual, Vector3(sx * 0.42, 1.15, 0.02),
			Vector3(0.12, 0.4, 0.12), THRONE), THRONE, _throne_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.86, 0.27),
		Vector3(0.86, 0.52, 0.09), WOOD_LIGHT), WOOD_LIGHT, _throne_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.86, 0.32),
		Vector3(0.3, 0.06, 0.04), TRIM), TRIM, _throne_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 0.68, 0.24),
		Vector3(0.74, 0.36, 0.08), THRONE), THRONE, _throne_parts)
	_track_piece(Grey.mesh_box(_visual, Vector3(0.0, 1.78, -0.22),
		Vector3(0.2, 0.26, 0.05), TRIM), TRIM, _throne_parts)


func _update_armour_visibility() -> void:
	## Each stage shows only its own layer: books and posters, then desks, then throne.
	for part in _paper_parts:
		if part != null and is_instance_valid(part):
			part.visible = layer == 0
	for part in _wood_parts:
		if part != null and is_instance_valid(part):
			part.visible = layer == 1
	for part in _throne_parts:
		if part != null and is_instance_valid(part):
			part.visible = layer == 2


func set_stage_covers(p_covers: Array) -> void:
	## The School hands over the cover props for each stage (paper, wood, throne).
	stage_covers.clear()
	for entry in p_covers:
		var group: Array[Destructible] = []
		if entry is Array:
			for node in entry:
				var prop := node as Destructible
				if prop != null:
					group.append(prop)
		stage_covers.append(group)


func layer_name() -> String:
	return ["paper", "wood", "throne"][clampi(layer, 0, 2)]


func covers_standing() -> int:
	return _cover_standing()


func _cover_standing() -> int:
	if layer < 0 or layer >= stage_covers.size():
		return 0
	var group: Array = stage_covers[layer]
	var standing := 0
	for node in group:
		var prop := node as Destructible
		if prop != null and is_instance_valid(prop) and not prop.broken \
				and not prop.is_queued_for_deletion():
			standing += 1
	return standing


func _station_spot() -> Vector3:
	var spot: Vector3 = STAGE_SPOTS[clampi(layer, 0, STAGE_SPOTS.size() - 1)]
	return spot


func _nearest_station_spot() -> Vector3:
	var best: Vector3 = STAGE_SPOTS[0]
	var best_gap := 1.0e9
	for entry in STAGE_SPOTS:
		var spot: Vector3 = entry
		var gap := _flat_gap(spot)
		if gap < best_gap:
			best_gap = gap
			best = spot
	return best


func _side_for(spot: Vector3) -> float:
	## West station steps out to the east; east station to the west; centre to the east.
	return 1.0 if spot.x <= 0.0 else -1.0


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _move_toward_flat(point: Vector3, speed: float) -> void:
	var to := Vector3(point.x - global_position.x, 0.0, point.z - global_position.z)
	if to.length_squared() < 0.0001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dir := to.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	rotation.y = atan2(dir.x, dir.z)


func _follow_path(speed: float) -> bool:
	while not _path.is_empty() and _flat_gap(_path[0]) < 0.45:
		_path.pop_front()
	if _path.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		return true
	_move_toward_flat(_path[0], speed)
	return false


func _path_to_station(target: Vector3) -> Array[Vector3]:
	## A route from wherever she is to hide behind a station: step out from behind
	## the cover, run along the clear south lane, then step back in from the side.
	var path: Array[Vector3] = []
	if global_position.z < -24.0:
		var near := _nearest_station_spot()
		var out_x := near.x + _side_for(near) * SIDE_OUT
		path.append(Vector3(out_x, 0.1, global_position.z))
		path.append(Vector3(out_x, 0.1, SOUTH_LANE_Z))
	var tx := target.x + _side_for(target) * SIDE_OUT
	path.append(Vector3(tx, 0.1, SOUTH_LANE_Z))
	path.append(Vector3(tx, 0.1, target.z))
	path.append(target)
	return path


func _shielded() -> bool:
	## While she hides behind standing cover, direct hits do nothing.
	return _hiding and not _running and not _transitioning and not _returning \
		and not _going_home and _cover_standing() > 0


func henchmen_left() -> int:
	if _henchmen == null:
		return 0
	return _henchmen.live_count()


func is_shielded() -> bool:
	return _shielded()


func is_hiding() -> bool:
	return _hiding


func is_running() -> bool:
	return _running


func _update_statuses(delta: float) -> void:
	super._update_statuses(delta)
	if dead:
		return
	if _henchmen != null:
		_henchmen.update(delta, self)
	if _visual != null:
		_bob_phase += delta * 2.4
		_visual.position.y = absf(sin(_bob_phase)) * 0.03
	# A burning armour layer keeps taking damage, on top of BaseMonster's own burn.
	if burning > 0.0:
		hp -= ARMOUR_BURN_DPS * delta
		if hp <= 0.0:
			_defeat(null)
			return
		if _check_layer():
			return
	# Burning paper and wood nearby keep her armour on fire.
	_feed_from_fire()
	if _running and burning <= 0.0:
		_end_run()


func _fire_line_clear(prop: Destructible) -> bool:
	## Metal cabinets, glass cases, stone busts and other standing things break the
	## line of fire: a ray from the burning prop to her chest must pass through air.
	var from := prop.global_position
	var to := global_position + Vector3.UP * (1.05 * BODY_SCALE)
	var query := PhysicsRayQueryParameters3D.create(from, to, Grey.LAYER_WORLD, [prop.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _feed_from_fire() -> void:
	## Any burning paper or wood prop in reach with a clear line of fire sets her
	## armour alight (or keeps it alight). Paper burns away in a single tick, so a prop
	## that was burning at the last check and broke since still counts.
	if dead or _transitioning or _going_home:
		return
	var fed := false
	var next_seen: Array[Destructible] = []
	for node in get_tree().get_nodes_in_group("breakable"):
		var prop := node as Destructible
		if prop == null or not is_instance_valid(prop) or prop.broken:
			continue
		if prop.material != SpellSpec.PropMaterial.PAPER \
				and prop.material != SpellSpec.PropMaterial.WOOD:
			continue
		if not prop.burning:
			continue
		next_seen.append(prop)
		if not fed and _fire_reaches(prop):
			fed = true
	for prop in _fire_seen:
		if fed:
			break
		if prop == null or not is_instance_valid(prop):
			continue
		if prop.burning and not prop.broken:
			continue
		if _fire_reaches(prop):
			fed = true
	_fire_seen = next_seen
	if fed:
		ignite_armour(TRAIL_BURN_TIME)


func _fire_reaches(prop: Destructible) -> bool:
	var gap := Vector2(prop.global_position.x - global_position.x,
		prop.global_position.z - global_position.z).length()
	if gap > FIRE_REACH:
		return false
	return _fire_line_clear(prop)


func ignite_armour(seconds: float = TRAIL_BURN_TIME) -> void:
	## Fire reaches her armour: it starts burning (or burns longer) and she runs.
	if dead or _transitioning or _going_home:
		return
	burning = maxf(burning, seconds)
	if not _burn_hint_shown:
		_burn_hint_shown = true
		GameState.toast.emit("Her armour is on fire! Keep the fire on her while she runs.")
	if not _running:
		_start_run()


func _check_layer() -> bool:
	## Returns true when a layer has just burned off and she starts running to the next
	## station. Layer thresholds: below 2/3 of her hearts is wood, below 1/3 is throne.
	if dead or hp <= 0.0:
		return false
	var want := 0
	if hp <= max_hp * (2.0 / 3.0):
		want = 1
	if hp <= max_hp * (1.0 / 3.0):
		want = 2
	if want <= layer:
		return false
	var old := layer
	layer = want
	_update_armour_visibility()
	_burn_off_fx(old)
	burning = 0.0
	_running = false
	_hiding = false
	_returning = false
	_going_home = false
	_transitioning = true
	var target: Vector3 = STAGE_SPOTS[clampi(layer, 0, STAGE_SPOTS.size() - 1)]
	_path = _path_to_station(target)
	if layer == 1:
		GameState.toast.emit("Her paper armour burns off! Now her wooden desks are burning.")
	else:
		GameState.toast.emit("Her wooden desks burn off! Only her desk throne is left.")
	return true


func _burn_off_fx(old_layer: int) -> void:
	var at := global_position + Vector3.UP * (1.2 * BODY_SCALE)
	var colour := PAPER if old_layer == 0 else WOOD_LIGHT
	DestructionManager.spawn_flash(at, Color(1.0, 0.55, 0.2), 0.6)
	DestructionManager.spawn_debris(at, colour, 12, 1.0)
	# Also burn off the cover props left at the old station? They are the props that
	# were on fire, so they stay as the world left them.


func _start_run() -> void:
	if dead or _transitioning or _going_home:
		return
	if _returning:
		_returning = false
		_path.clear()
	_hiding = false
	_running = true
	_run_wait = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	if _flat_gap(_station_spot()) > 3.5:
		# Caught while already out in the open: just run.
		_run_wp = 1
		_run_target = _pick_run_target()
		_run_wait = 1.1
	else:
		_run_wp = 0


func _end_run() -> void:
	## The burn went out: she runs back to hide behind the current stage's cover.
	_running = false
	if burning < 0.0:
		burning = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	_returning = true
	_going_home = false
	_path = _path_to_station(_station_spot())

func _pick_run_target() -> Vector3:
	var away_x := global_position.x
	if player != null and is_instance_valid(player):
		var side := signf(global_position.x - player.global_position.x)
		if is_zero_approx(side):
			side = 1.0 if SeedRNG.randf() < 0.5 else -1.0
		away_x += side * SeedRNG.randf_range(5.0, 9.0)
	return Vector3(clampf(away_x, RUN_MIN_X, RUN_MAX_X), 0.1,
		SeedRNG.randf_range(RUN_MIN_Z, RUN_MAX_Z))


func _think_run(delta: float) -> void:
	if burning <= 0.0:
		_end_run()
		return
	if _run_wp == 0:
		var spot := _station_spot()
		var goal := Vector3(spot.x + _side_for(spot) * SIDE_OUT, 0.1, spot.z)
		if _flat_gap(goal) < 0.5:
			_run_wp = 1
			_run_wait = 1.1
			_run_target = _pick_run_target()
		else:
			_move_toward_flat(goal, RUN_SPEED)
			return
	_run_wait -= delta
	if _run_wait <= 0.0 or _flat_gap(_run_target) < 0.8:
		_run_wait = 1.1
		_run_target = _pick_run_target()
	_move_toward_flat(_run_target, RUN_SPEED)


func _think(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_attack_wait = maxf(_attack_wait - delta, 0.0)
	_roll_wait = maxf(_roll_wait - delta, 0.0)
	_plane_wait = maxf(_plane_wait - delta, 0.0)

	# The north hall is her arena. Out of it, she loses interest and walks home.
	if not in_arena(player.global_position):
		_go_home()
		return
	if _running:
		_think_run(delta)
		return
	if _transitioning or _returning:
		if _follow_path(PATH_SPEED):
			if _transitioning:
				_transitioning = false
			else:
				_returning = false
			velocity.x = 0.0
			velocity.z = 0.0
			_hiding = true
		return

	# At her station: face the witch and throw or roll.
	var to_player := player.global_position - global_position
	var flat := Vector3(to_player.x, 0.0, to_player.z)
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3(0.0, 0.0, 1.0)
	velocity.x = 0.0
	velocity.z = 0.0
	rotation.y = atan2(dir.x, dir.z)
	_try_attacks(dist)


func _try_attacks(dist: float) -> bool:
	if _attack_wait > 0.0:
		return false
	if _roll_wait <= 0.0 and dist > 1.8 and dist <= ROLL_RANGE and is_on_floor():
		_roll_globe()
		_roll_wait = ROLL_COOLDOWN
		_attack_wait = ATTACK_GAP
		return true
	if _plane_wait <= 0.0 and dist > 2.5 and dist <= PLANE_RANGE:
		_throw_planes()
		_plane_wait = PLANE_COOLDOWN
		_attack_wait = ATTACK_GAP
		return true
	return false


func _roll_globe() -> void:
	## Roll the classroom globe across the floor toward her.
	if player == null or not is_instance_valid(player):
		return
	var dir := player.global_position - global_position
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3(0.0, 0.0, 1.0)
	dir = dir.normalized()
	var origin := global_position + dir * GLOBE_START_AHEAD
	GlobeRoll.roll(get_parent(), origin, dir, GLOBE_SPEED, player)
	DestructionManager.thunk(global_position + Vector3.UP * (0.8 * BODY_SCALE))
	_hit_flash = 0.08


func _throw_planes() -> void:
	## Three paper planes gliding toward her: one on her, one on either side.
	if player == null or not is_instance_valid(player):
		return
	var origin := global_position + Vector3.UP * (1.15 * BODY_SCALE)
	var target := player.global_position + Vector3.UP * 0.35
	var line := target - global_position
	line.y = 0.0
	if line.length_squared() < 0.0001:
		line = Vector3(0.0, 0.0, 1.0)
	var side := Vector3(-line.z, 0.0, line.x).normalized()
	for offset in [-PLANE_SPREAD, 0.0, PLANE_SPREAD]:
		var spot: Vector3 = target + side * float(offset)
		var shot := SpellResolver.lob_velocity(origin, spot, PLANE_GRAVITY, PLANE_SPEED)
		PaperPlane.throw(get_parent(), origin, shot, player)
	DestructionManager.throw_stone(origin)
	_hit_flash = 0.08


func take_hit(info: DamageInfo) -> void:
	if dead:
		return
	if _shielded():
		# Her stacks of books and desks stand in front: the hit does nothing.
		_hit_flash = 0.09
		DestructionManager.thunk(global_position + Vector3.UP * (1.2 * BODY_SCALE))
		if not _shield_hint_shown:
			_shield_hint_shown = true
			GameState.toast.emit("Her stacks of books and desks block hits! Light a paper trail with Red so the fire reaches her armour.")
		return
	super.take_hit(info)
	if dead:
		return
	if _check_layer():
		return
	if burning > 0.0 and not _running and not _transitioning and not _returning:
		_start_run()


func in_arena(point: Vector3) -> bool:
	return point.x >= ARENA_MIN_X and point.x <= ARENA_MAX_X \
		and point.z >= ARENA_MIN_Z and point.z <= ARENA_MAX_Z


func _at_home_ready() -> bool:
	return hp >= max_hp and layer == 0 and burning <= 0.0 and wet <= 0.0 \
		and poisoned <= 0.0 and frozen <= 0.0 and stunned <= 0.0 and toading <= 0.0 \
		and not _transitioning and not _returning and not _running


func _go_home() -> void:
	## The witch left the hall: walk back to the first station, put the paper armour
	## back on and heal to full hearts.
	if _flat_gap(home) < 0.8:
		velocity.x = 0.0
		velocity.z = 0.0
		if not _at_home_ready():
			_reset_home()
		_hiding = true
		return
	if not _going_home:
		_going_home = true
		_running = false
		_transitioning = false
		_returning = false
		_hiding = false
		burning = 0.0
		_path = _path_to_station(home)
	if _follow_path(PATH_SPEED):
		velocity.x = 0.0
		velocity.z = 0.0
		_going_home = false
		_reset_home()
		_hiding = true


func _reset_home() -> void:
	hp = max_hp
	wet = 0.0
	burning = 0.0
	poisoned = 0.0
	frozen = 0.0
	stunned = 0.0
	toading = 0.0
	layer = 0
	_update_armour_visibility()
	_running = false
	_transitioning = false
	_returning = false
	_going_home = false
	_hiding = true
	_path.clear()
	_attack_wait = 1.0
	_roll_wait = 2.0
	_plane_wait = 1.4
	_fire_seen.clear()
	if _wet_mark != null:
		_wet_mark.visible = false
	if _sick_mark != null:
		_sick_mark.visible = false
	_set_tint(_tint)


func scare() -> void:
	## The boss does not run when a neighbour is toaded.
	pass


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	if _henchmen != null:
		_henchmen.dismiss()
	_running = false
	_transitioning = false
	_returning = false
	_going_home = false
	_path.clear()
	_hiding = false
	defeated.emit()
	super._defeat(info)
