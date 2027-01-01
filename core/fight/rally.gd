extends RefCounted

const CORNER_START_PX := 26.0
const CORNER_END_PX := 10.0
const MIN_FORCE := 0.18
const RECOVERY := 0.15

# A hard return builds pressure. Slow, flat exchanges let the defender recover.
static func force(ball: PongBall) -> float:
	var speed := clampf((absf(ball.vx) - 260.0) / 520.0, 0.0, 1.0)
	var angle := clampf(absf(ball.vy) / maxf(1.0, absf(ball.vx)) / 0.55, 0.0, 1.0)
	return 0.45 * speed + 0.25 * angle + (0.30 if ball.smashed else (0.12 if ball.fire else 0.0))

static func press(f: PongCore, ball: PongBall) -> bool:
	var power := force(ball)
	var gain := power * 0.38 + minf(0.10, f.rally * 0.008) if power >= MIN_FORCE else -RECOVERY
	f.guard_pressure = maxf(0.0, f.guard_pressure + gain)
	if f.guard_pressure < 1.0:
		return false
	f.guard_pressure = 0.0
	return true

# Measured from the first reachable ball centre, not the wall.
static func corner(f: PongCore) -> float:
	return lerpf(CORNER_START_PX, CORNER_END_PX, float(f.score[0]) / maxi(1, f.limit(0) - 1))

static func critical(f: PongCore, ball: PongBall) -> bool:
	var edge := minf(ball.y - PongCore.TOP, PongCore.BOTTOM - ball.y) - 4.0
	return not ball.fresh and edge >= 0.0 and edge <= corner(f)

static func intensity(f: PongCore, ball: PongBall, side: int, crit: bool) -> float:
	var streak := maxf(minf(1.0, f.rally / 14.0), minf(1.0, f.goal_series(side) / 4.0))
	return clampf(0.65 * force(ball) + 0.25 * streak + (0.2 if crit or ball.guard_break else 0.0), 0.0, 1.0)
