extends RefCounted

const Partition = preload("res://scripts/bonus/partition.gd")
const B01Behavior = preload("res://scripts/bonus/b01_behavior.gd")
const View = preload("res://scripts/bonus/view.gd")

# --- Configurable UX, cursor-paralysis, and menu parameters (single-variable tuning) ---
# Default beat offset (from CUE) where the dedicated fast restart animation begins (2 beats before 27.968s red line).
const RESTART_DEFAULT_BEAT: float = 38.0
# Resume countdown (seconds) after unpausing so the player can place hands back on K1/K2/mouse before OD 10 notes hit.
const PAUSE_COUNTDOWN_SEC: float = 0.75
# Brief input guard (seconds) after fight ends so a stray tap on the final note never accidentally dismisses the result screen.
const RESULT_INPUT_DELAY_SEC: float = 0.35
# Cursor paralysis decay range (Hz): starts noticeably sluggish (2.6 Hz) and freezes down to molten lead (0.18 Hz).
const CURSOR_DRAG_START_HZ: float = 2.6
const CURSOR_DRAG_END_HZ: float = 0.18
const PARALYSIS_START_BEAT: float = 8.5
const PARALYSIS_END_BEAT: float = 25.0
# Gravitational sink point pulling the player's betrayed cursor down-right toward the PLAY quadrant.
const CURSOR_SINK_POS := Vector2(316.0, 206.0)

const PAUSE_MENU_BOXES: Array[Rect2] = [
	Rect2(104.0, 94.0, 192.0, 24.0),
	Rect2(104.0, 124.0, 192.0, 24.0),
	Rect2(104.0, 154.0, 192.0, 24.0),
]
const RESULT_MENU_BOXES: Array[Rect2] = [
	Rect2(26.0, 198.0, 112.0, 24.0),
	Rect2(144.0, 198.0, 112.0, 24.0),
	Rect2(262.0, 198.0, 112.0, 24.0),
]
const ERROR_MENU_BOXES: Array[Rect2] = [
	Rect2(76.0, 198.0, 116.0, 24.0),
	Rect2(208.0, 198.0, 116.0, 24.0),
]

# Loaded dynamically from decrypted vault anim.json in RAM (zero plaintext timing spoilers).
var BEAT: float = 0.327868852459016
var CUE: float = 0.0
var SERVE: float = 0.0
var CONTACT: float = 0.0
var CLICK: float = 32.0
var HUNT: float = 8.0
var RESTART_BEAT: float = RESTART_DEFAULT_BEAT
var beat := 0.0
var anchor := Vector2(118.0, 205.0)
var resisted := -2.0

var phase := "rules"
var age := 0.0
var cursor := Vector2(114.0, 179.0)
var target := cursor
var _lag_target := cursor
var paused := false
var pause_index: int = 0
var pause_hot: int = -1
var resume_left: float = 0.0
var result_index: int = 0
var result_hot: int = -1
var rules_hot: String = ""

var data: Partition
var fight: OverdriveFight
var b01_behavior: B01Behavior
var view := View.new()
var fx := preload("res://scripts/bonus/effects.gd").new()
var quiet := false
# Debug-only bypass allowing F2 Debug to launch B01 on any profile without mutating real save unlock flags.
var debug_bypass: bool = false
var _save_ref: SaveData = null
var _sounds_ref: PongSoundBoard = null
var _engine_bound: bool = false

static func unlocked(save: SaveData) -> bool:
	return save.secret.get("sys_404_clear", false)

func _phase(id: String) -> void:
	phase = id
	age = 0.0

# True during both the full intro ("loading", "launcher", "open") and the dedicated fast restart ("restart").
# Strictly blocks ESC and leave() to preserve sequence integrity.
func is_intro_locked() -> bool:
	return phase in ["loading", "launcher", "open", "restart"]

func pause_boxes() -> Array[Rect2]:
	return PAUSE_MENU_BOXES

func result_boxes() -> Array[Rect2]:
	return ERROR_MENU_BOXES if phase == "error" else RESULT_MENU_BOXES

func has_hot_button() -> bool:
	if phase == "rules":
		return not rules_hot.is_empty()
	if phase == "play" and paused and resume_left <= 0.0:
		return pause_hot >= 0
	if phase in ["result", "error"] and age >= RESULT_INPUT_DELAY_SEC:
		return result_hot >= 0
	return false

