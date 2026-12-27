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
var debug_app: bool = false # the debug app never resumes the real run: it was stuck on the saved boss at every launch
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
	_sync_menu_ui()
	if save.fullscreen:
		_set_fullscreen(true)
	music_bank.play_song("chainsaw")
	if not save.name_known:
		ask_name()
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
	if MapPack.needs_update():
		_note("NOUVEAU .ZIP DISPO : RETELECHARGE-LE")

# The maps of Mapperatorinator: the .zip of the owner dropped on the window, or chosen from its window. The right one starts the boss.
func _on_files_dropped(files: PackedStringArray) -> void:
	for f in files:
		if f.get_extension().to_lower() == "zip":
			take_map(f)
			return
	if not files.is_empty() and state == "start":
		_note("IL FAUT LE .ZIP DU JEU")

func take_map(path: String) -> void:
	var wrong: String = MapPack.install(path)
	if not wrong.is_empty():
		_note(wrong)
		sounds.play("couac")
		return
	maps.warm(true)
	if maps.open and maps_in_run: # in the middle of a run: it joins the list, the run goes on
		maps.refresh()
		_maps_picked()
		return
	if state != "start":
		return_to_menu()
	renderer.menu_show_modal = false
	renderer.menu_map_modal = false
	save.beatmap = MapPack.last
	if _test_waits:
		_test_waits = false
		start_test()
	elif save.name_known:
		open_maps(MapPack.last) # he picks his map there
	else:
		_use_map(MapPack.last)
	_note("MAPPERATORINATOR DEBLOQUE !")
	sounds.play("start")

var maps := MapSelect.new()
var loader := MapLoader.new()
var result := MapResult.new()

func _loading() -> void:
	maps.open = false # keep done until the new map starts
	loader.show(MapPack.info(), maps._tex(MapPack.current), music_bank.sample_time())
	_floor_now()

func _result_done() -> void:
	if result.age < 0.4:
		return
	result.open = false
	music_bank.set_paused(false)
	if result.next:
		_next_map()


func _map_picture() -> void: # each layer of the picture keeps its own images
	if not maps.floors.has(MapPack.current):
		maps.warm()
	for layer in [renderer.main_gfx, renderer.hud_gfx]:
		layer.imgs["bg-mapper"] = maps.floors.get(MapPack.current)

func _use_map(key: String) -> void:
	MapPack.select(key)
	_floor_late = not maps.covers() # the arena that still shows keeps its own picture
	if not _floor_late:
		_map_picture()
	music_bank.forget("move")
	if maps.done.is_empty(): # the second map of a match is not his choice
		save.beatmap = MapPack.current
		save.write_save()

var _floor_late: bool = false
func _floor_now() -> void:
	if _floor_late:
		_floor_late = false
		_map_picture()
		renderer.clear_juice() # nothing runs under the maps: the last glitch of the match would stay on them

# Intentional (owner, 2026-12-26): after the RELAX of the first map, back to the choice of the maps, and another one is compulsory.
func _map_waits() -> bool:
	return fight.ai_id == "mapper" and fight.song_name == "move" and not fight.map_switched and MapPack.list().size() > 1

func _next_map() -> void:
	maps_in_run = true
	maps.show_next(MapPack.current)
	_maps_picked()

const REFERENCE: String = "make-a-move" # Intentional (owner): Make a Move is the reference, always proposed first

func _propose(key: String = REFERENCE) -> void:
	if key != MapPack.current and MapPack.list().has(key):
		_use_map(key)

func open_maps(key: String = REFERENCE) -> void:
	if state != "start":
		return_to_menu()
	shop.hide()
	_shop_was = false
	maps_in_run = false
	_propose(key)
	maps.show()
	_maps_picked()

# Intentional (owner, 2026-12-26), the order of an OVERDRIVE with Mapperatorinator: chat, OVERDRIVE scene, presentation of the boss,
# choice of the map, match. The same in the middle of a run, without the chat and the scene. Asked once per arrival, never after a death.
var maps_in_run: bool = false
var _song_asked: String = ""
var _song_bar: int = 0
var _song_wait: float = 0.0

