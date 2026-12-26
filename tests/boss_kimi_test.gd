extends SceneTree
# Kimi: press (height / 1.5 for 3 exchanges), clumsy ghost that only a smash removes.
var failed: bool = false
func check(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		print("KIMI TEST FAILED: " + msg)

const DT: float = 1.0 / 240.0

func make(attack: String, fury: int, seed_val: int) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "kimi")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.building = false
	f.fury = fury
	f.wait = 99.0
	f.gift = {}
	f.cheats["kimi"].forced_attack = attack
	f.soon_ids = ["kimi"]
	f._start_cheat()
	return f

func _initialize() -> void:
	check(CheatRegistry.is_field("kimi"), "field family")
	for n in range(20):
		var f := make("presse", n % 5, 10 + n)
		var c: KimiCheat = f.cheats["kimi"]
		check(f.half(0) == 18.0, "the player keeps his paddle (owner)")
		f.balls.clear()
		f.balls.append(PongBall.new(200.0, 60.0 + float(n * 8), 300.0, 120.0))
		var t: float = 0.0
		var shut: float = 0.0
		var hits: Array[int] = []
		var last: int = 0
		while t < 14.0 and (c.turn < 4 or c.press > 0.0):
			for b in f.balls:
				if b.vx < 0.0 and b.x < 60.0:
					f.me = clampf(b.y + b.vy * (b.x - 24.0) / absf(b.vx), 60.0, 232.0)
			f.step(DT)
			t += DT
			if c.turn != last:
				last = c.turn
				hits.append(last)
				if last == 1:
					check(c.press < 0.2, "the press waits for Kimi's hit")
			if c.press >= 1.0:
				shut += DT
				check(absf(f.low_y - f.top_y - 200.0 / 1.5) < 0.01, "height divided by 1.5")
				for b in f.balls:
					check(b.y >= f.top_y + 3.9 and b.y <= f.low_y - 3.9, "the ball stays between the plates")
				check(f.me - f.half(0) >= f.top_y - 0.1 and f.them + f.half(1) <= f.low_y + 0.1, "the paddles stay between the plates")
		check(hits == [1, 2, 3, 4] and shut > 1.0, "3 exchanges under the press: %s, %.1f s" % [hits, shut])
		check(f.top_y == 46.0 and f.low_y == 246.0 and f.score[1] == 0, "it opens again")
	# the ghost
	var caught: int = 0
	var gone: int = 0
	for n in range(20):
		var f := make("fantome", n % 5, 80 + n)
		var c: KimiCheat = f.cheats["kimi"]
		check(not c.ghost.is_empty(), "the ghost is here")
		var t: float = 0.0
		while t < 25.0 and not c.ghost.is_empty() and not f.over:
			var had: bool = c.ghost["ball"] != null
			for b in f.balls:
				if b.vx < 0.0 and b.x < 60.0:
					f.me = clampf(b.y, 60.0, 232.0)
			f.score = [0, 0]
			f.step(DT)
			t += DT
			if had and not c.ghost.is_empty() and c.ghost["ball"] == null:
				caught += 1
				var b: PongBall = f.balls[-1]
				check(b.vx < 0.0 and b.fire == 0 and b.meta.has("km_bend"), "it throws the ball back on a curve")
				check(b.vx <= -390.0 or b.x < 200.0, "a real ball, not a gift: %.0f" % b.vx)
				check(f.ball_left(b) > 0.4, "time to go there: %.2f s" % f.ball_left(b))
				var to: float = b.meta["km_bend"]["to"]
				var far: float = 0.0
				var ways: int = 0
				var up: float = 0.0
				while b.vx < 0.0 and b.x > 26.0 and f.balls.has(b):
					var y0: float = b.y
					b.x += b.vx * DT
					KimiCheat._bend(b)
					far = maxf(far, absf(b.y - y0))
					if signf(b.y - y0) != up and b.y != y0:
						up = signf(b.y - y0)
						ways += 1
				check(absf(b.y - to) < 6.0 and far < 5.0 and ways >= 2, "it bends, without a jump, and ends where it was aimed: %.0f for %.0f, %.1f, %d" % [b.y, to, far, ways])
		check(f.active_cheats.is_empty() == false or not c.ghost.is_empty(), "it does not leave by itself")
		check(c.press == 0.0, "never with the press")
		c.start(f)
		check(c.attack == "fantome" and float(c.ghost["mad"]) > 0.0, "no press while the ghost is here, it gets angry")
		if c.ghost["ball"] != null:
			c._throw(f, Vector2(200.0, 146.0))
		f.balls.clear()
		var smash := PongBall.new(float(c.ghost["x"]) - 30.0, float(c.ghost["y"]), 700.0, 0.0)
		smash.fire = 1
		f.hold = 0.0
		f.balls.append(smash)
		c.ghost["hits"] = 0
		for face in range(KimiCheat.FACE[f.level()] - 1): # it takes several of them
			f.step(DT)
			check(not c.ghost.is_empty() and int(c.ghost["hits"]) <= face + 1, "one smash is not enough")
			for i in range(60):
				if int(c.ghost["hits"]) == face + 1:
					break
				f.step(DT)
			smash.x = float(c.ghost["x"]) - 30.0
			smash.y = float(c.ghost["y"])
			smash.vx = 700.0
			smash.vy = 0.0
			smash.fire = 1
			smash.meta.erase("km_hit")
			f.hold = 0.0
			if not f.balls.has(smash):
				f.balls.append(smash)
		for i in range(300):
			f.step(DT)
			if c.ghost.is_empty():
				gone += 1
				break
	check(caught > 20 and gone == 20, "it catches balls (%d) and a smash removes it (%d/20)" % [caught, gone])
	var lost := make("presse", 2, 4) # the player misses the first ball: the press opens
	lost.balls.clear()
	lost.balls.append(PongBall.new(200.0, 146.0, 300.0, 0.0))
	for i in range(1400):
		lost.me = 60.0 if lost.nearest(0) != null and lost.nearest(0).y > 146.0 else 232.0
		if lost.score[1] > 0:
			lost.me = 146.0
			if lost.cheats["kimi"].turn >= 4 and lost.top_y == 46.0:
				break
		lost.step(DT)
	check(lost.score[1] > 0 and lost.cheats["kimi"].turn >= 4 and lost.top_y == 46.0, "a goal ends the press")
	var first := make("", 0, 5)
	check(first.cheats["kimi"].attack == "presse", "the first trick is the simple one")
	var r := make("presse", 2, 6)
	r.cheats["kimi"]._set_press(r, 1.0)
	r.hearts = 2
	r._retry()
	check(r.top_y == 46.0 and r.low_y == 246.0 and r.half(0) == 18.0 and r.score == [0, 0], "a new try starts clean")
	print("BOSS KIMI OK" if not failed else "KIMI KO")
	quit(1 if failed else 0)
