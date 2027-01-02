extends Node2D

const Bonus = preload("res://core/bonus/challenge.gd")
const BootIntro = preload("res://core/intro/boot_intro.gd")
const TransitionOverlayScript = preload("res://core/routing/transition_overlay.gd")
const MenuRouterScript = preload("res://core/routing/menu_router.gd")
const ModeLauncherScript = preload("res://core/routing/mode_launcher.gd")
const MobileInputScript = preload("res://core/input_mobile.gd")
const REFERENCE: String = ModeLauncherScript.REFERENCE

var bonus: Bonus

var state: String = "start"
var locale := PongLocale.new()
var save := SaveData.new()
var trophies := Trophies.new()
var shop := ShopOverlay.new()
var settings := SettingsMenu.new()
var _shop_was: bool = false
var chat: ChatScene = null
var boot: BootIntro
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
var debug_app: bool = false # the debug app never resumes the real run: it was stuck on the saved boss at every launch
const CABINET_SCALE := 0.985
var view_k: float = CABINET_SCALE

var updater: GameUpdater = null
var maps := MapSelect.new()
var loader := MapLoader.new()
var result := MapResult.new()
var gate := OverdriveGate.new()
var transition := TransitionOverlayScript.new()
var menu_router: MenuRouterScript
var reworks := ReworkRoster.new()
var mode_launcher: ModeLauncherScript
var mobile_input: MobileInputScript = MobileInputScript.new()

# Routing & session state shared with MenuRouter / ModeLauncher (preserved on main.gd for test/caller parity).
var _end_pick_mode: String = "" # "extra" or "mapper" when choosing another map from Game Over
var _final_cs := MapperCheat.S20_CS
var _pending_final_fight: OverdriveFight = null # preserved Mode Extra run during Map 20 Final Boss Chat
var _s20_preload_thread: Thread = null
var _s20_warm_hits: bool = false
var _floor_late: bool = false
var maps_in_run: bool = false
var _song_asked: String = ""
var _song_bar: int = 0
var _song_wait: float = 0.0
var show_first: String = ""
var _kept: Dictionary = {} # what the player had before a test: the match counts for no trophy, now or later
var _test_waits: bool = false # his maps are missing: the test starts as soon as the .zip is there
var _extra_waits: bool = false # Mode Extra waits for the .zip when launched without maps

func _init() -> void:
	menu_router = MenuRouterScript.new(self)
	mode_launcher = ModeLauncherScript.new(self)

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
			debug_app = true
			DisplayServer.window_set_title("Pong AI Overdrive - DEBUG")
	shop.debug_on = debug_mode
	if not custom_save.is_empty():
		save = SaveData.new(custom_save)
	if debug_app and custom_save.is_empty():
		save = SaveData.for_debug()
		trophies.off = true
	else:
		save.load_save()
	light_mode = save.light_mode
	max_light = save.max_light
	locale.english = save.english

	_fast_screen()
	_apply_pixels()
	Input.use_accumulated_input = false # high-rate mouse tracking for osu! RELAX fast flicks
	eclat = EclatPipeline.new()
	add_child(eclat)
	renderer = PongArenaRenderer.new()
	renderer.game = self
	renderer.attach_canvas(eclat.canvas, eclat.hud_canvas)
	renderer.pure_canvas = eclat.pure_canvas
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
	updater.auto = save.auto_update
	add_child(updater)
	if save.fullscreen:
		_set_fullscreen(true)
	# Embedded game instances already have a host screen.
	if get_tree().current_scene == self:
		# Preload the menu track up front so starting the fade-in at BUILD_START_SEC never stutters.
		music_bank.preload_song("chainsaw")
		boot = preload("res://scenes/boot_intro.tscn").instantiate()
		boot.avatar = preload("res://assets/img/claude.png")
		boot.glyphs = renderer.gfx.font_map
		boot.volume = 0.0 if save.sound_off else save.sound_vol * save.sound_vol
		boot.shake = 0.0 if light_mode else save.fx_shake / 100.0
		boot.build_started.connect(_start_boot_music, CONNECT_ONE_SHOT)
		boot.intro_finished.connect(_open_menu, CONNECT_ONE_SHOT)
		add_child(boot)
	else:
		_open_menu()
	get_window().files_dropped.connect(_on_files_dropped)
	if OS.get_cmdline_user_args().has("--sans-map"): # the owner sees what the players see
		MapPack.no_bundle = true
	MapPack.select(save.beatmap)
	maps.warm()
	if MapPack.current != "make-a-move":
		_map_picture()
	if not MapPack.ready() and not MapPack.no_bundle and save.course_order.has("mapper"): # his map is gone: the run goes on without him
		var gone: int = save.course_order.find("mapper")
		save.course_order.remove_at(gone)
		if save.course_at > gone:
			save.course_at -= 1
	_sync_menu_ui()
	if boot != null:
		var count := preload("renderer/menu_layout.gd").ribbon(renderer).size()
		boot.assembly.targets = BootIntro.Cfg.targets(count, view_k)
	if renderer.menu_map_update:
		_note("NOUVEAU .ZIP DISPO : RETELECHARGE-LE")

func _start_boot_music() -> void:
	# Start chainsaw.ogg right on its steady menu loop section and fade in smoothly to exact menu dB
	# as soon as Claude begins assembling the dashboard (no sudden slam on menu reveal).
	var drop_sec: float = float(MusicBank.LOOPS["chainsaw"][0])
	music_bank.play_song_fade_in("chainsaw", drop_sec, BootIntro.Cfg.INTRO_MUSIC_FADE_SEC)

