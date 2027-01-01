extends SceneTree

# Headless proof for GLM (SERVEUR SATURE / 503) cheat:
# freeze + exact bounce prediction (+Node parity) + teleport jump + jump trail,
# phase 2 double freeze, ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("GLM TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Freeze + exact predicted bounce teleport + Node parity
	var f := OverdriveFight.new(90, true)
	f.setup_run(null, false, "glm")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["glm"]
	f._start_cheat()
	var gc: LegacyGLMCheat = f.cheats["glm"]
	gc.forced_rand_dx = 30
	gc.forced_dur = 0.5
	f.balls.clear()
	f.balls.append(PongBall.new(330.0, 220.0, -260.0, 180.0))
	gc.step(f, dt)
	var hang: Dictionary = f.balls[0].meta.get("glm_hang", {})
	_check(not hang.is_empty(), "glm should freeze ball when x > 300")
	print("PARITY_GLM_JSON=" + JSON.stringify({"X": hang["X"], "Y": hang["Y"], "vy": hang["vy"]}))
	# Step until teleport finishes (0.5s = 30 frames)
	for _i in range(32):
		gc.step(f, dt)
	_check(f.balls[0].meta.get("glm_hang", {}).is_empty(), "hang should end after duration")
	_check(absf(f.balls[0].x - float(hang["X"])) < 1e-5, "ball should teleport to X")
	_check(absf(f.balls[0].y - float(hang["Y"])) < 1e-5, "ball should teleport to predicted Y")
	_check(f.balls[0].vy < 0.0, "predicted wall bounce should flip vy")
	_check(gc.jumps.size() == 1, "jump streak should be recorded")

	# 2. Phase 2 freezes a second time when x < 232 and left > 0.45
	var f2 := OverdriveFight.new(91, true)
	f2.setup_run(null, false, "glm")
	f2.fury = 2 # the step this test describes
	f2.intro = 0.0
	f2.hold = 0.0
	f2.dropped = true
	f2.rage = true
	f2.soon_ids = ["glm"]
	f2._start_cheat()
	var gc2: LegacyGLMCheat = f2.cheats["glm"]
	gc2.forced_rand_dx = 10
	gc2.forced_dur = 0.1
	f2.balls.clear()
	f2.balls.append(PongBall.new(330.0, 146.0, -220.0, 0.0))
	for _i in range(10):
		gc2.step(f2, dt)
	_check(int(f2.balls[0].meta.get("glm_hangs", 0)) == 2, "phase 2 should trigger 2nd freeze right after 1st teleport (got %d)" % int(f2.balls[0].meta.get("glm_hangs", 0)))

	# 3. Ball removed/duplicated, goal during cheat, cheat end, retry
	f2.balls.clear()
	f2.step(dt)
	f2.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f2.balls.append(PongBall.new(330.0, 146.0, -240.0, 0.0))
	f2.step(dt)
	_check(f2.score[1] >= 1, "goal during glm registers")
	f2.active_cheats["glm"] = 0.01
	f2.active = 0.01
	f2.hold = 0.0
	f2.step(dt)
	_check(not f2.is_cheat_active("glm"), "glm ends cleanly")
	f2.hearts = 2
	f2._retry()
	_check(f2.score == [0, 0] and gc2.jumps.is_empty(), "retry resets glm cleanly")

	print("BOSS GLM OK")
	quit(0)