# The card of the boss stays up to the end of the bar, then the maps slide over it, on the first beat of the next one.
# The arena never shows in between, and the same song goes on: nothing is started again.
func _ask_song(delta: float) -> void:
	if fight == null or fight.ai_id != "mapper" or fight.song_name != "move" or (fight.beta and not fight.tryout) or fight.trial or fight.over:
		return
	var here: String = "%d %d" % [fight.get_instance_id(), fight.boss_round]
	if here != _song_asked:
		_song_asked = here
		_song_wait = 0.0
		fight.await_song = MapPack.ready()
	if not fight.await_song or fight.building:
		return
	var bar: int = floori((fight.song_time - fight.drop_time) / (4.0 * float(MapPack.info()["beat"])) + 0.0001)
	if fight.intro > OverdriveFight.CARD_UP:
		_song_bar = bar
		return
	_song_wait += delta
	if bar == _song_bar and _song_wait < 1.6: # a stuck sound card does not hold the run
		return
	fight.await_song = false
	maps_in_run = true
	if MapPack.list().size() == 1:
		_loading()
		return
	maps.show()
	maps.from_card = true

func _song_picked() -> void:
	var from_menu: bool = not maps_in_run
	maps_in_run = false
	_floor_now()
	var second: bool = not maps.done.is_empty()
	maps.hide()
	if from_menu:
		start_overdrive_run(false, "mapper")
		fight.intro = 0.0
		fight.soon = 0.0
		fight.soon_ids.clear()
		fight.cheats["mapper"].first_map(fight)
		fight.take_events()
		renderer.reset_interpolation()
		return
	if second:
		fight.next_song()
	else:
		fight.start_with_song()
		fight.soon = 0.0
		fight.soon_ids.clear()
		fight.cheats["mapper"].first_map(fight)
	fight.take_events()
	renderer.reset_interpolation()
	music_bank.play_song(fight.song_name, fight.song_from, true)
	clock = music_bank.clock

# It goes out on a beat of the song that plays, half a second at the least.
func _leave_maps(after: Callable) -> void:
	var beat: float = float(MapPack.info()["beat"])
	var at: float = music_bank.sample_time() - MusicBank.cue("move") + 0.4
	maps.leave(after, 0.4 + ceilf(at / beat) * beat - at)

func close_maps() -> void:
	if maps_in_run:
		_leave_maps(_loading)
	else:
		maps.leave(_maps_closed)

func _maps_closed() -> void:
	maps.hide()
	music_bank.play_song("chainsaw")
	sounds.play("move")

# The map under the selection is the chosen one: its drop plays at once.
func _maps_picked() -> void:
	if maps.maps.is_empty():
		return
	_use_map(maps.maps[maps.at])
	music_bank.play_song("move", MusicBank.cue("move"), true)

func _maps_do(z: String) -> void:
	match z:
		"back":
			close_maps()
		"add":
			ask_map()
		"random":
			if maps.done.is_empty() and maps.maps.size() > 1:
				maps.move((maps.at + randi_range(1, maps.maps.size() - 1)) % maps.maps.size() - maps.at)
				sounds.play("move")
				_maps_picked()
		"play":
			if maps.maps.is_empty() or maps.leaving >= 0.0:
				return
			sounds.play("start")
			_leave_maps(_loading)
		_:
			if z.begins_with("map"):
				var i: int = int(z.trim_prefix("map"))
				if maps.maps[i] == maps.done:
					sounds.play("couac")
				elif i == maps.at:
					_maps_do("play")
				elif maps.move(i - maps.at):
					sounds.play("move")
					_maps_picked()

func _maps_move(by: int) -> void:
	if maps.leaving < 0.0 and maps.move(by):
		sounds.play("move")
		_maps_picked()

func _maps_key(key: int) -> void:
	if key == KEY_ESCAPE:
		close_maps()
	elif key in [KEY_UP, KEY_LEFT, KEY_W, KEY_Z]:
		_maps_move(-1)
	elif key in [KEY_DOWN, KEY_RIGHT, KEY_S]:
		_maps_move(1)
	elif key == KEY_F2:
		_maps_do("random")
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_maps_do("play")

