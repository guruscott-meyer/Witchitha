class_name Pickup extends Area3D
## §5.5: everything she can pick up off the floor shares one feel. A cache bobs where it
## was left, it is pulled to her once she is close enough to notice it (running past is
## enough — she is 90 cm tall and crosses the playground at 4.5 m/s), and it pops when it
## is taken. Nothing is ever lost: whatever the pocket cannot hold spills as Silver while
## Silver is needed, and otherwise stays in the jar on the floor.
##
## Subclasses build their own greybox look in _build_visual() and return the toast line
## for what she actually gained from _grant().
##
## The cat may fetch a needed pickup: pick_up() holds it in her mouth (`held`) and
## set_down() puts it back on the floor.

signal collected

const RADIUS := 0.45
const MAGNET_RADIUS := 2.4
const MAGNET_ACCEL := 26.0
const MAGNET_MAX_SPEED := 9.0

## Anything stacked on top of the floor sits at this height, so a jar left on a table is
## still reachable by a 90 cm girl standing under it.
const REACH_HEIGHT := 0.45
const BOB_HEIGHT := 0.06
const BOB_SPEED := 1.6
const SPIN_SPEED := 0.9
const POP_TIME := 0.22
const TAKE_TIME := 0.16

## A locked pickup stays where it is put: the magnet cannot pull it and she cannot take
## it. The hallway shelf uses this, so the glitter is hers only after the cat knocks it
## down.
var locked := false

## True while the cat carries it in her mouth. The bob, the spin, the magnet and the
## player's reach all wait until she sets it down again.
var held := false

## A pickup _grant() cannot take in full sets this, so it stays on the floor instead of
## popping. A short pause stops the magnet from retrying it every frame.
const REFUSE_COOLDOWN := 1.6
var _refuse := false
var _refuse_timer := 0.0

## A shelf pickup is on its way down: it falls where the cat pushed it, then it is an
## ordinary pickup on the floor.
var _dropping := false
var _drop_speed := 0.0
var _drop_side := Vector3.ZERO

var _home := Vector3.ZERO
var _home_set := false
var _bob := 0.0
var _pull := Vector3.ZERO
var _collecting := false
var _player: Node3D


func _ready() -> void:
	add_to_group("pickup")
	collision_layer = Grey.LAYER_PICKUP
	collision_mask = Grey.LAYER_PLAYER
	# The magnet does the looking; the shape stays so a spell or a query can still find it.
	monitoring = false
	monitorable = true

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)

	_bob = SeedRNG.randf_range(0.0, TAU)
	_build_visual()

	# The pop: it was not here a moment ago, and now it is.
	scale = Vector3.ONE * 0.05
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _collecting or held:
		return
	if _dropping:
		_fall(delta)
		return
	if not _home_set:
		_home = global_position
		_home_set = true
	_bob += delta
	rotation.y += delta * SPIN_SPEED

	if locked:
		return
	if _refuse_timer > 0.0:
		_refuse_timer = maxf(_refuse_timer - delta, 0.0)
	else:
		var player := _player_node()
		if player != null:
			var target := player.global_position + Vector3.UP * REACH_HEIGHT
			var to := target - global_position
			var distance := to.length()
			if distance <= RADIUS + 0.25:
				_collect()
				return
			if distance < MAGNET_RADIUS:
				_pull = (_pull + to.normalized() * MAGNET_ACCEL * delta).limit_length(MAGNET_MAX_SPEED)
				global_position += _pull * delta
				return

	# Out of reach (or refused): settle back to where it was left, still bobbing.
	var rest := _home + Vector3.UP * sin(_bob * BOB_SPEED) * BOB_HEIGHT
	_pull = _pull.move_toward(Vector3.ZERO, MAGNET_ACCEL * delta)
	if _pull.length_squared() > 0.01:
		global_position += _pull * delta
	else:
		global_position = global_position.move_toward(rest, 3.5 * delta)


