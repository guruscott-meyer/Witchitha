class_name SpellCaster extends Node3D
## §5.6 potion casting. The spell comes from her book, so the bottle she holds and
## the spell she casts always match. Left click to fire.
## A spell flies along the camera heading: it rises when the camera looks up, and it
## levels off when the camera looks down, so the aim never falls on her feet. A target
## near that line wins the aim. The reticle marks the thing the click will hit.
## Left click swings the wand instead when a goblin or prop is in reach. That swing
## costs no glitter, so a close prop never calls for a spell.

signal selection_changed
## A spell left the wand. The guided opening listens for it.
signal cast_fired

const BASE_COOLDOWN := 0.34
## Pinch is the cheap, single-shot potion, so it fires more than twice as often as
## the others. This is why she keeps it: the fastest damage per second in her book.
const PINCH_COOLDOWN := 0.18
## Each potion bottle she finds is one saved spell in her book. The 1-5 keys or the
## scroll wheel pick one, and a key only reaches a bottle she owns.
## Her aim is the level camera line, so a spell only bends toward a target near it.
const AIM_ASSIST_DEGREES := 18.0
const AIM_RANGE := 40.0
## A goblin stands on its origin, so aim this far above its feet. A prop is built
## around its middle, so aim straight at that instead (see _aim_point).
const AIM_HEIGHT := 0.3
## How far along her line the reticle sits when nothing is close.
const RETICLE_REACH := 16.0
## Twin: the second shot leaves this long after the first. A twin ribbon looks this far
## from the first target for the target of its second ribbon.
const TWIN_DELAY := 0.1
const RIBBON_TWIN_RANGE := 12.0
## Bubbles drift slowly, so their twin burst waits longer. At 0.1 s the first six have
## moved only half a metre and the second six land inside them, reading as one spread.
const BUBBLE_TWIN_DELAY := 0.35

var girl: Girl
var potion := 0
var glitter: int = SpellSpec.Glitter.SILVER
## -1 means no carrier sticker: the potion is empty and casts the bare sparkle.
var carrier: int = SpellSpec.Carrier.PINCH
var twist: int = SpellSpec.Twist.NONE

var suppressed := false

var _cooldown := 0.0
var _preview: SpellPreview
var _muzzle := 0.0


func _ready() -> void:
	_preview = SpellPreview.new()
	add_child(_preview)
	ComponentPocket.changed.connect(_on_stickers_changed)
	GameState.potions_changed.connect(_on_potions_changed)


func _on_potions_changed() -> void:
	## A new bottle never takes the potion out of her hand; only a restart can shrink
	## the book under her.
	if potion >= potion_count():
		potion = potion_count() - 1
		selection_changed.emit()


func _on_stickers_changed() -> void:
	## The first carrier sticker she finds becomes the chosen one, so a cast is never
	## stuck on a sticker she does not have.
	var moved := false
	if carrier >= 0 and not ComponentPocket.has_carrier(carrier) and not ComponentPocket.found_carriers.is_empty():
		carrier = ComponentPocket.found_carriers[0]
		moved = true
	if twist != SpellSpec.Twist.NONE and not ComponentPocket.has_twist(twist):
		twist = SpellSpec.Twist.NONE
		moved = true
	if moved:
		selection_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.running:
		return
	if event.is_action_pressed("potion_next"):
		select_potion(potion + 1)
	elif event.is_action_pressed("potion_prev"):
		select_potion(potion - 1)
	else:
		for i in potion_count():
			if event.is_action_pressed("potion_%d" % (i + 1)):
				select_potion(i)
				return


func potion_count() -> int:
	## One potion per bottle she has found. The scroll wheel and the number keys stop at
	## the last bottle, so a key press never picks a potion she does not hold.
	return clampi(GameState.potions, 1, GameState.MAX_POTIONS)


func _process(delta: float) -> void:
	# Sick slows her cast cooldown, so she casts less often.
	var pace := girl.status_pace() if girl != null else 1.0
	_cooldown = maxf(_cooldown - delta * pace, 0.0)
	_muzzle = maxf(_muzzle - delta * pace, 0.0)
	if girl == null:
		return
	if GameState.running and not suppressed and not girl.incapacitated() and Input.is_action_pressed("cast"):
		if girl.has_melee_target():
			# Close enough to touch: the click is a rake swing, not a cast.
			girl.melee()
		elif _cooldown <= 0.0:
			cast()
	_update_preview()