# The button of the shop: the page opens, and the game shows what to do with the file.
func get_map() -> void:
	_test_waits = false
	if state == "start":
		shop.hide()
		renderer.menu_map_modal = true
		if GameUpdater.own_build() and MapPack.ready():
			MapPack.try_as_player(true)
	_open_map_page()

func _open_map_page() -> void:
	if not MapPack.LINK.is_empty() and DisplayServer.get_name() != "headless" and not OS.has_environment("PONG_TEST"):
		OS.shell_open(MapPack.LINK)

func close_map_help() -> void:
	_test_waits = false
	renderer.menu_map_modal = false
	if MapPack.asking:
		MapPack.try_as_player(false)

func ask_map() -> void:
	_note("GLISSE LE .ZIP SUR LE JEU")
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("Pong Overdrive (.zip)", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.zip"],
			func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
				if ok and not paths.is_empty():
					take_map.call_deferred(paths[0]))

func _toggle_auto_update() -> void:
	save.auto_update = not save.auto_update
	save.write_save()
	updater.set_auto(save.auto_update)
	sounds.play("move")
	if GameUpdater.own_build(): # the public game does not have all his bosses
		_note("TA VERSION PERSO N'EST JAMAIS REMPLACEE")
	elif save.auto_update:
		_note("LES MISES A JOUR S'INSTALLENT TOUTES SEULES")

func _note(text: String) -> void:
	renderer.volume_note_t = 4.0
	renderer.volume_note_text = text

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
	renderer.menu_seen_overdrive = bool(save.secret["seen"]) or bool(save.secret["ready"])
	renderer.menu_won_overdrive = bool(save.secret["won"])
	renderer.menu_pro_won = bool(save.secret["pro"])
	renderer.menu_been = save.has_been_overdrive()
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
	_end_test()
	var lv: int = level_idx if level_idx >= 0 else save.pong_level
	fight = OverdriveFight.new(_next_seed(seed_override), false)
	fight.save_data = save
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.setup_normal(lv, opponent_id)
	save.stats["play"] = int(save.stats.get("play", 0)) + 1
	save.write_save()
	_begin_match("pong", 0.0)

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
	if fight.intro <= 0.0:
		_teto_left.clear()
		if not sounds.voice_name.contains("/good") and not sounds.voice_name.contains("/bad"):
			sounds.hush(delta)
	var here: String = "%d %d" % [fight.get_instance_id(), fight.boss_round]
	if here != _teto_round:
		_teto_round = here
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

# Presentation mode (debug menu): the chat of the AIs, then the real OVERDRIVE button, then the boss chosen by the owner as number 1.
var show_first: String = ""

func start_overdrive_run(is_pro: bool = false, beta_boss_id: String = "", seed_override: int = -1, tryout: bool = false) -> void:
	_end_test()
	if tryout:
		_kept = {"fact": trophies.fact.duplicate(true), "stats": save.stats.duplicate(true)}
		trophies.off = true
	if MapPack.current != save.beatmap and MapPack.list().has(save.beatmap): # the last match ended on its second map
		_use_map(save.beatmap)
	if beta_boss_id.is_empty() or tryout:
		_propose()
		maps.warm()
	fight = OverdriveFight.new(_next_seed(seed_override), true)
	fight.locale = locale
	fight.god_mode = shop.dbg_god
	fight.forced_variant = forced_variant
	fight.forced_revival = forced_revival
	fight.own_course = debug_app or not show_first.is_empty()
	fight.first_boss = show_first
	fight.tryout = tryout
	fight.setup_run(save, is_pro, beta_boss_id)
	if beta_boss_id.is_empty(): # a test changes nothing in the save, and the chat of level 5 still waits for him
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
	_end_test()
	var first: bool = not bool(save.secret["seen"]) or not show_first.is_empty()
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

