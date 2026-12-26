extends Node2D

var state: String = "start"
var locale := PongLocale.new()
var save := SaveData.new()
var trophies := Trophies.new()
var shop := ShopOverlay.new()
var settings := SettingsMenu.new()
var _shop_was: bool = false
var chat: ChatScene = null
var light_mode: bool = false
var max_light: bool = false # 2D ray tracing
var fight: OverdriveFight
var renderer: PongArenaRenderer
var eclat: EclatPipeline
var music_bank: MusicBank
var clock: SongClock
var fixed := FixedSteps.new()
var sounds: PongSoundBoard
var rng_seed_gen := RandomNumberGenerator.new()

var forced_variant: int = -1
var forced_revival: int = -1
var forced_seed: int = -1
var paused: bool = false
var pause_at: int = 0
var pause_count: float = 0.0
var pause_sure: String = ""

# Two apps for the player (owner): the normal one has no debug at all, the debug one is started with "-- --debug-menu".
var debug_mode: bool = OS.has_feature("editor")
var view_k: float = 0.985

var updater: GameUpdater = null

func _ready() -> void:
	rng_seed_gen.randomize()
	var custom_save: String = ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--variant="):
			forced_variant = int(argument.trim_prefix("--variant="))
		elif argument.begins_with("--revive="):
			forced_revival = int(argument.trim_prefix("--revive="))
		elif argument.begins_with("--seed="):
			forced_seed = int(argument.trim_prefix("--seed="))
		elif argument.begins_with("--save="):
			custom_save = argument.trim_prefix("--save=")
		elif argument == "--debug-menu":
			debug_mode = true
			DisplayServer.window_set_title("Pong AI Overdrive - DEBUG")
	shop.debug_on = debug_mode
	if not custom_save.is_empty():
		save = SaveData.new(custom_save)
	save.load_save()
	light_mode = save.light_mode
	max_light = save.max_light
	locale.english = save.english

	_fast_screen()
	eclat = EclatPipeline.new()
	add_child(eclat)
	renderer = PongArenaRenderer.new()
	renderer.game = self
	renderer.attach_canvas(eclat.canvas, eclat.hud_canvas)
	add_child(renderer)
	sounds = PongSoundBoard.new()
	add_child(sounds)
	music_bank = MusicBank.new()
	add_child(music_bank)
	sounds.bank = music_bank
	music_bank.muted = save.sound_off
	music_bank.master_vol = save.sound_vol
	music_bank.set_offset_ms(float(save.audio_offset_ms))
	updater = GameUpdater.new()
	add_child(updater)
	_sync_menu_ui()
	if save.fullscreen:
		_set_fullscreen(true)
	music_bank.play_song("chainsaw")
	if not save.name_known:
		ask_name()

# edition.js Pseudo: asked by itself at the first start, then with N or in the settings.
func ask_name() -> void:
	renderer.menu_name_first = not save.name_known
	renderer.menu_name_draft = save.player_name if save.name_known else ""
	renderer.menu_name_modal = true

func _accept_name() -> void:
	var clean: String = renderer.menu_name_draft.strip_edges()
	save.player_name = clean if not clean.is_empty() else "USER"
	save.name_known = true
	save.write_save()
	renderer.menu_name_modal = false
	_sync_menu_ui()
	sounds.play("start")

func _name_key(event: InputEventKey) -> void:
	if event.keycode == KEY_ESCAPE:
		if not renderer.menu_name_first:
			renderer.menu_name_modal = false
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if not event.echo:
			_accept_name()
	elif event.keycode == KEY_BACKSPACE:
		renderer.menu_name_draft = renderer.menu_name_draft.left(-1)
	elif event.unicode >= 32:
		for ch in ArcadeGfx.plain(char(event.unicode)):
			if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -" and renderer.menu_name_draft.length() < 14:
				renderer.menu_name_draft += ch

func _next_seed(seed_override: int = -1) -> int:
	if seed_override >= 0:
		return seed_override
	if forced_seed >= 0:
		return forced_seed
	return int(rng_seed_gen.randi() & 0x7fffffff)

func _sync_menu_ui() -> void:
	renderer.menu_level = save.pong_level
	renderer.menu_top_level = save.top_level()
	renderer.menu_coins = save.coins
	renderer.menu_wins = trophies.done_count(save)
	renderer.menu_total_wins = trophies.total_count()
	renderer.menu_seen_overdrive = bool(save.secret["seen"]) or bool(save.secret["ready"])
	renderer.menu_won_overdrive = bool(save.secret["won"])
	renderer.menu_pro_won = bool(save.secret["pro"])
	renderer.player_name = save.player_name