func place_at(point: Vector3) -> void:
	## Put a pickup down somewhere new. Its resting spot moves with it, so it does not
	## drift back to where it was.
	global_position = point
	_home = point
	_home_set = true
	_pull = Vector3.ZERO


func rest_position() -> Vector3:
	## Where the pickup rests on the floor, without the bob. The cat uses this to set
	## it down at the same height it lay at before she took it.
	return _home


func can_be_carried() -> bool:
	## True when the cat may pick it up and carry it: on the floor and not locked on a
	## shelf, already taken, falling, or in her mouth now.
	return is_inside_tree() and not locked and not _collecting and not _dropping and not held


func pick_up() -> void:
	## The cat takes it in her mouth. Nothing pulls it or moves it until she lets go.
	held = true
	_pull = Vector3.ZERO


func set_down(point: Vector3) -> void:
	## The cat lets it go on the floor. Its resting spot moves with it, so it stays
	## where she put it.
	held = false
	place_at(point)


func hold_on_shelf() -> void:
	## Put it up on a shelf, out of her reach. The cat is the only way it comes down.
	locked = true
	add_to_group("shelf_pickup")


func is_high_shelf() -> bool:
	## The cat asks this before she pushes, and the room asks it to tell when the shelf
	## is clear. It is true while the thing is still up there.
	return locked


func is_falling() -> bool:
	## True while a shelf pickup is still on its way down to the floor.
	return _dropping


func is_collected() -> bool:
	## True once this pickup has been taken, even while its pop is still playing.
	return _collecting


func collect_now() -> void:
	## Take it at once, wherever it is. The opening chapter uses this so a thing the
	## cat knocks down is picked up without making her walk to it.
	if locked or _collecting or held:
		return
	_dropping = false
	_home = global_position
	_home_set = true
	_collect()


func knock_down(push: Vector3) -> void:
	## The cat's paw. It leaves the shelf, falls to the floor and lands where the magnet
	## can take it.
	if not locked:
		return
	locked = false
	_dropping = true
	_drop_speed = 0.0
	_drop_side = Vector3(push.x, 0.0, push.z)
	if _drop_side.length_squared() > 0.01:
		_drop_side = _drop_side.normalized() * 1.2
	else:
		_drop_side = Vector3(1.0, 0.0, 0.0)
	_home_set = false


func _fall(delta: float) -> void:
	_drop_speed += 9.8 * delta
	global_position += _drop_side * delta
	global_position.y -= _drop_speed * delta
	rotation.x += delta * 3.5
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3,
		global_position - Vector3.UP * 3.0, Grey.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var floor_y := 0.0
	if not hit.is_empty():
		floor_y = hit.position.y
	if global_position.y > floor_y + REACH_HEIGHT:
		return
	global_position.y = floor_y + REACH_HEIGHT
	rotation.x = 0.0
	_dropping = false
	_home = global_position
	_home_set = true
	_pull = Vector3.ZERO


func _player_node() -> Node3D:
	if _player != null and is_instance_valid(_player) and _player.is_inside_tree():
		return _player
	_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


func _collect() -> void:
	if _collecting or locked:
		return
	_collecting = true
	_refuse = false
	var summary := _grant()
	if summary != "":
		GameState.toast.emit(summary)
	if _refuse:
		_refuse = false
		_collecting = false
		_refuse_timer = REFUSE_COOLDOWN
		global_position = _home
		_pull = Vector3.ZERO
		return
	set_process(false)
	DestructionManager.spawn_flash(global_position, _flash_colour(), 0.4)
	DestructionManager.pickup_sound(global_position, _sound_kind())
	collected.emit()

	# Hold the pop for a beat so the eye can follow it into the pocket.
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "global_position", global_position + Vector3.UP * 0.6, TAKE_TIME)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, TAKE_TIME)
	tween.chain().tween_callback(queue_free)


func _build_visual() -> void:
	pass


func _grant() -> String:
	return ""


func _flash_colour() -> Color:
	return Color(1.0, 0.95, 0.7)


func _sound_kind() -> String:
	## Which pickup sound this makes. A drop with its own feel names it here.
	return "pickup"
