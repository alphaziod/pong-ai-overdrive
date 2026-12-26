extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var rng := PongRNG.new(1)
	rng.next()
	check(rng.state == 1015568748, "LCG first state")
	rng.next()
	check(rng.state == 1586005467, "LCG second state")

	var wall := PongCore.new(7)
	wall.intro = 0.0
	wall.hold = 0.0
	wall.wait = 1000000.0
	wall.balls = [PongBall.new(200.0, 50.5, 0.0, -260.0)]
	wall.step()
	var wb: PongBall = wall.balls[0]
	check(is_equal_approx(wb.y, 50.0) and is_equal_approx(wb.vy, 260.0), "Top wall bounce")

	var hit := PongCore.new(8)
	hit.intro = 0.0
	hit.hold = 0.0
	hit.wait = 1000000.0
	hit.mouse(146.0)
	hit.swing()
	hit.balls = [PongBall.new(20.0, 146.0, -235.0, 0.0)]
	hit.step()
	var hb: PongBall = hit.balls[0]
	check(is_equal_approx(hb.x, 24.0) and is_equal_approx(hb.vx, 340.75), "Player smash")
	check(hit.pot == [2] and hb.fire == 1, "Smash damage and fire")

	var goal := PongCore.new(9)
	goal.intro = 0.0
	goal.hold = 0.0
	goal.wait = 1000000.0
	goal.balls = [PongBall.new(-8.5, 146.0, -235.0, 0.0)]
	goal.step()
	check(goal.score == [0, 1] and goal.balls.size() == 1, "Goal and new serve")

	var reference: String = ""
	for hz in [60, 144, 240]:
		var core := PongCore.new(123)
		core.intro = 0.0
		core.wait = 1000000.0
		var driver := FixedSteps.new()
		for frame in range(hz * 10):
			driver.advance(1.0 / float(hz), core)
		check(core.ticks == 2600, "Fixed steps at %d Hz" % hz)
		var state: String = JSON.stringify(core.to_dict())
		if reference.is_empty():
			reference = state
		else:
			check(state == reference, "Same final state at %d Hz" % hz)

	if failures == 0:
		print("CORE OK: RNG, wall, smash, goal, 60/144/240 Hz")
	quit(failures)
