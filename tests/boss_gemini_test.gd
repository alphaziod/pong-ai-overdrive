extends SceneTree

# Headless proof for Gemini (PUB) cheat:
# spawns 1 popup (rank < 2) or 3 popups (rank >= 2), cycles all 4 kinds
# (captcha, stadia, video, ad), staggers timers by 0.7s, FIELD family,
# phase 2, ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("GEMINI TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	var f := OverdriveFight.new(180, true)
	f.setup_run(null, false, "gemini")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	_check(CheatRegistry.is_field("gemini"), "gemini must be FIELD family")

	# Rank 3 spawns 3 staggered popups
	f.soon_ids = ["gemini"]
	f._start_cheat()
	var gc: LegacyGeminiCheat = f.cheats["gemini"]
	_check(gc.ads.size() == 3, "rank >= 2 should spawn 3 popups (got %d)" % gc.ads.size())
	_check(absf(float(gc.ads[0]["t"])) < 1e-6 and absf(float(gc.ads[1]["t"]) - 0.7) < 1e-6 and absf(float(gc.ads[2]["t"]) - 1.4) < 1e-6, "popups stagger by 0.7s")
	# Cycling across 2 starts hits all 4 popup kinds
	var seen_kinds: Dictionary = {}
	for w in gc.ads:
		seen_kinds[w["k"]] = true
	gc.start(f)
	for w in gc.ads:
		seen_kinds[w["k"]] = true
	_check(seen_kinds.size() == 4, "all 4 popup kinds (captcha/stadia/video/ad) should appear")

	# Stepping decrements timers so all 3 become visible
	for _i in range(95):
		f.step(dt)
	for w in gc.ads:
		_check(float(w["t"]) <= 0.0, "all 3 popups should be visible after 1.5s")

	# Rank < 2 spawns 1 popup
	var f_early := OverdriveFight.new(181, true)
	f_early.setup_run(null, false)
	f_early.boss_round = 1
	f_early.cheats["gemini"].start(f_early)
	_check(f_early.cheats["gemini"].ads.size() == 1, "rank < 2 should spawn 1 popup")

	# Phase 2 + ball removed/duplicated + goal + end + retry
	f.rage = true
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during gemini registers")
	f.active_cheats["gemini"] = 0.01
	f.active = 0.01
	f.hold = 0.0
	f.step(dt)
	_check(not f.is_cheat_active("gemini") and gc.ads.is_empty(), "cheat end clears popups")
	f.hearts = 2
	f._retry()
	_check(f.score == [0, 0] and gc.ads.is_empty(), "retry resets gemini cleanly")

	print("BOSS GEMINI OK")
	quit(0)
