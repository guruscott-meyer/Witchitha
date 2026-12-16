class_name ReactionTable extends RefCounted
## §14.3: element interactions live in one place, keyed by material / tag, so a new
## interaction is a row here instead of an edit in every actor.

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


static func monster_status(element: int) -> Dictionary:
	## The status a hit applies. Duration is seconds; stacks refresh rather than multiply.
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