func _open_menu() -> void:
	boot = null
	var drop_sec: float = float(MusicBank.LOOPS["chainsaw"][0])
	# Keep chainsaw.ogg playing seamlessly at the exact same dB if it already faded in during boot;
	# otherwise (e.g. embedded launch or forced finish before BUILD_START_SEC), still fade in gently.
	if music_bank.current_song != "chainsaw" or not music_bank.player.playing:
		music_bank.play_song_fade_in("chainsaw", drop_sec, BootIntro.Cfg.INTRO_MUSIC_FADE_SEC)
	if not save.name_known:
		ask_name()

func _exit_tree() -> void:
	_join_s20_preload(false)

# --- Backward-compatible public & internal routing wrappers (delegating to MenuRouter / ModeLauncher) ---

func _on_files_dropped(files: PackedStringArray) -> void: menu_router.on_files_dropped(files)
func take_map(path: String) -> void: menu_router.take_map(path)
func _loading() -> void: mode_launcher.loading()
func _start_s20_preload() -> void: mode_launcher.start_s20_preload()
func _join_s20_preload(warm_now: bool = false) -> void: mode_launcher.join_s20_preload(warm_now)
func _tick_s20_preload(force_finish: bool = false) -> void: mode_launcher.tick_s20_preload(force_finish)
func _swap_after_loss() -> void: mode_launcher.swap_after_loss()
func _result_done(act: String = "play") -> void: mode_launcher.result_done(act)
func _restart_from_gameover(from_pos: Vector2 = Vector2(200.0, 210.0)) -> void: mode_launcher.restart_from_gameover(from_pos)
func _restart_match(retry: bool) -> void: mode_launcher.restart_match(retry)
func _open_end_map_select() -> void: mode_launcher.open_end_map_select()
func _map_picture() -> void: mode_launcher.map_picture()
func _use_map(key: String) -> void: mode_launcher.use_map(key)
func _floor_now() -> void: mode_launcher.floor_now()
func _map_waits() -> bool: return mode_launcher.map_waits()
func _next_map() -> void: mode_launcher.next_map()
func _propose(key: String = REFERENCE) -> void: mode_launcher.propose(key)
func open_maps(key: String = REFERENCE) -> void: mode_launcher.open_maps(key)
func _ask_song(delta: float) -> void: mode_launcher.ask_song(delta)
func _song_picked() -> void: mode_launcher.song_picked()
func _leave_maps(after: Callable) -> void: mode_launcher.leave_maps(after)
func close_maps() -> void: mode_launcher.close_maps()
func _maps_closed() -> void: mode_launcher.maps_closed()
func _maps_picked() -> void: mode_launcher.maps_picked()
func _sync_map_select_ui() -> void: mode_launcher.sync_map_select_ui()
func _use_mapper_save_token() -> void: mode_launcher.use_mapper_save_token()
func _maps_do(z: String) -> void: mode_launcher.maps_do(z)
func _maps_move(by: int) -> void: mode_launcher.maps_move(by)
func _maps_key(key: int) -> void: mode_launcher.maps_key(key)
func get_map() -> void: menu_router.get_map()
func _open_map_page() -> void: menu_router.open_map_page()
func close_map_help() -> void: menu_router.close_map_help()
func ask_map() -> void: menu_router.ask_map()
func _toggle_auto_update() -> void: menu_router.toggle_auto_update()
func _note(text: String) -> void: menu_router.note(text)
func ask_name() -> void: menu_router.ask_name()
func _accept_name() -> void: menu_router.accept_name()
func _name_key(event: InputEventKey) -> void: menu_router.name_key(event)
func _next_seed(seed_override: int = -1) -> int: return mode_launcher.next_seed(seed_override)
func _sync_menu_ui() -> void: menu_router.sync_menu_ui()
func start_fight(seed_override: int = -1) -> void: mode_launcher.start_fight(seed_override)
func start_normal_pong(level_idx: int = -1, seed_override: int = -1, opponent_id: String = "") -> void: mode_launcher.start_normal_pong(level_idx, seed_override, opponent_id)
func start_overdrive_run(is_pro: bool = false, beta_boss_id: String = "", seed_override: int = -1, tryout: bool = false, soft_reboot: bool = false) -> void: mode_launcher.start_overdrive_run(is_pro, beta_boss_id, seed_override, tryout, soft_reboot)
func open_overdrive(is_pro: bool = false, force_grok: int = -1) -> void: mode_launcher.open_overdrive(is_pro, force_grok)
func start_chat(end_chat: bool = false, force_skippable: bool = false, force_pro: Variant = null, force_first: bool = false) -> void: mode_launcher.start_chat(end_chat, force_skippable, force_pro, force_first)
func start_mapper_chat(lock_first: bool = false) -> void: mode_launcher.start_mapper_chat(lock_first)
func start_final_boss_chat(lock_first: bool = false) -> void: mode_launcher.start_final_boss_chat(lock_first)
func start_final_boss_fight(pong_cs: float = 0.0, with_crash: bool = false) -> void: mode_launcher.start_final_boss_fight(pong_cs, with_crash)
func start_show(boss_id: String) -> void: mode_launcher.start_show(boss_id)
func _end_test() -> void: mode_launcher.end_test()
func start_test(from: String = "test") -> void: mode_launcher.start_test(from)
func start_extra(seed_override: int = -1, keep_map: bool = false, soft_reboot: bool = false) -> void: mode_launcher.start_extra(seed_override, keep_map, soft_reboot)
func debug_launch_boss(boss_id: String, soft_reboot: bool = false) -> void: mode_launcher.debug_launch_boss(boss_id, soft_reboot)
func _debug_choices() -> void: mode_launcher.debug_choices()
func debug_match_action(act: String) -> void: mode_launcher.debug_match_action(act)
func start_debug_b01(direct: bool) -> void: mode_launcher.start_debug_b01(direct)
func debug_open_screen(name: String) -> void: mode_launcher.debug_open_screen(name)
func _begin_match(song_key: String, from_sec: float) -> void: mode_launcher.begin_match(song_key, from_sec)
func _pay_fight_coins() -> void: mode_launcher.pay_fight_coins()
func return_to_menu() -> void: mode_launcher.return_to_menu()
func _build_pause_items() -> Array[Dictionary]: return menu_router.build_pause_items()
func _sync_pause_ui() -> void: menu_router.sync_pause_ui()
func _open_pause() -> void: menu_router.open_pause()
func _close_pause() -> void: menu_router.close_pause()
func is_fullscreen() -> bool: return menu_router.is_fullscreen()
func _set_fullscreen(on: bool) -> void: menu_router.set_fullscreen(on)
func _toggle_language() -> void: menu_router.toggle_language()
func _change_graphics(id: String, dir: int) -> void: menu_router.change_graphics(id, dir)
func _toggle_sound() -> void: menu_router.toggle_sound()
func _close_settings() -> void: menu_router.close_settings()
func _settings_action(id: String, dir: int = 0) -> void: menu_router.settings_action(id, dir)
func _settings_mouse(gx: float, gy: float, click: bool) -> void: menu_router.settings_mouse(gx, gy, click)
func _settings_key(key: int) -> void: menu_router.settings_key(key)
func _set_hot(zone: String) -> void: menu_router.set_hot(zone)
func _adjust_volume(delta_dir: int) -> void: menu_router.adjust_volume(delta_dir)
func _adjust_offset(delta_ms: int) -> void: menu_router.adjust_offset(delta_ms)
func _trigger_pause_item(idx: int) -> void: menu_router.trigger_pause_item(idx)
func _menu_zone(gx: float, gy: float) -> String: return menu_router.menu_zone(gx, gy)
func _menu_zone_at(gx: float, gy: float) -> String: return menu_router.menu_zone_at(gx, gy)
func _handle_menu_click(z: String) -> void: menu_router.handle_menu_click(z)
func _action(by_click: bool = false, key: int = KEY_SPACE) -> void: mode_launcher.action(by_click, key)
func _step_level(by: int) -> void: mode_launcher.step_level(by)