# Binds the RAM-decrypted Bonus 01 chart directly onto the real MapperCheat + OverdriveFight Full-Pong engine.
func _bind_full_pong(save: SaveData, sounds: PongSoundBoard = null) -> void:
	b01_behavior = B01Behavior.new()
	b01_behavior.configure_from_partition(data)
	var rows := data.raw_rows.slice(0, -1)
	MapperCheat._data = {"MOVE_RX": rows, "MOVE": {"n": rows.map(func(row): return row[0])}}
	MapperCheat.behavior = b01_behavior
	MapperCheat.B = 60.0 / maxf(60.0, data.bpm)
	MapperCheat.G = 0.0
	MapperCheat.LAG = 0.0
	MapperCheat.FROM = data.loop_start
	MapperCheat.LEN = data.end_sec - data.loop_start
	MapperCheat.CUE = CUE
	MapperCheat.KIAIS = data.kiai_ranges
	MapperCheat.KIAI = float(data.kiai_ranges[0][0]) if not data.kiai_ranges.is_empty() else 30.590
	MapperCheat.KIAI_END = float(data.kiai_ranges[-1][1]) if not data.kiai_ranges.is_empty() else data.end_sec
	MapperCheat.PACE = 1.0
	MapperCheat.SLOW = 364.0 / (3.0 * MapperCheat.B)
	MapperCheat.AR = data.ar
	MapperCheat.CS = data.cs
	MapperCheat.OD = data.od
	MapperCheat.BIG = (54.4 - 4.48 * MapperCheat.CS) * MapperCheat.OSU
	MapperCheat.AIR.assign([0.32, 0.25])
	MapperCheat.TELL = 0.0
	MapperCheat.OUT = data.end_sec
	_engine_bound = true
	var snd: PongSoundBoard = sounds if sounds != null else _sounds_ref
	if snd != null and data != null:
		snd.custom_samples = data.samples
	fight = OverdriveFight.new(7192041, true)
	fight.setup_b01(save)
	if fight.cheats.has("mapper"):
		fight.cheats["mapper"].osu["by"] = data.creator
	var strike_sec: float = CUE + (CLICK + View.Pursuit.SERVE_STRIKE_BEAT) * BEAT
	b01_behavior.prepare_animated_serve(fight, SERVE, strike_sec, CONTACT)

func _unbind_full_pong(game) -> void:
	if game != null and game.sounds != null:
		game.sounds.custom_samples = {}
	if _engine_bound:
		_engine_bound = false
		MapperCheat.use_map(MapPack.info())
		MapperCheat._data = {}
	if game != null and game.has_method("_map_picture"):
		game._map_picture()

# Why: forces immediate teardown when F2 Debug switches away from B01 (even during intro-locked phases)
# so no audio stream, hidden cursor, or MapperCheat binding ever leaks into another mode.
func debug_force_leave(game) -> void:
	paused = false
	resume_left = 0.0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	fx.stop(game.sounds)
	if game.music_bank != null:
		game.music_bank.set_paused(false)
		game.music_bank.stop_song()
	_unbind_full_pong(game)
	game.bonus = null

# Why: debug-only fast entry skipping the rules & pact directly into the 2.3s vortex -> playable serve -> Circle #1.
func debug_start_direct(game) -> bool:
	debug_bypass = true
	_save_ref = game.save
	_sounds_ref = game.sounds
	quiet = game.light_mode or game.save.fx_shake == 0
	if data == null:
		data = Partition.new()
		if not data.read():
			result_index = 0
			_phase("error")
			return false
		_apply_anim_spec(data.anim)
		game.sounds.custom_samples = data.samples
		for st in data.samples.values():
			game.sounds.hs_volume_db(st)
		view.pact.prepare(data, game.renderer.player_name, quiet, game.maps)
	phase = "play"
	restart(game)
	return true

func leave(game, open_extra: bool = true) -> void:
	if is_intro_locked():
		return
	paused = false
	resume_left = 0.0
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if phase != "rules":
		fx.stop(game.sounds)
		game.music_bank.set_paused(false)
		game.music_bank.play_song("chainsaw", 0.0, true)
	_unbind_full_pong(game)
	game.bonus = null
	game.state = "start"
	game.renderer.menu_extra_modal = open_extra
	game.renderer.menu_hot = ""

