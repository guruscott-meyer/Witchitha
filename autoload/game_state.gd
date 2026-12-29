extends Node
## Run-level state: hearts, chapter stats, what she has found, the four saved recipes,
## and the checkpoint she wakes at. Nothing here persists between sessions — the demo
## reloads the chapter with a fresh seed on R (§5.5, §8.1).

signal vitals_changed(current_hp: float, maximum_hp: float)
signal player_died
signal stats_changed
signal run_finished
signal toast(text: String)
## A sticker she has never held before was picked up. The book opens on this.
## Heart stickers never send it: a heart is not a spell part.
signal new_sticker_found(kind: int, value: int)
## A potion bottle was added to her book and the HUD.
signal potions_changed
## A new potion page is open for a bottle she just found, so the book can show it.
signal new_potion_found(index: int)

## One full heart is 20 hit points. A heart sticker is cut into four pieces, so a
## torn piece is 5 points and a whole sticker fills one heart.
const HP_PER_HEART := 20.0
const HEART_PIECES := 4
const PIECE_HP := HP_PER_HEART / float(HEART_PIECES)
## She starts with one heart container sticker, and it is full.
const START_HEART_CONTAINERS := 1
## Every heart container the full game can give: one at the start, the playground piñata,
## and one random find plus one boss prize in each of the four town levels.
const FULL_GAME_HEART_CONTAINERS := 10
const INVULN_TIME := 1.2
const REGEN_DELAY := 8.0

var hp: float = HP_PER_HEART
## The heart container stickers she holds. Her health can never pass this many hearts.
var max_hearts: int = START_HEART_CONTAINERS
var hearts_lost: int = 0
var props_broken: int = 0
var monsters_uncursed: int = 0
var toads_made: int = 0
var elapsed: float = 0.0
var running := true
var finished := false

var invuln_timer := 0.0
var regen_timer := 0.0

var checkpoint := Vector3.ZERO
var has_checkpoint := false
## Demo mode is the default: the playground on its own, with every sticker, every heart
## container and all five potion bottles. Full game mode starts in her bedroom with the
## opening chapter and the town. F2 switches mode and restarts.
var demo_mode := true
## The one-time hint when the player hits a shelf prop. It is per run, not per prop.
var shelf_hint_shown := false
## The soup goblins in the kitchen come in once per run, not every time she walks back in.
var soup_goblins_spawned := false
## One-time hints for the laundromat and fire station: Yellow breaks metal, and a wet
## monster takes double from Yellow.
var metal_hint_shown := false
var puddle_hint_shown := false
## One-time hints for the winter market: metal and stone ignore Blue, and a frozen
## monster takes double from the next hit.
var blue_immune_hint_shown := false
var blue_freeze_hint_shown := false
## One-time hints for the hospital: Green softens stone, and a sick monster moves
## slower and attacks less often.
var soften_hint_shown := false
var sick_hint_shown := false
## One-time hints for statuses on the witch: sick air makes her sick, a burning prop
## sets her alight, a heavy hit stuns her, and a freezing burst ices her.
var player_sick_hint_shown := false
var player_burn_hint_shown := false
var player_stun_hint_shown := false
var player_freeze_hint_shown := false
## One-time hints for the school: Red sets paper and wood on fire, fire spreads, and
## burning monsters keep taking damage.
var red_fire_hint_shown := false
var fire_spread_hint_shown := false
var red_burn_hint_shown := false
## One-time hint when a hit does nothing because the overalls match the element.
var affinity_hint_shown := false
## One-time hint when an enemy hit does nothing because her own affinity matches it.
var player_affinity_hint_shown := false
## Her affinity, set by the glitter sticker in the affinity patch of her book. No
## sticker leaves her at full damage; a colour sticker reads like coloured overalls.
var affinity: int = ReactionTable.AFFINITY_NONE