# PRESENTATION: the whole chat, the OVERDRIVE scene, then the boss he picked.
func start_show(boss_id: String) -> void:
	if boss_id == "mapper" and not MapPack.ready():
		renderer.menu_map_modal = true
		return
	show_first = boss_id
	if renderer.show_no_chat: # Intentional (owner): the box OVERDRIVE, straight to the scene
		renderer.crash_from = PongArenaRenderer.SHOW_BOX.get_center()
		start_overdrive_run()
		return
	start_chat(false)

# TEST (owner, 2026-12-26): one click on the menu and OVERDRIVE starts, no chat, no red button, then the same way as a real run. Free, and nothing is earned.
var _kept: Dictionary = {} # what the player had before a test: the match counts for no trophy, now or later
func _end_test() -> void:
	if _kept.is_empty():
		return
	trophies.fact = _kept["fact"]
	save.stats = _kept["stats"]
	trophies.off = debug_app
	_kept = {}

var _test_waits: bool = false # his maps are missing: the test starts as soon as the .zip is there
func start_test(from: String = "test") -> void:
	if not MapPack.ready():
		_test_waits = true
		renderer.menu_map_modal = true
		return
	show_first = ""
	renderer.crash_from = renderer.menu_boxes().get(from, Rect2(200.0, 120.0, 0.0, 0.0)).get_center()
	start_overdrive_run(false, "mapper", -1, true)

func debug_launch_boss(boss_id: String) -> void:
	if boss_id == "mapper" and not MapPack.ready():
		shop.hide()
		renderer.menu_map_modal = true
		return
	show_first = boss_id if shop.dbg_show else ""
	if shop.dbg_show:
		start_chat(false)
		return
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
	if shop.dbg_tube >= 0:
		fight.suno_tk = shop.dbg_tube
	fight.enter_round(place)
	if shop.dbg_fast:
		fight.dropped = true
		fight.rest = 0.6
	if shop.dbg_rage:
		fight.score[0] = fight.limit(0) - OverdriveFight.PHASE_AT
		fight.life[1] = float(OverdriveFight.PHASE_AT) / float(fight.limit(0))
	_debug_choices()
	_begin_match(fight.song_name, fight.song_from)

# What the debug menu forces, on the fight that is running. Called at launch and at each click: a choice works at once, and RND frees the boss.
func _debug_choices() -> void:
	if fight == null or not fight.trial:
		return
	if fight.cheats.has("mapper"):
		fight.cheats["mapper"].only = shop.dbg_mapper_only
		fight.cheats["mapper"].force = shop.dbg_mapper_force
	if fight.cheats.has("suno"):
		fight.cheats["suno"].force = shop.dbg_suno_force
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
			fight.score[0] = maxi(fight.score[0], fight.limit(0) - OverdriveFight.PHASE_AT)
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
		"maps": open_maps()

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
	if loader.open or result.open:
		loader.open = false
		result.open = false
		maps.hide()
		maps_in_run = false
		music_bank.loader_fade = 1.0
		music_bank.set_paused(false)
	_end_test()
	if fight != null and not fight.over and not fight.auto and fight.score[0] < fight.score[1]:
		trophies.fact["quit"] = true
	_pay_fight_coins()
	show_first = ""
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
	var menu_lbl: String = ("SUR ? REPRISE AU BOSS %d" % (save.course_at + 1) if save.course_at > 0 and not debug_app else "SUR ? TOUT SERA PERDU") if pause_sure == "menu" else ("ABANDONNER LA COURSE" if is_run else "MENU")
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

func _change_graphics(id: String, dir: int) -> void:
	if id == "preset":
		var all: Array[String] = ["LEGER", "NORMAL", "MAX"]
		var i: int = all.find(save.graphics())
		save.set_graphics(all[posmod(i + (dir if dir != 0 else 1), 3)] if i >= 0 else "NORMAL")
	else:
		save.change_effect(id, dir)
	light_mode = save.light_mode
	max_light = save.max_light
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
		"effects": settings.turn(true)
		"effects_back": settings.turn(false)
		"preset", "pulse", "shake", "glow", "floor", "rays": _change_graphics(id, dir)
		"bubbles":
			save.bubbles = not save.bubbles
			save.write_save()
		"smash":
			save.click_smash = not save.click_smash
			save.write_save()
		"lang": _toggle_language()
		"voice": _next_voice()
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
	if key == KEY_ESCAPE and settings.effects:
		_settings_action("effects_back")
	elif key == KEY_ESCAPE or key == KEY_R:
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
	music_bank.muffled = result.open or (fight != null and (fight.falling or (state == "end" and not fight.boss)))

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
					if not debug_app:
						save.clear_course()
					start_overdrive_run(fight.pro, fight.ai_id if fight.beta else "", -1, fight.tryout)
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
	if state != "fight" or fight == null or maps.open or loader.open or result.open or shop.open or settings.open or (paused and pause_count <= 0.0):
		return false
	return fight.boss or fight.intro <= 0.0 # before a normal match, the level is chosen with the mouse

