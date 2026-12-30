class_name ComponentDrop extends Pickup
## §5.5: a sticker is a thing on the floor. Breaking a prop throws it out, it tumbles,
## bounces off the floor and whatever it hits, and it is only hers once she has walked
## over it. The flight stops as soon as it has lost its bounce, and from there it is an
## ordinary pickup: bob, magnet, pop.
##
## Every sticker is one copy. A duplicate is just as useful: a sticker stuck in her
## book can be covered up by a new one, and the old one is gone for good.

const CARRIER_COLOURS := [
	Color(0.98, 0.97, 0.92),
	Color(0.95, 0.72, 0.32),
	Color(0.86, 0.42, 0.48),
	Color(0.45, 0.78, 0.92),
	Color(0.94, 0.55, 0.72),
	Color(0.66, 0.82, 0.40),
]
const TWIST_TINT := Color(0.98, 0.85, 0.35)

const GRAVITY := 17.0
## How far above the surface the middle of a resting drop sits.
const REST_HEIGHT := 0.17
const BOUNCE := 0.42
const FLOOR_FRICTION := 0.62
## Below this downward speed it stops bouncing and settles instead of jittering.
const MIN_BOUNCE := 1.1
const SPARE_GLITTER := 2

## The picture on a sticker in the world. It is a flat 2D picture, so it always turns to
## face the camera, and a white sheet sits behind it so a cut-out drawing still reads
## against a wooden shelf.
const CARD_SIZE := 0.42
const CARD_Y := 0.16
const PAPER_MARGIN := 0.07

var carrier: int = SpellSpec.Carrier.PINCH
## -1 means "a carrier"; any other value is the twist this drop carries instead.
var twist: int = -1
## -1 means "not glitter"; any other value is the glitter colour sticker it carries.
var colour: int = -1

var _velocity := Vector3.ZERO
var _flying := false
var _started := false
var _spawn := Vector3.ZERO


static func make(parent: Node, pos: Vector3, p_carrier: int, p_twist: int, p_velocity: Vector3, p_colour: int = -1) -> ComponentDrop:
	var drop := ComponentDrop.new()
	drop.carrier = p_carrier
	drop.twist = p_twist
	drop.colour = p_colour
	drop._velocity = p_velocity
	drop._flying = p_velocity.length_squared() > 0.01
	parent.add_child(drop)
	drop.global_position = pos
	return drop


func _ready() -> void:
	add_to_group("component_drop")
	super._ready()


func _process(delta: float) -> void:
	if _flying:
		_fly(delta)
		return
	super._process(delta)


func is_flying() -> bool:
	return _flying


func can_be_carried() -> bool:
	## A sticker still tumbling through the air is not hers to take yet.
	return not _flying and super.can_be_carried()


func _fly(delta: float) -> void:
	if _collecting:
		return
	if not _started:
		_started = true
		_spawn = global_position

	_velocity.y -= GRAVITY * delta
	global_position += _velocity * delta
	rotation += Vector3(_velocity.z, 0.6, -_velocity.x) * delta * 1.6

	# A drop caught mid-bounce is still caught: walk into it and it is yours.
	var player := _player_node()
	if player != null:
		var reach := player.global_position + Vector3.UP * REACH_HEIGHT
		if reach.distance_to(global_position) <= RADIUS + 0.25:
			_collect()
			return

	var floor_hit := _probe(Vector3.DOWN, REST_HEIGHT + 0.6)
	if not floor_hit.is_empty() and global_position.y <= floor_hit.position.y + REST_HEIGHT:
		global_position.y = floor_hit.position.y + REST_HEIGHT
		if _velocity.y < -MIN_BOUNCE:
			# The bounce is not a perfect mirror: it loses height, skids, and picks up a
			# little sideways kick so two drops never stack on the same spot.
			_velocity.y = -_velocity.y * BOUNCE
			_velocity.x = _velocity.x * FLOOR_FRICTION + SeedRNG.randf_range(-0.8, 0.8)
			_velocity.z = _velocity.z * FLOOR_FRICTION + SeedRNG.randf_range(-0.8, 0.8)
		else:
			_settle()
			return

	var side := Vector3(_velocity.x, 0.0, _velocity.z)
	if side.length_squared() > 0.0004:
		var wall_hit := _probe(side.normalized(), RADIUS + side.length() * delta)
		if not wall_hit.is_empty():
			var normal: Vector3 = wall_hit.normal
			normal.y = 0.0
			if normal.length_squared() > 0.0001:
				_velocity = _velocity.bounce(normal.normalized()) * 0.55

	# Thrown off an edge: put it back over the floor rather than losing it to the void.
	if global_position.y < -8.0:
		global_position = _spawn + Vector3.UP * 3.0
		_velocity = Vector3(0.0, 0.0, 0.0)


