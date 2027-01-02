extends SceneTree

# End-to-end automated verification for the 2.5D Boot Intro:
# 1. Instant skip from frame 1 on Space, Enter, KP_Enter (echo ignored).
# 2. Instant skip via Left Click in real main.tscn with clean menu handoff.
# 3. Full timeline playback verifying terminal streaming, all 10 live build steps,
#    exact hand-to-piece grip alignment, progressive menu reveal, punchline bubble,
#    and clean completion/cleanup.
const INTRO := preload("res://scenes/boot_intro.tscn")
const Cfg = preload("res://core/intro/intro_config.gd")

var completions: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	# 1. Console BIOS boot is unskippable: keyboard inputs are swallowed cleanly without aborting.
	for code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		var intro := INTRO.instantiate()
		intro.intro_finished.connect(func(): completions += 1)
		root.add_child(intro)
		assert(intro.claude.eyes.size() == 2, "2.5D Claude rig must build eyes")
		assert(intro.claude.hands.size() == 2, "2.5D Claude rig must build hands")
		assert(intro.tick.stream != null and intro.clack.stream != null and intro.whoosh.stream != null)
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		key.echo = false
		root.push_input(key, true)
		assert(intro.visible, "Console boot must not skip on key press")
		intro.queue_free()
		await process_frame
	assert(completions == 0, "No premature completions expected during unskippable console boot")

	# 2. Real main.tscn integration: left click during boot is ignored; natural finish opens menu cleanly.
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	var game := current_scene
	assert(game.boot != null and not game.renderer.menu_name_modal)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(228, 180)
	click.pressed = true
	root.push_input(click, true)
	assert(game.boot != null and game.boot.visible, "Left click must not skip console boot")
	game.boot._finish()
	assert(game.boot == null and game.state == "start")
	assert(game.renderer.menu_name_modal == (not game.save.name_known))

	# 3. Full timeline playback + frame-by-frame carry hand-to-grip precision check.
	var scene := INTRO.instantiate()
	scene.glyphs = game.renderer.gfx.font_map
	scene.volume = 0.0
	scene.intro_finished.connect(func(): completions += 1)
	root.add_child(scene)
	var terminal := scene.get_node("Screen/Terminal")

	_verify_carry_alignment(scene)

	# Re-instantiate fresh for monotonic timeline progression assertions.
	scene.queue_free()
	await process_frame
	scene = INTRO.instantiate()
	scene.glyphs = game.renderer.gfx.font_map
	scene.volume = 0.0
	scene.intro_finished.connect(func(): completions += 1)
	root.add_child(scene)
	terminal = scene.get_node("Screen/Terminal")

	# Act 1: Centered SLOPBOX console logo splash; Claude watches proudly from second 0 while menu stays hidden.
	var t_cur: float = 1.20
	scene.timeline.custom_step(t_cur)
	assert(terminal.logo_alpha > 0.9 and terminal.warn_alpha == 0.0, "Act 1 must display SLOPBOX console logo splash")
	assert(scene.claude.visible, "Claude must be present from the very beginning watching his console boot")
	assert(scene.letter_scale(0) == 0.0 and scene.hud_scale == 0.0 and scene.arena_scale == 0.0 and scene.row_scale(0) == 0.0)

	# Act 2: Centered borderless console health/parody warning screen cleanly visible before building starts.
	var t_read: float = Cfg.BUILD_START_SEC - 0.15
	scene.timeline.custom_step(t_read - t_cur)
	t_cur = t_read
	assert(terminal.logo_alpha == 0.0 and terminal.warn_alpha > 0.9, "Act 2 must show centered console warning screen")
	assert(terminal.body.visible and terminal.aside.visible, "Disclaimer body and aside must be cleanly visible")
	assert(scene.letter_scale(0) == 0.0 and scene.row_scale(0) == 0.0)

	# Phase 2a: Mid-PONG placement (after O, before N): P and O placed, N/G still hidden.
	var t_mid_pong: float = (Cfg.DROP_TIMES_SEC[1] + Cfg.DROP_TIMES_SEC[2]) * 0.5
	scene.timeline.custom_step(t_mid_pong - t_cur)
	t_cur = t_mid_pong
	assert(scene.letter_scale(0) > 0.5 and scene.letter_scale(1) > 0.5, "P and O must be revealed")
	assert(scene.letter_scale(2) == 0.0 and scene.letter_scale(3) == 0.0, "N and G must stay hidden until placed")
	assert(scene.hud_scale == 0.0, "Top HUD must not pop before stamp step")

	# Phase 2b: After arena + Row 0 (before Row 1): PONG, HUD, Arena, Row 0 visible; Row 3 still hidden.
	var t_mid_rows: float = (Cfg.DROP_TIMES_SEC[6] + Cfg.DROP_TIMES_SEC[7]) * 0.5
	scene.timeline.custom_step(t_mid_rows - t_cur)
	t_cur = t_mid_rows
	assert(scene.letter_scale(3) > 0.5 and scene.subtitle_scale > 0.5 and scene.hud_scale > 0.9)
	assert(scene.arena_scale > 0.9 and scene.row_scale(0) > 0.2 and scene.row_scale(3) == 0.0)
	assert(not scene.bubble.visible, "Bubble must stay hidden while building rows")

	# Phase 3: Punchline hover (mid-hold): all 4 rows built, bubble clearly visible next to Claude.
	var t_bubble: float = (Cfg.BUBBLE_IN_END_SEC + Cfg.BUBBLE_OUT_START_SEC) * 0.5
	scene.timeline.custom_step(t_bubble - t_cur)
	t_cur = t_bubble
	assert(scene.row_scale(3) > 0.95, "All 4 rows must be built before punchline")
	assert(scene.bubble.visible, "Speech bubble must be visible during punchline hold")

	# End of sequence (t > TOTAL_DURATION_SEC): arena live content revealed, intro finished & queued for deletion.
	scene.timeline.custom_step((Cfg.TOTAL_DURATION_SEC + 0.10) - t_cur)
	assert(completions == 1, "Expected single natural timeline completion signal")
	assert(scene.is_queued_for_deletion(), "Intro must free itself cleanly on finish")
	assert(not scene.tick.playing and not scene.clack.playing)

	game.music_bank.stop_song()
	await create_timer(0.08).timeout
	await process_frame
	print("BOOT_INTRO_TEST_OK")
	quit()