func select_potion(index: int) -> void:
	## A potion is a saved spell, so one key press sets the glitter, carrier and twist.
	## A potion with no stickers in it still casts: the bare sparkle of Silver.
	var count := potion_count()
	potion = ((index % count) + count) % count
	var recipe: Vector3i = GameState.recipes[potion]
	if recipe.x < 0 or recipe.y < 0:
		glitter = SpellSpec.Glitter.SILVER
		carrier = -1
		twist = SpellSpec.Twist.NONE
	else:
		glitter = recipe.x
		carrier = recipe.y
		twist = maxi(recipe.z, SpellSpec.Twist.NONE)
	selection_changed.emit()


func can_cast() -> bool:
	if not ComponentPocket.has_carrier(carrier):
		return GlitterPouch.total() >= 1
	return GlitterPouch.colour_for_cast(glitter) >= 0


func preview_text() -> String:
	## The reticle says what the next left click does. A swing is not a cast, so it
	## never shows the spell or its glitter cost.
	if girl != null and girl.has_melee_target():
		return "Wand swing — hits the nearest goblin or prop in reach. %d damage, costs no glitter." % int(Girl.MELEE_DAMAGE)
	if not ComponentPocket.has_carrier(carrier):
		return "Bare sparkle — no carrier sticker yet, 4 damage, 1 glitter, always available"
	var paid := GlitterPouch.colour_for_cast(glitter)
	var element := glitter if paid < 0 else paid
	return SpellResolver.resolve(element, carrier, twist).describe()


