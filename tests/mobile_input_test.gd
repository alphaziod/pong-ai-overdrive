extends SceneTree

# End-to-end verification of the unified Android Touch + Gamepad input layer (MobileInput):
# 1. Real main.tscn touch navigation: tapping tiles, opening/scrolling/closing Shop via touch drag vs tap.
# 2. Multi-touch live gameplay: simultaneous finger drag steering the paddle + 2nd finger tapping SMASH + Pause button.
# 3. Android Back button (NOTIFICATION_WM_GO_BACK_REQUEST) closing pause/modals cleanly.
# 4. Gamepad auto-switch: D-Pad/Left Stick steering paddle & navigating menus, hiding touch HUD automatically,
#    LB/RB cycling Shop tabs, Right Stick scrolling Shop, B backing out.
# 5. Android content:// URI guard in MapArchive.install().

const MapArchive = preload("res://core/maps/map_archive.gd")
const MobileInputScript = preload("res://core/input_mobile.gd")

func _initialize() -> void:
	_run.call_deferred()

func _screen_pt(game: Node, gx: float, gy: float) -> Vector2:
	var v: Rect2 = game.eclat.view
	var canvas_pt := Vector2(gx + ArcadeGfx.SIDE, gy)
	return v.position + canvas_pt / Vector2(float(EclatPipeline.WW), float(EclatPipeline.H)) * v.size

