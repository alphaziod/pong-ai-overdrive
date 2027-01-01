extends SceneTree

var failures: int = 0
var checks: Array[Dictionary] = []

func check(ok: bool, label: String, data: Dictionary = {}) -> void:
	checks.append({"name": label, "ok": ok, "data": data})
	if not ok:
		failures += 1
		push_error(label)

func live_fight(variant: int = -1) -> OverdriveFight:
	var fight := OverdriveFight.new(1234)
	fight.forced_variant = variant
	fight.forced_revival = 0
	fight.intro = 0.0
	fight.hold = 0.0
	fight.wait = 1000000.0
	return fight

func boss_goal(fight: OverdriveFight) -> void:
	fight.score[0] = fight.limit(0) - 1
	fight.pot = [1]
	fight.balls = [PongBall.new(408.5, 146.0, 235.0, 0.0)]
	fight.step()

func _init() -> void:
	var basics := OverdriveFight.new()
	check(basics.score == [0, 0] and basics.limit(0) == 150 and basics.limit(1) == 30 and basics.hearts == 3, "PV and three hearts")
	var speeds: Array[int] = []
	for hits in [0, 3, 6, 18]:
		basics.rally = hits
		speeds.append(roundi(basics.pace()))
	basics.rally = 0
	print("SPEED after 0, 3, 6, 18 hits: ", speeds)
	check(speeds[0] == 235 and speeds[1] > 430 and speeds[2] > 540 and speeds[2] < 600 and speeds[3] <= 700, "kind serve, fast after 3 exchanges, same top speed")
	check(is_equal_approx(basics.calm, 235.0) and is_equal_approx(basics.bot, 382.0) and is_equal_approx(basics.cap, 415.0), "Rank 3 without borrowed cheats")

	var waiting := live_fight()
	waiting.balls.clear()
	for i in range(2600):
		waiting.step()
	check(not waiting.dropped, "No drop from frame counting")
	var timed := live_fight()
	timed.balls.clear()
	timed.song_time = OverdriveFight.DROP_TIME
	timed.step()
	check(timed.dropped and timed.soon > 0.04 and timed.soon <= 0.05, "Drop uses song clock", {"soon": timed.soon})
	for i in range(13):
		timed._cheats(1.0 / 260.0)
	check(timed.active > 5.04 and timed.active <= 5.05, "Cheat active for 5.05 seconds", {"active": timed.active})
	var guard: int = 0
	while timed.active > 0.0 and guard < 1320:
		timed._cheats(1.0 / 260.0)
		guard += 1
	check(timed.active == 0.0 and is_equal_approx(timed.rest, 6.5), "Normal 6.5 second pause starts", {"rest": timed.rest})
	var pause_steps: int = 0
	while timed.soon == 0.0 and pause_steps < 1700:
		timed._cheats(1.0 / 260.0)
		pause_steps += 1
	check(timed.soon > 0.89 and pause_steps >= 1689 and pause_steps <= 1691, "Normal pause ends with a warning", {"steps": pause_steps, "soon": timed.soon})

	var fake := live_fight(0)
	fake.active = 5.05
	var real_ball := PongBall.new(350.0, 146.0, -380.0, 0.0)
	real_ball.was = 380.0
	fake.balls = [real_ball]
	fake._openai(1.0 / 260.0)
	check(fake.fakes.items.size() == 4 and fake.balls.size() == 1, "Four invented balls and one real ball", {"fakes": fake.fakes.items.size()})
	var separated: bool = true
	for item in fake.fakes.items:
		separated = separated and absf(float(item["vy"])) >= 48.0 and absf(float(item["vy"])) <= 320.0
	check(separated, "Invented ball offsets use 48 to 80 spacing")

	var triple := live_fight(1)
	triple.active = 5.05
	triple.hallu = 1
	var trio_ball := PongBall.new(350.0, 146.0, -380.0, 0.0)
	trio_ball.was = 380.0
	triple.balls = [trio_ball]
	triple._openai(1.0 / 260.0)
	check(triple.trio.active() and triple.balls.is_empty(), "Trio hides the ball")
	if not triple.trio.active():
		quit(failures + 1)
		return
	var positions: Array = triple.trio.current["positions"]
	check(positions.size() == 3 and absf(float(positions[0]) - 84.0) <= 8.5 and absf(float(positions[1]) - 146.0) <= 8.5 and absf(float(positions[2]) - 208.0) <= 8.5, "Three paddles near 84, 146 and 208")
	for i in range(440):
		triple.trio.step(triple, 1.0 / 260.0)
	check(not triple.trio.active() and triple.balls.size() == 1, "Real paddle shoots after the pause")
	if triple.balls.size() == 1:
		var shot: PongBall = triple.balls[0]
		check(is_equal_approx(shot.x, 370.0) and shot.vx <= -700.0 and shot.vx >= -900.0 and bool(shot.meta.get("openai_laser", false)), "Trio laser shot position and speed", {"vx": shot.vx, "vy": shot.vy})

	var phase := live_fight()
	phase.score[0] = 74
	phase.step()
	check(not phase.rage, "No phase 2 with 76 HP left")
	phase.score[0] = 75
	phase.step()
	check(phase.rage and is_equal_approx(phase.bot, 388.0) and is_equal_approx(phase.cap, 423.0), "Phase 2 with 75 HP left with exact speed gains")
	phase._start_cheat()
	check(phase.aimbot == 1, "Phase 2 grants one limited aimbot use")
	phase.them = 146.0
	phase.balls = [PongBall.new(360.0, 70.0, 380.0, 0.0)]
	phase._openai(1.0 / 260.0)
	check(phase.aimbot == 0 and phase.them < 75.0, "Aimbot jumps once onto a missed ball", {"them": phase.them})

	var revert := live_fight()
	revert.score[0] = 40
	for i in range(391):
		revert._revert(1.0 / 260.0)
	check(revert.score[0] == 20 and not revert.revert_available, "GIT REVERT undoes exactly 20 damage", {"score": revert.score[0]})

	var rising := live_fight()
	rising.forced_revival = 1
	rising.score[1] = 17
	boss_goal(rising)
	check(rising.revived and rising.rising and rising.outcome.is_empty(), "Forced revival starts once")
	for i in range(885):
		rising.step()
	check(rising.score[1] == 17, "The player keeps the HP they had when the boss gets up", {"score": rising.score})
	check(rising.score[0] == 105 and rising.hearts == 3 and not rising.rising, "Revival restores 30 percent life", {"score": rising.score[0]})

	var everyone: Array = OverdriveFight.new().cheats.keys()
	check(everyone.size() == 21, "21 bosses", {"n": everyone.size()})
	for who in everyone: # every boss can fake his defeat, once (owner)
		var liar := live_fight()
		liar.setup_run(null, false, str(who))
		liar.intro = 0.0
		liar.hold = 0.0
		liar.dropped = true
		liar.forced_revival = 1
		var full: int = liar.limit(0)
		liar.score[0] = full - 1
		liar.pot = [1]
		liar.balls.assign([PongBall.new(408.5, 146.0, 235.0, 0.0)])
		liar.step()
		check(liar.rising and liar.outcome.is_empty(), "%s pretends to lose" % who, {"score": liar.score[0], "limit": full})
		for i in range(885):
			liar.step()
		check(not liar.rising and liar.score[0] >= roundi(float(full) * 0.7) and liar.score[0] < full and liar.outcome.is_empty(), "%s is back" % who, {"score": liar.score[0], "limit": full})

	var won := live_fight()
	boss_goal(won)
	check(won.outcome == "win" and won.score[0] == 150, "Boss goal deals the whole pile and wins")

	var retry := live_fight()
	retry.score[1] = retry.limit(1) - 1
	retry.balls = [PongBall.new(-8.5, 146.0, -235.0, 0.0)]
	retry.balls[0].fire = 1
	retry.step()
	check(retry.hearts == 2 and retry.falling, "Burning goal costs two PV and one heart")
	for i in range(261):
		retry.step()
	check(retry.falling, "The defeat screen waits for a click")
	retry.resume_after_death()
	check(retry.hearts == 2 and retry.score == [0, 0] and retry.outcome.is_empty(), "Lost fight restarts with remaining hearts")
	check(not retry.dropped and retry.rest == 99.0, "Early retry still waits for the musical drop")
	retry.song_time = 5.0
	retry.step()
	check(not retry.dropped and retry.active == 0.0, "No early cheat after an early retry")

	var lost := live_fight()
	lost.hearts = 1
	lost.score[1] = 34
	lost.balls = [PongBall.new(-8.5, 146.0, -235.0, 0.0)]
	lost.step()
	check(lost.outcome == "lose" and lost.hearts == 0, "Third lost heart opens the defeat screen")

	# Owner: a goal costs 1 PV, a smash 2, never more, even with every trick at its worst.
	for boss_id: String in CheatRegistry.create_all().keys():
		if CheatRegistry.is_locked(boss_id):
			continue
		for burning in [0, 1]:
			var worst := live_fight()
			worst.ai_id = boss_id
			worst.fury = 4
			worst.score[0] = 100
			worst.active = 9.0
			worst.active_cheats = {boss_id: 9.0}
			worst.balls = [PongBall.new(-8.5, 60.0, -235.0, 0.0)]
			worst.balls[0].fire = burning
			var had: int = worst.score[1]
			worst.step()
			check(worst.score[1] - had == 1 + burning, "%s at fury 4: a goal costs %d PV (got %d)" % [boss_id, 1 + burning, worst.score[1] - had])

	# Classic Pong (not boss): uses PaddleBrain human-reactive movement (shadowing, reaction beat, late miss dive).
	var classic := OverdriveFight.new(42, false)
	classic.setup_normal(2, "openai")
	classic.intro = 0.0
	classic.hold = 0.0
	classic.wait = 1000000.0
	classic.them = 146.0
	classic.speed = 0.0
	# 1. Human shadowing while ball travels toward the player (eye == null): paddle drifts toward ball Y instead of parking dead center.
	classic.balls = [PongBall.new(260.0, 220.0, -240.0, 0.0)]
	for i in range(60):
		classic.think(1.0 / 60.0, PongCore.TOP, PongCore.BOTTOM)
	check(classic.eye == null and classic.them > 160.0, "Classic Pong shadows ball traveling toward player (them=%.1f)" % classic.them)
	# 2. Human reaction beat on a fresh incoming shot: ai_read is created and paddle does not snap instantaneously.
	classic.them = 146.0
	classic.speed = 0.0
	var incoming := PongBall.new(40.0, 80.0, 280.0, 0.0)
	incoming.miss = 0.0
	incoming.has_miss = true
	classic.balls = [incoming]
	classic.think(1.0 / 60.0, PongCore.TOP, PongCore.BOTTOM)
	check(incoming.meta.has("ai_read") and absf(classic.them - 146.0) < 5.0, "Classic Pong exhibits human reaction beat on incoming shot (them=%.1f)" % classic.them)
	# 3. Late dive on an intended miss instead of motionless parking beside the ball.
	classic.them = 146.0
	classic.speed = 0.0
	var miss_ball := PongBall.new(120.0, 90.0, 320.0, 0.0)
	miss_ball.miss = 48.0 # intended miss well below landing y=90
	miss_ball.has_miss = true
	classic.balls = [miss_ball]
	var max_late_speed: float = 0.0
	for i in range(48):
		miss_ball.x += miss_ball.vx / 60.0
		classic.think(1.0 / 60.0, PongCore.TOP, PongCore.BOTTOM)
		if miss_ball.x > 300.0:
			max_late_speed = maxf(max_late_speed, absf(classic.speed))
	check(max_late_speed > 80.0, "Classic Pong dives late on intended miss instead of motionless parking (speed=%.1f)" % max_late_speed)

	var report := {"headless": true, "checks": checks, "failures": failures, "ok": failures == 0, "ears_checked": false, "eyes_checked": false}
	var file := FileAccess.open("res://tests/fight_report.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	if failures == 0:
		print("FIGHT OK: %d checks, both cheats, phase 2, aimbot, revert, revival, win and loss" % checks.size())
	quit(failures)
