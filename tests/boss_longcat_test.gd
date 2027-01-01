extends SceneTree

# Headless proof for LongCat (TRES LONG CHAT) cheat:
# stretches up from floor, plain ball bounces off belly & shrinks cat by 1 segment (+Node parity),
# fire/smash ball passes through & shrinks cat, phase 2 starts taller (4.6 segments),
# ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("LONGCAT TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Stretch + plain bounce + exact Node parity
	var f := OverdriveFight.new(70, true)
	f.setup_run(null, false, "longcat")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["longcat"]
	f._start_cheat()
	f.balls.clear()
	f.balls.append(PongBall.new(200.0, 180.0, 300.0, 0.0))
	var lc: LegacyLongCatCheat = f.cheats["longcat"]
	for _i in range(30):
		f.balls[0].x += f.balls[0].vx * dt
		lc.step(f, dt)
	_check(lc.seg_n == 3.0, "plain hit should shrink longcat from 4 to 3 (got %f)" % lc.seg_n)
	_check(f.balls[0].vx < 0.0, "plain hit should bounce ball left")
	_check(f.rally == 1 and f.pot.size() == 1, "bounce should increment rally and pot")
	print("PARITY_LONGCAT_JSON=" + JSON.stringify({"h": lc.h, "n": lc.seg_n, "x": f.balls[0].x, "vx": f.balls[0].vx}))

	# 2. Fire/smash ball passes right through & still shrinks cat
	var f2 := OverdriveFight.new(71, true)
	f2.setup_run(null, false, "longcat")
	f2.fury = 2 # the step this test describes
	f2.intro = 0.0
	f2.hold = 0.0
	f2.dropped = true
	f2.rage = true
	f2.soon_ids = ["longcat"]
	f2._start_cheat()
	var lc2: LegacyLongCatCheat = f2.cheats["longcat"]
	_check(absf(lc2.seg_n - 4.6) < 1e-6, "phase 2 longcat should start at 4.6 segments")
	lc2.h = 160.0
	f2.balls.clear()
	var fb := PongBall.new(315.0, 180.0, 380.0, 0.0)
	lc2.sure_smash = true
	fb.fire = 1
	f2.balls.append(fb)
	lc2.step(f2, dt)
	_check(fb.vx > 0.0, "fire/smash ball must pass through longcat")
	_check(absf(lc2.seg_n - 3.6) < 1e-6, "fire ball still shrinks longcat by 1 segment")

	# 3. Ball removed/duplicated, goal during cheat, cheat end, retry
	f2.balls.clear()
	f2.step(dt)
	f2.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f2.balls.append(PongBall.new(250.0, 120.0, 260.0, 0.0))
	f2.step(dt)
	_check(f2.score[1] >= 1, "goal during longcat registers")
	f2.active_cheats["longcat"] = 0.01
	f2.active = 0.01
	f2.hold = 0.0
	f2.step(dt)
	_check(not f2.is_cheat_active("longcat"), "longcat ends cleanly")
	f2.hearts = 2
	f2._retry()
	_check(f2.score == [0, 0] and lc2.h == 0.0, "retry resets longcat cleanly")

	print("BOSS LONGCAT OK")
	quit(0)
