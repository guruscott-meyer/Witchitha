class_name SpellData extends RefCounted
## The single resolved struct (§5.4). After this is built, gameplay code never looks at
## the individual components again — it only reads these final numbers.

var element: int = SpellSpec.Glitter.SILVER
var carrier: int = SpellSpec.Carrier.PINCH
var twist: int = SpellSpec.Twist.NONE
var family: int = SpellSpec.Family.BOLT

var count: int = 1
var damage: float = 4.0
var splash_damage: float = 0.0
var blast_radius: float = 0.0
var speed: float = 34.0
var lifetime: float = 1.5
var gravity: float = 0.0
var spread: float = 0.0
var scale: float = 1.0
var fuse: float = 0.0
var radius: float = 0.10

## A lobbed shot can carry its own velocity: the arc that arrives on the locked target.
## Zero means "fly along the launch direction at speed".
var aim_velocity := Vector3.ZERO

var bounces: int = 0
var bounce_mode: int = SpellSpec.BounceMode.NONE
var bounce_damage_bonus: float = 0.0

var homing_rate: float = 0.0
var chain_jumps: int = 0
var split_count: int = 0
## How many targets the shot goes through before it stops. Each one still takes damage.
var pierce: int = 0
var sticky_time: float = 0.0
var twin: bool = false
var toad: bool = false
var is_bare: bool = false

## A yo-yo: it flies out for return_time, then heads home to the launch point.
var returning: bool = false
var return_time: float = 0.45
var return_speed: float = 22.0
var tether_time: float = 0.4

var letter: String = "I"
var letter_points: Array[Vector2] = []

var glitter_cost: int = 1
var components: Array[int] = []
var spent_twist: int = SpellSpec.Twist.NONE

var paid_colour: int = SpellSpec.Glitter.SILVER


func element_colour() -> Color:
	return SpellSpec.glitter_colour(element)


func duplicate_data() -> SpellData:
	## Split and Twin need a cheaper copy than re-resolving the components.
	var copy := SpellData.new()
	copy.element = element
	copy.carrier = carrier
	copy.twist = twist
	copy.family = family
	copy.count = count
	copy.damage = damage
	copy.splash_damage = splash_damage
	copy.blast_radius = blast_radius
	copy.speed = speed
	copy.lifetime = lifetime
	copy.gravity = gravity
	copy.spread = spread
	copy.scale = scale
	copy.fuse = fuse
	copy.radius = radius
	copy.aim_velocity = aim_velocity
	copy.bounces = bounces
	copy.bounce_mode = bounce_mode
	copy.bounce_damage_bonus = bounce_damage_bonus
	copy.homing_rate = homing_rate
	copy.chain_jumps = chain_jumps
	copy.split_count = split_count
	copy.pierce = pierce
	copy.sticky_time = sticky_time
	copy.twin = twin
	copy.toad = toad
	copy.is_bare = is_bare
	copy.returning = returning
	copy.return_time = return_time
	copy.return_speed = return_speed
	copy.tether_time = tether_time
	copy.letter = letter
	copy.letter_points = letter_points
	copy.glitter_cost = glitter_cost
	copy.components = components
	copy.spent_twist = spent_twist
	copy.paid_colour = paid_colour
	return copy


func label() -> String:
	if is_bare:
		return "Bare sparkle"
	return "%s %s" % [SpellSpec.glitter_name(element), SpellSpec.carrier_name(carrier).to_lower()]


func describe() -> String:
	## The reticle tooltip (§5.4): says what the pair does, never what it costs twice.
	var parts: Array[String] = []
	parts.append(label())
	if element == SpellSpec.Glitter.RAINBOW:
		parts.append("a random colour each shot")
	match carrier:
		SpellSpec.Carrier.ALPHABET_SOUP:
			parts.append("%d pellets in a '%s'" % [count, letter])
		SpellSpec.Carrier.BEANBAG:
			parts.append("lobbed, blast %.1f m" % blast_radius)
		SpellSpec.Carrier.BUBBLE_SOLUTION:
			parts.append("%d drifting bubbles" % count)
		SpellSpec.Carrier.RIBBON:
			parts.append("piercing beam")
		SpellSpec.Carrier.PINCH:
			parts.append("goes through up to %d targets" % pierce)
		SpellSpec.Carrier.YO_YO:
			parts.append("%d damage out and back" % int(damage))
		_:
			pass
	match twist:
		SpellSpec.Twist.BOUNCE:
			if bounce_mode == SpellSpec.BounceMode.EXPLODE_EACH:
				parts.append("explodes on every bounce, up to %d, same blast each time" % bounces)
			elif bounce_mode == SpellSpec.BounceMode.REFLECT:
				parts.append("reflects off surfaces")
			else:
				parts.append("ricochets, +%d%% damage a bounce" % int(bounce_damage_bonus * 100.0))
		SpellSpec.Twist.TOAD:
			parts.append("a killing hit makes a toad; a hit that leaves it alive smokes green for 8 s")
		SpellSpec.Twist.HOMING:
			parts.append("curves toward monsters")
		SpellSpec.Twist.SPLIT:
			parts.append("splits into %d on impact" % split_count)
		SpellSpec.Twist.CHAIN:
			parts.append("arcs to %d neighbours" % chain_jumps)
		SpellSpec.Twist.STICKY:
			parts.append("sticks and burns for %.0f s" % sticky_time)
		SpellSpec.Twist.BIG:
			parts.append("bigger, slower, +50% damage")
		SpellSpec.Twist.TWIN:
			parts.append("fires twice")
		_:
			pass
	if is_bare:
		parts.clear()
		parts.append("Bare sparkle — glitter only, 4 damage, always available")
	return " · ".join(parts)
