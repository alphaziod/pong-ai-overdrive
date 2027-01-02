class_name MobileInput
extends RefCounted

# Unified touch & gamepad input layer for Android phones/tablets, Switchroot Android, and PC controllers.
# Why: keeps main.gd clean while providing zero-duplication multi-touch (simultaneous thumb paddle +
# action/K1/K2/pause buttons), scroll-vs-tap disambiguation in Shop/Collection/Maps, Android virtual
# keyboard + Back button integration, and full automatic touch/gamepad mode switching.

# --- Configurable parameters (single-variable tuning with units) ---
# Analog stick deadzone in normalized axis units [0.0, 1.0]; ignores stick drift below this threshold.
const STICK_DEADZONE: float = 0.24
# Analog stick threshold [0.0, 1.0] to register a digital menu navigation press (Up/Down/Left/Right).
const STICK_MENU_THRESHOLD: float = 0.52
# Vertical paddle speed (game px/sec) at full stick/D-Pad deflection during Pong & boss fights.
const PADDLE_STICK_SPEED_PX_SEC: float = 340.0
# Horizontal cursor/paddle speed (game px/sec) for turned arenas, Mapperatorinator, and Bonus 01.
const PADDLE_STICK_X_SPEED_PX_SEC: float = 360.0
# Delay (seconds) before holding a direction on stick/D-Pad begins auto-repeating in menus.
const NAV_REPEAT_INITIAL_SEC: float = 0.34
# Repeat interval (seconds) while holding a direction on stick/D-Pad in menus.
const NAV_REPEAT_RATE_SEC: float = 0.13
# Continuous right-stick scroll speed (game px/sec) in Shop, Collection, Lore, and Trophies.
const SCROLL_STICK_SPEED_PX_SEC: float = 260.0
# Minimum vertical finger movement (game px) before a touch gesture becomes a scroll instead of a tap.
const TOUCH_SCROLL_DEADZONE_PX: float = 6.0
# Multiplier converting touch drag delta (game px) to ShopOverlay.scroll() units.
const TOUCH_SCROLL_GAIN: float = 1.25
# Vertical drag distance (game px) per map step when scrolling MapSelect by touch.
const TOUCH_MAPS_STEP_PX: float = 22.0
# Opacity [0.0, 1.0] of the translucent on-screen touch HUD buttons during active gameplay.
const TOUCH_UI_ALPHA: float = 0.56
# Active pressed boost added to TOUCH_UI_ALPHA when a touch button is held down.
const TOUCH_UI_ACTIVE_ALPHA: float = 0.90

# On-screen touch HUD rectangles in game coordinates (0..400 x 0..256).
const BTN_PAUSE := Rect2(374.0, 3.0, 22.0, 14.0)
const BTN_TAP := Rect2(342.0, 212.0, 52.0, 36.0)
const BTN_K1 := Rect2(302.0, 212.0, 44.0, 36.0)
const BTN_K2 := Rect2(350.0, 212.0, 44.0, 36.0)

# Shop tab cycle order for gamepad LB/RB shoulder buttons.
const SHOP_TABS: Array[String] = ["shop", "bosses", "album", "icones", "barres", "pseudos", "succes", "lore"]

# Active input mode: "desktop" (mouse/keyboard), "touch" (Android screen), or "gamepad" (controller/Joy-Con).
var mode: String = "desktop"

# Internal guard preventing synthetic events dispatched into game._unhandled_input from re-entering MobileInput.
var _dispatching: bool = false

# Active multi-touch tracking during live gameplay (touch_index -> role/keycode).
var _paddle_touch_id: int = -1
var _pause_touch_id: int = -1
var _action_touches: Dictionary = {} # int(touch_index) -> int(keycode)

# Scroll-vs-tap tracking inside scrollable UI (Shop, Collection, Lore, Maps).
var _ui_touch_id: int = -1
var _ui_touch_start := Vector2.ZERO
var _ui_touch_last_y: float = 0.0
var _ui_touch_scrolled: bool = false
var _maps_drag_accum: float = 0.0

