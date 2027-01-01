extends SceneTree

# Headless proof for Claude (SOUS-AGENT) cheat:
# 1 agent (rank < 2), 2 agents (rank >= 2), 3 agents (phase 2),
# tracks & reflects incoming right-bound balls (+Node parity), increments rally & pot,
# ball removed/duplicated, goal during cheat, cheat end, retry.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("CLAUDE TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Rank 3 normal spawns 2 agents & reflects ball with exact Node parity
	var f := OverdriveFight.new(170, true)
	f.setup_run(null, false, "claude")
	f.fury = 2 # the step this test describes
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.cheats["claude"].forced_attack = "agents"
	f.soon_ids = ["claude"]
	f._start_cheat()
	var cc: LegacyClaudeCheat = f.cheats["claude"]
	_check(cc.agents.size() == 2, "rank 3 normal should spawn 2 sub-agents (got %d)" % cc.agents.size())
	f.balls.clear()
	f.balls.append(PongBall.new(220.0, 160.0, 260.0, 0.0))
	for _i in range(20):
		f.balls[0].x += f.balls[0].vx * dt
		f.balls[0].y += f.balls[0].vy * dt
		cc.step(f, dt)
	_check(f.balls[0].vx < 0.0 and f.rally == 1 and f.pot.size() == 1, "sub-agent should reflect ball and grow rally/pot")
	print("PARITY_CLAUDE_JSON=" + JSON.stringify({"x": f.balls[0].x, "y": f.balls[0].y, "vx": f.balls[0].vx, "vy": f.balls[0].vy, "a1y": cc.agents[1]["y"]}))

	# 2. Phase 2 spawns 3 agents; rank < 2 spawns 1 agent
	f.rage = true
	cc.start(f)
	_check(cc.agents.size() == 3, "phase 2 should spawn 3 sub-agents")
	var f_early := OverdriveFight.new(171, true)
	f_early.setup_run(null, false)
	f_early.boss_round = 1
	f_early.cheats["claude"].start(f_early)
	_check(f_early.cheats["claude"].agents.size() == 1, "rank < 2 should spawn 1 sub-agent")

	# 3. Ball removed/duplicated, goal during cheat, cheat end, retry
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.balls.append(PongBall.new(220.0, 146.0, 260.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during claude registers")
	f.active_cheats["claude"] = 0.01
	f.active = 0.01
	f.hold = 0.0
	f.step(dt)
	_check(not f.is_cheat_active("claude") and cc.agents.is_empty(), "cheat end clears sub-agents")
	f.hearts = 2
	f._retry()
	_check(f.score == [0, 0] and cc.agents.is_empty(), "retry resets claude cleanly")

	_refacto()
	print("BOSS CLAUDE OK")
	quit(0)

# REFACTO: Claude at the top, the player at the bottom, the mouse goes left and right, about 8 s.
func _refacto() -> void:
	var dt: float = 1.0 / 240.0
	for n in range(12):
		var f := OverdriveFight.new(500 + n, true)
		f.setup_run(null, false, "claude")
		f.intro = 0.0
		f.hold = 0.0
		f.dropped = true
		f.building = false
		f.wait = 99.0
		f.fury = n % 5
		var c: LegacyClaudeCheat = f.cheats["claude"]
		c.forced_attack = "refacto"
		f.soon_ids = ["claude"]
		f._start_cheat()
		f.mouse(146.0, 265.0)
		f.balls.clear()
		f.balls.append(PongBall.new(300.0, 120.0, -300.0, 40.0))
		var t: float = 0.0
		var played: float = 0.0
		var before: float = 0.0
		var moved_during_turn: int = 0
		while t < 25.0 and not c.phase.is_empty():
			var b: PongBall = f.balls[0] if not f.balls.is_empty() else null
			var x0: float = b.x if b != null else 0.0
			if f.turned > 0.0 and f.turned < 1.0 and before == 0.0:
				_check(b != null and b.vx > 0.0 and b.x < 120.0 and f.hit[0] > 0.0, "it turns right on the player's own shot")
			before = f.turned
			if b != null and b.vx < 0.0 and b.x < 70.0:
				var aim_y: float = clampf(b.y, 64.0, 226.0)
				if f.turned >= 1.0:
					f.mouse(0.0, 200.0 + (aim_y - 146.0) * OverdriveFight.TURN_WIDE)
					_check(absf(f.me - aim_y) < 0.1, "the mouse goes from left to right")
				elif f.turned <= 0.0:
					f.mouse(aim_y, 265.0)
			f.step(dt)
			t += dt
			_check(f.freeze == 0.0, "Claude never pauses/freezes the game during rotation")
			if before > 0.0 and before < 1.0 and b != null and f.balls.has(b) and absf(b.x - x0) > 0.01:
				moved_during_turn += 1
			if c.phase == "play" and f.turned >= 1.0:
				played += dt
			_check(c.agents.is_empty(), "never with the sub-agents")
		_check(moved_during_turn > 20, "the ball keeps moving live while the arena turns (%d frames)" % moved_during_turn)
		_check(played > 7.9 and played < 14.0 and f.turned == 0.0, "about 8 s, then back (%.1f s, %.1f)" % [played, f.turned])
		f.mouse(100.0, 300.0)
		_check(f.me == 100.0, "the mouse is back to normal")
	var g := OverdriveFight.new(540, true)
	g.setup_run(null, false, "claude")
	g.intro = 0.0
	g.hold = 0.0
	g.dropped = true
	g.cheats["claude"].forced_attack = "refacto"
	g.soon_ids = ["claude", "yi"]
	g._start_cheat()
	g.step(dt)
	_check(g.turned == 0.0 and not g.cheats["claude"].agents.is_empty(), "no turn while another boss helps him")
	g.turned = 1.0
	g.hearts = 2
	g._retry()
	_check(g.turned == 0.0 and g.freeze == 0.0, "a new try starts straight")
