class_name PaddleBrain
extends RefCounted
# How well the AI plays. Intentional (owner): the level of the web version. Its last level, MAX X20, is also the level of
# every boss, whatever its rank: only the tricks get harder. The movement itself is PongCore.think(), the same as the web.
# Two things differ on purpose: with several balls it looks at the most urgent one, and an ordinary ball always comes back.

const PLAIN: float = 450.0 # slower than this and not smashed: an ordinary ball

# Where the ball reaches the paddle, walls included.
static func landing(ball: PongBall, top: float, bottom: float) -> float:
	var lo: float = top + 4.0
	var height: float = bottom - 8.0 - top
	var folded: float = fposmod(ball.y + ball.vy * maxf(0.0, 382.0 - ball.x) / ball.vx - lo, 2.0 * height)
	return lo + (2.0 * height - folded if folded > height else folded)

# The most urgent ball it can still reach, looked at again all the time. It used to stare at its first choice until the end.
static func pick(f: PongCore, top: float, bottom: float) -> PongBall:
	var top_speed: float = f.lag_speed() if f.lag > 0.0 else clampf(f.bot + f.lead() * 14.0, 190.0, f.cap)
	var best: PongBall = null
	var best_t: float = INF
	var hope: bool = false
	for ball in f.balls:
		if ball.vx <= 0.0 or ball.x > 388.0:
			continue
		var t: float = maxf(0.0, 382.0 - ball.x) / ball.vx
		var ok: bool = absf(landing(ball, top, bottom) - f.them) - f.half(1) - 4.0 <= top_speed * t
		if (ok and not hope) or (ok == hope and t < best_t):
			best = ball
			best_t = t
			hope = ok
	return best

# How far off it can aim (arcade.js think): the faster the ball, the further. It gets sharper when the player leads.
static func spread(f: PongCore, speed: float) -> float:
	if f.rally < 3:
		return 15.0
	return clampf((f.miss + speed / 14.0 - f.lead() * 4.0) * clampf((speed - 130.0) / 230.0, 0.3, 1.35), 15.0, 170.0)

static func aim(f: PongCore, ball: PongBall) -> void:
	var speed: float = f.felt(ball.vx)
	ball.miss = (f.rng.next() + f.rng.next() - 1.0) * spread(f, speed)
	ball.has_miss = true
	if ball.fire == 0 and speed < PLAIN:
		ball.miss = clampf(ball.miss, -f.half(1) * 0.9, f.half(1) * 0.9)
