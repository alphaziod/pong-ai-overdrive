extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var live := OverdriveFight.new(77)
	live.song_clock_live = true
	live.song_heard_time = 10.0
	var ticks := FixedSteps.new()
	var times := []
	var record := func(): times.append(live.song_heard_time)
	ticks.advance(5.0 * FixedSteps.STEP, live, record, 10.020)
	check(times.size() == 5, "five clock samples")
	for i in times.size():
		check(absf(times[i] - (10.0 + 0.004 * (i + 1))) < 0.000001, "distinct substep %d" % i)
	ticks.advance(0.0, live, record, 10.019)
	check(is_equal_approx(live.song_heard_time, 10.020), "small backwards sample ignored")
	ticks.advance(0.0, live, record, 1.25)
	check(live.song_heard_time == 1.25, "seek respected")
	print("Audio substeps ", times)

	# 1. Uniform ball motion at 144 Hz and 240 Hz (no 1-step/2-step stutter).
	for hz in [144, 240]:
		var fight := OverdriveFight.new(42)
		fight.intro = 0.0
		fight.hold = 0.0
		fight.wait = 1000000.0
		fight.balls = [PongBall.new(60.0, 146.0, 260.0, 0.0)]
		var renderer := PongArenaRenderer.new()
		renderer.fight = fight
		renderer.reset_interpolation()
		var fixed := FixedSteps.new()
		var dt: float = 1.0 / float(hz)
		var expected_dx: float = 260.0 * dt
		var prev_x: float = -1.0
		var max_err: float = 0.0
		for frame in range(120):
			fixed.advance(dt, fight, renderer.snapshot_before_step)
			renderer.interp_alpha = fixed.alpha()
			var draw_x: float = renderer.ball_draw_pos(fight.balls[0]).x
			if prev_x >= 0.0:
				max_err = maxf(max_err, absf((draw_x - prev_x) - expected_dx * PongArenaRenderer.WIDE))
			prev_x = draw_x
		check(max_err < 0.001, "Smooth ball dx at %d Hz (max err %.6f px)" % [hz, max_err])
		renderer.free()

	# 2. Player paddle has zero added lag (immediate mouse position).
	var p_fight := OverdriveFight.new(7)
	p_fight.auto = false
	var p_renderer := PongArenaRenderer.new()
	p_renderer.fight = p_fight
	p_renderer.snapshot_before_step()
	p_renderer.interp_alpha = 0.1
	p_fight.mouse(90.0)
	check(is_equal_approx(p_renderer.player_draw_y(), 90.0), "Player paddle immediate (no lag)")
	p_renderer.free()

	# 3. No interpolation across serve, aimbot teleport, trio shot, or reset.
	var s_fight := OverdriveFight.new(9)
	s_fight.intro = 0.0
	s_fight.hold = 0.0
	s_fight.wait = 1000000.0
	s_fight.balls = [PongBall.new(-8.5, 146.0, -235.0, 0.0)]
	var s_renderer := PongArenaRenderer.new()
	s_renderer.fight = s_fight
	s_renderer.snapshot_before_step()
	s_fight.step()
	s_renderer.interp_alpha = 0.25
	var served: PongBall = s_fight.balls[0]
	check(is_equal_approx(s_renderer.ball_draw_pos(served).x, PongArenaRenderer.wide_x(served.x)), "No slide across serve")

	# Aimbot teleport:
	s_fight.active = 5.0
	s_fight.aimbot = 1
	s_fight.them = 200.0
	s_fight.balls = [PongBall.new(360.0, 70.0, 380.0, 0.0)]
	s_renderer.snapshot_before_step()
	s_fight._openai(FixedSteps.STEP)
	for ev in s_fight.take_events():
		s_renderer.event(ev)
	s_renderer.interp_alpha = 0.2
	check(is_equal_approx(s_renderer.boss_draw_y(), s_fight.them), "No slide across aimbot teleport")

	# Trio shot:
	s_fight.hallu = 1
	var t_ball := PongBall.new(350.0, 146.0, -380.0, 0.0)
	t_ball.was = 380.0
	s_fight.balls = [t_ball]
	s_fight._openai(FixedSteps.STEP)
	for i in range(440):
		s_renderer.snapshot_before_step()
		s_fight.trio.step(s_fight, FixedSteps.STEP)
		if not s_fight.balls.is_empty():
			break
	s_renderer.interp_alpha = 0.1
	var shot: PongBall = s_fight.balls[0]
	check(is_equal_approx(s_renderer.ball_draw_pos(shot).x, PongArenaRenderer.wide_x(shot.x)), "No slide across trio shot")

	# Retry reset:
	s_fight.them = 80.0
	s_renderer.snapshot_before_step()
	s_fight._retry()
	for ev in s_fight.take_events():
		s_renderer.event(ev)
	s_renderer.interp_alpha = 0.2
	check(is_equal_approx(s_renderer.boss_draw_y(), 146.0), "No slide across retry reset")
	s_renderer.free()

	# The whole picture takes the hits, like the web version, but never the mouse.
	var h_fight := OverdriveFight.new(1)
	var h_renderer := PongArenaRenderer.new()
	h_renderer.fight = h_fight
	h_fight.shake = 0.0
	check(h_renderer.box_move() == Vector4(0.0, 0.0, 1.0, 0.0), "At rest the picture must not move")
	h_renderer.bang(18.0, 146.0, "#ffffff", 4)
	var hit: Vector4 = h_renderer.box_move()
	check(h_fight.shake > 0.3 and hit.z > 1.04 and absf(hit.w) > 0.015, "A smash must shake, zoom and tilt the picture")
	var pipe := EclatPipeline.new()
	pipe.set_view(0.985)
	var hand: Vector2 = pipe.to_game(Vector2(100.0, 100.0))
	pipe.set_view(0.985, hit)
	check(pipe._mix_rect.scale.x > 1.04, "The shake must reach the screen")
	check(pipe.to_game(Vector2(100.0, 100.0)) == hand, "The shake must not move the paddle")
	for i in range(240):
		h_renderer._process(1.0 / 60.0)
	check(h_fight.shake == 0.0 and h_renderer.box_move().z < 1.0001, "The picture must settle")
	pipe.free()
	h_renderer.free()

	if failures == 0:
		print("INTERP OK: 144/240 Hz smooth, player immediate, no slide on serve/aimbot/trio/reset")
	quit(failures)