# Backward-compatible entry point (starts single rank-3 ChatGPT fight for Mission 1 tests).
func start_fight(seed_override: int = -1) -> void:
	fight = OverdriveFight.new(_next_seed(seed_override), true)
	fight.save_data = save
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.forced_variant = forced_variant
	fight.forced_revival = forced_revival
	_begin_match(fight.song_name, 0.0)

func start_normal_pong(level_idx: int = -1, seed_override: int = -1, opponent_id: String = "") -> void:
	var lv: int = level_idx if level_idx >= 0 else save.pong_level
	fight = OverdriveFight.new(_next_seed(seed_override), false)
	fight.save_data = save
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.setup_normal(lv, opponent_id)
	save.stats["play"] = int(save.stats.get("play", 0)) + 1
	save.write_save()
	_begin_match("pong", 0.0)

func start_overdrive_run(is_pro: bool = false, beta_boss_id: String = "", seed_override: int = -1) -> void:
	fight = OverdriveFight.new(_next_seed(seed_override), true)
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.forced_variant = forced_variant
	fight.forced_revival = forced_revival
	fight.setup_run(save, is_pro, beta_boss_id)
	if beta_boss_id.is_empty():
		trophies.fact["red"] = true
	save.secret["seen"] = true
	save.write_save()
	_begin_match(fight.song_name, fight.song_from)

# From the menu the chat page opens already finished (owner).
# It plays line by line EVERY time level 5 is beaten, the first time and all the next ones.
func open_overdrive() -> void:
	start_chat(false)
	chat.skip_to_button()

func start_chat(end_chat: bool = false) -> void:
	var first: bool = not bool(save.secret["seen"])
	var pro: bool = fight != null and fight.pro
	paused = false
	renderer.pause_open = false
	fight = null
	renderer.fight = null
	if not end_chat:
		save.secret["seen"] = true
		save.fresh_overdrive = false
		save.write_save()
	renderer.main_gfx.locale = locale
	chat = ChatScene.new(end_chat, renderer.main_gfx, save.player_name, save.crew().size(), save, first, pro)
	state = "chat"
	music_bank.preload_song("roar") # ready for the click
	music_bank.play_song("snake", 0.0, true)

func debug_launch_boss(boss_id: String) -> void:
	if not shop.dbg_over:
		start_normal_pong(save.pong_level, -1, boss_id)
		return
	fight = OverdriveFight.new(_next_seed(), true)
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.trial = true
	fight.setup_run(save, shop.dbg_pro, "")
	var idx: int = fight.order_ids.find(boss_id)
	if idx >= 0:
		fight.order_ids.remove_at(idx)
	var place: int = clampi(shop.dbg_place - 1, 0, fight.order_ids.size())
	fight.order_ids.insert(place, boss_id)
	fight.from_round = -1
	fight.beaten = place
	fight.enter_round(place)
	if shop.dbg_fast:
		fight.dropped = true
		fight.rest = 0.6
	if shop.dbg_rage:
		fight.score[0] = int(ceilf(float(fight.limit(0)) * 0.6))
		fight.life[1] = 0.4
	_debug_choices()
	_begin_match(fight.song_name, fight.song_from)

# What the debug menu forces, on the fight that is running. Called at launch and at each click: a choice works at once, and RND frees the boss.
func _debug_choices() -> void:
	if fight == null or not fight.trial:
		return
	if fight.cheats.has(fight.ai_id):
		fight.cheats[fight.ai_id].forced_attack = shop.dbg_attack if shop.dbg_attack in fight.cheats[fight.ai_id].attacks() else ""
	if fight.cheats.has("gemma"):
		fight.cheats["gemma"].force_drop = shop.dbg_gemma_force
	if shop.dbg_trio_force >= 0:
		fight.forced_variant = shop.dbg_trio_force
	if fight.cheats.has("ernie"):
		fight.cheats["ernie"].force_scene = shop.dbg_ernie_force
		fight.cheats["ernie"].force_side = shop.dbg_ernie_side

func debug_match_action(act: String) -> void:
	if fight == null:
		return
	match act:
		"phase":
			fight.score[0] = maxi(fight.score[0], int(ceilf(float(fight.limit(0)) * 0.6)))
		"cheat":
			fight.dropped = true
			fight.active_cheats.clear()
			fight.soon = 0.3
			fight.soon_ids = [fight.ai_id]
		"win", "lose":
			var w: bool = act == "win"
			fight.falling = false
			fight.pause_left = 0.0
			fight.revived = true
			fight.intro = 0.0
			fight.score = [fight.limit(0), 0] if w else [0, fight.limit(1)]
			if not w:
				fight.hearts = 1
			fight.balls.clear()
			fight.over = true

