extends SceneTree

var errors := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func goal(f: OverdriveFight, y: float, side := 0) -> Dictionary:
	var b := PongBall.new(407 if side == 0 else -7, y, 480 if side == 0 else -480, 0)
	f.balls.assign([b])
	f.intro = 0
	f.hold = 0
	f.step()
	for ev in f.take_events():
		if ev.kind == "goal":
			return ev.data
	check(false, "Missing goal")
	return {}

func _init() -> void:
	var f := OverdriveFight.new(42, false)
	check(goal(f, 75).critical and f.score[0] == 2, "Opening corner")
	f.score[0] = 7
	check(not goal(f, 75).critical and f.score[0] == 8, "Corners shrink near match point")
	check(not goal(f, 50, 1).critical and f.score[1] == 1, "No extra damage against the player")
	var boss := OverdriveFight.new(12)
	boss.pot.assign([8])
	check(goal(boss, 240).damage == 10 and boss.score[0] == 10, "Overdrive corner")
	boss.pot.assign([19])
	check(goal(boss, 50).damage == boss.max_stake(), "Boss damage cap")
	boss.ai_id = "mapper"
	boss.extra_rush = true
	boss.pot.assign([6])
	boss.cheats.mapper.osu["combo"] = 24
	var extra := goal(boss, 50)
	check(not extra.critical and extra.damage == 6 and extra.intensity > 0.3, "Extra keeps combo feedback only")
	var b := PongBall.new(24, 146, 780, 300)
	b.smashed = true
	f.setup_normal(4)
	f.rally = 6
	check(not PongCore.Rally.press(f, b), "Fresh guard withstands the first smash")
	var before := f.guard_pressure
	PongCore.Rally.press(f, PongBall.new(24, 146, 230, 0))
	check(f.guard_pressure < before, "Gentle return relieves pressure")
	f.guard_pressure = 0.95
	f.balls.assign([PongBall.new(25, 146, -700, 0)])
	f.intro = 0
	f.hold = 0
	f.swing()
	f.step()
	check(f.balls[0].guard_break and f.guard_pressure == 0 and f.score == [0, 0], "Break on contact, no automatic goal")
	check(PaddleBrain.legs(f.balls[0]) < 1.0, "Defender slowed for this shot")
	f.guard_pressure = 0.5
	goal(f, 146)
	check(f.guard_pressure == 0.0 and f.balls.size() == 1 and not f.balls[0].guard_break, "Clean next serve")
	print("RALLY errors=", errors)
	quit(errors)
