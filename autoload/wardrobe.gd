extends Node
## Her clothes and her hair, and what she has to do to earn the rest. A dress, a hat and
## a hairstyle are pieces: they are chosen apart, so any dress goes with any hat. New
## pieces are added to DRESSES, HATS or HAIR and the wardrobe screen shows them with no
## other change; the look of each piece is a .tscn under scenes/witch/.
##
## Her skin and her face are hers from the start: they are how she looks, not a reward.
## They are chosen in the mirror, and every skin goes with every face.
##
## A piece marked "free": true is hers from the first minute. A piece without it is
## earned, and its reward level is in LEVEL_REWARDS.
##
## The rule for the demo: toad every enemy in a level, and that level pays its own
## dress and hat. A level that is cleared with some enemies only un-cursed pays
## nothing.
##
## What she has earned is kept in user://wardrobe.cfg, so a new session starts with
## the same clothes. A run restart (R) does not take them away.

signal changed

const PATH := "user://wardrobe.cfg"
const START_DRESS := "everyday"
const START_HAT := "pointed"
const START_HAIR := "loose"
const START_SKIN := "peach"
const START_FACE := "round"

## cloth is the main colour, trim the hem and collar, style picks the cut.
const DRESSES := [
	{"id": "everyday", "name": "everyday dress", "cloth": Color(0.36, 0.24, 0.52),
		"trim": Color(0.24, 0.16, 0.36), "style": 0, "free": true},
	{"id": "soot", "name": "soot dress", "cloth": Color(0.34, 0.32, 0.36),
		"trim": Color(0.62, 0.56, 0.5), "style": 2, "free": true},
	{"id": "moss", "name": "moss dress", "cloth": Color(0.3, 0.4, 0.28),
		"trim": Color(0.78, 0.76, 0.52), "style": 1, "free": true},
	{"id": "lantern", "name": "lantern dress", "cloth": Color(0.74, 0.44, 0.2),
		"trim": Color(0.94, 0.76, 0.4), "style": 1},
	{"id": "moth", "name": "moth dress", "cloth": Color(0.5, 0.54, 0.44),
		"trim": Color(0.86, 0.84, 0.66), "style": 2, "free": true},
]

## cloth is the hat, band the ribbon, style picks the shape.
const HATS := [
	{"id": "pointed", "name": "pointed hat", "cloth": Color(0.28, 0.18, 0.42),
		"band": Color(0.86, 0.7, 0.3), "style": 0, "free": true},
	{"id": "greycap", "name": "grey cap", "cloth": Color(0.4, 0.4, 0.44),
		"band": Color(0.7, 0.26, 0.32), "style": 0, "free": true},
	{"id": "strawbonnet", "name": "straw bonnet", "cloth": Color(0.88, 0.8, 0.58),
		"band": Color(0.36, 0.48, 0.6), "style": 1, "free": true},
	{"id": "sunhat", "name": "sun hat", "cloth": Color(0.78, 0.68, 0.46),
		"band": Color(0.66, 0.26, 0.3), "style": 1},
	{"id": "star", "name": "starry hat", "cloth": Color(0.2, 0.24, 0.42),
		"band": Color(0.88, 0.88, 0.94), "style": 2, "free": true},
]

## colour is the hair, style picks the shape: 0 loose, 1 braids, 2 bun, 3 crop.
const HAIR := [
	{"id": "loose", "name": "loose hair", "colour": Color(0.3, 0.19, 0.14),
		"style": 0, "free": true},
	{"id": "braids", "name": "two braids", "colour": Color(0.18, 0.12, 0.1),
		"style": 1, "free": true},
	{"id": "bun", "name": "topknot bun", "colour": Color(0.52, 0.26, 0.14),
		"style": 2, "free": true},
	{"id": "crop", "name": "short crop", "colour": Color(0.74, 0.62, 0.4),
		"style": 3, "free": true},
]

## colour is the skin, from pale to deep, and one green witch.
const SKINS := [
	{"id": "pale", "name": "pale", "colour": Color(0.97, 0.86, 0.78)},
	{"id": "peach", "name": "peach", "colour": Color(0.95, 0.8, 0.66)},
	{"id": "rosy", "name": "rosy", "colour": Color(0.93, 0.72, 0.62)},
	{"id": "honey", "name": "honey", "colour": Color(0.84, 0.64, 0.45)},
	{"id": "brown", "name": "brown", "colour": Color(0.66, 0.46, 0.32)},
	{"id": "deep", "name": "deep brown", "colour": Color(0.42, 0.28, 0.21)},
	{"id": "green", "name": "green", "colour": Color(0.6, 0.72, 0.5)},
]

## style picks the eyes and the mouth; eye is the iris.
const FACES := [
	{"id": "round", "name": "round face", "style": 0, "eye": Color(0.17, 0.12, 0.14)},
	{"id": "bright", "name": "bright eyes", "style": 1, "eye": Color(0.26, 0.38, 0.24)},
	{"id": "sleepy", "name": "sleepy eyes", "style": 2, "eye": Color(0.2, 0.14, 0.12)},
	{"id": "fierce", "name": "fierce brows", "style": 3, "eye": Color(0.16, 0.12, 0.26)},
]

## What each level pays when every enemy in it is a toad.
const LEVEL_REWARDS := {
	"playground": ["lantern", "sunhat"],
}

const LEVEL_NAMES := {
	"playground": "the playground",
}

var _dress := START_DRESS
var _hat := START_HAT
var _hair := START_HAIR
var _skin := START_SKIN
var _face := START_FACE
var _unlocked: Array[String] = []


func _ready() -> void:
	load_wardrobe()


