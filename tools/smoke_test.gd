extends Node
## Headless smoke test. §15.3 names this as the highest-value tool in the project:
## something that fires every combination and logs the result.
##
##   godot --headless --path . res://tools/smoke_test.tscn

var failures: Array[String] = []
var checks := 0
var scene: Node


func _ready() -> void:
	_run()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures.append(label)
		print("  FAIL  ", label)


func _alive() -> void:
	## A goblin kill stops the run for a moment, and no errand starts while she is down.
	## Wait for her to wake, so an errand check reads her choice and not the clock.
	var start := Time.get_ticks_msec()
	while not GameState.running and Time.get_ticks_msec() - start < 4000:
		await get_tree().physics_frame


func _frames(count: int) -> void:
	## A break stops time for a real moment, and a frame count must not be eaten by it.
	## A hit stop can start in the middle of a wait, not only before it, so count only
	## the frames that run at full speed. The wait is capped: a stuck freeze must fail.
	var start := Time.get_ticks_msec()
	var ran := 0
	while ran < count and Time.get_ticks_msec() - start < 60000:
		await get_tree().physics_frame
		if Engine.time_scale >= 1.0:
			ran += 1


func _plain_goblin() -> Goblin:
	## A test goblin with white overalls and no affinity roll, so an element test reads
	## only the element it hits with and not a random overall colour.
	var goblin := Goblin.new()
	goblin.affinity_chance = 0.0
	return goblin


func _faces_motion(body: BaseMonster) -> float:
	## How closely his front points along his own walk: 1 runs forward, -1 runs backwards.
	var run := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if run.length() < 0.01:
		return -2.0
	var fwd := Vector3(sin(body.rotation.y), 0.0, cos(body.rotation.y))
	return fwd.dot(run.normalized())


func _pick_shelf_near(cat, player, offset: Vector3) -> Destructible:
	return Destructible.make(cat.get_parent(), player.global_position + offset,
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.36, 0.3), Color.WHITE, true)


func _component_drops() -> Array[ComponentDrop]:
	var out: Array[ComponentDrop] = []
	for node in get_tree().get_nodes_in_group("component_drop"):
		out.append(node as ComponentDrop)
	return out


func _sticker_drops_under(level: Node) -> Array[ComponentDrop]:
	var out: Array[ComponentDrop] = []
	for node in get_tree().get_nodes_in_group("component_drop"):
		if is_instance_valid(node) and level.is_ancestor_of(node):
			out.append(node as ComponentDrop)
	return out


func _route_platform(route: Array[Vector3], at: Vector3) -> int:
	## The index of the platform he is standing on, or -1 when he is not on one.
	for i in route.size():
		var spot: Vector3 = route[i]
		if absf(at.x - spot.x) < Backyard.PLATFORM_HALF.x \
				and absf(at.z - spot.z) < Backyard.PLATFORM_HALF.y \
				and absf(at.y - spot.y) < 0.2:
			return i
	return -1


func _jump_reach(first_jump: float, second_jump: float, glide: bool, rise: float) -> float:
	## How far she gets across a gap: she jumps at once with a run-up, uses the second
	## jump at the top of the first, and holds glide on the way down. rise is the height
	## of the landing platform above the take-off platform. Uses the girl's own numbers.
	var dt := 1.0 / 60.0
	var y := 0.0
	var vy := first_jump
	var t := 0.0
	var used_second := second_jump <= 0.0
	for i in 600:
		if not used_second and vy <= 0.0:
			vy = second_jump
			used_second = true
		elif glide and used_second and vy < 0.0:
			vy = maxf(vy - Girl.GLIDE_GRAVITY * dt, -Girl.GLIDE_FALL_CAP)
		else:
			vy -= (Girl.GRAVITY_RISE if vy > 0.0 else Girl.GRAVITY_FALL) * dt
			vy = maxf(vy, -Girl.TERMINAL_VELOCITY)
		y += vy * dt
		t += dt
		if vy < 0.0 and y <= rise:
			break
	return t * Girl.AIR_SPEED


func _check_level_loot(level: Node, tag: String) -> void:
	## Every town level holds random finds: one new glitter colour sticker, one or two
	## new carrier stickers, two new twists, one heart container sticker, and a 50%
	## chance of one potion bottle.
	var drops := _sticker_drops_under(level)
	var lo_glitter := 0
	var lo_colour := -1
	var lo_carriers := 0
	var lo_twists := 0
	var lo_fresh := true
	var seen_carriers := {}
	var seen_twists := {}
	for drop in drops:
		if drop.colour >= 0:
			lo_glitter += 1
			lo_colour = drop.colour
			if ComponentPocket.has_glitter(drop.colour):
				lo_fresh = false
		elif drop.twist >= 0:
			lo_twists += 1
			if ComponentPocket.has_twist(drop.twist) or seen_twists.has(drop.twist):
				lo_fresh = false
			seen_twists[drop.twist] = true
		else:
			lo_carriers += 1
			if ComponentPocket.has_carrier(drop.carrier) or seen_carriers.has(drop.carrier):
				lo_fresh = false
			seen_carriers[drop.carrier] = true
	_check(lo_glitter == 1, "%s holds one new glitter colour sticker (%d)" % [tag, lo_glitter])
	_check(ComponentPocket.PLAYGROUND_GLITTERS.has(lo_colour),
		"%s never gives the rainbow or silver glitter sticker (%d)" % [tag, lo_colour])
	_check(lo_carriers >= 1 and lo_carriers <= 2,
		"%s holds one or two new carrier stickers (%d)" % [tag, lo_carriers])
	_check(lo_twists == 2, "%s holds two new twist stickers (%d)" % [tag, lo_twists])
	_check(lo_fresh, "%s sticker finds are all new to her book" % tag)
	var lo_hearts := 0
	for heart_node in get_tree().get_nodes_in_group("heart_container"):
		if is_instance_valid(heart_node) and level.is_ancestor_of(heart_node):
			lo_hearts += 1
	_check(lo_hearts == 1, "%s holds one heart container sticker (%d)" % [tag, lo_hearts])
	var lo_bottles := 0
	for bottle_node in get_tree().get_nodes_in_group("potion_bottle"):
		if is_instance_valid(bottle_node) and level.is_ancestor_of(bottle_node):
			lo_bottles += 1
	_check(lo_bottles <= 1, "%s holds at most one potion bottle (%d)" % [tag, lo_bottles])
	_check(is_equal_approx(LevelLoot.SECOND_CARRIER_CHANCE, 0.5)
		and is_equal_approx(LevelLoot.POTION_CHANCE, 0.5),
		"the second carrier and the potion bottle each come on a 50% chance")