func accept(game) -> void:
	if phase != "rules" or (not unlocked(game.save) and not debug_bypass):
		return
	_save_ref = game.save
	cursor = target if game.renderer.extra_rules_boxes()["extra-accept"].has_point(target) else anchor
	anchor = cursor
	_lag_target = cursor
	rules_hot = ""
	quiet = game.light_mode or game.save.fx_shake == 0
	_phase("loading")

# Why: fires tap hitsounds immediately inside _unhandled_input with zero 1-frame take_events() queue latency.
func _flush_instant_sfx(game) -> void:
	if fight == null or game == null or game.sounds == null:
		return
	game.sounds.place = "mapper"
	for ev in fight.events:
		if str(ev.get("kind", "")) == "sfx" and not bool(ev.get("played", false)):
			ev["played"] = true
			game.sounds.event(ev)

func _sync_live_input_clock(game) -> void:
	if fight != null and game != null and game.music_bank != null and game.music_bank.clock != null:
		var now_h: float = game.music_bank.clock.heard_time_now()
		fight.song_heard_time = maxf(fight.song_heard_time, now_h) if (now_h - fight.song_heard_time > -0.08) else now_h
# Why: launches the dedicated ~2.35s fast restart animation from RESTART_BEAT (27.31s),
# skipping the long psychological-horror buildup straight into a crisp glitch-reset -> vortex -> playable serve -> Circle #1.
func restart(game) -> void:
	if data == null or is_intro_locked():
		return
	_save_ref = game.save
	_sounds_ref = game.sounds
	quiet = game.light_mode or game.save.fx_shake == 0
	paused = false
	resume_left = 0.0
	pause_hot = -1
	result_hot = -1
	fx.stop(game.sounds)
	if game.renderer != null:
		game.renderer.clear_juice()
		game.renderer.reset_interpolation()
	_bind_full_pong(game.save, game.sounds)
	fight.mouse(target.y, target.x)
	b01_behavior.sync_handoff_target(fight)
	beat = RESTART_BEAT
	fx.seek_to_beat(RESTART_BEAT)
	fx.sound(game.sounds, "zap", 0.92, -2)
	fx.sound(game.sounds, "move", 0.58, -2)
	game.music_bank.set_paused(false)
	game.music_bank.play_song(Partition.ALIAS, CUE + RESTART_BEAT * BEAT, true, data.song_gain_db, data.song)
	_phase("restart")

func pause(game) -> void:
	if phase != "play":
		return
	if not paused:
		paused = true
		resume_left = 0.0
		pause_index = 0
		pause_hot = -1
		fx.stop(game.sounds)
		if fight != null and fight.cheats.has("mapper"):
			fight.cheats["mapper"].release_slider(fight, KEY_NONE)
		game.music_bank.set_paused(true)
		fx.sound(game.sounds, "move", 0.85, -3)
	else:
		_begin_resume(game)

func _begin_resume(game, immediate: bool = false) -> void:
	if not paused:
		return
	if immediate or resume_left > 0.0:
		resume_left = 0.0
		paused = false
		game.music_bank.set_paused(false)
		fx.sound(game.sounds, "move", 1.05, -3)
	else:
		resume_left = PAUSE_COUNTDOWN_SEC
		fx.sound(game.sounds, "move", 1.0, -3)

func _trigger_pause_action(game, idx: int) -> void:
	match idx:
		0:
			_begin_resume(game)
		1:
			restart(game)
		2:
			leave(game, true)

func _trigger_result_action(game, idx: int) -> void:
	if phase == "error":
		leave(game, idx == 0)
		return
	match idx:
		0:
			restart(game)
		1:
			leave(game, true)
		2:
			leave(game, false)

