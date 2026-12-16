class_name FlySwarm extends Node3D
## A cloud of flies over the grass. It is only a look, with one use: a toad sees it,
## turns to it and shoots out its tongue. The flies never run out, so a yard full of
## toads can keep taking them all afternoon.

## How far the swarm wanders from the spot it was put, and how high above the ground
## it hangs. Each swarm gets its own reach between these bounds, and its own pace, so
## the swarms over the park roam apart instead of circling in step.
const DRIFT_MIN := 2.6
const DRIFT_MAX := 4.8
const FLY_HEIGHT := 0.7
const FLY_COUNT := 30
const FLY_COLOUR := Color(0.10, 0.09, 0.08)
const FLY_SIZE := 0.018
## How much open ground the yard leaves around a swarm's home, all the way round, so
## every swarm has room to move before it meets a prop.
const MIN_ROAM := 1.6
## How many bisection steps find the edge of open ground: some for the reach from
## home, and six for the stop at the edge when the wave pulls the swarm toward a prop
## or the fence.
const PROBE_STEPS := 8
const CLEAR_STEPS := 6

## A test the yard hands in: true when a spot is open ground. A swarm never hangs
## over a prop or past the fence. Left empty, the swarm roams free.
var open_at: Callable = Callable()

var _home := Vector3.ZERO
var _time := 0.0
var _reach_x := DRIFT_MIN
var _reach_z := DRIFT_MIN
var _rate := 1.0


static func make(parent: Node, pos: Vector3, is_open: Callable = Callable()) -> FlySwarm:
	## The spot is set before the swarm joins the tree, because `_ready` saves it as the
	## home the swarm wanders around.
	var swarm := FlySwarm.new()
	swarm.position = pos
	swarm.open_at = is_open
	parent.add_child(swarm)
	return swarm


func _ready() -> void:
	add_to_group("fly_swarm")
	_home = global_position
	# A different start point and a different reach each time, so the swarms do not
	# drift in step and do not all cover the same ground.
	_time = SeedRNG.randf_range(0.0, 40.0)
	_reach_x = SeedRNG.randf_range(DRIFT_MIN, DRIFT_MAX)
	_reach_z = SeedRNG.randf_range(DRIFT_MIN, DRIFT_MAX)
	_rate = SeedRNG.randf_range(0.8, 1.25)
	if open_at.is_valid():
		# Turn the wave away from what is solid: keep the reach inside the open ground
		# on each side of home, so the swarm swings along a prop instead of into it.
		_reach_x = minf(_reach_x, minf(_clear_along(1.0, 0.0), _clear_along(-1.0, 0.0)))
		_reach_z = minf(_reach_z, minf(_clear_along(0.0, 1.0), _clear_along(0.0, -1.0)))
	_build_flies()


func _clear_along(dx: float, dz: float) -> float:
	## How far from home the open ground reaches along one ground axis.
	var far := _home + Vector3(dx, 0.0, dz) * DRIFT_MAX
	if open_at.call(far):
		return DRIFT_MAX
	var low := 0.0
	var high := DRIFT_MAX
	for _i in PROBE_STEPS:
		var mid := (low + high) * 0.5
		if open_at.call(_home + Vector3(dx, 0.0, dz) * mid):
			low = mid
		else:
			high = mid
	return low


func _build_flies() -> void:
	## A ball of small dark bodies that wander inside the ball. No glow: flies are not
	## glitter, and an additive dark speck shows up as nothing at all. They are round,
	## not square, and they hold their colour until the end of their life, so a swarm
	## reads as a knot of flies and not as a puff of dust.
	var cloud := Grey.glitter_cloud(self, FLY_COLOUR, FLY_COUNT, 0.42, FLY_SIZE, 1.5, true, false, false)
	cloud.preprocess = 0.0
	var process := cloud.process_material as ParticleProcessMaterial
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 0.15
	process.initial_velocity_max = 0.5
	var solid := Gradient.new()
	solid.set_color(0, Color(1, 1, 1, 1.0))
	solid.set_color(1, Color(1, 1, 1, 0.0))
	solid.add_point(0.75, Color(1, 1, 1, 1.0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = solid
	process.color_ramp = ramp


func _process(delta: float) -> void:
	## A slow wander over a few metres of lawn, so a swarm is never in the same place
	## twice and is never long out of a toad's reach. Two waves of different lengths
	## each way keep it from tracing the same loop over and over.
	_time += delta * _rate
	var want := _home + Vector3(
		(sin(_time * 0.37) * 0.75 + sin(_time * 0.19 + 1.3) * 0.25) * _reach_x,
		sin(_time * 0.53) * 0.14,
		(cos(_time * 0.29) * 0.75 + sin(_time * 0.13 + 0.4) * 0.25) * _reach_z)
	if not open_at.is_valid() or open_at.call(want):
		global_position = want
		return
	# The wave pulls the swarm into a prop or the fence. Stop at the last open spot
	# on the way there, so the swarm turns away from the solid thing and hangs over
	# open ground.
	var here := global_position
	var low := 0.0
	var high := 1.0
	for _i in CLEAR_STEPS:
		var mid := (low + high) * 0.5
		if open_at.call(here.lerp(want, mid)):
			low = mid
		else:
			high = mid
	global_position = here.lerp(want, low)
