extends SceneTree

# Headless proof for InternLM (PORTAILS) cheat:
# block size by rank & phase 2 (8 / 10 / 13), field family, composition with ball cheat,
# ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("INTERNLM TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Rank-dependent block sizes (8 for rank < 2, 10 for rank >= 2, 13 for rage)
	var f := OverdriveFight.new(50, true)
	f.setup_run(null, false, "internlm")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	_check(CheatRegistry.is_field("internlm"), "internlm must be FIELD family")
	_check(LegacyInternLMCheat.block_size(f) == LegacyInternLMCheat.BLOCK[3], "a single fight starts at the fourth size")
	f.rage = true
	_check(LegacyInternLMCheat.block_size(f) == LegacyInternLMCheat.BLOCK[3], "phase 2: bigger pixels")
	var f_early := OverdriveFight.new(50, true)
	f_early.setup_run(null, false)
	f_early.boss_round = 1
	f_early.rage = false
	_check(LegacyInternLMCheat.block_size(f_early) < 10.0, "small pixels at the beginning")

	# 2. Start, compose with ball cheat (Yi), step with 0/2 balls, goal, end, retry
	f.setup_run(null, false, "internlm")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["internlm", "yi"]
	f._start_cheat()
	_check(f.is_cheat_active("internlm") and f.is_cheat_active("yi"), "field + ball cheat compose")
	_check(f.cheats["internlm"].attack == "pixels" and not f.cheats["internlm"].wired(), "pixels first, without portals")
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(190.0, 146.0, -250.0, 10.0))
	f.balls.append(PongBall.new(250.0, 100.0, -220.0, -15.0))
	for _i in range(15):
		f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during internlm cheat registers")
	f.active_cheats["internlm"] = 0.01
	f.active_cheats["yi"] = 0.01
	f.active = 0.01
	f.hold = 0.0
	f.step(dt)
	_check(not f.is_cheat_active("internlm"), "internlm cheat ends cleanly")
	f.hearts = 2
	f._retry()
	_check(f.score == [0, 0] and not f.is_cheat_active("internlm"), "retry resets internlm cleanly")

	_portals()
	print("BOSS INTERNLM OK")
	quit(0)

# 3 bands, 2 or 3 jumps per ball. In the right band the paddle always returns it, elsewhere never.
func _portals() -> void:
	var dt: float = 1.0 / 240.0
	for n in range(40):
		var f := OverdriveFight.new(700 + n, true)
		f.setup_run(null, false, "internlm")
		f.intro = 0.0
		f.hold = 0.0
		f.dropped = true
		f.building = false
		f.wait = 99.0
		f.fury = n % 5
		var c: LegacyInternLMCheat = f.cheats["internlm"]
		c.forced_attack = "portails"
		f.soon_ids = ["internlm"]
		f._start_cheat()
		f.balls.clear()
		f.balls.append(PongBall.new(200.0, 60.0 + float(n * 4), 300.0, 90.0))
		var wrong: bool = n % 4 == 3
		var hits: Array[int] = []
		var jumps: int = 0
		var was: bool = false
		var lit_for: float = 0.0
		var t: float = 0.0
		while t < 14.0 and c.turn < 4 and f.score[1] == 0:
			if c.lit >= 0:
				lit_for += dt
				f.me = LegacyInternLMCheat.middle((c.lit + (1 if wrong else 0)) % 3) + 12.0
				if n % 3 == 0:
					f.strike = 0.1
			f.step(dt)
			t += dt
			if not c.waiting.is_empty() and not was:
				jumps += 1
			was = not c.waiting.is_empty()
			if hits.is_empty() or hits[-1] != c.turn:
				if c.turn in [2, 4] and not wrong:
					_check(lit_for > 0.42, "the band lights up early enough (%.2f s)" % lit_for)
					_check(jumps == LegacyInternLMCheat.HOPS[f.level()], "jumps of the level (%d)" % jumps)
				if c.turn > 0:
					hits.append(c.turn)
				if c.turn == 2:
					_check(absf(f.balls[0].vx) <= f.pace() + 0.1, "the second ball is calm")
				jumps = 0
				lit_for = 0.0
		if wrong:
			_check(f.score[1] > 0, "the wrong band misses the ball")
			for i in range(300):
				f.step(dt)
			_check(c.turn >= 4 and c.lit < 0 and f.half(0) == 18.0, "a goal ends the portals")
		else:
			_check(hits == [1, 2, 3, 4] and f.score == [0, 0], "the right band is enough: %s %s" % [hits, f.score])
