extends SceneTree

# Headless proof for Doubao (SWIPE) cheat:
# start, wrap-around swipe, phase 2 shorter interval (0.8s), ball removed/duplicated,
# goal during cheat, cheat end, retry, and Node parity dump.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("DOUBAO TEST FAILED: " + msg)
		quit(1)

func _make_doubao(seed_val: int = 20, rage_on: bool = false) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "doubao")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rage_on
	f.soon = 0.0
	f.soon_ids = ["doubao"]
	var d: LegacyDoubaoCheat = f.cheats["doubao"]
	d.forced_dir = 1
	f._start_cheat()
	f.take_events()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Wrap-around swipe + Node parity
	var f_par := _make_doubao(20, false)
	var d_par: LegacyDoubaoCheat = f_par.cheats["doubao"]
	f_par.balls.clear()
	f_par.balls.append(PongBall.new(300.0, 210.0, -220.0, 15.0))
	for _i in range(45):
		f_par.balls[0].x += f_par.balls[0].vx * dt
		f_par.balls[0].y += f_par.balls[0].vy * dt
		d_par.step(f_par, dt)
	_check(f_par.balls[0].y < 120.0, "ball at y~221 + 78 should wrap around top (y=%f)" % f_par.balls[0].y)
	_check(d_par.swipe_slide > 0.0, "swipe slide visual timer should trigger")
	print("PARITY_DOUBAO_JSON=" + JSON.stringify({"x": f_par.balls[0].x, "y": f_par.balls[0].y}))

	# 2. Phase 2 interval is 0.8s instead of 1.0s
	var f2 := _make_doubao(21, true)
	var d2: LegacyDoubaoCheat = f2.cheats["doubao"]
	f2.balls.clear()
	f2.balls.append(PongBall.new(320.0, 146.0, -200.0, 0.0))
	for _i in range(43):
		f2.step(dt)
	_check(d2.swipe_t <= 0.81 and d2.swipe_t > 0.7, "phase 2 swipe interval should reset to 0.8s (got %f)" % d2.swipe_t)

	# 3. Ball near paddle (left <= 0.34) must NOT be swiped
	var f3 := _make_doubao(22, false)
	var d3: LegacyDoubaoCheat = f3.cheats["doubao"]
	d3.swipe_t = 0.001
	f3.balls.clear()
	f3.balls.append(PongBall.new(60.0, 146.0, -250.0, 0.0))
	var y_before: float = f3.balls[0].y
	d3.step(f3, dt)
	_check(absf(f3.balls[0].y - y_before) < 1e-6, "ball too close to player paddle must not swipe")

	# 4. Ball removed and duplicated during cheat
	var f4 := _make_doubao(23, false)
	f4.balls.clear()
	f4.step(dt)
	f4.balls.append(PongBall.new(300.0, 100.0, -220.0, 0.0))
	f4.balls.append(PongBall.new(280.0, 200.0, -220.0, 0.0))
	for _i in range(45):
		f4.step(dt)
	_check(f4.balls.size() >= 1, "duplicated balls step cleanly")

	# 5. Goal during cheat + cheat end + retry
	var f5 := _make_doubao(24, false)
	f5.balls.clear()
	f5.balls.append(PongBall.new(-5.0, 146.0, -240.0, 0.0))
	f5.step(dt)
	_check(f5.score[1] >= 1, "goal during cheat should register")
	f5.active_cheats["doubao"] = 0.01
	f5.active = 0.01
	f5.hold = 0.0
	f5.step(dt)
	_check(not f5.is_cheat_active("doubao"), "cheat should end cleanly")
	f5.hearts = 2
	f5._retry()
	_check(f5.cheats["doubao"].swipe_slide == 0.0 and f5.score == [0, 0], "retry resets doubao state")

	print("BOSS DOUBAO OK")
	quit(0)
