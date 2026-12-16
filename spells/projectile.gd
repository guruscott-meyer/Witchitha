class_name Projectile extends Area3D
## §14.2: an Area3D with no physics body, moved by hand each physics frame with a
## raycast from the previous position to the next. Tunnel-proof, cheap, deterministic,
## and the raycast is also where bouncing is resolved.

const HIT_MASK := Grey.LAYER_WORLD | Grey.LAYER_MONSTER
## How far a beanbag can come off a surface from the mirror line, in radians.
const BOUNCE_SCATTER := deg_to_rad(55.0)
## The whole spread of a Split spray, in radians. The children fan out in front of
## the impact point, inside this arc, not in every direction.
const SPLIT_ARC := deg_to_rad(85.0)

var data: SpellData
var velocity := Vector3.ZERO
var life_left := 0.0
var bounces_left := 0
var split_depth := 0
var fuse_left := 0.0
var active := false

var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _damage_bonus := 0.0
var _bounces_done := 0
var _stuck := false
var _became_floor := false
var _damage_scale := 1.0
## Yo-yo state: the hand it came from, when it turns, and what it hit on this pass.
var _home := Vector3.ZERO
var _return_time_left := 0.0
var _returning_home := false
var _pass_hits := {}
## Targets this shot has already gone through, and how many it has left.
var _pierce_hits := {}
var _pierces_done := 0
var _string: MeshInstance3D
## The trail: a small cloud of the spell's own colour, left behind along the flight.
var _trail: GPUParticles3D


func _ready() -> void:
	monitoring = false
	monitorable = false
	collision_layer = 0
	collision_mask = 0
	_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.12
	_shape.shape = sphere
	add_child(_shape)
	_mesh = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
	m.radial_segments = 8
	m.rings = 4
	_mesh.mesh = m
	_mesh.visible = false
	add_child(_mesh)
	# The yo-yo string is drawn in world space, so it ignores the thrower's motion.
	_string = MeshInstance3D.new()
	_string.mesh = ImmediateMesh.new()
	_string.material_override = Grey.mat(Color(0.95, 0.93, 0.86), true, 0.4)
	_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_string.top_level = true
	_string.visible = false
	add_child(_string)
	# The trail hangs where the shot has been, not on the shot, so it reads as a line of
	# glitter rather than a halo round the ball.
	_trail = Grey.glitter_cloud(self, Color.WHITE, 40, 0.06, 0.035, 0.3, false)
	_trail.preprocess = 0.0
	# Emit every frame, not thirty times a second: a shot moves a metre between those
	# steps, which left gaps in the trail.
	_trail.fixed_fps = 0
	_trail.emitting = false
	visible = false
	set_physics_process(false)


func launch(p_data: SpellData, origin: Vector3, dir: Vector3, p_split_depth: int = 0, p_damage_scale: float = 1.0) -> void:
	data = p_data
	split_depth = p_split_depth
	global_position = origin
	# A lofted shot brings its own velocity, aimed to arrive on the target.
	if data.aim_velocity.length_squared() > 0.0:
		velocity = data.aim_velocity
	else:
		velocity = dir.normalized() * data.speed
	life_left = data.lifetime
	bounces_left = data.bounces
	_damage_bonus = 0.0
	_bounces_done = 0
	fuse_left = data.fuse
	_stuck = false
	_became_floor = false
	_home = origin
	_return_time_left = data.return_time
	_returning_home = false
	_pass_hits.clear()
	_pierce_hits.clear()
	_pierces_done = 0
	if _string != null:
		_string.visible = data.returning
		if data.returning:
			_string.material_override = Grey.mat(data.element_colour().lightened(0.35), true, 0.5)
	active = true

	var radius: float = data.radius * data.scale
	_shape.shape.radius = radius
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	_mesh.mesh = mesh
	_mesh.material_override = Grey.mat(data.element_colour(), false, 1.6)
	_mesh.visible = true
	if _trail != null:
		if data.carrier == SpellSpec.Carrier.ALPHABET_SOUP:
			# The soup letters fly clean: no glitter particle trail behind the glyphs.
			_trail.emitting = false
		else:
			Grey.tint_cloud(_trail, data.element_colour())
			# A pooled shot keeps the specks of its last flight until it restarts.
			_trail.restart()
			_trail.emitting = true
	visible = true
	_damage_scale = p_damage_scale
	set_physics_process(true)


