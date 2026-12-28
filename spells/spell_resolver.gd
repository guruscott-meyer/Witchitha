class_name SpellResolver extends RefCounted
## §5.4: resolution order is always colour -> carrier -> twist, then one SpellData.
## No pair is ever illegal. Every twist applies to every family; where a family needs
## its own reading of a twist (Bounce especially) that is written here, once.

const BASE_DAMAGE := 4.0
const BEANBAG_GRAVITY := 26.0


static func resolve(glitter: int, carrier: int, twist: int) -> SpellData:
	var data := SpellData.new()
	data.element = clampi(glitter, 0, 5)
	data.carrier = clampi(carrier, 0, 5)
	data.twist = clampi(twist, 0, 8)
	data.paid_colour = data.element
	_apply_carrier(data)
	_apply_twist(data)
	data.glitter_cost = SpellSpec.SPELL_COST
	_spend_table(data)
	return data


static func resolve_bare(glitter: int) -> SpellData:
	var data := SpellData.new()
	data.element = clampi(glitter, 0, 5)
	data.is_bare = true
	data.count = 1
	data.damage = BASE_DAMAGE
	data.speed = 36.0
	data.lifetime = 1.2
	data.glitter_cost = SpellSpec.SPELL_COST
	data.components = []
	return data


static func _apply_carrier(data: SpellData) -> void:
	data.family = SpellSpec.CARRIER_FAMILY[data.carrier]
	match data.carrier:
		SpellSpec.Carrier.PINCH:
			data.count = 1
			# One quick bolt at a time, so a single shot is worth more than the others:
			# it is the fastest cast (see SpellCaster.PINCH_COOLDOWN).
			data.damage = 12.0
			data.speed = 34.0
			data.lifetime = 1.5
			data.radius = 0.09
			# A salt shot goes through what it meets and on into the next target.
			data.pierce = 2
		SpellSpec.Carrier.ALPHABET_SOUP:
			data.count = 7
			# One pellet is worth less than a Pinch shot: the glyph spreads the pellets,
			# so a goblin only meets a few of them and a measured can must land.
			data.damage = 8.0
			data.speed = 22.0
			data.lifetime = 1.6
			data.radius = 0.08
			data.letter = LetterGlyphs.random_letter()
			data.letter_points = LetterGlyphs.points(data.letter, data.count)
		SpellSpec.Carrier.BEANBAG:
			data.count = 1
			data.damage = 30.0
			data.splash_damage = 20.0
			data.blast_radius = 2.5
			# Thrown hard: a bag that falls for a whole flight needs the speed to carry it
			# out to where the goblins stand. See lob_direction for the loft that lands it.
			data.speed = 26.0
			data.gravity = BEANBAG_GRAVITY
			data.lifetime = 4.0
			data.radius = 0.16
		SpellSpec.Carrier.BUBBLE_SOLUTION:
			# No fuse: a bubble drifts until it hits something, then bursts. The long
			# lifetime only recycles one that never meets a thing.
			data.count = 6
			data.damage = 25.0
			data.blast_radius = 1.6
			data.splash_damage = 25.0
			data.speed = 5.5
			data.lifetime = 12.0
			data.radius = 0.14
			data.spread = 9.0
		SpellSpec.Carrier.RIBBON:
			data.count = 1
			data.damage = 10.0
			data.speed = 0.0
			data.lifetime = 0.4
			data.tether_time = 0.4
		SpellSpec.Carrier.YO_YO:
			# Out on the string and home again: a body in the line takes a hit each way.
			data.count = 1
			data.damage = 14.0
			data.speed = 20.0
			# The lifetime is only a safety cap: the string brings the yo-yo home.
			data.lifetime = 4.0
			data.radius = 0.10
			data.returning = true
			data.return_time = 0.45
			data.return_speed = 22.0
		_:
			data.count = 1
			data.damage = 6.0


