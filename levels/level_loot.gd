class_name LevelLoot extends RefCounted
## The random finds every town level holds. Each level gets:
## - one new glitter colour sticker,
## - one new carrier sticker, and a 50% chance of a second new carrier,
## - two new twists,
## - one heart container sticker,
## - one shield sticker,
## - and a 50% chance of one potion bottle.
##
## Only stickers she does not have yet are picked. Each find goes to a random open
## spot inside one of the level's clear floor zones, away from other finds. All rolls
## use SeedRNG, so one seed always puts the same loot in the same room.

const SECOND_CARRIER_CHANCE := 0.5
const POTION_CHANCE := 0.5
## Height above the floor where a pickup rests.
const REST_HEIGHT := 0.32
## Clear floor left around each find so two finds never sit on each other.
const ITEM_GAP := 0.9
## Keep finds this far inside the edge of a clear zone.
const ZONE_MARGIN := 0.30
const PLACE_TRIES := 60
## Clear floor left around each extra scattered prop.
const SCATTER_GAP := 1.3
## Keep scattered props this far inside the edge of a clear zone.
const SCATTER_MARGIN := 0.45


static func fill(level: Node3D, zones: Array, floor_y: float = REST_HEIGHT) -> Dictionary:
	## Places the level's finds and returns what was placed, for the smoke test.
	var placed: Array[Vector3] = []
	var info := {
		"glitter": -1,
		"carriers": [],
		"twists": [],
		"heart_container": 0,
		"shield_sticker": 0,
		"potion": 0,
	}
	if zones.is_empty():
		return info

	# One new glitter colour from the four town colours. Silver is always in her
	# book, and Rainbow belongs to the hidden lane only.
	var colours: Array = []
	for colour in ComponentPocket.PLAYGROUND_GLITTERS:
		if not ComponentPocket.has_glitter(colour):
			colours.append(colour)
	if not colours.is_empty():
		var colour_pick: int = int(SeedRNG.pick(colours))
		var at := _open_spot(zones, placed, floor_y)
		ComponentDrop.make(level, at, -1, -1, Vector3.ZERO, colour_pick)
		info["glitter"] = colour_pick
		placed.append(at)

	# One new carrier, and on a 50% roll a second, different new carrier.
	var carriers: Array = []
	for carrier in GameState.unlocked_carriers:
		if not ComponentPocket.has_carrier(carrier):
			carriers.append(carrier)
	var carrier_count := 2 if SeedRNG.chance(SECOND_CARRIER_CHANCE) else 1
	for _i in carrier_count:
		if carriers.is_empty():
			break
		var carrier_pick: int = int(SeedRNG.pick(carriers))
		carriers.erase(carrier_pick)
		var at := _open_spot(zones, placed, floor_y)
		ComponentDrop.make(level, at, carrier_pick, -1, Vector3.ZERO)
		info["carriers"].append(carrier_pick)
		placed.append(at)

	# Two new twists.
	var twists: Array = []
	for twist in GameState.unlocked_twists:
		if twist != SpellSpec.Twist.NONE and not ComponentPocket.has_twist(twist):
			twists.append(twist)
	for _i in 2:
		if twists.is_empty():
			break
		var twist_pick: int = int(SeedRNG.pick(twists))
		twists.erase(twist_pick)
		var at := _open_spot(zones, placed, floor_y)
		ComponentDrop.make(level, at, -1, twist_pick, Vector3.ZERO)
		info["twists"].append(twist_pick)
		placed.append(at)

	# One heart container sticker.
	var heart_at := _open_spot(zones, placed, floor_y)
	HeartContainer.make(level, heart_at)
	info["heart_container"] = 1
	placed.append(heart_at)

	# One rare shield sticker, as rare as the heart container.
	var shield_at := _open_spot(zones, placed, floor_y)
	ShieldSticker.make(level, shield_at)
	info["shield_sticker"] = 1
	placed.append(shield_at)

	# On a 50% roll, one potion bottle.
	if SeedRNG.chance(POTION_CHANCE):
		var bottle_at := _open_spot(zones, placed, floor_y)
		PotionBottle.make(level, bottle_at)
		info["potion"] = 1
		placed.append(bottle_at)

	return info


static func scatter(level: Node3D, zones: Array, count: int, build: Callable) -> Array[Vector3]:
	## Places extra props at random clear spots in the level's scatter zones, so each
	## run gives a different layout. Each prop sits at least SCATTER_GAP from the
	## others and SCATTER_MARGIN inside a zone edge. `build.call(at, i)` makes the
	## prop at `at` (with y = 0) for fresh index `i`.
	var placed: Array[Vector3] = []
	if zones.is_empty():
		return placed
	for i in count:
		var at := Vector3.ZERO
		var found := false
		for _try in PLACE_TRIES:
			var zone: Rect2 = zones[SeedRNG.randi_range(0, zones.size() - 1)]
			var lo_x := zone.position.x + SCATTER_MARGIN
			var hi_x := zone.end.x - SCATTER_MARGIN
			var lo_z := zone.position.y + SCATTER_MARGIN
			var hi_z := zone.end.y - SCATTER_MARGIN
			if hi_x <= lo_x or hi_z <= lo_z:
				continue
			at = Vector3(SeedRNG.randf_range(lo_x, hi_x), 0.0, SeedRNG.randf_range(lo_z, hi_z))
			var clear := true
			for other in placed:
				if Vector2(at.x - other.x, at.z - other.z).length() < SCATTER_GAP:
					clear = false
					break
			if clear:
				found = true
				break
		if not found:
			var first: Rect2 = zones[0]
			at = Vector3(first.position.x + first.size.x * 0.5, 0.0,
				first.position.y + first.size.y * 0.5)
		placed.append(at)
		if build.is_valid():
			build.call(at, i)
	return placed


static func _open_spot(zones: Array, placed: Array[Vector3], floor_y: float) -> Vector3:
	## A random point in a random clear zone, clear of the finds already placed.
	for _try in PLACE_TRIES:
		var zone: Rect2 = zones[SeedRNG.randi_range(0, zones.size() - 1)]
		var lo_x := zone.position.x + ZONE_MARGIN
		var hi_x := zone.end.x - ZONE_MARGIN
		var lo_z := zone.position.y + ZONE_MARGIN
		var hi_z := zone.end.y - ZONE_MARGIN
		if hi_x <= lo_x or hi_z <= lo_z:
			continue
		var at := Vector3(SeedRNG.randf_range(lo_x, hi_x), floor_y, SeedRNG.randf_range(lo_z, hi_z))
		var clear := true
		for other in placed:
			if Vector2(at.x - other.x, at.z - other.z).length() < ITEM_GAP:
				clear = false
				break
		if clear:
			return at
	# A crowded room still gets its find: use the middle of the first zone.
	var first: Rect2 = zones[0]
	return Vector3(first.position.x + first.size.x * 0.5, floor_y,
		first.position.y + first.size.y * 0.5)
