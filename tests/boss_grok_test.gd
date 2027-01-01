extends SceneTree

# Headless proof for Grok (MODE TROLL) cheat:
# stop ("LOL"), turn ("NOPE"), hips ("HIPS !" + Node parity + straightens at 0.45s before paddle),
# phase 2 fake death ("TU ES MORT" -> "JE DECONNE") once only, ball removed/duplicated, goal, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("GROK TEST FAILED: " + msg)
		quit(1)

func _make_grok(seed_val: int, rage_on: bool, gag: String = "") -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "grok")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rage_on
	f.soon_ids = ["grok"]
	var gc: LegacyGrokCheat = f.cheats["grok"]
	gc.forced_gag = gag
	f._start_cheat()
	f.take_events()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Stop ("LOL"): freezes in mid-air for 0.45s then resumes
	var f1 := _make_grok(110, false, "stop")
	f1.balls.clear()
	f1.balls.append(PongBall.new(330.0, 146.0, -260.0, 20.0))
	var saw_stuck: bool = false
	for _i in range(60):
		f1.step(dt)
		if float(f1.balls[0].meta.get("grok_stuck", 0.0)) > 0.0:
			saw_stuck = true
			break
	_check(saw_stuck, "grok stop gag should freeze ball in mid-air")

	# 2. Turn ("NOPE"): reverses vy sharply
	var f2 := _make_grok(111, false, "turn")
	f2.balls.clear()
	f2.balls.append(PongBall.new(330.0, 146.0, -260.0, 60.0))
	var turned: bool = false
	for _i in range(60):
		f2.step(dt)
		if f2.balls[0].vy < -50.0:
			turned = true
			break
	_check(turned, "grok turn gag should flip vy downward/upward")

	# 3. Hips ("HIPS !"): exact Node parity & straightens 0.45s before paddle
	var f3 := _make_grok(112, true, "hips")
	var gc3: LegacyGrokCheat = f3.cheats["grok"]
	gc3.lie = 0.0
	f3.balls.clear()
	var hb := PongBall.new(320.0, 146.0, -260.0, 30.0)
	hb.meta["grok_gag"] = "hips"
	hb.meta["grok_drunk"] = 0.0
	hb.meta["grok_off"] = 0.0
	f3.balls.append(hb)
	for _i in range(30):
		hb.x += hb.vx * dt
		hb.y += hb.vy * dt
		gc3.always(f3, dt)
	print("PARITY_GROK_JSON=" + JSON.stringify({"x": hb.x, "y": hb.y, "off": float(hb.meta.get("grok_off", 0.0))}))
	# Continue until x <= 24 + 260*0.45 = 141 -> must straighten to gag="done" & off=0
	for _i in range(30):
		hb.x += hb.vx * dt
		hb.y += hb.vy * dt
		gc3.always(f3, dt)
	_check(str(hb.meta.get("grok_gag", "")) == "done" and float(hb.meta.get("grok_off", 0.0)) == 0.0, "hips must straighten before paddle")

	# 4. Phase 2 fake death happens ONCE only
	var f4 := _make_grok(113, true, "")
	var gc4: LegacyGrokCheat = f4.cheats["grok"]
	_check(gc4.lied and gc4.lie == 1.5, "phase 2 first grok cheat should trigger lie=1.5")
	gc4.lie = 0.0
	gc4.start(f4)
	_check(gc4.lie == 0.0, "fake death must happen only once per fight")

	# 5. Ball removed/duplicated, goal during cheat, cheat end, retry
	f4.balls.clear()
	f4.step(dt)
	f4.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f4.balls.append(PongBall.new(330.0, 120.0, -240.0, 0.0))
	f4.step(dt)
	_check(f4.score[1] >= 1, "goal during grok registers")
	f4.hearts = 2
	f4._retry()
	_check(not gc4.lied and gc4.lie == 0.0 and f4.score == [0, 0], "retry resets grok cleanly")

	print("BOSS GROK OK")
	quit(0)