func debug_open_screen(name: String) -> void:
	match name:
		"chat_plot": start_chat(false)
		"chat_after": start_chat(true)
		"menu": return_to_menu()

func _begin_match(song_key: String, from_sec: float) -> void:
	paused = false
	pause_count = 0.0
	renderer.pause_open = false
	renderer.fight = fight
	renderer.clear_juice()
	renderer.reset_interpolation()
	fixed = FixedSteps.new()
	state = "fight"
	music_bank.set_offset_ms(float(save.audio_offset_ms))
	if fight.building:
		music_bank.play_opening(song_key, from_sec)
	else:
		music_bank.play_song(song_key, from_sec, true)
	clock = music_bank.clock
	if fight.building:
		renderer.crash_tex = _screen_copy() # after the music: the growl must not wait for it
	else:
		sounds.play("start")

# What the player was looking at: the crash breaks this very picture.
func _screen_copy() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var shot: Image = eclat.scene_vp.get_texture().get_image()
	return ImageTexture.create_from_image(shot) if shot != null and not shot.is_empty() else null

func _pay_fight_coins() -> void:
	if fight == null or fight.paid_awarded:
		return
	fight.paid_awarded = true
	var earned: int = ShopOverlay.gain_for_fight(fight)
	if earned > 0:
		save.coins += earned
		save.write_save()
		sounds.play("toast")

func return_to_menu() -> void:
	if fight != null and not fight.over and not fight.auto and fight.score[0] < fight.score[1]:
		trophies.fact["quit"] = true
	_pay_fight_coins()
	paused = false
	pause_count = 0.0
	renderer.pause_open = false
	state = "start"
	chat = null
	fight = null
	renderer.fight = null
	renderer.clear_juice()
	_sync_menu_ui()
	music_bank.play_song("chainsaw")

func _build_pause_items() -> Array[Dictionary]:
	if state == "start":
		return [{"label": "RESTER", "action": "resume"}, {"label": "REGLAGES", "action": "settings"}, {"label": "QUITTER LE JEU", "action": "quit"}]
	var is_run: bool = fight != null and fight.boss
	var items: Array[Dictionary] = [{"label": "REPRENDRE", "action": "resume"}]
	var again_lbl: String = "SUR ? TOUT SERA PERDU" if pause_sure == "again" else ("RECOMMENCER LA COURSE A ZERO" if is_run else "RECOMMENCER")
	items.append({"label": again_lbl, "action": "again"})
	items.append({"label": "REGLAGES", "action": "settings"})
	var menu_lbl: String = ("SUR ? REPRISE AU BOSS %d" % (save.course_at + 1) if save.course_at > 0 else "SUR ? TOUT SERA PERDU") if pause_sure == "menu" else ("ABANDONNER LA COURSE" if is_run else "MENU")
	items.append({"label": menu_lbl, "action": "menu"})
	return items

func _sync_pause_ui() -> void:
	renderer.pause_open = paused
	renderer.pause_at = pause_at
	renderer.pause_count = pause_count
	var labels: Array[String] = []
	for item in _build_pause_items():
		labels.append(str(item["label"]))
	renderer.pause_items = labels

func _open_pause() -> void:
	if paused or not (state == "start" or (state == "fight" and fight != null and not fight.over)):
		return
	paused = true
	trophies.fact["pause"] = int(trophies.fact["pause"]) + 1
	pause_at = 0
	pause_count = 0.0
	pause_sure = ""
	if state == "fight":
		music_bank.set_paused(true)
	_sync_pause_ui()

func _close_pause() -> void:
	if not paused:
		return
	if state == "start":
		paused = false
	else:
		pause_count = 0.0 if pause_count > 0.0 else 0.9
	_sync_pause_ui()

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

# Intentional (owner): the paddle must stick to the hand. With vsync, finished pictures wait in line before the screen and the
# paddle trails twice as far behind the mouse. On Wayland the desktop already prevents tearing, so the game skips that line.
# A whole number of pictures per refresh keeps the ball smooth. Elsewhere (X11 alone, Windows) vsync stays.
func _fast_screen() -> void:
	if DisplayServer.get_name() != "X11" or (OS.get_environment("WAYLAND_DISPLAY").is_empty() and OS.get_environment("XDG_SESSION_TYPE") != "wayland"):
		return
	var hz: float = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
	if hz < 30.0:
		hz = 60.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = roundi(hz * maxf(2.0, ceilf(240.0 / hz)))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready(): # maybe on the other screen now
		_fast_screen()