func _update_hover(game) -> void:
	if phase == "rules":
		var rboxes: Dictionary = game.renderer.extra_rules_boxes()
		var next_hot: String = ""
		if (rboxes["extra-accept"] as Rect2).has_point(target):
			next_hot = "accept"
		elif (rboxes["extra-refuse"] as Rect2).has_point(target):
			next_hot = "refuse"
		if next_hot != rules_hot:
			rules_hot = next_hot
			if not rules_hot.is_empty():
				fx.sound(game.sounds, "move", 0.95, -4)
	elif phase == "play" and paused and resume_left <= 0.0:
		var pboxes: Array[Rect2] = pause_boxes()
		var hit_i: int = -1
		for i in range(pboxes.size()):
			if pboxes[i].has_point(target):
				hit_i = i
				break
		if hit_i != pause_hot:
			pause_hot = hit_i
			if hit_i >= 0 and pause_index != hit_i:
				pause_index = hit_i
				fx.sound(game.sounds, "move", 0.95, -3)
	elif phase in ["result", "error"] and age >= RESULT_INPUT_DELAY_SEC:
		var res_boxes: Array[Rect2] = result_boxes()
		var hit_r: int = -1
		for i in range(res_boxes.size()):
			if res_boxes[i].has_point(target):
				hit_r = i
				break
		if hit_r != result_hot:
			result_hot = hit_r
			if hit_r >= 0 and result_index != hit_r:
				result_index = hit_r
				fx.sound(game.sounds, "move", 0.95, -3)

func _is_tap_key(save: SaveData, code: Key) -> bool:
	return code in [save.osu_key_1, save.osu_key_2, save.osu_key_pong, KEY_SPACE, KEY_ENTER]

func input(game, event: InputEvent) -> void:
	if event is InputEventMouse:
		target = game.eclat.to_game(event.position) - Vector2(ArcadeGfx.SIDE, 0.0)
		_update_hover(game)
		if fight != null and phase in ["open", "restart", "play"] and not paused:
			fight.mouse(target.y, target.x)
			if phase in ["open", "restart"] and b01_behavior != null:
				b01_behavior.sync_handoff_target(fight)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if phase == "rules":
					var boxes: Dictionary = game.renderer.extra_rules_boxes()
					if (boxes["extra-accept"] as Rect2).has_point(target):
						accept(game)
					elif (boxes["extra-refuse"] as Rect2).has_point(target):
						leave(game, true)
				elif phase == "launcher" and beat - resisted > 0.42:
					resisted = beat
					# Cold dead-switch click confirming mouse clicks no longer obey the player.
					fx.sound(game.sounds, "move", 0.42, -5)
				elif phase == "play" and paused:
					if resume_left > 0.0:
						_begin_resume(game, true)
					else:
						var pboxes: Array[Rect2] = pause_boxes()
						for i in range(pboxes.size()):
							if pboxes[i].has_point(target):
								pause_index = i
								_trigger_pause_action(game, i)
								break
				elif phase == "play" and not paused and fight != null and game.save.click_smash:
					_sync_live_input_clock(game)
					if fight.cheats.has("mapper"):
						fight.cheats["mapper"].press_pong_key(MOUSE_BUTTON_LEFT)
					fight.swing()
					_flush_instant_sfx(game)
				elif phase in ["result", "error"] and age >= RESULT_INPUT_DELAY_SEC:
					var res_boxes: Array[Rect2] = result_boxes()
					for i in range(res_boxes.size()):
						if res_boxes[i].has_point(target):
							result_index = i
							_trigger_result_action(game, i)
							break
			elif phase == "play" and not paused and fight != null and fight.cheats.has("mapper"):
				_sync_live_input_clock(game)
				fight.cheats["mapper"].release_slider(fight, MOUSE_BUTTON_LEFT)
		return

	if not event is InputEventKey or event.echo:
		return
	var code: Key = event.keycode
	if code == KEY_ESCAPE and event.pressed:
		if is_intro_locked():
			return
		if phase == "play":
			if not paused:
				pause(game)
			elif resume_left > 0.0:
				resume_left = 0.0
			else:
				_begin_resume(game)
		else:
			leave(game, true)
		return

	if phase == "rules" and event.pressed and code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		accept(game)
		return

	if phase in ["result", "error"] and event.pressed and age >= RESULT_INPUT_DELAY_SEC:
		var count_r: int = result_boxes().size()
		if code in [KEY_LEFT, KEY_UP, KEY_A, KEY_Q, KEY_W, KEY_Z]:
			result_index = posmod(result_index - 1, count_r)
			fx.sound(game.sounds, "move", 0.95, -3)
		elif code in [KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S]:
			result_index = posmod(result_index + 1, count_r)
			fx.sound(game.sounds, "move", 0.95, -3)
		elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_trigger_result_action(game, result_index)
		return

	if phase != "play":
		if code == KEY_M and event.pressed:
			game._toggle_sound()
			if game.music_bank.muted:
				fx.stop(game.sounds)
		return

	if paused:
		if not event.pressed and fight != null and fight.cheats.has("mapper"):
			fight.cheats["mapper"].release_slider(fight, code)
		if not event.pressed:
			return
		if resume_left > 0.0:
			if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				_begin_resume(game, true)
			return
		var count_p: int = pause_boxes().size()
		if code in [KEY_UP, KEY_W, KEY_Z]:
			pause_index = posmod(pause_index - 1, count_p)
			fx.sound(game.sounds, "move", 0.95, -3)
		elif code in [KEY_DOWN, KEY_S]:
			pause_index = posmod(pause_index + 1, count_p)
			fx.sound(game.sounds, "move", 0.95, -3)
		elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_trigger_pause_action(game, pause_index)
		elif code == KEY_M:
			game._toggle_sound()
			if game.music_bank.muted:
				fx.stop(game.sounds)
		return

	if _is_tap_key(game.save, code):
		if event.pressed:
			_sync_live_input_clock(game)
			if fight.cheats.has("mapper"):
				fight.cheats["mapper"].press_pong_key(code)
			fight.swing()
			_flush_instant_sfx(game)
		elif fight != null and fight.cheats.has("mapper"):
			_sync_live_input_clock(game)
			fight.cheats["mapper"].release_slider(fight, code)
	elif event.pressed and code == KEY_M:
		game._toggle_sound()
		if game.music_bank.muted:
			fx.stop(game.sounds)

