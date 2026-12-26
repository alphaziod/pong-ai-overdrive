extends SceneTree
# The mouse pointer: hidden while Pong is played, back wherever something is clicked.
var bad: int = 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL " + what)

func _init() -> void:
	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await create_timer(0.3).timeout
	_check(not g.pointer_hidden(), "menu shows the pointer")
	g.start_chat(true)
	_check(not g.pointer_hidden(), "chat shows the pointer")
	g.start_normal_pong(2)
	g.fight.intro = 1.0
	_check(not g.pointer_hidden(), "level choice shows the pointer")
	g.fight.intro = 0.0
	_check(g.pointer_hidden(), "normal Pong hides the pointer")
	for who in ["minimax", "claude", "mapper"]:
		g.debug_launch_boss(who)
		_check(g.pointer_hidden(), who + ": entrance hides the pointer")
		g.fight.intro = 0.0
		_check(g.pointer_hidden(), who + ": fight hides the pointer")
	# only the space bar smashes (owner)
	g.fight.hold = 0.0
	g.fight.building = false
	g.fight.falling = false
	g.fight.strike = 0.0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(300.0, 200.0)
	g._unhandled_input(click)
	_check(g.fight.strike <= 0.0, "a click does not smash")
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	g._unhandled_input(space)
	_check(g.fight.strike > 0.0, "the space bar smashes")
	g._open_pause()
	_check(not g.pointer_hidden(), "pause shows the pointer")
	g.settings.open = true
	_check(not g.pointer_hidden(), "settings show the pointer")
	g.settings.open = false
	g._close_pause()
	_check(g.pointer_hidden(), "back in play hides the pointer")
	g.shop.open = true
	_check(not g.pointer_hidden(), "shop and debug menu show the pointer")
	g.shop.open = false
	g.state = "end"
	_check(not g.pointer_hidden(), "end screen shows the pointer")
	g.return_to_menu()
	_check(not g.pointer_hidden(), "menu shows the pointer again")
	print("POINTER OK" if bad == 0 else "POINTER FAIL")
	quit(1 if bad > 0 else 0)