func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	save.fullscreen = on
	save.write_save()
	if on:
		trophies.unlock(save, "full", sounds)

func _toggle_language() -> void:
	locale.english = not locale.english
	save.english = locale.english
	save.write_save()

func _toggle_light() -> void:
	light_mode = not light_mode
	save.light_mode = light_mode
	if light_mode:
		max_light = false
		save.max_light = false
	save.write_save()

func _toggle_rays() -> void:
	max_light = not max_light
	save.max_light = max_light
	if max_light:
		light_mode = false
		save.light_mode = false
	save.write_save()

func _toggle_sound() -> void:
	save.sound_off = not save.sound_off
	save.write_save()
	music_bank.muted = save.sound_off

func _close_settings() -> void:
	settings.hide()
	_sync_menu_ui()
	sounds.play("move")

func _settings_action(id: String, dir: int = 0) -> void:
	match id:
		"sound": _toggle_sound()
		"volume": _adjust_volume(dir if dir != 0 else 1)
		"offset": _adjust_offset(5 * (dir if dir != 0 else 1))
		"full": _set_fullscreen(not is_fullscreen())
		"arena":
			save.arena_size = clampi(save.arena_size + 5 * (dir if dir != 0 else 1), 45, 100)
			save.write_save()
		"light": _toggle_light()
		"rays": _toggle_rays()
		"lang": _toggle_language()
		"name":
			settings.hide()
			ask_name()
		"credits": renderer.menu_info_modal = true
		"back":
			_close_settings()
			return
	sounds.play("move")

func _settings_mouse(gx: float, gy: float, click: bool) -> void:
	var list: Array[Dictionary] = settings.items(save, is_fullscreen())
	var i: int = settings.row_at(gx, gy, list.size())
	if i < 0:
		return
	settings.at = i
	if click:
		_settings_action(str(list[i]["id"]), -1 if gx < SettingsMenu.VALUE_X else 1)

func _settings_key(key: int) -> void:
	var list: Array[Dictionary] = settings.items(save, is_fullscreen())
	if key == KEY_ESCAPE or key == KEY_R:
		_close_settings()
	elif key in [KEY_UP, KEY_W, KEY_Z]:
		settings.at = posmod(settings.at - 1, list.size())
	elif key in [KEY_DOWN, KEY_S]:
		settings.at = posmod(settings.at + 1, list.size())
	elif key in [KEY_LEFT, KEY_A, KEY_Q] and list[settings.at].has("adjust"):
		_settings_action(str(list[settings.at]["id"]), -1)
	elif key in [KEY_RIGHT, KEY_D] and list[settings.at].has("adjust"):
		_settings_action(str(list[settings.at]["id"]), 1)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_settings_action(str(list[settings.at]["id"]))

# The song follows the screen: Funky Brostep in the shop, silence over a frozen fight, muffled after a death.
func _sync_music() -> void:
	if shop.open != _shop_was:
		_shop_was = shop.open
		if state == "fight":
			music_bank.set_paused(shop.open or paused)
		elif state == "start":
			if shop.open:
				music_bank.mix_song("funky", MusicBank.SHOP_DB)
			else:
				music_bank.mix_song("chainsaw")
	var normal: bool = state == "fight" and fight != null and not fight.boss
	music_bank.rate_target = minf(1.14, 1.0 + float(fight.rally) * 0.007) if normal else 1.0
	music_bank.muffled = fight != null and (fight.falling or (state == "end" and not fight.boss))

func _set_hot(zone: String) -> void:
	if zone == renderer.menu_hot:
		return
	renderer.menu_hot = zone
	if not zone.is_empty():
		sounds.play("move")

func _adjust_volume(delta_dir: int) -> void:
	save.sound_off = false
	save.sound_vol = clampf(roundf((save.sound_vol + float(delta_dir) * 0.1) * 10.0) / 10.0, 0.0, 1.0)
	save.write_save()
	music_bank.muted = false
	music_bank.master_vol = save.sound_vol
	renderer.volume_note_t = 1.4
	renderer.volume_note_text = "VOLUME %d %%" % roundi(save.sound_vol * 100.0)

func _adjust_offset(delta_ms: int) -> void:
	save.audio_offset_ms = clampi(save.audio_offset_ms + delta_ms, -200, 200)
	save.write_save()
	music_bank.set_offset_ms(float(save.audio_offset_ms))
	var sgn: String = "+" if save.audio_offset_ms > 0 else ""
	renderer.volume_note_t = 1.4
	renderer.volume_note_text = "DECALAGE SON %s%d MS" % [sgn, save.audio_offset_ms]

