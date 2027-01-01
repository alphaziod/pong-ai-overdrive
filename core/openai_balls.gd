class_name OpenAIBalls
extends RefCounted

# By level (owner: easy to understand first, then vile): balls in all, where the lies vanish.
# Intentional (owner, 2026-12-27): the real red ball never trades places with a lie mid-flight.
const COUNT: Array[int] = [2, 3, 5, 5, 7]
const VANISH: Array[float] = [160.0, 130.0, 95.0, 85.0, 75.0]
const TRADES: Array[int] = [0, 0, 0, 0, 0]

var items: Array[Dictionary] = []

func clear() -> void:
	items.clear()

func step(fight: OverdriveFight, dt: float, allow_spawn: bool = true) -> bool:
	var lv: int = fight.level()
	var spawned: bool = false
	for ball in fight.balls:
		if allow_spawn and not spawned and ball.vx < 0.0 and ball.was > 0.0 and fight.is_cheat_active("openai") and fight.hallu == 0:
			spawned = true
			var count: int = COUNT[lv]
			var middle: int = fight.rng.next_int(count)
			# Intentional (owner, 2026-12-27): hallucination balls slow down and scatter in every direction, once per activation.
			var slow_v: float = clampf(absf(ball.vx) * 0.68, 220.0, 290.0)
			ball.vx = -slow_v
			ball.vy = clampf(ball.vy + (fight.rng.next() - 0.5) * 240.0, -230.0, 230.0)
			for offset in range(-middle, count - middle):
				if offset == 0:
					continue
				var spread_vy: float = offset * ((68.0 + fight.rng.next() * 44.0) * minf(1.0, 5.0 / float(count)) if count > 3 else (95.0 + fight.rng.next() * 65.0))
				var raw_vy: float = clampf(ball.vy + spread_vy, -310.0, 310.0)
				if absf(raw_vy) < 55.0:
					raw_vy = (1.0 if offset > 0 else -1.0) * (65.0 + fight.rng.next() * 45.0)
				var fvx: float = -clampf(slow_v * (0.88 + fight.rng.next() * 0.28), 205.0, 325.0)
				items.append({
					"x": ball.x, "y": ball.y, "px": ball.x, "py": ball.y,
					"vx": fvx,
					"vy": raw_vy,
					"fire": ball.fire,
				})
	for fake in items:
		fake["px"] = fake["x"]
		fake["py"] = fake["y"]
		fake["x"] = float(fake["x"]) + float(fake["vx"]) * dt
		fake["y"] = float(fake["y"]) + float(fake["vy"]) * dt
		if float(fake["y"]) < 50.0 or float(fake["y"]) > 242.0:
			fake["vy"] = -float(fake["vy"])
			fake["y"] = clampf(float(fake["y"]), 50.0, 242.0)
		var min_x: float = VANISH[lv]
		if float(fake["x"]) < maxf(min_x, 24.0 + absf(float(fake["vx"])) * 0.18):
			fake["dead"] = true
	items = items.filter(func(fake: Dictionary) -> bool: return not fake.has("dead"))
	return spawned

func _trade(fight: OverdriveFight, ball: PongBall) -> void:
	var fake: Dictionary = items[fight.rng.next_int(items.size())]
	if absf(float(fake["x"]) - ball.x) > 30.0:
		return
	var y: float = ball.y
	var vy: float = ball.vy
	BossCheat.let_go(ball)
	ball.y = float(fake["y"])
	ball.vy = float(fake["vy"])
	ball.trail.clear()
	ball.clear_miss()
	fake["y"] = y
	fake["py"] = y
	fake["vy"] = vy
	fight.emit_sfx("whoosh")
	fight.emit_bang(ball.x, ball.y, "#ff5263", 1)