func _apply_anim_spec(anim: Dictionary) -> void:
	var bpm_v: float = maxf(60.0, float(anim.get("bpm", 183.0)))
	BEAT = 60.0 / bpm_v
	var red_anchor: float = float(anim.get("red_anchor_sec", 27.968))
	CUE = red_anchor - float(anim.get("cue_beats_before", 40.0)) * BEAT
	# Anchor first paddle contact exactly AR 10 preempt (0.450s) before Circle #1 so the map begins immediately on first contact.
	var first_note_t: float = float(data.notes[0]["T"]) if (data != null and not data.notes.is_empty()) else (red_anchor + 2.622)
	CONTACT = first_note_t - 0.450
	HUNT = float(anim.get("hunt_beat", 8.0))
	CLICK = float(anim.get("click_beat", 32.0))
	RESTART_BEAT = float(anim.get("restart_start_beat", RESTART_DEFAULT_BEAT))
	View.Pursuit.configure(anim)
	SERVE = CUE + (CLICK + View.Pursuit.SERVE_HANDOFF_BEAT) * BEAT
	fx.configure(anim)

# One heard timeline from acceptance (or fast restart) through live Beat 47.0 first-paddle-hit handoff.
func sync_intro(heard: float, sounds: PongSoundBoard = null) -> void:
	var previous := beat
	beat = maxf(beat, (heard - CUE) / BEAT)
	if phase != "restart":
		if beat < HUNT:
			# During the initial blackout ("loading"), freeze the player's cursor cold on their click point.
			cursor = anchor
			_lag_target = anchor
			return
		if phase == "loading":
			_phase("launcher")
		if beat < CLICK:
			var dt: float = maxf(0.0, (beat - previous) * BEAT)
			var paralysis: float = smoothstep(PARALYSIS_START_BEAT, PARALYSIS_END_BEAT, beat)
			var drag_hz: float = lerpf(CURSOR_DRAG_START_HZ, CURSOR_DRAG_END_HZ, paralysis)
			_lag_target = _lag_target.lerp(target, 1.0 - exp(-dt * drag_hz))
			var sink_pin: Vector2 = anchor.lerp(CURSOR_SINK_POS, pow(paralysis, 1.25))
			var raw_offset: Vector2 = _lag_target - sink_pin
			var max_reach: float = lerpf(82.0, 2.5, pow(paralysis, 0.85))
			var to_play: Vector2 = (MapSelect.PLAY.get_center() - sink_pin).normalized()
			var toward: float = raw_offset.dot(to_play)
			var lateral: Vector2 = raw_offset - to_play * toward
			# Betrayed motion: pulling away from PLAY is heavily crushed while drift toward PLAY slips through.
			var axial_scale: float = lerpf(0.55, 0.03, paralysis) if toward < 0.0 else lerpf(0.75, 0.16, paralysis)
			var betrayed: Vector2 = (to_play * (toward * axial_scale) + lateral * lerpf(0.62, 0.05, paralysis)).limit_length(max_reach)
			cursor = cursor.lerp(sink_pin + betrayed, 1.0 - exp(-dt * lerpf(3.0, 5.5, paralysis)))
			return
		if fight == null:
			_bind_full_pong(_save_ref, sounds)
			_phase("open")
	elif fight == null:
		_bind_full_pong(_save_ref, sounds)

	fight.song_heard_time = heard
	fight.song_time = heard
	fight.mouse(target.y, target.x)
	if b01_behavior != null:
		b01_behavior.sync_handoff_target(fight)
	if heard >= SERVE:
		if not fight.balls.is_empty():
			var b0: PongBall = fight.balls[0]
			var srv_screen := Vector2(PongArenaRenderer.wide_x(b0.x), b0.y)
			b0.trail = View.Pursuit.handoff_trail(srv_screen, View.Pursuit.HANDOFF_TRAIL_COUNT, BEAT)
		if sounds != null:
			fx.sound(sounds, "whoosh", 1.12, -2)
		_phase("play")

