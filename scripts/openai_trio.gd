class_name OpenAITrio
extends RefCounted

# By level: how long before the shot, its speed, and how often the paddles are shuffled like cups (the red ball stays on the real one).
const LEAD: Array[float] = [1.45, 1.2, 0.95, 0.95, 0.85]
const SLOW: Array[float] = [380.0, 430.0, 460.0, 480.0, 500.0]
const FAST: Array[float] = [440.0, 540.0, 640.0, 640.0, 640.0]
const SHUFFLES: Array[int] = [0, 0, 0, 2, 3]
const SHUFFLE: float = 0.26

var current: Dictionary = {}
var gone: Dictionary = {}

func clear() -> void:
	current.clear()
	gone.clear()

func active() -> bool:
	return not current.is_empty()

func paddle_y(index: int) -> float:
	return paddle_y_at(index, float(current["t"]))

func paddle_y_at(index: int, time_value: float) -> float:
	var k: float = clampf(time_value / 0.35, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - k, 3.0)
	var ys: Array = current["positions"].duplicate()
	for s in current["swaps"]:
		var u: float = smoothstep(0.0, 1.0, (time_value - float(s["t"])) / SHUFFLE)
		var a: float = ys[s["a"]]
		var b: float = ys[s["b"]]
		ys[s["a"]] = lerpf(a, b, u)
		ys[s["b"]] = lerpf(b, a, u)
	return float(current["from"]) + (float(ys[index]) - float(current["from"])) * eased

func start(fight: OverdriveFight, ball: PongBall) -> void:
	var positions: Array[float] = []
	for base_y in [84.0, 146.0, 208.0]:
		positions.append(base_y + fight.rng.next() * 17.0 - 8.0)
	var lv: int = fight.level()
	var swaps: Array = []
	for i in range(SHUFFLES[lv]):
		var a: int = fight.rng.next_int(3)
		swaps.append({"t": 0.45 + float(i) * (SHUFFLE + 0.05), "a": a, "b": (a + 1 + fight.rng.next_int(2)) % 3})
	current = {
		"swaps": swaps, "level": lv,
		"ball": ball, "from": fight.them, "positions": positions,
		"real": fight.rng.next_int(3), "t": 0.0,
		"end": LEAD[lv] + float(swaps.size()) * SHUFFLE + fight.extra_rng.next() * (0.75 if lv < 3 else 0.35),
		"speed": maxf(absf(ball.vx), fight.pace()),
	}
	BossCheat.let_go(ball)
	fight.balls.erase(ball)
	fight._event("trio_start", {"real": current["real"], "positions": positions.duplicate()})

func step(fight: OverdriveFight, dt: float) -> void:
	if not gone.is_empty():
		gone["t"] = float(gone["t"]) - dt
		if float(gone["t"]) <= 0.0:
			gone.clear()
	if current.is_empty():
		return
	current["t"] = float(current["t"]) + dt
	var real: int = current["real"]
	fight.them = paddle_y(real)
	fight.speed = 0.0
	fight.eye = null
	fight.lag = 0.0
	fight.hit[1] = 0.0
	if float(current["t"]) < float(current["end"]):
		return
	var ball: PongBall = current["ball"]
	var velocity: float = clampf(float(current["speed"]) * 1.6, SLOW[int(current["level"])], FAST[int(current["level"])])
	var target: float = 62.0 + fight.rng.next() * 168.0
	ball.x = 370.0
	ball.y = fight.them
	ball.vx = -velocity
	ball.vy = (target - ball.y) / (346.0 / velocity)
	ball.clear_miss()
	ball.was = -1.0
	ball.trail.clear()
	fight.balls.append(ball)
	var remaining: Array = []
	for i in range(3):
		if i != real:
			remaining.append(paddle_y(i))
	gone = {"positions": remaining, "t": 0.45}
	current.clear()
	fight.hit[1] = 0.15
	fight._event("trio_shot", {"x": ball.x, "y": ball.y, "speed": velocity, "target": target})
