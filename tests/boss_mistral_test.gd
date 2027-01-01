extends SceneTree

# Mistral: the lone hunter, and the two cats for one shot (owner, 2026-12-26).

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("MISTRAL TEST FAILED: " + msg)
		quit(1)

func _fight(seed_n: int, fury: int, which: String) -> OverdriveFight:
	var f := OverdriveFight.new(seed_n, true)
	f.setup_run(null, false, "mistral")
	f.beta = false
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.fury = fury
	f.wait = 99.0
	f.cheats["mistral"].forced_attack = which
	f.soon_ids.assign(["mistral"])
	f._start_cheat()
	return f

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. LE CHAT: one cat on the field at every level. He catches, throws, and walks out of the screen by himself.
	for n in range(60):
		var f := _fight(140 + n, n % 5, "chat")
		var mc: LegacyMistralCheat = f.cheats["mistral"]
		_check(mc.cats.size() == 1 and mc.duo.is_empty(), "one hunter")
		mc.cats[0]["y"] = 146.0
		f.balls.assign([PongBall.new(275.0, 146.0, -260.0, 0.0)])
		f.step(dt)
		_check(f.balls[0].meta.has("ms_cat"), "the cat catches the ball")
		var out: Dictionary = mc.cats[0]
		var thrown: bool = false
		for _i in range(260):
			f.fury = n % 5
			f.wait = 99.0
			f.step(dt)
			_check(mc.cats.size() + mc.gone.size() <= 1, "never two cats on the field (owner)")
			if not thrown and not f.balls[0].meta.has("ms_cat"):
				thrown = true
				_check(f.balls[0].vx < -190.0 and f.ball_left(f.balls[0]) > 0.4, "a shot, with time to go there: %.2f s" % f.ball_left(f.balls[0]))
				_check(not out in mc.cats and out in mc.gone, "his job is done: he leaves")
				f.balls.assign([PongBall.new(120.0, 146.0, 10.0, 0.0)])
			elif thrown:
				f.balls.assign([PongBall.new(120.0, 146.0, 10.0, 0.0)])
		_check(thrown and not out in mc.gone, "he throws, then he is out of the screen")

	# 2. LA PASSE: two cats for one shot, at every level. The second one shoots at once, or waits 1 s 3 times out of 10 (owner).
	var waited: int = 0
	var shots: int = 0
	for n in range(200):
		var g := _fight(7000 + n, n % 5, "passe")
		var mc: LegacyMistralCheat = g.cheats["mistral"]
		_check(mc.cats.is_empty() and mc.duo.is_empty(), "no cat on the field before the shot")
		g.me = 70.0 + float(n % 7) * 25.0
		var ball := PongBall.new(372.0, 60.0 + float(n % 9) * 20.0, -300.0, float(n % 5) * 50.0 - 100.0)
		ball.was = 1.0
		g.balls.assign([ball])
		g.rally = 2
		var held: float = 0.0
		var ends: Array = []
		var seen_one: bool = false
		for _i in range(260):
			g.fury = n % 5
			g.wait = 99.0
			g.step(dt)
			if not mc.duo.is_empty():
				ends = [mc.duo["one"], mc.duo.get("two", {})]
				seen_one = seen_one or str(mc.duo["at"]) == "one"
				if str(mc.duo["at"]) == "two":
					held += dt
			elif held > 0.0:
				shots += 1
				waited += 1 if held > 0.9 else 0
				_check(seen_one and absf(float(ends[0]["x"]) - float(ends[1]["x"])) > 20.0, "one passes, another one shoots")
				_check(held < 0.56 or (held > 0.9 and held < 1.1), "the second cat held it %.2f s" % held)
				_check(ball.vx < 0.0 and ball.fire == 0 and g.ball_left(ball) > 0.38, "time to go there: %.2f s" % g.ball_left(ball))
				_check(ends[0].has("out") and ends[1].has("out"), "both walk out")
				break
	_check(shots == 200, "the second cat shoots every time: %d" % shots)
	_check(waited > 40 and waited < 80, "he waits 3 times out of 10: %d / 200" % waited)
	print("MISTRAL %d passes, %d with a wait" % [shots, waited])

	# 3. A smash knocks the hunter out for 3 s
	var h := _fight(141, 2, "chat")
	var hc: LegacyMistralCheat = h.cheats["mistral"]
	hc.cats[0]["y"] = 146.0
	var fb := PongBall.new(float(hc.cats[0]["x"]), 146.0, 380.0, 0.0)
	hc.sure_smash = true
	fb.fire = 1
	h.balls.assign([fb])
	hc.step(h, dt)
	_check(float(hc.cats[0]["ko"]) > 2.9, "smash through cat should KO it for 3 s")

	# 4. Goal during the trick, retry
	h.balls.clear()
	h.step(dt)
	h.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	h.step(dt)
	_check(h.score[1] >= 1, "goal during mistral registers")
	h.hearts = 2
	h._retry()
	_check(hc.cats.is_empty() and hc.duo.is_empty() and hc.gone.is_empty() and h.score == [0, 0], "retry resets mistral cleanly")

	print("BOSS MISTRAL OK")
	quit(0)