# What the player was looking at: the crash breaks this very picture.
func _screen_copy() -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var shot: Image = eclat.scene_vp.get_texture().get_image()
	return ImageTexture.create_from_image(shot) if shot != null and not shot.is_empty() else null

# --- Teto Voice Announcer ---

func _next_voice() -> void:
	save.voice = {"ja": "en", "en": "off", "off": "ja"}[save.voice]
	save.write_save()
	sounds.voice.stop()
	if save.voice != "off":
		sounds.say("grok", save.voice)

const TETO_LINES: Dictionary = {"good": 15, "bad": 15, "aid": 10} # in each language
const TETO_APART: float = 1.7 # the last line has to be over
var _teto_quiet: float = 0.0 # until when she keeps quiet
var _teto_bag: Dictionary = {"good": [], "bad": [], "aid": []} # Intentional (owner): random, but the 15 go by before one comes back
var _teto_last: Dictionary = {}

# Intentional (owner): EVERY goal taken gets an insult. She praises one goal out of two, and every boss that falls.
func _teto_reacts(kind: String, data: Dictionary) -> void:
	var big: bool = kind in ["boss_ko", "heart_lost", "win", "lose"]
	if save.voice == "off" or not (big or kind == "goal"):
		return
	var good: bool = kind in ["boss_ko", "win"] or (kind == "goal" and int(data.get("side", 0)) == 0)
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _teto_quiet - (TETO_APART - 0.5 if big else 0.0) or (good and not big and randf() > 0.5):
		return
	var mood: String = "good" if good else ("bad" if fight != null and fight.boss else "aid") # Intentional (owner): normal Pong is where one learns, she comforts him there
	_teto_quiet = now + TETO_APART
	sounds.say(mood + str(_teto_draw(mood)), save.voice)

func _teto_draw(mood: String) -> int:
	var bag: Array = _teto_bag[mood]
	if bag.is_empty():
		bag.assign(range(1, int(TETO_LINES[mood]) + 1))
		bag.shuffle()
		for k in _teto_last.get(mood, []): # the last ones heard wait at the bottom of the new bag
			bag.erase(k)
			bag.push_front(k)
	var n: int = bag.pop_back()
	var heard: Array = _teto_last.get(mood, [])
	heard.append(n)
	_teto_last[mood] = heard.slice(-int(TETO_LINES[mood]) / 2)
	return n

const SECOND_LINE: float = 1.15 # "new challenger" is over
const HELLOS: int = 5
var _teto_hello: float = 1.2 # she welcomes him once, wary (owner), when the main menu is really there

func _teto_welcome(delta: float) -> void:
	if _teto_hello <= 0.0 or renderer.menu_name_modal:
		return
	_teto_hello -= delta if state == "start" else _teto_hello # already playing: too late to say hello
	if _teto_hello <= 0.0 and state == "start" and save.voice != "off":
		sounds.say("hi%d" % randi_range(1, HELLOS), save.voice)

var _teto_round: String = ""
var _teto_left: Array[String] = []

