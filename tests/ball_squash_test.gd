extends SceneTree
# V2-D02: ball squash/stretch and paddle flex micro-animations (purely visual).

var bad: int = 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("BALL SQUASH FAILED: " + what)

func _near(value: float, target: float, tol: float = 0.0001) -> bool:
	return absf(value - target) <= tol

func _test_constants() -> void:
	_check(_near(BallSquash.SMASH_TIME, 0.10), "smash duration is 0.10 s")
	_check(BallSquash.PADDLE_TIME > 0.0 and BallSquash.PADDLE_TIME <= 0.15, "paddle flex duration is at most 0.15 s")
	_check(_near(BallSquash.SMASH_STRETCH, 0.20), "smash stretch is 0.20")
	_check(_near(BallSquash.MAX_STRETCH, 0.58), "max stretch ceiling is 0.58")
	_check(_near(clampf(0.42 + BallSquash.SMASH_STRETCH, 0.0, BallSquash.MAX_STRETCH), BallSquash.MAX_STRETCH), "speed k (0.42) plus smash stretch clamps cleanly at MAX_STRETCH")
	_check(1.0 - BallSquash.MAX_STRETCH * 0.5 > 0.5, "ball stays visible at peak stretch (across factor > 0.5)")
	_check(1.0 + BallSquash.MAX_STRETCH <= 1.6, "ball stays compact at peak stretch (along factor <= 1.6)")
	_check(_near(BallSquash.PADDLE_FLEX, 1.2), "paddle flex is 1.2 logical px")
	_check(BallSquash.smash_curve(0.0) == 0.0 and BallSquash.smash_curve(-1.0) == 0.0, "smash curve is zero when finished")
	_check(_near(BallSquash.smash_curve(BallSquash.SMASH_TIME), 1.0, 1e-6), "smash curve peaks at impact")
	_check(BallSquash.paddle_curve(0.0) == 0.0 and _near(BallSquash.paddle_curve(BallSquash.PADDLE_TIME), 1.0, 1e-6), "paddle curve peaks at impact and ends at zero")
	var smash_ok: bool = true
	var paddle_ok: bool = true
	for i in range(101):
		var left: float = BallSquash.SMASH_TIME * float(i) / 100.0
		var cs: float = BallSquash.smash_curve(left)
		smash_ok = smash_ok and cs >= 0.0 and cs <= 1.0
		var cp: float = BallSquash.paddle_curve(BallSquash.PADDLE_TIME * float(i) / 100.0)
		paddle_ok = paddle_ok and absf(cp) <= 1.0
	_check(smash_ok, "smash curve stays within [0, 1]")
	_check(paddle_ok, "paddle curve stays within [-1, 1]")
	_check(_near(BallSquash.paddle_curve(BallSquash.PADDLE_TIME * 0.5), -0.25, 1e-4), "paddle curve rebounds to a quarter amplitude at mid-time")

func _test_trigger_and_target() -> void:
	var fx := BallSquash.new()
	var a := PongBall.new(200.0, 100.0, 400.0, 0.0)
	var b := PongBall.new(376.0, 146.0, -780.0, 60.0)
	var balls: Array[PongBall] = [a, b]
	_check(not fx.is_active(), "idle at start")
	# Same shape as the PongCore paddle event: x/y are the hit ball position.
	var ev := {"kind": "paddle", "data": {"side": 1, "smash": true, "x": 376.0, "y": 146.0, "chain": 0, "rally": 4, "boss": true}}
	var data: Dictionary = ev["data"]
	fx.on_paddle(int(data["side"]), bool(data["smash"]), float(data["x"]), float(data["y"]), balls)
	_check(fx.is_active(), "smash activates the animation")
	_check(_near(fx.stretch_for(b), BallSquash.SMASH_STRETCH), "smashed ball stretches at the peak")
	_check(fx.stretch_for(a) == 0.0, "other ball keeps its normal shape")
	_check(_near(fx.paddle_offset(1), BallSquash.PADDLE_FLEX), "hit paddle (side 1) is pushed outward at impact")
	_check(fx.paddle_offset(0) == 0.0, "other paddle is untouched")

func _test_regular_hit() -> void:
	var fx := BallSquash.new()
	var ball := PongBall.new(24.0, 146.0, 360.0, 0.0)
	var balls: Array[PongBall] = [ball]
	fx.on_paddle(0, false, 24.0, 146.0, balls)
	_check(fx.stretch_for(ball) == 0.0, "a regular hit does not stretch the ball")
	_check(_near(fx.paddle_offset(0), -BallSquash.PADDLE_FLEX), "a regular hit still flexes the paddle")
	for i in range(4):
		fx.update(0.04)
	_check(not fx.is_active() and fx.paddle_offset(0) == 0.0, "regular hit flex ends within 0.15 s")