# Gamepad continuous steering & menu auto-repeat state.
var _pad_pos := Vector2(180.0, 146.0)
var _pad_initialized: bool = false
var _joy_axes: Dictionary = {
	JOY_AXIS_LEFT_X: 0.0,
	JOY_AXIS_LEFT_Y: 0.0,
	JOY_AXIS_RIGHT_Y: 0.0,
}
var _dpad_held: Dictionary = {
	JOY_BUTTON_DPAD_UP: false,
	JOY_BUTTON_DPAD_DOWN: false,
	JOY_BUTTON_DPAD_LEFT: false,
	JOY_BUTTON_DPAD_RIGHT: false,
}
var _nav_dir: int = KEY_NONE
var _nav_timer: float = 0.0
var _maps_stick_accum: float = 0.0
var _was_live_play: bool = false

func _init() -> void:
	if OS.has_feature("android") or OS.has_feature("mobile"):
		mode = "gamepad" if not Input.get_connected_joypads().is_empty() else "touch"
	else:
		mode = "desktop"

# True when the player is actively controlling the paddle in a live match (normal Pong, Boss, Extra, or Bonus 01).
func is_live_play(game) -> bool:
	if game == null or game.boot != null:
		return false
	if game.shop.open or game.settings.open or game.gate.open or game.maps.open or game.loader.open or game.result.open:
		return false
	if game.bonus != null:
		return game.bonus.phase in ["open", "restart", "play"] and not game.bonus.paused
	if game.state != "fight" or game.fight == null or game.paused:
		return false
	if game.fight.falling or game.fight.over or game.fight.auto:
		return false
	if game.transition != null and game.transition.blocks_gameplay():
		return false
	return true

# True when the on-screen touch HUD buttons (Pause + TAP or K1/K2) should be rendered.
func should_show_touch_hud(game) -> bool:
	return mode == "touch" and is_live_play(game)

# True when 2-key rhythm buttons (K1 / K2) should be shown instead of the single TAP/SMASH button.
func is_two_key_mode(game) -> bool:
	if game == null:
		return false
	if game.bonus != null and game.bonus.fight != null:
		return true
	if game.fight == null:
		return false
	if game.fight._s20_active():
		return true
	if game.fight.ai_id == "mapper" and game.fight.cheats.has("mapper"):
		var mc = game.fight.cheats["mapper"]
		if mc.is_manual_song():
			return true
	return false

# Opens or hides the OS virtual keyboard on mobile/touch devices for the player name modal.
func show_virtual_keyboard(game) -> void:
	if not (OS.has_feature("android") or OS.has_feature("mobile") or mode == "touch"):
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var draft: String = game.renderer.menu_name_draft if game != null and game.renderer != null else ""
		DisplayServer.virtual_keyboard_show(draft)

func hide_virtual_keyboard() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()

# Handles Android system Back button (NOTIFICATION_WM_GO_BACK_REQUEST) as a clean ESC press.
func handle_back_request(game) -> void:
	if game == null or game.boot != null:
		return
	if game.renderer != null and game.renderer.menu_name_modal:
		hide_virtual_keyboard()
	_emit_key(game, KEY_ESCAPE, true)
	_emit_key(game, KEY_ESCAPE, false)

# Main entry point called at the very top of Main._unhandled_input().
# Returns true when the event was consumed and Main._unhandled_input() should return immediately.
func handle_input(game, event: InputEvent) -> bool:
	if _dispatching or game == null:
		return false
	if game.boot != null:
		# Boot intro is intentionally unskippable on every platform, but still record active mode cleanly.
		if event is InputEventScreenTouch:
			mode = "touch"
		elif event is InputEventJoypadButton and event.pressed:
			mode = "gamepad"
		return false

	if event is InputEventScreenTouch:
		mode = "touch"
		_handle_screen_touch(game, event)
		return true

	if event is InputEventScreenDrag:
		mode = "touch"
		_handle_screen_drag(game, event)
		return true

	if event is InputEventJoypadButton:
		mode = "gamepad"
		_handle_joypad_button(game, event)
		return true

	if event is InputEventJoypadMotion:
		_handle_joypad_motion(game, event)
		return true

	# Switch back to desktop mode when real mouse/keyboard input arrives on non-mobile hosts.
	if not (OS.has_feature("android") or OS.has_feature("mobile")):
		if event is InputEventKey and event.pressed and not event.echo:
			mode = "desktop"
		elif event is InputEventMouseButton and event.pressed:
			mode = "desktop"

	return false