func _trigger_pause_item(idx: int) -> void:
	var items: Array[Dictionary] = _build_pause_items()
	if idx < 0 or idx >= items.size():
		return
	var act: String = str(items[idx]["action"])
	var is_run: bool = fight != null and fight.boss
	match act:
		"resume":
			_close_pause()
		"again":
			if is_run and pause_sure != "again":
				pause_sure = "again"
			else:
				if is_run:
					if fight.trial: # the same boss again, and the real run stays as it is
						debug_launch_boss(fight.ai_id)
						return
					save.clear_course()
					start_overdrive_run(fight.pro, fight.ai_id if fight.beta else "")
				else:
					start_normal_pong()
				return
		"settings":
			settings.show(state == "start")
		"quit":
			save.write_save()
			get_tree().quit()
		"menu":
			if is_run and pause_sure != "menu":
				pause_sure = "menu"
			else:
				return_to_menu()
				return
	_sync_pause_ui()

# Intentional (owner): no pointer while Pong is played, only the paddle. A trick that needs aiming builds its own (BuiltCursor).
func pointer_hidden() -> bool:
	if state != "fight" or fight == null or shop.open or settings.open or (paused and pause_count <= 0.0):
		return false
	return fight.boss or fight.intro <= 0.0 # before a normal match, the level is chosen with the mouse

