class_name Destructible extends StaticBody3D
## §6 / §14.4. One script, many scenes. The material decides what breaks it, the hit
## point decides where the debris goes, and the prop is never freed — it is hidden,
## its collision is switched off, and it is flagged broken.

signal shattered

const BURN_INTERVAL := 0.4
const BURN_LIFE := 3.0
const BURN_SPREAD_RADIUS := 3.0
const MAX_BURN_DEPTH := 12
const FIRE_COLOUR := Color(0.96, 0.45, 0.18)
## A shelf prop does not smash where it stands. The cat's push tips it off the shelf,
## it falls and tumbles, and it breaks where it lands. That is the point of the shelf
## line, so it has to be something the player can see.
const FALL_GRAVITY := 16.0
const FALL_NUDGE := 2.0
const FALL_TUMBLE := 5.0
## A prop must fall at least this far to count as off the shelf. Without it a prop can
## land back on the wall or plank it was pushed from. On a low shelf the clearance
## shrinks to the height it has, so it can always reach the floor.
const FALL_CLEARANCE := 0.5
## The longest a prop may fall. A prop that has not found a floor by then breaks where
## it is, so no prop is left hanging in the air.
const FALL_MAX_TIME := 3.0

var material: int = SpellSpec.PropMaterial.PAPER
var hp := 10.0
var max_hp := 10.0
var size := Vector3.ONE
var colour := Color.WHITE
var broken := false
var softened := false
var high_shelf := false
var burning := false
var burn_depth := 0
var burn_timer := 0.0
var fire_time := 0.0
var loot_bonus := 0
var _clink_ms := 0
## True between a knock and the moment it lands and breaks.
var falling := false
var _fall_speed := Vector3.ZERO
var _fall_spin := Vector3.ZERO
## Height of its bottom when it left the shelf, and how long it has been falling.
var _fall_bottom := 0.0
var _fall_age := 0.0

var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _chunks := 4


static func make(parent: Node, pos: Vector3, p_material: int, p_size: Vector3, p_colour: Color, p_high: bool = false) -> Destructible:
	## pos is local to the parent, the same as Grey's builders, so a room can put a prop
	## inside a moved sub-root (a module cluster, the slide, the shed) and have it stay
	## there. Every caller with an unmoved parent passes world coordinates unchanged.
	var prop := Destructible.new()
	prop.material = p_material
	prop.size = p_size
	prop.colour = p_colour
	prop.high_shelf = p_high
	parent.add_child(prop)
	prop.position = pos
	return prop


func _ready() -> void:
	collision_layer = Grey.LAYER_WORLD
	collision_mask = 0
	add_to_group("breakable")
	if high_shelf:
		add_to_group("high_shelf")
	hp = SpellSpec.MATERIAL_HP[material]
	max_hp = hp

	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	add_child(_shape)

	_mesh = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh.mesh = mesh
	_mesh.material_override = Grey.mat(colour, false, 0.0, _surface())
	add_child(_mesh)

	_chunks = clampi(int(size.length() * 6.0), 3, 10)
	set_process(false)


func _surface() -> String:
	## The surface texture that suits the material, so wood props read as wood and
	## stone props as stone.
	match material:
		SpellSpec.PropMaterial.WOOD:
			return "wood"
		SpellSpec.PropMaterial.STONE:
			return "stone"
		SpellSpec.PropMaterial.METAL:
			return "metal"
		_:
			return "grain"