# Per-frame update called from Main._process(delta) for smooth analog stick steering & menu repeat.
func step(game, delta: float) -> void:
	if game == null or game.boot != null:
		return
	var live: bool = is_live_play(game)
	if live and not _was_live_play:
		_sync_pad_from_fight(game)
	elif not live and _was_live_play:
		# Release any stuck virtual touch buttons when pausing or leaving a match.
		_release_all_live_touches(game)
	_was_live_play = live

	if mode != "gamepad":
		_nav_dir = KEY_NONE
		return

	var dt: float = minf(delta, 0.05)
	if live:
		_nav_dir = KEY_NONE
		_step_gamepad_paddle(game, dt)
	else:
		_step_gamepad_menu_nav(game, dt)
		_step_gamepad_scroll(game, dt)

# Renders subtle console-styled translucent touch buttons on top of live gameplay (only in touch mode).
func draw_overlay(gfx: ArcadeGfx, canvas: Canvas2D, game) -> void:
	if not should_show_touch_hud(game):
		return
	var pause_on: bool = _pause_touch_id >= 0
	_draw_touch_btn(gfx, canvas, BTN_PAUSE, "II", "#7ae8ff", pause_on, 1.0)
	if is_two_key_mode(game):
		var k1_on: bool = _has_action_key(game.save.osu_key_1)
		var k2_on: bool = _has_action_key(game.save.osu_key_2)
		_draw_touch_btn(gfx, canvas, BTN_K1, "K1", "#48f0ff", k1_on, 2.0)
		_draw_touch_btn(gfx, canvas, BTN_K2, "K2", "#ff5cc8", k2_on, 2.0)
	else:
		var tap_key: int = _single_action_key(game)
		var tap_on: bool = _has_action_key(tap_key)
		var label: String = "TAP" if (game.fight != null and game.fight.ai_id == "mapper") else "SMASH"
		_draw_touch_btn(gfx, canvas, BTN_TAP, label, "#ff6bd6", tap_on, 1.0 if label.length() > 3 else 2.0)

func _draw_touch_btn(gfx: ArcadeGfx, _canvas: Canvas2D, r: Rect2, label: String, accent_hex: String, active: bool, scale: float) -> void:
	var a: float = TOUCH_UI_ACTIVE_ALPHA if active else TOUCH_UI_ALPHA
	var fill := Color(0.05, 0.08, 0.16, a * 0.72)
	var border := Color.html(accent_hex)
	border.a = a
	gfx.frame(r, border, fill, 1.0)
	var text_col := Color(1.0, 1.0, 1.0, minf(1.0, a + 0.18))
	var tw: float = gfx.raw_text_width(label, scale)
	var th: float = 5.0 * scale
	gfx.draw_raw_text(label, r.position.x + (r.size.x - tw) * 0.5, r.position.y + (r.size.y - th) * 0.5, text_col, scale)

# --- Touch handling ---

func _to_game_xy(game, screen_pos: Vector2) -> Vector2:
	var at: Vector2 = game.eclat.to_game(screen_pos)
	return Vector2(at.x - ArcadeGfx.SIDE, at.y)

func _from_game_xy(game, game_xy: Vector2) -> Vector2:
	var v: Rect2 = game.eclat.view
	var canvas_pt := Vector2(game_xy.x + ArcadeGfx.SIDE, game_xy.y)
	return v.position + canvas_pt / Vector2(float(EclatPipeline.WW), float(EclatPipeline.H)) * v.size

