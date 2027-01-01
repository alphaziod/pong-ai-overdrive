extends SceneTree

# Headless proof for Qwen (NOUVELLE VERSION) cheat:
# increments version by +0.5 every 0.8s (1.2s at rank < 2), alternates boss paddle half
# between big (32..43) and compact (19..23), restores 18 on cheat end, phase 2, goal, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("QWEN TEST FAILED: " + msg)
		quit(1)

# The forced update: he freezes with the ball, the bar comes first, the ball follows close. Missed bar, missed ball.
func _updates() -> void:
	var gaps: Array = []
	for n in range(60):
		var catch_it: bool = n % 3 != 0
		var f := OverdriveFight.new(700 + n, true)
		f.setup_run(null, false, "qwen")
		f.intro = 0.0; f.hold = 0.0; f.dropped = true; f.building = false
		f.wait = 99.0
		f.fury = n % 5
		var c: LegacyQwenCheat = f.cheats["qwen"]
		c.forced_attack = "maj"
		f.soon_ids = ["qwen"]
		f._start_cheat()
		var b := PongBall.new(350.0, 146.0, 330.0, 0.0)
		f.balls = [b]
		f.them = 146.0
		var frozen: float = 0.0
		var bar_at: float = -1.0
		var bar_y: float = 0.0
		var ball_at: float = -1.0
		var moved: bool = false
		var stuck_y: float = 0.0
		for i in range(240 * 6):
			var t: float = float(i) / 240.0
			if not c.load.is_empty() and not bool(c.load["sent"]):
				frozen += 1.0 / 240.0
				_check(b.vx == 0.0 and b.x == LegacyQwenCheat.HAND_X, "the ball is frozen with him")
			if not c.bar.is_empty():
				bar_y = float(c.bar["to"])
				bar_at = t
				f.mouse(bar_y if catch_it else (66.0 if bar_y > 146.0 else 224.0))
			elif bar_at > 0.0:
				if not c.stuck.is_empty():
					if stuck_y == 0.0:
						stuck_y = f.me
					f.mouse(b.y)
					moved = moved or absf(f.me - stuck_y) > 0.01
				elif b.vx < 0.0 and catch_it:
					f.mouse(b.y)
			f.step(1.0 / 240.0)
			if bar_at > 0.0 and (b.vx > 0.0 or not f.balls.has(b)):
				ball_at = t
				break
		_check(absf(frozen - LegacyQwenCheat.LOAD[n % 5]) < 0.05, "he is frozen while it loads (%.2f)" % frozen)
		_check(ball_at > bar_at and ball_at - bar_at < 0.9, "the bar comes first, the ball just after")
		gaps.append(ball_at - bar_at)
		if catch_it:
			_check(f.score[1] == 0 and b.vx > 0.0, "caught bar: the ball can be returned (level %d)" % (n % 5))
		else:
			_check(f.score[1] == 1 and not moved, "missed bar: frozen paddle, one point lost (level %d, %d)" % [n % 5, f.score[1]])
			for i in range(5):
				f.step(1.0 / 240.0)
			_check(not f.stuck and c.stuck.is_empty(), "the paddle is free after the goal")
	print("UPDATE gap between bar and ball: %.2f to %.2f s" % [gaps.min(), gaps.max()])

# CTRL+Z: cancelled far from the player, a smash too from level 2, always time to come back.
func _undos() -> void:
	var least: float = 9.0
	for n in range(50):
		var lv: int = n % 5
		var smash: bool = n % 10 >= 5 and n >= 25
		var f := OverdriveFight.new(900 + n, true)
		f.setup_run(null, false, "qwen")
		f.intro = 0.0; f.hold = 0.0; f.dropped = true; f.building = false
		f.wait = 99.0
		f.fury = lv
		var c: LegacyQwenCheat = f.cheats["qwen"]
		c.forced_attack = "undo"
		f.soon_ids = ["qwen"]
		f._start_cheat()
		var b := PongBall.new(60.0, 146.0, 330.0, 60.0)
		b.fresh = false
		b.fire = 1 if smash else 0
		f.balls = [b]
		var times: int = 0
		var was_on: bool = false
		for i in range(240 * 9):
			f.active_cheats["qwen"] = 5.0
			f.active = 5.0
			if not c.undo.is_empty():
				if not was_on:
					times += 1
					_check(b.x >= 295.0, "he cancels far from the player (%.0f)" % b.x)
				_check(b.x > 195.0, "the ball never comes back near the player (%.0f)" % b.x)
			elif was_on and f.balls.has(b):
				least = minf(least, f.ball_left(b))
				_check(b.vx < 0.0 and f.ball_left(b) > 0.4, "time to come back (%.2f)" % f.ball_left(b))
			was_on = not c.undo.is_empty()
			if b.vx < 0.0:
				f.mouse(b.y)
			f.step(1.0 / 240.0)
			if b.was < 0.0 and b.x > 340.0 or not f.balls.has(b):
				break
		_check(times == (0 if smash and lv < 2 else LegacyQwenCheat.UNDO_COUNT[lv]), "level %d, smash %s: cancelled %d times" % [lv, smash, times])
		_check(f.score[1] == 0, "every cancelled ball can be returned (level %d)" % lv)
	print("UNDO least time left: %.2f s" % least)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0
	var f := OverdriveFight.new(130, true)
	f.setup_run(null, false, "qwen")
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["qwen"]
	f._start_cheat()
	var qc: LegacyQwenCheat = f.cheats["qwen"]

	# Frame 1 bumps immediately from 2.5 -> 3.0 and grows paddle (32..43)
	f.step(dt)
	_check(absf(qc.ver_n - 3.0) < 1e-6, "first step should release QWEN 3 (got %f)" % qc.ver_n)
	_check(f.half(1) >= 32.0 and f.half(1) <= 43.0, "first bump should enlarge boss half to 32..43 (got %f)" % f.half(1))

	# After 0.8s (49 frames) bumps to 3.5 and shrinks back to 19..23
	for _i in range(50):
		f.step(dt)
	_check(absf(qc.ver_n - 3.5) < 1e-6, "second bump should release QWEN 3.5 (got %f)" % qc.ver_n)
	_check(f.half(1) >= 19.0 and f.half(1) <= 23.0, "second bump should shrink boss half to 19..23 (got %f)" % f.half(1))

	# Phase 2 + ball removed/duplicated + goal + cheat end + retry
	f.rage = true
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during qwen registers")
	f.active_cheats["qwen"] = 0.01
	f.active = 0.01
	f.hold = 0.0
	f.step(dt)
	_check(not f.is_cheat_active("qwen") and f.half(1) == 18.0, "cheat end restores boss half to 18")
	f.hearts = 2
	f._retry()
	_check(qc.ver_n == 2.5 and f.score == [0, 0], "retry resets qwen cleanly")

	_updates()
	_undos()
	print("BOSS QWEN OK")
	quit(0)
