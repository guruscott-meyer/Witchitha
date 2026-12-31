class_name BaseMonster extends CharacterBody3D
## §8.3: every monster is a transformed townsperson. Nothing dies — a defeated monster
## turns back into a person who goes home, and the one exception is Toad, which is a
## choice she makes and which stays a toad for the rest of the run.
##
## Toad is a twist with two steps. A Toad hit that kills turns the monster into a toad
## at once. A Toad hit that leaves it alive starts green smoke, and a later killing
## blow of any kind then makes the toad. A monster that is not smoking and was not
## killed by a Toad hit is unaffected: he turns back into a person. The smoke is the
## tell, so she gets to see it coming. It sits alongside burn, freeze, stun and poison
## rather than replacing them.

const GRAVITY := 26.0
## A monster with a home spot walks back to it if it falls out of the world.
const FALL_LIMIT := -10.0
const BURN_DPS := 7.0
const TOAD_SMOKE_TIME := 8.0
const TOAD_SMOKE_TICK := 0.18
const TOAD_SMOKE_COLOUR := Color(0.45, 0.9, 0.4)
## The mesh names that make up a monster's overalls. They take the affinity colour.
const OVERALL_PARTS := [&"Shorts", &"HipShorts", &"Bib", &"Pocket", &"StrapLeft", &"StrapRight", &"BibStrap", &"LooseStrap"]
## The pocket is this much darker than the rest of the overalls.
const POCKET_SHADE := 0.15
## The status drops over a monster's head: one colour for each status.
const MARK_SIZE := 0.11
const MARK_GAP := 0.22
const BURN_MARK := Color(1.0, 0.55, 0.2)
const SICK_MARK := Color(0.62, 0.92, 0.4)
const FREEZE_MARK := Color(0.65, 0.88, 1.0)
const STUN_MARK := Color(1.0, 0.92, 0.35)
## Bosses are hard to hold: freeze and stun last this much of the full time on them.
const BOSS_CONTROL_SCALE := 0.35

var hp := 30.0
var max_hp := 30.0
var move_speed := 2.4
var tags: Array = []
## The element his overalls match, or ReactionTable.AFFINITY_NONE for white overalls.
var affinity := ReactionTable.AFFINITY_NONE
## The chance of rolling an elemental affinity when he spawns. Zero keeps him in white.
var affinity_chance := 0.0
## Monsters in overalls show their affinity on the cloth and use the affinity damage table.
var wears_overalls := false
var player: Girl
## Where he goes back to if he falls below FALL_LIMIT. has_return_spot false turns it off.
var has_return_spot := false
var return_spot := Vector3.ZERO

var burning := 0.0
var frozen := 0.0
var stunned := 0.0
var poisoned := 0.0
## Seconds of green smoke left. Any killing blow while this is above zero is a toad.
var toading := 0.0
## Seconds of wetness left from a puddle. A Yellow hit on a wet monster does double.
var wet := 0.0

var dead := false
var _hit_flash := 0.0
## The creature's look comes from a .tscn: `_scene_root` is that scene, `_anim` its main
## AnimationPlayer. Meshes with "base_colour" metadata are the ones a hit flash tints.
var _scene_root: Node3D
var _anim: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _tint := Color.WHITE
var _burn_tick := 0.0
var _slow_tick := 0.0
var _toad_smoke_tick := 0.0
var _was_flashing := false
## A blue disc under his feet while a puddle keeps him wet.
var _wet_mark: MeshInstance3D
## A coloured drop over his head for each status he has. Sick keeps the middle drop
## and the others sit beside it, so a boss that moves _sick_mark carries all of them.
var _sick_mark: MeshInstance3D
var _burn_mark: MeshInstance3D
var _stun_mark: MeshInstance3D
var _freeze_mark: MeshInstance3D


