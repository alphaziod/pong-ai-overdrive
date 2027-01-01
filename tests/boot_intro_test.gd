extends SceneTree

const INTRO := preload("res://scenes/boot_intro.tscn")

var completions := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		var intro := INTRO.instantiate()
		intro.intro_finished.connect(func(): completions += 1)
		root.add_child(intro)
		assert(intro.claude.texture != null and intro.tick.stream != null)
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		key.echo = true
		root.push_input(key, true)
		assert(intro.visible)
		key.echo = false
		root.push_input(key, true)
		assert(not intro.visible and not intro.tick.playing)
		await process_frame
	assert(completions == 3)
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	var game := current_scene
	assert(game.boot != null and not game.renderer.menu_name_modal)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(228, 180)
	click.pressed = true
	root.push_input(click, true)
	assert(game.boot == null and game.state == "start")
	assert(game.renderer.menu_name_modal == (not game.save.name_known))
	var scene := INTRO.instantiate()
	scene.volume = 0
	scene.intro_finished.connect(func(): completions += 1)
	root.add_child(scene)
	var terminal := scene.get_node("Screen/Terminal")
	scene.timeline.custom_step(0.49)
	assert(terminal.body.text == "Thinking...")
	scene.timeline.custom_step(2.0)
	assert(terminal.body.visible_ratio == 1.0 and terminal.aside.visible_characters == 0)
	scene.timeline.custom_step(1.8)
	assert(terminal.aside.visible_ratio == 1.0 and scene.bubble.visible)
	assert(scene.title_scale == 1.0 and scene.buttons_scale == 1.0 and not scene.tick.playing)
	scene.timeline.custom_step(1.72)
	assert(completions == 4 and scene.is_queued_for_deletion())
	game.music_bank.stop_song()
	await create_timer(0.08).timeout
	await process_frame
	quit()