func _is_scrollable_ui(game) -> bool:
	return game.shop.open or game.maps.open

func _single_action_key(game) -> int:
	if game.fight != null and game.fight.ai_id == "mapper":
		return game.save.osu_key_pong
	return KEY_SPACE

func _has_action_key(keycode: int) -> bool:
	for k in _action_touches.values():
		if int(k) == keycode:
			return true
	return false

func _handle_screen_touch(game, event: InputEventScreenTouch) -> void:
	var idx: int = event.index
	var g := _to_game_xy(game, event.position)

	if is_live_play(game):
		if event.pressed:
			if BTN_PAUSE.has_point(g):
				_pause_touch_id = idx
				_emit_key(game, KEY_ESCAPE, true)
				_emit_key(game, KEY_ESCAPE, false)
				return
			if is_two_key_mode(game):
				if BTN_K1.has_point(g):
					var k1: int = game.save.osu_key_1
					_action_touches[idx] = k1
					_emit_key(game, k1, true)
					return
				if BTN_K2.has_point(g):
					var k2: int = game.save.osu_key_2
					_action_touches[idx] = k2
					_emit_key(game, k2, true)
					return
			elif BTN_TAP.has_point(g):
				var tk: int = _single_action_key(game)
				_action_touches[idx] = tk
				_emit_key(game, tk, true)
				return
			# Allow tapping normal Pong level-select arrows during pre-match intro.
			if game.bonus == null and game.fight != null and not game.fight.boss and game.fight.intro > 0.0 and g.y > 136.0 and g.y < 164.0:
				_emit_mouse_motion(game, event.position)
				_emit_mouse_button(game, event.position, true)
				_emit_mouse_button(game, event.position, false)
				return
			# Otherwise this finger steers the paddle smoothly.
			_paddle_touch_id = idx
			_pad_pos = g
			_pad_initialized = true
			_emit_mouse_motion(game, event.position)
		else:
			if idx == _pause_touch_id:
				_pause_touch_id = -1
				return
			if _action_touches.has(idx):
				var held_key: int = int(_action_touches[idx])
				_action_touches.erase(idx)
				_emit_key(game, held_key, false)
				return
			if idx == _paddle_touch_id:
				_paddle_touch_id = -1
		return

	# Non-live UI screens (menus, shop, collection, settings, gate, chat, pause, results, name modal).
	if game.renderer != null and game.renderer.menu_name_modal and game.state == "start":
		if event.pressed:
			if PongArenaRenderer.NAME_OK.has_point(g) or PongArenaRenderer.NAME_LANG.has_point(g):
				_emit_mouse_motion(game, event.position)
				_emit_mouse_button(game, event.position, true)
				_emit_mouse_button(game, event.position, false)
				if PongArenaRenderer.NAME_OK.has_point(g):
					hide_virtual_keyboard()
			else:
				show_virtual_keyboard(game)
		return

	if _is_scrollable_ui(game):
		if event.pressed:
			if _ui_touch_id < 0:
				_ui_touch_id = idx
				_ui_touch_start = g
				_ui_touch_last_y = g.y
				_ui_touch_scrolled = false
				_maps_drag_accum = 0.0
				_emit_mouse_motion(game, event.position)
		elif idx == _ui_touch_id:
			var was_scroll: bool = _ui_touch_scrolled
			_ui_touch_id = -1
			_ui_touch_scrolled = false
			if not was_scroll:
				_emit_mouse_motion(game, event.position)
				_emit_mouse_button(game, event.position, true)
				_emit_mouse_button(game, event.position, false)
		return

	# Direct tap on non-scrollable UI.
	if event.pressed:
		_emit_mouse_motion(game, event.position)
		_emit_mouse_button(game, event.position, true)
	else:
		_emit_mouse_button(game, event.position, false)

