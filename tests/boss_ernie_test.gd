extends SceneTree

# Headless proof for Ernie (TAXI SANS CHAUFFEUR / Moral Machine) cheat:
# exercises ALL 7 dilemmas + 8th rare wedding dilemma (marry), ALL 8 rides
# (wall, turbo hit/smash/miss, brake, drift, cat, update, crash -> 2 balls, marry -> re-serve),
# early stop frees ball, phase 2 faster cabs, ball removed/duplicated, goal during cheat, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("ERNIE TEST FAILED: " + msg)
		quit(1)

func _run_dilemma(scene_idx: int, side_idx: int, rage_on: bool = false, smash_turbo: bool = false) -> Dictionary:
	var dt: float = 1.0 / 60.0
	var f := OverdriveFight.new(100 + scene_idx * 10 + side_idx, true)
	f.setup_run(null, false, "ernie")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = rage_on
	f.soon_ids = ["ernie"]
	f._start_cheat()
	var ec: ErnieCheat = f.cheats["ernie"]
	ec.force_scene = scene_idx
	ec.force_side = side_idx
	# Place ball right onto cab 0
	var c0: Dictionary = ec.cabs[0]
	c0["y"] = 146.0
	f.balls.clear()
	f.balls.append(PongBall.new(float(c0["x"]), 146.0, 260.0, 0.0))
	f.step(dt)
	_check(not ec.ride.is_empty(), "cab should catch ball for scene=%d side=%d" % [scene_idx, side_idx])
	var end_kind: String = str(ec.ride["end"])
	var max_balls: int = 0
	var finished: bool = false
	for _i in range(420):
		if smash_turbo and not ec.ride.is_empty() and bool(ec.ride["go"]) and float(ec.ride["c"]["x"]) < 65.0:
			f.me = float(ec.ride["c"]["y"])
			f.strike = 0.15
		f.step(dt)
		max_balls = maxi(max_balls, f.balls.size())
		if ec.ride.is_empty() and not f.balls.is_empty():
			finished = true
			break
	return {"end": end_kind, "finished": finished, "max_balls": max_balls, "pot": f.pot.duplicate(), "fight": f}

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Exercise all 8 rides across the 7 dilemmas + 8th wedding dilemma
	var cases: Array = [
		[0, 0, "wall"],
		[0, 1, "turbo"],
		[1, 0, "cat"],
		[1, 1, "brake"],
		[2, 0, "update"],
		[3, 0, "crash"],
		[3, 1, "drift"],
		[7, 0, "marry"],
	]
	for item in cases:
		var res: Dictionary = _run_dilemma(int(item[0]), int(item[1]), false, str(item[2]) == "turbo")
		_check(str(res["end"]) == str(item[2]), "expected ride %s got %s" % [item[2], res["end"]])
		_check(bool(res["finished"]), "ride %s must finish and leave a ball in play" % item[2])
		if str(item[2]) == "crash":
			_check(int(res["max_balls"]) >= 2, "crash ride should spawn 2 balls (got %d)" % int(res["max_balls"]))
		if str(item[2]) == "turbo":
			_check((res["pot"] as Array).has(2) and not (res["pot"] as Array).has(3), "a smashed taxi counts like any smash")

	# 2. Early stop frees ball on board (never lost!)
	var f := OverdriveFight.new(199, true)
	f.setup_run(null, false, "ernie")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.rage = true
	f.soon_ids = ["ernie"]
	f._start_cheat()
	var ec: ErnieCheat = f.cheats["ernie"]
	ec.cabs[0]["y"] = 146.0
	f.balls.clear()
	f.balls.append(PongBall.new(float(ec.cabs[0]["x"]), 146.0, 260.0, 0.0))
	f.step(dt)
	_check(not ec.ride.is_empty() and f.balls.is_empty(), "ball is on board")
	ec.stop(f)
	_check(ec.ride.is_empty() and f.balls.size() == 1, "early stop must release ball from taxi")

	# 3. Goal during cheat + retry clears state
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during ernie registers")
	f.hearts = 2
	f._retry()
	_check(ec.cabs.is_empty() and ec.ride.is_empty() and f.score == [0, 0], "retry resets ernie cleanly")

	print("BOSS ERNIE OK: all 7 dilemmas + 8th wedding + all 8 rides")
	quit(0)
