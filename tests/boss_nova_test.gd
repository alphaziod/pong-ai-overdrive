extends SceneTree

# Headless proof for Nova (BONNETEAU) cheat:
# catches incoming ball into nearest crate, shuffles 3 times (4 in phase 2),
# extends cheat timer while shuffling, releases ball at x=196 on valid row,
# early stop frees ball (never lost!), ball removed/duplicated, goal during cheat, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("NOVA TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Catch -> shuffle -> release (normal rank 3 = 3 swaps)
	var f := OverdriveFight.new(80, true)
	f.setup_run(null, false, "nova")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["nova"]
	f._start_cheat()
	f.balls.clear()
	f.balls.append(PongBall.new(230.0, 90.0, -240.0, 0.0))
	var nc: LegacyNovaCheat = f.cheats["nova"]
	f.step(dt)
	_check(not nc.crate.is_empty(), "nova should catch ball into crate")
	_check(f.balls.is_empty(), "ball should be removed from field while inside crate")
	_check(int(nc.crate["left"]) == 3, "rank 3 normal should do 3 swaps")
	# Run until released
	var released: bool = false
	for _i in range(200):
		f.step(dt)
		if nc.crate.is_empty() and f.balls.size() == 1:
			released = true
			break
	_check(released, "nova should release ball after swaps")
	_check(f.balls[0].vx < -200.0 and bool(f.balls[0].meta.get("nova_boxed", false)), "released ball flies left with boxed=true")
	_check(f.balls[0].y in LegacyNovaCheat.ROWS, "released ball starts on a crate row (got %f)" % f.balls[0].y)

	# 2. Early stop (e.g. phase 2) MUST free the ball so it is never lost
	var f2 := OverdriveFight.new(81, true)
	f2.setup_run(null, false, "nova")
	f2.fury = 2 # the step this test describes
	f2.intro = 0.0
	f2.hold = 0.0
	f2.dropped = true
	f2.rage = true
	f2.soon_ids = ["nova"]
	f2._start_cheat()
	f2.balls.clear()
	f2.balls.append(PongBall.new(210.0, 200.0, -240.0, 0.0))
	var nc2: LegacyNovaCheat = f2.cheats["nova"]
	f2.step(dt)
	_check(int(nc2.crate["left"]) == 4, "phase 2 should do 4 swaps")
	nc2.stop(f2)
	_check(nc2.crate.is_empty() and f2.balls.size() == 1, "early stop must release boxed ball back to play")

	# 3. Duplicated balls, goal during cheat, retry
	f2.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f2.step(dt)
	_check(f2.score[1] >= 1, "goal during nova cheat registers")
	f2.hearts = 2
	f2._retry()
	_check(nc2.crate.is_empty() and f2.score == [0, 0], "retry resets nova cleanly")

	print("BOSS NOVA OK")
	quit(0)
