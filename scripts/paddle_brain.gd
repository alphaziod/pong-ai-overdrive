class_name PaddleBrain
extends RefCounted
# How well the AI plays. Intentional (owner): the level of the web version. Its last level, MAX X20, is also the level of
# every boss, whatever its rank: only the tricks get harder. The movement itself is PongCore.think(), the same as the web.
# Two things differ on purpose: with several balls it looks at the most urgent one, and an ordinary ball always comes back.

const PLAIN: float = 620.0 # slower than this and not smashed: an ordinary ball, never randomly dropped

# Where the ball reaches the paddle, walls included.
static func landing(ball: PongBall, top: float, bottom: float) -> float:
	var lo: float = top + 4.0
	var height: float = bottom - 8.0 - top
	var folded: float = fposmod(ball.y + ball.vy * maxf(0.0, 382.0 - ball.x) / ball.vx - lo, 2.0 * height)
	return lo + (2.0 * height - folded if folded > height else folded)

# The series of Mapper go faster than his other balls (owner, 2026-12-26): his paddle runs as much faster, so he plays them as he did before.
static func legs(ball: PongBall) -> float:
	return float(ball.meta.get("legs", 1.0))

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
		var ok: bool = absf(landing(ball, top, bottom) - f.them) - f.half(1) - 4.0 <= top_speed * legs(ball) * t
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
	if ball.meta.has("mapper_rail"):
		ball.miss = 0.0
		ball.has_miss = true
		return
	var speed: float = f.felt(ball.vx)
	ball.miss = (f.rng.next() + f.rng.next() - 1.0) * spread(f, speed)
	ball.has_miss = true
	if ball.fire == 0 and speed < PLAIN:
		ball.miss = clampf(ball.miss, -f.half(1) * 0.9, f.half(1) * 0.9)
	# Intentional (owner, 2026-12-27): Mapperatorinator never randomly whiffs a non-rail ball landing near her paddle;
	# see MapperCheat.move_ai() for her dedicated BPM-calibrated AI & Full-Combo miss invariants.
	if f.ai_id == "mapper" and absf(landing(ball, f.TOP, f.BOTTOM) - f.them) < 68.0:
		ball.miss = clampf(ball.miss, -f.half(1) * 0.85, f.half(1) * 0.85)

