class_name FixedSteps
extends RefCounted

const STEP: float = 1.0 / 260.0
const EPSILON: float = 0.000000000001

var accumulator: float = 0.0

func alpha() -> float:
	return clampf(accumulator / STEP, 0.0, 1.0)

func advance(delta: float, core: PongCore, before_step: Callable = Callable()) -> int:
	accumulator += delta
	var count: int = 0
	while accumulator + EPSILON >= STEP:
		if before_step.is_valid():
			before_step.call()
		core.step()
		accumulator = maxf(0.0, accumulator - STEP)
		count += 1
	return count
