extends SceneTree
# Kimi: press (height / 1.5 for 3 exchanges), clumsy ghost that only a smash removes, moon that catches his shot.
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
		var c: LegacyKimiCheat = f.cheats["kimi"]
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
		var c: LegacyKimiCheat = f.cheats["kimi"]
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
					LegacyKimiCheat._bend(b)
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
		for face in range(LegacyKimiCheat.FACE[f.level()] - 1): # it takes several of them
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
	# the moon
	var flung: int = 0
	var tops: int = 0
	var pulled: int = 0
	for n in range(40):
		var lv: int = n % 5
		var f := make("orbite", lv, 300 + n)
		var c: LegacyKimiCheat = f.cheats["kimi"]
		check(not c.moon.is_empty() and c.ghost.is_empty(), "the moon is here, alone")
		var t: float = 0.0
		var was := Vector2.ZERO
		var held: float = 0.0
		var golden: float = 0.0
		var dir: float = 0.0
		while t < 14.0 and not c.moon.is_empty():
			for b in f.balls:
				if b.vx < 0.0 and b.x < 60.0:
					f.me = clampf(b.y, 60.0, 232.0)
			f.score = [0, 0]
			var ball: PongBall = c.moon["ball"]
			if ball != null:
				was = c._on_ring(float(c.moon["a"]))
			elif c.moon["prey"] != null:
				was = Vector2(c.moon["prey"].x, c.moon["prey"].y)
			var gold: bool = c.moon["gold"]
			var spin: float = c.moon["spin"]
			var to: float = c.moon["to"]
			f.step(DT)
			t += DT
			if c.moon.is_empty():
				break
			if c.moon["ball"] != null:
				check(c.press == 0.0 and c.ghost.is_empty(), "never with another trick")
				var now: Vector2 = c._on_ring(float(c.moon["a"]))
				check(now.distance_to(was) < 7.0, "no jump on the ring: %.1f" % now.distance_to(was))
				if ball == null:
					held = 0.0
					golden = 0.0
					dir = c.moon["dir"]
					tops += 1 if dir < 0.0 else 0
					check((dir < 0.0) == (now.y < c.moon_at().y), "from the top it turns over the moon, from the bottom under it")
				held += DT
				golden += DT if c.moon["gold"] else 0.0
				check(dir == float(c.moon["dir"]) and signf(float(c.moon["spin"])) == dir, "it never turns back")
			elif ball != null:
				flung += 1
				var b: PongBall = f.balls[-1]
				var v := Vector2(b.vx, b.vy)
				var way: Vector2 = Vector2.from_angle((was - c.moon_at()).angle()).orthogonal() * -signf(spin)
				check(b == ball and b.vx < 0.0 and b.fire == 0 and gold, "it leaves after the golden lap")
				check(Vector2(b.x, b.y).distance_to(was) < 7.0, "no jump when it leaves: %.1f" % Vector2(b.x, b.y).distance_to(was))
				check(v.normalized().dot(way) > 0.97, "straight on, the way it was turning: %.2f" % v.normalized().dot(way))
				check(f.ball_left(b) > 0.42, "time to go there: %.2f s" % f.ball_left(b))
				var bent: bool = b.meta.has("km_bend")
				check(bent or absf(b.y + b.vy * (b.x - 24.0) / -b.vx - to) < 2.0, "straight: it goes where it was aimed")
				check(not bent or (lv >= 2 and signf(float(b.meta["km_bend"]["k"])) == dir and float(b.meta["km_bend"]["to"]) == to), "gravity bends it around the moon, to where it was aimed")
				pulled += 1 if bent else 0
				check(golden >= LegacyKimiCheat.GOLD[lv] * 0.85 and held < 4.0, "golden %.2f s, held %.2f s" % [golden, held])
		check(c.moon.is_empty(), "the moon leaves at the end")
	check(pulled > flung / 4, "gravity often bends the shot: %d of %d" % [pulled, flung])
	check(flung >= 40 and tops > flung / 5 and tops < flung * 4 / 5, "the moon flings balls (%d), from both sides (%d from the top)" % [flung, tops])
	for high in [true, false]: # the side follows the path of the ball, not chance
		for n in range(12):
			var f := make("orbite", 4, 700 + n)
			var c: LegacyKimiCheat = f.cheats["kimi"]
			f.balls.clear()
			var b := PongBall.new(360.0, 146.0 + (-1.0 if high else 1.0) * (12.0 + 5.0 * n), -420.0, 0.0)
			f.balls.append(b)
			c._attract(f, b)
			check((float(c.moon["dir"]) < 0.0) == high, "high goes over, low goes under")
	var dead := make("orbite", 4, 77)
	for i in range(3000):
		dead.step(DT)
		if not dead.cheats["kimi"].moon.is_empty() and dead.cheats["kimi"].moon["ball"] != null:
			break
	check(dead.ball_hidden(), "the ball is on the moon")
	dead.hearts = 2
	dead._retry()
	check(dead.cheats["kimi"].moon.is_empty() and dead.balls.size() == 1 and not dead.ball_hidden(), "a new try has no moon and one ball")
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