func deactivate() -> void:
	active = false
	visible = false
	_mesh.visible = false
	if _string != null:
		_string.visible = false
		(_string.mesh as ImmediateMesh).clear_surfaces()
	if _trail != null:
		_trail.emitting = false
	set_physics_process(false)
	ProjectilePool.release(self)


func _physics_process(delta: float) -> void:
	if not active:
		return

	life_left -= delta
	fuse_left -= delta

	if data.fuse > 0.0 and fuse_left <= 0.0:
		_detonate(global_position, null, Vector3.ZERO)
		return
	if life_left <= 0.0:
		if data.blast_radius > 0.0:
			_detonate(global_position, null, Vector3.ZERO)
		else:
			deactivate()
		return

	if data.returning:
		if not _returning_home:
			_return_time_left -= delta
			if _return_time_left <= 0.0:
				_begin_return()
		elif global_position.distance_to(_home) < 0.45:
			deactivate()
			return
	_draw_string()

	if data.gravity > 0.0:
		velocity.y -= data.gravity * delta

	if data.homing_rate > 0.0 and not _returning_home:
		_apply_homing(delta)

	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, HIT_MASK)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		global_position = next
		return

	var collider: Object = hit.get("collider")
	var point: Vector3 = hit.get("position", next)
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	_on_hit(collider, point, normal)


func _apply_homing(delta: float) -> void:
	var target := _nearest_monster(global_position, 22.0, [])
	if target == null:
		return
	var want := (target.global_position + Vector3.UP * 0.3 - global_position).normalized()
	var have := velocity.normalized()
	var angle := have.angle_to(want)
	if angle < 0.01:
		return
	var step := minf(data.homing_rate * delta, angle)
	var axis := have.cross(want)
	if axis.length_squared() < 0.0001:
		return
	axis = axis.normalized()
	velocity = velocity.rotated(axis, step)


func _on_hit(collider: Object, point: Vector3, normal: Vector3) -> void:
	if data.returning:
		_yoyo_hit(collider, point, normal)
		return

	# Salt shot carries on through a target and into the one behind it.
	if data.pierce > 0 and collider != null and collider.has_method("take_hit"):
		if not _pierce_hits.has(collider.get_instance_id()) and _pierces_done < data.pierce:
			_pierce_hits[collider.get_instance_id()] = true
			_pierces_done += 1
			var more := _pierces_done < data.pierce
			_deal_direct(collider, point, normal, more)
			if more:
				# Step out of the body so the next ray leaves it, on the same line.
				global_position = point + velocity.normalized() * 0.06
			return
		if _pierce_hits.has(collider.get_instance_id()):
			# Already struck: keep the line, but do not hit the same body twice.
			global_position = point + velocity.normalized() * 0.06
			return

	# Lobbed: explodes on every surface it hits, same blast each time (§5.3).
	if data.bounce_mode == SpellSpec.BounceMode.EXPLODE_EACH:
		var more := bounces_left > 0
		_detonate(point, collider, normal, more)
		if not more:
			return
		bounces_left -= 1
		_bounces_done += 1
		velocity = scatter_bounce(velocity, normal) * 0.7
		global_position = point + normal * 0.12
		return

	# Bolt and burst: ricochet with a small damage bonus per bounce.
	if data.bounce_mode == SpellSpec.BounceMode.RICOCHET and bounces_left > 0:
		var hit_amount: float = (data.damage * (1.0 + _damage_bonus)) * _damage_scale
		_hit_target(collider, hit_amount, point, normal)
		_spawn_impact_flash(point, 0.3)
		velocity = velocity.bounce(normal) * 0.92
		bounces_left -= 1
		_bounces_done += 1
		_damage_bonus += data.bounce_damage_bonus
		global_position = point + normal * 0.08
		return

	if data.blast_radius > 0.0:
		_detonate(point, collider, normal)
		return

	_deal_direct(collider, point, normal)