func _handle_screen_drag(game, event: InputEventScreenDrag) -> void:
	var idx: int = event.index
	var g := _to_game_xy(game, event.position)

	if is_live_play(game):
		if idx == _paddle_touch_id or (_paddle_touch_id < 0 and not _action_touches.has(idx) and idx != _pause_touch_id):
			_paddle_touch_id = idx
			_pad_pos = g
			_pad_initialized = true
			_emit_mouse_motion(game, event.position)
		return

	if _is_scrollable_ui(game) and idx == _ui_touch_id:
		var dy: float = g.y - _ui_touch_last_y
		if not _ui_touch_scrolled and absf(g.y - _ui_touch_start.y) >= TOUCH_SCROLL_DEADZONE_PX:
			_ui_touch_scrolled = true
		if _ui_touch_scrolled:
			if game.shop.open:
				game.shop.scroll(-dy * TOUCH_SCROLL_GAIN)
			elif game.maps.open:
				_maps_drag_accum += -dy
				while _maps_drag_accum >= TOUCH_MAPS_STEP_PX:
					_maps_drag_accum -= TOUCH_MAPS_STEP_PX
					game._maps_move(1)
				while _maps_drag_accum <= -TOUCH_MAPS_STEP_PX:
					_maps_drag_accum += TOUCH_MAPS_STEP_PX
					game._maps_move(-1)
		_ui_touch_last_y = g.y
		return

	_emit_mouse_motion(game, event.position)

func _release_all_live_touches(game) -> void:
	_paddle_touch_id = -1
	_pause_touch_id = -1
	var keys: Array = _action_touches.values()
	_action_touches.clear()
	for k in keys:
		_emit_key(game, int(k), false)

# --- Gamepad handling (Bluetooth controllers, Switchroot Joy-Con, PC gamepads) ---

func _handle_joypad_button(game, event: InputEventJoypadButton) -> void:
	var btn: int = event.button_index
	var pressed: bool = event.pressed
	if _dpad_held.has(btn):
		_dpad_held[btn] = pressed
		if not is_live_play(game) and pressed:
			var dk: int = _dpad_to_key(btn)
			_emit_key(game, dk, true)
			_emit_key(game, dk, false)
			_nav_dir = dk
			_nav_timer = NAV_REPEAT_INITIAL_SEC
		elif not pressed and _nav_dir == _dpad_to_key(btn):
			_nav_dir = KEY_NONE
		return

	var live: bool = is_live_play(game)
	match btn:
		JOY_BUTTON_A:
			if live:
				var k_a: int = game.save.osu_key_1 if is_two_key_mode(game) else _single_action_key(game)
				_emit_key(game, k_a, pressed)
			elif pressed:
				if game.renderer != null and game.renderer.menu_name_modal and game.state == "start":
					game._accept_name()
				elif game.state == "chat" and game.chat != null and not game.chat.awaiting_keys:
					_emit_chat_advance(game)
				else:
					_emit_key(game, KEY_ENTER, true)
					_emit_key(game, KEY_ENTER, false)
		JOY_BUTTON_B:
			if live and is_two_key_mode(game):
				_emit_key(game, game.save.osu_key_2, pressed)
			elif pressed:
				_emit_key(game, KEY_ESCAPE, true)
				_emit_key(game, KEY_ESCAPE, false)
		JOY_BUTTON_X:
			if live:
				var k_x: int = game.save.osu_key_1 if is_two_key_mode(game) else _single_action_key(game)
				_emit_key(game, k_x, pressed)
			elif pressed and game.state == "start" and not game.shop.open and not game.settings.open:
				_emit_key(game, KEY_SPACE, true)
				_emit_key(game, KEY_SPACE, false)
		JOY_BUTTON_Y:
			if live and is_two_key_mode(game):
				_emit_key(game, game.save.osu_key_2, pressed)
			elif pressed and game.state == "start" and not game.shop.open and not game.settings.open:
				_emit_key(game, KEY_B, true)
				_emit_key(game, KEY_B, false)
		JOY_BUTTON_START:
			if pressed:
				if live or game.paused or (game.bonus != null and game.bonus.paused):
					_emit_key(game, KEY_ESCAPE, true)
					_emit_key(game, KEY_ESCAPE, false)
				else:
					_emit_key(game, KEY_ENTER, true)
					_emit_key(game, KEY_ENTER, false)
		JOY_BUTTON_BACK:
			if pressed:
				if game.state == "start" and not game.settings.open and not game.shop.open:
					_emit_key(game, KEY_R, true)
					_emit_key(game, KEY_R, false)
				else:
					_emit_key(game, KEY_ESCAPE, true)
					_emit_key(game, KEY_ESCAPE, false)
		JOY_BUTTON_LEFT_SHOULDER:
			if live and is_two_key_mode(game):
				_emit_key(game, game.save.osu_key_1, pressed)
			elif pressed:
				_handle_shoulder(game, -1)
		JOY_BUTTON_RIGHT_SHOULDER:
			if live and is_two_key_mode(game):
				_emit_key(game, game.save.osu_key_2, pressed)
			elif pressed:
				_handle_shoulder(game, 1)