func _ready() -> void:
	add_to_group("monster")
	collision_layer = Grey.LAYER_MONSTER
	collision_mask = Grey.LAYER_WORLD
	hp = max_hp
	if wears_overalls and affinity_chance > 0.0:
		affinity = ReactionTable.roll_affinity(affinity_chance)
	player = get_tree().get_first_node_in_group("player") as Girl
	_build()
	_wet_mark = Grey.mesh_cylinder(self, Vector3(0.0, 0.04, 0.0), 0.38, 0.02, Color(0.45, 0.72, 0.9))
	_wet_mark.visible = false
	# The drops sit clear of his head: the highest point of his look plus the drop
	# radius. A goblin's head reaches past 1.0, so a fixed height hid the drop in it.
	var mark_y := _visual_top() + MARK_SIZE * 2.0
	_sick_mark = Grey.mesh_sphere(self, Vector3(MARK_GAP * 0.5, mark_y, 0.0), MARK_SIZE, SICK_MARK)
	_sick_mark.material_override = Grey.mat(SICK_MARK, true, 0.8)
	_burn_mark = Grey.mesh_sphere(self, Vector3(MARK_GAP * 1.5, mark_y, 0.0), MARK_SIZE, BURN_MARK)
	_burn_mark.material_override = Grey.mat(BURN_MARK, true, 0.9)
	_stun_mark = Grey.mesh_sphere(self, Vector3(-MARK_GAP * 0.5, mark_y, 0.0), MARK_SIZE, STUN_MARK)
	_stun_mark.material_override = Grey.mat(STUN_MARK, true, 0.9)
	_freeze_mark = Grey.mesh_sphere(self, Vector3(-MARK_GAP * 1.5, mark_y, 0.0), MARK_SIZE, FREEZE_MARK)
	_freeze_mark.material_override = Grey.mat(FREEZE_MARK, true, 0.9)
	_sync_marks()
	# toads are capped separately and update slower (§14.6)
	if not is_in_group("toad"):
		set_physics_process(true)


func _build() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.22
	capsule.height = 0.8
	shape.shape = capsule
	shape.position.y = 0.4
	add_child(shape)


func _use_visual(scene: PackedScene) -> Node3D:
	## Add a creature's .tscn look under this body and hook up its tintable meshes and
	## main AnimationPlayer. Returns the scene's "Visual" node (the scaled body root).
	var root := scene.instantiate() as Node3D
	add_child(root)
	_scene_root = root
	_anim = root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if wears_overalls and StringName(mi.name) in OVERALL_PARTS:
			register_mesh(mi, _overall_colour(StringName(mi.name)))
		elif mi.has_meta("base_colour"):
			register_mesh(mi, mi.get_meta("base_colour"))
	if not _meshes.is_empty():
		_set_tint(_tint)
	return root.get_node_or_null("Visual") as Node3D


func _overall_colour(part: StringName) -> Color:
	## The overalls take the colour of the affinity, or white when he has none.
	var colour := ReactionTable.affinity_colour(affinity)
	if part == &"Pocket":
		return colour.darkened(POCKET_SHADE)
	return colour


func _visual_top() -> float:
	## The highest point of his look above his feet. Status drops sit above this, so
	## they never hide inside his head.
	var top := 0.8
	if _scene_root == null:
		return top
	for node in _scene_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var box := mi.mesh.get_aabb()
		for corner in 8:
			var at: Vector3 = mi.global_transform * box.get_endpoint(corner)
			top = maxf(top, at.y - global_position.y)
	return top


func _sync_marks() -> void:
	## One coloured drop over his head for each status he has: orange for burn, green
	## for sick, light blue for frozen and yellow for stunned. The drops sit beside the
	## sick drop and follow its height and size, so a boss's drops grow with him.
	if _sick_mark == null:
		return
	# A dead monster or one that turned into a toad shows no drop at all.
	var alive := not dead
	_sick_mark.visible = alive and poisoned > 0.0
	var lift: Vector3 = _sick_mark.position
	var grow: Vector3 = _sick_mark.scale
	if _burn_mark != null:
		_burn_mark.position = Vector3(lift.x + MARK_GAP * grow.x, lift.y, lift.z)
		_burn_mark.scale = grow
		_burn_mark.visible = alive and burning > 0.0
	if _stun_mark != null:
		_stun_mark.position = Vector3(lift.x - MARK_GAP * grow.x, lift.y, lift.z)
		_stun_mark.scale = grow
		_stun_mark.visible = alive and stunned > 0.0
	if _freeze_mark != null:
		_freeze_mark.position = Vector3(lift.x - MARK_GAP * 2.0 * grow.x, lift.y, lift.z)
		_freeze_mark.scale = grow
		_freeze_mark.visible = alive and frozen > 0.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	if has_return_spot and global_position.y < FALL_LIMIT:
		global_position = return_spot + Vector3.UP * 0.1
		velocity = Vector3.ZERO
		return

	_update_statuses(delta)

	if frozen > 0.0 or stunned > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	# Sick slows his clock and his feet: timers, walk pace and wind-ups all run on it.
	var pace := status_pace()
	_think(delta * pace)
	velocity.x *= pace
	velocity.z *= pace
	move_and_slide()

	_hit_flash = maxf(_hit_flash - delta, 0.0)
	var flashing := _hit_flash > 0.0
	if flashing != _was_flashing:
		_was_flashing = flashing
		_set_tint(_tint)