# Teto announces: OVERDRIVE when the button is pressed, NEW CHALLENGER before every other boss, then what she thinks of him.
# Intentional (owner): the osu! boss too, and these lines never run into the match.
func _teto(delta: float) -> void:
	if state != "fight" or fight == null or not fight.boss:
		return
	var is_s20_run: bool = fight.s20_crash or fight.s20_intro or (fight.cheats.has("mapper") and not fight.cheats["mapper"].s20.is_empty())
	if fight.intro <= 0.0:
		_teto_left.clear()
		if not sounds.voice_name.contains("/good") and not sounds.voice_name.contains("/bad"):
			sounds.hush(delta)
	var here: String = "%d %d" % [fight.get_instance_id(), fight.boss_round]
	if here != _teto_round:
		_teto_round = here
		if is_s20_run:
			_teto_left.assign(["overdrive"] if fight.building else [])
		else:
			_teto_left.assign(["overdrive" if fight.building else "challenger", fight.ai_id])
			if not fight.building and SECOND_LINE + sounds.voice_length(fight.ai_id, save.voice) - 0.4 > fight.intro_len:
				_teto_left.pop_front() # a long line has the whole entrance for itself
	if _teto_left.is_empty() or save.voice == "off":
		return
	var line: String = _teto_left[0]
	if line == fight.ai_id:
		var t: float = fight.intro_len - fight.intro
		if fight.building or t < (SECOND_LINE if sounds.voice.playing and not fight.opening else 0.35):
			return
	_teto_left.pop_front()
	sounds.say(line, "" if line in ["overdrive", "challenger"] else save.voice)

# --- Display, Focus & Music Sync ---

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

# Whole pixels on the 456x256 canvas when enabled (V2-D03); off keeps the default fractional stretch.
func _apply_pixels() -> void:
	PixelScale.apply(get_window(), save.pixels_nets)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		mobile_input.handle_back_request(self)
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and bonus != null and not bonus.paused:
		bonus.pause(self)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and fight != null and fight._s20_active():
		if fight.cheats.mapper.is_manual_song():
			for slot in 3:
				fight.cheats.mapper.on_manual_key(fight, slot, false)
		else:
			fight.cheats.mapper.release_slider(fight, KEY_NONE)
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready(): # maybe on the other screen now
		_fast_screen()

# The song follows the screen: Funky Brostep in the shop, silence over a frozen fight, muffled after a death.
func _sync_music() -> void:
	if shop.open != _shop_was:
		_shop_was = shop.open
		if state == "fight":
			music_bank.set_paused(shop.open or paused or transition.blocks_gameplay())
		elif state == "start":
			if shop.open:
				music_bank.mix_song("funky", MusicBank.SHOP_DB)
			else:
				music_bank.mix_song("chainsaw")
	var normal: bool = state == "fight" and fight != null and not fight.boss
	music_bank.rate_target = minf(1.14, 1.0 + float(fight.rally) * 0.007) if normal else 1.0
	var mapper_live := state == "fight" and fight != null and fight.ai_id == "mapper" and fight.cheats.has("mapper") and not fight.over and not fight.falling
	music_bank.transition_rate = fight.cheats["mapper"].time_rate() if mapper_live else 1.0
	sounds.in_duel = state == "fight" and fight != null and fight.refit != null
	music_bank.muffled = result.open or (fight != null and (fight.falling or (state == "end" and not fight.boss)))
	# V2-C08: arena ambience bed only (never boss-to-boss music crossfade), off in light mode and outside boss fights.
	music_bank.set_ambience(fight.ai_id if state == "fight" and fight != null and fight.boss else "", light_mode)

# Intentional (owner): no pointer while Pong is played, only the paddle. A trick that needs aiming builds its own (BuiltCursor).
func pointer_hidden() -> bool:
	if shop.open:
		return false
	if bonus != null:
		return bonus.phase in ["loading", "launcher", "open", "restart", "play"] and not bonus.paused
	if state != "fight" or fight == null or maps.open or loader.open or result.open or shop.open or settings.open or gate.open or (paused and pause_count <= 0.0) or (fight.extra_rush and fight.falling):
		return false
	return fight.boss or fight.intro <= 0.0 # before a normal match, the level is chosen with the mouse

# --- Main Loop ---

