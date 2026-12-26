extends SceneTree

# Headless proof for Yi (YO-YO) cheat:
# start, pull-back & release, smash cuts string, phase 2 double pull,
# ball removed/duplicated, goal during cheat, retry, and numeric trace for Node parity.

func _fail(msg: String) -> void:
	push_error("YI TEST FAILED: " + msg)
	quit(1)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _make_yi(seed_val: int = 10, rank_rage: bool = false) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "yi")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rank_rage
	f.soon = 0.0
	f.soon_ids = ["yi"]
	f._start_cheat()
	f.take_events()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Start + pull-back + release (deterministic numeric check)
	var f := _make_yi(10, false)
	f.me = 120.0
	f.balls.clear()
	f.balls.append(PongBall.new(199.0, 140.0, -250.0, 20.0))
	# Step 1: triggers back = 0.32 and moves ball right
	f.step(dt)
	_check(float(f.balls[0].meta.get("yi_back", 0.0)) > 0.0, "yi should start pulling ball back")
	_check(int(f.balls[0].meta.get("yi_gone", 0)) == 1, "yi_gone should be 1")
	var x_after_1: float = f.balls[0].x
	_check(x_after_1 > 199.0, "ball should move backwards toward boss (x=%f)" % x_after_1)
	# Step until release (0.32s = 20 frames at 60Hz)
	for _i in range(25):
		f.step(dt)
	var released: PongBall = f.balls[0]
	_check(float(released.meta.get("yi_back", 0.0)) <= 0.0, "pull-back should finish")
	_check(released.vx < -250.0, "released ball should be faster (vx=%f)" % released.vx)
	# Dump exact parity sample at frame 20 (right after release) for Node comparison
	var f_par := _make_yi(10, false)
	f_par.me = 120.0
	f_par.balls.clear()
	f_par.balls.append(PongBall.new(195.0, 140.0, -250.0, 20.0))
	var yi_cheat: YiCheat = f_par.cheats["yi"]
	for _i in range(20):
		f_par.balls[0].x += f_par.balls[0].vx * dt
		f_par.balls[0].y += f_par.balls[0].vy * dt
		yi_cheat.step(f_par, dt)
	print("PARITY_YI_JSON=" + JSON.stringify({
		"x": f_par.balls[0].x,
		"y": f_par.balls[0].y,
		"vx": f_par.balls[0].vx,
		"vy": f_par.balls[0].vy,
		"gone": int(f_par.balls[0].meta.get("yi_gone", 0)),
		"back": float(f_par.balls[0].meta.get("yi_back", 0.0)),
	}))

	# 2. Smash cuts the string for 3 s
	var f2 := _make_yi(11, false)
	f2.balls.clear()
	var fire_b := PongBall.new(70.0, 140.0, 320.0, 0.0)
	fire_b.fire = 1
	f2.balls.append(fire_b)
	f2.cheats["yi"].sure_smash = true
	f2.step(dt)
	var yi2: YiCheat = f2.cheats["yi"]
	_check(yi2.cut > 2.9, "smash fire ball > 60px should cut string (cut=%f)" % yi2.cut)
	# Incoming ball while cut > 0 must NOT be pulled back
	f2.balls[0] = PongBall.new(190.0, 140.0, -250.0, 0.0)
	f2.step(dt)
	_check(int(f2.balls[0].meta.get("yi_gone", 0)) == 0, "string cut must prevent pull-back")

	# 3. Phase 2 (rage & rank > 1): pulls back twice
	var f3 := _make_yi(12, true)
	f3.me = 146.0
	f3.balls.clear()
	f3.balls.append(PongBall.new(195.0, 146.0, -220.0, 0.0))
	var saw_second_pull: bool = false
	for _i in range(90):
		f3.step(dt)
		if not f3.balls.is_empty() and int(f3.balls[0].meta.get("yi_gone", 0)) >= 2:
			saw_second_pull = true
			break
	_check(saw_second_pull, "phase 2 should pull back twice")

	# 4. Ball removed and duplicated during cheat (must not crash)
	var f4 := _make_yi(13, false)
	f4.balls.clear()
	f4.step(dt)
	f4.balls.append(PongBall.new(190.0, 110.0, -240.0, 10.0))
	f4.balls.append(PongBall.new(185.0, 180.0, -260.0, -10.0))
	for _i in range(30):
		f4.step(dt)
	_check(f4.balls.size() >= 1, "duplicated balls step cleanly")

	# 5. Goal during cheat + cheat end + retry resets cleanly
	var f5 := _make_yi(14, false)
	f5.balls.clear()
	f5.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f5.step(dt)
	_check(f5.score[1] >= 1, "goal during cheat should register")
	# Force cheat end
	f5.active_cheats["yi"] = 0.01
	f5.active = 0.01
	f5.hold = 0.0
	f5.step(dt)
	_check(not f5.is_cheat_active("yi"), "cheat should end cleanly")
	# Force retry
	f5.hearts = 2
	f5._retry()
	_check(float(f5.cheats["yi"].cut) == 0.0, "retry should clear yi state")
	_check(f5.score == [0, 0], "retry should reset score")

	print("BOSS YI OK")
	quit(0)