## ------------------------------------------------------------------ what she wears

func worn_dress() -> Dictionary:
	return _entry(DRESSES, _dress)


func worn_hat() -> Dictionary:
	return _entry(HATS, _hat)


func dress_id() -> String:
	return _dress


func hat_id() -> String:
	return _hat


func worn_hair() -> Dictionary:
	return _entry(HAIR, _hair)


func hair_id() -> String:
	return _hair


func worn_skin() -> Dictionary:
	return _entry(SKINS, _skin)


func skin_id() -> String:
	return _skin


func skin_colour() -> Color:
	return worn_skin().get("colour", Color(0.95, 0.8, 0.66))


func worn_face() -> Dictionary:
	return _entry(FACES, _face)


func face_id() -> String:
	return _face


func equip_skin(id: String) -> bool:
	if not has_skin(id):
		return false
	if id == _skin:
		return true
	_skin = id
	save_wardrobe()
	changed.emit()
	return true


func equip_face(id: String) -> bool:
	if not has_face(id):
		return false
	if id == _face:
		return true
	_face = id
	save_wardrobe()
	changed.emit()
	return true


func has_skin(id: String) -> bool:
	return not _entry(SKINS, id).is_empty()


func has_face(id: String) -> bool:
	return not _entry(FACES, id).is_empty()


func equip_dress(id: String) -> bool:
	if not has_dress(id) or not is_unlocked(id):
		return false
	if id == _dress:
		return true
	_dress = id
	save_wardrobe()
	changed.emit()
	return true


func equip_hat(id: String) -> bool:
	if not has_hat(id) or not is_unlocked(id):
		return false
	if id == _hat:
		return true
	_hat = id
	save_wardrobe()
	changed.emit()
	return true


func equip_hair(id: String) -> bool:
	if not has_hair(id) or not is_unlocked(id):
		return false
	if id == _hair:
		return true
	_hair = id
	save_wardrobe()
	changed.emit()
	return true


func has_dress(id: String) -> bool:
	return not _entry(DRESSES, id).is_empty()


func has_hat(id: String) -> bool:
	return not _entry(HATS, id).is_empty()


func has_hair(id: String) -> bool:
	return not _entry(HAIR, id).is_empty()


func is_unlocked(id: String) -> bool:
	## A free piece is hers from the start. The rest need a level.
	if _unlocked.has(id):
		return true
	for list in [DRESSES, HATS, HAIR]:
		var entry := _entry(list, id)
		if not entry.is_empty():
			return bool(entry.get("free", false))
	return false


func piece_name(id: String) -> String:
	for list in [DRESSES, HATS, HAIR, SKINS, FACES]:
		var entry := _entry(list, id)
		if not entry.is_empty():
			return String(entry.name)
	return id


## ------------------------------------------------------------------ unlocking

func complete_level(level_id: String) -> Array[String]:
	## Every enemy in this level is a toad. Pay the level its dress and hat once.
	## Returns the names that were just unlocked, so the level can say what she won.
	var fresh: Array[String] = []
	var ids: Array = LEVEL_REWARDS.get(level_id, [])
	for id in ids:
		var piece_id := String(id)
		if piece_id.is_empty() or is_unlocked(piece_id):
			continue
		_unlocked.append(piece_id)
		fresh.append(piece_name(piece_id))
	if not fresh.is_empty():
		save_wardrobe()
		changed.emit()
	return fresh


func goal_text(id: String) -> String:
	## Why a piece is still locked, in the words her room would use.
	for level_id in LEVEL_REWARDS.keys():
		var ids: Array = LEVEL_REWARDS[level_id]
		if ids.has(id):
			return "toad every enemy in %s" % String(LEVEL_NAMES.get(level_id, "the level"))
	return "not earned yet"


func unlocked_count() -> int:
	var total := 0
	for list in [DRESSES, HATS, HAIR]:
		for item in list:
			var entry: Dictionary = item
			if is_unlocked(String(entry.id)):
				total += 1
	return total


## ------------------------------------------------------------------ saving

func save_wardrobe() -> bool:
	var config := ConfigFile.new()
	config.set_value("clothes", "unlocked", PackedStringArray(_unlocked))
	config.set_value("clothes", "dress", _dress)
	config.set_value("clothes", "hat", _hat)
	config.set_value("clothes", "hair", _hair)
	config.set_value("clothes", "skin", _skin)
	config.set_value("clothes", "face", _face)
	return config.save(PATH) == OK


func load_wardrobe() -> bool:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return false
	_unlocked.clear()
	for id in config.get_value("clothes", "unlocked", PackedStringArray()):
		_unlocked.append(String(id))
	var saved_dress := String(config.get_value("clothes", "dress", START_DRESS))
	_dress = saved_dress if has_dress(saved_dress) and is_unlocked(saved_dress) else START_DRESS
	var saved_hat := String(config.get_value("clothes", "hat", START_HAT))
	_hat = saved_hat if has_hat(saved_hat) and is_unlocked(saved_hat) else START_HAT
	var saved_hair := String(config.get_value("clothes", "hair", START_HAIR))
	_hair = saved_hair if has_hair(saved_hair) and is_unlocked(saved_hair) else START_HAIR
	var saved_skin := String(config.get_value("clothes", "skin", START_SKIN))
	_skin = saved_skin if has_skin(saved_skin) else START_SKIN
	var saved_face := String(config.get_value("clothes", "face", START_FACE))
	_face = saved_face if has_face(saved_face) else START_FACE
	return true


func _entry(list: Array, id: String) -> Dictionary:
	for item in list:
		var entry: Dictionary = item
		if String(entry.id) == id:
			return entry
	return {}
