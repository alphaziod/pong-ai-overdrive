extends SceneTree
# The name window (web: edition.js Pseudo): opens by itself at the first start, then never again.
var bad: int = 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL " + what)

func _start(old: Variant = null) -> Node:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveData.DEFAULT_PATH))
	if old != null:
		var f := FileAccess.open(SaveData.DEFAULT_PATH, FileAccess.WRITE)
		f.store_string(JSON.stringify(old))
		f.close()
	return _again()

func _again() -> Node:
	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	return g

func _key(g: Node, code: Key, letter: String = "") -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
	e.pressed = true
	g._unhandled_input(e)

# A real click in the middle of a button.
func _click(g: Node, where: Rect2) -> void:
	var at: Vector2 = where.get_center() + Vector2(ArcadeGfx.SIDE, 0.0)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at / Vector2(EclatPipeline.WW, EclatPipeline.H) * g.eclat.view.size + g.eclat.view.position
	g._unhandled_input(e)

func _init() -> void:
	# this test erases the save: never on a player's own folder
	if not OS.get_environment("XDG_DATA_HOME").contains("tmp") and OS.get_environment("CI").is_empty():
		print("NAME SKIPPED (needs a temporary XDG_DATA_HOME)")
		quit(0)
		return
	var g := _start()
	await create_timer(0.2).timeout
	_check(g.renderer.menu_name_modal and g.renderer.menu_name_draft.is_empty(), "asked at the first start, empty")
	_key(g, KEY_ESCAPE)
	_check(g.renderer.menu_name_modal and not g.paused, "escape does not skip the first question")
	for ch in "léa_1":
		_key(g, KEY_NONE, ch)
	_key(g, KEY_N, "n")
	_key(g, KEY_BACKSPACE)
	_check(g.renderer.menu_name_draft == "LEA1", "letters only: " + g.renderer.menu_name_draft)
	_key(g, KEY_ENTER)
	_check(not g.renderer.menu_name_modal and g.renderer.player_name == "LEA1" and g.state == "start", "enter keeps the name")
	g.free()
	g = _again()
	_check(not g.renderer.menu_name_modal and g.save.player_name == "LEA1", "never asked again")
	_key(g, KEY_N, "n")
	_check(g.renderer.menu_name_modal and g.renderer.menu_name_draft == "LEA1", "N changes it")
	_key(g, KEY_ESCAPE)
	_check(not g.renderer.menu_name_modal, "escape cancels a change")
	g.free()
	g = _start()
	_key(g, KEY_ENTER)
	_check(g.save.player_name == "USER" and g.save.name_known, "empty = USER")
	g.free()
	g = _start()
	await create_timer(0.2).timeout
	_click(g, PongArenaRenderer.NAME_LANG)
	_check(g.locale.english and g.renderer.menu_name_modal, "the language button")
	_click(g, Rect2(10.0, 215.0, 4.0, 4.0))
	_check(not g.shop.open and g.renderer.menu_name_modal, "the menu behind does not take clicks")
	_key(g, KEY_NONE, "z")
	_click(g, PongArenaRenderer.NAME_OK)
	_check(g.save.player_name == "Z" and not g.renderer.menu_name_modal and g.state == "start", "the PLAY button")
	g.free()
	g = _start({"name": "SAYA", "coins": 77})
	_check(g.renderer.menu_name_modal and g.save.coins == 77, "old default name: asked once, save kept")
	g.free()
	g = _start({"name": "BOB"})
	_check(not g.renderer.menu_name_modal and g.save.player_name == "BOB", "a chosen name is kept")
	g.free()
	print("NAME OK" if bad == 0 else "NAME FAIL")
	quit(1 if bad > 0 else 0)
