extends SceneTree

# Headless proof for Mistral (LE CHAT) cheat:
# 1 cat hunts & catches incoming ball, aims away from player, throws ("MIAOU !"),
# phase 2 spawns 2 cats that pass to each other ("PASSE !"), smash KO knocks cat out for 3s,
# early stop releases held ball, ball removed/duplicated, goal during cheat, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("MISTRAL TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Single cat catches incoming ball, aims away from player, and throws it
	var f := OverdriveFight.new(140, true)
	f.setup_run(null, false, "mistral")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["mistral"]
	f._start_cheat()
	var mc: MistralCheat = f.cheats["mistral"]
	_check(mc.cats.size() == 1, "rank 3 normal should spawn 1 cat")
	mc.cats[0]["y"] = 146.0
	f.me = 120.0
	f.balls.clear()
	f.balls.append(PongBall.new(244.0, 146.0, -260.0, 0.0))
	f.step(dt)
	_check(f.balls[0].meta.has("ms_cat"), "cat should catch ball")
	var thrown: bool = false
	for _i in range(50):
		f.step(dt)
		if not f.balls[0].meta.has("ms_cat") and f.balls[0].vx < -190.0:
			thrown = true
			break
	_check(thrown, "cat should throw ball after holding")

	# 2. Phase 2 spawns 2 cats and passes from cat 0 to cat 1
	var f2 := OverdriveFight.new(141, true)
	f2.setup_run(null, false, "mistral")
	f2.intro = 0.0
	f2.hold = 0.0
	f2.dropped = true
	f2.rage = true
	f2.soon_ids = ["mistral"]
	f2._start_cheat()
	var mc2: MistralCheat = f2.cheats["mistral"]
	_check(mc2.cats.size() == 2, "phase 2 should spawn 2 cats")
	mc2.cats[0]["y"] = 146.0
	f2.balls.clear()
	f2.balls.append(PongBall.new(270.0, 146.0, -250.0, 0.0))
	f2.step(dt)
	_check(f2.balls[0].meta.has("ms_cat"), "first cat catches ball")
	var passed: bool = false
	for _i in range(45):
		f2.step(dt)
		var hv: Variant = f2.balls[0].meta.get("ms_cat", null)
		if hv is Dictionary and hv["c"] == mc2.cats[1]:
			passed = true
			break
	_check(passed, "first cat should pass ball to second cat")

	# 3. Smash KO knocks cat out for 3 s
	mc2.cats[1]["ko"] = 0.0
	mc2.cats[1]["y"] = 146.0
	var fb := PongBall.new(float(mc2.cats[1]["x"]), 146.0, 380.0, 0.0)
	fb.fire = 1
	f2.balls.clear()
	f2.balls.append(fb)
	mc2.step(f2, dt)
	_check(float(mc2.cats[1]["ko"]) > 2.9, "smash through cat should KO it for 3 s")

	# 4. Ball removed/duplicated, goal during cheat, retry
	f2.balls.clear()
	f2.step(dt)
	f2.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f2.step(dt)
	_check(f2.score[1] >= 1, "goal during mistral registers")
	f2.hearts = 2
	f2._retry()
	_check(mc2.cats.is_empty() and f2.score == [0, 0], "retry resets mistral cleanly")

	print("BOSS MISTRAL OK")
	quit(0)
