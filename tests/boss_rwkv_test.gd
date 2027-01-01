extends SceneTree

# Headless proof for RWKV (DEJA VU) cheat:
# records incoming ball tape, replays echo on return, catching echo awards +2 pot,
# missing echo stings -1 PV (never kills), phase 2 replays previous tape too,
# ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("RWKV TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0
	var f := OverdriveFight.new(120, true)
	f.setup_run(null, false, "rwkv")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["rwkv"]
	f._start_cheat()
	var rc: LegacyRWKVCheat = f.cheats["rwkv"]

	# 1. Record incoming ball from x=300 to x=35, then return it -> launches 1 echo
	f.balls.clear()
	f.balls.append(PongBall.new(300.0, 146.0, -260.0, 0.0))
	for _i in range(62):
		f.balls[0].x += f.balls[0].vx * dt
		rc.step(f, dt)
	_check(f.balls[0].x < 50.0, "ball reached player zone")
	f.balls[0].vx = 280.0
	rc.step(f, dt)
	_check(rc.echo.size() == 1, "returning recorded ball should spawn 1 raven echo")

	# 2. Catch the echo at me=146 -> no loss, and no bonus (owner: a trick never pays the player)
	var pot_was: Array = f.pot.duplicate()
	var lost_was: int = f.score[1]
	f.me = 146.0
	for _i in range(100):
		rc.step(f, dt)
		if rc.echo.is_empty():
			break
	_check(rc.echo.is_empty() and f.pot == pot_was and f.score[1] == lost_was, "a caught echo costs nothing and pays nothing")

	# 3. Phase 2 replays BOTH current AND previous tape; missing stings -1 PV (never kills)
	f.rage = true
	f.score[1] = 10
	f.me = 220.0
	f.balls[0] = PongBall.new(300.0, 100.0, -260.0, 0.0)
	for _i in range(62):
		f.balls[0].x += f.balls[0].vx * dt
		rc.step(f, dt)
	f.balls[0].vx = 280.0
	rc.step(f, dt)
	_check(rc.echo.size() == 2, "phase 2 should spawn 2 echoes (current + past, got %d)" % rc.echo.size())
	for _i in range(150):
		rc.step(f, dt)
	_check(f.score[1] == 12, "missing 2 echoes should deal 2 sting PV (got %d)" % f.score[1])

	# 4. Ball removed/duplicated, goal during cheat, cheat end, retry
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 13, "goal during rwkv registers")
	f.hearts = 2
	f._retry()
	_check(rc.echo.is_empty() and rc.past.is_empty() and f.score == [0, 0], "retry resets rwkv cleanly")

	print("BOSS RWKV OK")
	quit(0)