func _process(delta: float) -> void:
	_sync_music()
	updater.on_menu = state == "start"
	var hand: bool = state == "start" and not renderer.menu_hot.is_empty() and not shop.open and not settings.open
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	var pointer: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if pointer_hidden() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != pointer:
		Input.mouse_mode = pointer
	eclat.set_glow_enabled(not light_mode)
	if get_viewport() != null:
		var part: float = 0.985 # like the web version
		if state in ["fight", "end"] and fight != null and not renderer.on_stage():
			part *= float(save.arena_size) / 100.0
		view_k = part if absf(part - view_k) < 0.004 else lerpf(view_k, part, 1.0 - exp(-12.0 * delta))
		if paused or music_bank == null:
			renderer.j_beat = 0.0
		else:
			renderer.j_beat = 0.0 if light_mode else music_bank.beat(delta)
		renderer.j_glow = lerpf(renderer.j_glow, renderer.j_beat, 1.0 - exp(-delta * (7.0 if renderer.j_beat > renderer.j_glow else 1.6)))
		eclat.set_view(view_k, Vector4(0.0, 0.0, 1.0, 0.0) if paused or light_mode else renderer.box_move())
		eclat.sync_scene_resolution(DisplayServer.window_get_size(), part)
	if not renderer.on_stage(): # a trophy waits for the end of the crash and of the entrance
		trophies.step_toasts(delta)
	var live_play: bool = state == "fight" and fight != null and not fight.auto and not fight.over and not paused and not shop.open and fight.intro <= 0.0
	trophies.tick(delta, save, live_play, ShopOverlay.cartes(), sounds)
	if renderer.volume_note_t > 0.0:
		renderer.volume_note_t = maxf(0.0, renderer.volume_note_t - delta)
	if shop.open:
		renderer.render_frame()
		renderer.fill_eclat_uniforms(eclat)
		return
	if paused:
		if pause_count > 0.0:
			pause_count -= delta
			if pause_count <= 0.0:
				pause_count = 0.0
				paused = false
				music_bank.set_paused(false)
		_sync_pause_ui()
		renderer.render_frame()
		renderer.fill_eclat_uniforms(eclat)
		return
	if state == "chat" and chat != null:
		chat.step(delta)
		for sfx_ev in chat.pending_sfx:
			sounds.play(str(sfx_ev[0]), int(sfx_ev[1]))
		chat.pending_sfx.clear()
		if not chat.action.is_empty():
			var act: String = chat.action
			chat = null
			if act == "start_overdrive":
				renderer.crash_from = Vector2(323.0, 192.0) # the red button
				start_overdrive_run()
			elif act == "start_pro":
				start_overdrive_run(true)
			else:
				return_to_menu()
	elif state == "fight" and fight != null:
		fight.song_time = music_bank.sample_time()
		fight.song_clock_live = music_bank.current_song == fight.song_name and music_bank.player.playing and not music_bank.muted and not music_bank.player.stream_paused
		fight.song_heard_time = music_bank.clock.heard_time() if music_bank.clock != null else fight.song_time
		# A freeze of the machine must not make the balls jump (the web caps it too).
		fixed.advance(renderer.game_delta(minf(delta, 0.05)), fight, renderer.snapshot_before_step)
		renderer.interp_alpha = fixed.alpha()
		trophies.watch(fight, minf(delta, 0.05))
		for ev in fight.take_events():
			var ek: String = str(ev["kind"])
			var ed: Dictionary = ev["data"]
			trophies.on_event(ek, ed, fight, save, sounds)
			if ek == "round_enter":
				var next_song: String = str(ed.get("song", ""))
				if not next_song.is_empty() and next_song != music_bank.current_song:
					var from_s: float = float(ed.get("from", 0.0))
					music_bank.play_song(next_song, from_s, true)
					clock = music_bank.clock
			elif ek == "song_jump":
				var next_song: String = str(ed.get("song", ""))
				var from_s: float = float(ed.get("from", 0.0))
				if not next_song.is_empty():
					music_bank.play_song(next_song, from_s, true)
					clock = music_bank.clock
			elif ek == "paddle":
				if int(ed.get("side", 1)) == 0 and bool(ed.get("smash", false)):
					trophies.unlock(save, "smash", sounds)
					save.stats["smash"] = int(save.stats.get("smash", 0)) + 1
					trophies.fact["chain"] = maxi(int(trophies.fact["chain"]), int(ed.get("chain", 0)))
				var rl: int = int(ed.get("rally", 0))
				trophies.fact["rally"] = maxi(int(trophies.fact["rally"]), rl)
				if rl >= 20:
					trophies.unlock(save, "rally", sounds)
			elif ek == "bonus":
				if int(ed.get("side", 1)) == 0:
					save.stats["bonus"] = int(save.stats.get("bonus", 0)) + 1
					if str(ed.get("kind", "")) == "fork":
						trophies.unlock(save, "fork", sounds)
				else:
					trophies.fact["lag"] = true
			elif ek == "boss_ko":
				music_bank.brake()
				if not fight.beta:
					trophies.unlock(save, "b-" + fight.ai_id, sounds)
					trophies.fact["beaten"] = maxi(int(trophies.fact["beaten"]), int(ed.get("beaten", 0)))
					if fight.score[1] == 0:
						trophies.fact["nohit"] = true
					elif 25 - fight.score[1] == 1:
						trophies.fact["lastpv"] = true
			elif ek == "revived": # not before: the trophy would spoil the fake victory
				trophies.fact["cheh"] = true
			elif ek == "revert":
				trophies.fact["revert"] = true
			elif ek == "heart_lost":
				save.stats["dead"] = int(save.stats.get("dead", 0)) + 1
			elif ek == "win":
				if fight.boss:
					if not fight.beta:
						trophies.unlock(save, "b-" + fight.ai_id, sounds)
						trophies.unlock(save, "overdrive", sounds)
				else:
					save.stats["win"] = int(save.stats.get("win", 0)) + 1
					if fight.score[1] == 0:
						trophies.fact["clean"] = true
					if fight.score[1] == 8:
						trophies.fact["close"] = true
					if fight.level_idx == ArcadeGfx.LEVELS.size() - 1:
						trophies.fact["max"] = true
			elif ek == "lose":
				if not fight.boss:
					save.stats["lose"] = int(save.stats.get("lose", 0)) + 1
					if fight.score[0] == 0:
						trophies.fact["fanny"] = true
					if fight.score[0] == 8:
						trophies.fact["soclose"] = true
			renderer.event(ev)
			sounds.place = fight.ai_id if fight != null and fight.boss else ""
			sounds.event(ev)
		for noise in renderer.run_blasts():
			sounds.play(noise)
		if not fight.outcome.is_empty():
			_pay_fight_coins()
			state = "end"
	elif state == "end" and fight != null:
		fight.end_t += delta
	renderer.render_frame()
	renderer.fill_eclat_uniforms(eclat)

# A click just beside a button still counts.
func _menu_zone(gx: float, gy: float) -> String:
	for off in [Vector2.ZERO, Vector2(0, -4), Vector2(0, 4), Vector2(-4, 0), Vector2(4, 0)]:
		var z: String = _menu_zone_at(gx + off.x, gy + off.y)
		if not z.is_empty():
			return z
	return ""

