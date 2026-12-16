class_name SpellSpec extends RefCounted
## The vocabulary of the magic system (§5, §14.1). A spell is three integers and a cost.
## Nothing in this file knows how a spell behaves — SpellResolver turns it into numbers.

enum Glitter { SILVER, RED, BLUE, YELLOW, GREEN, RAINBOW }
enum Carrier { PINCH, ALPHABET_SOUP, BEANBAG, BUBBLE_SOLUTION, RIBBON, YO_YO }
enum Twist { NONE, TOAD, BOUNCE, HOMING, SPLIT, CHAIN, STICKY, BIG, TWIN }

enum Family { BOLT, BURST, LOBBED, TETHER, RETURNING }
enum PropMaterial { PAPER, WOOD, CERAMIC, GLASS, METAL, STONE, CURSED }
enum BounceMode { NONE, RICOCHET, EXPLODE_EACH, REFLECT }

## Rainbow is not an element of its own: a rainbow cast pays with rainbow glitter and
## then lands in one of the five real colours, picked at random. See random_element().
const GLITTER_NAMES := ["Silver", "Red", "Blue", "Yellow", "Green", "Rainbow"]
const GLITTER_ELEMENTS := ["Plain", "Fire", "Ice", "Lightning", "Sick", "Rainbow"]
const GLITTER_COLOURS := [
	Color(0.82, 0.85, 0.90),
	Color(0.94, 0.35, 0.24),
	Color(0.34, 0.72, 0.90),
	Color(0.97, 0.82, 0.28),
	Color(0.50, 0.77, 0.35),
	Color(0.62, 0.52, 0.95),
]
## §13: colour is never the only channel. Each colour carries a pattern for jars,
## reticles and projectiles.
const GLITTER_PATTERNS := ["plain", "flame", "snowflake", "zigzag", "bubble", "rainbow"]
## The bands of a rainbow pattern, from the outside in.
const RAINBOW_ARCS := [
	Color(0.94, 0.35, 0.24),
	Color(0.97, 0.72, 0.28),
	Color(0.50, 0.77, 0.35),
	Color(0.34, 0.72, 0.90),
]

const CARRIER_NAMES := ["Saltshaker", "Alphabet Soup", "Beanbag", "Bubble Solution", "Ribbon", "Yo-yo"]
const CARRIER_SHORT := ["Salt", "Soup", "Beanbag", "Bubbles", "Ribbon", "Yo-yo"]
## Glitter spent by one cast. The carrier sticker itself is never spent.
## Every spell costs the same: one glitter, in whatever colour pays for it. The
## carrier and the twist are stickers she keeps, not supplies.
const SPELL_COST := 1
const CARRIER_FAMILY := [
	Family.BOLT,
	Family.BURST,
	Family.LOBBED,
	Family.BURST,
	Family.TETHER,
	Family.RETURNING,
]
const CARRIER_FOUND := [
	"A shaker of salt",
	"A bowl of soup",
	"A flying beanbag",
	"A bubble wand",
	"A ribbon on a stick",
	"A yo-yo in action",
]

const TWIST_NAMES := ["No twist", "Toad", "Bounce", "Homing", "Split", "Chain", "Sticky", "Balloon", "Twin"]
const TWIST_COMPONENT := [
	"",
	"A toad crouched in the grass",
	"A ball bouncing",
	"A pigeon",
	"An exploding star",
	"A pair of handcuffs",
	"A bottle of glue",
	"A hot air balloon",
	"A pair of chopsticks",
]
const MATERIAL_NAMES := ["Paper", "Wood", "Ceramic", "Glass", "Metal", "Stone", "Cursed"]
const MATERIAL_HP := [6.0, 26.0, 14.0, 12.0, 60.0, 90.0, 44.0]
const MATERIAL_COLOURS := [
	Color(0.85, 0.72, 0.48),
	Color(0.58, 0.42, 0.28),
	Color(0.86, 0.49, 0.38),
	Color(0.62, 0.82, 0.86),
	Color(0.55, 0.58, 0.62),
	Color(0.52, 0.52, 0.54),
	Color(0.42, 0.30, 0.48),
]


static func glitter_colour(colour: int) -> Color:
	return GLITTER_COLOURS[clampi(colour, 0, GLITTER_COLOURS.size() - 1)]


static func glitter_name(colour: int) -> String:
	return GLITTER_NAMES[clampi(colour, 0, GLITTER_NAMES.size() - 1)]


static func roll_colours() -> Array[int]:
	## The colours a rainbow shot can land in. Rainbow is never one of them: it is the
	## glitter she spends, not the colour the shot comes out.
	var roll: Array[int] = [Glitter.SILVER, Glitter.RED, Glitter.BLUE, Glitter.YELLOW, Glitter.GREEN]
	return roll


static func random_element() -> int:
	var roll := roll_colours()
	return roll[SeedRNG.randi_range(0, roll.size() - 1)]


static func carrier_name(carrier: int) -> String:
	return CARRIER_NAMES[clampi(carrier, 0, CARRIER_NAMES.size() - 1)]


static func twist_name(twist: int) -> String:
	return TWIST_NAMES[clampi(twist, 0, TWIST_NAMES.size() - 1)]


static func family_name(family: int) -> String:
	return ["bolt", "burst", "lobbed", "tether", "yo-yo"][clampi(family, 0, 4)]


static func material_name(material: int) -> String:
	return MATERIAL_NAMES[clampi(material, 0, MATERIAL_NAMES.size() - 1)]
