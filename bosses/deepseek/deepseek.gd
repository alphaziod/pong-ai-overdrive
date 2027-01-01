extends ReworkRule

const DELAY := 0.085
const BAT_X := 272.0
var compressed: Array[Dictionary] = []
var blackout := 0.0
var tip := Vector2(335, 225)
var spring := Vector2.ZERO
var flash := 0.0
var arm := 1.0

func _init() -> void:
	tint = "#50dbea"

func id() -> String:
	return "deepseek"

func attacks() -> Array[String]:
	return ["flipper", "lanterne"]

func hack() -> Array:
	return ["+ PRESSION / FLIPPER" if attack == "flipper" else "+ EXTINCTION"]

func holds_ball() -> bool:
	return not compressed.is_empty()

func start(f: OverdriveFight) -> void:
	choose(f)
	active = true
	if attack == "lanterne":
		blackout = 1.55 + f.rng.next() * 1.4
		cue(f, "off", 200, 125)
	else:
		arm = -1 if f.me < 146 else 1
		tip = Vector2(330, 146 + arm * 87)
		spring = Vector2.ZERO
		cue(f, "uncoil", tip.x, tip.y)

func stop(f: OverdriveFight) -> void:
	active = false
	if blackout > 0:
		cue(f, "on", 200, 125)
	blackout = 0

func clear(f: OverdriveFight) -> void:
	compressed.clear()
	active = false
	blackout = 0
	flash = 0
	dark = 0

func always(f: OverdriveFight, dt: float) -> void:
	if blackout > 0:
		blackout = maxf(0, blackout - dt)
		if blackout == 0:
			cue(f, "on", 200, 125)
	dark = move_toward(dark, 1 if blackout > 0 else 0, dt * (10 if blackout > 0 else 3.8))
	flash = maxf(0, flash - dt)
	for i in range(compressed.size() - 1, -1, -1):
		var hold := compressed[i]
		hold.left -= dt
		if hold.left > 0:
			continue
		var b: PongBall = hold.ball
		var force := minf(1.19, 865.0 / maxf(1, absf(b.vx)))
		b.vx *= force
		b.vy *= force
		release(f, b)
		compressed.remove_at(i)
		cue(f, "burst", b.x, b.y)
	for i in range(f.balls.size() - 1, -1, -1):
		var b := f.balls[i]
		if b.paddle_side < 0:
			continue
		take(f, b)
		compressed.append({"ball": b, "left": DELAY})
		cue(f, "squeeze", b.x, b.y)

func step(f: OverdriveFight, dt: float) -> void:
	if attack != "flipper":
		return
	var goal := Vector2(330, 146 + arm * 88)
	if turn == 0:
		for b in f.balls:
			if b.fresh or b.vx <= 0 or b.x > BAT_X + b.vx * dt:
				continue
			var eta := (BAT_X - b.x) / b.vx
			var y := 50.0 + 192.0 - absf(fposmod(b.y + b.vy * eta - 50, 384) - 192)
			goal = Vector2(BAT_X + 9, y)
			if eta <= 0 and tip.distance_to(goal) < 22:
				turn = 1
				tip = goal
				spring = Vector2(-780, -arm * 190)
				flash = 0.14
				shoot(f, b, b.x, b.y, 545 + 160 * hardness(f), aim(f, 22, 53, 65, 110))
				cue(f, "snap", b.x, b.y, true)
			break
	spring += ((goal - tip) * 950.0 - spring * 43.0) * dt
	tip += spring * dt

func depth() -> float:
	return maxf(dark, 0.9 if holds_ball() else 0.0)