func _menu_zone_at(gx: float, gy: float) -> String:
	if gx >= 130.0 and gx < 270.0 and gy >= 163.0 and gy < 183.0:
		return "play"
	if gx >= 85.0 and gx < 315.0 and gy >= 90.0 and gy < 104.0:
		var i: int = int(floor((gx - 85.0) / 46.0))
		if i >= 0 and i <= save.top_level() and fmod(gx - 85.0, 46.0) < 44.0:
			return "level%d" % i
	if save.secret["won"]:
		if gx >= 62.0 and gx < 194.0 and gy >= 191.0 and gy < 206.0:
			return "over"
		if gx >= 206.0 and gx < 338.0 and gy >= 191.0 and gy < 206.0:
			return "pro"
	elif (save.secret["seen"] or save.secret["ready"]) and gx >= 120.0 and gx < 280.0 and gy >= 191.0 and gy < 206.0:
		return "over"
	if gy >= 215.0 and gy < 232.0:
		for row in [[12.0, "shop"], [140.0, "album"], [268.0, "settings"]]:
			if gx >= float(row[0]) and gx < float(row[0]) + 120.0:
				return str(row[1])
	if gx >= 300.0 and gx < 400.0 and gy >= 0.0 and gy < 18.0:
		return "wins"
	if updater.visible() and gx >= 128.0 and gx < 272.0 and gy < 16.0:
		return "update"
	return ""

func _handle_menu_click(z: String) -> void:
	if renderer.menu_info_modal:
		renderer.menu_info_modal = false
		return
	if z == "play":
		start_normal_pong()
	elif z == "over":
		open_overdrive()
	elif z == "pro":
		start_overdrive_run(true)
	elif z == "shop":
		shop.show("shop", save, trophies)
	elif z == "album":
		shop.show("album", save, trophies)
	elif z == "update":
		updater.click()
	elif z == "wins":
		shop.show("succes", save, trophies)
	elif z == "settings":
		settings.show(true)
	elif z.begins_with("level"):
		save.set_level(int(z.trim_prefix("level")))
		_sync_menu_ui()
		sounds.play("hit", 0)

# Intentional (owner, 2026-12-26): only the space bar smashes. A click still answers the screens (death, end, chat).
func _action(by_click: bool = false) -> void:
	if state == "chat" and chat != null:
		chat.push(false)
	elif state == "fight":
		if fight.falling:
			fight.resume_after_death()
		elif fight.building:
			pass
		elif fight.intro > 0.0 and fight.intro < 2.4:
			fight.intro = 0.0
		elif not by_click:
			fight.swing()
	elif state == "end":
		if fight != null and not fight.boss:
			if save.waiting_overdrive():
				start_chat(false)
			else:
				start_normal_pong()
		elif fight != null and fight.won_all and not fight.beta and not fight.pro:
			start_chat(true)
		elif fight != null and fight.beta:
			return_to_menu()
		else:
			start_overdrive_run(fight.pro if fight != null else false)
	else:
		start_normal_pong()

