extends Node
## §5.2/§5.3/§5.5: carriers, twists and glitter colours are stickers, not supplies.
##
## A sticker is a physical copy in her book. Once it is stuck onto a potion page it
## stays there for good, and a sticker dropped onto the same kind covers the old one
## and destroys it. Duplicates matter: changing a potion needs a fresh copy.
##
## found_carriers, found_twists and found_glitter remember every kind she has ever
## discovered: unlocks, HUD lists and cat hints read them. copies counts the loose
## copies still in her shoebox, one key per (kind, value). Only glitter is spent on a
## cast.
##
## The story rooms place their own stickers. The playground gives exactly three,
## picked at random from what she does not have yet: one new glitter colour, one
## carrier and one new twist. Each town level places its own random finds too: one new
## glitter colour, one or two new carriers, two new twists, one heart container and
## sometimes a potion bottle (see LevelLoot). Breaks and defeated enemies can throw out
## a random spell sticker: carriers and twists are common, duplicates included, but a
## glitter colour sticker is very rare and only ever a colour she has already found.
## The playground's new glitter colour decides which town exit opens next.
## In demo mode her book starts full: every sticker is found with one loose copy.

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
## Weights for a random dropped sticker. One glitter share is shared by every colour
## she has found together, so a colour sticker stays very rare beside the carriers
## and twists.
const CARRIER_DROP_WEIGHT := 5.0
const TWIST_DROP_WEIGHT := 5.0
const GLITTER_DROP_WEIGHT := 1.0
## True from the start of the full game until she reaches the playground. The opening
## chapter gives only its placed stickers: Silver glitter, salt, soup and toad.
var intro_only := false

var found_carriers: Array[int] = []
var found_twists: Array[int] = []
var found_glitter: Array[int] = [SpellSpec.Glitter.SILVER]
## Loose sticker copies in her shoebox: Vector2i(kind, value) -> count.
var copies: Dictionary = {}


func _ready() -> void:
	reset_level()


func _key(kind: int, value: int) -> Vector2i:
	return Vector2i(kind, value)


func reset_level(demo_start: bool = true, silver: bool = true) -> void:
	## A new level forgets the stickers it gave out. Nothing else resets them.
	## The starter book holds Silver glitter and Pinch of Salt. Pass false for Silver
	## only, so she always has something to cast. Pass silver=false for a book with
	## nothing in it at all: the tutorial gives her the first sticker on the shelf.
	intro_only = false
	found_carriers.clear()
	found_twists.clear()
	found_glitter.clear()
	copies.clear()
	if silver:
		found_glitter.append(SpellSpec.Glitter.SILVER)
		copies[_key(KIND_GLITTER, SpellSpec.Glitter.SILVER)] = 1
	if demo_start:
		found_carriers.append(SpellSpec.Carrier.PINCH)
		found_carriers.sort()
		copies[_key(KIND_CARRIER, SpellSpec.Carrier.PINCH)] = 1
	changed.emit()


func fill_book() -> void:
	## Demo mode: every sticker in the game is already found, with one loose copy of each
	## in her shoebox so each can be put on a potion page.
	intro_only = false
	found_carriers.clear()
	found_twists.clear()
	found_glitter.clear()
	copies.clear()
	for colour in GameState.unlocked_glitter:
		found_glitter.append(colour)
	found_glitter.sort()
	for carrier in GameState.unlocked_carriers:
		found_carriers.append(carrier)
	found_carriers.sort()
	for twist in GameState.unlocked_twists:
		if twist != SpellSpec.Twist.NONE:
			found_twists.append(twist)
	found_twists.sort()
	for colour in found_glitter:
		copies[_key(KIND_GLITTER, colour)] = 1
	for carrier in found_carriers:
		copies[_key(KIND_CARRIER, carrier)] = 1
	for twist in found_twists:
		copies[_key(KIND_TWIST, twist)] = 1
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
	return add_sticker(kind, value)


func add_sticker(kind: int, value: int) -> bool:
	## Adds one physical copy of a sticker to her book. Returns true on the first time
	## she finds this sticker, false for a duplicate or a sticker this chapter cannot
	## give.
	if not is_available(kind, value):
		return false
	var fresh := not is_found(kind, value)
	if fresh:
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
	var key := _key(kind, value)
	copies[key] = int(copies.get(key, 0)) + 1
	if fresh:
		sticker_found.emit(kind, value)
	changed.emit()
	return fresh


func copy_count(kind: int, value: int) -> int:
	## Loose copies of this sticker still in the shoebox.
	return int(copies.get(_key(kind, value), 0))


func take_copy(kind: int, value: int) -> bool:
	## Takes one loose copy out of the shoebox when it is stuck onto a potion page.
	## The kind stays discovered: the sticker in the potion still uses it.
	var key := _key(kind, value)
	var count := int(copies.get(key, 0))
	if count <= 0:
		return false
	if count == 1:
		copies.erase(key)
	else:
		copies[key] = count - 1
	changed.emit()
	return true


func total_copies() -> int:
	var total := 0
	for count in copies.values():
		total += int(count)
	return total


func roll_sticker_drop() -> Vector2i:
	## A random sticker for a break or a defeated enemy. Carriers and twists are common
	## and can be duplicates or new. A glitter colour sticker is very rare, and only
	## ever one of the colours she has already found.
	var carriers: Array = []
	for carrier in GameState.unlocked_carriers:
		carriers.append(carrier)
	var twists: Array = []
	for twist in GameState.unlocked_twists:
		if twist != SpellSpec.Twist.NONE:
			twists.append(twist)
	var colours: Array = []
	for colour in found_glitter:
		if GameState.unlocked_glitter.has(colour):
			colours.append(colour)
	if carriers.is_empty() and twists.is_empty() and colours.is_empty():
		return Vector2i(KIND_CARRIER, SpellSpec.Carrier.PINCH)
	var weights: Array = []
	for _carrier in carriers:
		weights.append(CARRIER_DROP_WEIGHT)
	for _twist in twists:
		weights.append(TWIST_DROP_WEIGHT)
	if not colours.is_empty():
		weights.append(GLITTER_DROP_WEIGHT)
	var picked := SeedRNG.pick_weighted(weights)
	if picked < carriers.size():
		return Vector2i(KIND_CARRIER, int(carriers[picked]))
	picked -= carriers.size()
	if picked < twists.size():
		return Vector2i(KIND_TWIST, int(twists[picked]))
	return Vector2i(KIND_GLITTER, int(SeedRNG.pick(colours)))


func found_count() -> int:
	return found_glitter.size() + found_carriers.size() + found_twists.size()
