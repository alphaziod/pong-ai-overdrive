extends SceneTree
# MiniMax, the butcher: blood ball (kept 1, 2 or 3 s, full speed), cut in two playable halves, wall of blood.
var failed: bool = false
func check(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		print("MINIMAX TEST FAILED: " + msg)

const DT: float = 1.0 / 240.0

func make(attack: String, power_fury: int, seed_val: int) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "minimax")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.building = false
	f.fury = power_fury
	f.wait = 99.0
	f.gift = {}
	f.cheats["minimax"].forced_attack = attack
	f.soon_ids = ["minimax"]
	f._start_cheat()
	return f

func to_boss(f: OverdriveFight, y: float = 146.0) -> void:
	f.balls.clear()
	f.them = y
	f.balls.append(PongBall.new(280.0 if f.cheats["minimax"].attack == "mur" else 350.0, y, 330.0, 0.0))

func _initialize() -> void:
	check(CheatRegistry.is_field("minimax"), "field family")
	var waits: Dictionary = {}
	for n in range(24):
		var f := make("boule", n % 5, 60 + n)
		var c: LegacyMiniMaxCheat = f.cheats["minimax"]
		to_boss(f)
		var t: float = 0.0
		while c.held.is_empty() and t < 1.0:
			f.step(DT)
			t += DT
		check(not c.held.is_empty() and f.balls.is_empty(), "he catches the ball")
		t = 0.0
		while f.balls.is_empty() and t < 4.0:
			f.step(DT)
			t += DT
		waits[roundi(t)] = true
		check(absf(t - roundf(t)) < 0.05 and t > 0.9 and t < 3.1, "kept 1, 2 or 3 s (got %.2f)" % t)
		var b: PongBall = f.balls[0]
		check(absf(b.vx) == LegacyMiniMaxCheat.FAST[f.level()] and f.balls.size() == 1, "fired at full speed, alone")
		var land: float = b.y + b.vy * (b.x - 24.0) / absf(b.vx)
		check(land > 50.0 and land < 242.0, "the shot can be returned (%.0f)" % land)
	check(waits.size() == 3, "1, 2 and 3 s all happen: %s" % [waits.keys()])

	for n in range(24):
		var f := make("coupe", 2 + n % 3, 90 + n)
		to_boss(f)
		var t: float = 0.0
		while f.balls.size() < 2 and t < 1.0:
			f.step(DT)
			t += DT
		check(f.balls.size() == 2, "the ball is cut in two")
		var when: Array[float] = []
		for b in f.balls:
			when.append((b.x - 24.0) / absf(b.vx))
			var land: float = b.y + b.vy * when[-1]
			check(land > 50.0 and land < 242.0 and b.vx < 0.0, "each half can be returned")
		check(absf(when[0] - when[1]) > 0.3, "time between the halves (%.2f s)" % absf(when[0] - when[1]))
		t = 0.0
		while f.balls.size() > 1 and t < 4.0: # a player who returns everything
			var near: PongBall = f.nearest(0)
			if near != null:
				f.me = clampf(near.y, 64.0, 228.0)
			f.step(DT)
			t += DT
		check(f.balls.size() == 1 and f.score[1] == 0, "one ball left in the end")

	for n in range(24):
		var f := make("mur", 1 + n % 4, 120 + n)
		var c: LegacyMiniMaxCheat = f.cheats["minimax"]
		f.balls.clear()
		for i in range(90): # the wall rises first
			f.step(DT)
		var y0: float = 80.0 + float(n * 5)
		f.balls.clear()
		f.balls.append(PongBall.new(280.0, y0, 330.0, 0.0))
		var t: float = 0.0
		while c.inside.is_empty() and t < 1.0:
			f.step(DT)
			t += DT
		check(c.inside.size() == 1 and f.balls.is_empty(), "the ball enters the wall")
		t = 0.0
		while f.balls.is_empty() and t < 1.0:
			f.step(DT)
			t += DT
		check(f.balls.size() == 1 and f.balls[0].vx < 0.0 and absf(f.balls[0].y - y0) > 45.0 and t < 0.6, "it comes out somewhere else, to the player")

	for n in range(20):
		var easy := make("", 0, 200 + n)
		check(easy.cheats["minimax"].attack == "boule", "the first trick is the simple one")

	# the ball in his hand survives the end of the trick, and nothing is left after a new try
	var f := make("boule", 0, 7)
	to_boss(f)
	for i in range(200):
		f.step(DT)
	check(f.is_cheat_active("minimax"), "the trick lasts while he holds the ball")
	f.hearts = 2
	f._retry()
	check(f.cheats["minimax"].held.is_empty() and f.balls.size() == 1 and f.big[1] == 0.0 and f.score == [0, 0], "a new try starts clean")
	if failed:
		quit(1)
		return
	print("BOSS MINIMAX OK")
	quit(0)