static func scatter_bounce(velocity: Vector3, normal: Vector3) -> Vector3:
	## A beanbag comes off a surface in a new random direction, not on the mirror
	## line, so it never repeats the same path twice. The speed is kept.
	var speed := velocity.length()
	if speed <= 0.0:
		return normal * 0.1
	var dir := velocity.bounce(normal).normalized()
	var axis := Vector3(
		SeedRNG.randf_range(-1.0, 1.0),
		SeedRNG.randf_range(-1.0, 1.0),
		SeedRNG.randf_range(-1.0, 1.0))
	if axis.length_squared() < 0.01:
		axis = Vector3.UP
	var turn := SeedRNG.randf_range(-BOUNCE_SCATTER, BOUNCE_SCATTER)
	dir = dir.rotated(axis.normalized(), turn)
	# Never send it back into the surface: keep a little push away from it.
	var lift := dir.dot(normal)
	if lift < 0.25:
		dir = (dir + normal * (0.25 - lift)).normalized()
	return dir * speed


func _deal_direct(collider: Object, point: Vector3, normal: Vector3, keep_alive: bool = false) -> void:
	if collider == null:
		deactivate()
		return
	var amount: float = (data.damage * (1.0 + _damage_bonus)) * _damage_scale
	_hit_target(collider, amount, point, normal)
	_spawn_impact_flash(point, 0.5)
	if data.chain_jumps > 0:
		_chain(point, collider)
	if data.split_count > 0 and split_depth < 2:
		_split(point, normal)
	if data.sticky_time > 0.0:
		StickyZone.spawn(get_parent(), point, data)
	if not keep_alive:
		deactivate()


func _yoyo_hit(collider: Object, point: Vector3, normal: Vector3) -> void:
	## A body takes one hit on the way out and one on the way back. The string is
	## clear, so the yo-yo flies through it and keeps going.
	if collider != null and collider.has_method("take_hit"):
		var id := collider.get_instance_id()
		if _pass_hits.has(id):
			# Already hit on this pass: keep going, but step past the face or the next
			# ray meets the same face again and the yo-yo stops dead.
			global_position = point + velocity.normalized() * 0.05
			return
		_pass_hits[id] = true
		_deal_direct(collider, point, normal, true)
		global_position = point + velocity.normalized() * 0.05
		return
	if _returning_home:
		deactivate()
		return
	# A wall ends the run out, unless the Bounce twist sends it off at an angle.
	if data.bounce_mode == SpellSpec.BounceMode.RICOCHET and bounces_left > 0:
		bounces_left -= 1
		_damage_bonus += data.bounce_damage_bonus
		DestructionManager.bounce(point)
		velocity = velocity.bounce(normal) * 0.92
		global_position = point + normal * 0.08
		return
	# Back off the wall first, or the return ray starts inside it and dies at once.
	global_position = point - velocity.normalized() * 0.12
	_begin_return()


func _begin_return() -> void:
	_returning_home = true
	_pass_hits.clear()
	var to_home := _home - global_position
	if to_home.length_squared() < 0.01:
		deactivate()
		return
	velocity = to_home.normalized() * data.return_speed


func _draw_string() -> void:
	if _string == null:
		return
	var mesh := _string.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if not active or not data.returning:
		_string.visible = false
		return
	_string.visible = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, _string.material_override)
	mesh.surface_add_vertex(_home)
	mesh.surface_add_vertex(global_position)
	mesh.surface_end()


func _detonate(point: Vector3, direct: Object, normal: Vector3, keep_alive: bool = false) -> void:
	if direct != null:
		var direct_amount: float = (data.damage * (1.0 + _damage_bonus)) * _damage_scale
		_hit_target(direct, direct_amount, point, normal)

	var radius: float = maxf(data.blast_radius, 0.5)
	var shape := SphereShape3D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), point)
	params.collision_mask = Grey.LAYER_MONSTER | Grey.LAYER_WORLD
	params.collide_with_bodies = true
	var results := get_world_3d().direct_space_state.intersect_shape(params, 48)
	var seen: Array = []
	for result in results:
		var collider: Object = result.get("collider")
		if collider == null or collider == direct or collider in seen:
			continue
		seen.append(collider)
		var node := collider as Node3D
		var dist := 0.0
		if node != null:
			dist = point.distance_to(node.global_position)
		var falloff := clampf(1.0 - dist / (radius * 1.4), 0.45, 1.0)
		var amount: float = data.splash_damage * falloff * _damage_scale
		var away := Vector3.ZERO
		if node != null:
			away = (node.global_position - point).normalized()
		_hit_target(collider, amount, point, away)

	if data.sticky_time > 0.0:
		StickyZone.spawn(get_parent(), point, data)
	if data.chain_jumps > 0:
		_chain(point, direct)
	if data.split_count > 0 and split_depth < 2:
		_split(point, Vector3.UP)
	_spawn_impact_flash(point, radius)
	if not keep_alive:
		deactivate()


