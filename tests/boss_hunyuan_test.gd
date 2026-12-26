extends SceneTree

# Headless proof for Hunyuan (TIRAGE) cheat:
# Common (slow), Epic (snaking + Node parity), Legendary (fast + fire + JACKPOT +5 on return),
# phase 2, ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("HUNYUAN TEST FAILED: " + msg)
		quit(1)

func _make_hunyuan(seed_val: int = 40, forced_k: int = -1, rage_on: bool = false) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "hunyuan")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rage_on
	f.soon = 0.0
	f.soon_ids = ["hunyuan"]
	var hc: HunyuanCheat = f.cheats["hunyuan"]
	hc.forced_k = forced_k
	f._start_cheat()
	f.take_events()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Common (k=0): slows down by 0.55 (clamped >= 160)
	var f0 := _make_hunyuan(40, 0, false)
	f0.balls.clear()
	f0.balls.append(PongBall.new(330.0, 146.0, -320.0, 0.0))
	f0.cheats["hunyuan"].step(f0, dt)
	_check(int(f0.balls[0].meta.get("hy_luck", 0)) == 1, "common should set luck=1")
	_check(absf(f0.balls[0].vx - (-176.0)) < 1e-6, "common vx should be -176 (got %f)" % f0.balls[0].vx)

	# 2. Epic (k=1): snakes + exact Node parity
	var f1 := _make_hunyuan(41, 1, false)
	f1.balls.clear()
	f1.balls.append(PongBall.new(320.0, 146.0, -260.0, 0.0))
	var hc1: HunyuanCheat = f1.cheats["hunyuan"]
	var max_dev: float = 0.0
	for _i in range(20):
		f1.balls[0].x += f1.balls[0].vx * dt
		f1.balls[0].y += f1.balls[0].vy * dt
		hc1.step(f1, dt)
		max_dev = maxf(max_dev, absf(f1.balls[0].y - 146.0))
	_check(int(f1.balls[0].meta.get("hy_luck", 0)) == 2, "epic should set luck=2")
	_check(max_dev > 15.0, "epic ball should wave in y (max_dev=%f)" % max_dev)
	print("PARITY_HUNYUAN_JSON=" + JSON.stringify({"x": f1.balls[0].x, "y": f1.balls[0].y, "vx": f1.balls[0].vx}))

	# 3. Legendary (k=2): fast (1.5x), fire=1, returning it pays nothing more
	var f2 := _make_hunyuan(42, 2, true)
	f2.balls.clear()
	f2.balls.append(PongBall.new(320.0, 146.0, -300.0, 0.0))
	f2.cheats["hunyuan"].step(f2, dt)
	_check(int(f2.balls[0].meta.get("hy_luck", 0)) == 3, "legendary should set luck=3")
	_check(f2.balls[0].fire == 1, "legendary should ignite ball")
	_check(absf(f2.balls[0].vx - (-450.0)) < 1e-6, "legendary vx should be -450 (got %f)" % f2.balls[0].vx)
	# Return it: no bonus (owner: a trick never pays the player)
	var pot_was: Array = f2.pot.duplicate()
	f2.balls[0].vx = 350.0
	f2.cheats["hunyuan"].step(f2, dt)
	_check(f2.pot == pot_was, "a returned legendary ball gives no bonus")
	_check(int(f2.balls[0].meta.get("hy_luck", 0)) == 0, "luck should reset to 0 after return")

	# 4. Ball removed/duplicated, goal during cheat, cheat end, retry
	var f4 := _make_hunyuan(43, -1, false)
	f4.balls.clear()
	f4.step(dt)
	f4.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f4.balls.append(PongBall.new(330.0, 120.0, -260.0, 0.0))
	f4.step(dt)
	_check(f4.score[1] >= 1, "goal during hunyuan cheat should register")
	f4.active_cheats["hunyuan"] = 0.01
	f4.active = 0.01
	f4.hold = 0.0
	f4.step(dt)
	_check(not f4.is_cheat_active("hunyuan"), "hunyuan cheat should end cleanly")
	f4.hearts = 2
	f4._retry()
	_check(f4.score == [0, 0], "retry resets hunyuan cleanly")

	print("BOSS HUNYUAN OK")
	quit(0)