func _process(delta: float) -> void:
	mobile_input.step(self, delta)
	_sync_music()
	updater.on_menu = state == "start"
	var hand: bool = not maps.hot.is_empty() if maps.open else state == "start" and not renderer.menu_hot.is_empty() and not shop.open and not settings.open
	if result.open:
		hand = not result.hot.is_empty()
	elif gate.open:
		hand = gate.hot
	elif state == "chat" and chat != null and chat.awaiting_keys:
		hand = not chat.key_hot.is_empty()
	elif state == "fight" and fight != null and fight.extra_rush and fight.falling:
		hand = not renderer.fail_hot.is_empty()
	elif state == "end" and fight != null and fight.boss and fight.outcome == "lose":
		hand = not renderer.end_hot.is_empty()
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	var pointer: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if pointer_hidden() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != pointer:
		Input.mouse_mode = pointer
	eclat.set_glow_enabled(save.fx_glow and not light_mode)
	if get_viewport() != null:
		var part: float = CABINET_SCALE # like the web version (arena size is fixed by design)
		view_k = part if absf(part - view_k) < 0.004 else lerpf(view_k, part, 1.0 - exp(-12.0 * delta))
		if paused or music_bank == null:
			renderer.j_beat = 0.0
		else:
			renderer.j_beat = 0.0 if light_mode else music_bank.beat(delta)
		renderer.j_glow = lerpf(renderer.j_glow, renderer.j_beat, 1.0 - exp(-delta * (7.0 if renderer.j_beat > renderer.j_glow else 1.6)))
		eclat.set_view(view_k, Vector4(0.0, 0.0, 1.0, 0.0) if paused or light_mode or loader.open or result.open or maps.open else renderer.box_move())
		eclat.sync_scene_resolution(DisplayServer.window_get_size(), part)
	if not paused and not shop.open:
		transition.step(delta)
	if boot != null or bonus != null:
		if boot == null and not shop.open:
			bonus.step(self, delta)
		renderer.render_frame()
		renderer.fill_eclat_uniforms(eclat)
		return
	if not renderer.on_stage(): # a trophy waits for the end of the crash and of the entrance
		trophies.step_toasts(delta)
	_teto_welcome(delta)
	var live_play: bool = not (result.open or loader.open or transition.blocks_gameplay()) and state == "fight" and fight != null and not fight.auto and not fight.over and not paused and not shop.open and fight.intro <= 0.0
	trophies.tick(delta, save, live_play, ShopOverlay.cartes(), sounds)
	if state == "start" and renderer.menu_coins != save.coins:
		_sync_menu_ui()
	if renderer.volume_note_t > 0.0:
		renderer.volume_note_t = maxf(0.0, renderer.volume_note_t - delta)
	if loader.open:
		if loader.step(delta):
			music_bank.loader_fade = 0.0
			_song_picked()
		else:
			var rem_l: float = maxf(0.0, loader.duration - loader.age)
			music_bank.loader_fade = sin(clampf(rem_l / 0.55, 0.0, 1.0) * PI * 0.5)
	elif result.open:
		result.age += delta
	elif gate.open:
		gate.step(delta)
		for sfx_k in gate.pending_sfx:
			sounds.play(sfx_k)
		gate.pending_sfx.clear()
		if gate.action == "launch":
			var go_pro: bool = gate.pro
			renderer.crash_from = gate.button_rect().get_center()
			gate.hide()
			start_overdrive_run(go_pro)
		elif gate.action == "close":
			gate.hide()
			sounds.play("move")
	elif maps.open:
		maps.calm = light_mode or save.fx_shake == 0
		maps.step(delta)
		if maps.covers():
			_floor_now()
	elif maps.veil > 0.0:
		maps.veil = maxf(0.0, maps.veil - delta / 0.35)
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
		var was_full: bool = chat.is_full()
		chat.step(delta)
		if not was_full and chat.is_full():
			if chat.mode == "mapper":
				save.secret["mapper_chat"] = true
				save.write_save()
			elif chat.mode == "final_boss":
				if _pending_final_fight != null and _pending_final_fight.maps_played.size() == 19:
					save.secret["final_chat"] = true
					save.write_save()
			elif chat.is_end:
				save.secret["after_chat"] = true
				save.write_save()
			else:
				save.secret["seen"] = true
				save.fresh_overdrive = false
				save.write_save()
		if chat.pending_glitch > 0.0:
			renderer.j_glitch = maxf(renderer.j_glitch, chat.pending_glitch)
			chat.pending_glitch = 0.0
		for sfx_ev in chat.pending_sfx:
			sounds.play(str(sfx_ev[0]), int(sfx_ev[1]))
		chat.pending_sfx.clear()
		if not chat.action.is_empty():
			var act: String = chat.action
			var pong_cs: float = chat.s20_pong_cs
			chat = null
			if act == "start_overdrive":
				renderer.crash_from = Vector2(323.0, 192.0) # the red button
				start_overdrive_run()
			elif act == "refit":
				return_to_menu()
				reworks.opened = true
			elif act == "start_pro":
				renderer.crash_from = Vector2(323.0, 192.0)
				start_overdrive_run(true)
			elif act == "start_extra":
				renderer.crash_from = Vector2(323.0, 192.0)
				if MapPack.ready():
					start_extra()
				else:
					return_to_menu()
			elif act == "final_select":
				if MapPack.final_boss_key().is_empty() or not (bool(save.secret.get("final_chat", false)) or debug_app):
					return_to_menu()
					return
				_final_cs = pong_cs
				maps_in_run = _pending_final_fight != null
				state = "start"
				maps.show(true, true)
				maps.calm = light_mode or save.fx_shake == 0
			else:
				return_to_menu()
	elif state == "fight" and fight != null and not (maps.open or loader.open or result.open):
		mode_launcher.consume_retry_transition()
		if transition.blocks_gameplay():
			renderer.render_frame()
			renderer.fill_eclat_uniforms(eclat)
			return
		if _s20_preload_thread != null or _s20_warm_hits:
			var need_now: bool = not fight.building and (not fight.s20_intro or fight.s20_intro_t >= OverdriveFight.S20_INTRO_LEN - OverdriveFight.S20_INTRO_PRE_ROLL - 0.10)
			_tick_s20_preload(need_now)
		# Never advance a live loop against a missing track or a different map's preview.
		var looping_map := fight.ai_id == "mapper" and fight.song_name == "move" and not MapperCheat.behavior.final_boss
		if looping_map and fight.pause_left <= 0.0 and not fight.over and not fight.falling and not fight.ko_next and not fight.cheats.mapper.mods.has("tape"):
			if music_bank.playing_map != MapPack.current or not music_bank.player.playing or music_bank.player.stream_paused:
				# Re-cue only the interrupted track. Keep the unwrapped lap and wait for Resume.
				if music_bank.playing_map == MapPack.current and not music_bank.player.playing and music_bank.player.stream != null:
					var last := music_bank.clock.previous_raw
					music_bank.player.play(last if last >= 0.0 else fight.song_from)
				_open_pause()
				_note("MAP AUDIO UNAVAILABLE" if locale.english else "AUDIO DE LA MAP INDISPONIBLE")
				return
		fight.song_time = music_bank.sample_time()
		fight.song_clock_live = music_bank.current_song == fight.song_name and music_bank.player.playing and (looping_map or not music_bank.muted) and not music_bank.player.stream_paused
		var raw_heard_f: float = music_bank.clock.heard_time() if music_bank.clock != null else fight.song_time
		fight.song_lag = music_bank.clock.avg_latency if music_bank.clock != null else 0.0
		# A freeze of the machine must not make the balls jump (the web caps it too).
		var g_dt_f: float = renderer.game_delta(minf(delta, 0.05))
		fixed.advance(g_dt_f, fight, renderer.snapshot_before_step, raw_heard_f)
		renderer.interp_alpha = fixed.alpha()
		trophies.watch(fight, minf(delta, 0.05))
		_teto(delta)
		_ask_song(delta)
		for ev in fight.take_events():
			_handle_fight_event(ev)
		for noise in renderer.run_blasts():
			sounds.play(noise)
		if result.open:
			renderer.clear_juice() # the last hit must not split the letters of the result
		if not fight.outcome.is_empty():
			_pay_fight_coins()
			state = "end"
	elif state == "end" and fight != null:
		fight.end_t += delta
	renderer.render_frame()
	renderer.fill_eclat_uniforms(eclat)

