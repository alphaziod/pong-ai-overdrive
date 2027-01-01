extends SceneTree

# Headless proof for Llama (CRACHAT) cheat:
# start, spit aiming & Node parity, hit sting (never kills), smash deflect (-3 PV, never kills),
# phase 2 double spit, ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("LLAMA TEST FAILED: " + msg)
		quit(1)

func _make_llama(seed_val: int = 30, rage_on: bool = false) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "llama")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rage_on
	f.soon = 0.0
	f.soon_ids = ["llama"]
	f._start_cheat()
	f.take_events()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Spit launch & trajectory parity
	var f_par := _make_llama(30, false)
	f_par.me = 120.0
	f_par.them = 160.0
	var lc_par: LegacyLlamaCheat = f_par.cheats["llama"]
	for _i in range(40):
		lc_par.step(f_par, dt)
	_check(lc_par.spit.size() == 1, "llama should have launched 1 spit")
	var q0: Dictionary = lc_par.spit[0]
	print("PARITY_LLAMA_JSON=" + JSON.stringify({"x": q0["x"], "y": q0["y"], "vx": q0["vx"], "vy": q0["vy"]}))

	# 2. Spit hits player (no smash): -1 PV + mess, never kills (clamps to 1 HP left)
	var f2 := _make_llama(31, false)
	f2.me = 146.0
	f2.score[1] = f2.limit(1) - 1
	var lc2: LegacyLlamaCheat = f2.cheats["llama"]
	lc2.reload = 5.0
	lc2.spit.append({"x": 28.0, "y": 146.0, "vx": -200.0, "vy": 0.0, "r": 6.0, "back": false})
	lc2.step(f2, dt)
	_check(f2.score[1] == f2.limit(1) - 1, "spit sting must never kill player (score[1]=%d)" % f2.score[1])
	_check(lc2.mess.size() == 1, "spit hit should add mess on player paddle")
	f2.score[1] = 10
	lc2.clean = 0.0 # one volley costs 1 point
	lc2.spit.append({"x": 28.0, "y": 146.0, "vx": -200.0, "vy": 0.0, "r": 6.0, "back": false})
	lc2.step(f2, dt)
	_check(f2.score[1] == 11, "spit sting should deal 1 PV when not at 1 HP left")

	# 3. Smash deflects spit back to boss (no free damage: a trick never pays the player)
	var f3 := _make_llama(32, false)
	f3.me = 146.0
	f3.them = 146.0
	f3.strike = 0.15
	f3.score[0] = 123
	var lc3: LegacyLlamaCheat = f3.cheats["llama"]
	lc3.reload = 5.0
	lc3.spit.append({"x": 28.0, "y": 146.0, "vx": -200.0, "vy": 0.0, "r": 6.0, "back": false})
	lc3.step(f3, dt)
	_check(lc3.spit.size() == 1 and bool(lc3.spit[0]["back"]), "smash should reflect spit")
	_check(float(lc3.spit[0]["vx"]) == 520.0, "reflected spit vx should be 520")
	for _i in range(60):
		lc3.step(f3, dt)
	_check(f3.score[0] == 123, "a reflected spit takes no PV from the boss (got %d)" % f3.score[0])

	# 4. Phase 2 launches 2 spits at once
	var f4 := _make_llama(33, true)
	var lc4: LegacyLlamaCheat = f4.cheats["llama"]
	for _i in range(20):
		lc4.step(f4, dt)
	_check(lc4.spit.size() == 2, "phase 2 should fire 2 spits (got %d)" % lc4.spit.size())

	# 5. Ball removed/duplicated, goal during cheat, cheat end, retry
	var f5 := _make_llama(34, false)
	f5.balls.clear()
	f5.step(dt)
	f5.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f5.balls.append(PongBall.new(250.0, 120.0, -220.0, 0.0))
	f5.step(dt)
	_check(f5.score[1] >= 1, "goal during llama cheat should register")
	f5.active_cheats["llama"] = 0.01
	f5.active = 0.01
	f5.hold = 0.0
	f5.step(dt)
	_check(not f5.is_cheat_active("llama") and f5.cheats["llama"].spit.is_empty(), "cheat end clears spit")
	f5.hearts = 2
	f5._retry()
	_check(f5.score == [0, 0] and f5.cheats["llama"].spit.is_empty(), "retry resets llama cleanly")

	print("BOSS LLAMA OK")
	quit(0)