static func _apply_twist(data: SpellData) -> void:
	match data.twist:
		SpellSpec.Twist.TOAD:
			data.toad = true
		SpellSpec.Twist.BOUNCE:
			# §5.3: every family resolves Bounce its own way.
			match data.family:
				SpellSpec.Family.LOBBED:
					data.bounce_mode = SpellSpec.BounceMode.EXPLODE_EACH
					data.bounces = 5
					data.bounce_damage_bonus = 0.0
				SpellSpec.Family.TETHER:
					data.bounce_mode = SpellSpec.BounceMode.REFLECT
					data.bounces = 2
				_:
					data.bounce_mode = SpellSpec.BounceMode.RICOCHET
					data.bounces = 3
					data.bounce_damage_bonus = 0.10
		SpellSpec.Twist.HOMING:
			data.homing_rate = deg_to_rad(60.0)
		SpellSpec.Twist.SPLIT:
			data.split_count = 3
		SpellSpec.Twist.CHAIN:
			data.chain_jumps = 2
		SpellSpec.Twist.STICKY:
			data.sticky_time = 3.0
		SpellSpec.Twist.BIG:
			data.scale = 1.8
			data.damage *= 1.5
			data.splash_damage *= 1.5
			data.speed *= 0.6
			data.blast_radius *= 1.25
			data.radius *= 1.8
			if data.returning:
				# A big yo-yo is slower both ways, with the same reach along the string.
				data.return_time /= 0.6
				data.return_speed *= 0.6
		SpellSpec.Twist.TWIN:
			data.twin = true
		_:
			pass


static func _spend_table(data: SpellData) -> void:
	# A carrier is one physical thing per cast; a twist is one physical thing; the
	# twist adds no glitter of its own.
	data.components.append(data.carrier)
	if data.twist != SpellSpec.Twist.NONE:
		data.components.append(data.twist)
		data.spent_twist = data.twist


static func lob_velocity(origin: Vector3, target: Vector3, gravity: float, min_speed: float) -> Vector3:
	## A lobbed spell falls, so a throw along the straight line lands short by the drop.
	## This returns the velocity that arrives on the target: the speed the distance needs,
	## never less than min_speed, then the low arc for that speed. The caster launches
	## with this and the preview draws it, so the two never disagree.
	var delta := target - origin
	var flat := Vector3(delta.x, 0.0, delta.z)
	var span := flat.length()
	if span < 0.05:
		var rise := delta.normalized() if delta.length_squared() > 0.0001 else Vector3.UP
		return rise * maxf(min_speed, 0.1)
	if gravity <= 0.0:
		return delta.normalized() * maxf(min_speed, 0.1)
	# The least speed that can reach the point, then a little over it.
	var least := sqrt(gravity * (delta.y + sqrt(delta.y * delta.y + span * span)))
	var speed := maxf(maxf(min_speed, least * 1.05), 0.1)
	var s2 := speed * speed
	var disc := s2 * s2 - gravity * (gravity * span * span + 2.0 * delta.y * s2)
	# Cannot happen above, but a fallback keeps the direction sane.
	var tan_angle := 1.0
	if disc >= 0.0:
		tan_angle = (s2 - sqrt(disc)) / (gravity * span)
	var angle := atan(tan_angle)
	var heading := flat / span
	return (heading * cos(angle) + Vector3.UP * sin(angle)) * speed


static func arc_points(origin: Vector3, velocity: Vector3, gravity: float, time: float, steps: int = 26) -> PackedVector3Array:
	## The preview and the beanbag share this integration, so they can never disagree
	## (§7.4). Returns a polyline in world space.
	var points := PackedVector3Array()
	for i in steps + 1:
		var t := time * float(i) / float(steps)
		points.append(origin + velocity * t + Vector3.DOWN * (0.5 * gravity * t * t))
	return points


static func flight_time_to_ground(origin: Vector3, velocity: Vector3, gravity: float, max_time: float = 4.0) -> float:
	## Solves origin.y + vy t - 0.5 g t^2 = 0, clamped so the preview always ends somewhere.
	if gravity <= 0.0:
		return max_time
	var a := -0.5 * gravity
	var b := velocity.y
	var c := origin.y
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return max_time
	var t := (-b - sqrt(disc)) / (2.0 * a)
	if t <= 0.01 or t > max_time:
		t = max_time
	return t