func _handle_fight_event(ev: Dictionary) -> void:
	var ek: String = str(ev["kind"])
	var ed: Dictionary = ev["data"]
	_teto_reacts(ek, ed)
	trophies.on_event(ek, ed, fight, save, sounds)
	if ek == "round_enter":
		var next_song: String = str(ed.get("song", ""))
		if not next_song.is_empty() and next_song != music_bank.current_song:
			var from_s: float = float(ed.get("from", 0.0))
			music_bank.play_song(next_song, from_s, true)
			clock = music_bank.clock
	elif ek == "map_result":
		if fight.extra_rush and bool(ed.get("failed", false)):
			pass # Mode Extra shows its dedicated osu! Fail Menu (hearts > 0) or osu! F/0PP Result Screen (hearts == 0)
		else:
			fight.map_after = _map_waits() and not bool(ed.get("failed", false))
			ed["boss_pv"] = maxi(0, fight.limit(0) - fight.score[0])
			result.show(ed, MapPack.info(), maps._tex(MapPack.current), fight.map_after, MapPack.list().size() > 1)
	elif ek == "song_tape":
		fight.map_after = _map_waits()
		music_bank.tape(float(ed["stop"]), float(ed["to"]), float(ed["for"]))
	elif ek == "spin":
		music_bank.tape_hand(float(ed["hand"]))
	elif ek == "song_tape_end":
		music_bank.tape_end(float(ed["to"]))
		clock = music_bank.clock
	elif ek == "song_jump":
		var next_song: String = str(ed.get("song", ""))
		var from_s: float = float(ed.get("from", 0.0))
		if next_song == "__stop__":
			music_bank.stop_song()
		elif next_song == "__brake__":
			music_bank.brake()
		elif not next_song.is_empty():
			music_bank.play_song(next_song, from_s, true)
			clock = music_bank.clock
	elif ek == "paddle":
		if int(ed.get("side", 1)) == 0 and bool(ed.get("smash", false)):
			trophies.unlock(save, "smash", sounds)
			save.stats["smash"] = int(save.stats.get("smash", 0)) + 1
			trophies.fact["chain"] = maxi(int(trophies.fact["chain"]), int(ed.get("chain", 0)))
			if sounds != null: # V3-C03: smash sub layer pitched +1 % per stack point and per survived trick
				sounds.play_ladder("smash_sub", fight.stake() if fight.boss else 0, fight._trick_streak)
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
		save.coins += ShopOverlay.boss_pay(fight)
		save.write_save()
		if not fight.beta:
			trophies.unlock(save, "b-" + fight.ai_id, sounds)
			trophies.fact["beaten"] = maxi(int(trophies.fact["beaten"]), int(ed.get("beaten", 0)))
			if fight.score[1] == 0:
				trophies.fact["nohit"] = true
			elif fight.limit(1) - fight.score[1] == 1:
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
	if not bool(ev.get("played", false)):
		sounds.place = fight.ai_id if fight != null and fight.boss else ""
		sounds.event(ev)
		if fight != null and fight.refit != null and ek in ["spell", "goal", "paddle"]:
			sounds.mix.strike(sounds,ek,ed)

# Why: plays newly emitted hitsound SFX immediately inside _unhandled_input so taps have zero 1-frame take_events() audio lag,
# while marking ev["played"] = true so fight.events stays intact for event observers without double-playing in _process().
func _flush_instant_fight_sfx() -> void:
	if fight == null or sounds == null:
		return
	sounds.place = fight.ai_id if fight.boss else ""
	for ev in fight.events:
		if str(ev.get("kind", "")) == "sfx" and not bool(ev.get("played", false)):
			ev["played"] = true
			sounds.event(ev)

func _sync_live_fight_clock() -> void:
	if fight != null and music_bank != null and music_bank.clock != null and fight.song_clock_live and not paused:
		var now_h: float = music_bank.clock.heard_time_now()
		fight.song_heard_time = maxf(fight.song_heard_time, now_h) if (now_h - fight.song_heard_time > -0.08) else now_h