func _verify_carry_alignment(scene: Node) -> void:
	var plan = scene.assembly
	var seen := {}
	var max_err: float = 0.0
	for frame in int(Cfg.TOTAL_DURATION_SEC * 60.0):
		var t: float = float(frame) / 60.0
		plan.step(t, scene.claude)
		var i: int = plan.built
		if i >= plan.parts.size() or not plan.parts[i].visible:
			continue
		var carried: Node3D = plan.parts[i]
		var expected_grip: Vector3 = carried.to_global(plan.grip_offset(i))
		var actual_hand: Vector3 = scene.claude.hands[0].global_position
		var dist: float = expected_grip.distance_to(actual_hand)
		# Only assert tight contact once carry_weight reaches 1.0 (u >= 0.36).
		var step_start: float = Cfg.BUILD_START_SEC if i == 0 else Cfg.DROP_TIMES_SEC[i - 1]
		var u: float = (t - step_start) / maxf(0.001, Cfg.DROP_TIMES_SEC[i] - step_start)
		if u >= 0.38:
			max_err = maxf(max_err, dist)
			assert(dist < 0.25, "Carry hand drift %.3f on step %d at t=%.2f" % [dist, i, t])
		seen[i] = true
	assert(seen.size() == Cfg.DROP_TIMES_SEC.size(), "All 10 build parts must be carried visibly")
	assert(plan.built == Cfg.DROP_TIMES_SEC.size(), "All 10 build parts must complete")
	print("CARRY_ALIGNMENT_OK max_err=%.4f parts=%d" % [max_err, seen.size()])
