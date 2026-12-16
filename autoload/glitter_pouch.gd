extends Node
## §5.5: each colour is capped at 30. There is no cap on the whole pouch. Casting
## pays from the chosen colour; a twist never costs glitter. If a colour runs dry she
## still has Silver.
##
## Silver is a regular drop colour like the others. Breaks, enemies and spare
## stickers pick from every colour she has found, Silver included, with the same
## chance for each. Below SILVER_COMFORT a bonus Silver jar also appears in levels.
##
## She never sits on a sticker she cannot afford to use. With a carrier sticker in her
## book the pouch comes back with enough Silver for one cast after a short beat, and
## with nothing found yet the slower emergency top-up still applies.

signal changed
signal topped_up

const CAP_PER_COLOUR := 30
const START_SILVER := 30
const START_COLOUR := 10
## Silver that the pouch likes to keep back for fallback casts. Below this amount
## levels add a bonus Silver jar.
const SILVER_COMFORT := 10
const EMERGENCY_SILVER := 5
const EMERGENCY_INTERVAL := 30.0
## The beat before the reserve lands, so the top-up reads as a refill, not a glitch.
const RESERVE_DELAY := 1.5

var counts: Array[int] = [0, 0, 0, 0, 0, 0]
var _emergency_timer := 0.0
var _reserve_timer := 0.0


func _ready() -> void:
	refill()


func _process(delta: float) -> void:
	if total() > 0 or GameState.finished:
		_emergency_timer = 0.0
		_reserve_timer = 0.0
		return
	var reserve := reserve_amount()
	if reserve > 0:
		# She has something to cast, so the glitter comes back quickly (§5.5).
		_reserve_timer += delta
		if _reserve_timer >= RESERVE_DELAY:
			_reserve_timer = 0.0
			counts[SpellSpec.Glitter.SILVER] = reserve
			changed.emit()
			topped_up.emit()
		return
	_reserve_timer = 0.0
	_emergency_timer += delta
	if _emergency_timer >= EMERGENCY_INTERVAL:
		_emergency_timer = 0.0
		counts[SpellSpec.Glitter.SILVER] = EMERGENCY_SILVER
		changed.emit()
		topped_up.emit()


func reserve_amount() -> int:
	## Enough Silver for one cast of a carrier sticker she has found, or 0 when she has
	## found none: the bare sparkle needs no reserve.
	return SpellSpec.SPELL_COST if not ComponentPocket.found_carriers.is_empty() else 0


func clear() -> void:
	## No glitter at all. The tutorial gives her the first jar on the shelf.
	_emergency_timer = 0.0
	_reserve_timer = 0.0
	counts.fill(0)
	changed.emit()


func refill() -> void:
	_reserve_timer = 0.0
	counts.fill(0)
	counts[SpellSpec.Glitter.SILVER] = START_SILVER
	for colour in ComponentPocket.found_glitter:
		if colour != SpellSpec.Glitter.SILVER:
			counts[colour] = START_COLOUR
	changed.emit()


func count(colour: int) -> int:
	if colour < 0 or colour >= counts.size():
		return 0
	return counts[colour]


func total() -> int:
	var sum := 0
	for c in counts:
		sum += c
	return sum


func needs_silver() -> bool:
	## True while Silver is below the amount the pouch keeps back for fallback casts.
	return count(SpellSpec.Glitter.SILVER) < SILVER_COMFORT


func loot_colour() -> int:
	## The colour a drop or a spare sticker pays: any colour she has found, Silver
	## included, each with the same chance. Before she has found another colour,
	## Silver is all it can pay.
	var pool: Array[int] = []
	for colour in ComponentPocket.found_glitter:
		pool.append(colour)
	if pool.is_empty():
		return SpellSpec.Glitter.SILVER
	return int(SeedRNG.pick(pool))


func add(colour: int, amount: int) -> int:
	## Returns how much overflowed (nothing is ever silently lost; callers may spill it
	## as Silver while Silver is needed).
	if colour < 0 or colour >= counts.size() or amount <= 0:
		return amount
	var gained := clampi(amount, 0, CAP_PER_COLOUR - counts[colour])
	counts[colour] += gained
	if gained > 0:
		changed.emit()
	return amount - gained


func has(colour: int, amount: int = 1) -> bool:
	return count(colour) >= amount


func spend(colour: int, amount: int) -> bool:
	if colour < 0 or colour >= counts.size():
		return false
	if counts[colour] < amount:
		return false
	counts[colour] -= amount
	changed.emit()
	return true


func colour_for_cast(preferred: int) -> int:
	## The colour that will actually pay for this cast, or -1 if she is empty.
	if count(preferred) >= SpellSpec.SPELL_COST:
		return preferred
	if count(SpellSpec.Glitter.SILVER) >= SpellSpec.SPELL_COST:
		return SpellSpec.Glitter.SILVER
	for colour in ComponentPocket.found_glitter:
		if count(colour) >= SpellSpec.SPELL_COST:
			return colour
	return -1