func _unhandled_input(event: InputEvent) -> void:
	if mobile_input.handle_input(self, event):
		return
	if bonus != null:
		if debug_mode and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2:
			if shop.open:
				shop.hide()
				if bonus != null and bonus.phase == "play" and not bonus.paused:
					music_bank.set_paused(false)
			else:
				shop.show("debug", save, trophies)
				if bonus != null and bonus.phase == "play":
					music_bank.set_paused(true)
			return
		if shop.open:
			if event is InputEventMouseButton and event.pressed:
				if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					shop.scroll(-20.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 20.0)
				elif event.button_index == MOUSE_BUTTON_LEFT:
					var at_b: Vector2 = eclat.to_game(event.position)
					shop.handle_click(at_b.x - ArcadeGfx.SIDE, at_b.y, self)
					if not shop.open and bonus != null and bonus.phase == "play" and not bonus.paused:
						music_bank.set_paused(false)
			elif event is InputEventKey and event.pressed and not event.echo:
				shop.handle_key(event.keycode, self)
				if not shop.open and bonus != null and bonus.phase == "play" and not bonus.paused:
					music_bank.set_paused(false)
			return
		bonus.input(self, event)
		return
	if renderer.menu_name_modal and state == "start" and event is InputEventKey:
		if event.pressed:
			_name_key(event)
		return

	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		if maps.open:
			_maps_move(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if shop.open:
			shop.scroll(-20.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 20.0)
			return
	if event is InputEventMouseMotion:
		trophies.wake()
		var at: Vector2 = eclat.to_game(event.position)
		var gx: float = at.x - ArcadeGfx.SIDE
		var gy: float = at.y
		renderer.lamp = Vector2(gx, gy)
		if result.open:
			var rz: String = result.zone(gx, gy) # V3-C03: result button hover
			if rz != result.hot and not rz.is_empty():
				sounds.play("ui_hover")
			result.hot = rz
			return
		if loader.open:
			return
		if maps.open:
			var hz: String = maps.zone(gx, gy) # V3-C03: map select hover
			if hz != maps.hot and not hz.is_empty():
				sounds.play("ui_hover")
			maps.hot = hz
			return
		if shop.open:
			return
		if settings.open:
			_settings_mouse(gx, gy, false)
			return
		if gate.open:
			gate.on_move(gx, gy)
			return
		if state == "chat" and chat != null:
			chat.on_move(gx, gy)
			return
		if paused:
			menu_router.handle_pause_motion(gx, gy)
		elif state == "fight" and fight != null:
			if fight.extra_rush and fight.falling:
				renderer.fail_hot = renderer.fail_zone(gx, gy)
			else:
				fight.mouse(gy, gx if fight.turned > 0.0 else 200.0 + (gx - 200.0) / PongArenaRenderer.WIDE)
				if fight.song_clock_live and music_bank.clock != null and fight.ai_id == "mapper" and fight.cheats.has("mapper"):
					var mc: MapperCheat = fight.cheats.mapper
					if mc.is_rx_active():
						mc.rx_motion(fight, music_bank.clock.heard_time_now())
		elif state == "end" and fight != null and fight.boss and fight.outcome == "lose":
			renderer.end_hot = renderer.end_zone(gx, gy)
		elif state == "start":
			_set_hot(menu_router.menu_zone(gx, gy, true))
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
		if loader.open:
			return
		if result.open:
			var r_act: String = result.zone(gx, gy)
			if not r_act.is_empty():
				sounds.play("ui_click") # V3-C03: result button click
				_result_done(r_act)
			return
		if maps.open:
			_maps_do(maps.zone(gx, gy))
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
		if gate.open:
			gate.on_click(gx, gy)
			for sfx_k in gate.pending_sfx:
				sounds.play(sfx_k)
			gate.pending_sfx.clear()
			return
		if state == "chat" and chat != null:
			chat.on_click(gx, gy)
			return
		if paused:
			menu_router.handle_pause_click(gx, gy)
		elif state == "start":
			save.stats["click"] = int(save.stats.get("click", 0)) + 1
			var z: String = _menu_zone(gx, gy)
			if reworks.opened or not z.is_empty() or renderer.menu_info_modal or renderer.menu_show_modal or renderer.menu_extra_modal or renderer.menu_extra_rules or renderer.menu_map_modal:
				_handle_menu_click(z)
		elif state == "fight" and fight != null and fight.extra_rush and fight.falling:
			var fz: String = renderer.fail_zone(gx, gy)
			if fz == "retry":
				sounds.play("start")
				renderer.fail_hot = ""
				fight.end_t = 1.0
				fight.resume_after_death()
				mode_launcher.consume_retry_transition()
			elif fz == "other_map":
				sounds.play("move")
				renderer.fail_hot = ""
				_swap_after_loss()
			elif fz == "quit":
				sounds.play("move")
				renderer.fail_hot = ""
				return_to_menu()
		elif state == "end" and fight != null and fight.boss and fight.outcome == "lose":
			var ez: String = renderer.end_zone(gx, gy)
			if ez == "retry":
				sounds.play("start")
				_restart_from_gameover((renderer.end_boxes()["retry"] as Rect2).get_center())
			elif ez == "other_map":
				sounds.play("move")
				_open_end_map_select()
			elif ez == "menu":
				return_to_menu()
		elif state == "fight" and not fight.boss and not fight.auto and fight.intro > 0.0 and gy > 136.0 and gy < 164.0:
			_step_level(-1 if gx < 200.0 else 1)
		else:
			_action(true)
	elif (event is InputEventKey or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and not event.pressed:
		if state == "fight" and fight != null and fight.cheats.has("mapper"):
			var mc_rel: MapperCheat = fight.cheats["mapper"]
			if not mc_rel.mods.has("tape") and not transition.blocks_gameplay():
				_sync_live_fight_clock()
			if mc_rel.mods.has("tape") or transition.blocks_gameplay():
				pass
			elif not mc_rel.is_manual_song():
				mc_rel.release_slider(fight, event.keycode if event is InputEventKey else MOUSE_BUTTON_LEFT)
			elif event is InputEventKey and mc_rel.is_manual_song():
				if event.keycode == save.osu_key_1:
					mc_rel.on_manual_key(fight, 0, false)
				elif event.keycode == save.osu_key_2:
					mc_rel.on_manual_key(fight, 1, false)
				elif event.keycode == KEY_SPACE:
					mc_rel.on_manual_key(fight, 2, false)
	elif event is InputEventKey and event.pressed and not event.echo:
		if state == "chat" and chat != null and chat.awaiting_keys:
			if chat.on_key_bind(event.keycode):
				return
		if settings.open and settings.binding_slot > 0:
			_settings_key(event.keycode)
			return
		# Mapper bindings take precedence over shortcuts during both Pong and manual passages.
		if state == "fight" and fight != null and not paused and not shop.open and not settings.open and not maps.open and not loader.open and not result.open and not transition.blocks_gameplay() and not fight.falling and not fight.over and fight.ai_id == "mapper" and fight.cheats.has("mapper"):
			var mc_tap: MapperCheat = fight.cheats["mapper"]
			if mc_tap.mods.has("tape"):
				return
			if not mc_tap.is_manual_song():
				# Intentional (owner, 2026-12-29): Stage 20 uses its 2 dedicated keys (osu_key_1/osu_key_2); regular osu! maps (Maps 1-19) use only the 1 configurable button (osu_key_pong) so S20's 2 keys never conflict elsewhere.
				var ok_pong_key: bool = (event.keycode in [save.osu_key_1, save.osu_key_2, KEY_SPACE, KEY_ENTER]) if fight._s20_active() else (event.keycode in [save.osu_key_pong, KEY_SPACE, KEY_ENTER])
				if ok_pong_key:
					_action(false, event.keycode)
					return
			if mc_tap.is_manual_song():
				var man_slot: int = 0 if event.keycode == save.osu_key_1 else (1 if event.keycode == save.osu_key_2 else (2 if event.keycode == KEY_SPACE else -1))
				if man_slot >= 0:
					_sync_live_fight_clock()
					mc_tap.on_manual_key(fight, man_slot, true)
					_flush_instant_fight_sfx()
					return
		var ktok: String = "Up" if event.keycode == KEY_UP else ("Down" if event.keycode == KEY_DOWN else ("Left" if event.keycode == KEY_LEFT else ("Right" if event.keycode == KEY_RIGHT else (char(event.unicode).to_lower() if event.unicode >= 32 and event.unicode < 127 else ""))))
		if not ktok.is_empty():
			trophies.on_key_token(ktok)
		if (maps.open or loader.open or result.open) and event.keycode not in [KEY_F, KEY_F11, KEY_M, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
			if maps.open:
				_maps_key(event.keycode)
			elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				if result.open:
					_result_done("retry" if result.failed else "play")
			elif event.keycode == KEY_ESCAPE and result.open and result.failed:
				_result_done("other" if result.can_other else "retry")
			return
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
			save.set_graphics("NORMAL" if light_mode else "LEGER")
			light_mode = save.light_mode
			max_light = save.max_light
			save.write_save()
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
		if gate.open:
			if event.keycode == KEY_ESCAPE:
				gate.hide()
				sounds.play("move")
			elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				gate.on_space()
				for sfx_k in gate.pending_sfx:
					sounds.play(sfx_k)
				gate.pending_sfx.clear()
			return
		if paused:
			menu_router.handle_pause_key(event.keycode)
			return
		if state == "start" and reworks.opened:
			if event.keycode == KEY_ESCAPE:
				reworks.opened = false
			elif event.keycode >= KEY_1 and event.keycode < KEY_1 + mini(9, ReworkRoster.SCENES.size()):
				_handle_menu_click(ReworkRoster.SCENES.keys()[event.keycode - KEY_1])
			return
		if event.keycode == KEY_ESCAPE:
			if state == "start":
				if renderer.menu_map_modal:
					close_map_help()
				elif renderer.menu_extra_rules:
					renderer.menu_extra_rules = false
				elif renderer.menu_extra_modal:
					renderer.menu_extra_modal = false
				elif renderer.menu_show_modal:
					renderer.menu_show_modal = false
				else:
					_open_pause()
			elif state == "chat":
				if chat == null or not chat.locked or chat.is_full():
					return_to_menu()
			elif state == "end":
				return_to_menu()
			elif state == "fight" and fight != null and (fight.is_animation_locked() or transition.blocks_gameplay()):
				return
			elif state == "fight" and fight != null and fight.falling:
				# V2-B03: ESC on any boss death screen (Extra or Overdrive) returns directly to menu.
				renderer.fail_hot = ""
				return_to_menu()
			else:
				_open_pause()
			return
		if state == "start":
			menu_router.handle_menu_key(event.keycode)
		else:
			if state in ["fight", "end"] and not fight.boss and (fight.intro > 0.0 or state == "end") and event.keycode in [KEY_LEFT, KEY_RIGHT]:
				_step_level(1 if event.keycode == KEY_RIGHT else -1)
			elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or (state == "fight" and event.keycode == save.osu_key_pong):
				_action(false, event.keycode)
			elif event.keycode == KEY_L:
				_toggle_language()