func _hit_target(collider: Object, amount: float, point: Vector3, normal: Vector3) -> void:
	if collider == null:
		return
	if not collider.has_method("take_hit"):
		return
	var info := DamageInfo.make(amount, data.element, point, self, data)
	if velocity.length_squared() > 0.01:
		info.direction = velocity.normalized()
	info.impulse = (normal if normal.length_squared() > 0.01 else Vector3.UP) * clampf(amount * 0.6, 0.0, 30.0)
	collider.take_hit(info)


func _chain(point: Vector3, exclude: Object) -> void:
	var jumps := data.chain_jumps
	var seen: Array = [exclude]
	var from := point
	for i in jumps:
		var target := _nearest_monster(from, 6.0, seen)
		if target == null:
			break
		seen.append(target)
		var info := DamageInfo.make(data.damage * 0.6 * _damage_scale, data.element, target.global_position, self, data)
		info.direction = (target.global_position - from).normalized()
		target.take_hit(info)
		DestructionManager.spawn_zap(from, target.global_position + Vector3.UP * 0.3)
		from = target.global_position + Vector3.UP * 0.3


func _split(point: Vector3, normal: Vector3) -> void:
	## The children fan out in front of the impact, inside an 85 degree arc. The old
	## random push sent salt over her own shoulder as often as at the target.
	var forward := velocity.normalized()
	if forward.length_squared() < 0.01:
		forward = normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	# Carry on through the impact rather than back into the surface it hit.
	if normal.length_squared() > 0.01 and forward.dot(normal) < 0.0:
		forward = forward.bounce(normal).normalized()
	var side := forward.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = forward.cross(Vector3.RIGHT)
	side = side.normalized()
	var up := side.cross(forward).normalized()
	var half := SPLIT_ARC * 0.5
	for i in data.split_count:
		var child := ProjectilePool.acquire()
		if child == null:
			return
		# Evenly across the arc, with a little roll, so it reads as a spray.
		var t := 0.5
		if data.split_count > 1:
			t = float(i) / float(data.split_count - 1)
		var angle := clampf(lerpf(-half, half, t) + SeedRNG.randf_range(-0.1, 0.1), -half, half)
		var dir := forward.rotated(up, angle).rotated(forward, SeedRNG.randf_range(-0.18, 0.18))
		# Never send one into the surface it just came off.
		if normal.length_squared() > 0.01 and dir.dot(normal) < 0.0:
			dir = dir.bounce(normal)
		var scaled := data.duplicate_data()
		scaled.damage = data.damage / 3.0
		scaled.splash_damage = data.splash_damage / 3.0
		scaled.split_count = 0
		# The children spray from the impact, not from the aim she started with.
		scaled.aim_velocity = Vector3.ZERO
		child.launch(scaled, point, dir, split_depth + 1, _damage_scale)


func _spawn_impact_flash(point: Vector3, radius: float) -> void:
	DestructionManager.spawn_flash(point, data.element_colour(), maxf(radius, 0.35))
	DestructionManager.spell_hit(point)


func _nearest_monster(from: Vector3, max_dist: float, exclude: Array) -> Node3D:
	var best: Node3D = null
	var best_dist := max_dist
	for node in get_tree().get_nodes_in_group("monster"):
		if node in exclude:
			continue
		var body := node as Node3D
		if body == null or body.is_queued_for_deletion():
			continue
		var d := from.distance_to(body.global_position)
		if d < best_dist:
			best_dist = d
			best = body
	return best