func control_scale() -> float:
	## Bosses are hard to hold: freeze and stun last much less on them.
	if is_in_group("boss") or "boss" in tags:
		return BOSS_CONTROL_SCALE
	return 1.0


func status_pace() -> float:
	## How fast his movement and attack timers run. Sick slows both.
	return ReactionTable.SICK_SCALE if poisoned > 0.0 else 1.0


func _think(_delta: float) -> void:
	pass


func _update_statuses(delta: float) -> void:
	if toading > 0.0:
		toading -= delta
		_toad_smoke_tick -= delta
		if _toad_smoke_tick <= 0.0:
			_toad_smoke_tick = TOAD_SMOKE_TICK
			_smoke_puff()
	if wet > 0.0:
		wet -= delta
		if wet <= 0.0:
			wet = 0.0
			if _wet_mark != null:
				_wet_mark.visible = false
	if burning > 0.0:
		burning -= delta
		_burn_tick -= delta
		if _burn_tick <= 0.0:
			_burn_tick = 0.4
			hp -= BURN_DPS * 0.4
			DestructionManager.spawn_flash(global_position + Vector3.UP * 0.5, Color(0.95, 0.45, 0.2), 0.12)
			if hp <= 0.0:
				_defeat(null)
				return
	if frozen > 0.0:
		frozen -= delta
	if stunned > 0.0:
		stunned -= delta
	if poisoned > 0.0:
		poisoned -= delta
		if poisoned <= 0.0:
			poisoned = 0.0
	_sync_marks()


func attack_status(fallback: Dictionary = {}) -> Dictionary:
	## The status his attacks carry: his affinity's status, or the fallback when he has none.
	if affinity != ReactionTable.AFFINITY_NONE:
		return ReactionTable.monster_status(affinity)
	return fallback


func attack_element() -> int:
	## The colour his attacks carry for her affinity: his overall colour, or Silver
	## for the plain blow of white overalls.
	if affinity != ReactionTable.AFFINITY_NONE:
		return affinity
	return SpellSpec.Glitter.SILVER


func hit_multiplier(_info: DamageInfo) -> float:
	## A shield or a shell turns part of a hit away. Most monsters take all of it.
	return 1.0


func take_hit(info: DamageInfo) -> void:
	if dead:
		return
	var toad_hit := info.toad
	var multiplier := ReactionTable.monster_multiplier(info.element, tags)
	if wears_overalls:
		multiplier *= ReactionTable.affinity_multiplier(affinity, info.element)
	if frozen > 0.0:
		# a frozen monster shatters on the next hit (§5.1)
		multiplier *= 2.0
	if info.element == SpellSpec.Glitter.YELLOW and wet > 0.0:
		# A puddle soaks him and the lightning carries: double damage.
		multiplier *= 2.0
	multiplier *= hit_multiplier(info)
	hp -= info.amount * multiplier
	_hit_flash = 0.09
	DestructionManager.monster_hit(global_position + Vector3.UP * 0.5, info.amount >= 20.0)

	var froze_now := false
	var sick_now := false
	var burn_now := false
	for key in info.status.keys():
		if ReactionTable.affinity_immune_status(affinity, key):
			# A colour affinity shrugs off the status of its own colour.
			continue
		var value: float = info.status[key]
		match key:
			"burn":
				burning = maxf(burning, value)
				burn_now = true
			"freeze":
				frozen = maxf(frozen, value * control_scale())
				froze_now = true
			"stun":
				stunned = maxf(stunned, value * control_scale())
			"poison":
				poisoned = maxf(poisoned, value)
				sick_now = true
	_sync_marks()
	if froze_now and not GameState.blue_freeze_hint_shown:
		GameState.blue_freeze_hint_shown = true
		GameState.toast.emit("Frozen monsters take double from the next hit!")
	if sick_now:
		if not GameState.sick_hint_shown:
			GameState.sick_hint_shown = true
			GameState.toast.emit("Sick monsters move slower and attack less often!")
	if burn_now and not GameState.red_burn_hint_shown:
		GameState.red_burn_hint_shown = true
		GameState.toast.emit("Burning monsters keep taking damage!")

	if info.element == SpellSpec.Glitter.BLUE:
		_set_tint(Color(0.6, 0.85, 1.0))
	elif info.element == SpellSpec.Glitter.GREEN:
		_set_tint(Color(0.6, 0.9, 0.45))
	elif info.element == SpellSpec.Glitter.RED:
		_set_tint(Color(0.95, 0.6, 0.4))

	if hp <= 0.0:
		_defeat(info)
	elif toad_hit:
		# The hit did not kill, so it starts the smoke. Refreshed rather than stacked:
		# the smoke is a window, not a counter.
		toading = TOAD_SMOKE_TIME


