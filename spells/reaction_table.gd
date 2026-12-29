class_name ReactionTable extends RefCounted
## §14.3: element interactions live in one place, keyed by material / tag, so a new
## interaction is a row here instead of an edit in every actor.

## A sick monster or a sick witch moves and attacks on this slower clock.
const SICK_SCALE := 0.6

## Multipliers: how much of a hit a material actually takes.
static func prop_multiplier(material: int, element: int, carrier: int, twist: int, softened: bool) -> float:
	if prop_immune(material, element):
		return 0.0
	match material:
		SpellSpec.PropMaterial.PAPER:
			if element == SpellSpec.Glitter.RED:
				return 3.0
			return 1.0
		SpellSpec.PropMaterial.WOOD:
			if element == SpellSpec.Glitter.RED:
				return 0.9
			if carrier == SpellSpec.Carrier.ALPHABET_SOUP or carrier == SpellSpec.Carrier.BEANBAG:
				return 1.2
			if element == SpellSpec.Glitter.BLUE:
				return 0.35
			return 0.45
		SpellSpec.PropMaterial.CERAMIC:
			if element == SpellSpec.Glitter.BLUE:
				return 2.0
			return 1.0
		SpellSpec.PropMaterial.GLASS:
			if element == SpellSpec.Glitter.BLUE:
				return 2.5
			if carrier == SpellSpec.Carrier.BEANBAG:
				return 1.0
			return 0.5
		SpellSpec.PropMaterial.METAL:
			if element == SpellSpec.Glitter.YELLOW:
				return 1.4
			if carrier == SpellSpec.Carrier.BEANBAG:
				return 0.7 if twist != SpellSpec.Twist.BIG else 1.2
			return 0.10
		SpellSpec.PropMaterial.STONE:
			if softened:
				return 1.0 if element != SpellSpec.Glitter.GREEN else 1.2
			if element == SpellSpec.Glitter.GREEN:
				return 0.45
			return 0.12
		_:
			return 1.0


static func prop_immune(material: int, element: int) -> bool:
	## Blue cannot touch metal or stone at all. Glass and ceramic shatter; wood takes a little.
	return element == SpellSpec.Glitter.BLUE and material in [
		SpellSpec.PropMaterial.METAL,
		SpellSpec.PropMaterial.STONE,
	]


static func prop_ignites(material: int, element: int) -> bool:
	return element == SpellSpec.Glitter.RED and material in [
		SpellSpec.PropMaterial.PAPER,
		SpellSpec.PropMaterial.WOOD,
	]


static func prop_softens(material: int, element: int) -> bool:
	return material == SpellSpec.PropMaterial.STONE and element == SpellSpec.Glitter.GREEN


static func prop_conducts(material: int) -> bool:
	return material == SpellSpec.PropMaterial.METAL


static func monster_multiplier(element: int, tags: Array) -> float:
	## §8.2: elemental weakness is x1.5. The table is by tag so it grows without edits here.
	if "owl" in tags and element == SpellSpec.Glitter.YELLOW:
		return 1.5
	if "golem" in tags and element == SpellSpec.Glitter.RED:
		return 1.5
	if "husk" in tags and element == SpellSpec.Glitter.GREEN:
		return 1.5
	return 1.0


## Elemental affinity from overalls colour: -1 is no affinity, worn as white overalls.
const AFFINITY_NONE := -1
## The four elements an overall can match.
const AFFINITY_ELEMENTS := [
	SpellSpec.Glitter.RED,
	SpellSpec.Glitter.BLUE,
	SpellSpec.Glitter.YELLOW,
	SpellSpec.Glitter.GREEN,
]


static func roll_affinity(chance: float) -> int:
	## Roll the affinity of a monster that wears overalls. No affinity is white overalls.
	if not SeedRNG.chance(chance):
		return AFFINITY_NONE
	return AFFINITY_ELEMENTS[SeedRNG.randi_range(0, AFFINITY_ELEMENTS.size() - 1)]


static func affinity_half_element(affinity: int) -> int:
	## The one element that does half damage to overalls of this affinity. It is a cycle:
	## red overalls halve green, green halve blue, blue halve yellow, yellow halve red.
	match affinity:
		SpellSpec.Glitter.RED:
			return SpellSpec.Glitter.GREEN
		SpellSpec.Glitter.GREEN:
			return SpellSpec.Glitter.BLUE
		SpellSpec.Glitter.BLUE:
			return SpellSpec.Glitter.YELLOW
		SpellSpec.Glitter.YELLOW:
			return SpellSpec.Glitter.RED
		_:
			return -1


static func affinity_multiplier(affinity: int, element: int) -> float:
	## Coloured overalls: immune to their own element, half from one other element,
	## normal from the rest, half from Silver. White overalls: half from every element
	## except Silver, which does normal damage.
	if affinity == AFFINITY_NONE:
		return 1.0 if element == SpellSpec.Glitter.SILVER else 0.5
	if element == SpellSpec.Glitter.SILVER:
		return 0.5
	if element == affinity:
		return 0.0
	if element == affinity_half_element(affinity):
		return 0.5
	return 1.0


static func player_affinity_multiplier(affinity: int, element: int) -> float:
	## Her side of the affinity rule. With no sticker she has no affinity and takes full
	## damage from every colour, so the base game plays as it did before. A colour
	## sticker then reads like coloured overalls: its own colour does nothing, the
	## half colour does half, Silver and the other two colours do full.
	if affinity == AFFINITY_NONE:
		return 1.0
	return affinity_multiplier(affinity, element)


static func affinity_colour(affinity: int) -> Color:
	## The overalls colour that shows the affinity. No affinity is white overalls.
	if affinity == AFFINITY_NONE:
		return Color(0.93, 0.93, 0.9)
	return SpellSpec.glitter_colour(affinity)


static func monster_status(element: int) -> Dictionary:
	## The status a hit applies, to a monster or to the witch. Duration is seconds;
	## stacks refresh rather than multiply.
	match element:
		SpellSpec.Glitter.RED:
			return {"burn": 3.0}
		SpellSpec.Glitter.BLUE:
			return {"freeze": 1.6}
		SpellSpec.Glitter.YELLOW:
			return {"stun": 1.0}
		SpellSpec.Glitter.GREEN:
			return {"poison": 5.0}
		_:
			return {}
