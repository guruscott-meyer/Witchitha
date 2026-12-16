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
	## A break stops time for a real moment, and a frame count must not be eaten by it,
	## so let the freeze finish first. The wait is capped: a stuck freeze must fail.
	var start := Time.get_ticks_msec()
	while Engine.time_scale < 1.0 and Time.get_ticks_msec() - start < 2000:
		await get_tree().physics_frame
	for i in count:
		await get_tree().physics_frame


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


func _send_wheel(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	event.pressed = true
	Input.parse_input_event(event)


func _run() -> void:
	# The test drives the playground, not the tutorial. The chapter itself starts in her
	# bedroom; this flag is the one way in that skips the opening.
	GameState.skip_tutorial = true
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

	# The demo start: one full heart, and two stickers. The book's auto-open is tested
	# on purpose further down, so keep it off for the rest of the run.
	_check(GameState.max_hearts == 1 and is_equal_approx(GameState.hp, GameState.HP_PER_HEART),
		"she starts with one full heart (%.0f HP)" % GameState.hp)
	_check(ComponentPocket.found_glitter == [SpellSpec.Glitter.SILVER]
		and ComponentPocket.found_carriers == [SpellSpec.Carrier.PINCH]
		and ComponentPocket.found_twists.is_empty(),
		"the demo starts with Silver glitter and Pinch of Salt only")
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
	# The playground holds exactly three stickers: one new glitter colour, one new
	# carrier and one new twist, all chosen at random from what she does not have.
	_check(yard.chosen_glitter in ComponentPocket.PLAYGROUND_GLITTERS,
		"the playground places one new glitter colour (%s)" % SpellSpec.glitter_name(maxi(yard.chosen_glitter, 0)))
	_check(yard.chosen_carrier >= 0 and not ComponentPocket.has_carrier(yard.chosen_carrier),
		"the playground places one new carrier (%s)" % SpellSpec.carrier_name(maxi(yard.chosen_carrier, 0)))
	_check(yard.chosen_twist > SpellSpec.Twist.NONE and not ComponentPocket.has_twist(yard.chosen_twist),
		"the playground places one new twist (%s)" % SpellSpec.twist_name(maxi(yard.chosen_twist, 0)))
	var yard_cache_count := 0
	var yard_drop_count := 0
	for yard_pickup in get_tree().get_nodes_in_group("pickup"):
		if not yard.is_ancestor_of(yard_pickup):
			continue
		if yard_pickup is ComponentCache:
			yard_cache_count += 1
		elif yard_pickup is ComponentDrop:
			yard_drop_count += 1
	_check(yard_cache_count == 2 and yard_drop_count == 1,
		"the playground holds three sticker pickups: one glitter, one carrier, one twist (%d + %d)" % [yard_cache_count, yard_drop_count])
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
	_check(GameState.potions == 1, "she starts with one potion bottle")
	_check(player.caster.potion_count() == 1, "the scroll wheel and keys reach only that bottle")
	_check(not scene.spellbook.stacks[1].visible, "the book shows one potion page to start")
	_check(scene.hud.potion_bottles() == 1, "the HUD shows one potion bottle to start")
	var bottle := get_tree().get_first_node_in_group("potion_bottle") as PotionBottle
	_check(bottle != null, "the level holds a potion bottle to find")
	if bottle != null:
		player.global_position = bottle.global_position - Vector3.UP * Pickup.REACH_HEIGHT
		# Long enough for the pickup to pop, shrink and free itself.
		await _frames(24)
		_check(GameState.potions == 2, "walking over the bottle adds a potion (%d)" % GameState.potions)
		_check(player.caster.potion_count() == 2, "the new potion joins the scroll wheel and the keys")
		_check(scene.hud.potion_bottles() == 2, "the HUD draws the new bottle")
		_check(scene.spellbook.stacks[1].visible, "the new bottle gets a page in the book")
		_check(scene.spellbook.stacks[1].count() == 0, "the new page has three empty sticker spaces")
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
	_check(yoyo.returning and yoyo.damage > 0.0, "the yo-yo comes back (%.0f damage each way)" % yoyo.damage)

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
	var line_a := Goblin.new()
	var line_b := Goblin.new()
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
		await get_tree().physics_frame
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
	var goblin := Goblin.new()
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
	var smoker := Goblin.new()
	scene.add_child(smoker)
	smoker.global_position = Vector3(5.0, 0.4, 8.0)
	await _frames(2)
	smoker.take_hit(DamageInfo.make(1.0, SpellSpec.Glitter.RED, smoker.global_position, null, toad_spell))
	await _frames(2)
	_check(not smoker.dead and smoker.toading > 0.0, "a Toad hit leaves the monster alive and smoking")
	_check(smoker.burning > 0.0, "green smoke stacks with the burn the same hit applied")
	_check(get_tree().get_nodes_in_group("smoke").size() > 0, "the green smoke is actually in the world")

	# A live smoking monster must not turn a neighbour's plain death into a toad.
	var bystander := Goblin.new()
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
	var clean := Goblin.new()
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
		await _frames(10)
		_check(high_prop.falling, "a knocked prop falls off the shelf instead of breaking on it")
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
		_check(_component_drops().size() == drops_before_knock, "a knock drops no spell sticker")

	# ---------------------------------------------------------- E: the economy
	print("[smoke] economy")
	var broken_before := GameState.props_broken
	var pot := Destructible.make(wall, Vector3(6.0, 0.4, 9.0), SpellSpec.PropMaterial.CERAMIC, Vector3(0.4, 0.4, 0.4), Color(0.8, 0.4, 0.3))
	await _frames(2)
	var drops_before_pot := _component_drops().size()
	pot.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, pot.global_position, null, null))
	_check(Engine.time_scale < 1.0, "a break holds time for a moment (%.2f)" % Engine.time_scale)
	await _frames(2)
	_check(GameState.props_broken == broken_before + 1, "breaking counts toward the rank stat")
	_check(_component_drops().size() == drops_before_pot, "a broken prop drops no spell sticker")
	var heart_near_pot := false
	for node in get_tree().get_nodes_in_group("heart_sticker"):
		var dropped_heart := node as HeartSticker
		if dropped_heart != null and dropped_heart.global_position.distance_to(pot.global_position) < 2.5:
			heart_near_pot = true
	_check(heart_near_pot, "breaking a prop always leaves a heart sticker or torn piece")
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
	for colour in 6:
		GlitterPouch.spend(colour, GlitterPouch.count(colour))
	var jar := GlitterCache.make(wall, player.global_position + Vector3(1.1, 0.1, 0.0), SpellSpec.Glitter.RAINBOW, 4)
	# The magnet works on physics frames, so wait for the jar to go rather than count
	# process frames, which can pass while the jar is still on its way in.
	for _try in 120:
		await get_tree().physics_frame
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
		await get_tree().physics_frame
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
		await get_tree().physics_frame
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

	# a sticker cache teaches its sticker once. An empty book is the campaign start,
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
	await _frames(30)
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
	# give the cache its full beat to pop and free itself.
	await _frames(60)
	_check(not is_instance_valid(bag), "a sticker cache beside her is pulled in and taken")
	var bag_again := ComponentCache.make(wall, player.global_position + Vector3(-1.0, 0.1, 0.0), SpellSpec.Carrier.PINCH)
	await _frames(30)
	_check(ComponentPocket.found_count() == 2, "a cache never teaches the same sticker twice (%d)" % ComponentPocket.found_count())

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

	# §6.2/§5.5: a defeated enemy pays a component and a jar of glitter
	print("[smoke] enemy loot")
	var victim := Goblin.new()
	scene.add_child(victim)
	victim.global_position = Vector3(9.0, 0.4, 9.0)
	await _frames(2)
	var kill_pos: Vector3 = victim.global_position
	var drops_before_kill := _component_drops().size()
	var hearts_before_kill := get_tree().get_nodes_in_group("heart_sticker").size()
	victim.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, kill_pos, null, null))
	await _frames(2)
	_check(_component_drops().size() == drops_before_kill, "a defeated enemy drops no spell sticker")
	_check(get_tree().get_nodes_in_group("heart_sticker").size() > hearts_before_kill,
		"a defeated enemy always drops a heart sticker or torn piece")
	var jar_by_kill := false
	for node in get_tree().get_nodes_in_group("glitter_drop"):
		var dropped: GlitterCache = node
		if dropped != null and dropped.global_position.distance_to(kill_pos) < 3.0:
			jar_by_kill = true
	_check(jar_by_kill, "a defeated enemy drops glitter")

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
	for _drop in 20:
		DestructionManager.drop_loot(silver_spot, SpellSpec.PropMaterial.WOOD, false)
	await _frames(2)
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
	await _frames(1)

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
		await get_tree().physics_frame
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
		and is_equal_approx(Settings.reticle_size, 1.0), "the settings start at their defaults")
	Settings.set_sensitivity(2.0)
	Settings.set_invert_y(true)
	Settings.set_volume(0.5)
	Settings.set_reticle_size(1.5)
	_check(Settings.save_settings(settings_file), "the settings write to disk")
	Settings.reset_defaults()
	_check(Settings.load_settings(settings_file), "the settings read back from disk")
	_check(is_equal_approx(Settings.sensitivity, 2.0) and Settings.invert_y
		and is_equal_approx(Settings.volume, 0.5) and is_equal_approx(Settings.reticle_size, 1.5),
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
	cat._leg_phase = 0.0
	cat._leg_amp = 1.0
	cat._walk_cycle(0.1, 0.3)
	var leg_a: float = cat._legs[0].rotation.x
	var leg_b: float = cat._legs[1].rotation.x
	_check(absf(leg_a) > 0.2, "a leg swings when she walks (%.2f rad)" % leg_a)
	_check(leg_a * leg_b < 0.0, "diagonal legs swing against each other")
	cat._leg_amp = 0.0
	cat._leg_phase = 0.0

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
	await _frames(30)
	var gap_mid: float = cat.global_position.distance_to(player.global_position)
	_check(gap_mid < 13.0, "the gap closes while she trails (%.1f m)" % gap_mid)
	await _frames(210)
	var gap_home: float = cat.global_position.distance_to(player.global_position)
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
	var lurker := Goblin.new()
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
	var dummy := Goblin.new()
	scene.add_child(dummy)
	dummy.global_position = player.global_position + Vector3(sin(player._facing), 0.0, cos(player._facing)) * 0.6
	await _frames(2)
	var hp_before: float = dummy.hp
	_check(player.melee(), "a goblin in reach gets hit")
	_check(is_equal_approx(dummy.hp, hp_before - Girl.MELEE_DAMAGE), "the swing takes %.0f hp (%.1f left)" % [Girl.MELEE_DAMAGE, dummy.hp])
	_check(not player.melee(), "the swing has a cooldown")

	# The left click is the swing while something is close: same button, no glitter.
	await _frames(30)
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
	var mark := Goblin.new()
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
		var bag_mark := Goblin.new()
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
	player.caster.cast_recipe(Vector3i(SpellSpec.Glitter.SILVER, SpellSpec.Carrier.YO_YO, SpellSpec.Twist.NONE))
	await _frames(90)
	var yoyo_hits := (yoyo_hp - yoyo_target.hp) / maxf(yoyo_data.damage * yoyo_mult, 0.01)
	_check(absf(yoyo_hits - 2.0) < 0.06,
		"one yo-yo cast hits twice, out and back (%.2f hits, %.0f hp left)" % [yoyo_hits, yoyo_target.hp])
	yoyo_target.queue_free()
	player.global_position = aim_start
	player.velocity = Vector3.ZERO
	player._pitch = -0.22
	await _frames(2)

	# ---------------------------------------------------------- L: the sticker book
	print("[smoke] the sticker book")
	# The options are the second page of the book, and Esc is the only pause key.
	_check(not InputMap.has_action("options"), "there is no separate options key")
	var book = scene.spellbook
	_check(book.options_page() != null, "the book has an options page")
	# §5.5: the greybox demo starts with Silver glitter and Pinch of Salt only.
	ComponentPocket.reset_level()
	_check(ComponentPocket.found_count() == 2 and ComponentPocket.has_carrier(SpellSpec.Carrier.PINCH)
		and ComponentPocket.has_glitter(SpellSpec.Glitter.SILVER),
		"the demo starts with Silver glitter and Pinch of Salt (%d)" % ComponentPocket.found_count())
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
	_check(sticker_stacks.size() == 4, "the book has four potion stacks")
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

	book.move_sticker_to_box(top)
	_check(book.stack_recipe(0).x == -1, "dragging a sticker out leaves its slot empty")
	_check(book.sticker_total() == 20, "the sticker goes back to the shoebox")
	_check(book.box.stickers().size() == 15, "the shoebox takes the returned sticker")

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
	await _frames(2)
	_check(is_equal_approx(Engine.time_scale, Spellbook.SLOW_SCALE), "Tab opens the same book in slow motion")
	book.close()
	await _frames(2)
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

	# Two more bottles fill the book. A fifth bottle is refused: there are four pages.
	_check(GameState.add_potion() and GameState.add_potion(), "two more bottles fill the book")
	_check(not GameState.add_potion(), "a fifth bottle is refused")
	_check(GameState.potions == 4 and scene.spellbook.stacks[3].visible,
		"every bottle has a page in the book")
	GameState.recipes[2] = Vector3i(-1, -1, -1)
	_send_key(KEY_3, true)
	_send_key(KEY_3, false)
	await _frames(2)
	_check(player.caster.potion == 2 and player.caster.carrier < 0, "an empty potion holds no carrier")
	_check(player.caster.preview_text().contains("Bare sparkle"), "an empty potion casts the bare sparkle")

	# A sticker dropped on a sticker of the same category replaces it in the potion.
	book.open(true)
	await _frames(2)
	_check(book.selected == player.caster.potion, "the book opens on the potion she is holding")
	var rainbow_sticker: SpellSticker = book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.RAINBOW)
	var green_sticker: SpellSticker = book.find_sticker(SpellSticker.Kind.GLITTER, SpellSpec.Glitter.GREEN)
	_check(rainbow_sticker != null and rainbow_sticker.get_parent() is RecipeStack, "a potion holds its glitter sticker")
	_check(green_sticker != null and green_sticker.get_parent() is Shoebox, "the other glitter waits in the shoebox")
	if rainbow_sticker != null and green_sticker != null and rainbow_sticker.get_parent() is RecipeStack:
		_check(rainbow_sticker._can_drop_data(Vector2.ZERO, {"sticker": green_sticker}),
			"a sticker in a potion takes a drop of the same category")
		book.move_sticker_to_stack(green_sticker, 1)
		_check(book.stack_recipe(1).x == SpellSpec.Glitter.GREEN, "the dropped glitter replaces the one in the potion")
		_check(rainbow_sticker.get_parent() is Shoebox, "the replaced sticker goes back to the shoebox")
		_check(book.sticker_total() == 20, "the swap never loses a sticker (%d)" % book.sticker_total())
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
	var runner := Goblin.new()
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
		var rolled_kind := Goblin.new()
		kinds_seen[rolled_kind.kind] = true
		rolled_kind.free()
	_check(kinds_seen.size() >= 3, "one pack holds several goblin kinds (%d seen)" % kinds_seen.size())
	_check(Goblin.KIND_WEIGHTS.size() == Goblin.Kind.size(), "every goblin kind gets a share of the pack")
	var thrower := Goblin.new()
	thrower.kind = Goblin.Kind.THROWER
	scene.add_child(thrower)
	thrower.global_position = Vector3(-34.0, 6.0, 8.0)
	var slinger := Goblin.new()
	slinger.kind = Goblin.Kind.SLINGSHOT
	scene.add_child(slinger)
	slinger.global_position = Vector3(-30.0, 6.0, 8.0)
	await _frames(2)
	_check(slinger.throw_range() > thrower.throw_range(), "a slingshot goblin throws further (%.0f m to %.0f m)" % [slinger.throw_range(), thrower.throw_range()])
	_check(slinger.throw_range() > 20.0, "the slingshot reaches beyond 20 metres")
	_check(slinger.preferred_range > thrower.preferred_range, "he hangs back to use the extra reach")
	var flyer := Goblin.new()
	flyer.kind = Goblin.Kind.FLYER
	scene.add_child(flyer)
	flyer.global_position = Vector3(0.0, 3.0, 8.0)
	await _frames(2)
	_check(flyer._propeller != null, "the flyer wears a propeller beanie")
	flyer.flying = Goblin.FLIGHT_TIME
	await _frames(10)
	_check(flyer.global_position.y > 3.1, "the propeller lifts him off the ground (y %.2f)" % flyer.global_position.y)
	await _frames(80)
	_check(flyer.flying <= 0.0, "the flight is short and ends")
	slinger.queue_free()
	thrower.queue_free()
	flyer.queue_free()

	# the bin lid turns a shot away from his front, and only from the front
	var lidder := Goblin.new()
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
	var pogo := Goblin.new()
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
	var skipper := Goblin.new()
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
	await _frames(50)
	_check(GameState.hp < hp_before_rope, "the rope hurts her up close (%.0f to %.0f hp)" % [hp_before_rope, GameState.hp])
	_check(not skipper._rope_pivot.visible, "the rope goes away after the swing")
	skipper.queue_free()
	GameState.invuln_timer = 0.0
	GameState.hp = GameState.max_hp()

	# the paper crown: more hearts, and the pack throws faster near him
	var leader := Goblin.new()
	leader.kind = Goblin.Kind.LEADER
	scene.add_child(leader)
	leader.global_position = Vector3(-40.0, 0.4, 12.0)
	var follower := Goblin.new()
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
	var shy := Goblin.new()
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
	king.take_hit(DamageInfo.make(99999.0, SpellSpec.Glitter.SILVER, king.global_position, null, null))
	await _frames(3)
	_check(yard._boss_defeated, "vanquishing the king ends the boss fight")
	_check(yard.back_gate.enabled, "the back gate opens when the king falls")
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
	# A broken object in town pays glitter and a heart or torn piece, never a spell sticker.
	var hub_drops_before := _component_drops().size()
	var hub_hearts_before := get_tree().get_nodes_in_group("heart_sticker").size()
	var hub_prop := Destructible.make(hub, player.global_position + Vector3(3.0, 0.1, 0.0),
		SpellSpec.PropMaterial.CERAMIC, Vector3(0.36, 0.42, 0.36), Color(0.8, 0.5, 0.4))
	await _frames(2)
	hub_prop.take_hit(DamageInfo.make(999.0, SpellSpec.Glitter.SILVER, hub_prop.global_position, null, null))
	await _frames(2)
	_check(_component_drops().size() == hub_drops_before, "a broken object in suburbia drops no spell sticker")
	_check(get_tree().get_nodes_in_group("heart_sticker").size() > hub_hearts_before,
		"a broken object in suburbia leaves a heart sticker or torn piece")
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
			# Yellow hits a wet goblin for double.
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
			_check(is_equal_approx(shatter_drop, 8.0),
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
				await get_tree().physics_frame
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
			# A sick monster takes 50% more damage from any hit.
			hospital_goblin.poisoned = 5.0
			var sick_hp_before := hospital_goblin.hp
			hospital_goblin.take_hit(DamageInfo.make(4.0, SpellSpec.Glitter.SILVER,
				hospital_goblin.global_position, null, null))
			var sick_drop := sick_hp_before - hospital_goblin.hp
			_check(is_equal_approx(sick_drop, 6.0),
				"a sick monster takes 50%% more damage (%.1f)" % sick_drop)
			# A Green spell makes a healthy monster sick.
			hospital_goblin.poisoned = 0.0
			hospital_goblin._sick_mark.visible = false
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
			# A Green spell makes him sick, and a sick boss takes 50% more from every hit.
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
			_check(is_equal_approx(doc_sick_drop, 15.0),
				"a sick Stone Doctor takes 50%% more damage from every hit (%.1f)" % doc_sick_drop)
			# He rolls the stone mortar across the floor. It hurts her if it touches her.
			doctor.global_position = Vector3(0.0, 0.1, -23.8)
			doctor.velocity = Vector3.ZERO
			doctor.hp = doctor.max_hp
			doctor.armour_softened = true
			doctor.poisoned = 0.0
			doctor._sick_mark.visible = false
			player.global_position = Vector3(0.0, 0.25, -21.0)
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
			for doc_try in 150:
				await get_tree().physics_frame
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
				for doc_t in 30:
					await get_tree().physics_frame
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
			player.global_position = Vector3(-15.0, 0.25, -22.0)
			player.velocity = Vector3.ZERO
			GameState.invuln_timer = 0.0
			GameState.hp = GameState.max_hp()
			var head_globe_hp_before: float = GameState.hp
			headmaster._roll_globe()
			var head_globe_count := 0
			for head_globe_node in get_tree().get_nodes_in_group("globe_roll"):
				if school.is_ancestor_of(head_globe_node):
					head_globe_count += 1
			_check(head_globe_count == 1, "the Paper Headmaster rolls a globe across the floor (%d)" % head_globe_count)
			for head_try in 150:
				await get_tree().physics_frame
				if GameState.hp < head_globe_hp_before:
					break
			_check(GameState.hp < head_globe_hp_before,
				"the rolling globe hurts her (%.0f to %.0f hp)" % [head_globe_hp_before, GameState.hp])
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
				await get_tree().physics_frame
				if headmaster.burning > 0.0:
					break
			_check(head_trail_sheet.broken and headmaster.burning > 0.0 and headmaster.is_running()
					and not headmaster.is_shielded(),
				"fire spreads along the paper trail to her armour; she runs burning")
			var head_fire_hp: float = headmaster.hp
			var head_fire_pos: Vector3 = headmaster.global_position
			for head_try in 36:
				await get_tree().physics_frame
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