## §5.5: everything the slice ships with is available in this demo so the whole
## 6 x 6 x 9 matrix can be tried by hand. The real campaign unlocks one per chapter.
## What the chapter can give. The demo starts with Silver only; the other colour
## stickers are found in the level (ComponentPocket.found_glitter is the book).
var unlocked_glitter: Array[int] = [
	SpellSpec.Glitter.SILVER,
	SpellSpec.Glitter.RED,
	SpellSpec.Glitter.BLUE,
	SpellSpec.Glitter.YELLOW,
	SpellSpec.Glitter.GREEN,
	SpellSpec.Glitter.RAINBOW,
]
var unlocked_carriers: Array[int] = [
	SpellSpec.Carrier.PINCH,
	SpellSpec.Carrier.ALPHABET_SOUP,
	SpellSpec.Carrier.BEANBAG,
	SpellSpec.Carrier.BUBBLE_SOLUTION,
	SpellSpec.Carrier.RIBBON,
	SpellSpec.Carrier.YO_YO,
]
var unlocked_twists: Array[int] = [
	SpellSpec.Twist.TOAD,
	SpellSpec.Twist.BOUNCE,
	SpellSpec.Twist.HOMING,
	SpellSpec.Twist.SPLIT,
	SpellSpec.Twist.CHAIN,
	SpellSpec.Twist.STICKY,
	SpellSpec.Twist.BIG,
	SpellSpec.Twist.TWIN,
]

## The town exits that are open, by key: "hospital", "open_air_market", "school" or
## "laundromat_fire_station". Each town gate has two colour locks, and breaking
## either lock with the right colour adds its exit here for good.
var open_exits: Array[String] = []


func open_town_exit(which: String) -> bool:
	## Opens a town exit for good. Returns true only the first time.
	if open_exits.has(which):
		return false
	open_exits.append(which)
	return true


func is_town_exit_open(which: String) -> bool:
	return open_exits.has(which)

## A potion bottle is a rare find, not a starting gift: she begins with one and can
## carry five. Each bottle is a page in her book, with three sticker spaces under it.
const START_POTIONS := 1
const MAX_POTIONS := 5
var potions: int = START_POTIONS

## The saved recipes are the strategy layer (§5.6): Vector3i(glitter, carrier, twist).
## A potion starts empty: its carrier and twist stickers have to be found first.
var recipes: Array[Vector3i] = [
	Vector3i(-1, -1, -1),
	Vector3i(-1, -1, -1),
	Vector3i(-1, -1, -1),
	Vector3i(-1, -1, -1),
	Vector3i(-1, -1, -1),
]


func _process(delta: float) -> void:
	if running and not finished:
		elapsed += delta

	if invuln_timer > 0.0:
		invuln_timer -= delta

	if hp < max_hp() and hp > 0.0:
		regen_timer += delta
		if regen_timer >= REGEN_DELAY:
			regen_timer = 0.0
			hp = minf(hp + PIECE_HP, max_hp())
			vitals_changed.emit(hp, max_hp())


func add_potion() -> bool:
	## Returns false when the book is full, so a spare bottle can say so.
	if potions >= MAX_POTIONS:
		return false
	potions += 1
	potions_changed.emit()
	new_potion_found.emit(potions - 1)
	return true


func reset_run() -> void:
	potions = MAX_POTIONS if demo_mode else START_POTIONS
	for i in recipes.size():
		recipes[i] = Vector3i(-1, -1, -1)
	open_exits.clear()
	max_hearts = FULL_GAME_HEART_CONTAINERS if demo_mode else START_HEART_CONTAINERS
	hp = max_hp()
	hearts_lost = 0
	props_broken = 0
	monsters_uncursed = 0
	toads_made = 0
	elapsed = 0.0
	running = true
	finished = false
	invuln_timer = 0.0
	regen_timer = 0.0
	checkpoint = Vector3.ZERO
	has_checkpoint = false
	shelf_hint_shown = false
	soup_goblins_spawned = false
	metal_hint_shown = false
	puddle_hint_shown = false
	blue_immune_hint_shown = false
	blue_freeze_hint_shown = false
	soften_hint_shown = false
	sick_hint_shown = false
	player_sick_hint_shown = false
	player_burn_hint_shown = false
	player_stun_hint_shown = false
	player_freeze_hint_shown = false
	red_fire_hint_shown = false
	fire_spread_hint_shown = false
	red_burn_hint_shown = false
	affinity_hint_shown = false
	player_affinity_hint_shown = false
	affinity = ReactionTable.AFFINITY_NONE
	vitals_changed.emit(hp, max_hp())
	stats_changed.emit()