func _handle_shoulder(game, dir: int) -> void:
	if game.shop.open:
		var idx: int = SHOP_TABS.find(game.shop.tab)
		if idx >= 0:
			var next_tab: String = SHOP_TABS[posmod(idx + dir, SHOP_TABS.size())]
			game.shop.show(next_tab, game.save, game.trophies)
			game._sync_menu_ui()
		return
	if game.maps.open:
		game._maps_move(dir)
		return
	if game.state == "start" and game.renderer != null and game.renderer.menu_tile == "play":
		_emit_key(game, KEY_D if dir > 0 else KEY_A, true)
		_emit_key(game, KEY_D if dir > 0 else KEY_A, false)
		return
	if game.state == "fight" and game.fight != null and not game.fight.boss and game.fight.intro > 0.0:
		game._step_level(dir)

func _handle_joypad_motion(game, event: InputEventJoypadMotion) -> void:
	var ax: int = event.axis
	if not _joy_axes.has(ax):
		return
	var v: float = event.axis_value
	_joy_axes[ax] = v
	if absf(v) >= STICK_DEADZONE:
		mode = "gamepad"

func _dpad_to_key(btn: int) -> int:
	match btn:
		JOY_BUTTON_DPAD_UP:
			return KEY_UP
		JOY_BUTTON_DPAD_DOWN:
			return KEY_DOWN
		JOY_BUTTON_DPAD_LEFT:
			return KEY_LEFT
		JOY_BUTTON_DPAD_RIGHT:
			return KEY_RIGHT
	return KEY_NONE

func _sync_pad_from_fight(game) -> void:
	if game.bonus != null:
		_pad_pos = game.bonus.target
		_pad_initialized = true
	elif game.fight != null:
		_pad_pos = Vector2(200.0, game.fight.me)
		_pad_initialized = true

func _axis_curved(raw: float) -> float:
	var a: float = absf(raw)
	if a < STICK_DEADZONE:
		return 0.0
	var norm: float = (a - STICK_DEADZONE) / (1.0 - STICK_DEADZONE)
	# Gentle response curve: fine precision near center, full speed at rim.
	return signf(raw) * lerpf(norm, norm * norm, 0.35)

func _step_gamepad_paddle(game, dt: float) -> void:
	if not _pad_initialized:
		_sync_pad_from_fight(game)
	var vx: float = _axis_curved(float(_joy_axes[JOY_AXIS_LEFT_X]))
	var vy: float = _axis_curved(float(_joy_axes[JOY_AXIS_LEFT_Y]))
	if bool(_dpad_held[JOY_BUTTON_DPAD_LEFT]):
		vx = -1.0
	elif bool(_dpad_held[JOY_BUTTON_DPAD_RIGHT]):
		vx = 1.0
	if bool(_dpad_held[JOY_BUTTON_DPAD_UP]):
		vy = -1.0
	elif bool(_dpad_held[JOY_BUTTON_DPAD_DOWN]):
		vy = 1.0
	if absf(vx) < 0.001 and absf(vy) < 0.001:
		return
	var full_xy: bool = game.bonus != null or (game.fight != null and (game.fight.turned > 0.0 or game.fight.ai_id == "mapper"))
	_pad_pos.y = clampf(_pad_pos.y + vy * PADDLE_STICK_SPEED_PX_SEC * dt, 4.0 if full_xy else 46.0, 252.0 if full_xy else 246.0)
	if full_xy:
		_pad_pos.x = clampf(_pad_pos.x + vx * PADDLE_STICK_X_SPEED_PX_SEC * dt, 4.0, 396.0)
	_emit_mouse_motion(game, _from_game_xy(game, _pad_pos))

