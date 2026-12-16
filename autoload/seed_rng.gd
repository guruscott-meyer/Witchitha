extends Node
## One RandomNumberGenerator for the whole run (§10.3).
## Every layout, prop and enemy placement roll must come from here so a chapter is
## reproducible for bug reports, tuning and the rank screen. Never use randf() global.

signal reseeded(value: int)

var seed_value: int = 1
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	reseed(Time.get_unix_time_from_system())


func reseed(value: int) -> void:
	seed_value = int(value)
	# Setting the seed is enough: it starts the sequence again. Clearing the state after
	# it throws the seed away, and every seed then gives the same rolls.
	rng.seed = seed_value
	reseeded.emit(seed_value)


func begin_room(run_seed: int, room: String) -> void:
	## §10.3: a room must come out the same way every time she walks into it, so its layout
	## starts from the run seed and the room's own name, not from wherever the stream had
	## got to. seed_value stays the run seed: that is what the HUD and the rank screen show.
	rng.seed = int(run_seed) * 2654435761 + room.hash()


func randf() -> float:
	return rng.randf()


func randf_range(from: float, to: float) -> float:
	return rng.randf_range(from, to)


func randi_range(from: int, to: int) -> int:
	return rng.randi_range(from, to)


func chance(probability: float) -> bool:
	return rng.randf() < probability


func pick(items: Array) -> Variant:
	return items[rng.randi_range(0, items.size() - 1)]


func pick_weighted(weights: Array) -> int:
	## weights is an Array[float]; returns the chosen index.
	var total := 0.0
	for w in weights:
		total += float(w)
	if total <= 0.0:
		return 0
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return weights.size() - 1
