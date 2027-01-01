extends SceneTree
# FORK() taken during a trick (owner: "it creates balls from I don't know where"). A ball only comes from another ball,
# from the trick that holds it, or from a serve when nothing is left.
const WHO: Array[String] = ["nova", "ernie", "kimi", "internlm", "minimax", "openai", "qwen", "glm", "claude", "deepseek"]
var bad: int = 0

func _check(ok: bool, what: String) -> void:
	if not ok and bad < 12:
		printerr("FAILED " + what)
	if not ok:
		bad += 1

# The pickup, first return and both subsequent paddle contacts use the normal physics loop.
func pair(direction: int, speed: float, x: float, smash: bool) -> void:
	var f := PongCore.new(123, false)
	f.intro = 0.0
	f.hold = 0.0
	f.wait = 99.0
	f.rally = 4
	f.miss = -60.0 # This fixture measures paired contacts without deliberate high-speed misses.
	f.spite = 1.0 if smash else 0.0
	var a := PongBall.new(x, 146.0, direction * speed, 25.0)
	f.balls.assign([a])
	f.gift = {"kind": "fork", "x": x, "y": a.y, "t": 5.0}
	f.step()
	_check(f.balls.size() == 2 and f.gift.is_empty(), "one real follower")
	if f.balls.size() != 2:
		return
	var b := f.balls[1]
	_check(a.vx == direction * speed and a.vy == 25.0 and b.x == a.x and b.y == a.y, "original velocity and shared origin")
	_check(b.vx * a.vx > 0.0 and absf(b.vx) < speed and b.vy / b.vx != a.vy / a.vx, "slower, same side, different angle")
	_check(not f.bonus({"kind": "fork"}, 0, a) and f.balls.size() == 2, "no stacked fork")
	var target := 1 if direction > 0 else 0
	var first := -1
	var back := -1
	var second := -1
	for tick in 1600:
		var incoming := f.nearest(0)
		if incoming != null:
			f.mouse(incoming.y)
			if smash and first < 0 and incoming.x < 45:
				f.swing()
		f.step()
		if a.paddle_side == target and first < 0:
			first = tick
			_check(a.smashed == smash and a.fork_follower == null, "one adjustment on return")
		elif a.paddle_side == 1 - target:
			back = tick
		if b.paddle_side == target:
			second = tick
		if (second >= 0 and back >= 0) or f.balls.size() != 2:
			break
	_check(first >= 0 and second - first >= 110 and back >= 0 and absi(back - second) <= 1, "dir=%d vx=%d x=%d smash=%s ticks=%d,%d,%d" % [direction, speed, x, smash, first, back, second])

func missed_first() -> void:
	var f := PongCore.new(42, false)
	f.intro = 0.0
	f.hold = 0.0
	f.wait = 99
	var a := PongBall.new(180, 90, -400, 0)
	f.balls.assign([a])
	f.mouse(210)
	f.bonus({"kind": "fork"}, 1, a)
	var tail := f.balls[1]
	for tick in 160:
		f.step()
		if f.score[1] > 0:
			break
	_check(f.score[1] == 1 and f.balls.size() == 1 and f.balls[0] == tail and f.hold <= 0, "miss counts and the follower stays in play")
	for tick in 450:
		f.mouse(tail.y)
		f.step()
		if tail.vx > 0:
			break
	_check(tail.vx > 0 and tail.paddle_side == 0, "follower still plays after missed first ball")

func _init() -> void:
	missed_first()
	for direction in [-1, 1]:
		for speed in [240, 460, 700]:
			for x in [150, 200, 249]:
				for smash in [false, true]:
					pair(direction, speed, x, smash)
	print("FORK paired returns: 36 cases, errors=", bad)
	const DT: float = 1.0 / 240.0
	var forks: int = 0
	var hides: int = 0
	for who in WHO:
		for sd in range(6):
			var f := OverdriveFight.new(300 + sd * 11, true)
			f.setup_run(null, false, who)
			f.intro = 0.0; f.opening = false; f.building = false; f.dropped = true; f.auto = true
			f.fury = sd % 5
			f.song_time = 40.0
			var idle: float = 0.0
			var next_fork: float = 1.0
			var empty: float = 0.0
			for i in range(240 * 30):
				f.score = [0, 0]; f.hearts = 3; f.over = false
				f.song_time += DT
				f.song_heard_time = f.song_time
				f.song_clock_live = true
				next_fork -= DT
				idle = idle + DT if f.active_cheat_ids().is_empty() and f.soon <= 0.0 else 0.0
				if idle > 0.8 and f.hold <= 0.0 and not f.balls.is_empty() and who != "suno":
					f.soon_ids.assign([who]); f._start_cheat()
					next_fork = f.rng.next() * 3.0
				if next_fork <= 0.0 and f.hold <= 0.0 and f.balls.size() in [1, 2]:
					if f.bonus({"kind": "fork"}, 0, f.balls[0]):
						forks += 1
						_check(f.balls.size() == 2, "one extra ball")
					next_fork = 4.0
				var hidden: bool = f.ball_hidden()
				hides += 1 if hidden else 0
				var before: Array = f.balls.duplicate()
				f.step(DT)
				for ev in f.take_events():
					if str(ev["kind"]) == "song_jump":
						f.song_time = float(ev["data"].get("from", 0.0))
				for b in f.balls:
					_check(b.x > -40.0 and b.x < 440.0, "%s: a ball flew to x %d" % [who, int(b.x)])
					if b.fresh and not before.has(b):
						_check(not hidden or not f.ball_hidden(), "%s: served a ball while the trick still held one" % who)
				if who == "nova":
					_check(not f.cheats["nova"].holds_ball() or f.balls.is_empty(), "nova: a box closed while other balls were flying")
				empty = empty + DT if f.balls.is_empty() and not f.ball_hidden() else 0.0
				_check(empty < 2.0, "%s: no ball at all for 2 seconds" % who)
				if empty >= 2.0:
					break
	_check(forks > 300 and hides > 5000, "the test did not see enough (%d forks, %d hidden)" % [forks, hides])
	print("FORK OK: %d forks" % forks if bad == 0 else "FORK FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
