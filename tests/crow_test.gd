extends SceneTree
# RWKV: a crow never arrives so that catching both the crow and the ball is impossible (owner, 2026-12-26).
const DT: float = 1.0 / 260.0
const HAND: float = 750.0 # px per second: nobody can be asked to go faster than that between two catches

func _init() -> void:
	var worst: float = 0.0
	var bad: int = 0
	var crows: int = 0
	var most: int = 0
	for n in range(30) + [61, 63, 79, 104, 117, 118, 169, 237, 283, 309]: # the last ones had an impossible crow
		var other: String = ["", "", "deepseek", "longcat", "minimax", "kimi"][n % 6]
		var f := OverdriveFight.new(500 + n, true)
		f.setup_run(null, false, "rwkv")
		f.run_mode = true
		f.beta = false
		f.forced_borrow = other
		var rc: LegacyRWKVCheat = f.cheats["rwkv"]
		var last: Array = [] # [time, height, is a crow]
		var clock: float = 0.0
		var was := {}
		for i in range(int(50.0 / DT)):
			f.fury = n % 5
			f.wait = 5.0
			f.score = [0, 0]
			clock += DT
			f.song_time += DT
			var near: PongBall = f.nearest(0)
			if near != null:
				f.mouse(near.y)
			var before: Array = rc.echo.duplicate()
			f.step(DT)
			var events: Array = f.take_events()
			var come: Array = []
			if f.is_cheat_active("rwkv") and f.hold <= 0.0:
				for e in before:
					if not rc.echo.has(e) and events.any(func(v: Dictionary) -> bool: return v["kind"] == "word" and str(v["data"]["text"]) in ["BONNE MEMOIRE", "OUBLIE !  -1 PV"]):
						come.append([clock, float(e["y"]), true])
						crows += 1
			most = maxi(most, rc.echo.size())
			for b in f.balls:
				if float(was.get(b.get_instance_id(), 400.0)) > 26.0 and b.x <= 26.0:
					come.append([clock, b.y, false])
			was = {}
			for b in f.balls:
				was[b.get_instance_id()] = b.x
			for c in come:
				if not last.is_empty() and (bool(c[2]) or bool(last[2])):
					var way: float = absf(float(c[1]) - float(last[1])) - 2.0 * f.half(0)
					var need: float = 0.0 if way <= 0.0 else way / maxf(0.001, float(c[0]) - float(last[0]))
					worst = maxf(worst, need)
					if need > HAND:
						bad += 1
				last = c
	# The crow that carries the boss's shot (owner): never the player's, always time to go there, a goal costs 2.
	var raids: int = 0
	var goals: int = 0
	for n in range(60):
		var f := OverdriveFight.new(9000 + n, true)
		f.setup_run(null, false, "rwkv")
		f.run_mode = true
		f.beta = false
		f.intro = 0.0
		f.hold = 0.0
		f.dropped = true
		f.building = false
		f.wait = 99.0
		f.fury = n % 5
		f.soon_ids.assign(["rwkv"])
		f._start_cheat()
		var ball := PongBall.new(368.0, 100.0 + float(n), 300.0, 20.0)
		f.balls.assign([ball])
		f.them = ball.y
		var carried: bool = false
		for i in range(1500):
			f.fury = n % 5
			f.active_cheats["rwkv"] = 5.0
			f.active = 5.0
			var had: int = f.score[1]
			var was_carried: bool = ball.meta.has("rw_crow")
			if not carried and ball.vx < 0.0:
				f.me = clampf(ball.y, 64.0, 228.0)
			f.step(DT)
			f.take_events()
			if ball.meta.has("rw_crow"):
				if not carried:
					carried = true
					raids += 1
					if f.ball_left(ball) < 0.44 or absf(float(ball.meta["rw_crow"]["to"]) - f.me) < 36.0:
						bad += 1
						print("CROW ERROR raid: %.2f s, to %.0f, player %.0f" % [f.ball_left(ball), ball.meta["rw_crow"]["to"], f.me])
				if ball.vx > 0.0:
					bad += 1
			if was_carried and f.score[1] > had and not f.balls.has(ball): # not an old memory that was missed
				goals += 1
				if f.score[1] - had != 2:
					bad += 1
					print("CROW ERROR goal costs %d" % (f.score[1] - had))
				break
	if raids < 15 or goals < 10:
		bad += 1
	print("CROW raids %d, goals %d" % [raids, goals])
	print("CROW %s: %d crows, %d impossible, worst %.0f px/s, %d at once" % ["OK" if bad == 0 and crows > 100 else "ERROR", crows, bad, worst, most])
	quit(0 if bad == 0 and crows > 100 else 1)
