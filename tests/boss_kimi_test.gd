extends SceneTree
# Kimi: small paddle, press (height / 1.5 for 3 exchanges), clumsy ghost that only a smash removes.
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
		check(f.half(0) == KimiCheat.SMALL[f.level()], "small paddle")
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
				check(b.vx < 0.0 and absf(b.vx) <= 331.0 and b.fire == 0, "it throws the ball back softly")
		check(f.active_cheats.is_empty() == false or not c.ghost.is_empty(), "it does not leave by itself")
		check(c.press == 0.0, "never with the press")
		c.start(f)
		check(c.attack == "raquette", "no press while the ghost is here")
		if c.ghost["ball"] != null:
			c._throw(f, Vector2(200.0, 146.0))
		f.balls.clear()
		var smash := PongBall.new(float(c.ghost["x"]) - 30.0, float(c.ghost["y"]), 700.0, 0.0)
		smash.fire = 1
		f.hold = 0.0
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
