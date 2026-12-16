class_name RankScreen extends CanvasLayer
## §9.4: S/A/B/C from time, props broken, hearts lost and toads collected. The seed is
## printed here and can be rerolled, so a bad layout is never a run-ender.

var player: Girl
var _panel: Control
var _visible := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 7
	visible = false
	GameState.run_finished.connect(_show_rank)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_panel)
	_panel.draw.connect(_draw_panel)


func _show_rank() -> void:
	if _visible:
		return
	_visible = true
	visible = true
	DestructionManager.fanfare()
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _panel == null:
		_build()
	_panel.queue_redraw()


func _draw_panel() -> void:
	var w := 1600.0
	var font := ThemeDB.fallback_font
	var rank := GameState.rank()
	var lines := [
		"THE PLAYGROUND",
		"",
		"rank %s" % rank,
		"",
		"props broken      %d" % GameState.props_broken,
		"monsters un-cursed %d" % GameState.monsters_uncursed,
		"toads left behind %d" % GameState.toads_made,
		"hearts lost       %d" % GameState.hearts_lost,
		"time              %d:%02d" % [int(GameState.elapsed) / 60, int(GameState.elapsed) % 60],
		"",
		"seed %d" % SeedRNG.seed_value,
		"",
		"press R to play a new seed",
	]
	var y := 170.0
	for i in lines.size():
		var size := 44 if i == 0 else (64 if i == 2 else 26)
		var colour := Color(1, 0.92, 0.7) if i == 0 else (Color(1, 0.85, 0.45) if i == 2 else Color(0.92, 0.9, 0.85))
		_panel.draw_string(font, Vector2(w * 0.5 - 500.0, y), lines[i], HORIZONTAL_ALIGNMENT_CENTER, 1000.0, size, colour)
		y += size + 14.0
