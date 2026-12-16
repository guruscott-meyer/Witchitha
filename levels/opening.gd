class_name Opening extends Node
## The first minute of the chapter, in order: walk, aim, cast, break, then the loop.
## Every step waits until the player does the thing, and the line at the bottom of the
## screen says what to do. It uses the props that are already in the level: no props
## are made here, and the guide stops on its own once the loop is understood.

enum Step { WALK, AIM, CAST, BREAK, DONE }

## A short walk is enough to show that the keys work.
const WALK_DISTANCE := 2.5
## How long the closing line stays up after the last step.
const END_TIME := 7.0

const TEXT := [
	"Walk with WASD.",
	"Aim with the mouse. Put the ring on a pot, a crate or a plant.",
	"Left click to cast. The spell follows the ring.",
	"Break it. A spell breaks it, or the wand does when you are close.",
]
const END_LINE := "That is the loop. Break props for glitter, and ring the bell at the far end."

var player: Girl
var hud: HUD
var step := Step.WALK

var _walk_from := Vector3.ZERO
var _broken_at := 0
var _end_time := 0.0


func _ready() -> void:
	if player == null or hud == null:
		set_process(false)
		return
	_walk_from = player.global_position
	player.caster.cast_fired.connect(_on_cast_fired)
	_show()


func _show() -> void:
	if step == Step.DONE:
		hud.guide_text = END_LINE
		_end_time = END_TIME
		return
	hud.guide_text = TEXT[step]


func _process(delta: float) -> void:
	if step == Step.DONE:
		_end_time -= delta
		if _end_time <= 0.0:
			hud.guide_text = ""
			queue_free()
		return
	if not GameState.running or get_tree().paused:
		return
	match step:
		Step.WALK:
			if player.global_position.distance_to(_walk_from) >= WALK_DISTANCE:
				step = Step.AIM
				_show()
		Step.AIM:
			# The ring must be on something she can break, so the next two steps work.
			if _prop_in_ring():
				step = Step.CAST
				_show()
		Step.BREAK:
			if GameState.props_broken > _broken_at:
				step = Step.DONE
				_show()


func _prop_in_ring() -> bool:
	var target := player.caster.aim_target()
	return target != null and target.is_in_group("breakable")


func _on_cast_fired() -> void:
	## The cast step ends on the click, not on the hit: a miss still taught the button.
	if step != Step.CAST:
		return
	_broken_at = GameState.props_broken
	step = Step.BREAK
	_show()