func take_hit(info: DamageInfo) -> void:
	if broken or falling:
		return
	# A shelf prop belongs to the cat. Her knock goes through knock_down, so any hit
	# that arrives here is the player's, a goblin's or a fire's: it does nothing.
	if high_shelf:
		_shelf_bump(info)
		return
	var carrier := SpellSpec.Carrier.PINCH
	var twist := SpellSpec.Twist.NONE
	if info.spell != null:
		carrier = info.spell.carrier
		twist = info.spell.twist

	var multiplier := ReactionTable.prop_multiplier(material, info.element, carrier, twist, softened)
	if multiplier <= 0.0:
		if ReactionTable.prop_immune(material, info.element):
			_immune_bump(info)
		return
	if material == SpellSpec.PropMaterial.METAL and info.element == SpellSpec.Glitter.YELLOW and not GameState.metal_hint_shown:
		GameState.metal_hint_shown = true
		GameState.toast.emit("Yellow is strong against metal!")

	if ReactionTable.prop_softens(material, info.element):
		var was_soft := softened
		softened = true
		_mesh.material_override = Grey.mat(colour.darkened(0.25), false, 0.0, _surface())
		if not was_soft and not GameState.soften_hint_shown:
			GameState.soften_hint_shown = true
			GameState.toast.emit("Green softens stone!")

	if ReactionTable.prop_ignites(material, info.element) and not burning:
		ignite(burn_depth)
		if not GameState.red_fire_hint_shown:
			GameState.red_fire_hint_shown = true
			GameState.toast.emit("Red sets paper and wood on fire!")

	# Instant rules, straight from the material table (§6.4).
	if material == SpellSpec.PropMaterial.GLASS and info.element == SpellSpec.Glitter.BLUE:
		_break(info)
		return
	if material == SpellSpec.PropMaterial.PAPER and info.element == SpellSpec.Glitter.RED:
		_break(info)
		return

	var damage: float = info.amount * multiplier
	hp -= damage

	if hp <= 0.0:
		_break(info)


func _shelf_bump(info: DamageInfo) -> void:
	## A hit on a shelf prop does nothing, so it needs a clink, a spark and one hint.
	## Without them a cast at the shelf line looks broken. Fire and the cat do not
	## come through here.
	var point := global_position + Vector3.UP * size.y * 0.5
	if info != null and info.point != Vector3.ZERO:
		point = info.point
	var now := Time.get_ticks_msec()
	if now - _clink_ms >= 90:
		_clink_ms = now
		DestructionManager.clink(point)
	DestructionManager.spawn_flash(point, Color(0.92, 0.90, 0.82), 0.13)
	if not GameState.shelf_hint_shown:
		GameState.shelf_hint_shown = true
		GameState.toast.emit("Only %s can reach those." % Names.cat)


func _immune_bump(info: DamageInfo) -> void:
	## A hit on a material that ignores the element does nothing. Give it a clink, a
	## small flash and one hint, so the cast does not look broken.
	var point := global_position + Vector3.UP * size.y * 0.5
	if info != null and info.point != Vector3.ZERO:
		point = info.point
	var now := Time.get_ticks_msec()
	if now - _clink_ms >= 90:
		_clink_ms = now
		DestructionManager.clink(point)
		DestructionManager.spawn_flash(point, Color(0.65, 0.85, 1.0), 0.13)
	if info.element == SpellSpec.Glitter.BLUE and not GameState.blue_immune_hint_shown:
		GameState.blue_immune_hint_shown = true
		GameState.toast.emit("Blue cannot break metal or stone.")


func ignite(depth: int = 0) -> void:
	if broken or burning or high_shelf:
		return
	# Only paper and wood are flammable. A fire never catches on metal, stone, glass
	# or ceramic.
	if not ReactionTable.prop_ignites(material, SpellSpec.Glitter.RED):
		return
	burning = true
	burn_depth = maxi(depth, burn_depth)
	burn_timer = 0.0
	fire_time = BURN_LIFE
	_mesh.material_override = Grey.mat(FIRE_COLOUR, false, 0.9)
	set_process(true)
	DestructionManager.burn(global_position + Vector3.UP * size.y * 0.5)
	DestructionManager.spawn_flash(global_position + Vector3.UP * size.y * 0.5, FIRE_COLOUR, size.length() * 0.2)


func _process(delta: float) -> void:
	if falling:
		_fall(delta)
		return
	if not burning or broken:
		return
	fire_time -= delta
	burn_timer -= delta
	if burn_timer <= 0.0:
		burn_timer = BURN_INTERVAL
		hp -= 6.0
		_spread_fire()
		if hp <= 0.0:
			_break(null)
			return
	if fire_time <= 0.0:
		_break(null)


func _spread_fire() -> void:
	if burn_depth >= MAX_BURN_DEPTH:
		return
	var shape := SphereShape3D.new()
	shape.radius = BURN_SPREAD_RADIUS
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position)
	params.collision_mask = Grey.LAYER_WORLD
	params.collide_with_bodies = true
	var results := get_world_3d().direct_space_state.intersect_shape(params, 24)
	for result in results:
		var other: Object = result.get("collider")
		if other == null or other == self:
			continue
		if other.has_method("ignite"):
			var prop := other as Destructible
			var was_lit := prop != null and (prop.burning or prop.broken)
			other.call("ignite", burn_depth + 1)
			if prop != null and not was_lit and prop.burning and not GameState.fire_spread_hint_shown:
				GameState.fire_spread_hint_shown = true
				GameState.toast.emit("Fire spreads to nearby paper and wood!")