func _step_gamepad_menu_nav(game, dt: float) -> void:
	var want: int = KEY_NONE
	if bool(_dpad_held[JOY_BUTTON_DPAD_UP]):
		want = KEY_UP
	elif bool(_dpad_held[JOY_BUTTON_DPAD_DOWN]):
		want = KEY_DOWN
	elif bool(_dpad_held[JOY_BUTTON_DPAD_LEFT]):
		want = KEY_LEFT
	elif bool(_dpad_held[JOY_BUTTON_DPAD_RIGHT]):
		want = KEY_RIGHT
	else:
		var sx: float = float(_joy_axes[JOY_AXIS_LEFT_X])
		var sy: float = float(_joy_axes[JOY_AXIS_LEFT_Y])
		if absf(sx) >= STICK_MENU_THRESHOLD or absf(sy) >= STICK_MENU_THRESHOLD:
			if absf(sx) > absf(sy):
				want = KEY_RIGHT if sx > 0.0 else KEY_LEFT
			else:
				want = KEY_DOWN if sy > 0.0 else KEY_UP
	if want == KEY_NONE:
		_nav_dir = KEY_NONE
		return
	if want != _nav_dir:
		_nav_dir = want
		_nav_timer = NAV_REPEAT_INITIAL_SEC
		_emit_key(game, want, true)
		_emit_key(game, want, false)
	else:
		_nav_timer -= dt
		if _nav_timer <= 0.0:
			_nav_timer = NAV_REPEAT_RATE_SEC
			_emit_key(game, want, true)
			_emit_key(game, want, false)

func _step_gamepad_scroll(game, dt: float) -> void:
	var ry: float = _axis_curved(float(_joy_axes[JOY_AXIS_RIGHT_Y]))
	if absf(ry) < 0.001:
		_maps_stick_accum = 0.0
		return
	if game.shop.open:
		game.shop.scroll(ry * SCROLL_STICK_SPEED_PX_SEC * dt)
	elif game.maps.open:
		_maps_stick_accum += ry * dt * 4.5
		if _maps_stick_accum >= 1.0:
			_maps_stick_accum -= 1.0
			game._maps_move(1)
		elif _maps_stick_accum <= -1.0:
			_maps_stick_accum += 1.0
			game._maps_move(-1)

# --- Synthetic event dispatchers (reuse 100% of existing game routing with zero duplication) ---

func _emit_chat_advance(game) -> void:
	# Advances AI Party Chat cleanly via its standard click handler when pressing Gamepad A.
	var center_screen: Vector2 = _from_game_xy(game, Vector2(200.0, 128.0))
	_emit_mouse_button(game, center_screen, true)
	_emit_mouse_button(game, center_screen, false)

func _emit_mouse_motion(game, screen_pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = screen_pos
	ev.global_position = screen_pos
	_dispatch(game, ev)

func _emit_mouse_button(game, screen_pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = screen_pos
	ev.global_position = screen_pos
	ev.pressed = pressed
	_dispatch(game, ev)

func _emit_key(game, keycode: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = keycode as Key
	ev.pressed = pressed
	ev.echo = false
	_dispatch(game, ev)

func _dispatch(game, ev: InputEvent) -> void:
	_dispatching = true
	game._unhandled_input(ev)
	_dispatching = false