func _process(delta: float) -> void:
	_sync_music()
	updater.on_menu = state == "start"
	var hand: bool = not maps.hot.is_empty() if maps.open else state == "start" and not renderer.menu_hot.is_empty() and not shop.open and not settings.open
	if result.open:
		hand = result.hot
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hand else Input.CURSOR_ARROW)
	var pointer: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if pointer_hidden() else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != pointer:
		Input.mouse_mode = pointer
	eclat.set_glow_enabled(save.fx_glow and not light_mode)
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
		eclat.set_view(view_k, Vector4(0.0, 0.0, 1.0, 0.0) if paused or light_mode or loader.open or result.open else renderer.box_move())
		eclat.sync_scene_resolution(DisplayServer.window_get_size(), part)
	if not renderer.on_stage(): # a trophy waits for the end of the crash and of the entrance
		trophies.step_toasts(delta)
	_teto_welcome(delta)
	var live_play: bool = not (result.open or loader.open) and state == "fight" and fight != null and not fight.auto and not fight.over and not paused and not shop.open and fight.intro <= 0.0
	trophies.tick(delta, save, live_play, ShopOverlay.cartes(), sounds)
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
	elif maps.open:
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
	elif state == "fight" and fight != null and not (maps.open or loader.open or result.open):
		fight.song_time = music_bank.sample_time()
		fight.song_clock_live = music_bank.current_song == fight.song_name and music_bank.player.playing and not music_bank.muted and not music_bank.player.stream_paused
		fight.song_heard_time = music_bank.clock.heard_time() if music_bank.clock != null else fight.song_time
		fight.song_lag = music_bank.clock.avg_latency if music_bank.clock != null else 0.0
		# A freeze of the machine must not make the balls jump (the web caps it too).
		fixed.advance(renderer.game_delta(minf(delta, 0.05)), fight, renderer.snapshot_before_step)
		renderer.interp_alpha = fixed.alpha()
		trophies.watch(fight, minf(delta, 0.05))
		_teto(delta)
		_ask_song(delta)
		for ev in fight.take_events():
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
				result.show(ed, MapPack.info(), maps._tex(MapPack.current), fight.map_after)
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
			sounds.place = fight.ai_id if fight != null and fight.boss else ""
			sounds.event(ev)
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

# A click just beside a button still counts.
func _menu_zone(gx: float, gy: float) -> String:
	for off in [Vector2.ZERO, Vector2(0, -4), Vector2(0, 4), Vector2(-4, 0), Vector2(4, 0)]:
		var z: String = _menu_zone_at(gx + off.x, gy + off.y)
		if not z.is_empty():
			return z
	return ""

func _menu_zone_at(gx: float, gy: float) -> String:
	if renderer.menu_map_modal:
		if PongArenaRenderer.MAP_GET.has_point(Vector2(gx, gy)):
			return "map-get"
		return "map-pick" if PongArenaRenderer.MAP_PICK.has_point(Vector2(gx, gy)) else ""
	var at := Vector2(gx, gy)
	var boxes: Dictionary = renderer.show_boxes() if renderer.menu_show_modal else renderer.menu_boxes()
	for z in boxes:
		if boxes[z].has_point(at) and z != "locked" and not (z.begins_with("level") and int(z.trim_prefix("level")) > save.top_level()):
			return z
	return ""

