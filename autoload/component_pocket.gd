extends Node
## §5.2/§5.3/§5.5: carriers, twists and glitter colours are stickers, not supplies.
##
## A sticker is found once in a level and is never used up. Only glitter is spent,
## and a cast costs glitter and nothing else.
##
## The story rooms place their own stickers. The playground gives exactly three,
## picked at random from what she does not have yet: one new glitter colour, one new
## carrier and one new twist. Each town level places its own random finds too: one new
## glitter colour, one or two new carriers, two new twists, one heart container and
## sometimes a potion bottle (see LevelLoot). Breaks and defeated enemies never drop a
## spell sticker. The playground's new glitter colour decides which town exit opens
## next.

signal changed
signal sticker_found(kind: int, value: int)

const KIND_CARRIER := 0
const KIND_TWIST := 1
## A glitter sticker is a colour. Silver is always in her book; the rest are found.
const KIND_GLITTER := 2

## The colours the playground can give. Rainbow never opens a level, so it is not on
## the list. Green opens the hospital, Blue the open air market, Red the school and
## Yellow the laundromat and fire station.
const PLAYGROUND_GLITTERS := [
	SpellSpec.Glitter.GREEN,
	SpellSpec.Glitter.BLUE,
	SpellSpec.Glitter.RED,
	SpellSpec.Glitter.YELLOW,
]
## Which town exit each playground colour opens. These are Suburbia.locked_exits keys.
const OPEN_EXITS := {
	SpellSpec.Glitter.GREEN: "hospital",
	SpellSpec.Glitter.BLUE: "open_air_market",
	SpellSpec.Glitter.RED: "school",
	SpellSpec.Glitter.YELLOW: "laundromat_fire_station",
}

var found_carriers: Array[int] = []
var found_twists: Array[int] = []
var found_glitter: Array[int] = [SpellSpec.Glitter.SILVER]


func _ready() -> void:
	reset_level()


func reset_level(demo_start: bool = true, silver: bool = true) -> void:
	## A new level forgets the stickers it gave out. Nothing else resets them.
	## The greybox demo starts with Silver glitter and Pinch of Salt. Pass false for an
	## empty book: Silver is still there, so she always has something to cast. Pass
	## silver=false for a book with nothing in it at all: the tutorial gives her the
	## first sticker on the shelf.
	found_carriers.clear()
	found_twists.clear()
	found_glitter.clear()
	if silver:
		found_glitter.append(SpellSpec.Glitter.SILVER)
	if demo_start:
		found_carriers.append(SpellSpec.Carrier.PINCH)
		found_carriers.sort()
	changed.emit()


func has_carrier(carrier: int) -> bool:
	return found_carriers.has(carrier)


func has_glitter(colour: int) -> bool:
	## True when the colour sticker is in her book. Without it she cannot cast it.
	return found_glitter.has(colour)


func has_twist(twist: int) -> bool:
	if twist == SpellSpec.Twist.NONE:
		return true
	return found_twists.has(twist)


func roll_playground_stickers() -> Dictionary:
	## The playground's three stickers: one new glitter colour, one new carrier and one
	## new twist, each picked at random from the stickers she has not found yet. A value
	## of -1 means there was nothing new left of that kind. It rolls on SeedRNG, so one
	## seed always deals the same three.
	var new_colours: Array = []
	for colour in PLAYGROUND_GLITTERS:
		if not has_glitter(colour):
			new_colours.append(colour)
	var new_carriers: Array = []
	for carrier in GameState.unlocked_carriers:
		if not has_carrier(carrier):
			new_carriers.append(carrier)
	var new_twists: Array = []
	for twist in GameState.unlocked_twists:
		if twist != SpellSpec.Twist.NONE and not has_twist(twist):
			new_twists.append(twist)
	return {
		"glitter": _pick_option(new_colours),
		"carrier": _pick_option(new_carriers),
		"twist": _pick_option(new_twists),
	}


func _pick_option(options: Array) -> int:
	if options.is_empty():
		return -1
	return int(SeedRNG.pick(options))


func is_found(kind: int, value: int) -> bool:
	if kind == KIND_GLITTER:
		return has_glitter(value)
	if kind == KIND_CARRIER:
		return has_carrier(value)
	return value != SpellSpec.Twist.NONE and has_twist(value)


func is_available(kind: int, value: int) -> bool:
	## True when this chapter can give the sticker at all.
	if kind == KIND_GLITTER:
		return GameState.unlocked_glitter.has(value)
	if kind == KIND_CARRIER:
		return GameState.unlocked_carriers.has(value)
	return value != SpellSpec.Twist.NONE and GameState.unlocked_twists.has(value)


func find_sticker(kind: int, value: int) -> bool:
	## Returns false when the sticker is already in the book, or not in this chapter.
	if not is_available(kind, value) or is_found(kind, value):
		return false
	if kind == KIND_GLITTER:
		found_glitter.append(value)
		found_glitter.sort()
		# The playground's colour decides which town exit is open next.
		if OPEN_EXITS.has(value):
			GameState.open_exit = String(OPEN_EXITS[value])
	elif kind == KIND_CARRIER:
		found_carriers.append(value)
		found_carriers.sort()
	else:
		found_twists.append(value)
		found_twists.sort()
	changed.emit()
	sticker_found.emit(kind, value)
	return true


func found_count() -> int:
	return found_glitter.size() + found_carriers.size() + found_twists.size()
