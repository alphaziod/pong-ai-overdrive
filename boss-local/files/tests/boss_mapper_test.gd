extends SceneTree

# Headless proof for Mapper (MAP GENEREE) cheat:
# 75 PV limit, no FORK/OVER bonus, tempo gears 0 -> 1 -> 2 on clean circle series,
# a miss breaks combo, keeps gear and deducts up to 10 from pot,
# all 8 slider families (line, arc, wave, angle, loop, art, sotarks, saya),
# reverse slider & buzz slider, mercy(15 PV) before RX event,
# RX event (10.9s, AR 10, Relax aim tracking, grade + PV award),
# phase 2, ball removed/duplicated, goal during cheat, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("MAPPER TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Limit = 75 PV, song = move, gifts exclude fork & over
	var f := OverdriveFight.new(200, true)
	f.setup_run(null, false, "mapper")
	_check(f.limit(0) == 75, "mapper limit(0) must be 75 (got %d)" % f.limit(0))
	_check(f.song_name == "move", "mapper song must be move (got %s)" % f.song_name)
	for _i in range(30):
		f.spawn_gift()
		_check(str(f.gift["kind"]) != "fork" and str(f.gift["kind"]) != "over", "mapper gift must exclude fork/over")

	# 2. Start cheat -> tempo clamping, incoming bot slider across all families
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.has_cursor = true
	f.soon_ids = ["mapper"]
	f._start_cheat()
	var mc: MapperCheat = f.cheats["mapper"]
	_check(not mc.osu.is_empty(), "mapper osu state should initialize")

	var families: Array[String] = ["line", "arc", "wave", "angle", "loop", "art", "sotarks", "saya"]
	for fam in families:
		mc.only = fam
		var b := PongBall.new(360.0, 146.0, -320.0, 40.0)
		var p: Variant = mc._curve(f, b, mc.clock_time(f), false)
		_check(p is Dictionary and p["P"].size() >= 2 and float(p["L"]) > 1.0, "slider family %s should generate valid path" % fam)
		_check(float(p["vx"]) < 0.0 and float(p["T1"]) > float(p["T0"]), "slider family %s should have valid exit and timing" % fam)
	mc.only = ""

	# 3. Buzz slider & reverse slider on outgoing player ball
	mc.force = "buzz"
	f.balls.clear()
	var bb := PongBall.new(40.0, 146.0, 320.0, 0.0)
	bb.fresh = false
	f.balls.append(bb)
	mc.step(f, dt)
	_check(bb.meta.has("mapper_path") and float(bb.meta["mapper_path"]["buzz"]) > 0.0, "forced buzz slider should attach")
	for _i in range(180):
		mc.step(f, dt)
		if not bb.meta.has("mapper_path"):
			break
	_check(not bb.meta.has("mapper_path") and bb.vx < 0.0, "buzz slider should reverse ball back to player")

	mc.force = true
	f.balls.clear()
	var br := PongBall.new(40.0, 146.0, 320.0, 0.0)
	br.fresh = false
	f.balls.append(br)
	mc.step(f, dt)
	_check(br.meta.has("mapper_path") and bool(br.meta["mapper_path"]["rev"]), "forced reverse slider should attach")

	# 4. Jump circle rail: clean hits advance gear 0 -> 1 -> 2, miss breaks combo & pays 10 from pot
	mc.force = false
	f.balls.clear()
	var bq := PongBall.new(40.0, 146.0, 320.0, 0.0)
	bq.fresh = false
	f.balls.append(bq)
	mc.step(f, dt)
	_check(bq.meta.has("mapper_rail"), "player shot should create jump circle rail")
	var rail_n: int = bq.meta["mapper_rail"]["R"].size()
	_check(rail_n >= 1 and rail_n <= 4, "rail should contain 1..4 jump circles (got %d)" % rail_n)
	# Tap every circle cleanly near its exact T
	for _i in range(240):
		if bq.meta.has("mapper_rail"):
			var c_now: float = mc.clock_time(f)
			for r in bq.meta["mapper_rail"]["R"]:
				if not bool(r["done"]) and float(r["hit"]) < 0.0 and absf(float(r["T"]) - c_now) < mc.great(f) * 0.5:
					_check(f.cheats["mapper"].on_swing(f), "tap on beat must be consumed by mapper")
		mc.step(f, dt)
		if not bq.meta.has("mapper_rail"):
			break
	_check(mc.get_gear() == 1 and int(mc.osu["combo"]) >= rail_n, "clean rail should raise gear to 1 and grow combo")
	_check(f.pot_bonus(0) == 1, "gear > 0 should grant +1 pot bonus on player paddle hit")

	# Now miss a rail -> combo resets to 0, the tempo stays up (Saya), pot loses 10
	f.pot = [4, 4, 4, 4] # stake = 16
	f.balls.clear()
	var bm := PongBall.new(40.0, 146.0, 320.0, 0.0)
	bm.fresh = false
	f.balls.append(bm)
	mc.step(f, dt)
	_check(bm.meta.has("mapper_rail"), "second shot should create jump circle rail")
	for _i in range(240):
		mc.step(f, dt)
		if not bm.meta.has("mapper_rail"):
			break
	_check(mc.get_gear() >= 1 and int(mc.osu["combo"]) == 0, "a missed circle breaks the combo, never the tempo")
	_check(f.stake() == 6, "missed circle should deduct 10 from stake (16 -> 6, got %d)" % f.stake())
	_check(absf(bm.vx - MapperCheat.SLOW) < 1e-4, "missed circle should slow ball to SLOW tempo")

	# 5. Mercy holds boss at 15 PV remaining before RX event
	f.score[0] = 65
	_check(f.mercy(75) == 15, "mercy must hold 15 PV before RX event")

	# 6. RX event (force="rx"): triggers at RX0 wrap, tracks cursor hits, finishes with grade & PV
	mc.force = "rx"
	mc.mods.clear()
	# Set osu.t so clock_time(f) = 30.675 + t hits RX0 + LEN = 69.664338
	mc.osu["t"] = (MapperCheat.RX0 + MapperCheat.LEN) - 30.675 + 0.05
	mc.step(f, dt)
	_check(mc.is_rx_active(), "RX event should start on drop window")
	var rx_nodes: Array = mc.rx["N"]
	_check(rx_nodes.size() > 50, "RX event should load [Endless Fear] drop notes (got %d)" % rx_nodes.size())
	# Aim directly at every upcoming note during the 10.9s event -> should earn S rank!
	for _i in range(720):
		if not mc.is_rx_active():
			break
		var c_rx: float = mc.clock_time(f) - float(mc.rx["c0"])
		for n in mc.rx["N"]:
			if int(n["got"]) < 0 and float(n["T"]) >= c_rx - 0.05:
				f.mouse(float(n["y"]), 200.0 + (float(n["x"]) - 200.0) / PongArenaRenderer.WIDE)
				break
		mc.step(f, dt)
	_check(not mc.is_rx_active(), "RX event should complete cleanly after 10.9s")
	_check(not mc.mods.get("res", {}).is_empty(), "RX event should populate result grade")
	_check(str(mc.mods["res"]["g"]) == "S", "perfect aim during RX should earn S grade (got %s)" % str(mc.mods["res"]["g"]))
	_check(f.mercy(75) == 0, "after RX event, mercy must return 0 so boss can be finished")

	# 7. Deterministic parity check values (fold_y, tempo, exit_speed, at_path)
	var parity := {
		"fold_1": MapperCheat.fold_y(120.0, 180.0, 1.35),
		"fold_2": MapperCheat.fold_y(200.0, -240.0, 2.1),
		"slow": MapperCheat.SLOW,
		"top_g0": mc.top_speed(f, 0),
		"top_g2": mc.top_speed(f, 2),
		"exit_250": mc.exit_speed(f, 250.0),
		"next_beat": mc.next_beat(31.2),
		"turn_80": mc.turn_time(80.0),
	}
	print("PARITY_MAPPER_JSON=" + JSON.stringify(parity))

	# 8. Phase 2, ball removed/duplicated, goal during cheat, retry
	mc.force = null
	_check(absf(f.hold - 1.1) < 1e-4, "RX completion should set hold=1.1")
	f.hold = 0.0
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.balls.append(PongBall.new(360.0, 146.0, -300.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during mapper registers")
	f.hearts = 2
	f._retry()
	_check(mc.osu.is_empty() and not mc.is_rx_active() and f.score == [0, 0], "retry resets mapper cleanly")

	# Real combos (owner): each group starts again at 1, one colour, the next group has another colour
	f.soon_ids = ["mapper"]
	f._start_cheat()
	var before: String = ""
	for n in range(12):
		var group: Variant = mc._rail(f, PongBall.new(24.0, 146.0, 300.0, 0.0), 40.0 + float(n))
		if group == null:
			continue
		var numbers: Array = group["R"].map(func(r: Dictionary) -> int: return int(r["n"]))
		_check(numbers == range(1, numbers.size() + 1), "the circles go 1, 2, 3: %s" % [numbers])
		var cols: Array = group["R"].map(func(r: Dictionary) -> String: return str(r["c"]))
		_check(cols.count(cols[0]) == cols.size() and cols[0] != before, "one colour per combo")
		before = cols[0]

	# His difficulty climbs every 2 exchanges and never comes down (owner). A miss counts as an exchange too.
	f.run_mode = true
	f.beta = false
	f.pro = false
	mc.new_fight()
	mc.start(f)
	f.rage = false
	f.boss_round = 0
	var steps: Array[int] = []
	for n in range(12):
		var ball := PongBall.new(24.0, 146.0, 300.0, 0.0)
		ball.meta["mapper_rail"] = {"clean": true, "R": [{"T": 0.0, "x": 200.0, "y": 146.0, "t": 0.0, "hit": -1.0 if n % 2 == 0 else 0.01, "bad": false, "done": false, "c": "#ffffff", "n": 1}]}
		mc._judge(f, ball, ball.meta["mapper_rail"]["R"][0])
		mc._heat_up(f)
		steps.append(mc.heat)
	_check(steps == ([0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 4, 4] as Array[int]), "the ramp: %s" % [steps])
	_check(mc.get_gear() == 2 and mc.rank(f) == 6 and is_equal_approx(mc.great(f), 0.043), "at the top: full tempo, tight timing")
	mc.clear(f)
	_check(mc.heat == 4, "a lost heart does not calm him down")
	mc.start(f)
	for n in range(40): # up to 6 circles, all on the field, far from each other
		var big: Variant = mc._rail(f, PongBall.new(24.0, 146.0, 300.0, 0.0), 12.0 + float(n) * 0.9)
		if big is Dictionary:
			for one in big["R"]:
				_check(float(one["x"]) > 60.0 and float(one["x"]) < 340.0 and float(one["y"]) > 56.0 and float(one["y"]) < 236.0, "circle on the field")
	print("BOSS MAPPER OK")
	quit(0)
