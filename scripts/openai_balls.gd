class_name OpenAIBalls
extends RefCounted

# By level (owner: easy to understand first, then vile): balls in all, where the lies vanish, and how often the real one
# trades places with a lie in full flight. The real one is always red.
const COUNT: Array[int] = [2, 3, 5, 5, 7]
const VANISH: Array[float] = [160.0, 130.0, 95.0, 85.0, 75.0]
const TRADES: Array[int] = [0, 0, 0, 1, 2]

var items: Array[Dictionary] = []

func clear() -> void:
	items.clear()

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	for ball in fight.balls:
		if ball.vx < 0.0 and ball.was > 0.0 and fight.is_cheat_active("openai") and fight.hallu == 0:
			var count: int = COUNT[lv]
			var middle: int = fight.rng.next_int(count)
			ball.meta["openai_trades"] = TRADES[lv]
			for offset in range(-middle, count - middle):
				if offset == 0:
					continue
				items.append({
					"x": ball.x, "y": ball.y, "px": ball.x, "py": ball.y,
					"vx": ball.vx,
					"vy": ball.vy + offset * ((48.0 + fight.rng.next() * 32.0) * minf(1.0, 5.0 / float(count)) if count > 3 else (70.0 + fight.rng.next() * 50.0)),
					"fire": ball.fire,
				})
		var left: int = int(ball.meta.get("openai_trades", 0))
		if left > 0 and ball.vx < 0.0 and not items.is_empty() and ball.x < (215.0 if left == 1 else 285.0) and fight.ball_left(ball) > 0.42:
			ball.meta["openai_trades"] = left - 1
			_trade(fight, ball)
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