# Intentional (owner, 2026-12-27): human-reactive movement for every boss. Instead of omnisciently snapping
# to the exact wall-bounce pixel from x=24 and freezing like a robot, bosses shadow the play, react after a
# brief human beat, read wall bounces on approach before pulling off athletic clutch saves, angle returns with
# a last-instant cut, and dive late on misses instead of parking motionless next to the ball.
static func move(f: OverdriveFight, dt: float, top: float, bottom: float) -> void:
	# Intentional (owner, 2026-12-27): Mapperatorinator has her own BPM-calibrated AI (MapperCheat.move_ai)
	# so her positioning, jump tracking, and Full-Combo misses stay consistent across every osu! map.
	if f.ai_id == "mapper" and f.cheats.has("mapper"):
		f.cheats["mapper"].move_ai(f, dt, top, bottom)
		return
	var pad_h: float = f.half(1)
	var lo_pad: float = top + pad_h
	var hi_pad: float = bottom - pad_h
	var top_speed: float = f.lag_speed() if f.lag > 0.0 else clampf(f.bot + f.lead() * 14.0, 190.0, f.cap)
	var accel: float = 2200.0
	var gain: float = 9.0
	var goal: float = 146.0 + (f.them - 146.0) * 0.55

	# Idle/defensive shadowing while ball travels toward the player: stay alert instead of parking dead center.
	if f.eye == null:
		var watch: PongBall = null
		var best_x: float = 999.0
		for b in f.balls:
			if b.x < best_x:
				best_x = b.x
				watch = b
		if watch != null:
			var shadow: float = 146.0 + (watch.y - 146.0) * 0.42
			goal = clampf(shadow, lo_pad + 8.0, hi_pad - 8.0)
			top_speed *= 0.68
		goal = clampf(goal, lo_pad, hi_pad)
		var want_idle: float = clampf((goal - f.them) * 5.5, -top_speed, top_speed)
		f.speed += clampf(want_idle - f.speed, -1400.0 * dt, 1400.0 * dt)
		f.them = clampf(f.them + f.speed * dt, lo_pad, hi_pad)
		return

	var b: PongBall = f.eye
	top_speed *= legs(b)

	# During Mapper's player combo rail, track the cursor directly so the boss stays engaged with the pattern.
	if b.meta.has("mapper_rail"):
		goal = clampf(b.y, lo_pad, hi_pad)
		var want_r: float = clampf((goal - f.them) * 9.0, -top_speed, top_speed)
		f.speed += clampf(want_r - f.speed, -accel * dt, accel * dt)
		f.them = clampf(f.them + f.speed * dt, lo_pad, hi_pad)
		return

	var land: float = landing(b, top, bottom)
	var time_left: float = maxf(0.0, 382.0 - b.x) / maxf(1.0, b.vx)
	var miss_off: float = b.miss * clampf(pad_h / 18.0, 1.0, 1.4) * 0.9
	var mapped_shot: bool = bool(b.meta.get("mapper_sync", false))

	# Per-shot perceptual state; resets on a new incoming shot or after a wall bounce / sharp deflection.
	var read: Dictionary = b.meta.get("ai_read", {})
	var new_shot: bool = read.is_empty() or b.x < float(read.get("last_x", 999.0)) - 1.0 or absf(float(read.get("vy", 0.0)) - b.vy) > 35.0
	if new_shot:
		var is_rebound: bool = not read.is_empty() and b.x >= float(read.get("last_x", 999.0)) - 1.0 and signf(float(read.get("vy", 0.0))) != signf(b.vy) and absf(b.vy) > 40.0
		var react_t: float = 0.0 if mapped_shot else (0.025 if is_rebound else clampf(time_left * 0.14, 0.035, 0.115))
		# Last-instant cut angles the return away from the player (ball.vy ~ (ball.y - them)).
		var cut_dir: float = -1.0 if f.me < land else 1.0
		var cut_px: float = cut_dir * (4.0 + f.rng.next() * 6.0)
		var drift_px: float = (f.rng.next() * 2.0 - 1.0) * minf(26.0, time_left * 38.0)
		read = {"t": 0.0, "react": react_t, "vy": b.vy, "cut": cut_px, "drift": drift_px, "hold_y": f.them, "last_x": b.x}
		b.meta["ai_read"] = read
	read["t"] = float(read["t"]) + dt
	read["last_x"] = b.x
	var age: float = float(read["t"])

	var outrun_perfect: bool = mapped_shot and absf(b.miss) > 0.01 and absf(b.miss) < 2.0
	var intended_miss: bool = absf(miss_off) >= pad_h + 4.0

	if outrun_perfect:
		# Mapper beaten perfect: sprint full speed toward the ball all the way — genuinely outrun.
		goal = clampf(land + miss_off, lo_pad, hi_pad)
	elif intended_miss:
		# Hard miss: hesitate / lean into the wrong read early, then dive late toward the real ball once too late to touch.
		var wrong_y: float = clampf(land + miss_off * 1.15, lo_pad, hi_pad)
		var dist_to_edge: float = maxf(0.0, absf(land - f.them) - (pad_h + 6.0))
		var max_reach: float = maxf(top_speed, absf(f.speed)) * time_left
		if dist_to_edge > max_reach + 8.0:
			goal = clampf(land, lo_pad, hi_pad)
		else:
			goal = wrong_y
			top_speed *= 0.80
			gain = 5.0
	else:
		# Catchable ball: react, read wall bounces naturally, clutch-dive when late, and slice on strike.
		var raw_y: float = b.y + b.vy * time_left
		var will_bounce: bool = raw_y < top + 4.0 or raw_y > bottom - 4.0
		var cut_safe: float = clampf(miss_off + float(read["cut"]), -(pad_h - 4.0), pad_h - 4.0)
		var strike_off: float = cut_safe if absf(miss_off) < pad_h - 2.0 else miss_off
		var true_goal: float = clampf(land + (strike_off if time_left < 0.22 else miss_off), lo_pad, hi_pad)

		var dist_need: float = absf(true_goal - f.them)
		var need_t: float = dist_need / maxf(120.0, top_speed * 0.86) + 0.07

		if time_left <= need_t + 0.05:
			# Crunch time / clutch save: explode straight to true_goal with athletic dive burst if far.
			goal = true_goal
			if dist_need > 32.0 and time_left < need_t + 0.03:
				top_speed *= 1.26
				accel = 3800.0
				gain = 12.0
		elif age < float(read["react"]):
			# Brief human reaction window right after player hit.
			goal = clampf(float(read["hold_y"]) + clampf(b.y - float(read["hold_y"]), -14.0, 14.0), lo_pad, hi_pad)
			top_speed *= 0.45
		elif will_bounce and b.x < 255.0:
			# Human bounce reading: track toward the approaching wall before snapping onto the rebound.
			var wall_y: float = (top + 12.0) if raw_y < top + 4.0 else (bottom - 12.0)
			goal = clampf(lerpf(b.y, wall_y, 0.55), lo_pad, hi_pad)
			top_speed *= 0.85
		else:
			# Mid-flight tracking with subtle human drift that locks in smoothly before contact.
			var settle: float = clampf((time_left - 0.18) / 0.45, 0.0, 1.0)
			goal = clampf(true_goal + float(read["drift"]) * settle, lo_pad, hi_pad)
			if dist_need < 24.0:
				top_speed *= 0.78

	var want: float = clampf((goal - f.them) * gain, -top_speed, top_speed)
	f.speed += clampf(want - f.speed, -accel * dt, accel * dt)
	f.them = clampf(f.them + f.speed * dt, lo_pad, hi_pad)