func _test_decay() -> void:
	var fx := BallSquash.new()
	var ball := PongBall.new(24.0, 146.0, 780.0, 0.0)
	var balls: Array[PongBall] = [ball]
	fx.on_paddle(0, true, 24.0, 146.0, balls)
	_check(_near(fx.stretch_for(ball), BallSquash.SMASH_STRETCH), "peak stretch at impact")
	_check(_near(fx.paddle_offset(0), -BallSquash.PADDLE_FLEX), "player paddle pushed outward (left)")
	fx.update(0.05)
	_check(_near(fx.stretch_for(ball), BallSquash.SMASH_STRETCH * 0.25, 0.001), "stretch decays smoothly after 0.05 s (half of 0.10 s)")
	_check(_near(fx.paddle_offset(0), BallSquash.PADDLE_FLEX * 2.0 / 9.0, 0.001), "paddle flex has rebounded and decayed after 0.05 s")
	fx.update(0.025)
	_check(_near(fx.paddle_offset(0), BallSquash.PADDLE_FLEX * 0.25, 0.001), "paddle flex rebounds past rest at mid-time")
	var prev: float = fx.stretch_for(ball)
	var steps: int = 0
	while fx.is_active() and steps < 100:
		fx.update(0.01)
		steps += 1
		var now_s: float = fx.stretch_for(ball)
		_check(now_s <= prev + 1e-6, "stretch never grows back")
		prev = now_s
	_check(not fx.is_active(), "both effects ended within 0.15 s (%d extra steps)" % steps)
	_check(steps <= 8, "ended no later than 0.15 s after the impact")
	_check(fx.stretch_for(ball) == 0.0 and fx.paddle_offset(0) == 0.0, "returned to the normal shape and paddle position")
	# 5 x 0.03 s = 0.15 s, float rounding must not keep it alive.
	fx.on_paddle(1, true, 24.0, 146.0, balls)
	for i in range(5):
		fx.update(0.03)
	_check(not fx.is_active() and fx.stretch_for(ball) == 0.0 and fx.paddle_offset(1) == 0.0, "expires after 5 x 0.03 s")
	fx.on_paddle(1, true, 24.0, 146.0, balls)
	fx.update(0.5)
	_check(not fx.is_active() and fx.stretch_for(ball) == 0.0, "a long frame ends the animation")
	fx.update(0.0)
	_check(not fx.is_active(), "zero dt keeps the rest state")

func _test_light_mode() -> void:
	var fx := BallSquash.new()
	var ball := PongBall.new(24.0, 146.0, 780.0, 0.0)
	var balls: Array[PongBall] = [ball]
	fx.on_paddle(0, true, 24.0, 146.0, balls, true)
	_check(not fx.is_active(), "light mode: the smash triggers nothing")
	_check(fx.stretch_for(ball) == 0.0 and fx.paddle_offset(0) == 0.0, "light mode: no stretch, no flex")
	fx.on_paddle(0, true, 24.0, 146.0, balls)
	_check(fx.is_active() and fx.stretch_for(ball) > 0.0 and fx.paddle_offset(0) != 0.0, "normal mode: active")
	_check(fx.stretch_for(ball, true) == 0.0 and fx.paddle_offset(0, true) == 0.0, "light mode hides an active animation")
	fx.update(0.01, true)
	_check(not fx.is_active(), "light mode clears the animation state")
	_check(fx.stretch_for(ball) == 0.0 and fx.paddle_offset(0) == 0.0, "cleared state stays off")
	fx.update(0.01, false)
	_check(not fx.is_active(), "state does not come back after light mode")

func _test_amplitude() -> void:
	var fx := BallSquash.new()
	var ball := PongBall.new(24.0, 146.0, 780.0, 0.0)
	var balls: Array[PongBall] = [ball]
	fx.amplitude = 0.5
	fx.on_paddle(1, true, 24.0, 146.0, balls)
	_check(_near(fx.stretch_for(ball), BallSquash.SMASH_STRETCH * 0.5), "half amplitude halves the stretch")
	_check(_near(fx.paddle_offset(1), BallSquash.PADDLE_FLEX * 0.5), "half amplitude halves the flex")
	fx.amplitude = 0.0
	_check(fx.stretch_for(ball) == 0.0 and fx.paddle_offset(1) == 0.0, "zero amplitude disables the output")
	fx.amplitude = 10.0
	_check(fx.stretch_for(ball) <= BallSquash.SMASH_STRETCH + 1e-6 and fx.paddle_offset(1) <= BallSquash.PADDLE_FLEX + 1e-6, "amplitude is clamped to the nominal bounds")
	_check(fx.stretch_for(ball) > 0.0, "amplitude above 1 still animates at nominal")
	fx.amplitude = -3.0
	_check(fx.stretch_for(ball) == 0.0 and fx.paddle_offset(1) == 0.0, "negative amplitude is clamped to zero")

