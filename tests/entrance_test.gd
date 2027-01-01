extends SceneTree

var errors := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("ENTRANCE FAILED ", label)
		errors += 1

func _init() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() and OS.get_environment("CI").is_empty():
		printerr("Use a disposable XDG_DATA_HOME for the game scene.")
		quit(1)
		return
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await game.ready
	game.set_process(false)
	game.sounds.muted = true
	game.music_bank.muted = true
	game.renderer.menu_name_modal = false
	game.state = "fight"
	var view: PongArenaRenderer = game.renderer
	var f := OverdriveFight.new(73, true)
	game.fight = f
	view.fight = f
	f.first_boss = "deepseek"
	f.own_course = true
	f.setup_run(SaveData.new())
	check(view.on_stage(), "no room before the drop")
	var first := f.balls[0]
	var reveal := -1.0
	for tick in 2600:
		f.song_time = f.song_from + tick * FixedSteps.STEP
		f.step()
		if not view.on_stage() and reveal < 0:
			reveal = f.intro
		if f.intro <= 0.0:
			break
	check(reveal > 0.7 and reveal < 1.0, "room is visible before service")
	check(f.balls[0] == first and f.hold <= 0 and first.x >= 200, "opening keeps the real serve")
	f.step()
	check(first.x > 200 and not EntranceScene.Arena.charging(f), "cue ends on release")
	f.enter_round(1)
	var next := f.balls[0]
	for light in [false, true]:
		game.light_mode = light
		for left in [3.0, 2.85, 2.1, 1.0, 0.85, 0.68, 0.41, 0.01]:
			f.intro = left
			view.render_frame()
			check(f.intro == left and f.balls[0] == next and next.x == 200 and next.y == 145 and f.hold == 0.75, "draw is read-only")
	for tick in 240:
		f.step()
		if f.hold <= 0.0:
			break
		check(EntranceScene.Arena.charging(f), "steady ball during second serve")
	f.step()
	check(next.x > 200 and not EntranceScene.Arena.charging(f), "second service released")
	f.await_song = true
	f.intro = OverdriveFight.CARD_UP
	check(view.on_stage(), "song picker keeps card closed")
	f.await_song = false
	f.setup_normal(2)
	check(not view.on_stage() and not EntranceScene.Arena.charging(f), "classic stays independent")
	game.queue_free()
	await process_frame
	print("ENTRANCE errors=", errors)
	quit(1 if errors else 0)