func _handle_menu_click(z: String) -> void:
	if renderer.menu_map_modal:
		if z == "map-pick":
			ask_map()
		elif z == "map-get":
			_open_map_page()
		else:
			close_map_help()
		return
	if renderer.menu_info_modal:
		renderer.menu_info_modal = false
		return
	if renderer.menu_show_modal:
		if z == "no-chat":
			renderer.show_no_chat = not renderer.show_no_chat
			return
		renderer.menu_show_modal = false
		if z.begins_with("show-"):
			start_show(z.trim_prefix("show-"))
		return
	if z == "show":
		renderer.menu_show_modal = true
	elif z == "test":
		start_test()
	elif z == "getmap":
		if MapPack.ready() and not MapPack.needs_update():
			start_test("getmap")
		else:
			get_map()
	elif z == "play":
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
	elif z == "auto":
		_toggle_auto_update()
	elif z == "wins":
		shop.show("succes", save, trophies)
	elif z == "settings":
		settings.show(true)
	elif z.begins_with("level"):
		save.set_level(int(z.trim_prefix("level")))
		_sync_menu_ui()
		sounds.play("hit", 0)

# Intentional (owner, 2026-12-26): only the space bar smashes, or the click too for who asks it in the settings (SMASH).
# A click still answers the screens (death, end, chat).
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
		elif not by_click or save.click_smash:
			if music_bank.clock != null and fight.song_clock_live:
				fight.song_heard_time = music_bank.clock.heard_time_now()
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
			result.hot = result.zone(gx, gy)
			return
		if loader.open:
			return
		if maps.open:
			maps.hot = maps.zone(gx, gy)
			return
		if shop.open:
			return
		if settings.open:
			_settings_mouse(gx, gy, false)
			return
		if paused:
			if pause_count > 0.0:
				return
			var idx: int = int(floor((gy - 90.0) / 20.0))
			if idx != pause_at and gx >= 72.0 and gx <= 328.0 and idx >= 0 and idx < renderer.pause_items.size():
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
		if loader.open:
			return
		if result.open:
			if result.zone(gx, gy):
				_result_done()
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
		if state == "chat" and chat != null:
			chat.on_click(gx, gy)
			return
		if paused:
			if pause_count > 0.0:
				return
			var idx: int = int(floor((gy - 90.0) / 20.0))
			if gx >= 72.0 and gx <= 328.0 and idx >= 0 and idx < renderer.pause_items.size():
				pause_at = idx
				_trigger_pause_item(idx)
		elif state == "start":
			save.stats["click"] = int(save.stats.get("click", 0)) + 1
			var z: String = _menu_zone(gx, gy)
			if not z.is_empty() or renderer.menu_info_modal or renderer.menu_show_modal or renderer.menu_map_modal:
				_handle_menu_click(z)
		elif state == "fight" and not fight.boss and not fight.auto and fight.intro > 0.0 and gy > 136.0 and gy < 164.0:
			_step_level(-1 if gx < 200.0 else 1)
		else:
			_action(true)
	elif event is InputEventKey and event.pressed and not event.echo:
		var ktok: String = "Up" if event.keycode == KEY_UP else ("Down" if event.keycode == KEY_DOWN else ("Left" if event.keycode == KEY_LEFT else ("Right" if event.keycode == KEY_RIGHT else (char(event.unicode).to_lower() if event.unicode >= 32 and event.unicode < 127 else ""))))
		if not ktok.is_empty():
			trophies.on_key_token(ktok)
		if (maps.open or loader.open or result.open) and event.keycode not in [KEY_F, KEY_F11, KEY_M, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
			if maps.open:
				_maps_key(event.keycode)
			elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
				if result.open:
					_result_done()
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
			if state == "start":
				if renderer.menu_map_modal:
					close_map_help()
				elif renderer.menu_show_modal:
					renderer.menu_show_modal = false
				else:
					_open_pause()
			elif state == "end" or state == "chat":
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
			elif event.keycode == KEY_T and renderer.menu_boxes().has("test"):
				start_test()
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
			elif event.keycode == KEY_J:
				_toggle_auto_update()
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