func apply_wet(seconds: float) -> bool:
	## A puddle soaks him. Returns true when he was dry before, so the hint shows once.
	var was_dry := wet <= 0.0
	wet = maxf(wet, seconds)
	if _wet_mark != null:
		_wet_mark.visible = true
	return was_dry


func apply_poison(seconds: float) -> bool:
	## Sick air soaks into him. Returns true when he was well before, so the hint shows once.
	## Green overalls shrug off poison, as they shrug off a Green hit's sickness.
	if ReactionTable.affinity_immune_status(affinity, "poison"):
		return false
	var was_well := poisoned <= 0.0
	poisoned = maxf(poisoned, seconds)
	_sync_marks()
	return was_well


func _defeat(info: DamageInfo) -> void:
	if dead:
		return
	dead = true
	_sync_marks()
	remove_from_group("monster")
	# Either ending pays: loot lands where he stood. A boss pays a full reward.
	DestructionManager.drop_monster_loot(global_position, is_in_group("boss"))
	# Only this monster's own smoke or the killing hit's own Toad twist makes a toad.
	# A smoking neighbour never changes what happens to him.
	var death_toad := toading > 0.0 or (info != null and info.toad)
	toading = 0.0
	if death_toad:
		Toad.spawn(get_parent(), global_position)
		# The croak marks the change, so the player hears who the toad used to be.
		DestructionManager.croak(global_position + Vector3.UP * 0.2)
		GameState.note_toad()
		GameState.toast.emit("Toad. He'll be like that a while.")
		_alert_cowards()
	else:
		_spawn_person()
		DestructionManager.uncursed(global_position)
		GameState.note_monster_uncursed()
	queue_free()


func _smoke_puff() -> void:
	var at := global_position + Vector3.UP * 0.45 + Vector3(
		SeedRNG.randf_range(-0.22, 0.22),
		SeedRNG.randf_range(0.0, 0.35),
		SeedRNG.randf_range(-0.22, 0.22))
	DestructionManager.spawn_smoke(at, TOAD_SMOKE_COLOUR)


func _alert_cowards() -> void:
	## Goblins are cowardly when a neighbour is toaded (§8.3).
	for node in get_tree().get_nodes_in_group("monster"):
		if node.has_method("scare"):
			if node.global_position.distance_to(global_position) < 12.0:
				node.scare()


func _spawn_person() -> void:
	var person := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.18
	capsule.height = 0.8
	person.mesh = capsule
	person.material_override = Grey.mat(Color(0.9, 0.8, 0.7))
	get_parent().add_child(person)
	person.global_position = global_position + Vector3.UP * 0.4
	person.rotation = Vector3(0, SeedRNG.randf_range(0, TAU), 0)
	var tween := person.create_tween()
	tween.tween_property(person, "scale", Vector3(0.6, 0.6, 0.6), 0.5)
	tween.parallel().tween_property(person, "position", person.position + Vector3.UP * 0.9, 0.6)
	tween.tween_property(person, "transparency", 1.0, 0.4)
	tween.tween_callback(person.queue_free)


func _set_tint(colour: Color) -> void:
	for mi in _meshes:
		if is_instance_valid(mi):
			mi.material_override = Grey.mat(colour if _hit_flash > 0.0 else _base_colour_for(mi))


func _base_colour_for(mi: MeshInstance3D) -> Color:
	return mi.get_meta("base_colour", _tint)


func register_mesh(mi: MeshInstance3D, colour: Color) -> void:
	mi.set_meta("base_colour", colour)
	_meshes.append(mi)
	_tint = colour
