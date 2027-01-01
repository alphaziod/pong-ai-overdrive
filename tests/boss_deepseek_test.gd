extends SceneTree
# DeepSeek: lantern (dark arena) and tentacles (pinball flippers), 3 exchanges each, never together.
var failed: bool = false
func check(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		print("DEEPSEEK TEST FAILED: " + msg)

const DT: float = 1.0 / 240.0

func make(attack: String, fury: int, seed_val: int) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, "deepseek")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.building = false
	f.fury = fury
	f.wait = 99.0
	f.gift = {}
	f.cheats["deepseek"].forced_attack = attack
	f.soon_ids = ["deepseek"]
	f._start_cheat()
	return f

func _initialize() -> void:
	check(CheatRegistry.is_field("deepseek"), "field family")
	var answered: int = 0
	for n in range(40):
		var kind: String = "tentacules" if n % 2 == 0 else "lanterne"
		var f := make(kind, n % 5, 300 + n)
		var c: LegacyDeepSeekCheat = f.cheats["deepseek"]
		f.balls.clear()
		f.balls.append(PongBall.new(200.0, 70.0 + float(n * 4), 300.0, 90.0))
		var t: float = 0.0
		var whips: Array[int] = []
		var last_t: float = 9.0
		var relays: Array[int] = []
		var night: float = 0.0
		var replies: int = 0
		var hits: Array[int] = []
		while t < 14.0 and (c.turn < 4 or c.dark > 0.0 or c.out > 0.0):
			for b in f.balls:
				if b.vx < 0.0 and b.x < 60.0:
					f.me = clampf(b.y + b.vy * (b.x - 24.0) / absf(b.vx), 60.0, 232.0)
					if n % 3 == 0:
						f.strike = 0.1 # he smashes: the second ball must stay easy for the boss
			var answering: bool = c.plan.has("back")
			f.step(DT)
			replies += 1 if answering and c.turn == 3 else 0
			answered += 1 if answering and c.turn == 3 else 0
			t += DT
			night = maxf(night, c.dark)
			check(c.dark == 0.0 or c.out == 0.0, "never together")
			if hits.is_empty() or hits[-1] != c.turn:
				if c.turn > 0:
					hits.append(c.turn)
			var whip_t: float = float(c.whip.get("t", 9.0))
			var fresh: bool = whip_t < last_t
			last_t = whip_t
			if fresh and c.plan.has("last"): # from one arm to the other
				relays.append(c.turn)
			elif fresh:
				whips.append(c.turn)
				var b: PongBall = f.balls[0]
				var land: float = b.y + b.vy * (b.x - 24.0) / absf(b.vx)
				check(b.vx < 0.0 and land > 55.0 and land < 237.0, "the flipper's shot can be returned (%.0f)" % land)
				check((b.x - 24.0) / absf(b.vx) > 0.3, "time to go there: %.2f s" % ((b.x - 24.0) / absf(b.vx)))
		check(hits == [1, 2, 3, 4], "3 exchanges: %s" % [hits])
		check(whips == ([1, 3] if kind == "tentacules" else []), "one hit per ball to the player: %s" % [whips])
		check(relays == ([] if kind != "tentacules" or f.level() < 3 else ([3] if f.level() == 3 else [1, 3])) or (relays == ([] if f.level() == 3 else [1]) and replies > 0), "the arms pass the ball at the top: %s level %d" % [relays, f.level()])
		check((night >= 1.0) == (kind == "lanterne") and c.dark == 0.0, "the light goes off, then on again")
		check(f.score == [0, 0], "nobody lost a ball: %s" % [f.score])
	check(answered >= 10, "the tentacles send the player's ball back themselves: %d" % answered)
	for kind in ["tentacules", "lanterne"]:
		var lost := make(kind, 2, 9)
		lost.balls.clear()
		lost.balls.append(PongBall.new(200.0, 146.0, 300.0, 0.0))
		for i in range(1400):
			var near: PongBall = lost.nearest(0)
			lost.me = 146.0 if near == null or lost.score[1] > 0 else (64.0 if near.y > 146.0 else 228.0)
			lost.step(DT)
			if lost.score[1] > 0 and lost.cheats["deepseek"].turn >= 4:
				break
		check(lost.score[1] > 0 and lost.cheats["deepseek"].turn >= 4 and lost.cheats["deepseek"].plan.is_empty(), "a goal ends " + kind)
	var f := make("", 0, 5)
	var c: LegacyDeepSeekCheat = f.cheats["deepseek"]
	check(c.attack == "lanterne", "the first trick is the simple one")
	c.dark = 1.0
	c.out = 1.0
	f.hearts = 2
	f._retry()
	check(c.dark == 0.0 and c.out == 0.0 and c.plan.is_empty() and f.score == [0, 0], "a new try starts clean")
	print("BOSS DEEPSEEK OK" if not failed else "DEEPSEEK KO")
	quit(1 if failed else 0)
