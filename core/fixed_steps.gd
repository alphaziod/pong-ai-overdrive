class_name FixedSteps
extends RefCounted

const STEP: float = 1.0 / 260.0
const EPSILON: float = 0.000000000001

var accumulator: float = 0.0

func alpha() -> float:
	return clampf(accumulator / STEP, 0.0, 1.0)

func advance(delta: float, core: PongCore, before_step: Callable = Callable(), heard: float = NAN) -> int:
	accumulator += delta
	var count: int = 0
	# Use the loop counter directly. GDScript closures capture scalar counters by value.
	var fight := core as OverdriveFight if not is_nan(heard) else null
	var steps := floori((accumulator + EPSILON) / STEP)
	var start := fight.song_heard_time if fight != null else 0.0
	var interpolate := false
	if fight != null:
		if fight.song_clock_live and heard < start and start - heard < 0.05:
			heard = start
		interpolate = fight.song_clock_live and steps > 1 and heard > start and heard - start < 0.10
		if not interpolate:
			fight.song_heard_time = heard
	while accumulator + EPSILON >= STEP:
		if interpolate:
			fight.song_heard_time = lerpf(start, heard, float(count + 1) / steps)
		if before_step.is_valid():
			before_step.call()
		var at := fight.song_heard_time if interpolate else 0.0
		core.step()
		if interpolate and fight.song_heard_time != at:
			# A transition sought to a new song position inside the simulation.
			interpolate = false
		accumulator = maxf(0.0, accumulator - STEP)
		count += 1
	return count