func _send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _action_has_key(action: String, code: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == code:
			return true
	return false


func _click_at(point: Vector2) -> void:
	## A left click at a point on the screen, pushed straight into the viewport, so
	## buttons get it the way a mouse click does. Headless runs do not route mouse
	## events through the Input singleton.
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	get_viewport().push_input(motion, true)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = point
		event.global_position = point
		get_viewport().push_input(event, true)


func _send_wheel(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	event.pressed = true
	Input.parse_input_event(event)


func _run() -> void:
	# Demo mode is the default. The test starts there, then checks full game mode at the end.
	_check(GameState.demo_mode, "demo mode is the default")
	GameState.demo_mode = true
	# A fixed seed, so every run of this test sees the same level. The game itself reseeds
	# from the clock; the test needs one layout to compare against (§10.3).
	SeedRNG.reseed(20261214)
	var packed: PackedScene = load("res://scenes/main.tscn")
	scene = packed.instantiate()
	add_child(scene)

	await _frames(30)
	# The cat's hint errands are tested on purpose further down; keep her own agenda
	# from wandering off mid-test before that.
	scene.cat._errand_cool = 999.0

	var player = scene.player
	_check(player != null, "main scene produced a player")
	if player == null:
		_finish()
		return

	# The demo start: every sticker, every heart container and all five potion bottles.
	# The book's auto-open is tested on purpose further down, so keep it off for now.
	_check(GameState.max_hearts == GameState.FULL_GAME_HEART_CONTAINERS
		and is_equal_approx(GameState.hp, GameState.max_hp()),
		"demo mode starts with every heart container (%d hearts)" % GameState.max_hearts)
	_check(GameState.potions == GameState.MAX_POTIONS
		and player.caster.potion_count() == GameState.MAX_POTIONS,
		"demo mode starts with all five potion bottles")
	_check(scene.room == "playground" and scene.get_node_or_null("Tutorial") == null,
		"demo mode starts in the playground with no opening")
	var demo_book_ok: bool = ComponentPocket.found_glitter == GameState.unlocked_glitter \
		and ComponentPocket.found_carriers == GameState.unlocked_carriers \
		and ComponentPocket.found_twists == GameState.unlocked_twists
	if demo_book_ok:
		for colour in GameState.unlocked_glitter:
			if ComponentPocket.copy_count(ComponentPocket.KIND_GLITTER, colour) < 1:
				demo_book_ok = false
		for carrier in GameState.unlocked_carriers:
			if ComponentPocket.copy_count(ComponentPocket.KIND_CARRIER, carrier) < 1:
				demo_book_ok = false
		for twist in GameState.unlocked_twists:
			if ComponentPocket.copy_count(ComponentPocket.KIND_TWIST, twist) < 1:
				demo_book_ok = false
	_check(demo_book_ok, "demo mode starts with every sticker in her book")
	_check(ComponentPocket.total_copies() == 20,
		"demo mode gives one loose copy of every sticker (%d)" % ComponentPocket.total_copies())
	_check(GameState.unlocked_glitter.size() == 6, "the level can still give every glitter colour")
	_check(GameState.open_exit == "", "no town exit is open before the playground colour is found")
	GameState.new_sticker_found.disconnect(scene.spellbook._on_new_sticker_found)

	# ---------------------------------------------------------- A00: the guided opening
	print("[smoke] the guided opening")
	var opening := scene.get_node_or_null("Opening") as Opening
	_check(opening != null, "the chapter opens with the guide")
	if opening != null:
		_check(scene.hud.guide_text == Opening.TEXT[Opening.Step.WALK],
			"the guide starts with walking")
		# Look at the sky first, so the aim step cannot pass on the same walk.
		player._pitch = deg_to_rad(50.0)
		player._yaw = PI
		await _frames(2)
		player.global_position += Vector3(0.0, 0.0, -3.0)
		await _frames(3)
		_check(opening.step == Opening.Step.AIM, "walking moves the guide on to aim")
		_check(scene.hud.guide_text == Opening.TEXT[Opening.Step.AIM], "the aim line is the second one")
		# A prop right on her aim line, so the ring has something to sit on.
		player._yaw = 0.0
		player._pitch = 0.0
		await _frames(1)
		var guide_prop := Destructible.make(scene, player.aim_origin() + player.aim_line() * 3.0,
			SpellSpec.PropMaterial.PAPER, Vector3(0.4, 0.5, 0.05), Color(0.86, 0.79, 0.62))
		await _frames(3)
		_check(opening.step == Opening.Step.CAST, "aiming at a prop moves the guide on to cast")
		_check(player.caster.cast(), "the guide's cast step can fire a spell")
		_check(opening.step == Opening.Step.BREAK, "one cast moves the guide on to break")
		guide_prop.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, guide_prop.global_position, null, null))
		await _frames(3)
		_check(opening.step == Opening.Step.DONE, "a break finishes the guide")
		_check(scene.hud.guide_text == Opening.END_LINE, "the guide ends with the loop")
		guide_prop.queue_free()

	# ---------------------------------------------------------- A01: the spawn director
	print("[smoke] the spawn director")
	var yard: Playground = scene.level
	# With every sticker already in her book, the playground has no new sticker to place.
	_check(yard.chosen_glitter == -1 and yard.chosen_carrier == -1 and yard.chosen_twist == -1,
		"the playground places no new sticker when her book already holds them all")
	var yard_cache_count := 0
	var yard_drop_count := 0
	for yard_pickup in get_tree().get_nodes_in_group("pickup"):
		if not yard.is_ancestor_of(yard_pickup):
			continue
		if yard_pickup is ComponentCache:
			yard_cache_count += 1
		elif yard_pickup is ComponentDrop:
			yard_drop_count += 1
	_check(yard_cache_count == 0 and yard_drop_count == 0,
		"the playground holds no sticker pickups in demo mode (%d + %d)" % [yard_cache_count, yard_drop_count])
	var elapsed_saved := GameState.elapsed
	var broken_saved := GameState.props_broken
	GameState.elapsed = 0.0
	GameState.props_broken = 0
	_check(yard.target_live() == Playground.LIVE_START,
		"a few goblins are wanted at the gate (%d)" % yard.target_live())
	GameState.elapsed = Playground.DIRECTOR_TIME
	_check(yard.target_live() == Playground.LIVE_END,
		"the crowd is at its most by the bell (%d)" % yard.target_live())
	GameState.elapsed = 0.0
	GameState.props_broken = yard._prop_count / 2
	_check(yard.target_live() > Playground.LIVE_START and yard.target_live() < Playground.LIVE_END,
		"breaking props brings the crowd on early (%d)" % yard.target_live())
	GameState.elapsed = elapsed_saved
	GameState.props_broken = broken_saved
	_check(yard._goblins_left > 0, "the director still holds goblins in reserve")
	_check(yard.back_gate != null and not yard.back_gate.enabled, "the back gate is shut while the yard is full")
	var yard_consts: Dictionary = (yard.get_script() as Script).get_script_constant_map()
	_check(not yard_consts.has("GROUP_OGRE") and not yard_consts.has("LONE_OGRE"),
		"the playground no longer rolls random ogres")

	# From here the test drives her by hand, standing still in the open for long stretches.
	# A goblin that shoots her would pull her to the lamp post mid-check, and every check
	# after it would read the wrong place. So the field is checked once, then cleared, and
	# the yard stops spawning. The later blocks make the monsters they test themselves.
	for _try in 60:
		if not get_tree().get_nodes_in_group("goblin").is_empty():
			break
		await _frames(2)
	_check(get_tree().get_nodes_in_group("goblin").size() > 0, "goblins are on the field")
	yard.set_process(false)
	for node in get_tree().get_nodes_in_group("monster"):
		node.queue_free()
	await _frames(3)
	_check(get_tree().get_nodes_in_group("monster").is_empty(), "the field is quiet for the rest of the test")

	# ---------------------------------------------------------- A0: potion bottles
	print("[smoke] potion bottles")
	var start_spot: Vector3 = player.global_position
	_check(scene.spellbook.stacks[4].visible, "every demo bottle has a page in the book")
	_check(scene.hud.potion_bottles() == 5, "the HUD shows all five potion bottles")
	var bottle := get_tree().get_first_node_in_group("potion_bottle") as PotionBottle
	_check(bottle != null, "the level holds a potion bottle to find")
	if bottle != null:
		player.global_position = bottle.global_position - Vector3.UP * Pickup.REACH_HEIGHT
		await _frames(24)
		_check(GameState.potions == 5, "a spare bottle does not go past five (%d)" % GameState.potions)
		_check(not scene.spellbook.is_open(), "a spare bottle does not open the book")
		# Let the bottle finish its pop and leave the floor.
		await _frames(24)
		_check(get_tree().get_first_node_in_group("potion_bottle") == null, "the bottle leaves the floor")
	player.global_position = start_spot
	player.velocity = Vector3.ZERO
	await _frames(4)

	# ---------------------------------------------------------- A: the whole matrix
	print("[smoke] resolving the full matrix")
	var resolved := 0
	var flat_cost := true
	var bounce_modes := {}
	for g in 6:
		for c in 6:
			for t in 9:
				var data := SpellResolver.resolve(g, c, t)
				resolved += 1
				if data == null:
					_check(false, "resolve returned null for %d/%d/%d" % [g, c, t])
					continue
				if data.glitter_cost != SpellSpec.SPELL_COST or data.count <= 0:
					_check(false, "bad cost/count for %d/%d/%d" % [g, c, t])
				if data.glitter_cost != 1:
					flat_cost = false
				if data.speed <= 0.0 and data.family != SpellSpec.Family.TETHER:
					_check(false, "non-positive speed for %d/%d/%d" % [g, c, t])
				if t == SpellSpec.Twist.BOUNCE:
					bounce_modes[data.family] = data.bounce_mode
	_check(resolved == 324, "resolved all 324 combinations (got %d)" % resolved)
	_check(flat_cost and SpellSpec.SPELL_COST == 1, "every spell costs one glitter")
	_check(bounce_modes.get(SpellSpec.Family.LOBBED) == SpellSpec.BounceMode.EXPLODE_EACH, "bounce: beanbag explodes on each surface")
	_check(bounce_modes.get(SpellSpec.Family.BOLT) == SpellSpec.BounceMode.RICOCHET, "bounce: bolt ricochets")
	_check(bounce_modes.get(SpellSpec.Family.TETHER) == SpellSpec.BounceMode.REFLECT, "bounce: ribbon reflects")
	_check(bounce_modes.get(SpellSpec.Family.RETURNING) == SpellSpec.BounceMode.RICOCHET, "bounce: the yo-yo ricochets off a wall")

	var glyph := LetterGlyphs.points("I", 7)
	_check(glyph.size() == 7, "alphabet soup makes 7 pellets")
	_check(LetterGlyphs.points("O", 7) != glyph, "different letters are different glyphs")

	# Pinch has to earn its place: one shot hits harder than one soup pellet, and it
	# fires faster than any other potion. Three shots must kill a goblin.
	var pinch := SpellResolver.resolve(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE)
	var soup := SpellResolver.resolve(SpellSpec.Glitter.RED, SpellSpec.Carrier.ALPHABET_SOUP, SpellSpec.Twist.NONE)
	_check(pinch.damage > soup.damage, "one Pinch shot beats one soup pellet (%.0f > %.0f)" % [pinch.damage, soup.damage])
	_check(pinch.damage * 3.0 >= 30.0, "three Pinch shots kill a goblin (%.0f damage)" % (pinch.damage * 3.0))
	_check(SpellCaster.PINCH_COOLDOWN < SpellCaster.BASE_COOLDOWN,
		"Pinch fires faster than the base rate (%.2f s vs %.2f s)" % [SpellCaster.PINCH_COOLDOWN, SpellCaster.BASE_COOLDOWN])
	var yoyo := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE)
	_check(yoyo.returning and absf(yoyo.damage - 14.0) < 0.01, "the yo-yo comes back (%.0f damage each way)" % yoyo.damage)
	var big_yoyo := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.BIG)
	_check(big_yoyo.return_speed < yoyo.return_speed
			and absf(big_yoyo.return_time * big_yoyo.speed - yoyo.return_time * yoyo.speed) < 0.01,
		"a big yo-yo is slower with the same reach (%.1f m each way)" % (big_yoyo.return_time * big_yoyo.speed))

	# The beanbag must reach every target the reticle can lock, and land on it. The
	# arc has to rise above the straight line, and the throw has to grow with distance.
	var beanbag := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.BEANBAG, SpellSpec.Twist.NONE)
	var throw_from := Vector3(0.0, 0.62, 0.0)
	for shot in [[6.0, 0.3], [18.0, 0.3], [30.0, 0.3], [SpellCaster.AIM_RANGE, 0.3], [34.0, 5.0]]:
		var target := Vector3(0.0, shot[1], shot[0])
		var velocity := SpellResolver.lob_velocity(throw_from, target, beanbag.gravity, beanbag.speed)
		var loft := velocity.normalized()
		var straight := (target - throw_from).normalized()
		_check(loft.y > straight.y, "the %.0f m shot is lofted over the drop (%.0f deg)" % [shot[0], rad_to_deg(asin(loft.y))])
		# Fly the shared arc for exactly the time it needs to cross the target's distance.
		var ground := Vector2(velocity.x, velocity.z).length()
		var to_target := Vector2(target.x - throw_from.x, target.z - throw_from.z)
		var arc := SpellResolver.arc_points(throw_from, velocity, beanbag.gravity, to_target.length() / ground, 40)
		var arrived := arc[arc.size() - 1]
		_check(arrived.distance_to(target) < 0.05, "the %.0f m beanbag lands on its target (%.2f m off)" % [shot[0], arrived.distance_to(target)])
	var near_throw := SpellResolver.lob_velocity(throw_from, Vector3(0.0, 0.3, 6.0), beanbag.gravity, beanbag.speed)
	var far_throw := SpellResolver.lob_velocity(throw_from, Vector3(0.0, 0.3, 40.0), beanbag.gravity, beanbag.speed)
	_check(far_throw.length() > near_throw.length(),
		"the far throw is thrown harder than the near one (%.0f vs %.0f m/s)" % [far_throw.length(), near_throw.length()])

	# ---------------------------------------------------------- B: live fire
	print("[smoke] building the target wall")
	var wall := Node3D.new()
	scene.add_child(wall)
	var materials := [
		SpellSpec.PropMaterial.PAPER, SpellSpec.PropMaterial.WOOD, SpellSpec.PropMaterial.CERAMIC,
		SpellSpec.PropMaterial.GLASS, SpellSpec.PropMaterial.METAL, SpellSpec.PropMaterial.STONE,
	]
	var props: Array = []
	for i in 24:
		var mat: int = materials[i % materials.size()]
		var prop := Destructible.make(wall, Vector3(-4.5 + float(i % 12) * 0.8, 0.4 + float(i / 12) * 0.9, 9.0),
			mat, Vector3(0.6, 0.7, 0.5), Color(0.8, 0.6, 0.5) if i % 2 == 0 else Color(0.5, 0.7, 0.8))
		props.append(prop)
	await _frames(2)

	var before := GameState.props_broken
	var sample: Array[Vector3i] = []
	for g in [SpellSpec.Glitter.SILVER, SpellSpec.Glitter.RED, SpellSpec.Glitter.YELLOW]:
		for c in [SpellSpec.Carrier.PINCH, SpellSpec.Carrier.ALPHABET_SOUP, SpellSpec.Carrier.BEANBAG]:
			for t in [SpellSpec.Twist.NONE, SpellSpec.Twist.BOUNCE, SpellSpec.Twist.BIG]:
				sample.append(Vector3i(g, c, t))

	# Every sticker is found here, so this measures the spells and not the book.
	for carrier in GameState.unlocked_carriers:
		ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, carrier)
	for twist in GameState.unlocked_twists:
		ComponentPocket.find_sticker(ComponentPocket.KIND_TWIST, twist)

	print("[smoke] live-firing %d combinations" % sample.size())
	for combo in sample:
		if GlitterPouch.count(combo.x) < 4:
			GlitterPouch.add(combo.x, 10)
		player.caster.cast_recipe(combo)
		await _frames(6)

	await _frames(20)

	_check(GameState.props_broken > before, "live fire broke props (%d -> %d)" % [before, GameState.props_broken])
	_check(ProjectilePool.live_count() <= 120, "projectile cap respected (%d live)" % ProjectilePool.live_count())

	var broken := 0
	for prop in props:
		if prop.broken:
			broken += 1
	_check(broken > 0, "the target wall took damage (%d of %d broken)" % [broken, props.size()])

	# ---------------------------------------------------------- B2: bounce survives
	print("[smoke] bounce")
	var bounce_data := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.BEANBAG, SpellSpec.Twist.BOUNCE)
	var bouncer := ProjectilePool.acquire()
	bouncer.launch(bounce_data, Vector3(0.0, 0.8, 14.0), Vector3(0.0, 0.0, -1.0))
	# A lobbed bag can take more than a second to come down, so give it the flight.
	await _frames(120)
	_check(bouncer.bounces_left < bounce_data.bounces,
		"a Bounce projectile actually bounced (bounces left %d of %d)" % [bouncer.bounces_left, bounce_data.bounces])
	if bouncer.active:
		bouncer.deactivate()
	var scatter_a := Projectile.scatter_bounce(Vector3(0.0, 0.0, -10.0), Vector3.UP)
	var scatter_b := Projectile.scatter_bounce(Vector3(0.0, 0.0, -10.0), Vector3.UP)
	_check(scatter_a.distance_to(scatter_b) > 0.01,
		"each beanbag bounce picks a new direction, not the mirror line")

	# Split sprays forward inside its arc, not in every direction around the impact.
	print("[smoke] split sprays in an arc")
	var split_data := SpellResolver.resolve(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.SPLIT)
	var splitter := ProjectilePool.acquire()
	splitter.launch(split_data, Vector3(0.0, 0.8, 12.0), Vector3(0.0, 0.0, -1.0))
	splitter.velocity = Vector3(0.0, 0.0, -10.0)
	var before_split := ProjectilePool.live_count()
	splitter._split(splitter.global_position, Vector3(0.0, 0.0, 1.0))
	var live_now := ProjectilePool.live()
	_check(live_now.size() == before_split + split_data.split_count,
		"split makes all its children (%d)" % split_data.split_count)
	var kids := live_now.slice(live_now.size() - split_data.split_count)
	var widest := 0.0
	var outside := 0
	for node in kids:
		var kid := node as Projectile
		var angle := rad_to_deg(kid.velocity.normalized().angle_to(Vector3(0.0, 0.0, 1.0)))
		widest = maxf(widest, angle)
		if angle > 42.5 + 0.5:
			outside += 1
		kid.deactivate()
	_check(outside == 0, "every split child stays inside the 85 degree arc")
	_check(widest > 20.0, "the children fan out instead of stacking (%.0f deg)" % widest)
	_check(kids.size() > 0 and kids[0].data.pierce == pinch.pierce,
		"a split child keeps the pierce of the shot that made it")
	splitter.deactivate()

	# Salt shot goes through a target and on into the one behind it, in a straight line.
	print("[smoke] salt shot pierces")
	_check(pinch.pierce > 0, "a Pinch shot pierces (through %d targets)" % pinch.pierce)
	var line_a := _plain_goblin()
	var line_b := _plain_goblin()
	# A bin lid turns a shot away, so both are plain kids: this tests the straight line.
	line_a.kind = Goblin.Kind.THROWER
	line_b.kind = Goblin.Kind.THROWER
	scene.add_child(line_a)
	scene.add_child(line_b)
	await _frames(1)
	# Held still in the air, so the line stays the same for both shots.
	line_a.set_physics_process(false)
	line_b.set_physics_process(false)
	line_a.global_position = Vector3(0.0, 8.0, 4.0)
	line_b.global_position = Vector3(0.0, 8.0, 2.0)
	await _frames(1)
	var first_before: Array = [line_a.hp, line_b.hp]
	var piercer := ProjectilePool.acquire()
	piercer.launch(pinch, Vector3(0.0, 8.4, 6.0), Vector3(0.0, 0.0, -1.0))
	# A shot that goes through a body steps back out of it a little at a time, so the
	# second target lands a few frames later than the first.
	var a_hit := false
	var b_hit := false
	for _try in 90:
		await _frames(1)
		if line_a.hp < first_before[0]:
			a_hit = true
		if line_b.hp < first_before[1]:
			b_hit = true
		if a_hit and b_hit:
			break
	_check(a_hit, "the first target in the line takes the hit")
	_check(b_hit, "the target behind it takes the hit too")
	if piercer.active:
		piercer.deactivate()
	var second_before: Array = [line_a.hp, line_b.hp]
	var child_shot := ProjectilePool.acquire()
	var child_data := pinch.duplicate_data()
	child_data.damage = pinch.damage / 3.0
	child_data.splash_damage = pinch.splash_damage / 3.0
	child_data.split_count = 0
	child_shot.launch(child_data, Vector3(0.0, 8.4, 6.0), Vector3(0.0, 0.0, -1.0), 1)
	# The shot moves on physics frames, so count those and not wall clock: a fixed count of
	# process frames can end before the shot has crossed the four metres between them.
	for _try in 120:
		await _frames(1)
		if line_a.hp < second_before[0] and line_b.hp < second_before[1]:
			break
	_check(line_a.hp < second_before[0] and line_b.hp < second_before[1],
		"a split child pierces both targets instead of bouncing")

	# The ribbon is a strip of cloth, not a laser: a flat band of real width.
	print("[smoke] the ribbon is a flat strip")
	var ribbon_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.NONE)
	var ribbon := RibbonBeam.spawn(scene, ribbon_data, Vector3(0.0, 100.0, 0.0), Vector3.UP)
	_check(ribbon.segments.size() == 1, "the ribbon traces its line")
	var ribbon_cloth := (ribbon.get_child(0) as MeshInstance3D).mesh as ImmediateMesh
	_check(ribbon_cloth != null and ribbon_cloth.get_surface_count() == 1, "the ribbon draws one strip")
	if ribbon_cloth != null:
		var flat_material := (ribbon.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
		_check(flat_material != null and flat_material.cull_mode == BaseMaterial3D.CULL_DISABLED,
			"both faces of the ribbon are drawn")
	ribbon.queue_free()
	# Sticky: the ribbon stays where it was cast for the sticky time.
	var sticky_ribbon_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.STICKY)
	var sticky_ribbon := RibbonBeam.spawn(scene, sticky_ribbon_data, Vector3(0.0, 100.0, 0.0), Vector3.UP)
	_check(is_equal_approx(sticky_ribbon.life, sticky_ribbon_data.sticky_time),
		"a sticky ribbon hangs for the sticky time (%.1f s)" % sticky_ribbon.life)
	sticky_ribbon.queue_free()
	# A sticky ribbon cuts more slowly than a normal one: one hit every 0.5 s, not 0.1 s.
	var ribbon_target := _plain_goblin()
	ribbon_target.kind = Goblin.Kind.THROWER
	scene.add_child(ribbon_target)
	await _frames(1)
	ribbon_target.set_physics_process(false)
	ribbon_target.global_position = Vector3(0.0, 100.0, -3.0)
	ribbon_target.max_hp = 1000.0
	ribbon_target.hp = 1000.0
	await _frames(1)
	var sticky_cutter := RibbonBeam.spawn(scene, sticky_ribbon_data, Vector3(0.0, 100.4, 0.0), Vector3.FORWARD)
	var sticky_hits := 0
	var last_hp: float = ribbon_target.hp
	for _hit_frame in 70:
		await _frames(1)
		if ribbon_target.hp < last_hp:
			sticky_hits += 1
		last_hp = ribbon_target.hp
	_check(sticky_hits == 3,
		"a sticky ribbon cuts every 0.5 s, not every 0.1 s (%d hits in 1.2 s)" % sticky_hits)
	sticky_cutter.queue_free()
	ribbon_target.queue_free()
	# Chain: the monster the ribbon touches arcs to the monsters beside its line.
	var chain_ribbon_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.CHAIN)
	var chain_goblins: Array = []
	var chain_spots := [
		Vector3(0.0, 200.0, -3.0),
		Vector3(1.5, 200.0, -3.0),
		Vector3(-1.5, 200.0, -3.0),
		Vector3(10.0, 200.0, -3.0),
	]
	for _spot in chain_spots:
		var chain_kid := _plain_goblin()
		chain_kid.kind = Goblin.Kind.THROWER
		scene.add_child(chain_kid)
		chain_goblins.append(chain_kid)
	await _frames(1)
	for i in chain_goblins.size():
		var chain_kid: Goblin = chain_goblins[i]
		chain_kid.set_physics_process(false)
		chain_kid.global_position = chain_spots[i]
		chain_kid.max_hp = 1000.0
		chain_kid.hp = 1000.0
	await _frames(1)
	var chain_caster := RibbonBeam.spawn(scene, chain_ribbon_data, Vector3(0.0, 200.4, 0.0), Vector3.FORWARD)
	await _frames(2)
	_check(chain_goblins[0].hp < 1000.0, "a chain ribbon cuts the goblin in its line")
	_check(chain_goblins[1].hp < 1000.0 and chain_goblins[2].hp < 1000.0,
		"a chain ribbon arcs to the goblins beside its line")
	_check(is_equal_approx(chain_goblins[3].hp, 1000.0),
		"a chain ribbon does not reach a goblin too far from the line")
	chain_caster.queue_free()
	for chain_kid in chain_goblins:
		chain_kid.queue_free()
	# Homing: the ribbon curves off the aim line and curls onto the nearest monster.
	var homing_ribbon_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.HOMING)
	var homing_mark := _plain_goblin()
	homing_mark.kind = Goblin.Kind.THROWER
	scene.add_child(homing_mark)
	await _frames(1)
	homing_mark.set_physics_process(false)
	homing_mark.global_position = Vector3(4.0, 300.0, -3.0)
	homing_mark.max_hp = 1000.0
	homing_mark.hp = 1000.0
	await _frames(1)
	var homing_ribbon := RibbonBeam.spawn(scene, homing_ribbon_data, Vector3(0.0, 300.4, 0.0), Vector3.FORWARD)
	_check(homing_ribbon.segments.size() > 2, "a homing ribbon bends instead of firing straight")
	if homing_ribbon.segments.size() > 2:
		var homing_start: Vector3 = homing_ribbon.segments[0][0]
		var homing_finish: Vector3 = homing_ribbon.segments[homing_ribbon.segments.size() - 1][1]
		var homing_axis := (homing_finish - homing_start).normalized()
		var off_line := 0.0
		for piece in homing_ribbon.segments:
			off_line = maxf(off_line, (piece[0] - homing_start).cross(homing_axis).length())
		_check(off_line > 0.5, "the homing ribbon curves off the straight line (%.2f m)" % off_line)
		_check(homing_finish.distance_to(Vector3(4.0, 300.3, -3.0)) < 0.2,
			"the homing ribbon ends on the nearest goblin")
	await _frames(2)
	_check(homing_mark.hp < 1000.0, "the homing ribbon cuts the goblin it curled onto")
	homing_ribbon.queue_free()
	homing_mark.queue_free()
	# Split: the ribbon bursts from the point of impact into beams in random directions.
	var ribbon_split_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.SPLIT)
	var ribbon_split_wall := Grey.static_box(scene, Vector3(0.0, 400.4, -5.0), Vector3(6.0, 4.0, 0.4), Color(0.5, 0.5, 0.5))
	await _frames(1)
	var ribbon_split_parent := RibbonBeam.spawn(scene, ribbon_split_data, Vector3(0.0, 400.4, 0.0), Vector3.FORWARD)
	var ribbon_split_children: Array = []
	for node in scene.get_children():
		if node is RibbonBeam and node != ribbon_split_parent and not node.is_queued_for_deletion():
			ribbon_split_children.append(node)
	_check(ribbon_split_children.size() == ribbon_split_data.split_count,
		"a split ribbon bursts into %d beams at impact (%d)" % [ribbon_split_data.split_count, ribbon_split_children.size()])
	var ribbon_split_dirs: Array = []
	var ribbon_split_ok := ribbon_split_children.size() == ribbon_split_data.split_count
	for child_node in ribbon_split_children:
		var child_beam := child_node as RibbonBeam
		if child_beam.segments.is_empty():
			ribbon_split_ok = false
			continue
		var first_piece: PackedVector3Array = child_beam.segments[0]
		var child_way := (first_piece[1] - first_piece[0]).normalized()
		ribbon_split_dirs.append(child_way)
		# The wall faces +z, so every child has to leave it toward the open room.
		if child_way.z < 0.0 or child_beam.data.split_count != 0 \
				or not is_equal_approx(child_beam.data.damage, ribbon_split_data.damage / 3.0):
			ribbon_split_ok = false
		# The burst starts at the wall face, not at her hand.
		if absf(first_piece[0].z - ribbon_split_parent.segments[0][1].z) > 0.2:
			ribbon_split_ok = false
	_check(ribbon_split_ok, "every split beam starts at the impact, hits for a third and leaves the wall")
	var ribbon_split_spread := 0.0
	for i in ribbon_split_dirs.size():
		for j in range(i + 1, ribbon_split_dirs.size()):
			ribbon_split_spread = maxf(ribbon_split_spread, ribbon_split_dirs[i].angle_to(ribbon_split_dirs[j]))
	_check(ribbon_split_spread > 0.35, "split beams fly off in different directions (%.2f rad)" % ribbon_split_spread)
	ribbon_split_parent.queue_free()
	for child_node in ribbon_split_children:
		child_node.queue_free()
	ribbon_split_wall.queue_free()
	# Bounce off a goblin: the ribbon veers to the next goblin, not back at her.
	var ribbon_bounce_data := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.BOUNCE)
	var ribbon_bounce_near := _plain_goblin()
	var ribbon_bounce_next := _plain_goblin()
	ribbon_bounce_near.kind = Goblin.Kind.THROWER
	ribbon_bounce_next.kind = Goblin.Kind.THROWER
	scene.add_child(ribbon_bounce_near)
	scene.add_child(ribbon_bounce_next)
	await _frames(1)
	for bounce_kid in [ribbon_bounce_near, ribbon_bounce_next]:
		bounce_kid.set_physics_process(false)
		bounce_kid.max_hp = 1000.0
		bounce_kid.hp = 1000.0
	ribbon_bounce_near.global_position = Vector3(0.0, 500.0, -4.0)
	ribbon_bounce_next.global_position = Vector3(3.0, 500.0, -4.0)
	await _frames(1)
	var ribbon_bouncer := RibbonBeam.spawn(scene, ribbon_bounce_data, Vector3(0.0, 500.4, 0.0), Vector3.FORWARD)
	var ribbon_bounce_veered := false
	if ribbon_bouncer.segments.size() >= 2:
		var after_goblin: PackedVector3Array = ribbon_bouncer.segments[1]
		var veer := (after_goblin[1] - after_goblin[0]).normalized()
		ribbon_bounce_veered = veer.x > 0.5 and veer.z < 0.5
	_check(ribbon_bounce_veered,
		"a ribbon that bounces off a goblin veers to the next goblin, not back at her")
	await _frames(2)
	_check(ribbon_bounce_near.hp < 1000.0 and ribbon_bounce_next.hp < 1000.0,
		"the bounced ribbon cuts both goblins")
	ribbon_bouncer.queue_free()
	ribbon_bounce_near.queue_free()
	ribbon_bounce_next.queue_free()
	# Bounce off an object still reflects off it as before.
	var ribbon_wall_hit := Grey.static_box(scene, Vector3(0.0, 600.4, -5.0), Vector3(6.0, 4.0, 0.4), Color(0.5, 0.5, 0.5))
	await _frames(1)
	var ribbon_wall_bouncer := RibbonBeam.spawn(scene, ribbon_bounce_data, Vector3(0.0, 600.4, 0.0), Vector3.FORWARD)
	var ribbon_wall_veered := false
	if ribbon_wall_bouncer.segments.size() >= 2:
		var off_wall: PackedVector3Array = ribbon_wall_bouncer.segments[1]
		ribbon_wall_veered = (off_wall[1] - off_wall[0]).normalized().z > 0.5
	_check(ribbon_wall_veered, "a ribbon that bounces off a wall still reflects off it")
	ribbon_wall_bouncer.queue_free()
	ribbon_wall_hit.queue_free()
	# Twin: soup fires two full glyph spreads, bubbles fire two bursts of six.
	var twin_origin := Vector3(0.0, 700.0, 0.0)
	var twin_dir := Vector3.FORWARD
	var twin_before: Array = []
	for shot in ProjectilePool.live():
		twin_before.append(shot.get_instance_id())
	var soup_twin := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.ALPHABET_SOUP, SpellSpec.Twist.TWIN)
	player.caster._launch_volley(soup_twin, twin_origin, twin_dir)
	player.caster._fire_second(soup_twin, twin_origin, twin_dir)
	await _frames(12)
	var soup_shots: Array = []
	for shot in ProjectilePool.live():
		if not twin_before.has(shot.get_instance_id()):
			soup_shots.append(shot)
	_check(soup_shots.size() == soup_twin.count * 2,
		"twin soup fires two full spreads (%d pellets)" % soup_shots.size())
	var soup_early := 0
	var soup_late := 0
	var soup_widest := 0.0
	for shot in soup_shots:
		var rel: Vector3 = shot.global_position - twin_origin
		var along := rel.dot(twin_dir)
		var aside := (rel - twin_dir * along).length()
		if along > 4.2:
			soup_late += 1
		elif along < 3.6:
			soup_early += 1
		soup_widest = maxf(soup_widest, aside)
	_check(soup_early == soup_twin.count and soup_late == soup_twin.count,
		"the twin soup spreads fly as two groups of %d (%d and %d)" % [soup_twin.count, soup_early, soup_late])
	_check(soup_widest > 0.1, "each twin soup spread keeps the glyph shape (%.2f m wide)" % soup_widest)
	for shot in soup_shots:
		if shot.active:
			shot.deactivate()
	var bubble_twin := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.BUBBLE_SOLUTION, SpellSpec.Twist.TWIN)
	twin_before.clear()
	for shot in ProjectilePool.live():
		twin_before.append(shot.get_instance_id())
	player.caster._launch_volley(bubble_twin, twin_origin, twin_dir)
	player.caster._fire_second(bubble_twin, twin_origin, twin_dir)
	# The second burst waits longer than the others, so the two bursts do not overlap.
	await _frames(30)
	var bubble_twin_shots: Array = []
	for shot in ProjectilePool.live():
		if not twin_before.has(shot.get_instance_id()):
			bubble_twin_shots.append(shot)
	_check(bubble_twin_shots.size() == 12, "twin bubbles fire 12 bubbles (%d)" % bubble_twin_shots.size())
	var bubble_first := 0
	var bubble_second := 0
	for shot in bubble_twin_shots:
		var along: float = (shot.global_position - twin_origin).dot(twin_dir)
		if along > 1.8:
			bubble_first += 1
		elif along < 1.4:
			bubble_second += 1
	_check(bubble_first == 6 and bubble_second == 6,
		"twin bubbles leave in two separate bursts of 6 (%d and %d)" % [bubble_first, bubble_second])
	for shot in bubble_twin_shots:
		if shot.active:
			shot.deactivate()
	# Twin ribbon: the second ribbon strikes the closest enemy to the first target.
	var twin_ribbon := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.TWIN)
	var ribbon_home: Vector3 = player.global_position
	player.global_position = Vector3(0.0, 800.0, 0.0)
	player.velocity = Vector3.ZERO
	await _frames(2)
	var twin_cam: Vector3 = -player.cam_pivot.global_transform.basis.z
	twin_cam.y = 0.0
	var twin_ahead := twin_cam.normalized()
	var twin_side := twin_ahead.cross(Vector3.UP).normalized()
	var ribbon_first_mark := _plain_goblin()
	var ribbon_next_mark := _plain_goblin()
	ribbon_first_mark.kind = Goblin.Kind.THROWER
	ribbon_next_mark.kind = Goblin.Kind.THROWER
	scene.add_child(ribbon_first_mark)
	scene.add_child(ribbon_next_mark)
	await _frames(1)
	for mark_kid in [ribbon_first_mark, ribbon_next_mark]:
		mark_kid.set_physics_process(false)
		mark_kid.max_hp = 1000.0
		mark_kid.hp = 1000.0
	ribbon_first_mark.global_position = player.global_position + twin_ahead * 4.0 + Vector3.UP * 0.2
	ribbon_next_mark.global_position = ribbon_first_mark.global_position + twin_side * 1.5
	await _frames(2)
	_check(player.caster.aim_target() == ribbon_first_mark, "the twin ribbon aims at the target on the reticle")
	var ribbon_ground: Node = player.get_parent()
	var ribbons_before := 0
	for node in ribbon_ground.get_children():
		if node is RibbonBeam and not node.is_queued_for_deletion():
			ribbons_before += 1
	player.caster._fire(twin_ribbon)
	var ribbons_now: Array = []
	for node in ribbon_ground.get_children():
		if node is RibbonBeam and not node.is_queued_for_deletion():
			ribbons_now.append(node)
	_check(ribbons_now.size() == ribbons_before + 1, "twin ribbon starts with one ribbon")
	await _frames(12)
	var ribbons_after: Array = []
	for node in ribbon_ground.get_children():
		if node is RibbonBeam and not node.is_queued_for_deletion():
			ribbons_after.append(node)
	_check(ribbons_after.size() == ribbons_before + 2, "twin ribbon shoots a second ribbon")
	var ribbon_second: RibbonBeam = null
	for node in ribbons_after:
		if not ribbons_now.has(node):
			ribbon_second = node
	var second_on_next := false
	if ribbon_second != null and not ribbon_second.segments.is_empty():
		var second_end: Vector3 = ribbon_second.segments[0][1]
		second_on_next = second_end.distance_to(ribbon_next_mark.global_position + Vector3.UP * 0.3) < 1.0
	_check(second_on_next, "the second ribbon strikes the closest enemy to the first target")
	_check(ribbon_first_mark.hp < 1000.0 and ribbon_next_mark.hp < 1000.0, "both ribbons cut their own goblin")
	for node in ribbons_after:
		node.queue_free()
	ribbon_first_mark.queue_free()
	ribbon_next_mark.queue_free()
	player.global_position = ribbon_home
	player.velocity = Vector3.ZERO
	await _frames(2)
	if child_shot.active:
		child_shot.deactivate()
	line_a.queue_free()
	line_b.queue_free()
	_check(scatter_a.y > 0.0 and is_equal_approx(scatter_a.length(), 10.0),
		"the beanbag leaves the surface and keeps its speed")

	# ---------------------------------------------------------- B3: bubbles drift
	print("[smoke] drifting bubbles")
	var bubble_data := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.BUBBLE_SOLUTION, SpellSpec.Twist.NONE)
	_check(bubble_data.fuse <= 0.0, "a bubble has no fuse")
	_check(bubble_data.lifetime >= 10.0, "a bubble lives long enough to drift (%.1f s)" % bubble_data.lifetime)
	var drifter := ProjectilePool.acquire()
	drifter.launch(bubble_data, Vector3(0.0, 40.0, 0.0), Vector3.UP)
	await _frames(70)
	_check(drifter.active, "a bubble still drifts a second after the cast")
	_check(drifter.global_position.y > 42.0, "the bubble keeps moving (y %.1f)" % drifter.global_position.y)
	if drifter.active:
		drifter.deactivate()
	var popper := ProjectilePool.acquire()
	popper.launch(bubble_data, Vector3(0.0, 2.0, 0.0), Vector3.DOWN)
	# A bubble drifts slowly, so two metres down takes a while.
	await _frames(150)
	_check(not popper.active, "a bubble bursts when it hits something")

	# ---------------------------------------------------------- C: Toad
	print("[smoke] toad conversion")
	var toads_before := get_tree().get_nodes_in_group("toad").size()
	var goblin := _plain_goblin()
	scene.add_child(goblin)
	goblin.global_position = Vector3(3.0, 0.4, 8.0)
	await _frames(2)
	var toad_spell := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.PINCH, SpellSpec.Twist.TOAD)
	goblin.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, goblin.global_position, null, toad_spell))
	await _frames(2)
	var toads_now := get_tree().get_nodes_in_group("toad").size()
	_check(toads_now > toads_before, "Toad turns a monster into a toad (%d -> %d)" % [toads_before, toads_now])
	_check(GameState.toads_made > 0, "the toad counter moved")

	# §5.1: Toad is a status — the smoke lingers, so she sees it before the kill
	print("[smoke] toad smoke")
	var smoker := _plain_goblin()
	scene.add_child(smoker)
	smoker.global_position = Vector3(5.0, 0.4, 8.0)
	await _frames(2)
	smoker.take_hit(DamageInfo.make(1.0, SpellSpec.Glitter.RED, smoker.global_position, null, toad_spell))
	await _frames(2)
	_check(not smoker.dead and smoker.toading > 0.0, "a Toad hit leaves the monster alive and smoking")
	_check(smoker.burning > 0.0, "green smoke stacks with the burn the same hit applied")
	_check(get_tree().get_nodes_in_group("smoke").size() > 0, "the green smoke is actually in the world")

	# A live smoking monster must not turn a neighbour's plain death into a toad.
	var bystander := _plain_goblin()
	scene.add_child(bystander)
	bystander.global_position = Vector3(7.0, 0.4, 8.0)
	await _frames(2)
	_check(smoker.toading > 0.0, "the smoker is still smoking beside the bystander")
	var toads_before_bystander := GameState.toads_made
	var uncursed_before_bystander := GameState.monsters_uncursed
	bystander.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.BLUE, bystander.global_position, null, null))
	await _frames(2)
	_check(GameState.toads_made == toads_before_bystander, "a plain kill beside a smoking monster is not a toad")
	_check(GameState.monsters_uncursed == uncursed_before_bystander + 1, "the bystander walks away as a person")

	var toads_before_smoke := GameState.toads_made
	var uncursed_before := GameState.monsters_uncursed
	smoker.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.BLUE, smoker.global_position, null, null))
	await _frames(2)
	_check(GameState.toads_made == toads_before_smoke + 1, "a killing blow of any colour while smoking makes a toad")
	_check(GameState.monsters_uncursed == uncursed_before, "the toad cancels the walk-away death")

	# a monster that never smoked still turns back into a person
	var clean := _plain_goblin()
	scene.add_child(clean)
	clean.global_position = Vector3(7.0, 0.4, 8.0)
	await _frames(2)
	var toads_before_clean := GameState.toads_made
	var uncursed_before_clean := GameState.monsters_uncursed
	clean.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.BLUE, clean.global_position, null, null))
	await _frames(2)
	_check(GameState.toads_made == toads_before_clean, "without smoke a kill is not a toad")
	_check(GameState.monsters_uncursed == uncursed_before_clean + 1, "without smoke the person walks away as before")

	# ---------------------------------------------------------- D: the cat
	print("[smoke] cat knock pays double")
	var high_prop: Destructible = null
	for node in get_tree().get_nodes_in_group("high_shelf"):
		high_prop = node as Destructible
		break
	_check(high_prop != null, "the level has a shelf line")
	if high_prop != null:
		var found_before_knock := ComponentPocket.found_count()
		var drops_before_knock := _component_drops().size()
		var shelf_y := high_prop.global_position.y
		high_prop.knock_down(Vector3(0.0, 0.0, 1.0))
		_check(high_prop.falling, "a knocked prop falls off the shelf instead of breaking on it")
		# A hit stop elsewhere can slow the drop, so wait for it to fall instead of
		# counting frames.
		for _try in 120:
			await _frames(1)
			if high_prop.global_position.y < shelf_y - 0.05:
				break
		_check(high_prop.global_position.y < shelf_y, "it drops away from the shelf (%.2f m)" % high_prop.global_position.y)
		var landed := false
		for _try in 60:
			await _frames(6)
			if high_prop.broken:
				landed = true
				break
		_check(landed, "it breaks when it hits the ground")
		if landed:
			_check(high_prop.global_position.y - high_prop.size.y * 0.5 < 0.5,
				"the break happens at the floor (%.2f m up)" % (high_prop.global_position.y - high_prop.size.y * 0.5))
		_check(ComponentPocket.found_count() == found_before_knock, "a knock does not credit a sticker on the spot")
		var near_knock_drops := 0
		for dropped in _component_drops():
			if dropped.global_position.distance_to(high_prop.global_position) < 3.0:
				near_knock_drops += 1
		_check(near_knock_drops <= 1, "a knock throws out at most one spell sticker (%d)" % near_knock_drops)

	# ---------------------------------------------------------- E: the economy
	print("[smoke] economy")
	var broken_before := GameState.props_broken
	var pot := Destructible.make(wall, Vector3(6.0, 0.4, 9.0), SpellSpec.PropMaterial.CERAMIC, Vector3(0.4, 0.4, 0.4), Color(0.8, 0.4, 0.3))
	await _frames(2)
	var drops_before_pot := _component_drops().size()
	pot.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, pot.global_position, null, null))
	_check(Engine.time_scale < 1.0, "a break holds time for a moment (%.2f)" % Engine.time_scale)
	await _frames(2)
	# Another prop may break in the same moment (a fire still burning from an earlier
	# test), so wait for the pot's break to count instead of demanding exactly one more.
	_check(GameState.props_broken >= broken_before + 1,
		"breaking counts toward the rank stat (%d -> %d)" % [broken_before, GameState.props_broken])
	_check(_component_drops().size() <= drops_before_pot + 1, "a broken prop throws out at most one spell sticker")
	_check(is_equal_approx(DestructionManager.STICKER_DROP_CHANCE, 0.10)
			and is_equal_approx(DestructionManager.HEART_DROP_CHANCE, 0.25),
		"a broken prop has a 10% chance of a spell sticker and a 25% chance of a heart")
	_check(GlitterPouch.count(SpellSpec.Glitter.SILVER) > 0, "there is always silver")
	var jar_near_pot := false
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		var found: GlitterCache = node
		if found != null and found.global_position.distance_to(pot.global_position) < 2.5:
			jar_near_pot = true
	_check(jar_near_pot, "breaking a prop leaves a jar of glitter on the floor")
	# The freeze must end by itself, or the game would stay slow for good. A break
	# somewhere else can start a new freeze in the same moment, so wait for the clock to
	# come back rather than read one instant, with a cap so a stuck freeze still fails.
	var thaw := Time.get_ticks_msec()
	while not is_equal_approx(Engine.time_scale, 1.0) and Time.get_ticks_msec() - thaw < 1000:
		await get_tree().physics_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "time starts again after a break (%.2f)" % Engine.time_scale)
	# The kick is for a break near her, so measure one at her feet.
	var kick_before: float = player._kick
	var near_pot := Destructible.make(wall, player.global_position + Vector3(1.5, 0.0, 0.0),
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.3, 0.3), Color(0.8, 0.4, 0.3))
	await _frames(2)
	near_pot.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, near_pot.global_position, null, null))
	_check(absf(player._kick) > absf(kick_before), "a break beside her kicks the view (%.3f)" % player._kick)
	near_pot.queue_free()

	# ---------------------------------------------------------- E2: pickups
	print("[smoke] picking things up")
	# A break earlier in this test leaves a jar where it fell, often in her reach. The
	# magnet would pull that jar in while the test jar is on its way, and its glitter
	# would be counted with the test jar's. Clear every jar she can reach first.
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		var stray := node as Node3D
		if stray != null and stray.global_position.distance_to(player.global_position) < Pickup.MAGNET_RADIUS + 0.5:
			stray.queue_free()
	await _frames(2)
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	var jar := GlitterCache.make(wall, player.global_position + Vector3(1.1, 0.1, 0.0), SpellSpec.Glitter.RAINBOW, 4)
	# The magnet works on physics frames, so wait for the jar to go rather than count
	# process frames, which can pass while the jar is still on its way in.
	for _try in 120:
		await _frames(1)
		if not is_instance_valid(jar):
			break
	_check(not is_instance_valid(jar), "a jar a step away is pulled in and taken")
	_check(GlitterPouch.count(SpellSpec.Glitter.RAINBOW) == 4, "the jar pays exactly what it held (%d)" % GlitterPouch.count(SpellSpec.Glitter.RAINBOW))

	# There is no cap on the whole pouch: only each colour's jar matters. A green jar
	# is taken while the other colours are full.
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	GlitterPouch.add(SpellSpec.Glitter.SILVER, GlitterPouch.CAP_PER_COLOUR)
	GlitterPouch.add(SpellSpec.Glitter.BLUE, GlitterPouch.CAP_PER_COLOUR)
	GlitterPouch.add(SpellSpec.Glitter.RED, GlitterPouch.CAP_PER_COLOUR)
	GlitterPouch.add(SpellSpec.Glitter.GREEN, 10)
	var green_jar := GlitterCache.make(wall, player.global_position + Vector3(1.1, 0.1, 0.0),
		SpellSpec.Glitter.GREEN, 5)
	for _try in 120:
		await _frames(1)
		if not is_instance_valid(green_jar):
			break
	_check(not is_instance_valid(green_jar),
		"a green jar is taken while the other colours are full")
	_check(GlitterPouch.count(SpellSpec.Glitter.GREEN) == 15,
		"the green jar pays its full amount (%d)" % GlitterPouch.count(SpellSpec.Glitter.GREEN))
	# A full colour jar with a full Silver jar stays on the floor and says which jar is full.
	GlitterPouch.add(SpellSpec.Glitter.GREEN, GlitterPouch.CAP_PER_COLOUR)
	var full_toasts: Array[String] = []
	var hear_full := func(line: String) -> void: full_toasts.append(line)
	GameState.toast.connect(hear_full)
	var blocked_jar := GlitterCache.make(wall, player.global_position + Vector3(1.1, 0.1, 0.0),
		SpellSpec.Glitter.GREEN, 5)
	var refused := false
	for _try in 120:
		await _frames(1)
		if not is_instance_valid(blocked_jar) or blocked_jar._refuse_timer > 0.0:
			refused = true
			break
	GameState.toast.disconnect(hear_full)
	_check(refused and is_instance_valid(blocked_jar),
		"a full green jar stays on the floor when silver is full too")
	var said_jar := false
	for line in full_toasts:
		if line.contains("Green jar is full"):
			said_jar = true
	_check(said_jar, "a full green jar says the green jar is full")
	if is_instance_valid(blocked_jar):
		blocked_jar.queue_free()
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	await _frames(2)

	# a sticker cache gives its sticker every time. An empty book is the campaign start,
	# not the demo start, so ask for it. Clear the stickers earlier breaks threw on the
	# floor first: one of them beside her would be pulled in during the same frames and
	# counted with the cache.
	for node in get_tree().get_nodes_in_group("component_drop"):
		if is_instance_valid(node):
			node.queue_free()
	await _frames(2)
	ComponentPocket.reset_level(false)
	GameState.new_sticker_found.connect(scene.spellbook._on_new_sticker_found)
	var bag := ComponentCache.make(wall, player.global_position + Vector3(-1.0, 0.1, 0.0), SpellSpec.Carrier.PINCH)
	# Wait for the cache to be pulled in and taken, not for a fixed number of frames:
	# a hit stop or a slow process frame must not eat the wait.
	for _try in 180:
		if ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
			break
		await _frames(1)
	_check(ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH), "a sticker cache adds its sticker to the book")
	_check(scene.spellbook.is_open(), "a new sticker opens the book at once")
	var noted: SpellSticker = scene.spellbook.noted_sticker()
	_check(noted != null and noted.kind == SpellSticker.Kind.CARRIER and noted.value == SpellSpec.Carrier.PINCH,
		"the book rings the sticker she just found")
	_check(scene.spellbook.note_text() == "A new sticker!", "a note says a new sticker arrived")
	if scene.spellbook.is_open():
		scene.spellbook.close()
	GameState.new_sticker_found.disconnect(scene.spellbook._on_new_sticker_found)
	# The book was open over the pickup, and a paused tree does not run its shrink, so
	# wait for the cache to pop and free itself.
	for _try in 180:
		if not is_instance_valid(bag):
			break
		await _frames(1)
	_check(not is_instance_valid(bag), "a sticker cache beside her is pulled in and taken")
	var bag_again := ComponentCache.make(wall, player.global_position + Vector3(-1.0, 0.1, 0.0), SpellSpec.Carrier.PINCH)
	for _try in 180:
		if ComponentPocket.copy_count(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH) == 2:
			break
		await _frames(1)
	_check(ComponentPocket.found_count() == 2
			and ComponentPocket.copy_count(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH) == 2,
		"a cache found again gives a duplicate copy (%d copies)" % ComponentPocket.copy_count(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH))

	# The playground gives exactly four glitter colours, and each one opens a town exit.
	_check(ComponentPocket.PLAYGROUND_GLITTERS.size() == 4
		and ComponentPocket.PLAYGROUND_GLITTERS.has(SpellSpec.Glitter.YELLOW)
		and not ComponentPocket.PLAYGROUND_GLITTERS.has(SpellSpec.Glitter.RAINBOW)
		and not ComponentPocket.PLAYGROUND_GLITTERS.has(SpellSpec.Glitter.SILVER),
		"the playground can give only green, blue, red or yellow glitter")
	_check(SpellSpec.glitter_name(0) != "" and ComponentPocket.OPEN_EXITS.get(SpellSpec.Glitter.GREEN) == "hospital"
		and ComponentPocket.OPEN_EXITS.get(SpellSpec.Glitter.BLUE) == "open_air_market"
		and ComponentPocket.OPEN_EXITS.get(SpellSpec.Glitter.RED) == "school"
		and ComponentPocket.OPEN_EXITS.get(SpellSpec.Glitter.YELLOW) == "laundromat_fire_station",
		"green opens the hospital, blue the market, red the school and yellow the laundromat")
	ComponentPocket.reset_level(false)
	GameState.open_exit = ""
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.GREEN)
	_check(GameState.open_exit == "hospital", "finding green glitter opens the hospital")
	ComponentPocket.reset_level(false)
	GameState.open_exit = ""
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.BLUE)
	_check(GameState.open_exit == "open_air_market", "finding blue glitter opens the open air market")
	ComponentPocket.reset_level(false)
	GameState.open_exit = ""
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.RED)
	_check(GameState.open_exit == "school", "finding red glitter opens the school")
	ComponentPocket.reset_level(false)
	GameState.open_exit = ""
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.YELLOW)
	_check(GameState.open_exit == "laundromat_fire_station", "finding yellow glitter opens the laundromat and fire station")
	# The roll gives one new sticker of each kind, never one she already holds.
	ComponentPocket.reset_level()
	GameState.open_exit = ""
	var rolled_play := ComponentPocket.roll_playground_stickers()
	var rolled_glitter := int(rolled_play.get("glitter", -1))
	var rolled_carrier := int(rolled_play.get("carrier", -1))
	var rolled_twist := int(rolled_play.get("twist", -1))
	_check(ComponentPocket.PLAYGROUND_GLITTERS.has(rolled_glitter)
		and rolled_carrier >= 0 and not ComponentPocket.has_carrier(rolled_carrier)
		and rolled_twist > SpellSpec.Twist.NONE and not ComponentPocket.has_twist(rolled_twist),
		"the playground rolls one new glitter, carrier and twist")
	ComponentPocket.reset_level(false)

	# a sticker is a physical drop: it bounces, rests, and is hers only when fetched
	var drop := ComponentDrop.make(wall, player.global_position + Vector3(6.0, 0.4, 0.0), -1, -1,
		Vector3(1.5, 3.2, 0.5), SpellSpec.Glitter.GREEN)
	_check(drop != null, "a sticker drop is thrown into the world")
	if drop != null:
		var drop_kind := ComponentPocket.KIND_GLITTER
		var drop_value: int = SpellSpec.Glitter.GREEN
		# A high throw can bounce for over a second, so wait for it to rest instead of
		# counting a fixed number of frames.
		for _try in 300:
			await _frames(1)
			if not is_instance_valid(drop) or not drop.is_flying():
				break
		_check(is_instance_valid(drop) and not drop.is_flying(), "the sticker bounces and comes to rest")
		_check(not ComponentPocket.is_found(drop_kind, drop_value), "the sticker is not credited until it is fetched")
		if is_instance_valid(drop):
			drop.global_position = player.global_position + Vector3(0.4, 0.3, 0.0)
			await _frames(20)
			_check(ComponentPocket.is_found(drop_kind, drop_value), "walking over the sticker adds it to the book")

	# §6.2/§5.5: a defeated enemy pays a heart sticker or torn piece and a small jar of
	# glitter. Like a broken object, it has a 10% chance of a random spell sticker.
	print("[smoke] enemy loot")
	var victim := _plain_goblin()
	scene.add_child(victim)
	victim.global_position = Vector3(9.0, 0.4, 9.0)
	await _frames(2)
	var kill_pos: Vector3 = victim.global_position
	var drops_before_kill := _component_drops().size()
	var hearts_before_kill := get_tree().get_nodes_in_group("heart_sticker").size()
	victim.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, kill_pos, null, null))
	await _frames(2)
	_check(is_equal_approx(DestructionManager.STICKER_DROP_CHANCE, 0.10),
		"a defeated enemy has a 10% chance of a spell sticker, like a broken object")
	_check(_component_drops().size() <= drops_before_kill + 1,
		"a defeated enemy drops at most one spell sticker")
	_check(get_tree().get_nodes_in_group("heart_sticker").size() > hearts_before_kill,
		"a defeated enemy always drops a heart sticker or torn piece")
	var jar_by_kill := false
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		var dropped: GlitterCache = node
		if dropped != null and dropped.global_position.distance_to(kill_pos) < 3.0:
			jar_by_kill = true
	_check(jar_by_kill, "a defeated enemy drops glitter")
	var enemy_drops_before := {}
	for enemy_drop in _component_drops():
		enemy_drops_before[enemy_drop] = true
	var enemy_loot_spot := kill_pos + Vector3(0.0, 0.0, 1.5)
	for _enemy_roll in 60:
		DestructionManager.drop_monster_loot(enemy_loot_spot)
	await _frames(2)
	var enemy_stickers := 0
	for enemy_drop in _component_drops():
		if not enemy_drops_before.has(enemy_drop) \
				and enemy_drop.global_position.distance_to(enemy_loot_spot) < 4.0:
			enemy_stickers += 1
	_check(enemy_stickers > 0 and enemy_stickers < 60,
		"plain enemies drop spell stickers some of the time (%d from 60)" % enemy_stickers)

	# §5.5: Silver is a regular drop colour. Breaks, enemies and spare stickers pick
	# from every colour she has found, Silver included, with the same chance for each,
	# even when the pouch already holds plenty of Silver.
	print("[smoke] silver drops like the other colours")
	ComponentPocket.reset_level(false)
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.RED)
	ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.BLUE)
	GameState.open_exit = ""
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	GlitterPouch.add(SpellSpec.Glitter.SILVER, GlitterPouch.CAP_PER_COLOUR)
	var tally := {}
	for _roll in 300:
		var picked: int = GlitterPouch.loot_colour()
		tally[picked] = int(tally.get(picked, 0)) + 1
	_check(tally.has(SpellSpec.Glitter.SILVER) and tally.has(SpellSpec.Glitter.RED)
			and tally.has(SpellSpec.Glitter.BLUE)
			and int(tally[SpellSpec.Glitter.SILVER]) > 60,
		"with Silver in stock, random loot still pays Silver as often as other colours (%s)" % str(tally))
	var silver_spot := Vector3(-9.0, 0.4, 9.0)
	var jars_before := {}
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		jars_before[node] = true
	var any_silver_jar := false
	var drops_before_spot := {}
	for node in get_tree().get_nodes_in_group("component_drop"):
		drops_before_spot[node] = true
	var hearts_before_spot := {}
	for node in get_tree().get_nodes_in_group("heart_sticker"):
		hearts_before_spot[node] = true
	var sticker_drops_before := _component_drops().size()
	for _drop in 60:
		DestructionManager.drop_loot(silver_spot, SpellSpec.PropMaterial.WOOD, false)
	await _frames(2)
	var new_break_stickers := _component_drops().size() - sticker_drops_before
	_check(new_break_stickers > 0 and new_break_stickers < 60,
		"breaks throw out random spell stickers some of the time (%d from 60 breaks)" % new_break_stickers)
	var new_break_hearts := 0
	for heart_node in get_tree().get_nodes_in_group("heart_sticker"):
		if not hearts_before_spot.has(heart_node) \
				and (heart_node as Node3D).global_position.distance_to(silver_spot) < 4.0:
			new_break_hearts += 1
	_check(new_break_hearts > 0 and new_break_hearts < 60,
		"breaks drop a heart sticker or piece some of the time (%d from 60 breaks)" % new_break_hearts)
	for rich_node in get_tree().get_nodes_in_group("glitter_drop"):
		var rich_jar := rich_node as GlitterCache
		if rich_jar != null and not jars_before.has(rich_node) \
				and rich_jar.global_position.distance_to(silver_spot) < 4.0 \
				and rich_jar.colour == SpellSpec.Glitter.SILVER:
			any_silver_jar = true
	_check(any_silver_jar, "breaks leave Silver jars while Silver is in stock")
	for rich_node in get_tree().get_nodes_in_group("glitter_drop"):
		if rich_node is GlitterCache and not jars_before.has(rich_node) \
				and (rich_node as GlitterCache).global_position.distance_to(silver_spot) < 4.0:
			(rich_node as GlitterCache).queue_free()
	for loose_node in get_tree().get_nodes_in_group("component_drop"):
		if not drops_before_spot.has(loose_node) and (loose_node as Node3D).global_position.distance_to(silver_spot) < 4.0:
			loose_node.queue_free()
	for heart_node in get_tree().get_nodes_in_group("heart_sticker"):
		if not hearts_before_spot.has(heart_node) \
				and (heart_node as Node3D).global_position.distance_to(silver_spot) < 4.0:
			heart_node.queue_free()
	await _frames(1)

	# Random dropped stickers: carriers and twists are common, and a colour sticker
	# is very rare and only ever a colour she has already found.
	print("[smoke] random sticker drops")
	ComponentPocket.reset_level(false)
	var rarity_colour := 0
	var rarity_bad_colour := false
	for _roll in 800:
		var rolled_sticker := ComponentPocket.roll_sticker_drop()
		if rolled_sticker.x == ComponentPocket.KIND_GLITTER:
			rarity_colour += 1
			if not ComponentPocket.has_glitter(rolled_sticker.y):
				rarity_bad_colour = true
	_check(800 - rarity_colour > 700,
		"nearly every random sticker is a carrier or a twist (%d of 800)" % (800 - rarity_colour))
	_check(rarity_colour > 0 and rarity_colour <= 40,
		"a glitter colour sticker is very rare (%d of 800)" % rarity_colour)
	_check(not rarity_bad_colour, "a random colour sticker is always one she has already found")

	# §5.5: components in her pocket always leave a colour she can pay with
	print("[smoke] glitter reserve")
	ComponentPocket.reset_level(false)
	ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH)
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	_check(GlitterPouch.total() == 0, "the pouch can be drained to nothing")
	# The reserve lands after 1.5 s of game time, and a slow moment stretches that, so
	# wait for the Silver to land instead of counting frames.
	for _try in 300:
		if GlitterPouch.total() > 0:
			break
		await _frames(1)
	var reserve: int = GlitterPouch.total()
	_check(reserve > 0 and ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH),
		"a found carrier sticker refills the pouch (%d Silver)" % reserve)

	# ---------------------------------------------------------- F: movement numbers
	print("[smoke] movement")
	_check(is_equal_approx(Girl.RUN_SPEED, 4.5), "run speed is 4.5 m/s")
	_check(is_equal_approx(Girl.JUMP_VELOCITY, 8.4), "jump velocity is 8.4 m/s")
	_check(is_equal_approx(Girl.COYOTE_TIME, 0.12), "coyote time is 0.12 s")
	_check(is_equal_approx(Girl.DASH_COOLDOWN, 0.8), "dash cooldown is 0.8 s")

	# ---------------------------------------------------------- saved settings
	print("[smoke] settings")
	var settings_file := "user://settings_test.cfg"
	Settings.reset_defaults()
	_check(is_equal_approx(Settings.sensitivity, 1.0) and not Settings.invert_y
		and is_equal_approx(Settings.volume, Settings.DEFAULT_VOLUME)
		and is_equal_approx(Settings.reticle_size, 1.0)
		and not Settings.skip_replace_warning, "the settings start at their defaults")
	Settings.set_sensitivity(2.0)
	Settings.set_invert_y(true)
	Settings.set_volume(0.5)
	Settings.set_reticle_size(1.5)
	Settings.set_skip_replace_warning(true)
	_check(Settings.save_settings(settings_file), "the settings write to disk")
	Settings.reset_defaults()
	_check(Settings.load_settings(settings_file), "the settings read back from disk")
	_check(is_equal_approx(Settings.sensitivity, 2.0) and Settings.invert_y
		and is_equal_approx(Settings.volume, 0.5) and is_equal_approx(Settings.reticle_size, 1.5)
		and Settings.skip_replace_warning,
		"every saved setting comes back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_file))
	_check(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.05,
		"the volume setting reaches the master bus")
	Settings.set_volume(0.0)
	_check(AudioServer.is_bus_mute(0), "zero volume mutes the master bus")

	# The look reads the settings: sensitivity scales it and invert Y turns it around.
	Settings.reset_defaults()
	var plain_look: float = player.look_delta(Vector2(0.0, 20.0)).y
	Settings.set_invert_y(true)
	var flipped_look: float = player.look_delta(Vector2(0.0, 20.0)).y
	_check(plain_look < 0.0 and flipped_look > 0.0 and is_equal_approx(plain_look, -flipped_look),
		"invert Y turns the look around")
	Settings.set_invert_y(false)
	Settings.set_sensitivity(2.0)
	_check(is_equal_approx(player.look_delta(Vector2(0.0, 20.0)).y, plain_look * 2.0),
		"mouse sensitivity scales the look")
	Settings.reset_defaults()

	# ---------------------------------------------------------- G: the level
	print("[smoke] level")
	_check(GameState.props_broken > 0, "props broke during the run")
	var level = scene.level
	_check(level != null and level.pinata != null, "the piñata exists")
	_check(get_tree().get_nodes_in_group("breakable").size() > 40, "the playground is furnished (%d breakables)" % get_tree().get_nodes_in_group("breakable").size())

	# ---------------------------------------------------------- H: movement
	print("[smoke] walking and jumping")
	await _alive()
	var start: Vector3 = player.global_position
	Input.action_press("move_forward", 1.0)
	await _frames(60)
	Input.action_release("move_forward")
	var travelled := start.distance_to(player.global_position)
	_check(travelled > 2.0, "holding forward walks her (%.2f m in a second)" % travelled)
	_check(player.global_position.y > -2.0, "she did not fall through the playground")

	# She has to be on the floor for a jump to leave it: one seed can leave her stepping
	# off a kerb as the walk ends.
	for _try in 90:
		if player.is_on_floor():
			break
		await _frames(1)
	await _frames(20)
	var ground_y: float = player.global_position.y
	Input.action_press("jump", 1.0)
	await _frames(6)
	var airborne: bool = player.global_position.y > ground_y + 0.15
	Input.action_release("jump")
	await _frames(70)
	_check(airborne, "jump lifts her off the ground")
	_check(player.is_on_floor(), "she lands again")

	# ---------------------------------------------------------- I: the cat, autonomously
	print("[smoke] the cat does her own thing")
	var cat = scene.cat
	var cat_start: Vector3 = cat.global_position
	# she can be pinned in place for a few seconds by a goblin (HIDE) or a toad, so give
	# her room to finish that and get back to pottering before calling it a failure
	var cat_moved := false
	for _try in 5:
		await _frames(60)
		if cat_start.distance_to(cat.global_position) > 0.25:
			cat_moved = true
			break
	_check(cat_moved, "the cat moves without being told to (state %d)" % cat.state)

	# She has no body to fall, so she is put on the floor once. Her paws, not her belly,
	# must meet it: a cat that hovers reads as a floating box.
	_check(absf(cat.global_position.y - cat._ground_y) < 0.01,
		"the cat stands on the floor (root at %.2f)" % cat.global_position.y)
	_check(cat._legs.size() == 4, "she has four legs on hip pivots")
	_check(absf(cat.ground_gap()) < 0.06,
		"a paw reaches the floor (gap %+.3f m)" % cat.ground_gap())
	# the legs swing with the ground she covers, and diagonals go opposite ways
	cat._walk_cycle(0.1, 0.3)
	_check(cat._walk_clip == "walk", "the walk clip runs when she moves")
	cat._walk_anim.play("walk")
	cat._walk_anim.seek(0.25, true)
	var leg_a: float = cat._legs[0].rotation.x
	var leg_b: float = cat._legs[1].rotation.x
	_check(absf(leg_a) > 0.2, "a leg swings when she walks (%.2f rad)" % leg_a)
	_check(leg_a * leg_b < 0.0, "diagonal legs swing against each other")
	cat._walk_anim.play("stand")
	cat._walk_anim.speed_scale = 1.0
	cat._walk_clip = "stand"

	# §4.2: the leash — she is nobody's companion, but she is not left behind
	print("[smoke] the cat keeps close")
	# The cat's colour hints are for every colour, so find the colour stickers for this
	# stretch of the run.
	for colour in GameState.unlocked_glitter:
		ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, colour)
	GameState.hp = GameState.max_hp()
	GlitterPouch.refill()
	cat._finish_errand()
	cat._errand_cool = 999.0
	cat._waited.clear()
	# The flag latches past the leash line and only lets go inside the comfort band, so
	# give her a few seconds to settle instead of reading one frame of a pull.
	var cat_gap := 0.0
	var cat_settled := false
	for _try in 12:
		await _frames(30)
		cat_gap = cat.global_position.distance_to(player.global_position)
		if not cat.following:
			cat_settled = true
			break
	_check(cat_settled, "the cat is not trailing once she is close again (%.1f m)" % cat_gap)
	cat.global_position = player.global_position + Vector3(12.0, 0.0, 0.0)
	await _frames(2)
	_check(not cat.following, "inside the %.0f m leash she is not hauled back" % Cat.LEASH_DISTANCE)
	cat.global_position = player.global_position + Vector3(16.0, 0.0, 0.0)
	# If she was up on a shelf she hops down before she runs, so wait for the floor and
	# then time the trot itself.
	for _try in 90:
		await _frames(1)
		if cat._height <= 0.01:
			break
	_check(cat.following, "past %.0f m the cat heads for the player" % Cat.LEASH_DISTANCE)
	# A hit stop from a break elsewhere can slow her trot, so wait for the gap to close
	# instead of counting a fixed number of frames. The caps make a stuck cat still fail.
	var gap_mid := 999.0
	for _try in 240:
		await _frames(1)
		gap_mid = cat.global_position.distance_to(player.global_position)
		if gap_mid < 13.0:
			break
	_check(gap_mid < 13.0, "the gap closes while she trails (%.1f m)" % gap_mid)
	var gap_home := 999.0
	for _try in 480:
		await _frames(1)
		gap_home = cat.global_position.distance_to(player.global_position)
		if gap_home < 4.0:
			break
	_check(gap_home < 4.0, "she settles back beside the player (%.1f m)" % gap_home)
	cat.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	await _frames(2)
	_check(not cat.following, "inside the comfort band she picks her own agenda up again")

	# She only picks a shelf she can reach and leave before the leash pulls her back, or
	# she runs at it, gets hauled back and turns round again and again.
	print("[smoke] the cat picks a shelf inside the leash")
	cat.target = null
	var far_shelf := _pick_shelf_near(cat, player, Vector3(0.0, 2.4, -30.0))
	var near_shelf := _pick_shelf_near(cat, player, Vector3(0.0, 2.4, 2.0))
	_check(not cat._shelf_in_range(far_shelf), "a shelf outside her range is not picked")
	_check(cat._shelf_in_range(near_shelf), "a shelf beside the player is in reach")
	cat._pick_target()
	_check(cat.target != null, "a shelf in reach is picked")

	# An errand is the one thing stronger than the leash: dire need, or a thing the
	# player has walked past. She does neither when all is well.
	print("[smoke] the cat runs errands")
	await _alive()
	cat._finish_errand()
	cat._errand_cool = 0.0
	cat.state = Cat.State.IDLE
	cat.target = null
	_check(not cat._need_rescue(), "a witch with hearts and glitter needs no rescue")
	GameState.hp = GameState.PIECE_HP
	cat.state = Cat.State.IDLE
	cat.target = null
	cat._check_errand()
	_check(cat.errand == Cat.Errand.RESCUE, "one heart left sends her off for a shelf")
	_check(cat.target != null and cat.target.is_in_group("high_shelf"), "the rescue is a shelf run")
	_check(cat.state == Cat.State.APPROACH, "she sets off towards it")
	_check(not cat._check_leash(), "on an errand the leash lets her go")
	cat.global_position = player.global_position + Vector3(20.0, 0.0, 0.0)
	_check(not cat._check_leash(), "twenty metres out she is still on the errand")
	cat._finish_errand()
	_check(cat.errand == Cat.Errand.NONE, "the errand ends when she is done")
	GameState.hp = GameState.max_hp()
	GlitterPouch.refill()

	# A hint is only for a real need: a colour that is nearly empty, or a sticker the
	# player has not found. Everything else waits on the floor.
	await _alive()
	cat.global_position = player.global_position + Vector3(0.0, 0.0, 18.0)
	GlitterPouch.spend(SpellSpec.Glitter.BLUE, GlitterPouch.count(SpellSpec.Glitter.BLUE) - 1)
	var missed := GlitterCache.make(cat.get_parent(), cat.global_position + Vector3(1.6, 0.05, 1.6), SpellSpec.Glitter.BLUE, 4)
	var plenty := GlitterCache.make(cat.get_parent(), cat.global_position + Vector3(-2.0, 0.05, 0.0), SpellSpec.Glitter.GREEN, 4)
	var at_hand := GlitterCache.make(cat.get_parent(), player.global_position + Vector3(3.0, 0.05, 0.0), SpellSpec.Glitter.RED, 4)
	await _frames(2)
	_check(cat._hint_need(missed) != "", "a colour she is low on is a need")
	_check(cat._hint_need(plenty) == "", "a colour she has plenty of is not a need")
	var want_kind := -1
	var want_value := -1
	for carrier in GameState.unlocked_carriers:
		if not ComponentPocket.has_carrier(carrier):
			want_kind = ComponentPocket.KIND_CARRIER
			want_value = carrier
			break
	if want_kind < 0:
		for twist in GameState.unlocked_twists:
			if twist != SpellSpec.Twist.NONE and not ComponentPocket.has_twist(twist):
				want_kind = ComponentPocket.KIND_TWIST
				want_value = twist
				break
	if want_kind < 0:
		_check(false, "a sticker is still missing to test with")
	else:
		var wanted_carrier: int = want_value if want_kind == ComponentPocket.KIND_CARRIER else -1
		var wanted_twist: int = SpellSpec.Twist.NONE if want_kind == ComponentPocket.KIND_CARRIER else want_value
		var missing_cache := ComponentCache.make(cat.get_parent(), cat.global_position + Vector3(-4.0, 0.05, 0.0), wanted_carrier, wanted_twist)
		await _frames(2)
		_check(cat._hint_need(missing_cache) != "", "a sticker she has not found is a need")
		missing_cache.queue_free()
	# a sticker already in the book is not worth a hint
	var have_kind := -1
	var have_value := -1
	if not ComponentPocket.found_carriers.is_empty():
		have_kind = ComponentPocket.KIND_CARRIER
		have_value = ComponentPocket.found_carriers[0]
	elif not ComponentPocket.found_twists.is_empty():
		have_kind = ComponentPocket.KIND_TWIST
		have_value = ComponentPocket.found_twists[0]
	if have_kind < 0:
		_check(false, "a found sticker is there to test with")
	else:
		var have := ComponentCache.make(cat.get_parent(), cat.global_position + Vector3(-4.0, 0.05, 0.0),
			have_value if have_kind == ComponentPocket.KIND_CARRIER else -1,
			SpellSpec.Twist.NONE if have_kind == ComponentPocket.KIND_CARRIER else have_value)
		await _frames(2)
		_check(cat._hint_need(have) == "", "a sticker she already has is not a need")
		have.queue_free()
	cat._waited.clear()
	cat._hinted_ids.clear()
	cat._hinted_kinds.clear()
	cat._waited[missed.get_instance_id()] = Cat.HINT_PATIENCE + 1.0
	cat._hint_scan = 0.0
	cat._scan_hints(0.0)
	_check(float(cat._waited.get(at_hand.get_instance_id(), 0.0)) == 0.0,
		"an item near the player is not a hint")
	cat._errand_cool = 0.0
	cat.errand = Cat.Errand.NONE
	cat.state = Cat.State.IDLE
	cat.target = null
	cat._check_errand()
	_check(cat.errand == Cat.Errand.HINT, "she takes a hint for a thing the player needs")
	_check(cat.errand_target == missed, "the hint points at the jar")
	_check(cat.state == Cat.State.HINT, "she sets off to sit by it")
	var meowed := false
	var sat_gap := 99.0
	for _try in 60:
		await _frames(6)
		sat_gap = cat._flat_gap(missed.global_position)
		if cat._meowed:
			meowed = true
			break
	_check(sat_gap < Cat.HINT_SIT_GAP + 0.3, "she walks over to it (%.1f m away)" % sat_gap)
	_check(meowed, "she meows to get the player's attention")
	_check(cat._hinted_ids.has(missed.get_instance_id()), "she remembers what she pointed at")

	# She does not go back for the same kind of thing on the next errand.
	var another := GlitterCache.make(cat.get_parent(), cat.global_position + Vector3(2.2, 0.05, 0.0), SpellSpec.Glitter.BLUE, 4)
	await _frames(2)
	await _alive()
	cat._finish_errand()
	cat._waited.clear()
	cat._waited[another.get_instance_id()] = Cat.HINT_PATIENCE + 1.0
	cat._errand_cool = 0.0
	cat.errand = Cat.Errand.NONE
	cat.state = Cat.State.IDLE
	cat.target = null
	cat._check_errand()
	_check(cat.errand != Cat.Errand.HINT, "a second jar of the same colour is left alone")
	cat._errand_cool = 999.0
	cat.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
	missed.queue_free()
	at_hand.queue_free()
	plenty.queue_free()
	another.queue_free()
	await _frames(2)

	# A whole shelf run: up she goes, she stays up there, works along the shelf and
	# pushes more than one thing off, with a little something in between each push,
	# then hops down by herself. Toads and goblins are put out of her mind first, so
	# this checks the shelf run and not how lucky she is with distractions.
	print("[smoke] the cat works a whole shelf")
	for node in get_tree().get_nodes_in_group("goblin") + get_tree().get_nodes_in_group("toad"):
		cat._ignore_for(node.get_instance_id(), 120.0)
	cat.target = null
	cat.state = Cat.State.IDLE
	cat.following = false
	cat.global_position = player.global_position
	var shelf_run := [
		_pick_shelf_near(cat, player, Vector3(0.0, 2.6, 1.6)),
		_pick_shelf_near(cat, player, Vector3(1.3, 2.6, 1.6)),
		_pick_shelf_near(cat, player, Vector3(2.6, 2.6, 1.6)),
	]
	await _frames(2)
	cat.target = shelf_run[0]
	cat.state = Cat.State.APPROACH
	var saw_shelf := false
	var shelf_high := 0.0
	var poses := {}
	var came_down := false
	var meows_before: int = cat.meow_count
	for _try in 240:
		await _frames(10)
		if cat.state == Cat.State.ON_SHELF:
			saw_shelf = true
			shelf_high = maxf(shelf_high, cat._height)
			if cat._pose_timer > 0.0 and cat._pose > Cat.Pose.NONE:
				poses[cat._pose] = true
		elif saw_shelf:
			came_down = true
			break
	_check(saw_shelf, "the cat climbs up onto the shelf")
	_check(shelf_high > 1.0, "she stays up on the shelf (%.2f m up)" % shelf_high)
	_check(cat.shelf_meows >= cat.shelf_knocks and cat.shelf_meows >= 2,
		"she meows before she knocks each thing off the shelf (%d meows, %d knocks)" % [cat.shelf_meows, cat.shelf_knocks])
	_check(cat.meow_count - meows_before > cat.shelf_knocks,
		"she meows more than once on a shelf run (%d meows)" % (cat.meow_count - meows_before))
	_check(cat.shelf_knocks >= 2, "she knocks more than one thing off the shelf (%d)" % cat.shelf_knocks)
	_check(poses.size() >= 2, "she does more than one little thing between pushes (%d poses)" % poses.size())
	_check(came_down, "she jumps down when she is done")
	if came_down:
		await _frames(60)
		_check(cat._height < 0.05, "she is back on the floor (%.2f m up)" % cat._height)

	# §4.2: she must not loop on the same thing. A scare and a toad both wear off,
	# and she remembers them for a while so she does not go straight back in.
	print("[smoke] the cat does not loop")
	var lurker := _plain_goblin()
	scene.add_child(lurker)
	lurker.global_position = cat.global_position + Vector3(1.0, 0.0, 0.0)
	lurker.move_speed = 0.0
	lurker.throw_cooldown = 9999.0
	var lurker_id := lurker.get_instance_id()
	cat.state = Cat.State.HIDE
	cat._scared_by = lurker
	cat._state_timer = 0.01
	await _frames(4)
	_check(cat._is_ignored(lurker_id), "a goblin that scared her is let go of after the hide")
	_check(not cat._is_ignored(-12345), "a goblin she never met is not ignored")
	lurker.queue_free()

	var toad_nodes := get_tree().get_nodes_in_group("toad")
	if not toad_nodes.is_empty():
		var bait := toad_nodes[0] as Node3D
		var bait_id := bait.get_instance_id()
		cat.state = Cat.State.STALK_TOAD
		cat.toad = bait
		cat._state_timer = 0.01
		await _frames(4)
		_check(cat._is_ignored(bait_id), "a toad she loses interest in is let go of")
	else:
		_check(false, "a toad is in the world to test with")

	# ---------------------------------------------------------- H2: hearts
	print("[smoke] hearts mend her")
	GameState.max_hearts = GameState.START_HEART_CONTAINERS
	GameState.hp = GameState.PIECE_HP
	HeartSticker.make(wall, player.global_position + Vector3(0.9, 0.2, 0.0), GameState.HEART_PIECES)
	await _frames(30)
	_check(is_equal_approx(GameState.hp, GameState.max_hp()),
		"a whole heart sticker fills one heart (%.0f/%.0f HP)" % [GameState.hp, GameState.max_hp()])
	GameState.hp = GameState.PIECE_HP
	HeartSticker.make(wall, player.global_position + Vector3(0.9, 0.2, 0.0), 1)
	await _frames(30)
	_check(is_equal_approx(GameState.hp, GameState.PIECE_HP * 2.0),
		"a torn piece gives one piece back (%d HP)" % int(GameState.hp))
	var spawned_heart := DestructionManager.spawn_heart_drop(player.global_position + Vector3(6.0, 0.5, 0.0), 2)
	_check(spawned_heart != null and spawned_heart.is_in_group("heart_sticker"),
		"a heart sticker can be dropped into the world")
	if spawned_heart != null:
		spawned_heart.queue_free()

	# The rare reward: a container card, +1 maximum heart, and the hole decides the heal.
	var max_before_hearts := GameState.max_hearts
	GameState.hp = GameState.PIECE_HP
	HeartContainer.make(wall, player.global_position + Vector3(0.9, 0.2, 0.0), 0)
	await _frames(30)
	_check(GameState.max_hearts == max_before_hearts + 1, "an empty heart container adds one heart")
	_check(is_equal_approx(GameState.hp, GameState.PIECE_HP), "an empty container heals nothing")
	GameState.hp = GameState.PIECE_HP
	HeartContainer.make(wall, player.global_position + Vector3(0.9, 0.2, 0.0), 2)
	await _frames(30)
	_check(GameState.max_hearts == max_before_hearts + 2, "a second container raises the ceiling again")
	_check(is_equal_approx(GameState.hp, GameState.PIECE_HP + GameState.HP_PER_HEART),
		"the whole heart inside fills one heart (%.0f HP)" % GameState.hp)
	GameState.max_hearts = GameState.START_HEART_CONTAINERS
	GameState.hp = GameState.max_hp()
	await _frames(2)

	# ---------------------------------------------------------- J: zero hearts
	print("[smoke] losing all hearts")
	for i in 4:
		GameState.invuln_timer = 0.0
		player.take_damage(GameState.HP_PER_HEART)
	await _frames(90)
	_check(is_equal_approx(GameState.hp, GameState.max_hp()), "she wakes with full hearts (zero hearts is not death)")
	_check(GameState.running, "the run continues after waking at the lamp post")

	# ---------------------------------------------------------- K: the wand swing
	print("[smoke] hitting with the wand")
	var dummy := _plain_goblin()
	scene.add_child(dummy)
	dummy.global_position = player.global_position + Vector3(sin(player._facing), 0.0, cos(player._facing)) * 0.6
	await _frames(2)
	var hp_before: float = dummy.hp
	_check(player.melee(), "a goblin in reach gets hit")
	_check(is_equal_approx(dummy.hp, hp_before - Girl.MELEE_DAMAGE), "the swing takes %.0f hp (%.1f left)" % [Girl.MELEE_DAMAGE, dummy.hp])
	_check(not player.melee(), "the swing has a cooldown")

	# The left click is the swing while something is close: same button, no glitter.
	# A hit stop elsewhere can slow the wait, so wait for the swing cooldown itself.
	for _try in 180:
		if player._melee_cooldown <= 0.0:
			break
		await _frames(1)
	dummy.global_position = player.global_position + Vector3(sin(player._facing), 0.0, cos(player._facing)) * 0.5
	await _frames(2)
	var dust: int = GlitterPouch.total()
	var hp_click: float = dummy.hp
	Input.action_press("cast", 1.0)
	await _frames(3)
	Input.action_release("cast")
	_check(dummy.hp < hp_click, "left click hits the goblin in reach")
	_check(GlitterPouch.total() == dust, "that swing spends no glitter (%d left)" % GlitterPouch.total())
	var swing_text: String = player.caster.preview_text()
	_check(swing_text.contains("Wand swing"), "the reticle says the click will swing")
	player.caster._cooldown = 0.0

	# Past the reach of the wand the same click is a cast again.
	dummy.global_position = player.global_position + Vector3(sin(player._facing), 0.0, cos(player._facing)) * 9.0
	player.caster._cooldown = 0.0
	await _frames(2)
	_check(not player.has_melee_target(), "a goblin 9 m away is not in reach")
	_check(not player.caster.preview_text().contains("Wand swing"), "out of reach the reticle shows the spell again")
	if dust > 0:
		Input.action_press("cast", 1.0)
		await _frames(3)
		Input.action_release("cast")
		_check(GlitterPouch.total() < dust, "out of reach the click casts and spends glitter")
		player.caster._cooldown = 0.0
	dummy.queue_free()

	# ------------------------------------------- K2: the camera line aims
	# Up in the air nothing else is near the camera line, so only the test target counts.
	print("[smoke] aiming by the camera")
	var aim_start: Vector3 = player.global_position
	# Stand her over a spot with no prop under her. Melee reach is flat, so a prop far
	# below would win the reticle over the goblin on her line.
	var clear := Vector3(0.0, 8.0, 0.0)
	for spot in [Vector3(0.0, 8.0, 0.0), Vector3(8.0, 8.0, 0.0), Vector3(-8.0, 8.0, 0.0),
			Vector3(0.0, 8.0, 8.0), Vector3(0.0, 8.0, -8.0), Vector3(16.0, 8.0, 0.0)]:
		player.global_position = spot
		if player.melee_target() == null:
			clear = spot
			break
	player.global_position = clear
	player.velocity = Vector3.ZERO
	var camera_flat: Vector3 = -player.cam_pivot.global_transform.basis.z
	camera_flat.y = 0.0
	var ahead := camera_flat.normalized()
	var mark := _plain_goblin()
	scene.add_child(mark)
	mark.global_position = player.global_position + ahead * 3.0 + Vector3.UP * 0.2
	await _frames(2)
	_check(player.caster.aim_target() == mark, "the reticle finds the goblin on the camera line")
	var hand: Vector3 = player.aim_origin()
	var to_mark := (mark.global_position + Vector3.UP * 0.3 - hand).normalized()
	_check(player.caster.aim_direction().dot(to_mark) > 0.99, "the cast flies at the goblin")
	_check(player.caster.reticle_point().distance_to(mark.global_position + Vector3.UP * 0.3) < 0.1,
		"the reticle sits on the goblin")

	# The camera tilt does not decide the target. Tilted down at the floor, the goblin
	# ahead is still the nearest thing on the camera heading.
	player._pitch = deg_to_rad(-60.0)
	await _frames(2)
	_check(player.caster.aim_target() == mark, "looking down still picks the goblin ahead")
	player._pitch = -0.22
	await _frames(2)

	# High above the playground nothing is near the camera line, so the cast follows the
	# camera, whatever way she faces.
	# A blast can knock a prop to rest right under her, and the wand reach is flat, so
	# pick a high spot with nothing below it before reading the reticle fallback.
	var sky := Vector3(0.0, 60.0, 0.0)
	for spot in [Vector3(0.0, 60.0, 0.0), Vector3(20.0, 60.0, 0.0), Vector3(-20.0, 60.0, 0.0),
			Vector3(0.0, 60.0, 20.0), Vector3(0.0, 60.0, -20.0), Vector3(30.0, 60.0, 30.0)]:
		player.global_position = spot
		player.velocity = Vector3.ZERO
		await _frames(2)
		if player.melee_target() == null:
			sky = spot
			break
	player.global_position = sky
	mark.global_position = player.global_position + Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	player._yaw += PI * 0.5
	await _frames(2)
	_check(player.caster.aim_target() == null, "nothing near the camera line means no target")
	var cam_line: Vector3 = -player.cam_pivot.global_transform.basis.z
	var cam_level := Vector3(cam_line.x, 0.0, cam_line.z).normalized()
	_check(player.caster.aim_direction().dot(cam_level) > 0.999,
		"the cast follows the camera heading, not where she faces")

	# Looking up still raises the aim. Looking down only levels it.
	player._pitch = deg_to_rad(35.0)
	await _frames(2)
	var up_cast: Vector3 = player.caster.aim_direction()
	_check(up_cast.y > 0.5, "the cast follows the camera up (%.2f)" % up_cast.y)
	player._pitch = deg_to_rad(-70.0)
	await _frames(2)
	var down_cast: Vector3 = player.caster.aim_direction()
	_check(absf(down_cast.y) < 0.01, "looking down levels the cast (%.2f)" % down_cast.y)
	_check(down_cast.dot(cam_level) > 0.999, "a levelled cast keeps the camera heading")
	var low_reticle: Vector3 = player.caster.reticle_point()
	_check(low_reticle.y > player.global_position.y + 0.4,
		"the reticle stays up when she looks down (%.2f m above her feet)" % (low_reticle.y - player.global_position.y))
	player._yaw -= PI * 0.5
	player._pitch = -0.22

	mark.queue_free()
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	await _frames(2)

	# A small prop is a target too. Its middle is its origin, so the shot must aim
	# there: a point 0.3 m up can sit over the top of a low prop and the bolt flies on.
	print("[smoke] aiming at a low prop")
	# The wand reach is flat, so use the high spot with nothing under her.
	player.global_position = sky
	player.velocity = Vector3.ZERO
	player._yaw = 0.0
	player._pitch = 0.0
	await _frames(2)
	var prop_line: Vector3 = -player.cam_pivot.global_transform.basis.z
	prop_line.y = 0.0
	prop_line = prop_line.normalized()
	var low_prop := Destructible.make(scene, player.global_position + prop_line * 3.0 + Vector3.UP * 0.16,
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.3, 0.3), Color(0.9, 0.8, 0.6))
	await _frames(3)
	_check(player.caster.aim_target() == low_prop, "the reticle finds a small prop")
	var low_point: Vector3 = player.caster.reticle_point()
	_check(absf(low_point.y - low_prop.global_position.y) < 0.05,
		"the reticle sits on the prop's middle (%.2f vs %.2f)" % [low_point.y, low_prop.global_position.y])
	var low_hp: float = low_prop.hp
	GlitterPouch.add(SpellSpec.Glitter.RED, 5)
	player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE))
	await _frames(40)
	_check(low_prop.hp < low_hp, "a Pinch shot at a low prop takes hp (%.0f -> %.0f)" % [low_hp, low_prop.hp])
	low_prop.queue_free()
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	player._pitch = -0.22
	await _frames(2)

	# A near throw and a far throw, both at a goblin the reticle locks onto. The bag has
	# to fly the real cast path and still land on the thing she aims at.
	print("[smoke] beanbag near and far")
	player.global_position = sky
	player.velocity = Vector3.ZERO
	player._yaw = 0.0
	player._pitch = 0.0
	await _frames(2)
	var lob_line: Vector3 = -player.cam_pivot.global_transform.basis.z
	lob_line.y = 0.0
	lob_line = lob_line.normalized()
	for gap in [6.0, 38.0]:
		var bag_mark := _plain_goblin()
		scene.add_child(bag_mark)
		bag_mark.set_physics_process(false)
		bag_mark.global_position = player.global_position + lob_line * gap + Vector3.UP * 0.2
		await _frames(2)
		_check(player.caster.aim_target() == bag_mark, "the reticle locks the %.0f m goblin" % gap)
		var bag_hp: float = bag_mark.hp
		GlitterPouch.add(SpellSpec.Glitter.SILVER, 5)
		player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.BEANBAG, SpellSpec.Twist.NONE))
		await _frames(int(gap * 4.0))
		# A beanbag can finish a goblin outright, and a defeated one is freed at once.
		var bag_gone := not is_instance_valid(bag_mark)
		var bag_left := "gone" if bag_gone else "%.0f" % bag_mark.hp
		_check(bag_gone or bag_mark.hp < bag_hp,
			"the %.0f m beanbag hits the goblin it aimed at (%.0f -> %s hp)" % [gap, bag_hp, bag_left])
		if is_instance_valid(bag_mark):
			bag_mark.queue_free()
		await _frames(2)

	# A shelf prop is the cat's to knock down. The player cannot lock onto one, swing
	# at one, or break one with a spell.
	print("[smoke] shelf props belong to the cat")
	player.global_position = sky
	player.velocity = Vector3.ZERO
	player._yaw = 0.0
	player._pitch = 0.0
	await _frames(2)
	var shelf_line: Vector3 = -player.cam_pivot.global_transform.basis.z
	shelf_line.y = 0.0
	shelf_line = shelf_line.normalized()
	var shelf_prop := Destructible.make(scene, player.global_position + shelf_line * 3.0 + Vector3.UP * 0.6,
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.3, 0.3, 0.3), Color(0.9, 0.8, 0.6), true)
	await _frames(3)
	_check(player.caster.aim_target() != shelf_prop, "a shelf prop is never the aim target")
	shelf_prop.global_position = player.global_position + shelf_line * 0.8 + Vector3.UP * 0.6
	await _frames(3)
	_check(player.melee_target() != shelf_prop, "a shelf prop is never in wand reach")
	# A splash from an earlier cast may already have set the one-time hint, so clear it
	# here: this block measures the hint the shelf hit itself makes.
	GameState.shelf_hint_shown = false
	var shelf_hp: float = shelf_prop.hp
	var shelf_toasts: Array[String] = []
	var on_shelf_toast := func(text: String) -> void: shelf_toasts.append(text)
	GameState.toast.connect(on_shelf_toast)
	GlitterPouch.add(SpellSpec.Glitter.RED, 5)
	player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE))
	await _frames(40)
	_check(is_equal_approx(shelf_prop.hp, shelf_hp), "a player spell leaves a shelf prop alone (%.0f hp)" % shelf_prop.hp)
	_check(shelf_prop.is_high_shelf(), "the shelf prop is still up for the cat")
	# The dead hit needs a read, or the cast looks broken: a clink, a spark and a hint.
	var shelf_clink := DestructionManager.clink(Vector3.ZERO)
	if DestructionManager.SOUNDS_ON:
		var clink_length := shelf_clink.stream.get_length()
		_check(clink_length > 0.05, "a shelf hit has a short clink (%.2f s)" % clink_length)
		shelf_clink.queue_free()

	# Every event in the chapter has a voice. Each wave must exist, be long enough to
	# hear and carry a signal: a typo in a sample would otherwise be silent for good.
	print("[smoke] every event has a sound")
	var heard := func(label: String, sound) -> void:
		var ok: bool = sound != null and sound.stream != null and sound.stream.get_length() > 0.02
		_check(ok, "the %s has a sound" % label)
		if not ok:
			return
		var wave := sound.stream as AudioStreamWAV
		var peak := 0
		if wave != null:
			for i in range(0, mini(wave.data.size(), 4000), 2):
				peak = maxi(peak, absi(wave.data.decode_s16(i)))
		_check(peak > 200, "the %s is not silence (peak %d)" % [label, peak])
		sound.queue_free()
	heard.call("wand cast", DestructionManager.cast_spell(Vector3.ZERO, SpellSpec.Glitter.SILVER))
	heard.call("red cast", DestructionManager.cast_spell(Vector3.ZERO, SpellSpec.Glitter.RED))
	heard.call("spell hit", DestructionManager.spell_hit(Vector3.ZERO))
	heard.call("monster hit", DestructionManager.monster_hit(Vector3.ZERO))
	heard.call("heavy monster hit", DestructionManager.monster_hit(Vector3.ZERO, true))
	heard.call("wand swing", DestructionManager.swing(Vector3.ZERO))
	heard.call("hurt", DestructionManager.hurt(Vector3.ZERO))
	heard.call("faint", DestructionManager.faint(Vector3.ZERO))
	heard.call("landing", DestructionManager.land(Vector3.ZERO))
	heard.call("footstep", DestructionManager.footstep(Vector3.ZERO))
	heard.call("dash", DestructionManager.dash(Vector3.ZERO))
	heard.call("pickup chime", DestructionManager.pickup_chime(Vector3.ZERO))
	heard.call("sticker pickup", DestructionManager.sticker_pickup(Vector3.ZERO))
	heard.call("jar pickup", DestructionManager.jar_pickup(Vector3.ZERO))
	heard.call("potion pickup", DestructionManager.potion_pickup(Vector3.ZERO))
	heard.call("heart pickup", DestructionManager.heart_pickup(Vector3.ZERO))
	heard.call("heart container", DestructionManager.big_heart_pickup(Vector3.ZERO))
	heard.call("un-cursed monster", DestructionManager.uncursed(Vector3.ZERO))
	heard.call("goblin throw", DestructionManager.throw_stone(Vector3.ZERO))
	heard.call("ogre rock", DestructionManager.hurl(Vector3.ZERO))
	heard.call("ogre club", DestructionManager.club_swing(Vector3.ZERO))
	heard.call("bounce", DestructionManager.bounce(Vector3.ZERO))
	heard.call("chain zap", DestructionManager.zap(Vector3.ZERO))
	heard.call("fire", DestructionManager.burn(Vector3.ZERO))
	heard.call("sticky patch", DestructionManager.sticky(Vector3.ZERO))
	heard.call("pinata", DestructionManager.celebrate(Vector3.ZERO))
	heard.call("dry cast", DestructionManager.empty_cast(Vector3.ZERO))
	heard.call("glass", DestructionManager.glass_break(Vector3.ZERO))
	heard.call("metal", DestructionManager.clank(Vector3.ZERO))
	heard.call("stone", DestructionManager.crumble(Vector3.ZERO))
	heard.call("cursed prop", DestructionManager.curse(Vector3.ZERO))
	heard.call("school bell", DestructionManager.bell(Vector3.ZERO))
	heard.call("door", DestructionManager.door(Vector3.ZERO))
	heard.call("lamp post", DestructionManager.checkpoint(Vector3.ZERO))
	heard.call("book open", DestructionManager.book_open())
	heard.call("book close", DestructionManager.book_close())
	heard.call("page turn", DestructionManager.page_turn())
	heard.call("sticker placed", DestructionManager.sticker_place())
	heard.call("dialog", DestructionManager.dialog_tick())
	heard.call("rank fanfare", DestructionManager.fanfare())
	# A second hit must not repeat the hint.
	player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE))
	await _frames(40)
	GameState.toast.disconnect(on_shelf_toast)
	var shelf_hints := shelf_toasts.count("Only %s can reach those." % Names.cat)
	_check(shelf_hints == 1, "two hits on shelf props give one Mochi hint (%d)" % shelf_hints)
	# Fire is the other way to break a prop, and it skips take_hit. A burning prop
	# beside a shelf prop must not pass the flame on.
	var fire_source := Destructible.make(scene, shelf_prop.global_position + Vector3.DOWN * 0.6,
		SpellSpec.PropMaterial.PAPER, Vector3(0.3, 0.3, 0.3), Color(0.9, 0.8, 0.6))
	await _frames(2)
	var shelf_hp_fire: float = shelf_prop.hp
	fire_source.ignite()
	await _frames(40)
	# A burnt prop clears its own burning flag when it breaks, so read the hp and the
	# shelf flag too: a broken prop would otherwise look unlit.
	_check(not shelf_prop.burning and is_equal_approx(shelf_prop.hp, shelf_hp_fire),
		"a fire never lights a shelf prop (%.0f hp)" % shelf_prop.hp)
	fire_source.queue_free()
	shelf_prop.queue_free()

	# The yo-yo flies out on its string, comes home, and hurts on both passes.
	print("[smoke] the yo-yo hits out and back")
	# Do this high up, where no other prop is near the line, and fire at once: a wait
	# would let her fall below the prop.
	player.global_position = sky + Vector3.UP * 12.0
	player.velocity = Vector3.ZERO
	var yoyo_dir: Vector3 = player.aim_line()
	var yoyo_target := Destructible.make(scene, player.aim_origin() + yoyo_dir * 2.5,
		SpellSpec.PropMaterial.WOOD, Vector3(0.4, 0.4, 0.4), Color(0.6, 0.45, 0.3))
	var yoyo_hp: float = yoyo_target.hp
	ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.YO_YO)
	var yoyo_data := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE)
	var yoyo_mult := ReactionTable.prop_multiplier(yoyo_target.material, SpellSpec.Glitter.SILVER,
		SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE, false)
	GlitterPouch.add(SpellSpec.Glitter.SILVER, 5)
	# Hold her still in the air, so she does not fall while the string is out: the yo-yo
	# now comes home to her hand wherever she goes.
	player.set_physics_process(false)
	player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE))
	# One yo-yo at a time: a second cast is refused while the first is still out.
	var second_yoyo: bool = player.caster.cast_recipe(
		Vector3i(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE))
	_check(not second_yoyo, "she cannot cast a second yo-yo while the first is still out")
	await _frames(90)
	var yoyo_hits := (yoyo_hp - yoyo_target.hp) / maxf(yoyo_data.damage * yoyo_mult, 0.01)
	_check(absf(yoyo_hits - 2.0) < 0.06,
		"one yo-yo cast hits twice, out and back (%.2f hits, %.0f hp left)" % [yoyo_hits, yoyo_target.hp])
	player.set_physics_process(true)
	yoyo_target.queue_free()
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	player._pitch = -0.22
	await _frames(2)

	# The yo-yo's own tricks: a wall turns it back, it comes home to her moved hand,
	# Bounce loops it off three walls, Homing seeks a fresh monster on the way home,
	# and Split makes three small yo-yos at the turn.
	print("[smoke] yo-yo walls, bounce, homing and split")
	var yoyo_hand := Node3D.new()
	scene.add_child(yoyo_hand)
	var yoyo_place := Vector3(0.0, 150.0, 0.0)
	yoyo_hand.global_position = yoyo_place
	var yoyo_wall := Grey.static_box(scene, yoyo_place + Vector3(0.0, 0.0, -4.0),
		Vector3(4.0, 4.0, 0.4), Color(0.5, 0.5, 0.5))
	await _frames(2)
	var yo_wall := ProjectilePool.acquire()
	yo_wall.launch(yoyo_data, yoyo_place, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var deepest := 0.0
	for _i in 90:
		await _frames(1)
		if not yo_wall.active:
			break
		deepest = maxf(deepest, yoyo_place.z - yo_wall.global_position.z)
	_check(deepest > 2.5 and deepest < 3.85,
		"the yo-yo turns back at a wall instead of stopping there (%.2f m out)" % deepest)
	_check(not yo_wall.active and yo_wall.global_position.distance_to(yoyo_place) < 0.6,
		"a yo-yo turned by a wall comes home (%.2f m from her hand)" % yo_wall.global_position.distance_to(yoyo_place))
	var yo_home := ProjectilePool.acquire()
	yo_home.launch(yoyo_data, yoyo_place, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var moved_hand := yoyo_place + Vector3(3.0, 0.0, 0.0)
	yoyo_hand.global_position = moved_hand
	await _frames(90)
	_check(not yo_home.active and yo_home.global_position.distance_to(moved_hand) < 0.6,
		"the string comes home to her hand after she moves (%.2f m off)" % yo_home.global_position.distance_to(moved_hand))
	yoyo_wall.queue_free()
	# A plain yo-yo, with no Homing twist, curves after her hand when she moves
	# while the string is coming back, so it never stays out or misses her.
	yoyo_hand.global_position = yoyo_place
	var yo_curve := ProjectilePool.acquire()
	yo_curve.launch(yoyo_data, yoyo_place, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var saw_homeward := false
	for _i in 150:
		await _frames(1)
		if not yo_curve.active:
			break
		if yo_curve._returning_home and not saw_homeward:
			saw_homeward = true
			# She steps four metres sideways after the string has turned for home.
			yoyo_hand.global_position = yoyo_place + Vector3(4.0, 0.0, 0.0)
	_check(saw_homeward and not yo_curve.active
		and yo_curve.global_position.distance_to(yoyo_hand.global_position) < 0.6,
		"a plain yo-yo curves after her moved hand on the way home (%.2f m off)"
			% yo_curve.global_position.distance_to(yoyo_hand.global_position))
	if yo_curve.active:
		yo_curve.deactivate()

	var room := Vector3(0.0, 170.0, 0.0)
	yoyo_hand.global_position = room
	for offset in [Vector3(0.0, 0.0, -2.7), Vector3(0.0, 0.0, 2.7), Vector3(-2.7, 0.0, 0.0), Vector3(2.7, 0.0, 0.0)]:
		var wall_size := Vector3(6.0, 4.0, 0.4) if absf(offset.z) > 0.1 else Vector3(0.4, 4.0, 6.0)
		Grey.static_box(scene, room + offset, wall_size, Color(0.5, 0.5, 0.5))
	await _frames(2)
	var yoyo_bounce := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.BOUNCE)
	var yo_loop := ProjectilePool.acquire()
	yo_loop.launch(yoyo_bounce, room, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var used_three := false
	var stayed_in := true
	for _i in 240:
		await _frames(1)
		if not yo_loop.active:
			break
		if yo_loop.bounces_left == 0:
			used_three = true
		if absf(yo_loop.global_position.x - room.x) > 2.7 or absf(yo_loop.global_position.z - room.z) > 2.7:
			stayed_in = false
	_check(used_three, "a Bounce yo-yo uses all three wall bounces")
	_check(stayed_in, "the Bounce yo-yo stays in the room while it bounces")
	_check(not yo_loop.active and yo_loop.global_position.distance_to(room) < 0.6,
		"the Bounce yo-yo comes home after its loop (%.2f m off)" % yo_loop.global_position.distance_to(room))
	if yo_loop.active:
		yo_loop.deactivate()

	var homing_spot := Vector3(0.0, 190.0, 0.0)
	yoyo_hand.global_position = homing_spot
	await _frames(2)
	var yoyo_homing := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.HOMING)
	var yo_homing := ProjectilePool.acquire()
	yo_homing.launch(yoyo_homing, homing_spot, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var turned_home := false
	for _i in 120:
		await _frames(1)
		if yo_homing.active and yo_homing._returning_home:
			turned_home = true
			break
	_check(turned_home, "a Homing yo-yo with no monster near turns for home")
	if yo_homing.active:
		var seek_mark := _plain_goblin()
		seek_mark.kind = Goblin.Kind.THROWER
		scene.add_child(seek_mark)
		seek_mark.set_physics_process(false)
		seek_mark.global_position = yo_homing.global_position + Vector3(2.0, -0.4, 2.5)
		await _frames(6)
		var veer: float = yo_homing.velocity.normalized().x if yo_homing.active else 1.0
		_check(veer > 0.1, "on the way home a Homing yo-yo veers to a fresh monster (%.2f side speed)" % veer)
		await _frames(90)
		_check(not yo_homing.active and yo_homing.global_position.distance_to(homing_spot) < 0.6,
			"the Homing yo-yo still comes home past a monster (%.2f m off)"
				% yo_homing.global_position.distance_to(homing_spot))
		if yo_homing.active:
			yo_homing.deactivate()
		seek_mark.queue_free()

	var split_spot := Vector3(0.0, 210.0, 0.0)
	yoyo_hand.global_position = split_spot
	await _frames(1)
	var yoyo_split := SpellResolver.resolve(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.SPLIT)
	var split_lead := ProjectilePool.acquire()
	split_lead.launch(yoyo_split, split_spot, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var small_yoyos: Array = []
	var split_spread := 0.0
	for _i in 50:
		await _frames(1)
		for node in ProjectilePool.live():
			if node != split_lead and node.data.returning and not small_yoyos.has(node):
				small_yoyos.append(node)
		for kid in small_yoyos:
			split_spread = maxf(split_spread, absf(kid.global_position.x - split_spot.x))
	var split_ok := small_yoyos.size() == yoyo_split.split_count
	for kid in small_yoyos:
		if not kid.data.returning or not is_equal_approx(kid.data.damage, yoyo_data.damage / 3.0):
			split_ok = false
	_check(split_ok, "Split makes three small yo-yos at the turn (%d)" % small_yoyos.size())
	var all_home := not small_yoyos.is_empty()
	if all_home:
		await _frames(60)
		for kid in small_yoyos:
			if kid.active or kid.global_position.distance_to(split_spot) > 0.7:
				all_home = false
			if kid.active:
				kid.deactivate()
	_check(all_home, "every split yo-yo comes home")
	_check(split_spread > 0.3,
		"the split yo-yos fan out as they leave the turn (%.2f m wide)" % split_spread)
	if split_lead.active:
		split_lead.deactivate()
	# A Split yo-yo also splits at the first monster it hits, on the way out.
	var split_target := Destructible.make(scene, split_spot + Vector3(0.0, 0.0, -2.0),
		SpellSpec.PropMaterial.WOOD, Vector3(0.4, 0.4, 0.4), Color(0.6, 0.45, 0.3))
	await _frames(2)
	var hit_lead := ProjectilePool.acquire()
	hit_lead.launch(yoyo_split, split_spot, Vector3(0.0, 0.0, -1.0), 0, 1.0, yoyo_hand)
	var hit_kids: Array = []
	for _i in 12:
		await _frames(1)
		for node in ProjectilePool.live():
			if node != hit_lead and node.data.returning and not hit_kids.has(node):
				hit_kids.append(node)
	_check(hit_kids.size() == yoyo_split.split_count,
		"a Split yo-yo breaks into small ones when it hits a monster (%d)" % hit_kids.size())
	for kid in hit_kids:
		if kid.active:
			kid.deactivate()
	if hit_lead.active:
		hit_lead.deactivate()
	split_target.queue_free()
	yoyo_hand.queue_free()

	# ---------------------------------------------------------- L: the sticker book
	print("[smoke] the sticker book")
	# The options are the second page of the book, and Esc is the only pause key.
	_check(not InputMap.has_action("options"), "there is no separate options key")
	var book = scene.spellbook
	_check(book.options_page() != null, "the book has an options page")
	# The bottle tests below start with two owned bottles; the demo's five are checked above.
	GameState.potions = GameState.START_POTIONS + 1
	GameState.potions_changed.emit()
	# The starter reset gives Silver glitter and Pinch of Salt only.
	ComponentPocket.reset_level()
	_check(ComponentPocket.found_count() == 2 and ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH)
		and ComponentPocket.has_glitter(SpellSpec.Glitter.SILVER),
		"the starter reset gives Silver glitter and Pinch of Salt (%d)" % ComponentPocket.found_count())
	# Esc and Space are interchangeable: each one does what the other does.
	_check(_action_has_key("pause", KEY_ESCAPE) and _action_has_key("pause", KEY_SPACE),
		"Esc and Space are both pause keys")
	_check(_action_has_key("use", KEY_ESCAPE) and _action_has_key("use", KEY_SPACE),
		"Esc and Space are both use keys")
	# Esc activates a thing in reach, just as Space does, and does not open the book.
	var probe := Interact.new()
	probe.text = "test switch"
	probe.reach = 3.0
	scene.add_child(probe)
	var probe_uses := [0]
	probe.used.connect(func() -> void: probe_uses[0] += 1)
	probe.global_position = player.global_position
	await _frames(3)
	_check(scene.hud.prompt_text.begins_with("Space or Esc:"),
		"the prompt names both keys (%s)" % scene.hud.prompt_text)
	_send_key(KEY_ESCAPE, true)
	await _frames(2)
	_send_key(KEY_ESCAPE, false)
	await _frames(2)
	_check(probe_uses[0] == 1 and not book.is_open(),
		"Esc activates the thing in reach and does not open the book")
	probe.queue_free()
	await _frames(2)
	# Space reads a dialog line, just as Esc does.
	scene.dialog.say("Test", ["Line one.", "Line two."])
	await _frames(2)
	_send_key(KEY_SPACE, true)
	await _frames(2)
	_send_key(KEY_SPACE, false)
	await _frames(2)
	_check(scene.dialog.is_open() and scene.dialog.current_line() == "Line two.",
		"Space reads a dialog line, just as Esc does")
	_send_key(KEY_ESCAPE, true)
	await _frames(2)
	_send_key(KEY_ESCAPE, false)
	await _frames(2)
	_check(not scene.dialog.is_open(), "Esc reads the last dialog line and the chapter resumes")
	# Only a found sticker goes in the book.
	ComponentPocket.reset_level(false)
	ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH)
	_send_key(KEY_ESCAPE, true)
	await _frames(3)
	_check(book.is_open(), "the Esc key opens the spellbook")
	_check(BookStyle.font().resource_path.ends_with("PatrickHand-Regular.ttf"),
		"the book writes its words in a handwriting font")
	_check(BookStyle.paper() != null, "the book page is rough paper")
	_check(get_tree().paused, "the spellbook pauses the chapter")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the spellbook frees the cursor")
	_check(book.stickers_of_kind(SpellSticker.Kind.CARRIER) == 1, "the book shows only the carrier stickers she has found")
	_check(book.stickers_of_kind(SpellSticker.Kind.TWIST) == 0, "an unfound twist sticker is not in the book")
	_check(book.page_index() == 0 and not book.options_page().visible, "the book opens on the stickers")
	book.show_page(1)
	await _frames(2)
	_check(book.page_index() == 1 and book.options_page().visible, "the options are a page of the book")
	_check(get_tree().paused, "the options page pauses the chapter with the book")
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the options page frees the cursor")
	var options = book.options_page()
	options._set_row(0, Vector2(OptionsPage.TRACK_X + OptionsPage.TRACK_W * 0.5, 0.0))
	_check(Settings.sensitivity > 1.5 and Settings.sensitivity < 1.7,
		"a click halfway along the sensitivity track sets it")
	Settings.reset_defaults()
	book.show_page(0)
	await _frames(2)
	_check(book.page_index() == 0 and not book.options_page().visible, "the stickers page comes back")
	_send_key(KEY_ESCAPE, false)
	_send_key(KEY_ESCAPE, true)
	await _frames(3)
	_check(not book.is_open() and not get_tree().paused, "Esc again closes it and the chapter resumes")
	_check(not player.caster.suppressed, "closing the book lets her cast again")
	# Space opens and closes the book too, when there is nothing to activate.
	player.global_position = sky
	player.velocity = Vector3.ZERO
	await _frames(2)
	_send_key(KEY_SPACE, true)
	await _frames(3)
	_check(book.is_open() and get_tree().paused, "the Space key also opens the spellbook")
	_send_key(KEY_SPACE, false)
	_send_key(KEY_SPACE, true)
	await _frames(3)
	_check(not book.is_open() and not get_tree().paused, "Space again closes it and the chapter resumes")
	_send_key(KEY_SPACE, false)
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	await _frames(2)

	# Finding the rest fills the book, and the shoebox keeps the stickers already in it.
	for colour in GameState.unlocked_glitter:
		ComponentPocket.find_sticker(ComponentPocket.KIND_GLITTER, colour)
	for carrier in GameState.unlocked_carriers:
		ComponentPocket.find_sticker(ComponentPocket.KIND_CARRIER, carrier)
	for twist in GameState.unlocked_twists:
		ComponentPocket.find_sticker(ComponentPocket.KIND_TWIST, twist)

	book.open(true)
	await _frames(2)
	var sticker_stacks: Array = book.stacks
	_check(sticker_stacks.size() == 5, "the book has five potion stacks")
	_check(sticker_stacks[1].visible and not sticker_stacks[2].visible,
		"only the bottles she owns have a page")
	_check(book.sticker_total() == 20, "the book holds six colours and 14 found stickers (got %d)" % book.sticker_total())
	_check(book.stickers_of_kind(SpellSticker.Kind.GLITTER) == 6, "all six glitter stickers are in the book")
	_check(book.stickers_of_kind(SpellSticker.Kind.CARRIER) == 6, "all six carrier stickers are found")
	_check(book.stickers_of_kind(SpellSticker.Kind.TWIST) == 8, "all eight twist stickers are found")
	_check(book.stack_recipe(0) == Vector3i(-1, -1, -1), "the potion stacks start empty")
	_check(book.box.stickers().size() == 20, "the shoebox starts with every sticker (%d)" % book.box.stickers().size())
	var missing_art := 0
	for sticker in book.box.stickers():
		if sticker.texture == null:
			missing_art += 1
	_check(missing_art == 0, "every sticker has its picture (%d missing)" % missing_art)

	# drop stickers into another potion in a jumbled order: the stack sorts them itself
	_check(book.move_value_to_stack(0, SpellSticker.Kind.TWIST, SpellSpec.Twist.BIG), "a twist sticker drops into a stack")
	_check(book.move_value_to_stack(0, SpellSticker.Kind.CARRIER, SpellSpec.Carrier.RIBBON), "a carrier sticker can follow it")
	_check(book.move_value_to_stack(0, SpellSticker.Kind.GLITTER, SpellSpec.Glitter.GREEN), "a glitter sticker can follow that")
	_check(book.stack_recipe(0) == Vector3i(SpellSpec.Glitter.GREEN, SpellSpec.Carrier.RIBBON, SpellSpec.Twist.BIG),
		"the stack sorts to glitter, carrier, twist")
	GlitterPouch.add(SpellSpec.Glitter.GREEN, 5)
	_check(book.glitter_shown(0) == GlitterPouch.count(SpellSpec.Glitter.GREEN) and book.glitter_shown(0) > 0,
		"the phial shows the glitter left of its colour (%d)" % book.glitter_shown(0))
	var top: SpellSticker = sticker_stacks[0].slot_sticker(SpellSticker.Kind.GLITTER)
	var middle: SpellSticker = sticker_stacks[0].slot_sticker(SpellSticker.Kind.CARRIER)
	var bottom: SpellSticker = sticker_stacks[0].slot_sticker(SpellSticker.Kind.TWIST)
	_check(top.position.y < middle.position.y and middle.position.y < bottom.position.y,
		"the glitter sits on top and the twist at the bottom")

	book.move_value_to_stack(1, SpellSticker.Kind.TWIST, SpellSpec.Twist.TWIN)
	book.move_value_to_stack(1, SpellSticker.Kind.GLITTER, SpellSpec.Glitter.RAINBOW)
	book.move_value_to_stack(1, SpellSticker.Kind.CARRIER, SpellSpec.Carrier.YO_YO)
	_check(book.stack_recipe(1) == Vector3i(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.TWIN),
		"a different drop order lands in the same sorted stack")
	_check(book.sticker_total() == 20, "moving stickers never loses one (%d)" % book.sticker_total())

	book.close()
	book.open(true)
	await _frames(2)
	_check(book.stack_recipe(1) == Vector3i(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.TWIN),
		"a potion keeps its stickers when the book closes")

	var box_stickers: Array = book.box.stickers()
	_check(box_stickers.size() == 14, "the shoebox holds the stickers not in a stack (%d)" % box_stickers.size())
	var worst := 0.0
	for i in box_stickers.size():
		for j in range(i + 1, box_stickers.size()):
			var a: SpellSticker = box_stickers[i]
			var b: SpellSticker = box_stickers[j]
			var overlap := Rect2(a.position, SpellSticker.STICKER_SIZE).intersection(
				Rect2(b.position, SpellSticker.STICKER_SIZE)).get_area()
			worst = maxf(worst, overlap / (SpellSticker.STICKER_SIZE.x * SpellSticker.STICKER_SIZE.y))
	_check(worst < 0.5, "shoebox stickers overlap without hiding each other (worst %.0f%%)" % (worst * 100.0))

	_check(not book.move_sticker_to_box(top), "a sticker on a potion page cannot be taken back out")
	_check(book.stack_recipe(0).x == SpellSpec.Glitter.GREEN, "the placed glitter stays in its potion")
	_check(book.sticker_total() == 20 and book.box.stickers().size() == 14,
		"the placed sticker does not go back to the shoebox")
	# A duplicate copy lets her cover an old sticker; the old one is gone for good.
	ComponentPocket.add_sticker(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH)
	book.close()
	book.open(true)
	await _frames(2)
	_check(book.box.stickers().size() == 15 and book.sticker_total() == 21,
		"a duplicate sticker adds one more copy to the shoebox (%d)" % book.sticker_total())
	var duplicate_pinch: SpellSticker = book.find_sticker(SpellSticker.Kind.CARRIER, SpellSpec.Carrier.PINCH)
	_check(duplicate_pinch != null and duplicate_pinch.get_parent() is Shoebox,
		"the duplicate salt sticker waits in the shoebox")
	_check(duplicate_pinch != null and duplicate_pinch._get_drag_data(Vector2.ZERO) != null,
		"a sticker in the shoebox can be dragged")
	_check(top._get_drag_data(Vector2.ZERO) == null, "a sticker on a potion page cannot be dragged")
	if duplicate_pinch != null:
		_check(book.move_sticker_to_stack(duplicate_pinch, 0), "a duplicate sticker drops onto the same potion")
	_check(book.stack_recipe(0).y == SpellSpec.Carrier.PINCH, "the new carrier covers the old one")
	_check(book.find_sticker(SpellSticker.Kind.CARRIER, SpellSpec.Carrier.RIBBON) == null,
		"the covered carrier is gone for good")
	_check(book.sticker_total() == 20 and book.box.stickers().size() == 14,
		"one sticker covers another and the old one is lost (%d)" % book.sticker_total())

	book.select_stack(1)
	_check(player.caster.glitter == SpellSpec.Glitter.RAINBOW
		and player.caster.carrier == SpellSpec.Carrier.YO_YO
		and player.caster.twist == SpellSpec.Twist.TWIN,
		"the chosen potion is ready to aim when the book closes")
	book.close()
	await _frames(2)
	_check(not book.is_open() and not get_tree().paused, "closing the book resumes the chapter")
	var found_before_cast := ComponentPocket.found_count()
	GlitterPouch.add(SpellSpec.Glitter.RAINBOW, 10)
	var rainbow_before_cast := GlitterPouch.count(SpellSpec.Glitter.RAINBOW)
	_check(player.caster.cast(), "the chosen potion casts from the normal aim")
	_check(rainbow_before_cast - GlitterPouch.count(SpellSpec.Glitter.RAINBOW) == 1,
		"the cast spends exactly one glitter (%d)" % (rainbow_before_cast - GlitterPouch.count(SpellSpec.Glitter.RAINBOW)))
	await _frames(2)
	_check(ComponentPocket.found_count() == found_before_cast, "casting never uses up a sticker")
	book.open(false)
	# Slow motion holds time below 1, so _frames would wait on its own slowdown. A hit
	# stop from a break elsewhere can also hold time down for a real moment, so wait for
	# the book's slow motion to show through, with a cap.
	var slow_start := Time.get_ticks_msec()
	while not is_equal_approx(Engine.time_scale, Spellbook.SLOW_SCALE) \
			and Time.get_ticks_msec() - slow_start < 2000:
		await get_tree().physics_frame
	_check(is_equal_approx(Engine.time_scale, Spellbook.SLOW_SCALE), "Tab opens the same book in slow motion")
	book.close()
	var thaw_start := Time.get_ticks_msec()
	while not is_equal_approx(Engine.time_scale, 1.0) and Time.get_ticks_msec() - thaw_start < 2000:
		await get_tree().physics_frame
	_check(is_equal_approx(Engine.time_scale, 1.0), "closing the book restores normal time")

	# ---------------------------------------------------------- M: picking a potion
	print("[smoke] picking a potion")
	_send_key(KEY_2, true)
	_send_key(KEY_2, false)
	await _frames(2)
	_check(player.caster.potion == 1 and player.caster.glitter == SpellSpec.Glitter.RAINBOW
		and player.caster.carrier == SpellSpec.Carrier.YO_YO
		and player.caster.twist == SpellSpec.Twist.TWIN,
		"the 2 key picks a potion with its saved glitter, carrier and twist")

	var first_recipe: Vector3i = GameState.recipes[0]
	_send_key(KEY_1, true)
	_send_key(KEY_1, false)
	await _frames(2)
	_check(player.caster.potion == 0, "the 1 key picks the first potion")
	_check(player.caster.glitter == first_recipe.x and player.caster.carrier == first_recipe.y,
		"the potion brings its own spell")

	_send_wheel(false)
	await _frames(2)
	_check(player.caster.potion == 1, "the scroll wheel steps to the next potion")
	_send_wheel(true)
	await _frames(2)
	_check(player.caster.potion == 0, "the scroll wheel steps back again")

	# The book is the only place to build a spell, so carrier and twist keys are gone.
	var held_recipe := Vector3i(player.caster.glitter, player.caster.carrier, player.caster.twist)
	for key in [KEY_Q, KEY_E, KEY_Z, KEY_C]:
		_send_key(key, true)
		_send_key(key, false)
	await _frames(2)
	_check(Vector3i(player.caster.glitter, player.caster.carrier, player.caster.twist) == held_recipe,
		"the Q, E, Z and C keys no longer change the spell")
	_check(not InputMap.has_action("carrier_next") and not InputMap.has_action("twist_next"),
		"the carrier and twist cycle actions are gone")

	# Three more bottles fill the book. A sixth bottle is refused: there are five pages.
	_check(GameState.add_potion() and GameState.add_potion() and GameState.add_potion(),
		"three more bottles fill the book")
	_check(not GameState.add_potion(), "a sixth bottle is refused")
	_check(GameState.potions == 5 and scene.spellbook.stacks[4].visible,
		"every bottle has a page in the book")
	_check(scene.spellbook.is_open(), "a new potion bottle opens the book at once")
	_check(scene.spellbook.note_text() == "A new potion bottle!", "the note says a new potion bottle arrived")
	_check(scene.spellbook.noted_potion() == 4, "the note points at the fifth potion page")
	if scene.spellbook.is_open():
		scene.spellbook.close()
	await _frames(2)
	GameState.recipes[2] = Vector3i(-1, -1, -1)
	_send_key(KEY_3, true)
	_send_key(KEY_3, false)
	await _frames(2)
	_check(player.caster.potion == 2 and player.caster.carrier < 0, "an empty potion holds no carrier")
	_check(player.caster.preview_text().contains("Bare sparkle"), "an empty potion casts the bare sparkle")

	# A sticker dropped on a sticker of the same category covers it in the potion.
	book.open(true)
	await _frames(2)
	_check(book.selected == player.caster.potion, "the book opens on the potion she is holding")
	var rainbow_sticker: SpellSticker = book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.RAINBOW)
	var blue_sticker: SpellSticker = book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.BLUE)
	_check(rainbow_sticker != null and rainbow_sticker.get_parent() is RecipeStack, "a potion holds its glitter sticker")
	_check(blue_sticker != null and blue_sticker.get_parent() is Shoebox, "the other glitter waits in the shoebox")
	if rainbow_sticker != null and blue_sticker != null and rainbow_sticker.get_parent() is RecipeStack:
		_check(rainbow_sticker._can_drop_data(Vector2.ZERO, {"sticker": blue_sticker}),
			"a sticker in a potion takes a drop of the same category")
		# Dropping a sticker over another one opens a warning window first.
		book._on_stack_drop(book.stacks[1], blue_sticker)
		await _frames(2)
		_check(book.has_replace_prompt(), "covering a sticker opens a warning window")
		_check(book.replace_prompt_text()
			== "Blue glitter will replace rainbow glitter. Are you sure you want to do this?",
			"the warning names both stickers (%s)" % book.replace_prompt_text())
		_check(book.stack_recipe(1).x == SpellSpec.Glitter.RAINBOW and blue_sticker.get_parent() is Shoebox,
			"nothing moves while the warning is open")
		_send_key(KEY_ESCAPE, true)
		_send_key(KEY_ESCAPE, false)
		await _frames(2)
		_check(not book.has_replace_prompt() and book.is_open()
			and book.stack_recipe(1).x == SpellSpec.Glitter.RAINBOW,
			"Esc cancels the warning and keeps the book open")
		Settings.set_skip_replace_warning(false)
		book._on_stack_drop(book.stacks[1], blue_sticker)
		await _frames(2)
		var replace_window: ReplaceStickerWindow = book._replace_window
		_check(replace_window != null and replace_window._dont_ask is CheckBox
				and replace_window._dont_ask.text == "Don't ask again",
			"the warning has a Don't ask again checkbox")
		_check(replace_window != null and not replace_window.dont_ask_again(),
			"the checkbox starts unticked")
		if replace_window != null:
			replace_window.set_dont_ask_again(true)
			_check(replace_window.dont_ask_again(), "the checkbox can be ticked")
			_click_at(replace_window._no.get_global_rect().get_center())
		await _frames(3)
		_check(not book.has_replace_prompt() and book.stack_recipe(1).x == SpellSpec.Glitter.RAINBOW
			and blue_sticker.get_parent() is Shoebox,
			"a click on Cancel closes the warning and keeps the old sticker in the potion")
		_check(not Settings.skip_replace_warning,
			"Cancel lets the warning show again even when the box is ticked")
		book._on_stack_drop(book.stacks[1], blue_sticker)
		await _frames(2)
		_check(book.has_replace_prompt(), "the warning opens again on the next drop")
		replace_window = book._replace_window
		_check(replace_window != null and not replace_window.dont_ask_again(),
			"the new warning has a fresh unticked checkbox")
		if replace_window != null:
			replace_window.set_dont_ask_again(true)
			_click_at(replace_window._yes.get_global_rect().get_center())
		await _frames(3)
		_check(not book.has_replace_prompt(), "a click on Replace closes the warning after the choice")
		_check(book.stack_recipe(1).x == SpellSpec.Glitter.BLUE, "the dropped glitter covers the one in the potion")
		_check(not is_instance_valid(rainbow_sticker),
			"the covered sticker is gone, not back in the shoebox")
		_check(book.sticker_total() == 19, "covering a sticker loses the old one (%d)" % book.sticker_total())
		_check(Settings.skip_replace_warning, "ticking the box and replacing turns the warning off")
		# With the warning off, the next covering sticker goes down without a window.
		var skip_carrier: SpellSticker = null
		for waiting in book.box.stickers():
			if waiting.kind == SpellSticker.Kind.CARRIER and waiting.value != SpellSpec.Carrier.YO_YO:
				skip_carrier = waiting
				break
		_check(skip_carrier != null, "the shoebox has another carrier to drop")
		if skip_carrier != null:
			var skipped_value := skip_carrier.value
			book._on_stack_drop(book.stacks[1], skip_carrier)
			await _frames(2)
			_check(not book.has_replace_prompt(), "no warning shows when Don't ask again is on")
			_check(book.stack_recipe(1).y == skipped_value
					and book.find_sticker(SpellSticker.Kind.CARRIER, SpellSpec.Carrier.YO_YO) == null,
				"the dropped carrier covers the old one without a warning")
		Settings.set_skip_replace_warning(false)
		Settings.save_settings()
	book.close()
	await _frames(2)

	# The heart container cards are drawn, not dragged: one card per container, with the
	# heart-shaped hole. This goes last, after the book's sticker counts are checked.
	GameState.add_heart_container(4)
	GameState.add_heart_container(2)
	book.open(true)
	await _frames(3)
	_check(book.hearts != null and book.visible, "the book draws a card per heart container")
	book.close()
	GameState.max_hearts = GameState.START_HEART_CONTAINERS
	GameState.hp = GameState.max_hp()
	await _frames(2)

	# ---------------------------------------------------------- N: the goblin's facing
	print("[smoke] the goblin faces the way he runs")
	var runner := _plain_goblin()
	# A plain thrower: a skipper prefers a closer range, so at 3 m he strafes sideways
	# facing her, and a shy one walks to cover instead of backing off.
	runner.kind = Goblin.Kind.THROWER
	scene.add_child(runner)
	runner.move_speed = 2.3
	player.global_position = Vector3(0.0, 0.2, 17.0)
	# Above the props: the scatter is seeded, so a prop can stand where he would back off
	# and shove him into the strafing band. He only needs the gap, not the ground.
	runner.global_position = player.global_position + Vector3(0.0, 6.0, 3.0)
	# read him while he is still backing off: inside four metres he stops and strafes
	await _frames(12)
	var backed := _faces_motion(runner)
	_check(backed > 0.9, "backing off, the goblin faces the way he runs (%.2f)" % backed)
	runner.scare()
	await _frames(10)
	# Read the front against the way out: a wall in his path stops his velocity, but he
	# still turns to run.
	var away: Vector3 = runner.global_position - player.global_position
	away.y = 0.0
	var front := Vector3(sin(runner.rotation.y), 0.0, cos(runner.rotation.y))
	var fled := front.dot(away.normalized()) if away.length() > 0.01 else -2.0
	_check(fled > 0.9, "scared, the goblin turns and runs from her (%.2f)" % fled)
	runner.queue_free()
	player.global_position = aim_start

	# ---------------------------------------------------------- R: rainbow glitter
	print("[smoke] rainbow glitter")
	var rolled_in_rainbow := false
	var rolls_seen := {}
	for i in 8:
		var rolled := SpellSpec.random_element()
		rolls_seen[rolled] = true
		if rolled == SpellSpec.Glitter.RAINBOW:
			rolled_in_rainbow = true
	_check(not rolled_in_rainbow, "a rainbow shot never lands as rainbow")
	_check(rolls_seen.size() > 1, "a rainbow shot rolls its colour (%d of 5 seen)" % rolls_seen.size())
	_check(not SpellSpec.GLITTER_NAMES.has("Pink") and SpellSpec.glitter_name(SpellSpec.Glitter.RAINBOW) == "Rainbow",
		"the pink glitter is gone and rainbow takes its place")
	_check(SpellSpec.GLITTER_PATTERNS[SpellSpec.Glitter.RAINBOW] == "rainbow", "rainbow has its own pattern")
	var rainbow_spell := SpellResolver.resolve(SpellSpec.Glitter.RAINBOW, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE)
	_check(rainbow_spell.describe().contains("random colour"), "the reticle says a rainbow shot picks its colour")
	_check(rainbow_spell.damage == SpellResolver.resolve(SpellSpec.Glitter.RED, SpellSpec.Carrier.PINCH, SpellSpec.Twist.NONE).damage,
		"a rainbow shot casts at full damage")
	_check(GameState.unlocked_glitter.has(SpellSpec.Glitter.RAINBOW), "the level can give the rainbow sticker")
	_check(player.caster._shown_element(SpellSpec.Glitter.RAINBOW) != SpellSpec.Glitter.RAINBOW,
		"the preview shows a plain colour for a rainbow shot")

	# ---------------------------------------------------------- S: goblin variants
	print("[smoke] goblin variants")
	var kinds_seen := {}
	for i in 24:
		var rolled_kind := _plain_goblin()
		kinds_seen[rolled_kind.kind] = true
		rolled_kind.free()
	_check(kinds_seen.size() >= 3, "one pack holds several goblin kinds (%d seen)" % kinds_seen.size())
	_check(Goblin.KIND_WEIGHTS.size() == Goblin.Kind.size(), "every goblin kind gets a share of the pack")
	var thrower := _plain_goblin()
	thrower.kind = Goblin.Kind.THROWER
	scene.add_child(thrower)
	thrower.global_position = Vector3(-34.0, 6.0, 8.0)
	var slinger := _plain_goblin()
	slinger.kind = Goblin.Kind.SLINGSHOT
	scene.add_child(slinger)
	slinger.global_position = Vector3(-30.0, 6.0, 8.0)
	await _frames(2)
	_check(slinger.throw_range() > thrower.throw_range(), "a slingshot goblin throws further (%.0f m to %.0f m)" % [slinger.throw_range(), thrower.throw_range()])
	_check(slinger.throw_range() > 20.0, "the slingshot reaches beyond 20 metres")
	_check(slinger.preferred_range > thrower.preferred_range, "he hangs back to use the extra reach")
	var flyer := _plain_goblin()
	flyer.kind = Goblin.Kind.FLYER
	scene.add_child(flyer)
	flyer.global_position = Vector3(0.0, 3.0, 8.0)
	await _frames(2)
	_check(flyer._propeller != null, "the flyer wears a propeller beanie")
	flyer.flying = Goblin.FLIGHT_TIME
	await _frames(10)
	_check(flyer.global_position.y > 3.1, "the propeller lifts him off the ground (y %.2f)" % flyer.global_position.y)
	# A hit stop from a break elsewhere can slow the clock, so wait for the flight to
	# end instead of counting a fixed number of frames. The cap makes a stuck flight fail.
	for _try in 180:
		if flyer.flying <= 0.0:
			break
		await _frames(1)
	_check(flyer.flying <= 0.0, "the flight is short and ends")
	slinger.queue_free()
	thrower.queue_free()
	flyer.queue_free()

	# the bin lid turns a shot away from his front, and only from the front
	var lidder := _plain_goblin()
	lidder.kind = Goblin.Kind.LID
	scene.add_child(lidder)
	lidder.global_position = Vector3(-40.0, 6.0, 12.0)
	lidder.set_physics_process(false)
	await _frames(1)
	lidder.rotation.y = 0.0
	var before_front := lidder.hp
	var front_hit := DamageInfo.make(10.0, SpellSpec.Glitter.SILVER, lidder.global_position, null, null)
	# travelling toward -z, so it meets the face he holds out at +z
	front_hit.direction = Vector3(0.0, 0.0, -1.0)
	lidder.take_hit(front_hit)
	var front_loss := before_front - lidder.hp
	var before_back := lidder.hp
	var back_hit := DamageInfo.make(10.0, SpellSpec.Glitter.SILVER, lidder.global_position, null, null)
	back_hit.direction = Vector3(0.0, 0.0, 1.0)
	lidder.take_hit(back_hit)
	var back_loss := before_back - lidder.hp
	_check(front_loss < back_loss, "the bin lid turns a shot from the front (%.1f hp to %.1f hp)" % [front_loss, back_loss])
	_check(is_equal_approx(front_loss, back_loss * Goblin.LID_BLOCK), "the lid lets only a fifth of the hit through")
	lidder.queue_free()

	# the pogo kid never touches the floor for long and cannot throw in the air
	var pogo := _plain_goblin()
	pogo.kind = Goblin.Kind.POGO
	scene.add_child(pogo)
	pogo.global_position = Vector3(3.0, 0.4, 8.0)
	await _frames(2)
	var pogo_top: float = pogo.global_position.y
	for i in 45:
		await _frames(1)
		pogo_top = maxf(pogo_top, pogo.global_position.y)
	_check(pogo_top > 0.6, "the pogo kid hops off the floor (up to y %.2f)" % pogo_top)
	var pogo_air := false
	for i in 40:
		await _frames(1)
		if not pogo.is_on_floor():
			pogo_air = true
			break
	_check(pogo_air, "he leaves the ground")
	pogo.throw_timer = 99.0
	pogo.throw_cooldown = 1.0
	_check(not pogo._try_throw(2.0), "he cannot throw while both hands are on the stick")
	pogo.queue_free()

	# the rope hits her twice in one swing and is only drawn while it swings
	var skipper := _plain_goblin()
	skipper.kind = Goblin.Kind.SKIPPER
	scene.add_child(skipper)
	skipper.global_position = player.global_position + Vector3(1.4, 0.2, 0.0)
	# He stands still for the swing: a skipper who wanders out of reach tests nothing.
	skipper.move_speed = 0.0
	await _frames(2)
	await _alive()
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	var hp_before_rope: float = GameState.hp
	skipper._start_rope()
	await _frames(1)
	_check(skipper._rope_pivot.visible, "the rope shows up when he swings")
	# A hit stop from a break elsewhere can slow the swing, so wait for the rope to
	# go down instead of counting a fixed number of frames. The cap makes a rope that
	# stays up still fail.
	for _try in 180:
		await _frames(1)
		if not skipper._rope_pivot.visible:
			break
	_check(GameState.hp < hp_before_rope, "the rope hurts her up close (%.0f to %.0f hp)" % [hp_before_rope, GameState.hp])
	_check(not skipper._rope_pivot.visible, "the rope goes away after the swing")
	skipper.queue_free()
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()

	# a sentry holds his post instead of walking toward her
	var sentry := _plain_goblin()
	sentry.kind = Goblin.Kind.SLINGSHOT
	scene.add_child(sentry)
	sentry.global_position = Vector3(3.0, 0.4, 8.0)
	sentry.sentry = true
	await _frames(2)
	var sentry_spot: Vector3 = sentry.global_position
	for _i in 30:
		await _frames(1)
	var sentry_drift := Vector2(sentry.global_position.x - sentry_spot.x,
		sentry.global_position.z - sentry_spot.z).length()
	_check(sentry_drift < 0.05, "a sentry goblin stands still and does not walk (moved %.2f m)" % sentry_drift)
	sentry.queue_free()

	# Two goblins in the same spot bump and shove apart.
	var bumper_a := _plain_goblin()
	bumper_a.kind = Goblin.Kind.THROWER
	scene.add_child(bumper_a)
	bumper_a.global_position = Vector3(3.0, 0.4, 8.0)
	bumper_a.throw_timer = -1000.0
	var bumper_b := _plain_goblin()
	bumper_b.kind = Goblin.Kind.THROWER
	scene.add_child(bumper_b)
	bumper_b.global_position = Vector3(3.1, 0.4, 8.0)
	bumper_b.throw_timer = -1000.0
	await _frames(2)
	for _i in 45:
		await _frames(1)
	var bump_gap := Vector2(bumper_a.global_position.x - bumper_b.global_position.x,
		bumper_a.global_position.z - bumper_b.global_position.z).length()
	_check(bump_gap > 1.0, "two goblins who bump shove apart (%.2f m apart)" % bump_gap)
	bumper_a.queue_free()
	bumper_b.queue_free()

	# the paper crown: more hearts, and the pack throws faster near him
	var leader := _plain_goblin()
	leader.kind = Goblin.Kind.LEADER
	scene.add_child(leader)
	leader.global_position = Vector3(-40.0, 0.4, 12.0)
	var follower := _plain_goblin()
	follower.kind = Goblin.Kind.THROWER
	scene.add_child(follower)
	follower.global_position = Vector3(-38.0, 0.4, 12.0)
	await _frames(2)
	_check(leader.max_hp > 30.0, "the leader has more hearts (%.0f hp)" % leader.max_hp)
	_check(leader.is_in_group(Goblin.LEADER_GROUP), "the pack can find the leader")
	_check(follower.leader_near(), "a goblin beside the leader throws faster")
	follower.global_position = Vector3(-38.0, 0.4, -12.0)
	_check(not follower.leader_near(), "far from the leader there is no hurry")
	leader.queue_free()
	follower.queue_free()

	# the shy one hides behind a prop and bolts when the pack thins
	var cover_prop: Node3D = null
	for node in get_tree().get_nodes_in_group("breakable"):
		var prop := node as Node3D
		if prop != null and not prop.is_in_group("high_shelf"):
			cover_prop = prop
			break
	_check(cover_prop != null, "a prop is there to hide behind")
	var shy := _plain_goblin()
	shy.kind = Goblin.Kind.SHY
	shy.shy_crowd = 0
	scene.add_child(shy)
	shy.global_position = (cover_prop.global_position if cover_prop != null else player.global_position) + Vector3(0.0, 1.6, 0.0)
	await _frames(2)
	var cover := shy.find_hide_spot()
	_check(cover.distance_to(shy.global_position) < 10.0, "the shy one picks a prop to hide behind")
	if cover_prop != null:
		var away_from_prop: Vector3 = cover - cover_prop.global_position
		var toward_her: Vector3 = player.global_position - cover_prop.global_position
		away_from_prop.y = 0.0
		toward_her.y = 0.0
		_check(away_from_prop.length() < 2.5 and away_from_prop.normalized().dot(toward_her.normalized()) < 0.0,
			"he takes the far side of the prop")
	_check(not shy.wants_to_bolt(), "with a crowd around he holds his ground")
	shy.shy_crowd = 999
	_check(shy.wants_to_bolt(), "when the pack thins he wants to run")
	shy.queue_free()

	# A sick goblin walks and throws on a slower clock.
	var well_clock := _plain_goblin()
	well_clock.kind = Goblin.Kind.THROWER
	scene.add_child(well_clock)
	well_clock.global_position = Vector3(-40.0, 6.0, 14.0)
	well_clock.throw_timer = 0.0
	var sick_clock := _plain_goblin()
	sick_clock.kind = Goblin.Kind.THROWER
	scene.add_child(sick_clock)
	sick_clock.global_position = Vector3(-38.0, 6.0, 14.0)
	sick_clock.throw_timer = 0.0
	sick_clock.poisoned = 5.0
	await _frames(20)
	_check(sick_clock.throw_timer > 0.0 and sick_clock.throw_timer < well_clock.throw_timer * 0.75,
		"a sick goblin walks and throws on a slower clock (%.2f s to %.2f s)" % [sick_clock.throw_timer, well_clock.throw_timer])
	well_clock.queue_free()
	sick_clock.queue_free()
	await _frames(1)

	# ---------------------------------------------------------- status: the witch
	# She gets the same statuses as the monsters: sick, stunned, frozen, and burning
	# from standing too close to a burning prop.
	print("[smoke] the witch feels status effects")
	var status_toasts: Array[String] = []
	var on_status_toast := func(text: String) -> void: status_toasts.append(text)
	GameState.toast.connect(on_status_toast)
	GameState.player_burn_hint_shown = false
	GameState.player_stun_hint_shown = false
	GameState.player_freeze_hint_shown = false
	var status_spot := Vector3(0.0, 0.2, 17.0)
	for spot in [Vector3(0.0, 0.2, 17.0), Vector3(8.0, 0.2, 17.0), Vector3(-8.0, 0.2, 17.0),
			Vector3(0.0, 0.2, 24.0), Vector3(8.0, 0.2, 24.0), Vector3(-8.0, 0.2, 24.0)]:
		var open := true
		for node in get_tree().get_nodes_in_group("breakable"):
			var other_prop := node as Node3D
			if other_prop != null and not other_prop.is_queued_for_deletion() \
					and Vector2(other_prop.global_position.x - spot.x,
						other_prop.global_position.z - spot.z).length() < 4.0:
				open = false
				break
		if open:
			status_spot = spot
			break
	player.clear_statuses()
	player.global_position = status_spot
	player.velocity = Vector3.ZERO
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	await _frames(4)
	# Sick: slower steps and slower casting, with a green bubble over her head.
	player.apply_poison(2.0)
	_check(player.poisoned > 0.0 and player._sick_mark.visible, "a sick witch shows the green bubble")
	_check(is_equal_approx(player.status_pace(), ReactionTable.SICK_SCALE),
		"a sick witch moves and casts slower (%.2f)" % player.status_pace())
	# Stun: she cannot act until it wears off.
	player.apply_stun(1.0)
	_check(player.incapacitated() and player._stun_mark.visible, "a stunned witch cannot act")
	var stun_rows: Array = scene.hud.player_statuses()
	_check(stun_rows.size() == 2 and stun_rows[1][0] == "Stunned"
			and is_equal_approx(float(stun_rows[1][3]), 1.0) and float(stun_rows[1][2]) > 0.0
			and float(stun_rows[1][2]) <= 1.0,
		"the HUD shows the stun and the seconds left (%.2f s)" % float(stun_rows[1][2]))
	await _frames(70)
	_check(not player.incapacitated() and player.stunned <= 0.0, "the stun wears off")
	_check(status_toasts.count("Stunned! You cannot move or cast until it wears off.") == 1,
		"the first stun shows the stun hint")
	player.apply_stun(0.1)
	_check(status_toasts.count("Stunned! You cannot move or cast until it wears off.") == 1,
		"the stun hint shows only once")
	# Frozen: she is held in ice, and the next hit shatters it for double.
	player.clear_statuses()
	GameState.invuln_timer = 0.0
	player.apply_freeze(2.0)
	_check(player.incapacitated() and player._frozen_mark.visible, "a frozen witch is held in ice")
	var freeze_rows: Array = scene.hud.player_statuses()
	_check(freeze_rows.size() == 1 and freeze_rows[0][0] == "Frozen"
			and is_equal_approx(float(freeze_rows[0][3]), 2.0) and float(freeze_rows[0][2]) > 1.9,
		"the HUD shows the freeze and the seconds left")
	var frozen_before: float = GameState.hp
	player.take_damage(GameState.PIECE_HP)
	var frozen_loss := frozen_before - GameState.hp
	_check(is_equal_approx(frozen_loss, GameState.PIECE_HP * 2.0) and player.frozen <= 0.0,
		"a frozen witch takes double from the next hit (%.1f)" % frozen_loss)
	_check(scene.hud.player_statuses().is_empty(), "the HUD drops a status when it ends")
	_check(status_toasts.count("Frozen! You cannot move or cast until the ice breaks.") == 1,
		"the first freeze shows the freeze hint")
	player.apply_freeze(0.1)
	_check(status_toasts.count("Frozen! You cannot move or cast until the ice breaks.") == 1,
		"the freeze hint shows only once")
	# Sick air makes her sick too.
	player.clear_statuses()
	GameState.hp = GameState.max_hp()
	GameState.invuln_timer = 0.0
	var status_air := Miasma.make(scene, player.global_position)
	await _frames(12)
	_check(player.poisoned > 0.0 and player._sick_mark.visible, "sick air makes the witch sick too")
	status_air.queue_free()
	player.clear_statuses()
	# A burning prop beside her sets her on fire, and the fire keeps hurting her.
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	var hearth := Destructible.make(scene, player.global_position + Vector3(1.0, 0.3, 0.0),
		SpellSpec.PropMaterial.WOOD, Vector3(0.4, 0.4, 0.4), Color(0.6, 0.45, 0.3))
	await _frames(1)
	hearth.ignite()
	await _frames(12)
	_check(player.burning > 0.0 and player._burn_mark.visible,
		"a burning prop beside her sets the witch on fire")
	var burn_rows: Array = scene.hud.player_statuses()
	_check(burn_rows.size() == 1 and burn_rows[0][0] == "Burning"
			and is_equal_approx(float(burn_rows[0][3]), Girl.BURN_TIME) and float(burn_rows[0][2]) > 0.0,
		"the HUD shows the burn and the seconds left (%.2f s)" % float(burn_rows[0][2]))
	var burn_before: float = GameState.hp
	await _frames(30)
	_check(GameState.hp < burn_before, "the fire keeps hurting her (%.1f hp)" % GameState.hp)
	_check(status_toasts.count("You caught fire! Step away from burning props.") == 1,
		"catching fire shows the burn hint")
	hearth.queue_free()
	player.clear_statuses()
	player.apply_burn(1.0)
	_check(status_toasts.count("You caught fire! Step away from burning props.") == 1,
		"the burn hint shows only once")
	player.clear_statuses()
	await _frames(1)
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	await _frames(2)
	GameState.toast.disconnect(on_status_toast)

	# ---------------------------------------------------------- J: the toad limit
	print("[smoke] the toad limit")
	_check(Toad.chapter_limit == 20, "the playground limits toads to 20 (%d)" % Toad.chapter_limit)
	var spot: Vector3 = player.global_position + Vector3(0.0, 0.1, 3.0)
	var guard := 0
	while get_tree().get_nodes_in_group("toad").size() < Toad.chapter_limit and guard < 40:
		guard += 1
		Toad.spawn(scene, spot)
		await _frames(1)
	var at_limit := get_tree().get_nodes_in_group("toad")
	_check(at_limit.size() == Toad.chapter_limit, "the chapter holds 20 toads at its limit (%d)" % at_limit.size())
	var oldest: Toad = null
	for node in at_limit:
		var other := node as Toad
		if other != null and (oldest == null or other._order < oldest._order):
			oldest = other
	# Keep the oldest toad's id: a freed node must not be compared with null.
	var oldest_id := oldest.get_instance_id() if oldest != null else 0
	Toad.spawn(scene, spot)
	await _frames(3)
	var after_cap := get_tree().get_nodes_in_group("toad")
	_check(after_cap.size() == Toad.chapter_limit, "a 21st toad keeps the count at 20 (%d)" % after_cap.size())
	_check(oldest_id != 0 and not is_instance_id_valid(oldest_id), "the oldest toad vanishes past the limit")

	# ---------------------------------------------------------- J2: the goblin king
	print("[smoke] the goblin king")
	# The yard is out of budget. With one goblin left on the books, the king waits.
	yard._boss_spawned = false
	yard._boss_defeated = false
	yard._goblins_left = 1
	yard._director_timer = 0.0
	yard._process(0.016)
	await _frames(2)
	_check(get_tree().get_nodes_in_group("monster").size() > 0 and not yard._boss_spawned,
		"the king waits while a goblin still stands")
	for node in get_tree().get_nodes_in_group("monster"):
		node.queue_free()
	await _frames(3)
	yard._process(0.016)
	await _frames(2)
	_check(yard._boss_spawned and yard.boss != null and is_instance_valid(yard.boss),
		"the goblin king comes out when the last goblin falls")
	if yard.boss == null:
		_finish()
		return
	var king: GoblinKing = yard.boss
	_check(king.max_hp > Goblin.LEADER_HP, "the king is tougher than a paper-crown leader (%.0f hp)" % king.max_hp)
	_check(king.is_in_group("boss") and king.display_name == "Goblin King" and king.get("bar_colour") != null,
		"the goblin king has a boss battle health bar")
	_check(yard._escorts.size() >= Playground.GROUP_MIN and yard._escorts.size() <= Playground.GROUP_MAX,
		"the king arrives with a standard group of goblins (%d)" % yard._escorts.size())
	# Hold the gang still: the checks below drive the king by hand.
	for node in yard._escorts:
		if is_instance_valid(node):
			node.set_physics_process(false)
	king.set_physics_process(false)
	for node in yard._escorts:
		if is_instance_valid(node):
			node.queue_free()
	await _frames(3)
	yard._escort_delay = 0.0
	yard._process(0.016)
	await _frames(2)
	_check(yard._escorts.size() >= Playground.GROUP_MIN and yard._escorts.size() <= Playground.GROUP_MAX,
		"more goblins come out while the king lives (%d)" % yard._escorts.size())
	for node in yard._escorts:
		if is_instance_valid(node):
			node.set_physics_process(false)
	yard._process(0.016)
	_check(yard._escort_delay > 0.0, "the next group waits while the king's goblins live")
	_check(king.rope_range() > Goblin.ROPE_RANGE,
		"the king's rope reaches further than a skipper's (%.1f m)" % king.rope_range())
	# the slingshot fires three stones in a fan
	for child in yard._spawn_root.get_children():
		if child is Gravel:
			child.queue_free()
	await _frames(1)
	king._fire_slingshot()
	await _frames(1)
	var stones: Array = []
	for child in yard._spawn_root.get_children():
		if child is Gravel and not child.is_queued_for_deletion():
			stones.append(child)
	_check(stones.size() == 3, "the king's slingshot fires three stones (%d)" % stones.size())
	if stones.size() == 3:
		var dir_a: Vector3 = stones[0].velocity.normalized()
		var dir_b: Vector3 = stones[1].velocity.normalized()
		var dir_c: Vector3 = stones[2].velocity.normalized()
		var spread := maxf(dir_a.angle_to(dir_b), dir_b.angle_to(dir_c))
		_check(spread > 0.15, "the three stones fan out in a spread (%.2f rad)" % spread)
	for node in stones:
		node.queue_free()
	# a prop right at his hand must not eat the stones
	var sling_wall := StaticBody3D.new()
	sling_wall.collision_layer = Grey.LAYER_WORLD
	sling_wall.collision_mask = 0
	var sling_wall_shape := CollisionShape3D.new()
	var sling_wall_box := BoxShape3D.new()
	sling_wall_box.size = Vector3(0.3, 0.3, 0.3)
	sling_wall_shape.shape = sling_wall_box
	sling_wall.add_child(sling_wall_shape)
	yard._spawn_root.add_child(sling_wall)
	var sling_hand: Vector3 = king.global_position + Vector3.UP * GoblinKing.SLING_ORIGIN_HEIGHT
	var sling_to_her: Vector3 = player.global_position - king.global_position
	sling_to_her.y = 0.0
	sling_to_her = sling_to_her.normalized() if sling_to_her.length() > 0.01 else Vector3.ZERO
	sling_wall.global_position = sling_hand + sling_to_her * 0.15
	await _frames(2)
	king._fire_slingshot()
	await _frames(2)
	var wall_stones := 0
	for child in yard._spawn_root.get_children():
		if child is Gravel and not child.is_queued_for_deletion():
			wall_stones += 1
	_check(wall_stones == 3, "the king's stones clear a prop at his hand (%d)" % wall_stones)
	for child in yard._spawn_root.get_children():
		if child is Gravel:
			child.queue_free()
	sling_wall.queue_free()
	await _frames(1)
	# the pogo leap is higher than a pogo kid's hop and lands on her head
	var body_spot: Vector3 = player.global_position
	player.global_position = Vector3(0.0, 0.25, 11.0)
	player.velocity = Vector3.ZERO
	king.global_position = Vector3(0.0, 0.35, 15.0)
	king.velocity = Vector3.ZERO
	king._attack_wait = 0.0
	king._pogo_wait = 99.0
	king._sling_wait = 99.0
	king._rope_wait = 99.0
	king.set_physics_process(true)
	await _frames(4)
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	var hp_before_pogo: float = GameState.hp
	king._start_pogo()
	_check(king._pogo_air and king.velocity.y > Goblin.HOP_LIFT,
		"the king's pogo leap goes higher than a pogo kid's hop (%.1f m/s)" % king.velocity.y)
	var pogo_landed := false
	for i in 130:
		await _frames(1)
		if not king._pogo_air:
			pogo_landed = true
			break
	_check(pogo_landed, "the king's pogo leap comes down")
	_check(GameState.hp < hp_before_pogo,
		"the king's pogo lands on her head (%.0f to %.0f hp)" % [hp_before_pogo, GameState.hp])
	king.set_physics_process(false)
	king._pogo_air = false
	player.global_position = body_spot
	player.velocity = Vector3.ZERO
	var king_spot: Vector3 = king.global_position
	var king_hearts_before := {}
	for king_heart in get_tree().get_nodes_in_group("heart_sticker"):
		king_hearts_before[king_heart] = true
	var king_jars_before := {}
	for king_jar in get_tree().get_nodes_in_group("glitter_drop"):
		king_jars_before[king_jar] = true
	var king_drops_before := {}
	for king_drop in _component_drops():
		king_drops_before[king_drop] = true
	king.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.SILVER, king_spot, null, null))
	await _frames(3)
	_check(yard._boss_defeated, "vanquishing the king ends the boss fight")
	var king_full_heart := false
	for king_heart in get_tree().get_nodes_in_group("heart_sticker"):
		if not king_hearts_before.has(king_heart) \
				and (king_heart as HeartSticker).is_whole() \
				and (king_heart as Node3D).global_position.distance_to(king_spot) < 4.0:
			king_full_heart = true
	_check(king_full_heart, "a beaten boss always drops a full heart sticker")
	var king_boss_sticker := false
	for king_drop in _component_drops():
		if not king_drops_before.has(king_drop) \
				and king_drop.global_position.distance_to(king_spot) < 4.0:
			king_boss_sticker = true
	_check(king_boss_sticker, "a beaten boss always drops a spell sticker")
	var king_full_jar := false
	for king_jar in get_tree().get_nodes_in_group("glitter_drop"):
		var king_boss_jar := king_jar as GlitterCache
		if king_boss_jar != null and not king_jars_before.has(king_jar) \
				and king_boss_jar.amount == DestructionManager.BOSS_JAR_AMOUNT \
				and king_boss_jar.global_position.distance_to(king_spot) < 4.0:
			king_full_jar = true
	_check(king_full_jar, "a beaten boss always drops a full jar of glitter")
	_check(not yard.back_gate.enabled, "demo mode keeps the back gate shut when the king falls")
	yard._go_suburbia()
	await _frames(2)
	_check(scene.room == "playground", "demo mode keeps her in the playground")
	# Demo mode loops: the king falls, the enemies reset, the drops stay.
	# Freeze the pickups for this check: the magnet on the player would otherwise pull
	# in any drop that landed in her reach, and the count would drift for no reset.
	var loop_pickups: Array = []
	for group in ["heart_sticker", "glitter_drop"]:
		loop_pickups.append_array(get_tree().get_nodes_in_group(group))
	loop_pickups.append_array(_component_drops())
	var loop_before := {}
	for loop_pickup in loop_pickups:
		loop_pickup.set_process(false)
		loop_before[loop_pickup] = loop_pickup.global_position
	yard._loop_reset_wait = 0.0
	yard._process(0.016)
	await _frames(2)
	_check(not yard._boss_spawned and not yard._boss_defeated and yard.boss == null,
		"in demo mode the king's fall resets the boss state")
	_check(yard._goblins_left == Playground.GOBLIN_BUDGET and yard._escorts.is_empty(),
		"the demo yard starts the goblin budget again (%d)" % yard._goblins_left)
	var loop_monsters := 0
	for loop_node in get_tree().get_nodes_in_group("monster"):
		if yard.is_ancestor_of(loop_node):
			loop_monsters += 1
	_check(loop_monsters == 0, "the old goblins leave the yard before the next round (%d)" % loop_monsters)
	var loop_kept := 0
	for loop_pickup in loop_before:
		if is_instance_valid(loop_pickup) and not loop_pickup.is_queued_for_deletion() \
				and loop_pickup.global_position.distance_to(loop_before[loop_pickup]) < 0.01:
			loop_kept += 1
	_check(loop_kept == loop_before.size(),
		"dropped items stay where they are when the demo yard resets (%d of %d)" % [loop_kept, loop_before.size()])
	for loop_pickup in loop_before:
		if is_instance_valid(loop_pickup):
			loop_pickup.set_process(true)
	yard._director_timer = 0.0
	yard._process(0.016)
	await _frames(2)
	var loop_new_goblins := 0
	for loop_node in get_tree().get_nodes_in_group("monster"):
		if yard.is_ancestor_of(loop_node):
			loop_new_goblins += 1
	_check(loop_new_goblins >= Playground.GROUP_MIN and loop_new_goblins <= Playground.GROUP_MAX
			and yard._goblins_left == Playground.GOBLIN_BUDGET - loop_new_goblins,
		"the demo yard sends out goblins again after the reset (%d)" % loop_new_goblins)
	# Put the flag back for the full game checks below.
	yard._boss_defeated = true
	# The town belongs to the full game, so turn demo mode off for the rest of the test.
	GameState.demo_mode = false
	yard._open_back_gate()
	_check(yard.back_gate.enabled, "the back gate opens when the king falls in full game mode")
	for node in yard._escorts:
		if is_instance_valid(node):
			node.queue_free()
	await _frames(1)
	GameState.open_exit = ""
	yard._go_suburbia()
	await _frames(4)
	_check(scene.room == "suburbia", "the open gate leads to the streets of suburbia")
	_check(scene.room_node is Suburbia, "suburbia is a hub level of its own")
	# High Street and the town square: exits with signs, each locked until opened.
	var hub := scene.room_node as Suburbia
	var hub_exit_keys := ["hospital", "open_air_market", "school", "laundromat_fire_station", "town_hall", "hidden_lane"]
	var hub_has_all := hub != null and hub.locked_exits.size() == hub_exit_keys.size()
	if hub_has_all:
		for hub_key in hub_exit_keys:
			if not hub.locked_exits.has(hub_key):
				hub_has_all = false
	_check(hub_has_all, "suburbia has exits for the hospital, market, school, laundromat, town hall and hidden lane")
	var hub_signs: Array[String] = []
	for node in hub.find_children("*", "Label3D", true, false):
		hub_signs.append((node as Label3D).text)
	for wanted_sign in ["HOSPITAL", "OPEN AIR MARKET", "SCHOOL", "LAUNDROMAT & FIRE STATION", "TOWN HALL", "hidden lane"]:
		_check(hub_signs.has(wanted_sign), "suburbia has a sign for %s" % wanted_sign.to_lower())
	for hub_key in hub_exit_keys:
		var hub_door := hub.locked_exits.get(hub_key) as Interact
		_check(hub_door != null and hub_door.is_inside_tree() and hub_door.enabled
			and hub_door.prompt_text().contains("locked"),
			"the %s exit is shut and its prompt says locked" % hub_key)
		if hub_door != null:
			var hub_toasts: Array[String] = []
			var hear_hub_toast := func(line: String) -> void: hub_toasts.append(line)
			GameState.toast.connect(hear_hub_toast)
			hub_door.interact(player)
			GameState.toast.disconnect(hear_hub_toast)
			_check(not hub_toasts.is_empty() and hub_toasts[0].contains("locked"),
				"trying the %s exit says it is locked" % hub_key)
	# The exit for the chosen glitter colour opens; the rest stay shut.
	GameState.open_exit = "hospital"
	hub._refresh_exits()
	var hub_hospital := hub.locked_exits.get("hospital") as Interact
	var hub_school := hub.locked_exits.get("school") as Interact
	_check(hub_hospital != null and not hub_hospital.prompt_text().contains("locked")
		and hub_hospital.prompt_text().contains("hospital"),
		"the hospital exit opens when the hospital is the chosen level")
	_check(hub_school != null and hub_school.prompt_text().contains("locked"),
		"the school exit stays locked when the hospital is open")
	# The town hall is not built yet, so it gives the open message without leaving town.
	GameState.open_exit = "town_hall"
	hub._refresh_exits()
	var hub_town_hall := hub.locked_exits.get("town_hall") as Interact
	var hub_open_toasts: Array[String] = []
	var hear_open_toast := func(line: String) -> void: hub_open_toasts.append(line)
	GameState.toast.connect(hear_open_toast)
	if hub_town_hall != null:
		hub_town_hall.interact(player)
	GameState.toast.disconnect(hear_open_toast)
	_check(not hub_open_toasts.is_empty() and hub_open_toasts[0].contains("open"),
		"trying the open exit says it is open")
	_check(hub_town_hall != null and not hub_town_hall.prompt_text().contains("locked")
		and hub_hospital != null and hub_hospital.prompt_text().contains("locked"),
		"the open exit swaps when the glitter colour swaps")
	var hub_open_tags := 0
	for hub_tag in hub._exit_tags.values():
		if hub_tag is Label3D and (hub_tag as Label3D).text == "open":
			hub_open_tags += 1
	_check(hub_open_tags == 1, "exactly one exit sign tag says open (%d)" % hub_open_tags)
	# Yellow opens the laundromat and fire station, and only that exit.
	GameState.open_exit = "laundromat_fire_station"
	hub._refresh_exits()
	var hub_laundry := hub.locked_exits.get("laundromat_fire_station") as Interact
	_check(hub_laundry != null and not hub_laundry.prompt_text().contains("locked")
		and hub_laundry.prompt_text().contains("laundromat"),
		"the laundromat and fire station exit opens when yellow is chosen")
	_check(hub_hospital != null and hub_hospital.prompt_text().contains("locked"),
		"the hospital exit locks again when yellow is chosen")
	var hub_yellow_tags := 0
	for hub_tag_yellow in hub._exit_tags.values():
		if hub_tag_yellow is Label3D and (hub_tag_yellow as Label3D).text == "open":
			hub_yellow_tags += 1
	_check(hub_yellow_tags == 1, "only the yellow exit tag says open (%d)" % hub_yellow_tags)
	# No spell stickers here, but glitter jars and high windowsills for the cat.
	var hub_spell_pickups := 0
	for hub_pickup in get_tree().get_nodes_in_group("pickup"):
		if hub.is_ancestor_of(hub_pickup) and (hub_pickup is ComponentDrop or hub_pickup is ComponentCache):
			hub_spell_pickups += 1
	_check(hub_spell_pickups == 0, "suburbia holds no spell stickers")
	var hub_jars := 0
	for hub_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
		if hub.is_ancestor_of(hub_jar_node):
			hub_jars += 1
	_check(hub_jars >= 6, "glitter jars stand about suburbia (%d)" % hub_jars)
	var hub_shelves := 0
	for hub_shelf_node in get_tree().get_nodes_in_group("high_shelf"):
		if hub.is_ancestor_of(hub_shelf_node):
			hub_shelves += 1
	_check(hub_shelves >= 12, "windowsills hold high props for the cat (%d)" % hub_shelves)
	# Ogres spawn on a timer, and the usual goblin group can come with them.
	_check(hub._ogres_left == Suburbia.OGRE_BUDGET and hub._sites.size() > 0,
		"suburbia holds a budget of ogres and spawn sites")
	var hub_ogres_before := get_tree().get_nodes_in_group("ogre").size()
	hub._spawn_timer = 0.0
	hub._process(0.016)
	await _frames(2)
	_check(get_tree().get_nodes_in_group("ogre").size() == hub_ogres_before + 1
		and hub._ogres_left == Suburbia.OGRE_BUDGET - 1,
		"an ogre spawns on the timer and spends one from the budget")
	hub._ogres_left = 0
	hub._spawn_timer = 0.0
	hub._process(0.016)
	await _frames(2)
	_check(get_tree().get_nodes_in_group("ogre").size() == hub_ogres_before + 1,
		"no more ogres spawn once the budget is spent")
	var hub_goblin_site: Vector3 = hub._sites[hub._sites.size() - 1]
	var hub_goblins_before := get_tree().get_nodes_in_group("goblin").size()
	hub._spawn_goblins(hub_goblin_site)
	await _frames(2)
	var hub_goblins_added := get_tree().get_nodes_in_group("goblin").size() - hub_goblins_before
	_check(hub_goblins_added >= Suburbia.GOBLIN_MIN and hub_goblins_added <= Suburbia.GOBLIN_MAX,
		"an ogre's escort is %d to %d goblins (%d)" % [Suburbia.GOBLIN_MIN, Suburbia.GOBLIN_MAX, hub_goblins_added])
	_check(Suburbia.OGRE_ESCORT_CHANCE > 0.0 and Suburbia.OGRE_ESCORT_CHANCE < 1.0,
		"an ogre is accompanied by goblins on a chance, not always")
	# A broken object in town pays a little glitter, and has a 10% chance of a random
	# spell sticker and a 25% chance of a heart or torn piece.
	var hub_drops_before := _component_drops().size()
	var hub_prop := Destructible.make(hub, player.global_position + Vector3(3.0, 0.1, 0.0),
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.36, 0.42, 0.36), Color(0.8, 0.5, 0.4))
	await _frames(2)
	var hub_drops_after_break := 0
	hub_prop.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, hub_prop.global_position, null, null))
	await _frames(2)
	for dropped_node in _component_drops():
		if dropped_node.global_position.distance_to(hub_prop.global_position) < 3.0:
			hub_drops_after_break += 1
	_check(_component_drops().size() <= hub_drops_before + hub_drops_after_break
			and hub_drops_after_break <= 1,
		"a broken object in suburbia throws out at most one spell sticker (%d)" % hub_drops_after_break)
	_check(is_equal_approx(DestructionManager.HEART_DROP_CHANCE, 0.25),
		"a broken object in town has a 25% chance of a heart drop")
	var hub_glitter_near := false
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		var hub_jar := node as GlitterCache
		if hub_jar != null and hub_jar.global_position.distance_to(hub_prop.global_position) < 2.5:
			hub_glitter_near = true
	_check(hub_glitter_near, "a broken object in suburbia leaves glitter to take")
	for hub_monster in get_tree().get_nodes_in_group("monster"):
		if hub.is_ancestor_of(hub_monster):
			hub_monster.queue_free()
	await _frames(2)

	# From here the town levels roll their random finds from a fresh book, as a real run
	# does: Silver only, so every level still has new stickers to place.
	ComponentPocket.reset_level(false)
	# The extra clutter in each level's back rooms is seeded by the room seed: the same
	# seed gives the same spots, and a new seed gives a new layout.
	var layout_zones := [Rect2(-5.0, -5.0, 5.0, 5.0)]
	var saved_rng_state: int = SeedRNG.rng.state
	SeedRNG.begin_room(111, "layout_probe")
	var layout_a := LevelLoot.scatter(scene, layout_zones, 5, Callable())
	SeedRNG.begin_room(111, "layout_probe")
	var layout_a_again := LevelLoot.scatter(scene, layout_zones, 5, Callable())
	SeedRNG.begin_room(222, "layout_probe")
	var layout_b := LevelLoot.scatter(scene, layout_zones, 5, Callable())
	SeedRNG.rng.state = saved_rng_state
	_check(layout_a == layout_a_again, "one room seed always lays out the same scatter spots")
	_check(layout_a != layout_b, "a new room seed lays out new scatter spots")
	# Yellow opens the laundromat and fire station: a small level that teaches Yellow
	# with metal props and puddles.
	GameState.open_exit = "laundromat_fire_station"
	hub._on_locked_exit("laundromat_fire_station")
	await _frames(4)
	_check(scene.room == "laundromat" and scene.room_node is Laundromat,
		"the open laundromat exit leads into the laundromat and fire station level")
	var laundry := scene.room_node as Laundromat
	if laundry != null:
		await _frames(12)
		_check(Laundromat.SIZE.x >= 60.0 and Laundromat.SIZE.y >= 60.0,
			"the laundromat is at least 60 x 60 m (%s)" % Laundromat.SIZE)
		_check(laundry.goblins_left() == Laundromat.GOBLIN_COUNT,
			"the laundromat holds a few goblins (%d)" % laundry.goblins_left())
		var laundry_puddles := 0
		for laundry_puddle_node in get_tree().get_nodes_in_group("puddle"):
			if laundry.is_ancestor_of(laundry_puddle_node):
				laundry_puddles += 1
		_check(laundry_puddles >= Laundromat.PUDDLES,
			"puddles lie on the laundromat floor (%d)" % laundry_puddles)
		var laundry_metal := 0
		for laundry_prop in get_tree().get_nodes_in_group("breakable"):
			if laundry.is_ancestor_of(laundry_prop) and laundry_prop is Destructible \
					and (laundry_prop as Destructible).material == SpellSpec.PropMaterial.METAL:
				laundry_metal += 1
		_check(laundry_metal >= Laundromat.METAL_PROPS,
			"metal machines and lockers fill the level (%d)" % laundry_metal)
		_check(laundry.extra_props.size() >= Laundromat.SCATTER_MIN
			and laundry.extra_props.size() <= Laundromat.SCATTER_MAX,
			"the laundromat back rooms get random extra props (%d)" % laundry.extra_props.size())
		var laundry_yellow_jars := 0
		for laundry_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
			var laundry_jar := laundry_jar_node as GlitterCache
			if laundry_jar != null and laundry.is_ancestor_of(laundry_jar) \
					and laundry_jar.colour == SpellSpec.Glitter.YELLOW:
				laundry_yellow_jars += 1
		_check(laundry_yellow_jars >= 1,
			"yellow glitter jars stand in the level (%d)" % laundry_yellow_jars)
		_check_level_loot(laundry, "the laundromat")
		# A goblin standing in a puddle gets wet.
		var laundry_wet_goblin: Goblin = null
		if not laundry._goblins.is_empty():
			laundry_wet_goblin = laundry._goblins[0]
		_check(laundry_wet_goblin != null and laundry_wet_goblin.wet > 0.0,
			"a goblin that stands in a puddle gets wet")
		if laundry_wet_goblin != null:
			if laundry_wet_goblin.wet <= 0.0:
				laundry_wet_goblin.global_position = Vector3(-7.5, 0.1, -1.0)
				await _frames(40)
			# Yellow hits a wet goblin for double. Red overalls take normal yellow damage,
			# so the check reads only the wet doubling.
			laundry_wet_goblin.affinity = SpellSpec.Glitter.RED
			laundry_wet_goblin.wet = 5.0
			var wet_hp_before := laundry_wet_goblin.hp
			laundry_wet_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.YELLOW,
				laundry_wet_goblin.global_position, null, null))
			var wet_drop := wet_hp_before - laundry_wet_goblin.hp
			_check(is_equal_approx(wet_drop, 8.0),
				"yellow hits a wet goblin for double (%.1f)" % wet_drop)
		# Yellow breaks metal that Silver barely scratches.
		var laundry_metal_prop: Destructible = null
		for laundry_prop2 in get_tree().get_nodes_in_group("breakable"):
			if laundry.is_ancestor_of(laundry_prop2) and laundry_prop2 is Destructible \
					and (laundry_prop2 as Destructible).material == SpellSpec.PropMaterial.METAL:
				laundry_metal_prop = laundry_prop2 as Destructible
				break
		if laundry_metal_prop != null:
			var metal_hp_before := laundry_metal_prop.hp
			laundry_metal_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.YELLOW,
				laundry_metal_prop.global_position, null, null))
			var yellow_metal := metal_hp_before - laundry_metal_prop.hp
			var metal_mid := laundry_metal_prop.hp
			laundry_metal_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.SILVER,
				laundry_metal_prop.global_position, null, null))
			var silver_metal := metal_mid - laundry_metal_prop.hp
			_check(yellow_metal > silver_metal * 5.0,
				"yellow breaks metal that Silver barely scratches (%.1f vs %.1f)" % [yellow_metal, silver_metal])
		# The open north wing is the Boiler Golem's arena. It waits until she steps in.
		_check(not laundry._boss_spawned and laundry.boss == null,
			"the Boiler Golem waits in the north arena until she enters")
		var laundry_home: Vector3 = player.global_position
		player.global_position = Vector3(0.0, 0.25, -18.0)
		player.velocity = Vector3.ZERO
		await _frames(4)
		_check(laundry._boss_spawned and laundry.boss != null and is_instance_valid(laundry.boss),
			"stepping into the north wing wakes the Boiler Golem")
		var boiler: BoilerGolem = laundry.boss
		if boiler != null:
			_check(boiler.max_hp > Goblin.LEADER_HP,
				"the Boiler Golem is tougher than a paper-crown leader (%.0f hp)" % boiler.max_hp)
			_check(boiler.is_in_group("boss") and boiler.display_name == "Boiler Golem"
				and not boiler.is_in_group("goblin"),
				"the Boiler Golem is a boss with a name for the HUD, and not a goblin")
			# The golem is big: its body and its collision shape are scaled up.
			var boiler_shape := boiler.get_child(0) as CollisionShape3D
			var boiler_capsule: CapsuleShape3D = null
			if boiler_shape != null:
				boiler_capsule = boiler_shape.shape as CapsuleShape3D
			_check(boiler._visual != null and boiler._visual.scale.x >= 1.3
				and boiler_capsule != null and boiler_capsule.radius >= 0.6 and boiler_capsule.height >= 2.3,
				"the Boiler Golem is built bigger, body and collision alike")
			_check(boiler.get_tree().get_nodes_in_group("puddle").size() >= Laundromat.PUDDLES + 2,
				"two arena puddles give wet ground in the north wing")
			# The boss does not scare.
			boiler.scare()
			_check(not boiler.dead, "the boss does not run when a neighbour is toaded")
			# Yellow is its weak spot: every other colour does half of a dry hit.
			var dry_hits := {}
			for element in [SpellSpec.Glitter.SILVER, SpellSpec.Glitter.RED, SpellSpec.Glitter.BLUE,
					SpellSpec.Glitter.GREEN, SpellSpec.Glitter.YELLOW]:
				boiler.wet = 0.0
				boiler.frozen = 0.0
				boiler.poisoned = 0.0
				boiler.burning = 0.0
				var dry_before := boiler.hp
				boiler.take_hit(DamageInfo.make(10.0, element, boiler.global_position, null, null))
				dry_hits[element] = dry_before - boiler.hp
			_check(is_equal_approx(dry_hits[SpellSpec.Glitter.YELLOW], 10.0)
				and is_equal_approx(dry_hits[SpellSpec.Glitter.SILVER], 5.0)
				and is_equal_approx(dry_hits[SpellSpec.Glitter.RED], 5.0)
				and is_equal_approx(dry_hits[SpellSpec.Glitter.BLUE], 5.0)
				and is_equal_approx(dry_hits[SpellSpec.Glitter.GREEN], 5.0),
				"Yellow does full damage to the Boiler Golem, and other colours do half")
			# Yellow hits a wet boss for double.
			boiler.wet = 5.0
			boiler.frozen = 0.0
			boiler.poisoned = 0.0
			boiler.burning = 0.0
			var boiler_before := boiler.hp
			boiler.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.YELLOW,
				boiler.global_position, null, null))
			var boiler_wet_drop := boiler_before - boiler.hp
			_check(is_equal_approx(boiler_wet_drop, 8.0),
				"yellow hits a wet Boiler Golem for double (%.1f)" % boiler_wet_drop)
			boiler.set_physics_process(false)
			# Henchmen: a group comes out with it, and fresh groups come while it lives.
			var boiler_gang_start := boiler.henchmen_left()
			_check(boiler_gang_start == BossHenchmen.GROUP_SIZE,
				"the Boiler Golem wakes with a group of goblin henchmen (%d)" % boiler_gang_start)
			var boiler_gang_ok := true
			for boiler_hench in boiler._henchmen.members():
				if not boiler.in_arena(boiler_hench.global_position) \
						or not boiler_hench.is_in_group("boss_henchman"):
					boiler_gang_ok = false
			_check(boiler_gang_ok, "the Boiler Golem's henchmen stand in the arena as boss henchmen")
			var boiler_first_hench: Goblin = boiler._henchmen.members()[0]
			boiler_first_hench.queue_free()
			await _frames(1)
			_check(boiler.henchmen_left() == BossHenchmen.GROUP_SIZE - 1,
				"a fallen henchman leaves the rest of his group standing")
			boiler._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(boiler.henchmen_left() > BossHenchmen.GROUP_SIZE - 1
					and boiler.henchmen_left() <= BossHenchmen.MAX_ALIVE,
				"the Boiler Golem calls in more henchmen when the interval passes (%d)" % boiler.henchmen_left())
			boiler._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			boiler._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(boiler.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"henchmen stop coming at the cap (%d)" % boiler.henchmen_left())
			boiler._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(boiler.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"no more henchmen come while the cap is full")
			for boiler_hench in boiler._henchmen.members():
				if boiler_hench != null and is_instance_valid(boiler_hench):
					boiler_hench.queue_free()
			await _frames(1)
			_check(boiler.henchmen_left() == 0, "the arena clears when its henchmen fall")
			boiler._update_statuses(BossHenchmen.GROUP_INTERVAL - 1.0)
			_check(boiler.henchmen_left() == 0,
				"the fallen group waits for the next interval to come back")
			boiler._update_statuses(1.5)
			_check(boiler.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"a fresh group of henchmen comes back after the interval (%d)" % boiler.henchmen_left())
			for boiler_hench in boiler._henchmen.members():
				if boiler_hench != null and is_instance_valid(boiler_hench):
					boiler_hench.queue_free()
			await _frames(1)
			# A stomp leap lands on her and leaves a scalding puddle.
			boiler._slam_air = false
			boiler.global_position = Vector3(0.0, 0.1, -21.0)
			player.global_position = Vector3(0.0, 0.25, -21.0)
			player.velocity = Vector3.ZERO
			await _frames(2)
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var hp_before_slam: float = GameState.hp
			var puddles_before := boiler.puddle_count()
			boiler._land_slam()
			await _frames(2)
			_check(GameState.hp < hp_before_slam,
				"the Boiler Golem's stomp hurts her up close (%.0f to %.0f hp)" % [hp_before_slam, GameState.hp])
			_check(boiler.puddle_count() == puddles_before + 1
				and boiler.puddle_count() <= BoilerGolem.MAX_PUDDLES,
				"the stomp leaves a scalding puddle (%d)" % boiler.puddle_count())
			# The hot ember fan throws three stones. She stands back so they fly.
			player.global_position = Vector3(0.0, 0.25, -16.2)
			player.velocity = Vector3.ZERO
			for child in laundry.get_children():
				if child is Gravel:
					child.queue_free()
			await _frames(1)
			boiler._fire_volley()
			await _frames(1)
			var boiler_stones := 0
			for child in laundry.get_children():
				if child is Gravel and not child.is_queued_for_deletion():
					boiler_stones += 1
			_check(boiler_stones == 3, "the Boiler Golem's furnace fires three hot embers (%d)" % boiler_stones)
			for child in laundry.get_children():
				if child is Gravel:
					child.queue_free()
			# Beating him ends the fight and pays a heart container and Yellow jars.
			var heart_containers_before := 0
			for heart_node in get_tree().get_nodes_in_group("heart_container"):
				if laundry.is_ancestor_of(heart_node):
					heart_containers_before += 1
			boiler._henchmen.spawn_group(boiler)
			_check(boiler.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"fresh henchmen guard the Boiler Golem at the end")
			var boiler_gang_helper: BossHenchmen = boiler._henchmen
			boiler.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.SILVER,
				boiler.global_position, null, null))
			await _frames(3)
			_check(laundry._boss_defeated and not laundry.boss_alive(),
				"vanquishing the Boiler Golem ends the boss fight")
			var boiler_gang_left := 0
			for boiler_hench_node in get_tree().get_nodes_in_group("boss_henchman"):
				if laundry.is_ancestor_of(boiler_hench_node) and not boiler_hench_node.is_queued_for_deletion():
					boiler_gang_left += 1
			_check(boiler_gang_helper.live_count() == 0 and boiler_gang_left == 0,
				"when the Boiler Golem falls, his henchmen leave the fight")
			var heart_containers_after := 0
			for heart_node in get_tree().get_nodes_in_group("heart_container"):
				if laundry.is_ancestor_of(heart_node):
					heart_containers_after += 1
			_check(heart_containers_after == heart_containers_before + 1,
				"the beaten boss leaves a heart container in the arena")
			var boss_yellow_jars := 0
			for boss_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
				var boss_jar := boss_jar_node as GlitterCache
				if boss_jar != null and laundry.is_ancestor_of(boss_jar) and boss_jar.colour == SpellSpec.Glitter.YELLOW \
						and boss_jar.global_position.z < -20.0 and boss_jar.global_position.distance_to(Vector3(0.0, 0.12, -24.5)) < 4.0:
					boss_yellow_jars += 1
			_check(boss_yellow_jars >= 2, "the beaten boss leaves yellow glitter jars in the arena (%d)" % boss_yellow_jars)
		player.global_position = laundry_home
		player.velocity = Vector3.ZERO
		GameState.invuln_timer = 0.0
		GameState.hp = GameState.max_hp()
		# The way back out leads to suburbia.
		laundry._go_suburbia()
		await _frames(4)
		_check(scene.room == "suburbia" and scene.room_node is Suburbia,
			"the laundromat door leads back out to suburbia")

	# Blue opens the open air market: a winter market in the snow that teaches Blue.
	var hub_blue := scene.room_node as Suburbia
	GameState.open_exit = "open_air_market"
	if hub_blue != null:
		hub_blue._refresh_exits()
		var market_door := hub_blue.locked_exits.get("open_air_market") as Interact
		_check(market_door != null and not market_door.prompt_text().contains("locked")
			and market_door.prompt_text().contains("market"),
			"the market exit opens when blue is chosen")
		hub_blue._on_locked_exit("open_air_market")
		await _frames(4)
	_check(scene.room == "market" and scene.room_node is Market,
		"the open market exit leads into the winter market level")
	var market := scene.room_node as Market
	if market != null:
		await _frames(12)
		_check(Market.SIZE.x >= 60.0 and Market.SIZE.y >= 60.0,
			"the winter market is at least 60 x 60 m (%s)" % Market.SIZE)
		_check(market.goblins_left() == Market.GOBLIN_COUNT,
			"the winter market holds a few goblins (%d)" % market.goblins_left())
		var market_snow := 0
		for market_snow_node in get_tree().get_nodes_in_group("snow"):
			if market.is_ancestor_of(market_snow_node):
				market_snow += 1
		_check(market_snow >= 1, "snow falls over the winter market (%d)" % market_snow)
		var market_glass := 0
		var market_ceramic := 0
		var market_metal := 0
		var market_stone := 0
		var market_wood := 0
		var market_blue_jars := 0
		for market_prop in get_tree().get_nodes_in_group("breakable"):
			if not market.is_ancestor_of(market_prop) or not (market_prop is Destructible):
				continue
			match (market_prop as Destructible).material:
				SpellSpec.PropMaterial.GLASS:
					market_glass += 1
				SpellSpec.PropMaterial.CERAMIC:
					market_ceramic += 1
				SpellSpec.PropMaterial.METAL:
					market_metal += 1
				SpellSpec.PropMaterial.STONE:
					market_stone += 1
				SpellSpec.PropMaterial.WOOD:
					market_wood += 1
		_check(market_glass >= Market.GLASS_PROPS, "glass goods fill the stalls (%d)" % market_glass)
		_check(market_ceramic >= Market.CERAMIC_PROPS, "ceramic goods fill the stalls (%d)" % market_ceramic)
		_check(market_metal >= Market.METAL_PROPS, "metal goods fill the stalls (%d)" % market_metal)
		_check(market_stone >= Market.STONE_PROPS, "stone goods fill the stalls (%d)" % market_stone)
		_check(market_wood >= Market.WOOD_PROPS, "wood crates stand about the market (%d)" % market_wood)
		_check(market.extra_props.size() >= Market.SCATTER_MIN
			and market.extra_props.size() <= Market.SCATTER_MAX,
			"the winter market north rooms get random extra goods (%d)" % market.extra_props.size())
		for market_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
			var market_jar := market_jar_node as GlitterCache
			if market_jar != null and market.is_ancestor_of(market_jar) \
					and market_jar.colour == SpellSpec.Glitter.BLUE:
				market_blue_jars += 1
		_check(market_blue_jars >= 1, "blue glitter jars stand in the market (%d)" % market_blue_jars)
		_check_level_loot(market, "the winter market")
		# Collect one prop of each material for the Blue rules.
		var blue_glass: Destructible = null
		var blue_ceramic: Destructible = null
		var blue_metal: Destructible = null
		var blue_stone: Destructible = null
		for market_prop2 in get_tree().get_nodes_in_group("breakable"):
			if not market.is_ancestor_of(market_prop2) or not (market_prop2 is Destructible):
				continue
			var market_dest := market_prop2 as Destructible
			match market_dest.material:
				SpellSpec.PropMaterial.GLASS:
					if blue_glass == null:
						blue_glass = market_dest
				SpellSpec.PropMaterial.CERAMIC:
					if blue_ceramic == null:
						blue_ceramic = market_dest
				SpellSpec.PropMaterial.METAL:
					if blue_metal == null:
						blue_metal = market_dest
				SpellSpec.PropMaterial.STONE:
					if blue_stone == null:
						blue_stone = market_dest
		# Blue shatters glass at once.
		if blue_glass != null:
			blue_glass.take_hit(DamageInfo.make(1.0, SpellSpec.Glitter.BLUE, blue_glass.global_position, null, null))
			_check(blue_glass.broken, "blue shatters glass in one hit")
		# Blue does double to ceramic.
		if blue_ceramic != null:
			var ceramic_before := blue_ceramic.hp
			blue_ceramic.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.BLUE, blue_ceramic.global_position, null, null))
			var ceramic_drop := ceramic_before - blue_ceramic.hp
			_check(is_equal_approx(ceramic_drop, 8.0), "blue does double to ceramic (%.1f)" % ceramic_drop)
		# Metal and stone are immune to Blue.
		if blue_metal != null:
			var metal_before_blue := blue_metal.hp
			blue_metal.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.BLUE, blue_metal.global_position, null, null))
			_check(is_equal_approx(blue_metal.hp, metal_before_blue) and not blue_metal.broken,
				"metal is immune to blue (%.1f left)" % blue_metal.hp)
		if blue_stone != null:
			var stone_before_blue := blue_stone.hp
			blue_stone.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.BLUE, blue_stone.global_position, null, null))
			_check(is_equal_approx(blue_stone.hp, stone_before_blue) and not blue_stone.broken,
				"stone is immune to blue (%.1f left)" % blue_stone.hp)
		# Blue freezes a goblin, and the next hit on it does double.
		var market_goblin: Goblin = null
		if not market._goblins.is_empty():
			market_goblin = market._goblins[0]
		if market_goblin != null:
			# Red overalls take normal blue damage, so the check reads only the freeze.
			market_goblin.affinity = SpellSpec.Glitter.RED
			var blue_spell := SpellData.new()
			blue_spell.element = SpellSpec.Glitter.BLUE
			var goblin_before_blue := market_goblin.hp
			market_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.BLUE,
				market_goblin.global_position, null, blue_spell))
			_check(market_goblin.frozen > 0.0 and is_equal_approx(goblin_before_blue - market_goblin.hp, 4.0),
				"blue freezes a goblin (frozen %.1f s)" % market_goblin.frozen)
			var goblin_frozen_hp := market_goblin.hp
			market_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.SILVER,
				market_goblin.global_position, null, null))
			var shatter_drop := goblin_frozen_hp - market_goblin.hp
			var frozen_expected := 4.0 * ReactionTable.affinity_multiplier(SpellSpec.Glitter.RED,
				SpellSpec.Glitter.SILVER) * 2.0
			_check(is_equal_approx(shatter_drop, frozen_expected),
				"a frozen goblin takes double from the next hit (%.1f)" % shatter_drop)
		# The north yard is the Snow Globe Queen's square. She waits until she steps in.
		_check(not market._boss_spawned and market.boss == null,
			"the Snow Globe Queen waits in the north yard until she enters")
		_check(market.arena_lanterns.size() >= 4 and market.arena_pots.size() >= 4
			and market.arena_covers.size() >= 2,
			"the square has glass lanterns, ceramic pots, and metal and stone cover")
		var market_home: Vector3 = player.global_position
		player.global_position = Vector3(0.0, 0.25, -25.0)
		player.velocity = Vector3.ZERO
		await _frames(4)
		_check(market._boss_spawned and market.boss != null and is_instance_valid(market.boss),
			"stepping into the north yard wakes the Snow Globe Queen")
		var queen: SnowGlobeQueen = market.boss
		if queen != null:
			_check(queen.max_hp > Goblin.LEADER_HP,
				"the Snow Globe Queen is tougher than a paper-crown leader (%.0f hp)" % queen.max_hp)
			_check(queen.is_in_group("boss") and queen.display_name == "Snow Globe Queen"
				and not queen.is_in_group("goblin"),
				"the Snow Globe Queen is a boss with a name for the HUD, and not a goblin")
			_check(queen.dress_pieces_left() == SnowGlobeQueen.DRESS_PIECES,
				"the Snow Globe Queen starts with her whole glass and ceramic gown (%d pieces)" % queen.dress_pieces_left())
			queen.set_physics_process(false)
			# Henchmen: a group comes out with her, and fresh groups come while she lives.
			var queen_gang_start := queen.henchmen_left()
			_check(queen_gang_start == BossHenchmen.GROUP_SIZE,
				"the Snow Globe Queen wakes with a group of goblin henchmen (%d)" % queen_gang_start)
			var queen_gang_ok := true
			for queen_hench in queen._henchmen.members():
				if not queen.in_arena(queen_hench.global_position) \
						or not queen_hench.is_in_group("boss_henchman"):
					queen_gang_ok = false
			_check(queen_gang_ok, "the Snow Globe Queen's henchmen stand in the arena as boss henchmen")
			var queen_first_hench: Goblin = queen._henchmen.members()[0]
			queen_first_hench.queue_free()
			await _frames(1)
			_check(queen.henchmen_left() == BossHenchmen.GROUP_SIZE - 1,
				"a fallen henchman leaves the rest of his group standing")
			queen._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(queen.henchmen_left() > BossHenchmen.GROUP_SIZE - 1
					and queen.henchmen_left() <= BossHenchmen.MAX_ALIVE,
				"the Snow Globe Queen calls in more henchmen when the interval passes (%d)" % queen.henchmen_left())
			queen._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			queen._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(queen.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"henchmen stop coming at the cap (%d)" % queen.henchmen_left())
			queen._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(queen.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"no more henchmen come while the cap is full")
			for queen_hench in queen._henchmen.members():
				if queen_hench != null and is_instance_valid(queen_hench):
					queen_hench.queue_free()
			await _frames(1)
			_check(queen.henchmen_left() == 0, "the square clears when its henchmen fall")
			queen._update_statuses(BossHenchmen.GROUP_INTERVAL - 1.0)
			_check(queen.henchmen_left() == 0,
				"the fallen group waits for the next interval to come back")
			queen._update_statuses(1.5)
			_check(queen.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"a fresh group of henchmen comes back after the interval (%d)" % queen.henchmen_left())
			for queen_hench in queen._henchmen.members():
				if queen_hench != null and is_instance_valid(queen_hench):
					queen_hench.queue_free()
			await _frames(1)
			# Blue breaks her glass and ceramic gown; the other colours do half.
			var snow_dry := {}
			for snow_element in [SpellSpec.Glitter.SILVER, SpellSpec.Glitter.RED, SpellSpec.Glitter.BLUE,
					SpellSpec.Glitter.YELLOW, SpellSpec.Glitter.GREEN]:
				queen.wet = 0.0
				queen.frozen = 0.0
				queen.poisoned = 0.0
				queen.burning = 0.0
				var snow_before := queen.hp
				queen.take_hit(DamageInfo.make(10.0, snow_element, queen.global_position, null, null))
				snow_dry[snow_element] = snow_before - queen.hp
			_check(is_equal_approx(snow_dry[SpellSpec.Glitter.BLUE], 10.0)
				and is_equal_approx(snow_dry[SpellSpec.Glitter.SILVER], 5.0)
				and is_equal_approx(snow_dry[SpellSpec.Glitter.RED], 5.0)
				and is_equal_approx(snow_dry[SpellSpec.Glitter.YELLOW], 5.0)
				and is_equal_approx(snow_dry[SpellSpec.Glitter.GREEN], 5.0),
				"Blue breaks the Snow Globe Queen's gown, and other colours do half")
			_check(queen.dress_pieces_left() < SnowGlobeQueen.DRESS_PIECES
				and queen.dress_pieces_left() > 0,
				"her glass and ceramic dress loses pieces as she takes damage (%d left)" % queen.dress_pieces_left())
			# A frozen Queen takes double from the next Blue hit. That hit breaks the ice,
			# her freeze clears, and she slides away.
			queen.hp = queen.max_hp
			queen._reform_dress()
			queen.global_position = Vector3(0.0, 0.1, -26.2)
			player.global_position = Vector3(0.0, 0.25, -24.8)
			player.velocity = Vector3.ZERO
			queen.frozen = 4.0
			queen.wet = 0.0
			queen.poisoned = 0.0
			queen.burning = 0.0
			var snow_spell := SpellData.new()
			snow_spell.element = SpellSpec.Glitter.BLUE
			var snow_frozen_before := queen.hp
			var queen_start_pos: Vector3 = queen.global_position
			queen.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.BLUE,
				queen.global_position, null, snow_spell))
			var snow_frozen_drop := snow_frozen_before - queen.hp
			_check(is_equal_approx(snow_frozen_drop, 20.0),
				"a frozen Snow Globe Queen takes double from the next Blue hit (%.1f)" % snow_frozen_drop)
			_check(queen.frozen <= 0.0 and queen._sliding,
				"the doubled Blue hit breaks her freeze and starts her slide")
			queen.set_physics_process(true)
			for _try in 90:
				await _frames(1)
				if not queen._sliding:
					break
			_check(queen.global_position.distance_to(queen_start_pos) > 2.0 and not queen._sliding,
				"after the doubled hit the Queen slides away (%.1f m)" % queen.global_position.distance_to(queen_start_pos))
			# Her glass staff freezes parts of the square: three ice rings show, then burst.
			queen.set_physics_process(false)
			queen._clear_patches()
			queen.global_position = Vector3(0.0, 0.1, -26.2)
			queen.frozen = 0.0
			player.global_position = Vector3(0.0, 0.25, -25.2)
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var snow_hp_before: float = GameState.hp
			queen._cast_freeze()
			_check(queen._patches.size() == 3,
				"the glass staff freezes three parts of the square (%d)" % queen._patches.size())
			queen._update_patches(SnowGlobeQueen.FREEZE_WARN + 0.1)
			_check(GameState.hp < snow_hp_before,
				"an ice ring that bursts under her hurts her (%.0f to %.0f hp)" % [snow_hp_before, GameState.hp])
			queen._clear_patches()
			# Breaking a glass lantern near her splashes freezing water and freezes her.
			queen.global_position = Vector3(0.0, 0.1, -26.2)
			queen.frozen = 0.0
			queen.hp = queen.max_hp
			var snow_lantern: Destructible = null
			for snow_l_node in market.arena_lanterns:
				if snow_l_node != null and is_instance_valid(snow_l_node) and not snow_l_node.broken:
					snow_lantern = snow_l_node
					break
			_check(snow_lantern != null and snow_lantern.material == SpellSpec.PropMaterial.GLASS,
				"glass lanterns stand around the square")
			if snow_lantern != null:
				queen.global_position = Vector3(snow_lantern.global_position.x + 1.5, 0.1, snow_lantern.global_position.z + 0.6)
				snow_lantern.take_hit(DamageInfo.make(1.0, SpellSpec.Glitter.BLUE, snow_lantern.global_position, null, null))
				_check(snow_lantern.broken, "blue shatters a glass lantern in one hit")
				_check(queen.frozen >= SnowGlobeQueen.SPLASH_FREEZE - 0.01,
					"freezing water from the lantern freezes the Snow Globe Queen nearby (frozen %.1f s)" % queen.frozen)
			# A ceramic pot also splashes freezing water when Blue breaks it.
			queen.frozen = 0.0
			var snow_pot: Destructible = null
			for snow_p_node in market.arena_pots:
				if snow_p_node != null and is_instance_valid(snow_p_node) and not snow_p_node.broken:
					snow_pot = snow_p_node
					break
			_check(snow_pot != null and snow_pot.material == SpellSpec.PropMaterial.CERAMIC,
				"ceramic pots stand around the square")
			if snow_pot != null:
				queen.global_position = Vector3(snow_pot.global_position.x + 1.5, 0.1, snow_pot.global_position.z - 0.6)
				snow_pot.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.BLUE, snow_pot.global_position, null, null))
				_check(snow_pot.broken, "blue breaks a ceramic pot")
				_check(queen.frozen >= SnowGlobeQueen.SPLASH_FREEZE - 0.01,
					"freezing water from the pot freezes the Snow Globe Queen nearby (frozen %.1f s)" % queen.frozen)
			# Beating her ends the fight and pays a heart container and Blue jars.
			player.global_position = Vector3(-27.0, 0.25, -25.0)
			player.velocity = Vector3.ZERO
			var snow_hearts_before := 0
			for snow_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if market.is_ancestor_of(snow_heart_node):
					snow_hearts_before += 1
			queen._henchmen.spawn_group(queen)
			_check(queen.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"fresh henchmen guard the Snow Globe Queen at the end")
			var queen_gang_helper: BossHenchmen = queen._henchmen
			queen.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.BLUE,
				queen.global_position, null, null))
			await _frames(3)
			_check(market._boss_defeated and not market.boss_alive(),
				"vanquishing the Snow Globe Queen ends the boss fight")
			var queen_gang_left := 0
			for queen_hench_node in get_tree().get_nodes_in_group("boss_henchman"):
				if market.is_ancestor_of(queen_hench_node) and not queen_hench_node.is_queued_for_deletion():
					queen_gang_left += 1
			_check(queen_gang_helper.live_count() == 0 and queen_gang_left == 0,
				"when the Snow Globe Queen falls, her henchmen leave the fight")
			var snow_hearts_after := 0
			for snow_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if market.is_ancestor_of(snow_heart_node):
					snow_hearts_after += 1
			_check(snow_hearts_after == snow_hearts_before + 1,
				"the beaten Snow Globe Queen leaves a heart container in the square")
			var snow_blue_jars := 0
			for snow_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
				var snow_boss_jar := snow_jar_node as GlitterCache
				if snow_boss_jar != null and market.is_ancestor_of(snow_boss_jar) \
						and snow_boss_jar.colour == SpellSpec.Glitter.BLUE \
						and snow_boss_jar.global_position.distance_to(Vector3(0.0, 0.12, -26.2)) < 4.0:
					snow_blue_jars += 1
			_check(snow_blue_jars >= 2,
				"the beaten Snow Globe Queen leaves blue glitter jars in the square (%d)" % snow_blue_jars)
		player.global_position = market_home
		player.velocity = Vector3.ZERO
		GameState.invuln_timer = 0.0
		GameState.hp = GameState.max_hp()
		# The way back out leads to suburbia.
		market._go_suburbia()
		await _frames(4)
		_check(scene.room == "suburbia" and scene.room_node is Suburbia,
			"the market gate leads back out to suburbia")

	# Green opens the hospital: a small clinic that teaches Green and being sick.
	var hub_green := scene.room_node as Suburbia
	GameState.open_exit = "hospital"
	if hub_green != null:
		hub_green._refresh_exits()
		var hospital_door := hub_green.locked_exits.get("hospital") as Interact
		_check(hospital_door != null and not hospital_door.prompt_text().contains("locked")
			and hospital_door.prompt_text().contains("hospital"),
			"the hospital exit opens when green is chosen")
		if hospital_door != null:
			hospital_door.interact(player)
		else:
			hub_green._on_locked_exit("hospital")
		await _frames(4)
	_check(scene.room == "hospital" and scene.room_node is Hospital,
		"the open hospital exit leads into the hospital level")
	var hospital := scene.room_node as Hospital
	if hospital != null:
		await _frames(12)
		var doc_home: Vector3 = player.global_position
		_check(Hospital.SIZE.x >= 60.0 and Hospital.SIZE.y >= 60.0,
			"the hospital is at least 60 x 60 m (%s)" % Hospital.SIZE)
		_check(hospital.goblins_left() == Hospital.GOBLIN_COUNT,
			"the hospital holds a few goblins (%d)" % hospital.goblins_left())
		var hospital_miasma := 0
		for hospital_miasma_node in get_tree().get_nodes_in_group("miasma"):
			if hospital.is_ancestor_of(hospital_miasma_node):
				hospital_miasma += 1
		_check(hospital_miasma >= Hospital.MIASMAS,
			"sick air clouds hang in the hospital (%d)" % hospital_miasma)
		var hospital_glass := 0
		var hospital_ceramic := 0
		var hospital_wood := 0
		var hospital_paper := 0
		var hospital_stone := 0
		var hospital_stone_prop: Destructible = null
		for hospital_prop in get_tree().get_nodes_in_group("breakable"):
			if not hospital.is_ancestor_of(hospital_prop) or not (hospital_prop is Destructible):
				continue
			var hospital_dest := hospital_prop as Destructible
			match hospital_dest.material:
				SpellSpec.PropMaterial.GLASS:
					hospital_glass += 1
				SpellSpec.PropMaterial.CERAMIC:
					hospital_ceramic += 1
				SpellSpec.PropMaterial.WOOD:
					hospital_wood += 1
				SpellSpec.PropMaterial.PAPER:
					hospital_paper += 1
				SpellSpec.PropMaterial.STONE:
					hospital_stone += 1
					if hospital_stone_prop == null:
						hospital_stone_prop = hospital_dest
		_check(hospital_glass >= Hospital.GLASS_PROPS, "medicine bottles fill the hospital (%d)" % hospital_glass)
		_check(hospital_ceramic >= Hospital.CERAMIC_PROPS, "ceramic jars fill the hospital (%d)" % hospital_ceramic)
		_check(hospital_wood >= Hospital.WOOD_PROPS, "wooden cabinets and crates stand in the hospital (%d)" % hospital_wood)
		_check(hospital_paper >= Hospital.PAPER_PROPS, "paper files and boxes lie in the hospital (%d)" % hospital_paper)
		_check(hospital_stone >= Hospital.STONE_PROPS, "stone benches and statues stand in the garden (%d)" % hospital_stone)
		_check(hospital.extra_props.size() >= Hospital.SCATTER_MIN
			and hospital.extra_props.size() <= Hospital.SCATTER_MAX,
			"the hospital back rooms get random extra props (%d)" % hospital.extra_props.size())
		var hospital_green_jars := 0
		for hospital_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
			var hospital_jar := hospital_jar_node as GlitterCache
			if hospital_jar != null and hospital.is_ancestor_of(hospital_jar) \
					and hospital_jar.colour == SpellSpec.Glitter.GREEN:
				hospital_green_jars += 1
		_check(hospital_green_jars >= 1, "green glitter jars stand in the hospital (%d)" % hospital_green_jars)
		_check_level_loot(hospital, "the hospital")
		# Sick air makes a goblin sick.
		var hospital_goblin: Goblin = null
		if not hospital._goblins.is_empty():
			hospital_goblin = hospital._goblins[0]
		_check(hospital_goblin != null and hospital_goblin.poisoned > 0.0,
			"a goblin in the sick air gets sick")
		if hospital_goblin != null:
			# Sickness adds no damage now: it slows his feet and his attacks instead.
			# White overalls let silver through at normal damage, so the check reads only sickness.
			hospital_goblin.affinity = ReactionTable.AFFINITY_NONE
			hospital_goblin.poisoned = 5.0
			var sick_hp_before := hospital_goblin.hp
			hospital_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.SILVER,
				hospital_goblin.global_position, null, null))
			var sick_drop := sick_hp_before - hospital_goblin.hp
			_check(is_equal_approx(sick_drop, 4.0),
				"a sick monster takes no extra damage (%.1f)" % sick_drop)
			_check(is_equal_approx(hospital_goblin.status_pace(), ReactionTable.SICK_SCALE),
				"a sick monster runs on a slower beat (%.2f)" % hospital_goblin.status_pace())
			# A Green spell makes a healthy monster sick.
			hospital_goblin.poisoned = 0.0
			hospital_goblin._sick_mark.visible = false
			# Blue overalls take normal green damage, so the check reads only the sickness.
			hospital_goblin.affinity = SpellSpec.Glitter.BLUE
			var green_spell := SpellData.new()
			green_spell.element = SpellSpec.Glitter.GREEN
			var clean_hp_before := hospital_goblin.hp
			hospital_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.GREEN,
				hospital_goblin.global_position, null, green_spell))
			_check(hospital_goblin.poisoned > 0.0 and hospital_goblin._sick_mark.visible
				and is_equal_approx(clean_hp_before - hospital_goblin.hp, 4.0),
				"a green hit makes a monster sick")
		# Green softens stone, and the next hit lands harder.
		if hospital_stone_prop != null:
			var stone_hp_before := hospital_stone_prop.hp
			hospital_stone_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.GREEN,
				hospital_stone_prop.global_position, null, null))
			var first_stone_drop := stone_hp_before - hospital_stone_prop.hp
			var stone_mid := hospital_stone_prop.hp
			hospital_stone_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.GREEN,
				hospital_stone_prop.global_position, null, null))
			var second_stone_drop := stone_mid - hospital_stone_prop.hp
			_check(hospital_stone_prop.softened, "green softens stone")
			_check(second_stone_drop > first_stone_drop * 2.0,
				"softened stone breaks faster (%.1f then %.1f)" % [first_stone_drop, second_stone_drop])
		# The north ward is the arena of the third boss, the Stone Doctor.
		_check(not hospital._boss_spawned and not hospital.boss_alive(),
			"the Stone Doctor waits until she steps into the north ward")
		_check(hospital.clean_pads.size() == 3 and hospital.arena_jars.size() == Hospital.ARENA_JARS
				and hospital.arena_statues.size() == Hospital.ARENA_STATUES,
				"the north ward holds clean-air pads, ceramic jars and garden statues")
		_check(hospital.arena_miasmas.size() == Hospital.ARENA_MIASMAS
				and hospital.arena_miasmas.size() > 0 and hospital.arena_miasmas[0].is_in_group("miasma"),
				"sick air hangs in the north ward (%d clouds)" % hospital.arena_miasmas.size())
		player.global_position = Vector3(8.0, 0.25, -20.0)
		player.velocity = Vector3.ZERO
		await _frames(5)
		_check(hospital._boss_spawned and hospital.boss != null and is_instance_valid(hospital.boss),
			"stepping into the north ward wakes the Stone Doctor")
		var doctor: StoneDoctor = hospital.boss
		if doctor != null:
			_check(doctor.max_hp > Goblin.LEADER_HP,
				"the Stone Doctor is tougher than a paper-crown leader (%.0f hp)" % doctor.max_hp)
			_check(doctor.is_in_group("boss") and doctor.display_name == "Stone Doctor"
					and not doctor.is_in_group("goblin"),
				"the Stone Doctor is a boss with a name for the HUD, and not a goblin")
			_check(doctor.clean_pads.size() == 3 and doctor.statues_standing() == Hospital.ARENA_STATUES,
				"the Stone Doctor is given the clean-air pads and the garden statues")
			doctor.set_physics_process(false)
			# Henchmen: a group comes out with him, and fresh groups come while he lives.
			var doc_gang_start := doctor.henchmen_left()
			_check(doc_gang_start == BossHenchmen.GROUP_SIZE,
				"the Stone Doctor wakes with a group of goblin henchmen (%d)" % doc_gang_start)
			var doc_gang_ok := true
			for doc_gang_hench in doctor._henchmen.members():
				if not doctor.in_arena(doc_gang_hench.global_position) \
						or not doc_gang_hench.is_in_group("boss_henchman"):
					doc_gang_ok = false
			_check(doc_gang_ok, "the Stone Doctor's henchmen stand in the arena as boss henchmen")
			var doc_first_hench: Goblin = doctor._henchmen.members()[0]
			doc_first_hench.queue_free()
			await _frames(1)
			_check(doctor.henchmen_left() == BossHenchmen.GROUP_SIZE - 1,
				"a fallen henchman leaves the rest of his group standing")
			doctor._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(doctor.henchmen_left() > BossHenchmen.GROUP_SIZE - 1
					and doctor.henchmen_left() <= BossHenchmen.MAX_ALIVE,
				"the Stone Doctor calls in more henchmen when the interval passes (%d)" % doctor.henchmen_left())
			doctor._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			doctor._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(doctor.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"henchmen stop coming at the cap (%d)" % doctor.henchmen_left())
			doctor._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(doctor.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"no more henchmen come while the cap is full")
			for doc_gang_hench in doctor._henchmen.members():
				if doc_gang_hench != null and is_instance_valid(doc_gang_hench):
					doc_gang_hench.queue_free()
			await _frames(1)
			_check(doctor.henchmen_left() == 0, "the ward clears when its henchmen fall")
			doctor._update_statuses(BossHenchmen.GROUP_INTERVAL - 1.0)
			_check(doctor.henchmen_left() == 0,
				"the fallen group waits for the next interval to come back")
			doctor._update_statuses(1.5)
			_check(doctor.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"a fresh group of henchmen comes back after the interval (%d)" % doctor.henchmen_left())
			for doc_gang_hench in doctor._henchmen.members():
				if doc_gang_hench != null and is_instance_valid(doc_gang_hench):
					doc_gang_hench.queue_free()
			await _frames(1)
			# Hard stone armour turns most hits away. Green softens it with one hit, and
			# then every hit lands harder; Green hits land hardest.
			doctor.hp = doctor.max_hp
			doctor.armour_softened = false
			doctor.poisoned = 0.0
			doctor.wet = 0.0
			doctor.frozen = 0.0
			doctor.burning = 0.0
			doctor.stunned = 0.0
			var doc_hard := {}
			for doc_el in [SpellSpec.Glitter.SILVER, SpellSpec.Glitter.BLUE,
					SpellSpec.Glitter.RED, SpellSpec.Glitter.YELLOW]:
				var doc_before: float = doctor.hp
				doctor.take_hit(DamageInfo.make(10.0, doc_el, doctor.global_position, null, null))
				doc_hard[doc_el] = doc_before - doctor.hp
			_check(is_equal_approx(float(doc_hard[SpellSpec.Glitter.SILVER]), 4.0)
					and is_equal_approx(float(doc_hard[SpellSpec.Glitter.BLUE]), 4.0)
					and is_equal_approx(float(doc_hard[SpellSpec.Glitter.RED]), 4.0)
					and is_equal_approx(float(doc_hard[SpellSpec.Glitter.YELLOW]), 4.0)
					and not doctor.armour_softened,
				"hard stone armour turns away most of a hit from other colours")
			var doc_hard_green_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.GREEN,
				doctor.global_position, null, null))
			var doc_hard_green_drop := doc_hard_green_before - doctor.hp
			_check(doctor.armour_softened and is_equal_approx(doc_hard_green_drop, 7.5),
				"green softens the Stone Doctor's stone armour (%.1f)" % doc_hard_green_drop)
			var doc_soft_blue_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.BLUE,
				doctor.global_position, null, null))
			var doc_soft_blue_drop := doc_soft_blue_before - doctor.hp
			var doc_soft_green_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.GREEN,
				doctor.global_position, null, null))
			var doc_soft_green_drop := doc_soft_green_before - doctor.hp
			_check(is_equal_approx(doc_soft_blue_drop, 10.0)
					and is_equal_approx(doc_soft_green_drop, 12.5)
					and doc_soft_green_drop > doc_hard_green_drop,
				"softened stone armour breaks faster (%.1f then %.1f Green)" % [doc_hard_green_drop, doc_soft_green_drop])
			# A Green spell makes him sick. A sick boss takes no extra damage; he slows down instead.
			doctor.hp = doctor.max_hp
			doctor.armour_softened = false
			doctor.poisoned = 0.0
			doctor.wet = 0.0
			doctor.frozen = 0.0
			doctor.burning = 0.0
			doctor.stunned = 0.0
			if doctor._sick_mark != null:
				doctor._sick_mark.visible = false
			var doc_spell := SpellData.new()
			doc_spell.element = SpellSpec.Glitter.GREEN
			var doc_spell_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.GREEN,
				doctor.global_position, null, doc_spell))
			var doc_spell_drop := doc_spell_before - doctor.hp
			_check(doctor.poisoned > 0.0 and doctor._sick_mark.visible
					and is_equal_approx(doc_spell_drop, 7.5) and doctor.armour_softened,
				"a green hit makes the Stone Doctor sick (%.1f)" % doc_spell_drop)
			var doc_sick_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.BLUE,
				doctor.global_position, null, null))
			var doc_sick_drop := doc_sick_before - doctor.hp
			_check(is_equal_approx(doc_sick_drop, 10.0) and is_equal_approx(doctor.status_pace(), ReactionTable.SICK_SCALE),
				"a sick Stone Doctor takes no extra damage and runs slower (%.1f, %.2f)" % [doc_sick_drop, doctor.status_pace()])
			# He rolls the stone mortar across the floor. It hurts her if it touches her.
			doctor.global_position = Vector3(0.0, 0.1, -23.8)
			doctor.velocity = Vector3.ZERO
			doctor.hp = doctor.max_hp
			doctor.armour_softened = true
			doctor.poisoned = 0.0
			doctor._sick_mark.visible = false
			# Clear every drop she could reach at the roll spot before she stands there:
			# a heart pulled in at the same moment as the mortar would heal the hit back.
			var doc_roll_spot := Vector3(0.0, 0.25, -21.0)
			for doc_group in ["heart_sticker", "heart_container", "glitter_drop"]:
				for doc_pickup in get_tree().get_nodes_in_group(doc_group):
					if (doc_pickup as Node3D).global_position.distance_to(doc_roll_spot) < Pickup.MAGNET_RADIUS + 1.0:
						doc_pickup.queue_free()
			for doc_pickup in _component_drops():
				if doc_pickup.global_position.distance_to(doc_roll_spot) < Pickup.MAGNET_RADIUS + 1.0:
					doc_pickup.queue_free()
			await _frames(2)
			player.global_position = doc_roll_spot
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var doc_roll_before: float = GameState.hp
			doctor._roll_mortar()
			var doc_roll_count := 0
			for doc_roll_node in get_tree().get_nodes_in_group("mortar_roll"):
				if hospital.is_ancestor_of(doc_roll_node):
					doc_roll_count += 1
			_check(doc_roll_count == 1, "the Stone Doctor rolls one stone mortar across the floor (%d)" % doc_roll_count)
			for doc_try in 600:
				await _frames(1)
				if GameState.hp < doc_roll_before:
					break
			_check(GameState.hp < doc_roll_before,
				"the rolling mortar hurts her (%.0f to %.0f hp)" % [doc_roll_before, GameState.hp])
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			# He throws glass pill bottles: a fan of three on an arc toward her.
			doctor._throw_bottles()
			var doc_bottle_count := 0
			for doc_child in hospital.get_children():
				if doc_child is GlassBottle and not doc_child.is_queued_for_deletion():
					doc_bottle_count += 1
			_check(doc_bottle_count == 3,
				"the Stone Doctor throws glass pill bottles (%d)" % doc_bottle_count)
			for doc_child in hospital.get_children():
				if doc_child is GlassBottle:
					doc_child.queue_free()
			# In clean air beside a whole ceramic jar he heals and stops being sick.
			var doc_pad_pos: Vector3 = hospital.clean_pads[0]
			doctor.global_position = doc_pad_pos
			doctor.velocity = Vector3.ZERO
			doctor.hp = doctor.max_hp * 0.6
			doctor.poisoned = 5.0
			doctor._sick_mark.visible = true
			doctor._heal_pad = -1
			doctor._heal_fx = 0.0
			doctor._attack_wait = 5.0
			doctor._heading_hide = false
			doctor._hiding = false
			doctor._hidden_phase = false
			var doc_heal_before: float = doctor.hp
			doctor._think(1.0)
			_check(doctor.is_healing() and doctor.hp > doc_heal_before and doctor.poisoned <= 0.0
					and not doctor._sick_mark.visible,
				"in clean air the Stone Doctor heals and clears his sickness (%.1f hp)" % doctor.hp)
			# Breaking the ceramic jar spills sick air over the pad: he can no longer
			# heal there, and the sick air reaches him again.
			var doc_jar: Destructible = hospital.arena_jars[0]
			_check(doc_jar != null and is_instance_valid(doc_jar)
					and doc_jar.material == SpellSpec.PropMaterial.CERAMIC and not doc_jar.broken,
				"a sealed ceramic jar stands beside the clean-air pad")
			if doc_jar != null:
				doc_jar.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.GREEN,
					doc_jar.global_position, null, null))
				_check(doc_jar.broken, "the sealed ceramic jar breaks and spills sick air")
				_check(not hospital.clean_pads.has(doc_pad_pos) and doctor.clean_pads.size() == 2
						and not doctor.is_healing(),
					"a broken jar makes its clean-air pad dirty")
				for doc_t in 90:
					await _frames(1)
					if doctor.poisoned > 0.0:
						break
				_check(doctor.poisoned > 0.0,
					"the broken jar lets sick air reach the Stone Doctor again (%.1f s sick)" % doctor.poisoned)
			# Below half hearts he hides behind the garden statues at the north wall.
			doctor.global_position = Vector3(0.0, 0.1, -23.8)
			doctor.velocity = Vector3.ZERO
			doctor.hp = doctor.max_hp * 0.45
			doctor.poisoned = 0.0
			doctor._sick_mark.visible = false
			doctor._hidden_phase = false
			doctor._heading_hide = false
			doctor._hiding = false
			doctor._hide_wp = 0
			doctor._heal_pad = -1
			doctor._attack_wait = 5.0
			doctor._roll_wait = 5.0
			doctor._bottle_wait = 5.0
			_check(doctor.statues_standing() == Hospital.ARENA_STATUES,
				"three garden statues stand in front of the hiding place (%d)" % doctor.statues_standing())
			doctor._think(0.1)
			_check(doctor._heading_hide and doctor._hidden_phase and not doctor.is_shielded(),
				"below half hearts the Stone Doctor runs to hide behind the garden statues")
			doctor.global_position = StoneDoctor.HIDE_SPOT
			doctor.velocity = Vector3.ZERO
			doctor._hide_wp = 2
			doctor._think(0.1)
			_check(doctor.is_hiding() and doctor.is_shielded(),
				"behind the garden statues the Stone Doctor is shielded")
			var doc_shield_before: float = doctor.hp
			doctor.take_hit(DamageInfo.make(50.0, SpellSpec.Glitter.GREEN,
				doctor.global_position, null, null))
			_check(is_equal_approx(doctor.hp, doc_shield_before) and doctor.is_shielded(),
				"the garden statues block her hits until they are broken")
			var doc_statue: Destructible = null
			for doc_statue_node in hospital.arena_statues:
				if doc_statue_node != null and is_instance_valid(doc_statue_node) \
						and not doc_statue_node.broken:
					doc_statue = doc_statue_node
					break
			_check(doc_statue != null and doc_statue.material == SpellSpec.PropMaterial.STONE,
				"garden statues block his hiding place")
			if doc_statue != null:
				doc_statue.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.GREEN,
					doc_statue.global_position, null, null))
				_check(doc_statue.softened and not doc_statue.broken,
					"green softens a garden statue")
				for doc_statue_node in hospital.arena_statues:
					if doc_statue_node != null and is_instance_valid(doc_statue_node) \
							and not doc_statue_node.broken:
						doc_statue_node.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.GREEN,
							doc_statue_node.global_position, null, null))
				_check(doctor.statues_standing() == 0, "softened garden statues break")
				doctor._think(0.1)
				_check(not doctor.is_shielded() and not doctor.is_hiding(),
					"breaking the garden statues brings the Stone Doctor out of hiding")
				var doc_open_before: float = doctor.hp
				doctor.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.BLUE,
					doctor.global_position, null, null))
				_check(doctor.hp < doc_open_before,
					"once the statues are broken, hits reach the Stone Doctor again")
			# Beating him ends the fight and pays a heart container and Green jars.
			player.global_position = Vector3(-8.0, 0.25, -19.5)
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			doctor.global_position = Vector3(0.0, 0.1, -23.8)
			var doc_hearts_before := 0
			for doc_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if hospital.is_ancestor_of(doc_heart_node):
					doc_hearts_before += 1
			doctor._henchmen.spawn_group(doctor)
			_check(doctor.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"fresh henchmen guard the Stone Doctor at the end")
			var doc_gang_helper: BossHenchmen = doctor._henchmen
			doctor.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.BLUE,
				doctor.global_position, null, null))
			await _frames(4)
			_check(hospital._boss_defeated and not hospital.boss_alive(),
				"vanquishing the Stone Doctor ends the boss fight")
			var doc_gang_left := 0
			for doc_hench_node in get_tree().get_nodes_in_group("boss_henchman"):
				if hospital.is_ancestor_of(doc_hench_node) and not doc_hench_node.is_queued_for_deletion():
					doc_gang_left += 1
			_check(doc_gang_helper.live_count() == 0 and doc_gang_left == 0,
				"when the Stone Doctor falls, his henchmen leave the fight")
			var doc_hearts_after := 0
			for doc_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if hospital.is_ancestor_of(doc_heart_node):
					doc_hearts_after += 1
			_check(doc_hearts_after == doc_hearts_before + 1,
				"the beaten Stone Doctor leaves a heart container in the ward")
			var doc_green_jars := 0
			for doc_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
				var doc_boss_jar := doc_jar_node as GlitterCache
				if doc_boss_jar != null and hospital.is_ancestor_of(doc_boss_jar) \
						and doc_boss_jar.colour == SpellSpec.Glitter.GREEN \
						and doc_boss_jar.global_position.distance_to(Vector3(0.0, 0.12, -23.8)) < 4.0:
					doc_green_jars += 1
			_check(doc_green_jars >= 2,
				"the beaten Stone Doctor leaves green glitter jars in the ward (%d)" % doc_green_jars)
		player.global_position = doc_home
		player.velocity = Vector3.ZERO
		GameState.invuln_timer = 0.0
		GameState.hp = GameState.max_hp()
		# The way back out leads to suburbia.
		hospital._go_suburbia()
		await _frames(4)
		_check(scene.room == "suburbia" and scene.room_node is Suburbia,
			"the hospital doors lead back out to suburbia")

	# Red opens the school: a small school that teaches Red with wood and paper.
	var hub_red := scene.room_node as Suburbia
	GameState.open_exit = "school"
	if hub_red != null:
		hub_red._refresh_exits()
		var school_door := hub_red.locked_exits.get("school") as Interact
		var hub_after_red := hub_red.locked_exits.get("hospital") as Interact
		_check(school_door != null and not school_door.prompt_text().contains("locked")
			and school_door.prompt_text().contains("school"),
			"the school exit opens when red is chosen")
		_check(hub_after_red != null and hub_after_red.prompt_text().contains("locked"),
			"the hospital exit locks again when red is chosen")
		if school_door != null:
			school_door.interact(player)
		else:
			hub_red._on_locked_exit("school")
		await _frames(4)
	_check(scene.room == "school" and scene.room_node is School,
		"the open school exit leads into the school level")
	var school := scene.room_node as School
	if school != null:
		await _frames(12)
		var school_home: Vector3 = player.global_position
		_check(School.SIZE.x >= 60.0 and School.SIZE.y >= 60.0,
			"the school is at least 60 x 60 m (%s)" % School.SIZE)
		_check(school.goblins_left() == School.GOBLIN_COUNT,
			"the school holds a few goblins (%d)" % school.goblins_left())
		var school_wood := 0
		var school_paper := 0
		var school_ceramic := 0
		var school_glass := 0
		var school_metal := 0
		var school_flammable: Array[Destructible] = []
		for school_prop in get_tree().get_nodes_in_group("breakable"):
			if not school.is_ancestor_of(school_prop) or not (school_prop is Destructible):
				continue
			var school_dest := school_prop as Destructible
			match school_dest.material:
				SpellSpec.PropMaterial.WOOD:
					school_wood += 1
					school_flammable.append(school_dest)
				SpellSpec.PropMaterial.PAPER:
					school_paper += 1
					school_flammable.append(school_dest)
				SpellSpec.PropMaterial.CERAMIC:
					school_ceramic += 1
				SpellSpec.PropMaterial.GLASS:
					school_glass += 1
				SpellSpec.PropMaterial.METAL:
					school_metal += 1
		_check(school_wood >= School.WOOD_PROPS, "wooden desks, chairs and crates fill the school (%d)" % school_wood)
		_check(school_paper >= School.PAPER_PROPS, "paper books, sheets and posters fill the school (%d)" % school_paper)
		_check(school_ceramic >= School.CERAMIC_PROPS, "ceramic pots stand in the school (%d)" % school_ceramic)
		_check(school_glass >= School.GLASS_PROPS, "glass jars stand in the school (%d)" % school_glass)
		_check(school_metal >= School.METAL_PROPS, "metal cabinets and a bin stand in the school (%d)" % school_metal)
		_check(school.extra_props.size() >= School.SCATTER_MIN
			and school.extra_props.size() <= School.SCATTER_MAX,
			"the school back rooms get random extra props (%d)" % school.extra_props.size())
		var school_red_jars := 0
		for school_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
			var school_jar := school_jar_node as GlitterCache
			if school_jar != null and school.is_ancestor_of(school_jar) \
					and school_jar.colour == SpellSpec.Glitter.RED:
				school_red_jars += 1
		_check(school_red_jars >= 1, "red glitter jars stand in the school (%d)" % school_red_jars)
		_check_level_loot(school, "the school")
		# Pick a wood prop with a flammable neighbour within the fire spread radius.
		var school_wood_prop: Destructible = null
		var school_neighbour: Destructible = null
		for school_w in school_flammable:
			if school_w.material != SpellSpec.PropMaterial.WOOD:
				continue
			for school_n in school_flammable:
				if school_n != school_w and school_n.global_position.distance_to(school_w.global_position) < 2.8:
					school_wood_prop = school_w
					school_neighbour = school_n
					break
			if school_wood_prop != null:
				break
		_check(school_wood_prop != null and school_neighbour != null,
			"wooden desks and paper things stand close enough for fire to spread")
		if school_wood_prop != null:
			var red_wood_before := school_wood_prop.hp
			school_wood_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.RED,
				school_wood_prop.global_position, null, null))
			var red_wood_drop := red_wood_before - school_wood_prop.hp
			_check(school_wood_prop.burning and is_equal_approx(red_wood_drop, 10.8),
				"red sets wood on fire (%.1f damage)" % red_wood_drop)
			await _frames(40)
			_check(school_neighbour != null and school_neighbour.burning,
				"fire spreads to a nearby flammable prop")
		# Red breaks paper in one hit.
		var school_paper_prop: Destructible = null
		for school_p in school_flammable:
			if school_p.material == SpellSpec.PropMaterial.PAPER and not school_p.burning \
					and not school_p.broken \
					and (school_wood_prop == null
						or school_p.global_position.distance_to(school_wood_prop.global_position) > 4.5):
				school_paper_prop = school_p
				break
		if school_paper_prop != null:
			school_paper_prop.take_hit(DamageInfo.make(1.0, SpellSpec.Glitter.RED,
				school_paper_prop.global_position, null, null))
			_check(school_paper_prop.broken, "red breaks paper in one hit")
		# Metal does not burn, and barely feels Red.
		var school_metal_prop: Destructible = null
		for school_m in get_tree().get_nodes_in_group("breakable"):
			if school.is_ancestor_of(school_m) and school_m is Destructible \
					and (school_m as Destructible).material == SpellSpec.PropMaterial.METAL \
					and not (school_m as Destructible).broken:
				school_metal_prop = school_m as Destructible
				break
		if school_metal_prop != null:
			var metal_red_before := school_metal_prop.hp
			school_metal_prop.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.RED,
				school_metal_prop.global_position, null, null))
			var metal_red_drop := metal_red_before - school_metal_prop.hp
			_check(not school_metal_prop.burning and is_equal_approx(metal_red_drop, 1.2),
				"metal does not burn and barely feels Red (%.1f damage)" % metal_red_drop)
		# Red sets a goblin burning, and the burn keeps hurting it.
		var school_goblin: Goblin = null
		if not school._goblins.is_empty():
			school_goblin = school._goblins[0]
		if school_goblin != null:
			# Blue overalls take normal red damage, so the check reads only the burn.
			school_goblin.affinity = SpellSpec.Glitter.BLUE
			var red_spell := SpellData.new()
			red_spell.element = SpellSpec.Glitter.RED
			var goblin_before_fire := school_goblin.hp
			school_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.RED,
				school_goblin.global_position, null, red_spell))
			_check(school_goblin.burning > 0.0
				and is_equal_approx(goblin_before_fire - school_goblin.hp, 4.0),
				"red sets a goblin burning (burning %.1f s)" % school_goblin.burning)
			var goblin_afire_hp := school_goblin.hp
			await _frames(30)
			_check(school_goblin.hp < goblin_afire_hp,
				"a burning goblin keeps taking damage (%.1f -> %.1f)" % [goblin_afire_hp, school_goblin.hp])
		# The north hall is the arena of the fourth boss, the Paper Headmaster.
		_check(not school._boss_spawned and not school.boss_alive(),
			"the Paper Headmaster waits until she steps into the north hall")
		_check(school.stage_covers.size() == School.ARENA_COVER_GROUPS
				and school.stage_trails.size() == School.ARENA_TRAILS
				and school.arena_blockers.size() == School.ARENA_BLOCKERS,
			"the north hall holds three stage covers, three trails and ten blockers")
		var head_blockers_ok := true
		for head_blocker in school.arena_blockers:
			if head_blocker == null or not is_instance_valid(head_blocker):
				head_blockers_ok = false
				continue
			if head_blocker.material != SpellSpec.PropMaterial.METAL \
					and head_blocker.material != SpellSpec.PropMaterial.GLASS \
					and head_blocker.material != SpellSpec.PropMaterial.STONE:
				head_blockers_ok = false
		_check(head_blockers_ok, "the arena blockers are metal, glass and stone")
		var head_paper_trail: Array = school.stage_trails[0]
		var head_wood_trail: Array = school.stage_trails[1]
		var head_throne_trail: Array = school.stage_trails[2]
		_check(head_paper_trail.size() >= 3
				and (head_paper_trail[0] as Destructible).material == SpellSpec.PropMaterial.WOOD
				and (head_paper_trail[1] as Destructible).material == SpellSpec.PropMaterial.PAPER
				and (head_wood_trail[0] as Destructible).material == SpellSpec.PropMaterial.WOOD
				and (head_wood_trail[1] as Destructible).material == SpellSpec.PropMaterial.PAPER
				and (head_throne_trail[0] as Destructible).material == SpellSpec.PropMaterial.WOOD,
			"each stage has a paper trail led by a wooden crate")
		player.global_position = Vector3(0.0, 0.25, -21.5)
		player.velocity = Vector3.ZERO
		await _frames(5)
		_check(school._boss_spawned and school.boss != null and is_instance_valid(school.boss),
			"stepping into the north hall wakes the Paper Headmaster")
		var headmaster: PaperHeadmaster = school.boss
		if headmaster != null:
			_check(headmaster.max_hp >= 900.0 and is_equal_approx(headmaster.max_hp, PaperHeadmaster.BOSS_HP),
				"the Paper Headmaster has three heavy layers of hearts (%.0f hp)" % headmaster.max_hp)
			_check(headmaster.is_in_group("boss") and headmaster.display_name == "Paper Headmaster"
					and not headmaster.is_in_group("goblin"),
				"the Paper Headmaster is a boss with a name for the HUD, and not a goblin")
			_check(headmaster.layer_name() == "paper" and headmaster.covers_standing() == 3
					and headmaster.is_hiding() and headmaster.is_shielded(),
				"the Paper Headmaster starts hidden behind stacks of books (%d standing)" % headmaster.covers_standing())
			_check(headmaster._paper_parts.size() > 0 and headmaster._paper_parts[0].visible
					and headmaster._wood_parts.size() > 0 and not headmaster._wood_parts[0].visible
					and headmaster._throne_parts.size() > 0 and not headmaster._throne_parts[0].visible,
				"her first layer of books and posters is the one on show")
			headmaster.set_physics_process(false)
			# Henchmen: a group comes out with her, and fresh groups come while she lives.
			var head_gang_start := headmaster.henchmen_left()
			_check(head_gang_start == BossHenchmen.GROUP_SIZE,
				"the Paper Headmaster wakes with a group of goblin henchmen (%d)" % head_gang_start)
			var head_gang_ok := true
			for head_gang_hench in headmaster._henchmen.members():
				if not headmaster.in_arena(head_gang_hench.global_position) \
						or not head_gang_hench.is_in_group("boss_henchman"):
					head_gang_ok = false
			_check(head_gang_ok, "the Paper Headmaster's henchmen stand in the arena as boss henchmen")
			var head_first_hench: Goblin = headmaster._henchmen.members()[0]
			head_first_hench.queue_free()
			await _frames(1)
			_check(headmaster.henchmen_left() == BossHenchmen.GROUP_SIZE - 1,
				"a fallen henchman leaves the rest of his group standing")
			headmaster._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(headmaster.henchmen_left() > BossHenchmen.GROUP_SIZE - 1
					and headmaster.henchmen_left() <= BossHenchmen.MAX_ALIVE,
				"the Paper Headmaster calls in more henchmen when the interval passes (%d)" % headmaster.henchmen_left())
			headmaster._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			headmaster._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(headmaster.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"henchmen stop coming at the cap (%d)" % headmaster.henchmen_left())
			headmaster._update_statuses(BossHenchmen.GROUP_INTERVAL + 0.1)
			_check(headmaster.henchmen_left() == BossHenchmen.MAX_ALIVE,
				"no more henchmen come while the cap is full")
			for head_gang_hench in headmaster._henchmen.members():
				if head_gang_hench != null and is_instance_valid(head_gang_hench):
					head_gang_hench.queue_free()
			await _frames(1)
			_check(headmaster.henchmen_left() == 0, "the north hall clears when its henchmen fall")
			headmaster._update_statuses(BossHenchmen.GROUP_INTERVAL - 1.0)
			_check(headmaster.henchmen_left() == 0,
				"the fallen group waits for the next interval to come back")
			headmaster._update_statuses(1.5)
			_check(headmaster.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"a fresh group of henchmen comes back after the interval (%d)" % headmaster.henchmen_left())
			for head_gang_hench in headmaster._henchmen.members():
				if head_gang_hench != null and is_instance_valid(head_gang_hench):
					head_gang_hench.queue_free()
			await _frames(1)
			# Her cover stacks block direct hits while they stand.
			var head_shield_before: float = headmaster.hp
			headmaster.take_hit(DamageInfo.make(50.0, SpellSpec.Glitter.SILVER,
				headmaster.global_position, null, null))
			_check(is_equal_approx(headmaster.hp, head_shield_before) and headmaster.is_shielded(),
				"stacks of books block her hits until they burn or break")
			# She throws paper planes and rolls a globe across the floor.
			headmaster._throw_planes()
			var head_planes := 0
			for head_child in school.get_children():
				if head_child is PaperPlane and not head_child.is_queued_for_deletion():
					head_planes += 1
			_check(head_planes == 3, "the Paper Headmaster throws paper planes (%d)" % head_planes)
			for head_child in school.get_children():
				if head_child is PaperPlane:
					head_child.queue_free()
			await _alive()
			# Clear every drop she could reach at the roll spot before she stands there:
			# a heart pulled in at the same moment as the globe would heal the hit back.
			var head_globe_spot := Vector3(-15.0, 0.25, -22.0)
			for head_group in ["heart_sticker", "heart_container", "glitter_drop"]:
				for head_pickup in get_tree().get_nodes_in_group(head_group):
					if (head_pickup as Node3D).global_position.distance_to(head_globe_spot) < Pickup.MAGNET_RADIUS + 1.0:
						head_pickup.queue_free()
			for head_pickup in _component_drops():
				if head_pickup.global_position.distance_to(head_globe_spot) < Pickup.MAGNET_RADIUS + 1.0:
					head_pickup.queue_free()
			await _frames(2)
			player.global_position = head_globe_spot
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var head_globe_hp_before: float = GameState.hp
			headmaster._roll_globe()
			var head_globe_count := 0
			var head_globe_roll: Node3D = null
			for head_globe_node in get_tree().get_nodes_in_group("globe_roll"):
				if school.is_ancestor_of(head_globe_node):
					head_globe_count += 1
					head_globe_roll = head_globe_node
			_check(head_globe_count == 1, "the Paper Headmaster rolls a globe across the floor (%d)" % head_globe_count)
			# A hit stop from a burning prop breaking elsewhere slow the globe, so give the
			# roll plenty of frames to reach her.
			var head_globe_seen := ""
			for head_try in 600:
				await _frames(1)
				if is_instance_valid(head_globe_roll):
					head_globe_seen = "frame %d globe %s bounces %d life %.2f dir %s" % [head_try, str(head_globe_roll.global_position), head_globe_roll.bounces, head_globe_roll.life, str(head_globe_roll.direction)]
				if GameState.hp < head_globe_hp_before:
					break
			_check(GameState.hp < head_globe_hp_before,
				"the rolling globe hurts her (%.0f to %.0f hp, running %s, invuln %.1f, player %s, %s)" % [head_globe_hp_before, GameState.hp, str(GameState.running), GameState.invuln_timer, str(player.global_position), head_globe_seen])
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			# Blockers never burn, and one between a fire and the boss breaks the line.
			var head_metal_blocker: Destructible = null
			for head_blocker in school.arena_blockers:
				if head_blocker != null and head_blocker.material == SpellSpec.PropMaterial.METAL:
					head_metal_blocker = head_blocker
					break
			_check(head_metal_blocker != null, "metal cabinets stand between the stations")
			if head_metal_blocker != null:
				head_metal_blocker.ignite(0)
				_check(not head_metal_blocker.burning, "metal cabinets never burn")
			for head_blocker in school.arena_blockers:
				if head_blocker != null and head_blocker.material == SpellSpec.PropMaterial.GLASS:
					head_blocker.ignite(0)
					_check(not head_blocker.burning, "glass never burns")
					break
			for head_blocker in school.arena_blockers:
				if head_blocker != null and head_blocker.material == SpellSpec.PropMaterial.STONE:
					head_blocker.ignite(0)
					_check(not head_blocker.burning, "stone never burns")
					break
			headmaster.global_position = Vector3(-7.4, 0.1, -26.6)
			headmaster.velocity = Vector3.ZERO
			headmaster.burning = 0.0
			headmaster._running = false
			headmaster._hiding = false
			headmaster._transitioning = false
			headmaster._returning = false
			headmaster._path.clear()
			var head_block_prop := Destructible.make(school, Vector3(-7.4, 0.35, -29.0),
				SpellSpec.PropMaterial.WOOD, Vector3(0.5, 0.7, 0.5), Color(0.6, 0.46, 0.32))
			head_block_prop.ignite(0)
			headmaster._fire_seen.clear()
			headmaster._feed_from_fire()
			_check(headmaster.burning <= 0.0 and not headmaster.is_running(),
				"a metal cabinet between a fire and the boss breaks the line of fire")
			head_block_prop.queue_free()
			await _frames(1)
			# Light the west paper trail with Red: the fire spreads along the trail to
			# the books and from them to her armour. A burning boss runs and keeps hurting.
			headmaster.global_position = Vector3(-15.0, 0.1, -27.0)
			headmaster.velocity = Vector3.ZERO
			headmaster.burning = 0.0
			headmaster._running = false
			headmaster._hiding = true
			headmaster._transitioning = false
			headmaster._returning = false
			headmaster._fire_seen.clear()
			headmaster._path.clear()
			headmaster.hp = headmaster.max_hp
			player.global_position = Vector3(0.0, 0.25, -21.5)
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 30.0
			var head_trail_head: Destructible = head_paper_trail[0]
			var head_trail_sheet: Destructible = head_paper_trail[1]
			head_trail_head.take_hit(DamageInfo.make(12.0, SpellSpec.Glitter.RED,
				head_trail_head.global_position, null, null))
			_check(head_trail_head.burning, "red sets the wooden head of the paper trail burning")
			headmaster.set_physics_process(true)
			for head_try in 240:
				await _frames(1)
				if headmaster.burning > 0.0:
					break
			_check(head_trail_sheet.broken and headmaster.burning > 0.0 and headmaster.is_running()
					and not headmaster.is_shielded(),
				"fire spreads along the paper trail to her armour; she runs burning")
			var head_fire_hp: float = headmaster.hp
			var head_fire_pos: Vector3 = headmaster.global_position
			await _frames(36)
			_check(headmaster.hp < head_fire_hp,
				"a burning Paper Headmaster keeps taking damage (%.1f -> %.1f)" % [head_fire_hp, headmaster.hp])
			_check(headmaster.global_position.distance_to(head_fire_pos) > 0.4,
				"the burning boss runs while she takes damage (%.1f m)" % headmaster.global_position.distance_to(head_fire_pos))
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			headmaster.set_physics_process(false)
			# Stage 1: her paper layer burns off and she moves to the wooden desks.
			headmaster.burning = 0.0
			headmaster._running = false
			headmaster.velocity = Vector3.ZERO
			headmaster.hp = headmaster.max_hp * 0.6
			_check(headmaster._check_layer(), "burning off the first layer starts the next stage")
			_check(headmaster.layer_name() == "wood" and headmaster.covers_standing() == 3
					and not headmaster._paper_parts[0].visible and headmaster._wood_parts[0].visible
					and not headmaster._throne_parts[0].visible,
				"her paper layer is gone and her wooden desk layer is on")
			headmaster.global_position = Vector3(15.0, 0.1, -27.0)
			headmaster.velocity = Vector3.ZERO
			headmaster._path.clear()
			headmaster._think(0.1)
			_check(headmaster.is_hiding() and headmaster.is_shielded() and headmaster.covers_standing() == 3,
				"at the east station three stacks of wooden desks hide her again")
			# The wooden cover catches fire and feeds her armour.
			var head_wood_cover: Destructible = school.stage_covers[1][1]
			head_wood_cover.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.RED,
				head_wood_cover.global_position, null, null))
			_check(head_wood_cover.burning, "the wooden desks catch fire from Red")
			headmaster._fire_seen.clear()
			headmaster._feed_from_fire()
			_check(headmaster.burning > 0.0 and headmaster.is_running() and not headmaster.is_shielded(),
				"burning desks set her wooden armour on fire")
			# Stage 2: her wooden layer burns off and only the desk throne is left.
			headmaster.burning = 0.0
			headmaster._running = false
			headmaster.velocity = Vector3.ZERO
			headmaster.hp = headmaster.max_hp * 0.3
			_check(headmaster._check_layer(), "burning off the second layer starts the throne stage")
			_check(headmaster.layer_name() == "throne" and headmaster.covers_standing() == 1
					and not headmaster._wood_parts[0].visible and headmaster._throne_parts[0].visible,
				"only her desk throne is left as armour")
			headmaster.global_position = Vector3(0.0, 0.1, -27.1)
			headmaster.velocity = Vector3.ZERO
			headmaster._path.clear()
			headmaster._think(0.1)
			_check(headmaster.is_hiding() and headmaster.is_shielded() and headmaster.covers_standing() == 1,
				"she hides behind her desk throne at the centre station")
			var head_throne_shield: float = headmaster.hp
			headmaster.take_hit(DamageInfo.make(50.0, SpellSpec.Glitter.SILVER,
				headmaster.global_position, null, null))
			_check(is_equal_approx(headmaster.hp, head_throne_shield), "the desk throne blocks hits while it stands")
			var head_throne_cover: Destructible = school.stage_covers[2][0]
			head_throne_cover.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.RED,
				head_throne_cover.global_position, null, null))
			_check(head_throne_cover.burning, "the desk throne catches fire from Red")
			headmaster._fire_seen.clear()
			headmaster._feed_from_fire()
			_check(headmaster.burning > 0.0 and headmaster.is_running(),
				"the burning desk throne sets her last layer on fire")
			# Beating her ends the fight and pays a heart container and Red jars.
			player.global_position = Vector3(0.0, 0.25, -21.5)
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var head_hearts_before := 0
			for head_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if school.is_ancestor_of(head_heart_node):
					head_hearts_before += 1
			headmaster._henchmen.spawn_group(headmaster)
			_check(headmaster.henchmen_left() == BossHenchmen.GROUP_SIZE,
				"fresh henchmen guard the Paper Headmaster at the end")
			var head_gang_helper: BossHenchmen = headmaster._henchmen
			headmaster.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.RED,
				headmaster.global_position, null, null))
			await _frames(4)
			_check(school._boss_defeated and not school.boss_alive(),
				"vanquishing the Paper Headmaster ends the boss fight")
			var head_gang_left := 0
			for head_hench_node in get_tree().get_nodes_in_group("boss_henchman"):
				if school.is_ancestor_of(head_hench_node) and not head_hench_node.is_queued_for_deletion():
					head_gang_left += 1
			_check(head_gang_helper.live_count() == 0 and head_gang_left == 0,
				"when the Paper Headmaster falls, her henchmen leave the fight")
			var head_hearts_after := 0
			for head_heart_node in get_tree().get_nodes_in_group("heart_container"):
				if school.is_ancestor_of(head_heart_node):
					head_hearts_after += 1
			_check(head_hearts_after == head_hearts_before + 1,
				"the beaten Paper Headmaster leaves a heart container in the north hall")
			var head_red_rewards := 0
			for head_jar_node in get_tree().get_nodes_in_group("glitter_drop"):
				var head_boss_jar := head_jar_node as GlitterCache
				if head_boss_jar != null and school.is_ancestor_of(head_boss_jar) \
						and head_boss_jar.colour == SpellSpec.Glitter.RED and head_boss_jar.amount == 10 \
						and head_boss_jar.global_position.distance_to(Vector3(-15.0, 0.12, -27.0)) < 4.0:
					head_red_rewards += 1
			_check(head_red_rewards >= 2,
				"the beaten Paper Headmaster leaves red glitter jars in the north hall (%d)" % head_red_rewards)
			player.global_position = school_home
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
		# The way back out leads to suburbia.
		school._go_suburbia()
		await _frames(4)
		_check(scene.room == "suburbia" and scene.room_node is Suburbia,
			"the school door leads back out to suburbia")

	# ---------------------------------------------------------- K: the rank screen
	print("[smoke] ending the run")
	GameState.finish_run()
	await _frames(4)
	_check(GameState.finished, "ringing the bell ends the run")
	_check(GameState.rank() in ["S", "A", "B", "C"], "the run gets a rank (%s)" % GameState.rank())

	# ---------------------------------------------------------- L2: full game mode
	print("[smoke] full game mode")
	GameState.demo_mode = false
	# Loose drops go under the current scene, which in this test is the test's own
	# root, so they outlive the game scene. Clear them with the old scene: the new
	# game's rooms sit at the same origin, and the magnet in her bedroom or the hallway
	# would pull in a sticker or jar left lying in the playground.
	var old_loot := get_node_or_null("Loot")
	if old_loot != null:
		old_loot.queue_free()
	scene.queue_free()
	await _frames(4)
	SeedRNG.reseed(20261214)
	var full_packed: PackedScene = load("res://scenes/main.tscn")
	scene = full_packed.instantiate()
	add_child(scene)
	await _frames(30)
	_check(scene.room == "bedroom" and scene.room_node is Bedroom,
		"full game mode starts in her bedroom")
	_check(scene.tutorial != null and is_instance_valid(scene.tutorial),
		"full game mode runs the opening tutorial")
	_check(scene.get_node_or_null("Opening") == null,
		"full game mode does not start with the playground guide")
	_check(GameState.max_hearts == GameState.START_HEART_CONTAINERS
		and is_equal_approx(GameState.hp, GameState.HP_PER_HEART),
		"full game mode starts with one full heart")
	_check(GameState.potions == GameState.START_POTIONS and scene.hud.potion_bottles() == 1,
		"full game mode starts with one potion bottle")
	_check(ComponentPocket.found_count() == 0 and ComponentPocket.total_copies() == 0,
		"full game mode starts with an empty sticker book")
	_check(GlitterPouch.total() == 0, "full game mode starts with an empty glitter pouch")
	# The opening chapter gives only its placed stickers: Silver glitter, salt, soup and
	# toad. No broken prop or defeated goblin there throws out a random sticker.
	_check(ComponentPocket.intro_only, "the opening chapter gives no random stickers")
	var intro_drops_before := _component_drops().size()
	var intro_drop := DestructionManager.spawn_sticker_drop(scene.player.global_position, false)
	await _frames(2)
	_check(intro_drop == null and _component_drops().size() == intro_drops_before,
		"a random sticker drop is refused during the opening chapter")

	# The opening chapter, beat by beat: Space out of her room, the cat on the shelf,
	# the first sticker, the glitter jar, the second sticker, the hallway goblins,
	# the soup in the kitchen, its three goblins, and the nine in the back yard.
	print("[smoke] the opening chapter, step by step")
	await _frames(2)
	_check(scene.hud.guide_text == "Space or Esc at the door goes out to the hallway.",
		"the opening starts by telling her that Space goes out to the hallway")
	_check(scene._prompt != null and scene._prompt.text == "go out to the hallway",
		"her bedroom door is in reach at the start")
	if scene._prompt != null:
		scene._prompt.interact(scene.player)
	await _frames(4)
	_check(scene.room == "hallway" and scene.room_node is Hallway,
		"Space at the door takes her out to the hallway")
	var hall: Hallway = scene.room_node as Hallway
	_check(hall != null and hall.silver_sticker != null and hall.glitter_jar != null
		and hall.salt_sticker != null,
		"the hallway shelf holds the two stickers and the glitter jar")
	var hall_cat: Cat = scene.cat
	for _try in 300:
		if hall_cat.state == Cat.State.ON_SHELF:
			break
		await _frames(2)
	_check(hall_cat.state == Cat.State.ON_SHELF,
		"the cat jumps up on the shelf (state %d at %.1f, %.1f, %.1f, paused %s, guide '%s')"
			% [hall_cat.state, hall_cat.global_position.x, hall_cat.global_position.y,
				hall_cat.global_position.z, str(get_tree().paused), scene.hud.guide_text])
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "Oh, no %s! You're always getting up there and knocking things off!" % Names.cat,
		"the witch scolds the cat on the shelf")
	scene.dialog.advance()
	# The Silver sticker falls, is picked up at once, and opens her book.
	for _try in 900:
		if ComponentPocket.has_glitter(SpellSpec.Glitter.SILVER):
			break
		await _frames(2)
	_check(ComponentPocket.has_glitter(SpellSpec.Glitter.SILVER),
		"the first sticker is picked up on its own when the cat knocks it down")
	_check(scene.spellbook.is_open(), "the new sticker opens her book by itself")
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "I should add this to my sticker book! It will let me use silver glitter in my spells!",
		"the witch says what the silver sticker is for")
	scene.dialog.advance()
	await _frames(2)
	# She drags the silver sticker into potion 1 herself; nothing goes in by itself.
	_check(scene.hud.guide_text == "Drag the silver glitter sticker into potion 1.",
		"the guide tells her to drag the silver sticker into potion 1")
	_check(scene.spellbook.stack_recipe(0).x == -1,
		"the silver sticker stays in the shoebox until she drags it")
	var silver_copy: SpellSticker = scene.spellbook.find_sticker(SpellSticker.Kind.GLITTER,
		SpellSpec.Glitter.SILVER)
	_check(silver_copy != null and silver_copy.get_parent() is Shoebox,
		"the silver sticker waits in the shoebox")
	# If she shuts the book first, it opens again so she can finish the drag.
	scene.spellbook.close()
	await _frames(3)
	_check(scene.spellbook.is_open(), "the book opens again when she shuts it before placing the sticker")
	if silver_copy != null and silver_copy.get_parent() is Shoebox:
		var drop_stack: RecipeStack = scene.spellbook.stacks[0]
		_check(drop_stack._can_drop_data(Vector2.ZERO, {"sticker": silver_copy}),
			"potion 1 takes the drop of the silver sticker")
		drop_stack._drop_data(Vector2.ZERO, {"sticker": silver_copy})
	await _frames(3)
	_check(scene.spellbook.stack_recipe(0).x == SpellSpec.Glitter.SILVER,
		"the silver sticker drops into potion 1 when she drags it")
	_check(scene.hud.guide_text == "Esc or Space closes the book.",
		"the guide tells her how to close the book")
	scene.spellbook.close()
	# The jar of Silver glitter comes down next.
	for _try in 900:
		if GlitterPouch.count(SpellSpec.Glitter.SILVER) > 0:
			break
		await _frames(2)
	_check(GlitterPouch.count(SpellSpec.Glitter.SILVER) == 8,
		"the glitter jar is picked up on its own (%d silver)" % GlitterPouch.count(SpellSpec.Glitter.SILVER))
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "I love glitter! It will make my spells so shiny!",
		"the witch says what glitter is for")
	scene.dialog.advance()
	# The salt sticker comes down, the book opens again, and potion 1 is made up.
	for _try in 900:
		if ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH):
			break
		await _frames(2)
	_check(ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH),
		"the second sticker is picked up on its own")
	_check(scene.spellbook.is_open(), "the second new sticker opens the book again")
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "Good! A second sticker! Now I can cast a spell! (LEFT CLICK TO CAST)",
		"the witch says she can cast now")
	scene.dialog.advance()
	await _frames(3)
	_check(scene.hud.guide_text == "Drag the salt sticker into potion 1.",
		"the guide tells her to drag the salt sticker into potion 1")
	_check(scene.spellbook.stack_recipe(0).x == SpellSpec.Glitter.SILVER
		and scene.spellbook.stack_recipe(0).y == -1,
		"the salt sticker stays in the shoebox until she drags it")
	var salt_copy: SpellSticker = scene.spellbook.find_sticker(SpellSticker.Kind.CARRIER,
		SpellSpec.Carrier.PINCH)
	_check(salt_copy != null and salt_copy.get_parent() is Shoebox,
		"the salt sticker waits in the shoebox")
	if salt_copy != null and salt_copy.get_parent() is Shoebox:
		scene.spellbook.stacks[0]._drop_data(Vector2.ZERO, {"sticker": salt_copy})
	await _frames(3)
	_check(scene.spellbook.stack_recipe(0).x == SpellSpec.Glitter.SILVER
		and scene.spellbook.stack_recipe(0).y == SpellSpec.Carrier.PINCH,
		"potion 1 holds silver glitter and salt after she drags both stickers in")
	_check(scene.hud.guide_text == "Esc or Space closes the book.",
		"the guide tells her to close the book once the spell is made")
	scene.spellbook.close()
	# Two goblins spawn in the hallway once the book is shut.
	var hall_goblins := 0
	for _try in 120:
		hall_goblins = 0
		for node in get_tree().get_nodes_in_group("goblin"):
			if hall.is_ancestor_of(node) and not node.is_queued_for_deletion():
				hall_goblins += 1
		if hall_goblins == 2:
			break
		await _frames(2)
	_check(hall_goblins == 2, "two goblins spawn in the hallway (%d)" % hall_goblins)
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "Goblins? Here? At home?",
		"the witch sees the hallway goblins")
	scene.dialog.advance()
	for node in get_tree().get_nodes_in_group("goblin"):
		if hall.is_ancestor_of(node):
			node.take_hit(DamageInfo.make(9999.0, SpellSpec.Glitter.SILVER, node.global_position, null, null))
	await _frames(6)
	_check(scene.hud.guide_text == "Go down the stairs to the kitchen.",
		"defeating the hallway goblins opens the stairs")
	hall._go_kitchen()
	await _frames(4)
	_check(scene.room == "kitchen" and scene.room_node is Kitchen,
		"the stairs lead down to the kitchen")
	var kitchen: Kitchen = scene.room_node as Kitchen
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "Alphabet soup! Yuck! Mom's idea of a good lunch. I can use that sticker, though.",
		"the witch sees the alphabet soup on the table")
	scene.dialog.advance()
	await _frames(2)
	_check(scene.hud.guide_text == "Pick up the soup sticker from the table.",
		"the guide tells her to pick up the soup sticker")
	kitchen.soup_sticker.collect_now()
	await _frames(4)
	_check(scene.spellbook.is_open(), "picking up the soup sticker opens her book")
	_check(ComponentPocket.has_carrier(SpellSpec.Carrier.ALPHABET_SOUP),
		"the soup sticker is in her book")
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "I'll just stick this one over the old one. I wonder what it will do.",
		"the witch says she will stick the soup over the salt")
	scene.dialog.advance()
	await _frames(3)
	_check(scene.hud.guide_text
		== "Drag the alphabet soup sticker into potion 1. It will replace the salt.",
		"the guide tells her to drag the soup sticker over the salt")
	_check(scene.spellbook.stack_recipe(0).y == SpellSpec.Carrier.PINCH,
		"the salt stays in potion 1 until she drags the soup over it")
	var soup_copy: SpellSticker = scene.spellbook.find_sticker(SpellSticker.Kind.CARRIER,
		SpellSpec.Carrier.ALPHABET_SOUP)
	_check(soup_copy != null and soup_copy.get_parent() is Shoebox,
		"the soup sticker waits in the shoebox")
	if soup_copy != null and soup_copy.get_parent() is Shoebox:
		scene.spellbook.stacks[0]._drop_data(Vector2.ZERO, {"sticker": soup_copy})
		await _frames(2)
		if scene.spellbook.has_replace_prompt():
			scene.spellbook.accept_replace()
	await _frames(3)
	var soup_recipe: Vector3i = scene.spellbook.stack_recipe(0)
	_check(soup_recipe.x == SpellSpec.Glitter.SILVER and soup_recipe.y == SpellSpec.Carrier.ALPHABET_SOUP,
		"the soup sticker replaces the salt in potion 1 when she drags it over")
	_check(scene.hud.guide_text == "Esc or Space closes the book.",
		"the guide tells her to close the book again")
	scene.spellbook.close()
	var kitchen_goblins: Array = []
	for _try in 120:
		kitchen_goblins.clear()
		for node in get_tree().get_nodes_in_group("goblin"):
			if kitchen.is_ancestor_of(node) and not node.is_queued_for_deletion():
				kitchen_goblins.append(node)
		if kitchen_goblins.size() == 3:
			break
		await _frames(2)
	_check(kitchen_goblins.size() == 3,
		"three goblins appear in the kitchen after the book closes (%d)" % kitchen_goblins.size())
	var kitchen_pogos := 0
	for node in kitchen_goblins:
		if (node as Goblin).kind == Goblin.Kind.POGO:
			kitchen_pogos += 1
	_check(kitchen_pogos == 0, "no kitchen goblin is a pogo kid")
	for node in kitchen_goblins:
		node.take_hit(DamageInfo.make(9999.0, SpellSpec.Glitter.SILVER, node.global_position, null, null))
	await _frames(6)
	_check(scene.hud.guide_text == "Go to the back door. Space or Esc opens it.",
		"after the kitchen fight the guide sends her to the back door")
	kitchen._go_yard()
	await _frames(4)
	_check(scene.room == "backyard" and scene.room_node is Backyard,
		"the back door leads out to the back yard")
	var yard_room: Backyard = scene.room_node as Backyard
	await _frames(2)
	_check(scene.dialog.is_open()
		and scene.dialog.current_line() == "More goblins! I'll have to jump the fence! (RIGHT CLICK TO JUMP, RIGHT CLICK AGAIN TO DOUBLE JUMP, HOLD TO GLIDE)",
		"the yard line teaches the jump, double jump and glide")
	scene.dialog.advance()
	await _frames(2)
	_check(scene.hud.guide_text == "Jump the fence: right click.",
		"the guide tells her to jump the fence")
	var yard_goblins := 0
	var yard_front := 0
	var yard_middle := 0
	var yard_middle_shy := 0
	var yard_beyond := 0
	var yard_pogos := 0
	var lawn_skipper := false
	var gate_goblins := 0
	var gate_sentries := 0
	var pit_flyer: Goblin = null
	for node in get_tree().get_nodes_in_group("goblin"):
		if not yard_room.is_ancestor_of(node) or node.is_queued_for_deletion():
			continue
		var kid := node as Goblin
		yard_goblins += 1
		var gz: float = kid.global_position.z
		if gz > Backyard.LOW_FENCE_Z:
			yard_front += 1
		elif gz > Backyard.TALL_FENCE_Z:
			yard_middle += 1
			if kid.kind == Goblin.Kind.SHY:
				yard_middle_shy += 1
		else:
			yard_beyond += 1
		if kid.kind == Goblin.Kind.POGO:
			yard_pogos += 1
		elif kid.kind == Goblin.Kind.FLYER:
			pit_flyer = kid
		elif kid.kind == Goblin.Kind.SKIPPER and gz < Backyard.TALL_FENCE_Z and gz > Backyard.PIT_NEAR_Z:
			lawn_skipper = true
		if gz < Backyard.PIT_FAR_Z:
			gate_goblins += 1
			if kid.sentry and kid.kind == Goblin.Kind.SLINGSHOT:
				gate_sentries += 1
	_check(yard_goblins == 10, "ten goblins wait in the back yard (%d)" % yard_goblins)
	_check(yard_front == 3 and yard_middle == 3 and yard_beyond == 4,
		"three goblins before and between the fences and four past the tall fence (%d/%d/%d)" % [yard_front, yard_middle, yard_beyond])
	_check(yard_pogos <= 1, "no more than one yard goblin is a pogo kid (%d)" % yard_pogos)
	_check(yard_middle == 3 and yard_middle_shy == 3,
		"all three goblins between the fences are shy (%d of %d)" % [yard_middle_shy, yard_middle])
	_check(lawn_skipper, "a skipping goblin stands on the lawn between the tall fence and the pit")
	# There is 8 m of lawn between the tall fence and the pit.
	_check(Backyard.PIT_NEAR_Z <= Backyard.TALL_FENCE_Z - 8.0,
		"the pit starts 8 m past the tall fence (%.1f m)"
			% (Backyard.TALL_FENCE_Z - Backyard.PIT_NEAR_Z))
	var pit_lawn_ray := PhysicsRayQueryParameters3D.create(Vector3(-5.0, 3.0, Backyard.PIT_NEAR_Z + 0.5),
		Vector3(-5.0, -40.0, Backyard.PIT_NEAR_Z + 0.5), Grey.LAYER_WORLD)
	_check(not yard_room.get_world_3d().direct_space_state.intersect_ray(pit_lawn_ray).is_empty(),
		"the grass goes on right up to the pit edge")
	# Past the lawn is a bottomless pit crossed by floating platforms.
	var pit_ray_z: float = Backyard.PIT_NEAR_Z - 1.5
	var pit_ray := PhysicsRayQueryParameters3D.create(Vector3(-5.0, 3.0, pit_ray_z),
		Vector3(-5.0, -40.0, pit_ray_z), Grey.LAYER_WORLD)
	var pit_hit := yard_room.get_world_3d().direct_space_state.intersect_ray(pit_ray)
	_check(pit_hit.is_empty(), "a bottomless pit lies past the tall fence")
	var pit_mid_z: float = (Backyard.PIT_NEAR_Z + Backyard.PIT_FAR_Z) * 0.5
	var pit_mid_ray := PhysicsRayQueryParameters3D.create(Vector3(-5.0, 3.0, pit_mid_z),
		Vector3(-5.0, -40.0, pit_mid_z), Grey.LAYER_WORLD)
	_check(yard_room.get_world_3d().direct_space_state.intersect_ray(pit_mid_ray).is_empty(),
		"the middle of the pit has no floor")
	_check(Tutorial.PIT_EDGE_NEAR > Backyard.PIT_NEAR_Z
			and Tutorial.PIT_EDGE_NEAR < Tutorial.TALL_FENCE_PAST,
		"the toad sticker line waits for the pit edge, not the tall fence")
	# The gate and its two slingshot sentries sit on the far side of the pit.
	_check(Backyard.GATE_Z < Backyard.PIT_FAR_Z,
		"the gate sits past the pit (%.1f m beyond the far edge)" % (Backyard.PIT_FAR_Z - Backyard.GATE_Z))
	var gate_lawn_ray := PhysicsRayQueryParameters3D.create(Vector3(0.0, 3.0, Backyard.GATE_Z + 1.0),
		Vector3(0.0, -40.0, Backyard.GATE_Z + 1.0), Grey.LAYER_WORLD)
	_check(not yard_room.get_world_3d().direct_space_state.intersect_ray(gate_lawn_ray).is_empty(),
		"there is ground between the pit and the gate")
	_check(gate_goblins == 2 and gate_sentries == 2,
		"two slingshot sentries guard the gate past the pit (%d guards, %d sentries)" % [gate_goblins, gate_sentries])
	# A goblin who bumps a wall walks along it instead of staying in the corner.
	var wall_walker := _plain_goblin()
	wall_walker.kind = Goblin.Kind.THROWER
	yard_room.add_child(wall_walker)
	wall_walker.global_position = Vector3(-2.0, 0.2, Backyard.TALL_FENCE_Z - 1.2)
	wall_walker.throw_timer = -1000.0
	var wall_start_x: float = wall_walker.global_position.x
	var wall_slid := false
	for _try in 240:
		await _frames(1)
		if absf(wall_walker.global_position.x - wall_start_x) > 0.5:
			wall_slid = true
			break
	_check(wall_slid and wall_walker.global_position.z < Backyard.TALL_FENCE_Z,
		"a goblin who bumps a wall walks along it instead of staying in the corner (moved %.2f m sideways)"
			% absf(wall_walker.global_position.x - wall_start_x))
	wall_walker.queue_free()
	await _frames(1)
	# The bushes in the yard are solid cover that a shy goblin can hide behind.
	var cover_bushes: Array = []
	for node in get_tree().get_nodes_in_group("cover"):
		if yard_room.is_ancestor_of(node) and not node.is_queued_for_deletion():
			cover_bushes.append(node as Node3D)
	var bushes_solid := cover_bushes.size() > 0
	for bush in cover_bushes:
		if not (bush is StaticBody3D):
			bushes_solid = false
	_check(cover_bushes.size() == 5 and bushes_solid,
		"the five yard bushes are solid cover (%d)" % cover_bushes.size())
	var bush_test := _plain_goblin()
	bush_test.kind = Goblin.Kind.SHY
	yard_room.add_child(bush_test)
	bush_test.global_position = Vector3(3.2, 0.2, -4.2)
	await _frames(1)
	var bush_cover := bush_test.find_hide_spot()
	var bush_at := Vector3(3.2, 0.4, -6.2)
	_check(bush_cover.distance_to(bush_at) < 1.2 and bush_cover.z < bush_at.z,
		"a shy goblin hides behind a yard bush (%.2f, %.2f, %.2f)" % [bush_cover.x, bush_cover.y, bush_cover.z])
	bush_test.queue_free()
	await _frames(1)
	var pit_platforms: Array = yard_room.platforms
	_check(pit_platforms.size() >= 3, "platforms float over the pit (%d)" % pit_platforms.size())
	var pit_gaps: Array = []
	var pit_edge := Backyard.PIT_NEAR_Z
	for platform in pit_platforms:
		var pit_at: Vector3 = platform
		pit_gaps.append(pit_edge - (pit_at.z + Backyard.PLATFORM_HALF.y))
		pit_edge = pit_at.z - Backyard.PLATFORM_HALF.y
	var pit_growing := pit_gaps.size() >= 2
	for i in range(1, pit_gaps.size()):
		if float(pit_gaps[i]) <= float(pit_gaps[i - 1]):
			pit_growing = false
	_check(pit_growing, "each platform is further than the last (%s)" % str(pit_gaps))
	if pit_platforms.size() >= 2:
		var pit_single_ok := true
		var pit_prev_y := 0.0
		for i in pit_platforms.size():
			var pit_next: Vector3 = pit_platforms[i]
			var pit_gap := float(pit_gaps[i])
			var pit_rise: float = pit_next.y - pit_prev_y
			pit_prev_y = pit_next.y
			if i == pit_platforms.size() - 1:
				var pit_double := _jump_reach(Girl.JUMP_VELOCITY, Girl.DOUBLE_JUMP_VELOCITY, false, pit_rise)
				var pit_glide := _jump_reach(Girl.JUMP_VELOCITY, Girl.DOUBLE_JUMP_VELOCITY, true, pit_rise)
				_check(pit_gap > pit_double and pit_gap < pit_glide,
					"the last platform needs a double jump and a glide (%.1f m: double %.1f, glide %.1f)"
					% [pit_gap, pit_double, pit_glide])
			elif pit_gap >= _jump_reach(Girl.JUMP_VELOCITY, 0.0, false, pit_rise):
				pit_single_ok = false
		_check(pit_single_ok, "the earlier platforms are each within a single jump")
		var pit_last: Vector3 = pit_platforms[pit_platforms.size() - 1]
		var pit_landing := (pit_last.z - Backyard.PLATFORM_HALF.y) - Backyard.PIT_FAR_Z
		_check(pit_landing > 0.0 and pit_landing <= 1.0,
			"the last platform is a short hop from the gate side (%.1f m)" % pit_landing)
	var pit_toad_ok := false
	if yard_room.toad_sticker != null and is_instance_valid(yard_room.toad_sticker):
		var pit_toad: Vector3 = yard_room.toad_sticker.global_position
		for platform in pit_platforms:
			var pit_at2: Vector3 = platform
			if absf(pit_toad.x - pit_at2.x) < Backyard.PLATFORM_HALF.x \
					and absf(pit_toad.z - pit_at2.z) < Backyard.PLATFORM_HALF.y \
					and pit_toad.y > pit_at2.y and pit_toad.y < pit_at2.y + 1.0:
				pit_toad_ok = true
	_check(pit_toad_ok, "the toad sticker rests on one of the platforms")
	# The yard flyer works the platforms: he flies from one to the next and lands there.
	_check(pit_flyer != null and pit_flyer.flight_route.size() == pit_platforms.size(),
		"the yard flyer has the platforms as his route")
	if pit_flyer != null:
		pit_flyer.throw_timer = -1000.0
		for _try in 300:
			if pit_flyer.flying <= 0.0 and pit_flyer.is_on_floor():
				break
			await _frames(1)
		var pit_start_platform := _route_platform(pit_flyer.flight_route, pit_flyer.global_position)
		var pit_flew := false
		var pit_landed := false
		var pit_landing_at := Vector3.ZERO
		for _try in 600:
			await _frames(1)
			if pit_flyer.flying > 0.0:
				pit_flew = true
			if pit_flew and pit_flyer.flying <= 0.0 and pit_flyer.is_on_floor():
				pit_landed = true
				pit_landing_at = pit_flyer.global_position
				break
		var pit_end_platform := _route_platform(pit_flyer.flight_route, pit_landing_at)
		_check(pit_start_platform >= 0 and pit_flew and pit_landed
			and pit_end_platform >= 0 and pit_end_platform != pit_start_platform,
			"the flyer flies from one platform to another (%d to %d at %.2f, %.2f, %.2f)"
				% [pit_start_platform, pit_end_platform, pit_landing_at.x, pit_landing_at.y, pit_landing_at.z])
	# The real thing: she runs off the third platform, double-jumps at the top and holds
	# the glide, and lands on the last platform. The goblins wait while she jumps.
	var pit_frozen: Array = []
	for node in get_tree().get_nodes_in_group("goblin"):
		if yard_room.is_ancestor_of(node):
			pit_frozen.append(node)
			node.set_physics_process(false)
	var pit_p3: Vector3 = yard_room.platforms[2]
	var pit_p4: Vector3 = yard_room.platforms[3]
	var pit_girl: Girl = scene.player
	pit_girl.global_position = Vector3(pit_p3.x, pit_p3.y + 0.2,
		pit_p3.z - Backyard.PLATFORM_HALF.y + 0.3)
	pit_girl.velocity = Vector3.ZERO
	pit_girl.face_and_look(Vector3(0.0, 0.0, Backyard.GATE_Z))
	await _frames(10)
	# Walking her to the pit starts the toad guide line and picks the sticker up, and
	# the new sticker opens her book: read and close both before she jumps.
	for _pf in 4:
		await _frames(1)
		while scene.dialog.is_open():
			scene.dialog.advance()
		if scene.spellbook.is_open():
			scene.spellbook.close()
			await _frames(1)
	get_tree().paused = false
	Input.action_press("move_forward", 1.0)
	await _frames(6)
	Input.action_press("jump", 1.0)
	await _frames(1)
	var pit_doubled := false
	var pit_glided := false
	var pit_let_go := false
	for _try in 120:
		await _frames(1)
		# Over the last platform she stops holding forward, as a player would.
		if not pit_let_go and pit_girl.global_position.z <= pit_p4.z + Backyard.PLATFORM_HALF.y - 0.25:
			Input.action_release("move_forward")
			pit_let_go = true
		if not pit_doubled and pit_girl.velocity.y <= 0.0:
			Input.action_release("jump")
			await _frames(1)
			Input.action_press("jump", 1.0)
			pit_doubled = true
		if pit_doubled and pit_girl.velocity.y < 0.0 and pit_girl._gliding:
			pit_glided = true
		if pit_girl.is_on_floor() or pit_girl.global_position.y < -2.0:
			break
	Input.action_release("move_forward")
	Input.action_release("jump")
	_check(pit_doubled and pit_glided and pit_girl.is_on_floor()
		and absf(pit_girl.global_position.z - pit_p4.z) <= Backyard.PLATFORM_HALF.y + 0.1
		and absf(pit_girl.global_position.x - pit_p4.x) <= Backyard.PLATFORM_HALF.x + 0.1
		and absf(pit_girl.global_position.y - pit_p4.y) < 0.15,
		"a double jump and a glide from the third platform lands on the last one (%.2f, %.2f, %.2f)"
			% [pit_girl.global_position.x, pit_girl.global_position.y, pit_girl.global_position.z])
	for node in pit_frozen:
		if is_instance_valid(node):
			node.set_physics_process(true)
	get_tree().paused = false
	pit_girl.global_position = Backyard.ENTRY
	pit_girl.velocity = Vector3.ZERO
	await _frames(2)

	scene._set_room("playground")
	_check(not ComponentPocket.intro_only, "reaching the playground ends the opening's sticker limit")
	_check(scene.level != null and scene.level.chosen_glitter >= 0
		and scene.level.chosen_carrier >= 0 and scene.level.chosen_twist > SpellSpec.Twist.NONE,
		"the playground places its new stickers from then on")
	var play_drop := DestructionManager.spawn_sticker_drop(scene.player.global_position, false)
	_check(play_drop != null, "random sticker drops start again in the playground")
	if play_drop != null:
		play_drop.queue_free()

	# ---------------------------------------------------------- affinity: overalls
	print("[smoke] elemental affinity and overall colours")
	_check(is_equal_approx(Goblin.AFFINITY_CHANCE, 0.5), "goblins have a 50% chance of an elemental affinity")
	var affinity_table := {
		ReactionTable.AFFINITY_NONE: [1.0, 0.5, 0.5, 0.5, 0.5],
		SpellSpec.Glitter.RED: [0.5, 0.0, 1.0, 1.0, 0.5],
		SpellSpec.Glitter.BLUE: [0.5, 1.0, 0.0, 0.5, 1.0],
		SpellSpec.Glitter.GREEN: [0.5, 1.0, 0.5, 1.0, 0.0],
		SpellSpec.Glitter.YELLOW: [0.5, 0.5, 1.0, 0.0, 1.0],
	}
	var affinity_roll := [SpellSpec.Glitter.SILVER, SpellSpec.Glitter.RED, SpellSpec.Glitter.BLUE,
		SpellSpec.Glitter.YELLOW, SpellSpec.Glitter.GREEN]
	var affinity_ok := true
	for affinity in affinity_table.keys():
		for i in affinity_roll.size():
			if not is_equal_approx(ReactionTable.affinity_multiplier(affinity, affinity_roll[i]),
					float(affinity_table[affinity][i])):
				affinity_ok = false
				print("  affinity mismatch ", affinity, " vs ", affinity_roll[i])
	_check(affinity_ok, "the overalls damage table matches every colour (white, red, blue, yellow, green)")
	# Red overalls: red does nothing and leaves no burn; green is halved; blue and yellow
	# are normal; silver is halved. White overalls halve every element except silver.
	var red_clad := _plain_goblin()
	red_clad.affinity = SpellSpec.Glitter.RED
	scene.add_child(red_clad)
	red_clad.global_position = Vector3(200.0, 2.0, 200.0)
	red_clad.set_physics_process(false)
	await _frames(1)
	red_clad.max_hp = 1000.0
	red_clad.hp = 1000.0
	var red_bib := red_clad._scene_root.find_child("Bib", true, false) as MeshInstance3D
	var red_pocket := red_clad._scene_root.find_child("Pocket", true, false) as MeshInstance3D
	var red_bib_mat := red_bib.material_override as StandardMaterial3D if red_bib != null else null
	var red_pocket_mat := red_pocket.material_override as StandardMaterial3D if red_pocket != null else null
	_check(red_bib_mat != null and red_bib_mat.albedo_color.is_equal_approx(
			ReactionTable.affinity_colour(SpellSpec.Glitter.RED)),
		"red overalls are dyed the affinity colour")
	_check(red_pocket_mat != null and red_pocket_mat.albedo_color.is_equal_approx(
			ReactionTable.affinity_colour(SpellSpec.Glitter.RED).darkened(BaseMonster.POCKET_SHADE)),
		"the overalls pocket takes a darker shade of the same colour")
	var affinity_toasts: Array[String] = []
	var on_affinity_toast := func(text: String) -> void: affinity_toasts.append(text)
	GameState.toast.connect(on_affinity_toast)
	GameState.affinity_hint_shown = false
	var red_spell_data := SpellData.new()
	red_spell_data.element = SpellSpec.Glitter.RED
	red_clad.take_hit(DamageInfo.make(10.0, SpellSpec.Glitter.RED, red_clad.global_position, null, red_spell_data))
	_check(is_equal_approx(red_clad.hp, 1000.0) and red_clad.burning <= 0.0,
		"red overalls take no damage and no burn from red (%.1f hp, burning %.1f s)" % [red_clad.hp, red_clad.burning])
	var affinity_hint := "That spell did nothing! Overall colour is the monster's affinity."
	_check(GameState.affinity_hint_shown and affinity_toasts.count(affinity_hint) == 1,
		"a hit that matches the overalls shows the affinity hint once")
	var affinity_losses := {}
	for element in affinity_roll:
		var before_hit := red_clad.hp
		red_clad.take_hit(DamageInfo.make(10.0, element, red_clad.global_position, null, null))
		affinity_losses[element] = before_hit - red_clad.hp
	_check(is_equal_approx(float(affinity_losses[SpellSpec.Glitter.RED]), 0.0)
			and is_equal_approx(float(affinity_losses[SpellSpec.Glitter.GREEN]), 5.0)
			and is_equal_approx(float(affinity_losses[SpellSpec.Glitter.BLUE]), 10.0)
			and is_equal_approx(float(affinity_losses[SpellSpec.Glitter.YELLOW]), 10.0)
			and is_equal_approx(float(affinity_losses[SpellSpec.Glitter.SILVER]), 5.0),
		"red overalls: red 0, green 5, blue 10, yellow 10, silver 5 from a 10 hit (%s)" % str(affinity_losses.values()))
	_check(affinity_toasts.count(affinity_hint) == 1,
		"the affinity hint does not show again on the next matching hit")
	GameState.toast.disconnect(on_affinity_toast)
	red_clad.queue_free()
	var white_clad := _plain_goblin()
	scene.add_child(white_clad)
	white_clad.global_position = Vector3(204.0, 2.0, 200.0)
	white_clad.set_physics_process(false)
	await _frames(1)
	white_clad.max_hp = 1000.0
	white_clad.hp = 1000.0
	var white_bib := white_clad._scene_root.find_child("Bib", true, false) as MeshInstance3D
	var white_bib_mat := white_bib.material_override as StandardMaterial3D if white_bib != null else null
	_check(white_bib_mat != null and white_bib_mat.albedo_color.is_equal_approx(
			ReactionTable.affinity_colour(ReactionTable.AFFINITY_NONE)),
		"a goblin with no affinity wears white overalls")
	var white_losses := {}
	for element in affinity_roll:
		var white_before := white_clad.hp
		white_clad.take_hit(DamageInfo.make(10.0, element, white_clad.global_position, null, null))
		white_losses[element] = white_before - white_clad.hp
	_check(is_equal_approx(float(white_losses[SpellSpec.Glitter.SILVER]), 10.0)
			and is_equal_approx(float(white_losses[SpellSpec.Glitter.RED]), 5.0)
			and is_equal_approx(float(white_losses[SpellSpec.Glitter.BLUE]), 5.0)
			and is_equal_approx(float(white_losses[SpellSpec.Glitter.YELLOW]), 5.0)
			and is_equal_approx(float(white_losses[SpellSpec.Glitter.GREEN]), 5.0),
		"white overalls: silver 10, every colour 5 from a 10 hit (%s)" % str(white_losses.values()))
	white_clad.queue_free()
	# A group of spawned goblins rolls a mix: each cloth colour matches the rolled affinity.
	var roll_goblins: Array[Goblin] = []
	var roll_with_affinity := 0
	var roll_valid := true
	var roll_coloured := true
	for i in 24:
		var kid := Goblin.new()
		scene.add_child(kid)
		kid.set_physics_process(false)
		roll_goblins.append(kid)
		if kid.affinity != ReactionTable.AFFINITY_NONE:
			roll_with_affinity += 1
			if not ReactionTable.AFFINITY_ELEMENTS.has(kid.affinity):
				roll_valid = false
		var kid_bib := kid._scene_root.find_child("Bib", true, false) as MeshInstance3D
		var kid_mat := kid_bib.material_override as StandardMaterial3D if kid_bib != null else null
		if kid_mat == null or not kid_mat.albedo_color.is_equal_approx(ReactionTable.affinity_colour(kid.affinity)):
			roll_coloured = false
	_check(roll_with_affinity > 0 and roll_with_affinity < 24,
		"spawned goblins roll a mix of coloured and white overalls (%d of 24 coloured)" % roll_with_affinity)
	_check(roll_valid, "every rolled affinity is red, blue, yellow or green")
	_check(roll_coloured, "each goblin's overalls match his rolled affinity, white when he has none")
	for kid in roll_goblins:
		kid.queue_free()
	var white_ogre := Ogre.new()
	scene.add_child(white_ogre)
	white_ogre.set_physics_process(false)
	await _frames(1)
	var ogre_bib := white_ogre._scene_root.find_child("Bib", true, false) as MeshInstance3D
	var ogre_bib_mat := ogre_bib.material_override as StandardMaterial3D if ogre_bib != null else null
	_check(white_ogre.affinity == ReactionTable.AFFINITY_NONE and ogre_bib_mat != null
			and ogre_bib_mat.albedo_color.is_equal_approx(
				ReactionTable.affinity_colour(ReactionTable.AFFINITY_NONE)),
		"an ogre with no affinity wears white overalls")
	white_ogre.queue_free()
	# Affinity attacks: a red goblin's rope burns her, a blue goblin's stone freezes her,
	# a white goblin's attacks carry no status, and the king swaps his stun for his affinity.
	var attack_player := get_tree().get_first_node_in_group("player") as Girl
	var invuln_keep := GameState.invuln_timer
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	attack_player.clear_statuses()
	var rope_goblin := _plain_goblin()
	rope_goblin.affinity = SpellSpec.Glitter.RED
	scene.add_child(rope_goblin)
	rope_goblin.global_position = attack_player.global_position
	rope_goblin.set_physics_process(false)
	await _frames(1)
	rope_goblin._rope_strike()
	_check(attack_player.burning > 0.0,
		"a red goblin's rope strike burns her (%.1f s)" % attack_player.burning)
	rope_goblin.queue_free()
	attack_player.clear_statuses()
	GameState.hp = GameState.max_hp()
	var stone_goblin := _plain_goblin()
	stone_goblin.affinity = SpellSpec.Glitter.BLUE
	scene.add_child(stone_goblin)
	stone_goblin.global_position = attack_player.global_position
	stone_goblin.set_physics_process(false)
	await _frames(1)
	var stones_before := {}
	for child in scene.get_children():
		if child is Gravel:
			stones_before[child] = true
	stone_goblin.throw_gravel()
	var blue_stone: Gravel = null
	for child in scene.get_children():
		if child is Gravel and not stones_before.has(child):
			blue_stone = child
	_check(blue_stone != null
			and blue_stone.status == ReactionTable.monster_status(SpellSpec.Glitter.BLUE),
		"a blue goblin's thrown stone carries blue's freeze")
	if blue_stone != null:
		GameState.invuln_timer = 0.0
		blue_stone.global_position = attack_player.global_position + Vector3.UP * 0.4
		blue_stone._physics_process(0.016)
	_check(attack_player.frozen > 0.0,
		"a blue goblin's stone freezes her on a hit (%.1f s)" % attack_player.frozen)
	stone_goblin.queue_free()
	var white_goblin := _plain_goblin()
	scene.add_child(white_goblin)
	white_goblin.set_physics_process(false)
	await _frames(1)
	_check(white_goblin.attack_status().is_empty(),
		"a white goblin's attacks carry no status")
	white_goblin.queue_free()
	var test_king := GoblinKing.new()
	test_king.affinity_chance = 0.0
	scene.add_child(test_king)
	test_king.global_position = Vector3(200.0, 4.0, 200.0)
	test_king.set_physics_process(false)
	await _frames(1)
	var stun_status := ReactionTable.monster_status(SpellSpec.Glitter.YELLOW)
	test_king.affinity = ReactionTable.AFFINITY_NONE
	var king_white := test_king.attack_status(stun_status)
	test_king.affinity = SpellSpec.Glitter.GREEN
	var king_green := test_king.attack_status(stun_status)
	test_king.affinity = SpellSpec.Glitter.RED
	var king_red := test_king.attack_status({})
	_check(king_white == stun_status
			and king_green == ReactionTable.monster_status(SpellSpec.Glitter.GREEN)
			and king_red == ReactionTable.monster_status(SpellSpec.Glitter.RED),
		"the king's pogo stuns when he is white, and takes his overalls' status when he has one")
	test_king.queue_free()
	attack_player.clear_statuses()
	GameState.hp = GameState.max_hp()
	GameState.invuln_timer = invuln_keep

	# ---------------------------------------------------------- affinity: her patch
	print("[smoke] her affinity patch in the spellbook")
	for colour in [SpellSpec.Glitter.RED, SpellSpec.Glitter.GREEN, SpellSpec.Glitter.SILVER,
			SpellSpec.Glitter.RAINBOW]:
		ComponentPocket.add_sticker(ComponentPocket.KIND_GLITTER, colour)
	ComponentPocket.add_sticker(ComponentPocket.KIND_CARRIER, SpellSpec.Carrier.PINCH)
	var patch_book: Spellbook = scene.spellbook
	patch_book.close()
	GameState.affinity = ReactionTable.AFFINITY_NONE
	patch_book.open(true)
	await _frames(2)
	var patch: AffinitySlot = patch_book.affinity_slot
	_check(patch_book.is_open() and patch != null and patch.slot_sticker() == null,
		"the affinity patch starts empty in the book")
	# No sticker: she takes full damage from every colour, as before.
	var plain_losses := {}
	for element in affinity_roll:
		GameState.invuln_timer = 0.0
		GameState.hp = GameState.max_hp()
		attack_player.clear_statuses()
		var before_plain := GameState.hp
		attack_player.take_damage(10.0, {}, element)
		plain_losses[element] = before_plain - GameState.hp
	_check(is_equal_approx(float(plain_losses[SpellSpec.Glitter.RED]), 10.0)
			and is_equal_approx(float(plain_losses[SpellSpec.Glitter.BLUE]), 10.0)
			and is_equal_approx(float(plain_losses[SpellSpec.Glitter.YELLOW]), 10.0)
			and is_equal_approx(float(plain_losses[SpellSpec.Glitter.GREEN]), 10.0)
			and is_equal_approx(float(plain_losses[SpellSpec.Glitter.SILVER]), 10.0),
		"with no affinity sticker she takes full damage from every colour (%s)" % str(plain_losses.values()))
	# Silver, rainbow and a carrier sticker are not affinities.
	var patch_silver: SpellSticker = patch_book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.SILVER)
	var rainbow_copy: SpellSticker = patch_book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.RAINBOW)
	var patch_pinch: SpellSticker = patch_book.find_sticker(SpellSticker.Kind.CARRIER, SpellSpec.Carrier.PINCH)
	var patch_toasts: Array[String] = []
	var on_patch_toast := func(text: String) -> void: patch_toasts.append(text)
	GameState.toast.connect(on_patch_toast)
	if patch_silver != null and rainbow_copy != null and patch_pinch != null:
		_check(patch._can_drop_data(Vector2.ZERO, {"sticker": patch_silver}),
			"the affinity patch takes a dropped sticker")
		patch_book._on_affinity_drop(patch, patch_silver)
		patch_book._on_affinity_drop(patch, rainbow_copy)
		patch_book._on_affinity_drop(patch, patch_pinch)
		var patch_refusal := "Only red, blue, yellow or green glitter changes her affinity."
		_check(GameState.affinity == ReactionTable.AFFINITY_NONE and patch.slot_sticker() == null
				and patch_toasts.count(patch_refusal) == 3 and patch_silver.get_parent() is Shoebox,
			"silver, rainbow and a carrier sticker are refused by the affinity patch (%d)" % patch_toasts.count(patch_refusal))
	else:
		_check(false, "the shoebox has silver, rainbow and a carrier sticker to try on the patch")
	# A red glitter in the patch makes red her affinity.
	var red_copy: SpellSticker = patch_book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.RED)
	_check(red_copy != null and red_copy.get_parent() is Shoebox, "a red glitter waits in the shoebox")
	var red_copies_before: int = ComponentPocket.copy_count(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.RED)
	var total_before_patch: int = patch_book.sticker_total()
	if red_copy != null:
		patch_book._on_affinity_drop(patch, red_copy)
		await _frames(2)
		_check(GameState.affinity == SpellSpec.Glitter.RED and patch.slot_sticker() == red_copy
				and red_copy.get_parent() == patch,
			"a red glitter in the patch makes red her affinity")
		_check(ComponentPocket.copy_count(ComponentPocket.KIND_GLITTER, SpellSpec.Glitter.RED)
				== red_copies_before - 1,
			"the affinity sticker leaves the shoebox copies")
		_check(patch_book.sticker_total() == total_before_patch,
			"the affinity sticker stays in the book (%d)" % patch_book.sticker_total())
		_check(red_copy._get_drag_data(Vector2.ZERO) == null,
			"a sticker in the affinity patch cannot be dragged out")
		_check(not patch_book.move_sticker_to_box(red_copy),
			"a sticker in the affinity patch cannot go back to the shoebox")
		_check(patch_book._affinity_text.text.begins_with("red affinity"),
			"the patch says what red affinity does (%s)" % patch_book._affinity_text.text)
	# Red affinity: red does nothing and leaves no burn; green does half; blue and
	# yellow do full; silver does half.
	var patch_losses := {}
	for element in affinity_roll:
		GameState.invuln_timer = 0.0
		GameState.hp = GameState.max_hp()
		attack_player.clear_statuses()
		var before_patch := GameState.hp
		attack_player.take_damage(10.0, ReactionTable.monster_status(element), element)
		patch_losses[element] = before_patch - GameState.hp
		if element == SpellSpec.Glitter.RED:
			_check(attack_player.burning <= 0.0, "red affinity takes no burn from a red hit")
	_check(is_equal_approx(float(patch_losses[SpellSpec.Glitter.RED]), 0.0)
			and is_equal_approx(float(patch_losses[SpellSpec.Glitter.GREEN]), 5.0)
			and is_equal_approx(float(patch_losses[SpellSpec.Glitter.BLUE]), 10.0)
			and is_equal_approx(float(patch_losses[SpellSpec.Glitter.YELLOW]), 10.0)
			and is_equal_approx(float(patch_losses[SpellSpec.Glitter.SILVER]), 5.0),
		"red affinity: red 0, green 5, blue 10, yellow 10, silver 5 from a 10 hit (%s)" % str(patch_losses.values()))
	# The hint that her affinity matched the hit shows once.
	GameState.player_affinity_hint_shown = false
	patch_toasts.clear()
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()
	attack_player.take_damage(5.0, {}, SpellSpec.Glitter.RED)
	GameState.invuln_timer = 0.0
	attack_player.take_damage(5.0, {}, SpellSpec.Glitter.RED)
	var own_hint := "That did nothing! Your affinity matches that colour."
	_check(GameState.player_affinity_hint_shown and patch_toasts.count(own_hint) == 1,
		"a hit that matches her affinity shows the hint once (%d)" % patch_toasts.count(own_hint))
	# A new colour on the patch replaces the old sticker, with the same warning.
	Settings.set_skip_replace_warning(false)
	var green_copy: SpellSticker = patch_book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.GREEN)
	_check(green_copy != null and green_copy.get_parent() is Shoebox, "a green glitter waits in the shoebox")
	if green_copy != null:
		patch_book._on_affinity_drop(patch, green_copy)
		await _frames(2)
		_check(patch_book.has_replace_prompt() and patch_book.replace_prompt_text()
				== "Green glitter will replace red glitter. Are you sure you want to do this?",
			"dropping a second colour on the patch opens the replace warning (%s)" % patch_book.replace_prompt_text())
		_check(GameState.affinity == SpellSpec.Glitter.RED and patch.slot_sticker() == red_copy
				and green_copy.get_parent() is Shoebox,
			"nothing changes while the replacement warning is open")
		patch_book.cancel_replace()
		await _frames(2)
		_check(not patch_book.has_replace_prompt() and GameState.affinity == SpellSpec.Glitter.RED,
			"Cancel keeps the old colour as her affinity")
		patch_book._on_affinity_drop(patch, green_copy)
		await _frames(2)
		patch_book.accept_replace()
		await _frames(2)
		_check(GameState.affinity == SpellSpec.Glitter.GREEN and patch.slot_sticker() == green_copy,
			"Replace makes green her affinity")
		_check(not patch_book.has_replace_prompt() and (red_copy == null or not is_instance_valid(red_copy)),
			"the covered affinity sticker is gone for good")
		_check(patch_book._affinity_text.text.begins_with("green affinity"),
			"the patch words follow the new colour (%s)" % patch_book._affinity_text.text)
	Settings.set_skip_replace_warning(false)
	Settings.save_settings()
	GameState.affinity = ReactionTable.AFFINITY_NONE
	GameState.player_affinity_hint_shown = false
	GameState.toast.disconnect(on_patch_toast)
	patch_book.close()
	await _frames(2)
	attack_player.clear_statuses()
	GameState.hp = GameState.max_hp()
	GameState.invuln_timer = invuln_keep

	# ---------------------------------------------------------- monster status drops
	print("[smoke] monsters show a drop for each status")
	var mark_goblin := _plain_goblin()
	scene.add_child(mark_goblin)
	mark_goblin.set_physics_process(false)
	await _frames(1)
	var mark_head: float = mark_goblin._visual_top()
	_check(mark_goblin._sick_mark.position.y > mark_head + 0.05
			and not mark_goblin._sick_mark.visible and not mark_goblin._burn_mark.visible
			and not mark_goblin._stun_mark.visible and not mark_goblin._freeze_mark.visible,
		"a healthy goblin shows no status drop, and the drops sit above his head (%.2f > %.2f)" % [mark_goblin._sick_mark.position.y, mark_head])
	for mark_element in [SpellSpec.Glitter.RED, SpellSpec.Glitter.BLUE,
			SpellSpec.Glitter.YELLOW, SpellSpec.Glitter.GREEN]:
		var mark_spell := SpellData.new()
		mark_spell.element = mark_element
		mark_goblin.take_hit(DamageInfo.make(0.5, mark_element, mark_goblin.global_position, null, mark_spell))
	_check(mark_goblin.burning > 0.0 and mark_goblin._burn_mark.visible
			and mark_goblin.frozen > 0.0 and mark_goblin._freeze_mark.visible
			and mark_goblin.stunned > 0.0 and mark_goblin._stun_mark.visible
			and mark_goblin.poisoned > 0.0 and mark_goblin._sick_mark.visible,
		"burn, freeze, stun and sick each show their own coloured drop over a goblin")
	_check(mark_goblin._burn_mark.position.y > mark_head + 0.05
			and mark_goblin._freeze_mark.position.y > mark_head + 0.05
			and mark_goblin._stun_mark.position.y > mark_head + 0.05
			and mark_goblin._sick_mark.position.y > mark_head + 0.05,
		"every drop sits clear of the goblin's head (head %.2f, drop %.2f)" % [mark_head, mark_goblin._burn_mark.position.y])
	mark_goblin.burning = 0.0
	mark_goblin.frozen = 0.0
	mark_goblin.stunned = 0.0
	mark_goblin.poisoned = 0.0
	mark_goblin._sync_marks()
	_check(not mark_goblin._burn_mark.visible and not mark_goblin._freeze_mark.visible
			and not mark_goblin._stun_mark.visible and not mark_goblin._sick_mark.visible,
		"the drops go away when the statuses end")
	# A monster that dies, or turns into a toad, hides every drop.
	mark_goblin.burning = 2.0
	mark_goblin.frozen = 2.0
	mark_goblin.stunned = 2.0
	mark_goblin.poisoned = 2.0
	mark_goblin.toading = 1.0
	mark_goblin._sync_marks()
	mark_goblin._defeat(null)
	_check(not mark_goblin._burn_mark.visible and not mark_goblin._freeze_mark.visible
			and not mark_goblin._stun_mark.visible and not mark_goblin._sick_mark.visible,
		"a monster that turns into a toad hides every status drop")
	mark_goblin.queue_free()
	# A big creature's drops sit above his own head, not a goblin's.
	var mark_ogre := Ogre.new()
	scene.add_child(mark_ogre)
	mark_ogre.set_physics_process(false)
	await _frames(1)
	_check(mark_ogre._sick_mark.position.y > mark_ogre._visual_top() + 0.05,
		"an ogre's status drops sit above his head too (%.2f > %.2f)" % [mark_ogre._sick_mark.position.y, mark_ogre._visual_top()])
	mark_ogre.queue_free()
	# Bosses resist control: freeze and stun last much less on them.
	var boss_goblin := _plain_goblin()
	scene.add_child(boss_goblin)
	boss_goblin.set_physics_process(false)
	boss_goblin.add_to_group("boss")
	var plain_goblin := _plain_goblin()
	scene.add_child(plain_goblin)
	plain_goblin.set_physics_process(false)
	await _frames(1)
	var freeze_spell := SpellData.new()
	freeze_spell.element = SpellSpec.Glitter.BLUE
	var stun_spell := SpellData.new()
	stun_spell.element = SpellSpec.Glitter.YELLOW
	var raw_freeze: float = ReactionTable.monster_status(SpellSpec.Glitter.BLUE).get("freeze", 0.0)
	var raw_stun: float = ReactionTable.monster_status(SpellSpec.Glitter.YELLOW).get("stun", 0.0)
	boss_goblin.take_hit(DamageInfo.make(0.5, SpellSpec.Glitter.BLUE, boss_goblin.global_position, null, freeze_spell))
	plain_goblin.take_hit(DamageInfo.make(0.5, SpellSpec.Glitter.BLUE, plain_goblin.global_position, null, freeze_spell))
	boss_goblin.take_hit(DamageInfo.make(0.5, SpellSpec.Glitter.YELLOW, boss_goblin.global_position, null, stun_spell))
	plain_goblin.take_hit(DamageInfo.make(0.5, SpellSpec.Glitter.YELLOW, plain_goblin.global_position, null, stun_spell))
	_check(raw_freeze > 0.0 and raw_stun > 0.0
			and is_equal_approx(plain_goblin.frozen, raw_freeze) and is_equal_approx(plain_goblin.stunned, raw_stun)
			and is_equal_approx(boss_goblin.frozen, raw_freeze * BaseMonster.BOSS_CONTROL_SCALE)
			and is_equal_approx(boss_goblin.stunned, raw_stun * BaseMonster.BOSS_CONTROL_SCALE)
			and boss_goblin.frozen <= plain_goblin.frozen * 0.5
			and boss_goblin.stunned <= plain_goblin.stunned * 0.5,
		"a boss freezes and stuns for much less time than a goblin (freeze %.2f vs %.2f, stun %.2f vs %.2f)" % [boss_goblin.frozen, plain_goblin.frozen, boss_goblin.stunned, plain_goblin.stunned])
	boss_goblin.queue_free()
	plain_goblin.queue_free()
	await _frames(1)

	_finish()


func _finish() -> void:
	print("")
	print("[smoke] %d checks, %d failures" % [checks, failures.size()])
	for failure in failures:
		print("  - ", failure)
	if failures.is_empty():
		print("[smoke] PASS")
	else:
		print("[smoke] FAIL")
	get_tree().quit(0 if failures.is_empty() else 1)