func _unhandled_input(event: InputEvent) -> void:
	if renderer.menu_name_modal and state == "start" and event is InputEventKey:
		if event.pressed:
			_name_key(event)
		return

	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if shop.open:
			shop.scroll(-20.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 20.0)
			return
	if event is InputEventMouseMotion:
		trophies.wake()
		var at: Vector2 = eclat.to_game(event.position)
		var gx: float = at.x - ArcadeGfx.SIDE
		var gy: float = at.y
		renderer.lamp = Vector2(gx, gy)
		if shop.open:
			return
		if settings.open:
			_settings_mouse(gx, gy, false)
			return
		if paused:
			if pause_count > 0.0:
				return
			var idx: int = int(floor((gy - 90.0) / 20.0))
			if idx != pause_at and gx >= 90.0 and gx <= 310.0 and idx >= 0 and idx < renderer.pause_items.size():
				pause_at = idx
				pause_sure = "" # only on another line: a trembling mouse used to cancel the confirmation, again and again
				_sync_pause_ui()
		elif state == "fight" and fight != null:
			fight.mouse(gy, gx if fight.turned > 0.0 else 200.0 + (gx - 200.0) / PongArenaRenderer.WIDE)
		elif state == "start":
			_set_hot(_menu_zone(gx, gy))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		trophies.wake()
		var at: Vector2 = eclat.to_game(event.position)
		var gx: float = at.x - ArcadeGfx.SIDE
		var gy: float = at.y
		if renderer.menu_name_modal and state == "start":
			if PongArenaRenderer.NAME_OK.has_point(Vector2(gx, gy)):
				_accept_name()
			elif PongArenaRenderer.NAME_LANG.has_point(Vector2(gx, gy)):
				_toggle_language()
			return
		if shop.open:
			shop.handle_click(gx, gy, self)
			_sync_menu_ui()
			return
		if renderer.menu_info_modal:
			renderer.menu_info_modal = false
			return
		if settings.open:
			_settings_mouse(gx, gy, true)
			return
		if state == "chat" and chat != null:
			chat.on_click(gx, gy)
			return
		if paused:
			if pause_count > 0.0:
				return
			var idx: int = int(floor((gy - 90.0) / 20.0))
			if gx >= 90.0 and gx <= 310.0 and idx >= 0 and idx < renderer.pause_items.size():
				pause_at = idx
				_trigger_pause_item(idx)
		elif state == "start":
			save.stats["click"] = int(save.stats.get("click", 0)) + 1
			var z: String = _menu_zone(gx, gy)
			if not z.is_empty() or renderer.menu_info_modal:
				_handle_menu_click(z)
		elif state == "fight" and not fight.boss and not fight.auto and fight.intro > 0.0 and gy > 136.0 and gy < 164.0:
			_step_level(-1 if gx < 200.0 else 1)
		else:
			_action(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ktok: String = "Up" if event.keycode == KEY_UP else ("Down" if event.keycode == KEY_DOWN else ("Left" if event.keycode == KEY_LEFT else ("Right" if event.keycode == KEY_RIGHT else (char(event.unicode).to_lower() if event.unicode >= 32 and event.unicode < 127 else ""))))
		if not ktok.is_empty():
			trophies.on_key_token(ktok)
		if event.keycode == KEY_F2 and debug_mode:
			if shop.open:
				shop.hide()
			else:
				shop.show("debug", save, trophies)
			return
		if shop.open:
			shop.handle_key(event.keycode, self)
			_sync_menu_ui()
			return
		if event.keycode == KEY_F or event.keycode == KEY_F11:
			_set_fullscreen(not is_fullscreen())
			return
		if event.keycode == KEY_F8:
			_toggle_light()
			return
		if event.keycode == KEY_M:
			_toggle_sound()
			return
		if event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_adjust_volume(1)
			return
		if event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_adjust_volume(-1)
			return
		if renderer.menu_info_modal:
			renderer.menu_info_modal = false
			return
		if settings.open:
			_settings_key(event.keycode)
			return
		if paused:
			if pause_count > 0.0 and event.keycode != KEY_ESCAPE and event.keycode != KEY_P:
				return
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
				_close_pause()
			elif event.keycode == KEY_UP or event.keycode == KEY_W or event.keycode == KEY_Z:
				pause_at = (pause_at - 1 + renderer.pause_items.size()) % renderer.pause_items.size()
				pause_sure = ""
				_sync_pause_ui()
			elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
				pause_at = (pause_at + 1) % renderer.pause_items.size()
				pause_sure = ""
				_sync_pause_ui()
			elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
				_trigger_pause_item(pause_at)
			return
		if event.keycode == KEY_ESCAPE:
			if state == "end" or state == "chat":
				return_to_menu()
			else:
				_open_pause()
			return
		if state == "fight" and event.keycode == KEY_P:
			_open_pause()
			return
		if state == "start":
			if event.keycode == KEY_LEFT or event.keycode == KEY_A or event.keycode == KEY_Q:
				save.set_level(save.pong_level - 1)
				_sync_menu_ui()
			elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
				save.set_level(save.pong_level + 1)
				_sync_menu_ui()
			elif event.keycode == KEY_O and (save.secret["seen"] or save.secret["ready"]):
				open_overdrive()
			elif event.keycode == KEY_P and save.secret["won"]:
				start_overdrive_run(true)
			elif event.keycode == KEY_B:
				shop.show("shop", save, trophies)
			elif event.keycode == KEY_C:
				shop.show("album", save, trophies)
			elif event.keycode == KEY_S:
				shop.show("succes", save, trophies)
			elif event.keycode == KEY_R:
				settings.show(true)
			elif event.keycode == KEY_U:
				updater.click()
			elif event.keycode == KEY_I:
				renderer.menu_info_modal = true
			elif event.keycode == KEY_N:
				ask_name()
			elif event.keycode == KEY_L:
				_toggle_language()
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				start_normal_pong()
		else:
			if state in ["fight", "end"] and not fight.boss and (fight.intro > 0.0 or state == "end") and event.keycode in [KEY_LEFT, KEY_RIGHT]:
				_step_level(1 if event.keycode == KEY_RIGHT else -1)
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				_action()
			elif event.keycode == KEY_L:
				_toggle_language()

# Another level, during the intro or on the end screen of a normal match.
func _step_level(by: int) -> void:
	save.set_level(save.pong_level + by)
	sounds.play("move")
	if state == "fight":
		fight.setup_normal(save.pong_level, fight.ai_id)