func _break(info: DamageInfo) -> void:
	if broken:
		return
	broken = true
	falling = false
	burning = false
	set_process(false)
	collision_layer = 0
	collision_mask = 0
	_mesh.visible = false
	_shape.set_deferred("disabled", true)
	remove_from_group("breakable")
	remove_from_group("high_shelf")

	var from_cat := info != null and info.from_cat
	var power := 1.0
	if from_cat:
		power = 1.4
	DestructionManager.spawn_debris(global_position, colour, _chunks + loot_bonus, power)
	DestructionManager.drop_loot(global_position, material, from_cat)
	# A break reads as heavy: time stops for a moment and the view takes a small kick.
	DestructionManager.impact(global_position, 1.3 if from_cat else 1.0)
	# Each material has its own noise: ceramic rings and shatters, wood knocks, paper
	# rustles, glass tinkles, metal clangs, stone rumbles and a cursed prop hums down.
	match material:
		SpellSpec.PropMaterial.CERAMIC:
			DestructionManager.shatter(global_position)
		SpellSpec.PropMaterial.WOOD:
			DestructionManager.thunk(global_position)
		SpellSpec.PropMaterial.PAPER:
			DestructionManager.rustle(global_position)
		SpellSpec.PropMaterial.GLASS:
			DestructionManager.glass_break(global_position)
		SpellSpec.PropMaterial.METAL:
			DestructionManager.clank(global_position)
		SpellSpec.PropMaterial.STONE:
			DestructionManager.crumble(global_position)
		SpellSpec.PropMaterial.CURSED:
			DestructionManager.curse(global_position)
	GameState.note_prop_broken()
	shattered.emit()


func knock_down(push: Vector3 = Vector3.ZERO) -> void:
	## The cat pushes a shelf prop off. It pays two components instead of one (§4.2),
	## but only once it has fallen and hit something: she sees it go over the edge.
	if broken or falling:
		return
	falling = true
	remove_from_group("high_shelf")
	_fall_bottom = global_position.y - size.y * 0.5
	_fall_age = 0.0
	var dir := Vector3(push.x, 0.0, push.z)
	if dir.length_squared() < 0.01:
		dir = Vector3(SeedRNG.randf_range(-1.0, 1.0), 0.0, SeedRNG.randf_range(-1.0, 1.0))
	dir = dir.normalized()
	_fall_speed = dir * FALL_NUDGE + Vector3.UP * 0.4
	_fall_spin = Vector3(
		SeedRNG.randf_range(-1.0, 1.0),
		SeedRNG.randf_range(-1.0, 1.0),
		SeedRNG.randf_range(-1.0, 1.0)) * FALL_TUMBLE
	set_process(true)


func _fall(delta: float) -> void:
	_fall_age += delta
	_fall_speed.y -= FALL_GRAVITY * delta
	global_position += _fall_speed * delta
	rotation += _fall_spin * delta
	var bottom := global_position.y - size.y * 0.5
	var floor_y := _ground_below()
	# A surface within the clearance of where it started is the shelf it came off, so
	# keep falling past it. The clearance shrinks on a low shelf, so that prop still
	# reaches the floor.
	var cleared := floor_y <= _fall_bottom - minf(FALL_CLEARANCE, _fall_bottom)
	if cleared and bottom <= floor_y + 0.01:
		global_position.y = floor_y + size.y * 0.5
		_land()
		return
	if _fall_age >= FALL_MAX_TIME:
		_land()


func _land() -> void:
	falling = false
	var info := DamageInfo.new()
	info.from_cat = true
	info.element = SpellSpec.Glitter.SILVER
	info.amount = max_hp
	info.point = global_position
	_break(info)


func _ground_below() -> float:
	## The first solid thing under the prop, not counting the prop itself.
	var from := global_position
	var query := PhysicsRayQueryParameters3D.create(
		from, from + Vector3.DOWN * 60.0, Grey.LAYER_WORLD, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	return hit.position.y


func is_high_shelf() -> bool:
	return high_shelf and not broken and not falling