func step(game, dt: float) -> void:
	_save_ref = game.save
	_sounds_ref = game.sounds
	var want_pointer: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if ((is_intro_locked() or phase == "play") and not paused) else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want_pointer:
		Input.mouse_mode = want_pointer
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if has_hot_button() else Input.CURSOR_ARROW)
	if paused:
		if resume_left > 0.0:
			var prev_bucket: int = ceili(resume_left / 0.25)
			resume_left = maxf(0.0, resume_left - dt)
			var next_bucket: int = ceili(resume_left / 0.25)
			if next_bucket > 0 and next_bucket != prev_bucket:
				fx.sound(game.sounds, "move", 1.0 + float(3 - next_bucket) * 0.08, -3)
			if resume_left <= 0.0:
				paused = false
				game.music_bank.set_paused(false)
		return
	age += dt
	var bank: MusicBank = game.music_bank
	if phase in ["rules", "result", "error"]:
		return
	if data == null:
		data = Partition.new()
		if not data.read():
			result_index = 0
			_phase("error")
			return
		_apply_anim_spec(data.anim)
		game.sounds.custom_samples = data.samples
		for st in data.samples.values():
			game.sounds.hs_volume_db(st)
		view.pact.prepare(data, game.renderer.player_name, quiet, game.maps)
		bank.play_song(Partition.ALIAS, CUE, true, data.song_gain_db, data.song)
	bank.sample_time()
	var heard := bank.clock.heard_time()
	if phase != "play":
		if not bank.player.playing:
			result_index = 0
			_phase("error")
			return
		sync_intro(heard, game.sounds)
		fx.intro(game.sounds, beat)
		if phase != "play":
			return
		# Clear any stale sub-step accumulation right at live handoff so frame 0 of play has zero physics jump.
		game.fixed.accumulator = 0.0
	fight.song_time = heard
	fight.song_clock_live = bank.player.playing and not bank.player.stream_paused
	fight.song_lag = bank.clock.avg_latency if bank.clock != null else 0.0
	var prev_r_fight: OverdriveFight = game.renderer.fight
	game.renderer.fight = fight
	var g_dt: float = game.renderer.game_delta(minf(dt, 0.05))
	game.fixed.advance(g_dt, fight, game.renderer.snapshot_before_step, heard)
	fight.song_time = fight.song_heard_time
	game.renderer.interp_alpha = game.fixed.alpha()
	for ev in fight.take_events():
		game.renderer.event(ev)
		if not bool(ev.get("played", false)):
			game.sounds.place = "mapper"
			game.sounds.event(ev)
	for noise in game.renderer.run_blasts():
		game.sounds.play(noise)
	game.renderer.fight = prev_r_fight
	if fight.over or not bank.player.playing:
		bank.stop_song()
		fight.over = true
		var won_fight: bool = fight.score[0] >= fight.limit(0)
		fx.sound(game.sounds, "win" if won_fight else "dead", 1.0, -3)
		result_index = 1 if won_fight else 0
		result_hot = -1
		_phase("result")
