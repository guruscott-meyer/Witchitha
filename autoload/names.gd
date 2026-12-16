extends Node
## Her name and the cat's name. The mirror in her room writes them, and every toast that
## speaks of the cat reads her name from here.
##
## POOL is a long list of old names. The mirror shows only a handful of them each time it
## opens, and the handful never matches the one before. A player can also type a name of
## her own; that name is cleaned and kept the same way.
## The names live in user://names.cfg, so they survive a new session.

const PATH := "user://names.cfg"
const START_WITCH := "Mira"
const START_CAT := "Mochi"
const MAX_LENGTH := 18
const OFFER_COUNT := 8

const POOL := [
	"Agnes", "Constance", "Edith", "Maud", "Hilda", "Winifred", "Beatrix",
	"Prudence", "Agatha", "Myrtle", "Ophelia", "Ethel", "Cordelia", "Dorcas",
	"Millicent", "Beryl", "Gwendolyn", "Esme", "Tamsin", "Rowena", "Sybil",
	"Ursula", "Wilhelmina", "Margery", "Clarissa", "Theodora", "Elspeth",
	"Morwenna", "Hephzibah", "Letitia", "Minerva", "Philippa", "Rosalind",
	"Selina", "Tabitha", "Verity", "Alma", "Bessie", "Cecily", "Delphine",
	"Enid", "Florence", "Griselda", "Harriet", "Ivy", "Josephine", "Lavinia",
	"Nell", "Olive", "Pearl", "Ruth", "Sylvia",
]

var witch := START_WITCH
var cat := START_CAT
## The handful the drop-down showed last; it is kept on disk so the next opening
## cannot repeat it, even in a new session.
var offered: Array = []


func _ready() -> void:
	load_names()


func clean(raw: String) -> String:
	## One short line with one space between words. A line with nothing in it means
	## "keep the name she has", so a half-typed name never leaves her nameless.
	var text := raw.replace("\n", " ").replace("\t", " ").strip_edges()
	while text.contains("  "):
		text = text.replace("  ", " ")
	if text.length() > MAX_LENGTH:
		text = text.substr(0, MAX_LENGTH).strip_edges()
	return text


func offer_names() -> Array:
	## A fresh handful of old names for the drop-down. The handful is never the same
	## as the one before, so the list does not repeat itself.
	var pool := POOL.duplicate()
	pool.shuffle()
	var pick: Array = pool.slice(0, OFFER_COUNT)
	if _same_offer(pick, offered):
		for name_text in POOL:
			if not pick.has(name_text):
				pick[0] = name_text
				break
	offered = pick
	save_names()
	return offered


func _same_offer(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for name_text in a:
		if not b.has(name_text):
			return false
	return true


func set_witch_name(raw: String, persist := true) -> void:
	var text := clean(raw)
	if text.is_empty() or text == witch:
		return
	witch = text
	if persist:
		save_names()


func set_cat_name(raw: String, persist := true) -> void:
	var text := clean(raw)
	if text.is_empty() or text == cat:
		return
	cat = text
	if persist:
		save_names()


func save_names() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("names", "witch", witch)
	cfg.set_value("names", "cat", cat)
	cfg.set_value("mirror", "offered", offered)
	cfg.save(PATH)


func load_names() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	var saved_witch := clean(String(cfg.get_value("names", "witch", START_WITCH)))
	var saved_cat := clean(String(cfg.get_value("names", "cat", START_CAT)))
	if not saved_witch.is_empty():
		witch = saved_witch
	if not saved_cat.is_empty():
		cat = saved_cat
	var saved_offer = cfg.get_value("mirror", "offered", [])
	if saved_offer is Array:
		offered = saved_offer
