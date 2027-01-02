extends ReworkRule

# Single-variable configurable parameters for DeepSeek's 3 mutually exclusive spells:
# 1. 'flipper'  : alternating hydraulic tentacle volleys (no ball compression).
# 2. 'lanterne' : timed abyssal blackout for two incoming saves (no ball compression).
# 3. 'pression' : temporary exclusive High Pressure phase for BOTH players with logical
#                 environmental buildup telegraph before brutal underwater cavitation shots.
const DELAY := 0.350
const BAT_X := 272.0
const SNAP_SEC := 0.16
const PRESSURE_WARN_SEC := 1.15
const PRESSURE_ACTIVE_SEC := 5.80
const PRESSURE_MAX_HITS := 4
const PRESSURE_MIN_SPEED := 905.0
const PRESSURE_RAGE_BONUS := 95.0

var compressed: Array[Dictionary] = []
var blackout := 0.0
var tip := Vector2(335, 225)
var spring := Vector2.ZERO
var flash := 0.0
var arm := 1.0
var strokes := 0
var volleys := 0
var returning: PongBall

# Temporary High Pressure state (strictly exclusive from flipper & lanterne).
var pressure_warn := 0.0
var pressure_left := 0.0
var pressure_hits := 0
var pressure_level := 0.0 # Smooth 0..1 intensity for arena shader/vents/sonar telegraphing

func _init() -> void:
	custom_trail = true
	tint = "#50dbea"

func id() -> String:
	return "deepseek"

func attacks() -> Array[String]:
	return ["flipper", "lanterne", "pression"]

func hack() -> Array:
	match attack:
		"flipper":
			return ["+ FLIPPER ABYSSAL"]
		"lanterne":
			return ["+ EXTINCTION"]
		_:
			return ["+ HAUTE PRESSION" if pressure_warn <= 0.0 else "+ PRESSION EN HAUSSE"]

func holds_ball() -> bool:
	return not compressed.is_empty()

func is_pressure_active() -> bool:
	return active and attack == "pression" and pressure_warn <= 0.0 and pressure_left > 0.0

func start(f: OverdriveFight) -> void:
	choose(f)
	active = true
	returning = null
	pressure_warn = 0.0
	pressure_left = 0.0
	pressure_hits = 0
	if attack == "flipper":
		strokes = 2 if volleys == 0 and not f.rage else 3
		volleys += 1
		arm = -1 if f.me < 146 else 1
		_rest()
		cue(f, "uncoil", tip.x, tip.y)
	elif attack == "pression":
		# Logical environmental telegraph before High Pressure engages on both paddles.
		pressure_warn = PRESSURE_WARN_SEC
		pressure_left = PRESSURE_ACTIVE_SEC
		cue(f, "squeeze", 200.0, 146.0)

func _rest() -> void:
	tip = Vector2(330, 146 + arm * 76)
	spring = Vector2.ZERO

func stop(f: OverdriveFight) -> void:
	active = false
	returning = null
	pressure_warn = 0.0
	pressure_left = 0.0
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
	pressure_warn = 0.0
	pressure_left = 0.0
	pressure_hits = 0
	pressure_level = 0.0

func always(f: OverdriveFight, dt: float) -> void:
	if blackout > 0:
		blackout = maxf(0, blackout - dt)
		if blackout == 0:
			active = false
			cue(f, "on", 200, 125)
	dark = move_toward(dark, 1 if blackout > 0 else 0, dt * (10 if blackout > 0 else 3.8))
	flash = maxf(0, flash - dt)
	var target_p: float = 0.0
	if active and attack == "pression":
		if pressure_warn > 0.0:
			target_p = clampf(1.0 - pressure_warn / PRESSURE_WARN_SEC, 0.15, 0.65)
		elif pressure_left > 0.0:
			target_p = 1.0
	pressure_level = move_toward(pressure_level, target_p, dt * (4.5 if target_p > pressure_level else 2.8))

	# Already-compressed balls always finish releasing cleanly even if the phase ends mid-hold.
	for i in range(compressed.size() - 1, -1, -1):
		var hold := compressed[i]
		hold.left -= dt
		if hold.left > 0.000001:
			continue
		var b: PongBall = hold.ball
		# Hard-to-stop underwater cavitation torpedo release (MiniMax-like sudden snap underwater).
		var min_spd: float = PRESSURE_MIN_SPEED + (PRESSURE_RAGE_BONUS if f.rage else 0.0)
		var cur_vx: float = maxf(1.0, absf(b.vx))
		var boost: float = clampf(min_spd / cur_vx, 1.25, 2.35)
		b.vx *= boost
		# Slightly steepen vertical pressure drift so returns stay dangerous and tricky to catch.
		var drift: float = signf(146.0 - b.y) * 55.0 if absf(b.vy) < 95.0 else 0.0
		b.vy = clampf(b.vy * minf(1.38, boost) + drift, -420.0, 420.0)
		release(f, b)
		compressed.remove_at(i)
		f._event("spell", {"cue": "burst", "x": b.x, "y": b.y, "velocity": Vector2(b.vx, b.vy)})

	# STRICT EXCLUSIVITY: only compress balls during active temporary 'pression' phase (never with flipper/lanterne).
	if not is_pressure_active():
		return
	for i in range(f.balls.size() - 1, -1, -1):
		var b := f.balls[i]
		if b.paddle_side < 0:
			continue
		take(f, b)
		compressed.append({"ball": b, "left": DELAY, "side": b.paddle_side})
		pressure_hits += 1
		cue(f, "squeeze", b.x, b.y)
		if pressure_hits >= PRESSURE_MAX_HITS:
			# Let this final compressed shot release cleanly, then vent pressure back to normal.
			pressure_left = 0.0
			active = false
			break

func step(f: OverdriveFight, dt: float) -> void:
	if not active:
		return
	if f.hold > 0 and f.rally == 0:
		stop(f)
		dark = 0
		return
	if attack == "lanterne":
		_lantern(f)
	elif attack == "pression":
		_pressure_phase(f, dt)
	else:
		_flipper(f, dt)

func _pressure_phase(f: OverdriveFight, dt: float) -> void:
	# Keep the temporary High Pressure spell exclusive (blocks other spells until it vents cleanly).
	hold_open(f)
	if pressure_warn > 0.0:
		pressure_warn = maxf(0.0, pressure_warn - dt)
		if pressure_warn <= 0.0:
			cue(f, "uncoil", 200.0, 146.0)
		return
	pressure_left = maxf(0.0, pressure_left - dt)
	if pressure_left <= 0.0 and compressed.is_empty():
		stop(f)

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
	var goal := Vector2(330, 146 + arm * 76)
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
				var speed := 550 + 42 * (turn - 1) + 145 * hardness(f)
				shoot(f, b, b.x, b.y, speed, aim(f, 28, 58, 65, 110))
				cue(f, "snap", b.x, b.y, true)
			break
	if flash > 0:
		goal = tip + Vector2(-4, -arm * 1.5)
	spring += ((goal - tip) * 950.0 - spring * 43.0) * dt
	tip += spring * dt
