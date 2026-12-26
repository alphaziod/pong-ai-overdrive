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

func _init() -> void:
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
					f.bonus({"kind": "fork", "x": f.balls[0].x, "y": f.balls[0].y}, 0, f.balls[0])
					next_fork = 4.0
					forks += 1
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
