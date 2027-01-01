extends ReworkRule

const DELAY := 0.350
const BAT_X := 272.0
const SNAP_SEC := 0.16
var compressed: Array[Dictionary] = []
var blackout := 0.0
var tip := Vector2(335, 225)
var spring := Vector2.ZERO
var flash := 0.0
var arm := 1.0
var strokes := 0
var volleys := 0
var returning: PongBall

func _init() -> void:
	custom_trail = true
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
	returning = null
	if attack == "flipper":
		strokes = 2 if volleys == 0 and not f.rage else 3
		volleys += 1
		arm = -1 if f.me < 146 else 1
		_rest()
		cue(f, "uncoil", tip.x, tip.y)

func _rest() -> void:
	tip = Vector2(330, 146 + arm * 76)
	spring = Vector2.ZERO

func stop(f: OverdriveFight) -> void:
	active = false
	returning = null
	if blackout > 0:
		cue(f, "on", 200, 125)
	blackout = 0

func clear(_f: OverdriveFight) -> void:
	compressed.clear()
	returning = null
	active = false
	blackout = 0
	flash = 0
	dark = 0
	volleys = 0

func always(f: OverdriveFight, dt: float) -> void:
	if blackout > 0:
		blackout = maxf(0, blackout - dt)
		if blackout == 0:
			active = false
			cue(f, "on", 200, 125)
	dark = move_toward(dark, 1 if blackout > 0 else 0, dt * (10 if blackout > 0 else 3.8))
	flash = maxf(0, flash - dt)
	# Held balls survive a change of phase. Each leaves from the actual point of contact.
	for i in range(compressed.size() - 1, -1, -1):
		var hold := compressed[i]
		hold.left -= dt
		if hold.left > 0.000001:
			continue
		var b: PongBall = hold.ball
		var force := clampf(865.0 / maxf(1, absf(b.vx)), 1.0, 1.34)
		b.vx *= force
		b.vy *= force
		release(f, b)
		compressed.remove_at(i)
		f._event("spell", {"cue":"burst", "x":b.x, "y":b.y, "velocity":Vector2(b.vx,b.vy)})
	for i in range(f.balls.size() - 1, -1, -1):
		var b := f.balls[i]
		if b.paddle_side < 0:
			continue
		take(f, b)
		compressed.append({"ball": b, "left": DELAY})
		cue(f, "squeeze", b.x, b.y)

func step(f: OverdriveFight, dt: float) -> void:
	if not active:
		return
	if f.hold > 0 and f.rally == 0:
		stop(f)
		dark = 0
		return
	if attack == "lanterne":
		_lantern(f)
	else:
		_flipper(f,dt)

func _lantern(f: OverdriveFight) -> void:
	# Spend darkness on two incoming shots, never on a serving countdown.
	if blackout > 0:
		hold_open(f)
	for b in f.balls:
		if b.paddle_side == 1 and turn == 0:
			turn = 1
			blackout = 4.6
			cue(f, "off", b.x, b.y)
		elif b.paddle_side == 0 and blackout > 0:
			turn += 1
			if turn == 3:
				stop(f)
				return

func _flipper(f: OverdriveFight, dt: float) -> void:
	if returning != null and not f.balls.has(returning):
		# A lost Fork branch can disappear without triggering a new serve.
		stop(f)
		return
	if turn == strokes and flash <= 0:
		stop(f)
		return
	if turn < strokes and (turn > 0 or holds_ball()):
		hold_open(f)
	var goal := Vector2(330,146+arm*76)
	if returning != null and returning.paddle_side == 0 and turn < strokes:
		# Only a player return re-arms the opposite bat. A second Fork ball cannot do it.
		arm = -arm
		_rest()
		returning = null
	if returning == null and turn < strokes:
		for b in f.balls:
			if b.fresh or b.vx <= 0 or b.x > BAT_X + b.vx * dt:
				continue
			var eta := (BAT_X - b.x) / b.vx
			var y := 242.0 - absf(fposmod(b.y + b.vy * eta - 50, 384) - 192)
			goal = Vector2(BAT_X + 9, y)
			if eta <= 0 and tip.distance_to(goal) < 22:
				turn += 1
				returning = b
				tip = goal
				spring = Vector2(-1050, -arm * 335)
				flash = SNAP_SEC
				var speed := 550 + 42 * (turn-1) + 145 * hardness(f)
				shoot(f,b,b.x,b.y,speed,aim(f,28,58,65,110))
				cue(f,"snap",b.x,b.y,true)
			break
	if flash > 0:
		goal = tip + Vector2(-4, -arm*1.5)
	spring += ((goal - tip) * 950.0 - spring * 43.0) * dt
	tip += spring * dt