func _test_visual_bounds() -> void:
	var fx := BallSquash.new()
	var ball := PongBall.new(24.0, 146.0, 780.0, 0.0)
	var balls: Array[PongBall] = [ball]
	fx.amplitude = 10.0
	fx.on_paddle(1, true, 24.0, 146.0, balls)
	var base_k: float = clampf(Vector2(ball.vx, ball.vy).length() / 1500.0, 0.0, 0.42)
	var k: float = clampf(base_k + fx.stretch_for(ball), 0.0, BallSquash.MAX_STRETCH)
	_check(k <= BallSquash.MAX_STRETCH + 1e-6, "total stretch k stays bounded")
	var along: float = 1.0 + k
	var across: float = 1.0 - k * 0.5
	_check(along > 1.0 and across > 0.5 and across < 1.0, "ball stays visible: elongated along velocity, narrower across")
	_check(fx.paddle_offset(1) < 4.0, "paddle offset stays small")

func _test_retarget_and_sides() -> void:
	var fx := BallSquash.new()
	var a := PongBall.new(24.0, 100.0, 780.0, 0.0)
	var b := PongBall.new(376.0, 180.0, -780.0, 0.0)
	var balls: Array[PongBall] = [a, b]
	fx.on_paddle(0, true, 24.0, 100.0, balls)
	_check(fx.stretch_for(a) > 0.0 and fx.stretch_for(b) == 0.0, "nearest ball is the smashed one (player side)")
	_check(fx.paddle_offset(0) < 0.0 and fx.paddle_offset(1) == 0.0, "only the hit side flexes")
	fx.on_paddle(1, true, 376.0, 180.0, balls)
	_check(fx.stretch_for(b) > 0.0 and fx.stretch_for(a) == 0.0, "new smash retargets the stretch")
	_check(fx.paddle_offset(0) < 0.0 and fx.paddle_offset(1) > 0.0, "both paddles can flex independently")
	fx.clear()
	_check(not fx.is_active() and fx.stretch_for(b) == 0.0 and fx.paddle_offset(1) == 0.0, "clear resets everything")
	fx.on_paddle(7, true, 0.0, 0.0, [])
	_check(not fx.is_active(), "empty ball list and bad side are ignored")
	_check(fx.stretch_for(null) == 0.0 and fx.paddle_offset(-1) == 0.0 and fx.paddle_offset(2) == 0.0, "null ball and bad side give zero")

func _test_core_events() -> void:
	var core := PongCore.new(8)
	core.intro = 0.0
	core.hold = 0.0
	core.wait = 1000000.0
	core.mouse(146.0)
	core.swing()
	core.balls = [PongBall.new(20.0, 146.0, -235.0, 0.0)]
	core.step()
	var smash_ev: Dictionary = {}
	for ev in core.take_events():
		if ev["kind"] == "paddle":
			smash_ev = ev
	_check(not smash_ev.is_empty() and bool(smash_ev["data"]["smash"]) and int(smash_ev["data"]["side"]) == 0, "core emits a player smash paddle event")
	if not smash_ev.is_empty():
		var fx := BallSquash.new()
		var data: Dictionary = smash_ev["data"]
		# Same call as the renderer hook.
		fx.on_paddle(int(data.get("side", 0)), bool(data.get("smash", false)), float(data.get("x", 200.0)), float(data.get("y", 146.0)), core.balls, false)
		var b: PongBall = core.balls[0]
		_check(fx.stretch_for(b) > 0.0 and _near(fx.paddle_offset(0), -BallSquash.PADDLE_FLEX), "core smash event triggers both effects on the hit ball and paddle")
		_check(b.vx > 0.0 and b.x > 18.0, "core smash still resolves the ball as before")
	var plain := PongCore.new(8)
	plain.intro = 0.0
	plain.hold = 0.0
	plain.wait = 1000000.0
	plain.mouse(146.0)
	plain.balls = [PongBall.new(20.0, 146.0, -235.0, 0.0)]
	plain.step()
	var plain_ev: Dictionary = {}
	for ev in plain.take_events():
		if ev["kind"] == "paddle":
			plain_ev = ev
	_check(not plain_ev.is_empty() and not bool(plain_ev["data"]["smash"]), "core emits a regular paddle event without swing")
	if not plain_ev.is_empty():
		var fx2 := BallSquash.new()
		var d2: Dictionary = plain_ev["data"]
		fx2.on_paddle(int(d2.get("side", 0)), bool(d2.get("smash", false)), float(d2.get("x", 200.0)), float(d2.get("y", 146.0)), plain.balls, false)
		_check(fx2.stretch_for(plain.balls[0]) == 0.0 and fx2.paddle_offset(0) != 0.0, "regular core hit flexes the paddle but does not stretch the ball")

func _init() -> void:
	_test_constants()
	_test_trigger_and_target()
	_test_regular_hit()
	_test_decay()
	_test_light_mode()
	_test_amplitude()
	_test_visual_bounds()
	_test_retarget_and_sides()
	_test_core_events()
	print("BALL SQUASH OK" if bad == 0 else "BALL SQUASH FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