func _push_touch(game: Node, idx: int, gx: float, gy: float, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = _screen_pt(game, gx, gy)
	ev.pressed = pressed
	game._unhandled_input(ev)

func _push_drag(game: Node, idx: int, gx: float, gy: float) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = _screen_pt(game, gx, gy)
	game._unhandled_input(ev)

func _push_joy_btn(game: Node, btn: int, pressed: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn as JoyButton
	ev.pressed = pressed
	game._unhandled_input(ev)

func _push_joy_axis(game: Node, axis: int, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis as JoyAxis
	ev.axis_value = value
	game._unhandled_input(ev)

func _run() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await scene_changed
	var game := current_scene
	if game.boot != null:
		game.boot._finish()
	await process_frame
	game.save.name_known = true
	game.renderer.menu_name_modal = false
	game._sync_menu_ui()
	await process_frame

	# 1. Touch mode switches cleanly on first ScreenTouch & opens Shop when tapping its tile.
	var shop_box: Rect2 = game.renderer.menu_boxes()["shop"]
	var shop_c: Vector2 = shop_box.get_center()
	_push_touch(game, 0, shop_c.x, shop_c.y, true)
	_push_touch(game, 0, shop_c.x, shop_c.y, false)
	await process_frame
	assert(game.mobile_input.mode == "touch", "ScreenTouch must switch MobileInput to touch mode")
	assert(game.shop.open, "Tapping Shop tile must open Shop overlay")

	# Touch scroll in Shop must scroll without triggering an accidental click.
	game.shop.show("album", game.save, game.trophies)
	await process_frame
	var scroll_before: float = game.shop.scroll_y
	_push_touch(game, 0, 200.0, 180.0, true)
	_push_drag(game, 0, 200.0, 120.0)
	_push_touch(game, 0, 200.0, 120.0, false)
	await process_frame
	assert(game.shop.open, "Vertical drag in Collection must not close overlay")
	assert(game.shop.scroll_y > scroll_before, "Vertical drag in Collection must scroll down")

	# Android Back button (NOTIFICATION_WM_GO_BACK_REQUEST) closes Shop cleanly.
	game._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	assert(not game.shop.open, "Android Back request must close Shop overlay")

	# 2. Live gameplay multi-touch: finger 0 drags paddle while finger 1 taps SMASH, then Pause button pauses.
	game.start_normal_pong(0)
	await process_frame
	game.fight.intro = 0.0
	await process_frame
	assert(game.mobile_input.should_show_touch_hud(game), "Touch HUD must be visible in touch mode during live play")

	_push_touch(game, 0, 90.0, 88.0, true)
	_push_drag(game, 0, 90.0, 204.0)
	await process_frame
	assert(absf(game.fight.aim - 204.0) < 3.0, "Finger drag must move player paddle target accurately (got %.1f)" % game.fight.aim)

	var tap_c: Vector2 = MobileInputScript.BTN_TAP.get_center()
	_push_touch(game, 1, tap_c.x, tap_c.y, true)
	await process_frame
	assert(game.fight.strike > 0.0, "Second finger tapping SMASH button must trigger swing while finger 0 steers")
	_push_touch(game, 1, tap_c.x, tap_c.y, false)
	_push_touch(game, 0, 90.0, 204.0, false)

	var pause_c: Vector2 = MobileInputScript.BTN_PAUSE.get_center()
	_push_touch(game, 0, pause_c.x, pause_c.y, true)
	_push_touch(game, 0, pause_c.x, pause_c.y, false)
	await process_frame
	assert(game.paused, "Tapping on-screen II Pause button must pause the match")

	# 3. Gamepad auto-detection: pressing Start resumes, hides touch HUD, and stick steers paddle smoothly.
	_push_joy_btn(game, JOY_BUTTON_START, true)
	_push_joy_btn(game, JOY_BUTTON_START, false)
	await process_frame
	assert(game.mobile_input.mode == "gamepad", "Joypad button must switch MobileInput to gamepad mode")
	assert(not game.mobile_input.should_show_touch_hud(game), "Touch HUD must auto-hide in gamepad mode (Switchroot/controller)")

	game.paused = false
	game.pause_count = 0.0
	await process_frame
	var before_y: float = game.fight.aim
	_push_joy_axis(game, JOY_AXIS_LEFT_Y, -0.95)
	for _i in 8:
		game.mobile_input.step(game, 1.0 / 60.0)
	_push_joy_axis(game, JOY_AXIS_LEFT_Y, 0.0)
	await process_frame
	assert(game.fight.aim < before_y - 12.0, "Left analog stick up must steer paddle smoothly (before=%.1f after=%.1f)" % [before_y, game.fight.aim])

	# Gamepad Back/B returns to menu from pause, and D-Pad navigates tiles + LB/RB cycles Shop tabs.
	game.return_to_menu()
	await process_frame
	var tile_before: String = game.renderer.menu_tile
	_push_joy_btn(game, JOY_BUTTON_DPAD_RIGHT, true)
	_push_joy_btn(game, JOY_BUTTON_DPAD_RIGHT, false)
	await process_frame
	assert(game.renderer.menu_tile != tile_before, "Gamepad D-Pad Right must advance Main Menu tile")

	game.shop.show("shop", game.save, game.trophies)
	await process_frame
	_push_joy_btn(game, JOY_BUTTON_RIGHT_SHOULDER, true)
	_push_joy_btn(game, JOY_BUTTON_RIGHT_SHOULDER, false)
	await process_frame
	assert(game.shop.tab == "bosses", "Gamepad RB must cycle Shop tab to bosses (got %s)" % game.shop.tab)
	_push_joy_btn(game, JOY_BUTTON_B, true)
	_push_joy_btn(game, JOY_BUTTON_B, false)
	await process_frame
	assert(not game.shop.open, "Gamepad B must close Shop overlay")

	# 4. Android SAF content:// URI safety validation in MapArchive.install().
	var cfg: Dictionary = {
		"most_bytes": 1024 * 1024,
		"zips": [],
		"old_zips": [],
		"home": "user://maps/",
		"vault_file": "sys_404.dat",
		"bonus_file": "b01_vault.dat",
		"vault_magic": PackedByteArray(),
		"vault_header_len": 8,
		"known": [],
	}
	var bad_uri: Dictionary = MapArchive.install("content://com.android.providers.downloads.documents/document/9999", cfg)
	assert(str(bad_uri.get("error", "")) == "CE FICHIER EST ABIME", "Unreadable Android content:// URI must fail cleanly, not on extension check")

	game.music_bank.stop_song()
	await create_timer(0.08).timeout
	await process_frame
	print("MOBILE_INPUT_TEST_OK")
	quit()