func aim_target() -> Node3D:
	## The nearest goblin or prop close to the camera line. The reticle sits on it and
	## the spell flies at it, so a near miss still lands.
	if girl == null:
		return null
	var origin := girl.aim_origin()
	var line := girl.aim_line()
	var limit := deg_to_rad(AIM_ASSIST_DEGREES)
	var best: Node3D = null
	var best_gap := AIM_RANGE
	for group in ["monster", "breakable"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or not body.has_method("take_hit") or body.is_queued_for_deletion():
				continue
			# A shelf prop is the cat's job: the reticle never locks onto one.
			if body.is_in_group("high_shelf"):
				continue
			var to := _aim_point(body) - origin
			var gap := to.length()
			if gap > best_gap or gap < 0.2:
				continue
			if line.angle_to(to / gap) > limit:
				continue
			best_gap = gap
			best = body
	return best


func aim_direction() -> Vector3:
	## The level camera line decides the aim; a target near that line wins.
	if girl == null:
		return Vector3.FORWARD
	var target := aim_target()
	if target == null:
		return girl.aim_line()
	return (_aim_point(target) - girl.aim_origin()).normalized()


func _aim_point(body: Node3D) -> Vector3:
	## Where a shot at this body should go. A goblin's origin is at its feet, so aim up
	## its body. A prop's origin is its middle, and its top can sit below the height a
	## goblin needs, so aim at the middle: otherwise the shot sails over a low prop.
	if body.is_in_group("monster"):
		return body.global_position + Vector3.UP * AIM_HEIGHT
	return body.global_position


func reticle_point() -> Vector3:
	## Where the reticle sits: the thing a click will hit, or the spot the camera line lands on.
	if girl == null:
		return Vector3.ZERO
	var melee := girl.melee_target()
	if melee != null:
		return _aim_point(melee)
	var target := aim_target()
	if target != null:
		return _aim_point(target)
	var origin := girl.aim_origin()
	var dir := girl.aim_line()
	var far := origin + dir * RETICLE_REACH
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * AIM_RANGE, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return far
	var wall: Vector3 = hit.get("position")
	return wall if origin.distance_to(wall) < RETICLE_REACH else far


func cast() -> bool:
	if not GameState.running or _cooldown > 0.0:
		return false

	# Without a carrier sticker the bare sparkle is always there (§5).
	if not ComponentPocket.has_carrier(carrier):
		var bare_paid := GlitterPouch.colour_for_cast(glitter)
		if bare_paid < 0:
			DestructionManager.empty_cast(girl.global_position)
			return false
		GlitterPouch.spend(bare_paid, SpellSpec.SPELL_COST)
		var bare := SpellResolver.resolve_bare(_rolled_colour(bare_paid))
		bare.paid_colour = bare_paid
		_fire(bare)
		_cooldown = BASE_COOLDOWN
		return true

	var paid := GlitterPouch.colour_for_cast(glitter)
	if paid < 0:
		DestructionManager.empty_cast(girl.global_position)
		return false

	var data := SpellResolver.resolve(_rolled_colour(paid), carrier, twist)
	data.paid_colour = paid

	# One yo-yo at a time: she waits for the string to come back to her hand.
	if data.returning and _yoyo_out():
		return false

	# Glitter is the only cost. The carrier and the twist are stickers she keeps.
	GlitterPouch.spend(paid, SpellSpec.SPELL_COST)

	_fire(data)
	_cooldown = PINCH_COOLDOWN if carrier == SpellSpec.Carrier.PINCH else BASE_COOLDOWN + 0.14
	girl.face_toward(girl.global_position + aim_direction())
	return true


func cast_recipe(recipe: Vector3i) -> bool:
	## Set a recipe and fire it at once. Used by the tests.
	glitter = recipe.x
	carrier = recipe.y
	twist = recipe.z
	selection_changed.emit()
	_cooldown = 0.0
	return cast()


func _yoyo_out() -> bool:
	for projectile in ProjectilePool.live():
		if projectile != null and projectile.is_out_for(girl):
			return true
	return false


func _rolled_colour(paid: int) -> int:
	## A rainbow cast lands in a random colour. Every other cast lands in the colour
	## that paid for it, so the shot always matches the bottle she chose.
	if paid != SpellSpec.Glitter.RAINBOW:
		return paid
	return SpellSpec.random_element()


func _shown_element(colour: int) -> int:
	## A rainbow shot rolls its colour at the moment it fires, so the preview steps
	## through the colours it can land in instead of guessing one.
	if colour != SpellSpec.Glitter.RAINBOW:
		return colour
	var roll := SpellSpec.roll_colours()
	return roll[int(Time.get_ticks_msec() / 220) % roll.size()]


func _lob_velocity(data: SpellData) -> Vector3:
	## A lobbed spell falls, so the line she aims along would drop it short of the thing
	## the reticle is on. Throw it on the arc that reaches that target, however far away.
	if data.family != SpellSpec.Family.LOBBED or girl == null:
		return Vector3.ZERO
	var target := aim_target()
	if target == null:
		return Vector3.ZERO
	return SpellResolver.lob_velocity(girl.aim_origin(), _aim_point(target), data.gravity, data.speed)


func _fire(data: SpellData) -> void:
	cast_fired.emit()
	var origin := girl.aim_origin()
	DestructionManager.cast_spell(origin, data.element)
	var dir := aim_direction()
	if data.family == SpellSpec.Family.LOBBED:
		data.aim_velocity = _lob_velocity(data)
	_muzzle = 0.12

	if data.family == SpellSpec.Family.TETHER:
		RibbonBeam.spawn(girl.get_parent(), data, origin, dir)
		if data.twin:
			_ribbon_twin(data, origin, dir)
		flash_muzzle(origin, data)
		return

	_launch_volley(data, origin, dir)
	if data.twin:
		_fire_second(data, origin, dir)
	flash_muzzle(origin, data)


func _launch_volley(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	## One full volley of the carrier: the glyph offsets for soup, a random spread for
	## bubbles. Twin fires this whole volley again, not one extra shot.
	var basis := girl.aim_basis()
	var right := basis.x.normalized()
	var up := basis.y.normalized()
	for i in data.count:
		var spawn := origin
		var shot_dir := dir
		match data.carrier:
			SpellSpec.Carrier.ALPHABET_SOUP:
				# Pellets are offset in the camera plane and share one velocity, so the
				# glyph travels rigidly and stays legible (§5.2).
				var p: Vector2 = data.letter_points[i] if i < data.letter_points.size() else Vector2.ZERO
				spawn = origin + dir * 0.6 + right * p.x * LetterGlyphs.SPAN + up * p.y * LetterGlyphs.SPAN
			SpellSpec.Carrier.BUBBLE_SOLUTION:
				shot_dir = (dir + right * SeedRNG.randf_range(-0.16, 0.16) + up * SeedRNG.randf_range(-0.1, 0.16)).normalized()
			_:
				pass
		var projectile := ProjectilePool.acquire()
		if projectile == null:
			return
		projectile.launch(data, spawn, shot_dir, 0, 1.0, girl)


func _fire_second(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	var delay := BUBBLE_TWIN_DELAY if data.carrier == SpellSpec.Carrier.BUBBLE_SOLUTION else TWIN_DELAY
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or girl == null:
		return
	var copy := data.duplicate_data()
	_launch_volley(copy, origin, dir)


func _ribbon_twin(data: SpellData, origin: Vector3, dir: Vector3) -> void:
	## Twin ribbon: the first ribbon flies at the targeted enemy or object. The second
	## ribbon flies at the closest enemy or object to that one.
	var target := aim_target()
	var target_point := Vector3.ZERO
	var exclude: Array = []
	if target != null:
		target_point = _aim_point(target)
		exclude.append(target)
	else:
		# No lock: the spot the first ribbon lands on is the target.
		var far := origin + dir * AIM_RANGE
		var query := PhysicsRayQueryParameters3D.create(origin, far, Grey.LAYER_WORLD | Grey.LAYER_MONSTER)
		var hit := girl.get_world_3d().direct_space_state.intersect_ray(query)
		target_point = far
		if not hit.is_empty():
			target_point = hit.get("position")
			exclude.append(hit.get("collider"))
	var neighbour: Node3D = null
	var best := RIBBON_TWIN_RANGE
	for group in ["monster", "breakable"]:
		for node in get_tree().get_nodes_in_group(group):
			var body := node as Node3D
			if body == null or body in exclude or not body.has_method("take_hit") or body.is_queued_for_deletion():
				continue
			if body.is_in_group("high_shelf"):
				continue
			var point := _aim_point(body)
			# The second ribbon has to reach it from her hand as well.
			if origin.distance_to(point) > AIM_RANGE:
				continue
			var gap := target_point.distance_to(point)
			if gap < best:
				best = gap
				neighbour = body
	_ribbon_second(data, origin, dir, neighbour, target_point)


func _ribbon_second(data: SpellData, origin: Vector3, dir: Vector3, target: Node3D, fallback: Vector3) -> void:
	await get_tree().create_timer(TWIN_DELAY).timeout
	if not is_inside_tree() or girl == null:
		return
	var aim := fallback
	if target != null and is_instance_valid(target) and not target.is_queued_for_deletion():
		aim = _aim_point(target)
	var way := aim - origin
	if way.length_squared() < 0.0001:
		way = dir
	RibbonBeam.spawn(girl.get_parent(), data.duplicate_data(), origin, way.normalized())


func flash_muzzle(origin: Vector3, data: SpellData) -> void:
	DestructionManager.spawn_flash(origin, data.element_colour(), 0.14)


func _update_preview() -> void:
	if girl == null:
		return
	if not GameState.running:
		_preview.clear()
		return
	if girl.has_melee_target():
		## No spell goes out, so no spell shape on the ground either.
		_preview.clear()
		return
	var origin := girl.aim_origin()
	var dir := aim_direction()
	if not ComponentPocket.has_carrier(carrier):
		var bare := SpellResolver.resolve_bare(_shown_element(glitter))
		_preview.update_for(bare, origin, dir)
		return
	var paid := GlitterPouch.colour_for_cast(glitter)
	var element := _shown_element(paid if paid >= 0 else glitter)
	var data := SpellResolver.resolve(element, carrier, twist)
	if data.family == SpellSpec.Family.LOBBED:
		data.aim_velocity = _lob_velocity(data)
	_preview.update_for(data, origin, dir)