func set_checkpoint(point: Vector3) -> void:
	checkpoint = point
	has_checkpoint = true
	toast.emit("Lamp post")


func is_invulnerable() -> bool:
	return invuln_timer > 0.0


func max_hp() -> float:
	return float(max_hearts) * HP_PER_HEART


func pieces_in_heart(index: int) -> int:
	## How many of this heart's four pieces she still has. One place for the HUD and
	## the book to read, so they can never disagree.
	var left := hp - float(index) * HP_PER_HEART
	return clampi(ceili(left / PIECE_HP), 0, HEART_PIECES)


func hurt(amount: float = HP_PER_HEART, pierce_invuln: bool = false) -> void:
	## amount is in hit points. One gravel hit takes one piece. A burn tick passes
	## pierce_invuln, so damage over time is not blocked by her hit invulnerability.
	if not running or finished or hp <= 0.0:
		return
	if not pierce_invuln and is_invulnerable():
		return
	hp -= amount
	hearts_lost += 1
	if not pierce_invuln:
		invuln_timer = INVULN_TIME
	regen_timer = 0.0
	if hp <= 0.0:
		hp = 0.0
		vitals_changed.emit(hp, max_hp())
		player_died.emit()
		return
	vitals_changed.emit(hp, max_hp())


func revive_at_checkpoint() -> void:
	## §8.1: zero hearts is not death. She wakes at the lamp post with full hearts
	## and full glitter, and the stickers she found stay in her book.
	hp = max_hp()
	invuln_timer = 2.0
	regen_timer = 0.0
	GlitterPouch.refill()
	vitals_changed.emit(hp, max_hp())


func heal(amount: float) -> float:
	## Returns how many hit points came back. It never goes past the maximum.
	if amount <= 0.0 or hp >= max_hp():
		return 0.0
	var before := hp
	hp = minf(hp + amount, max_hp())
	vitals_changed.emit(hp, max_hp())
	return hp - before


func add_heart_container(pieces: int) -> void:
	## One more heart container sticker. The heal that comes with it is what was stuck
	## in its hole: 0 to 4 pieces, 4 being a whole heart.
	max_hearts += 1
	heal(float(clampi(pieces, 0, HEART_PIECES)) * PIECE_HP)
	# Tell the HUD and the book even when the container healed nothing.
	vitals_changed.emit(hp, max_hp())


func note_prop_broken() -> void:
	props_broken += 1


func note_monster_uncursed() -> void:
	monsters_uncursed += 1


func note_toad() -> void:
	toads_made += 1


func finish_run() -> void:
	if finished:
		return
	finished = true
	running = false
	run_finished.emit()


func rank() -> String:
	## §9.4: time, props broken, hearts lost and toads collected.
	var score := 0
	if elapsed < 240.0:
		score += 2
	elif elapsed < 420.0:
		score += 1
	if props_broken >= 90:
		score += 3
	elif props_broken >= 55:
		score += 2
	elif props_broken >= 30:
		score += 1
	score += clampi(4 - hearts_lost, 0, 4)
	if toads_made >= 10:
		score += 3
	elif toads_made >= 4:
		score += 2
	elif toads_made >= 1:
		score += 1
	if score >= 10:
		return "S"
	if score >= 8:
		return "A"
	if score >= 6:
		return "B"
	return "C"
