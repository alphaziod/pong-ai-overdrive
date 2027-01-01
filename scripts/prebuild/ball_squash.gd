class_name BallSquash
extends RefCounted

# Micro-animations (V2-D02): visual ball stretch on a smash and paddle flex on
# impact. Pure modifiers: the caller adds the returned values to its existing
# drawing values. No hitbox, position or event is touched.

const SMASH_STRETCH: float = 0.20 # extra stretch factor k added at smash peak (dimensionless; crisp punch without noodle-ball distortion)
const SMASH_TIME: float = 0.10 # seconds, full ball stretch decay duration (snappy at 200 BPM)
const MAX_STRETCH: float = 0.58 # ceiling on total k (~2.1x max aspect ratio instead of 2.5x; keeps across radius > 0.5)
const PADDLE_FLEX: float = 1.2 # logical px of outward horizontal offset at paddle impact (complements v1.3.0 -h_hit*25 px recoil cleanly)
const PADDLE_TIME: float = 0.15 # seconds, damped cosine flex oscillation duration (<= 0.15 s)
const TIME_EPSILON: float = 0.000001 # seconds, float accumulation guard so pulses end strictly within <= 0.15 s

# Accessibility scale, clamped to 0..1 when read: 0 disables both effects.
var amplitude: float = 1.0

var _ball: PongBall = null
var _ball_left: float = 0.0
var _paddle_left: Array[float] = [0.0, 0.0]

# Ease-out from the impact toward the end of the pulse; left = seconds remaining.
static func smash_curve(left: float) -> float:
	if left <= TIME_EPSILON:
		return 0.0
	var u: float = 1.0 - clampf(left / SMASH_TIME, 0.0, 1.0)
	var d: float = 1.0 - u
	return d * d

# Damped going-out oscillation: one cosine cycle, zero at both ends.
static func paddle_curve(left: float) -> float:
	if left <= TIME_EPSILON:
		return 0.0
	var u: float = 1.0 - clampf(left / PADDLE_TIME, 0.0, 1.0)
	var d: float = 1.0 - u
	return d * d * cos(TAU * u)

func clear() -> void:
	_ball = null
	_ball_left = 0.0
	_paddle_left[0] = 0.0
	_paddle_left[1] = 0.0

func is_active() -> bool:
	return (_ball != null and _ball_left > TIME_EPSILON) or _paddle_left[0] > TIME_EPSILON or _paddle_left[1] > TIME_EPSILON

# Paddle event: flex the hit paddle; on a smash, stretch the ball nearest to (hit_x, hit_y).
func on_paddle(side: int, smash: bool, hit_x: float, hit_y: float, balls: Array, light_mode: bool = false) -> void:
	if light_mode:
		clear()
		return
	if side == 0 or side == 1:
		_paddle_left[side] = PADDLE_TIME
	if not smash:
		return
	var target: PongBall = _nearest_ball(balls, hit_x, hit_y)
	if target != null:
		_ball = target
		_ball_left = SMASH_TIME

func update(dt: float, light_mode: bool = false) -> void:
	if light_mode:
		clear()
		return
	if dt <= 0.0:
		return
	if _ball != null:
		_ball_left -= dt
		if _ball_left <= TIME_EPSILON:
			_ball = null
			_ball_left = 0.0
	for side in range(2):
		if _paddle_left[side] > 0.0:
			_paddle_left[side] = maxf(0.0, _paddle_left[side] - dt)
			if _paddle_left[side] <= TIME_EPSILON:
				_paddle_left[side] = 0.0

# Extra stretch factor for this ball, added to the speed stretch k by the drawing.
func stretch_for(ball: PongBall, light_mode: bool = false) -> float:
	if light_mode or ball == null or _ball == null or ball != _ball:
		return 0.0
	return clampf(SMASH_STRETCH * _scale() * smash_curve(_ball_left), 0.0, MAX_STRETCH)

# Horizontal offset in logical px for this paddle, added to its drawing x.
func paddle_offset(side: int, light_mode: bool = false) -> float:
	if light_mode or side < 0 or side > 1:
		return 0.0
	var dir: float = 1.0 if side == 1 else -1.0
	return dir * PADDLE_FLEX * _scale() * paddle_curve(_paddle_left[side])

func _scale() -> float:
	return clampf(amplitude, 0.0, 1.0)

func _nearest_ball(balls: Array, hit_x: float, hit_y: float) -> PongBall:
	var best: PongBall = null
	var best_d: float = INF
	for item in balls:
		var b: PongBall = item as PongBall
		if b == null:
			continue
		var dx: float = b.x - hit_x
		var dy: float = b.y - hit_y
		var d: float = dx * dx + dy * dy
		if d < best_d:
			best_d = d
			best = b
	return best
