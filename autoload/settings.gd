extends Node
## The player's settings: mouse sensitivity, inverted look, volume, reticle size and
## the sticker replacement warning. They live in user://settings.cfg, so a new
## session starts with the same feel.
## Every screen reads this object and keeps no copy of its own.

const PATH := "user://settings.cfg"
const SENSITIVITY_MIN := 0.25
const SENSITIVITY_MAX := 3.0
const RETICLE_MIN := 0.5
const RETICLE_MAX := 2.0
const DEFAULT_SENSITIVITY := 1.0
const DEFAULT_VOLUME := 0.8
const DEFAULT_RETICLE := 1.0

var sensitivity := DEFAULT_SENSITIVITY
var invert_y := false
var volume := DEFAULT_VOLUME
var reticle_size := DEFAULT_RETICLE
var skip_replace_warning := false

signal changed


func _ready() -> void:
	load_settings()


func load_settings(at: String = PATH) -> bool:
	## Reads the file and applies it. A missing or broken file keeps the defaults.
	var config := ConfigFile.new()
	if config.load(at) != OK:
		apply_audio()
		return false
	sensitivity = clampf(float(config.get_value("mouse", "sensitivity", DEFAULT_SENSITIVITY)),
		SENSITIVITY_MIN, SENSITIVITY_MAX)
	invert_y = bool(config.get_value("mouse", "invert_y", false))
	volume = clampf(float(config.get_value("audio", "volume", DEFAULT_VOLUME)), 0.0, 1.0)
	reticle_size = clampf(float(config.get_value("hud", "reticle_size", DEFAULT_RETICLE)),
		RETICLE_MIN, RETICLE_MAX)
	skip_replace_warning = bool(config.get_value("hud", "skip_replace_warning", false))
	apply_audio()
	changed.emit()
	return true


func save_settings(at: String = PATH) -> bool:
	var config := ConfigFile.new()
	config.set_value("mouse", "sensitivity", sensitivity)
	config.set_value("mouse", "invert_y", invert_y)
	config.set_value("audio", "volume", volume)
	config.set_value("hud", "reticle_size", reticle_size)
	config.set_value("hud", "skip_replace_warning", skip_replace_warning)
	return config.save(at) == OK


func reset_defaults() -> void:
	sensitivity = DEFAULT_SENSITIVITY
	invert_y = false
	volume = DEFAULT_VOLUME
	reticle_size = DEFAULT_RETICLE
	skip_replace_warning = false
	apply_audio()
	changed.emit()


func set_sensitivity(value: float) -> void:
	sensitivity = clampf(value, SENSITIVITY_MIN, SENSITIVITY_MAX)
	changed.emit()


func set_invert_y(value: bool) -> void:
	invert_y = value
	changed.emit()


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	apply_audio()
	changed.emit()


func set_reticle_size(value: float) -> void:
	reticle_size = clampf(value, RETICLE_MIN, RETICLE_MAX)
	changed.emit()


func set_skip_replace_warning(value: bool) -> void:
	skip_replace_warning = value
	changed.emit()


func apply_audio() -> void:
	## The demo has one bus, Master. Zero volume is silence, not minus infinity dB.
	AudioServer.set_bus_mute(0, volume <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
