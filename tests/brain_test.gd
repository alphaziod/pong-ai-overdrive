extends SceneTree
# The AI paddle (owner): it may miss hard balls, never easy ones, and it always looks at the most urgent ball.
var failed: bool = false
func check(ok: bool, msg: String) -> void:
	if not ok:
		failed = true
		print("BRAIN FAILED: " + msg)

func ready(f: OverdriveFight, at: float) -> void:
	f.intro = 0.0; f.hold = 0.0; f.building = false; f.dropped = true; f.rest = 99.0; f.gift = {}; f.wait = 99.0; f.over = false
	f.active_cheats.clear(); f.active = 0.0; f.score = [0, 0]; f.lag = 0.0; f.speed = 0.0; f.eye = null; f.them = at; f.balls.clear()

func returned(f: OverdriveFight, ball: PongBall) -> bool:
	for i in range(700):
		f.step(1.0 / 240.0)
		if ball.vx < 0.0:
			return true
		if not f.balls.has(ball):
			return false
	return false

func _initialize() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for level in [-1, 0, 2, 4]:
		var f := OverdriveFight.new(31 + level, level < 0)
		if level < 0:
			f.setup_run(null)
			f.enter_round(0)
		else:
			f.setup_normal(level)
		var who: String = "boss" if level < 0 else "level %d" % (level + 1)
		var dropped: int = 0
		for n in range(120): # slow, straight, near the paddle: never missed
			ready(f, r.randf_range(110.0, 182.0))
			f.rally = 8
			var b := f.make_ball(24.0, clampf(f.them + r.randf_range(-45.0, 45.0), 56.0, 236.0), r.randf_range(230.0, 330.0), r.randf_range(-12.0, 12.0))
			f.balls.append(b)
			if not returned(f, b):
				dropped += 1
		check(dropped == 0, "%s dropped %d easy balls out of 120" % [who, dropped])
		var seen: int = 0
		for n in range(40): # a fast ball overtakes a slow one
			ready(f, 146.0)
			f.rally = 1
			f.balls.append(f.make_ball(60.0, 70.0, 260.0, 0.0))
			f.step(1.0 / 240.0)
			var fast := f.make_ball(24.0, 205.0, 440.0, 0.0)
			f.balls.append(fast)
			if returned(f, fast):
				seen += 1
		check(seen == 40, "%s looked at the wrong ball %d times out of 40" % [who, 40 - seen])
	# Human-reactive boss movement (owner, 2026-12-27): bosses read bounces and pull off athletic clutch saves
	# instead of snapping instantly to the bounce point and freezing motionless for the last 0.2 s.
	var g := OverdriveFight.new(5, true)
	g.setup_run(null)
	g.enter_round(0)
	var bank_saved: int = 0
	var alive_last: int = 0
	for n in range(100):
		var from: float = r.randf_range(70.0, 220.0)
		ready(g, from)
		g.rally = 4
		var vy: float = (260.0 if from < 146.0 else -260.0)
		var b := g.make_ball(24.0, clampf(from + r.randf_range(-20.0, 20.0), 65.0, 227.0), r.randf_range(340.0, 440.0), vy)
		g.balls.append(b)
		var place: float = -1.0
		var moved_late: bool = false
		while b.vx > 0.0 and g.balls.has(b):
			if place < 0.0 and (376.0 - b.x) / b.vx < 0.22:
				place = g.them
			g.step(1.0 / 240.0)
		if b.vx < 0.0:
			bank_saved += 1
		if place >= 0.0 and absf(place - g.them) > 3.0:
			moved_late = true
		alive_last += int(moved_late)
	check(bank_saved >= 95, "the boss should still save sharp bank shots with clutch dives: %d / 100" % bank_saved)
	check(alive_last >= 50, "the boss should stay reactive in the last 0.22 s instead of freezing early: %d / 100" % alive_last)
	# The level is the one of the web version (values computed with its own code), and every boss is a MAX X20.
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://tests/web_aim.json")):
		var w := OverdriveFight.new(3)
		w.setup_normal(int(row[0]))
		w.rally = int(row[1])
		w.score = [maxi(0, int(row[2])), maxi(0, -int(row[2]))]
		check(absf(PaddleBrain.spread(w, float(row[3])) - float(row[4])) < 0.01, "level %d, exchange %d, lead %d, speed %d: aim %.2f instead of %.2f" % [int(row[0]) + 1, int(row[1]), int(row[2]), int(row[3]), PaddleBrain.spread(w, float(row[3])), float(row[4])])
	var top: Dictionary = ArcadeGfx.LEVELS[4]
	var run := OverdriveFight.new(8, true)
	run.setup_run(null)
	for i in range(run.order_ids.size()):
		run.enter_round(i)
		check([run.bot, run.cap, run.spite, run.miss, run.step_gain] == [float(top["bot"]), float(top["cap"]), float(top["spite"]), float(top["miss"]), float(top["step"])], run.ai_id + " is not a MAX X20")
		run.rally = 7
		run.score = [0, 0]
		check(absf(PaddleBrain.spread(run, 700.0) - 60.75) < 0.01, run.ai_id + " does not aim like a MAX X20")
	if failed:
		quit(1)
		return
	print("BRAIN OK")
	quit(0)