func _settle() -> void:
	_flying = false
	_velocity = Vector3.ZERO
	rotation.x = 0.0
	rotation.z = 0.0


func _probe(direction: Vector3, distance: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(
		global_position, global_position + direction * distance, Grey.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _build_visual() -> void:
	# The floor sticker shows the same picture as the one in her book. A sticker never
	# carries a word, so there is no label here.
	var kind := SpellSticker.Kind.CARRIER
	var value: int = carrier
	if colour >= 0:
		kind = SpellSticker.Kind.GLITTER
		value = colour
	elif twist >= 0:
		kind = SpellSticker.Kind.TWIST
		value = twist
	_sticker_card(kind, value)


func _sticker_card(kind: int, value: int) -> void:
	var tex := SpellSticker.art_texture(kind, value)
	if tex == null:
		return
	# Two flat pictures: a white paper sheet, and the sticker itself a little in front of
	# it. Both are billboards, so the picture is never seen edge on and never mirrored.
	var paper := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(CARD_SIZE + PAPER_MARGIN, CARD_SIZE + PAPER_MARGIN)
	paper.mesh = sheet
	var back := StandardMaterial3D.new()
	back.albedo_color = Color(0.99, 0.98, 0.94)
	back.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back.cull_mode = BaseMaterial3D.CULL_DISABLED
	back.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	paper.material_override = back
	paper.position = Vector3(0.0, CARD_Y, -0.006)
	add_child(paper)

	var face := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(CARD_SIZE, CARD_SIZE)
	face.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	face.material_override = mat
	face.position = Vector3(0.0, CARD_Y, 0.0)
	add_child(face)


func _grant() -> String:
	var kind := ComponentPocket.KIND_CARRIER
	var value: int = carrier
	var label: String = SpellSpec.carrier_name(value)
	if colour >= 0:
		kind = ComponentPocket.KIND_GLITTER
		value = colour
		label = SpellSpec.glitter_name(value) + " glitter"
	elif twist >= 0:
		kind = ComponentPocket.KIND_TWIST
		value = twist
		label = SpellSpec.twist_name(value)
	if not ComponentPocket.is_available(kind, value):
		# A sticker this chapter cannot give still pays glitter, never nothing.
		var spare_colour := GlitterPouch.loot_colour()
		GlitterPouch.add(spare_colour, SPARE_GLITTER)
		return "A spare %s — %d %s instead" % [label, SPARE_GLITTER, SpellSpec.glitter_name(spare_colour)]
	if ComponentPocket.add_sticker(kind, value):
		# A sticker she has never held opens the book at once. A heart never does.
		GameState.new_sticker_found.emit(kind, value)
		return "Found a sticker: %s" % label
	return "Another %s sticker" % label


func _sound_kind() -> String:
	return "sticker"


func _flash_colour() -> Color:
	if colour >= 0:
		return SpellSpec.glitter_colour(colour)
	if twist >= 0:
		return TWIST_TINT
	return CARRIER_COLOURS[clampi(carrier, 0, CARRIER_COLOURS.size() - 1)]
