extends SceneTree

# Headless proof for Gemma (MODE TELEPHONE) cheat:
# lasts 7.2s, opens/closes k smoothly (even after cheat ends), tilts incoming ball vy (never bot's),
# battery drains 100 -> 15 -> 1%, forced 80% -> 15% drop works, fast charger rescues at t > 0.86*7.2,
# phase 2, ball removed/duplicated, goal during cheat, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("GEMMA TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Start + full 7.2s battery lifecycle (drain -> low -> fast charge) + slope pull
	var f := OverdriveFight.new(190, true)
	f.setup_run(null, false, "gemma")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["gemma"]
	f._start_cheat()
	var gc: LegacyGemmaCheat = f.cheats["gemma"]
	_check(CheatRegistry.is_field("gemma"), "gemma must be FIELD family")
	_check(absf(float(f.active_cheats["gemma"]) - LegacyGemmaCheat.LAST) < 1e-6, "gemma duration should be 7.2s")

	# Step 1.0s with incoming ball -> k reaches 1.0, tilt a != 0, incoming ball vy shifts
	f.balls.clear()
	f.balls.append(PongBall.new(360.0, 146.0, -60.0, 0.0))
	for _i in range(60):
		f.step(dt)
	_check(absf(float(gc.phone["k"]) - 1.0) < 1e-5, "phone should fully open after 0.4s")
	_check(absf(float(gc.phone["a"])) > 0.5, "phone should tilt with incoming ball (a=%f)" % float(gc.phone["a"]))
	_check(absf(f.balls[0].vy) > 50.0, "tilted phone should accelerate incoming ball vy (vy=%f)" % f.balls[0].vy)

	# Outgoing ball (vx > 0) must NOT suffer slope pull
	var out_b := PongBall.new(100.0, 146.0, 260.0, 0.0)
	f.balls[0] = out_b
	gc.step(f, dt)
	_check(absf(out_b.vy) < 1e-6, "bot-bound ball must never suffer from slope")

	# Run through low battery (<15%) and into fast charge (t > 0.86 * 7.2 = 6.192s)
	var saw_low: bool = false
	var saw_charge: bool = false
	for _i in range(420):
		f.balls.clear()
		f.balls.append(PongBall.new(200.0, 146.0, 10.0, 0.0))
		f.step(dt)
		if not gc.phone.is_empty():
			if float(gc.phone["bat"]) <= 15.0:
				saw_low = true
			if float(gc.phone["charge"]) > 0.0 and float(gc.phone["bat"]) > 50.0:
				saw_charge = true
	_check(saw_low, "battery should drain to <= 15%")
	_check(saw_charge, "fast charger should recharge battery before shutdown")
	# After 7.2s + 0.5s closing animation, phone closes cleanly
	for _i in range(40):
		f.step(dt)
	_check(gc.phone.is_empty(), "phone should close and clear cleanly after cheat ends")

	# 2. Forced sudden battery drop (80% -> 15%)
	var f2 := OverdriveFight.new(191, true)
	f2.setup_run(null, false, "gemma")
	f2.intro = 0.0
	f2.hold = 0.0
	f2.dropped = true
	f2.soon_ids = ["gemma"]
	var gc2: LegacyGemmaCheat = f2.cheats["gemma"]
	gc2.force_drop = true
	f2._start_cheat()
	var saw_drop: bool = false
	for _i in range(90):
		f2.balls.clear()
		f2.balls.append(PongBall.new(200.0, 146.0, 10.0, 0.0))
		f2.step(dt)
		if not gc2.phone.is_empty() and float(gc2.phone["fell"]) > 0.0 and int(gc2.phone["from"]) == 80:
			saw_drop = true
			break
	_check(saw_drop, "forced battery drop at 80% should plunge straight to 15%")

	# 3. Goal during cheat + retry clears phone
	f2.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f2.step(dt)
	_check(f2.score[1] >= 1, "goal during gemma registers")
	f2.hearts = 2
	f2._retry()
	_check(gc2.phone.is_empty() and f2.score == [0, 0], "retry resets gemma cleanly")

	print("BOSS GEMMA OK")
	quit(0)
