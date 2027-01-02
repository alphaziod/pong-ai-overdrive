class_name MenuRouter
extends RefCounted

## Handles main-menu hit-testing, clicks, keyboard shortcuts, modals (map-pack,
## credits, player name), pause menu lifecycle, and settings navigation.
## Keeps `main.gd` focused on top-level engine lifecycle while delegating all
## match/mode creation to `ModeLauncher`.

const Layout = preload("../renderer/menu_layout.gd")

## Pixel tolerance around menu buttons so near-edge clicks still register.
const MENU_CLICK_TOLERANCE_PX: float = 4.0

## Countdown duration in seconds when resuming from an in-match pause.
const PAUSE_RESUME_COUNTDOWN_SEC: float = 0.9

## Toast notification durations (seconds) for status notes vs quick volume/offset nudges.
const NOTE_DEFAULT_DUR_SEC: float = 4.0
const NOTE_QUICK_DUR_SEC: float = 1.4

## Audio volume / offset adjustment increments and bounds.
const VOLUME_STEP_PCT: int = 5
const AUDIO_OFFSET_STEP_MS: int = 5
const AUDIO_OFFSET_MIN_MS: int = -200
const AUDIO_OFFSET_MAX_MS: int = 200

## Maximum character length accepted for the player's arcade pseudo.
const PLAYER_NAME_MAX_LEN: int = 14

var game: Node

func _init(p_game: Node) -> void:
	assert(p_game != null, "MenuRouter requires a valid main game node")
	game = p_game

func sync_menu_ui() -> void:
	var r: PongArenaRenderer = game.renderer
	var s: SaveData = game.save
	# Keep scene preloads out of the renderer. Rework arenas depend on it.
	r.menu_refits = ReworkRoster.SCENES.keys()
	# Directory scans belong on menu entry and import, never in mouse motion.
	r.menu_map_ready = MapPack.ready()
	r.menu_map_update = MapPack.needs_update()
	r.menu_cards = ShopOverlay.AlbumView.owned_count(s, ShopOverlay.cartes())
	r.menu_level = s.pong_level
	r.menu_top_level = s.top_level()
	r.menu_coins = s.coins
	r.menu_wins = game.trophies.done_count(s)
	r.menu_seen_overdrive = bool(s.secret["seen"]) or bool(s.secret["ready"])
	r.menu_won_overdrive = bool(s.secret["won"])
	r.menu_pro_won = bool(s.secret["pro"])
	r.menu_won_extra = bool(s.secret.get("extra", false))
	r.menu_been = s.has_been_overdrive()
	r.player_name = s.player_name
	if r.menu_tile not in Layout.ribbon(r):
		r.menu_tile = "play"
	if not r.menu_boxes().has(r.menu_focus):
		r.menu_focus = r.menu_tile

func note(text: String) -> void:
	game.renderer.volume_note_t = NOTE_DEFAULT_DUR_SEC
	game.renderer.volume_note_text = text

func _focus(zone: String) -> void:
	var r: PongArenaRenderer = game.renderer
	if zone == "hero":
		r.menu_focus = r.menu_tile
	elif zone in Layout.SYSTEM:
		r.menu_focus = zone
	elif zone in Layout.ribbon(r):
		r.menu_tile = zone
		r.menu_focus = zone

func set_hot(zone: String) -> void:
	if not zone.is_empty() and not game.renderer.menu_name_modal and not game.renderer.menu_info_modal:
		_focus(zone)
	# A lock explains itself on hover without advertising a clickable cursor.
	if zone == "locked":
		zone = ""
	if zone == game.renderer.menu_hot:
		return
	game.renderer.menu_hot = zone
	if not zone.is_empty():
		game.sounds.play("ui_hover") # V3-C03: menu hover

func menu_zone(gx: float, gy: float, hover := false) -> String:
	return menu_zone_at(gx, gy, MENU_CLICK_TOLERANCE_PX, hover)

func menu_zone_at(gx: float, gy: float, pad := 0.0, hover := false) -> String:
	var r: PongArenaRenderer = game.renderer
	var at := Vector2(gx, gy)
	var boxes: Dictionary
	if r.menu_map_modal:
		boxes = {"map-get": PongArenaRenderer.MAP_GET, "map-pick": PongArenaRenderer.MAP_PICK}
	elif game.reworks.opened:
		boxes = game.reworks.boxes()
	elif r.menu_extra_rules:
		boxes = r.extra_rules_boxes()
	elif r.menu_extra_modal:
		boxes = r.extra_boxes()
	elif r.menu_show_modal:
		boxes = r.show_boxes()
	else:
		boxes = r.menu_boxes()
	# Exact hits win, including disabled levels next to an unlocked neighbour.
	var offsets := [Vector2.ZERO]
	if pad > 0.0:
		offsets.append_array([Vector2(0, -pad), Vector2(0, pad), Vector2(-pad, 0), Vector2(pad, 0)])
	for off in offsets:
		for z in boxes:
			if not boxes[z].has_point(at + off):
				continue
			if (z == "locked" and not hover) or (z.begins_with("level") and int(z.trim_prefix("level")) > game.save.top_level()):
				return ""
			return z
	return ""

func handle_menu_click(z: String) -> void:
	game.sounds.play("ui_click") # V3-C03: menu click
	var r: PongArenaRenderer = game.renderer
	var launcher = game.mode_launcher
	if game.reworks.opened:
		game.reworks.opened = false
		if ReworkRoster.ENABLED and ReworkRoster.SCENES.has(z):
			launcher.start_overdrive_run(false, z, -1, true, false, false, true)
		return
	if r.menu_map_modal:
		if z == "map-pick":
			ask_map()
		elif z == "map-get":
			open_map_page()
		else:
			close_map_help()
		return
	if r.menu_info_modal:
		r.menu_info_modal = false
		return
	if r.menu_extra_rules:
		if z == "extra-accept":
			r.crash_from = r.extra_rules_boxes()["extra-accept"].get_center()
			r.menu_extra_rules = false
			r.menu_extra_modal = false
			launcher.start_extra()
		elif z == "extra-refuse":
			r.menu_extra_rules = false
			game.sounds.play("move")
		return
	if r.menu_extra_modal:
		if z == "extra-mapper":
			_open_mapper_extra()
		elif z == "extra-ultime":
			game.sounds.play("move")
			if bool(game.save.secret.get("extra", false)):
				note("MODE ULTIME (HARD GAMERS) : BIENTOT !")
			else:
				note("BATS MAPPERATORINATOR EXTRA D'ABORD !")
		elif z == "extra-b01":
			if game.Bonus.unlocked(game.save):
				launcher.open_b01_rules()
			else:
				note("BATS SYS_404" if not game.locale.english else "DEFEAT SYS_404")
		elif z == "extra-soon2":
			game.sounds.play("move")
			note("NOUVEAU BOSS EXTRA : BIENTOT !")
		else:
			r.menu_extra_modal = false
			game.sounds.play("move")
		return
	if r.menu_show_modal:
		if z == "no-chat":
			r.show_no_chat = not r.show_no_chat
			return
		r.menu_show_modal = false
		if z.begins_with("show-"):
			launcher.start_show(z.trim_prefix("show-"))
		return
	if z == "hero":
		z = r.menu_tile
	_focus(z)
	if z == "profile":
		ask_name()
	elif z == "show":
		r.menu_show_modal = true
	elif z == "getmap":
		if MapPack.ready() and not MapPack.needs_update():
			_open_mapper_extra()
		else:
			get_map()
	elif z == "play":
		launcher.start_normal_pong()
	elif z == "over":
		launcher.open_overdrive(false)
	elif z == "refit" and ReworkRoster.ENABLED:
		game.reworks.opened = true
	elif z == "pro" and not ReworkRoster.ENABLED:
		launcher.open_overdrive(true)
	elif z == "shop":
		game.shop.show("shop", game.save, game.trophies)
	elif z == "album":
		game.shop.show("album", game.save, game.trophies)
	elif z == "lore":
		game.shop.show("lore", game.save, game.trophies)
	elif z == "update":
		game.updater.click()
	elif z == "extra":
		r.menu_extra_modal = true
		r.menu_hot = "extra-mapper"
		game.sounds.play("move")
	elif z == "wins":
		game.shop.show("succes", game.save, game.trophies)
	elif z == "settings":
		game.settings.show(true)
	elif z.begins_with("level"):
		_focus("play")
		game.save.set_level(int(z.trim_prefix("level")))
		sync_menu_ui()
		game.sounds.play("hit", 0)

func _open_mapper_extra() -> void:
	# Single unified Mapperatorinator entry point (used by both LANCER button and Mode Extra hub):
	# show the rules after the first chat.
	var r: PongArenaRenderer = game.renderer
	if not MapPack.ready():
		r.menu_extra_modal = false
		game.mode_launcher.start_extra()
	elif not bool(game.save.secret.get("mapper_chat", false)):
		game.sounds.play("start")
		game.mode_launcher.start_mapper_chat(true)
	else:
		r.menu_extra_rules = true
		game.sounds.play("move")

func handle_menu_key(keycode: int) -> void:
	var r: PongArenaRenderer = game.renderer
	var launcher = game.mode_launcher
	var s: SaveData = game.save
	# A modal owns confirmation, including when the pointer leaves its buttons.
	if r.menu_extra_rules:
		if keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			handle_menu_click("extra-accept")
		elif keycode == KEY_E:
			r.menu_extra_rules = false
		return
	if r.menu_show_modal or r.menu_map_modal:
		return
	if r.menu_extra_modal:
		var cards := r.extra_boxes().keys()
		var index := maxi(0, cards.find(r.menu_hot))
		if keycode == KEY_E:
			handle_menu_click("extra-back")
		elif keycode in [KEY_ENTER, KEY_KP_ENTER]:
			handle_menu_click(cards[index])
		elif keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			if index == 4:
				index = 2 if keycode == KEY_UP else 0
			elif keycode == KEY_DOWN:
				index = mini(4, index + 2)
			elif keycode == KEY_UP:
				index = index - 2 if index >= 2 else 4
			else:
				index ^= 1
			set_hot(cards[index])
		return
	if keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		var boxes := r.menu_boxes()
		var target := r.menu_focus
		if keycode == KEY_UP:
			if target not in Layout.SYSTEM:
				target = "settings"
		elif keycode == KEY_DOWN:
			target = r.menu_tile
		else:
			var row: Array = Layout.SYSTEM.filter(func(id): return boxes.has(id)) if target in Layout.SYSTEM else Layout.ribbon(r)
			target = row[posmod(row.find(target) + (1 if keycode == KEY_RIGHT else -1), row.size())]
		r.menu_hot = ""
		if target != r.menu_focus:
			_focus(target)
			game.sounds.play("ui_hover")
	elif r.menu_tile == "play" and keycode in [KEY_A, KEY_Q]:
		s.set_level(s.pong_level - 1)
		sync_menu_ui()
	elif r.menu_tile == "play" and keycode == KEY_D:
		s.set_level(s.pong_level + 1)
		sync_menu_ui()
	elif keycode == KEY_O and (s.secret["seen"] or s.secret["ready"]):
		launcher.open_overdrive(false)
	elif keycode == KEY_P and ReworkRoster.ENABLED:
		game.reworks.opened = true
	elif keycode == KEY_P and s.secret["won"]:
		launcher.open_overdrive(true)
	elif keycode == KEY_B:
		game.shop.show("shop", s, game.trophies)
	elif keycode == KEY_C:
		game.shop.show("album", s, game.trophies)
	elif keycode == KEY_H:
		game.shop.show("lore", s, game.trophies)
	elif keycode == KEY_S:
		game.shop.show("succes", s, game.trophies)
	elif keycode == KEY_R:
		game.settings.show(true)
	elif keycode == KEY_U:
		game.updater.click()
	elif keycode == KEY_E:
		handle_menu_click("extra")
	elif keycode == KEY_I:
		r.menu_info_modal = true
	elif keycode == KEY_N:
		ask_name()
	elif keycode == KEY_L:
		toggle_language()
	elif keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if r.menu_focus != "locked" and r.menu_boxes().has(r.menu_focus):
			handle_menu_click(r.menu_focus)

# --- Player name prompt ---

func ask_name() -> void:
	var r: PongArenaRenderer = game.renderer
	r.menu_name_first = not game.save.name_known
	r.menu_name_draft = game.save.player_name if game.save.name_known else ""
	r.menu_name_modal = true
	if game.mobile_input != null:
		game.mobile_input.show_virtual_keyboard(game)

func accept_name() -> void:
	var r: PongArenaRenderer = game.renderer
	var clean: String = r.menu_name_draft.strip_edges()
	game.save.player_name = clean if not clean.is_empty() else "USER"
	game.save.name_known = true
	game.save.write_save()
	r.menu_name_modal = false
	if game.mobile_input != null:
		game.mobile_input.hide_virtual_keyboard()
	sync_menu_ui()
	game.sounds.play("start")

func name_key(event: InputEventKey) -> void:
	var r: PongArenaRenderer = game.renderer
	if event.keycode == KEY_ESCAPE:
		if not r.menu_name_first:
			r.menu_name_modal = false
			if game.mobile_input != null:
				game.mobile_input.hide_virtual_keyboard()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if not event.echo:
			accept_name()
	elif event.keycode == KEY_BACKSPACE:
		r.menu_name_draft = r.menu_name_draft.left(-1)
	elif event.unicode >= 32:
		for ch in ArcadeGfx.plain(char(event.unicode)):
			if ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 -" and r.menu_name_draft.length() < PLAYER_NAME_MAX_LEN:
				r.menu_name_draft += ch

# --- Beatmap .zip drop & helper modal ---

func on_files_dropped(files: PackedStringArray) -> void:
	for f in files:
		if f.get_extension().to_lower() == "zip":
			take_map(f)
			return
	if not files.is_empty() and game.state == "start":
		note("IL FAUT LE .ZIP DU JEU")

func take_map(path: String) -> void:
	var launcher = game.mode_launcher
	launcher.join_s20_preload(false)
	var wrong: String = MapPack.install(path)
	if not wrong.is_empty():
		note(wrong)
		game.sounds.play("couac")
		return
	game.maps.warm(true)
	if game.maps.open and game.maps_in_run: # in the middle of a run: it joins the list, the run goes on
		game.maps.refresh()
		launcher.maps_picked()
		return
	if game.state != "start":
		launcher.return_to_menu()
	game.renderer.menu_show_modal = false
	game.renderer.menu_map_modal = false
	game.save.beatmap = MapPack.last
	sync_menu_ui()
	if game._test_waits:
		game._test_waits = false
		launcher.start_test()
	elif game._extra_waits:
		game._extra_waits = false
		launcher.start_extra()
	elif game.save.name_known:
		launcher.open_maps(MapPack.last) # player picks their map there
	else:
		launcher.use_map(MapPack.last)
	note("MAPPERATORINATOR DEBLOQUE !")
	game.sounds.play("start")

func get_map() -> void:
	game._test_waits = false
	game._extra_waits = false
	if game.state == "start":
		game.shop.hide()
		game.renderer.menu_map_modal = true
		if GameUpdater.own_build() and MapPack.ready():
			MapPack.try_as_player(true)
	open_map_page()

func open_map_page() -> void:
	if not MapPack.LINK.is_empty() and DisplayServer.get_name() != "headless" and not OS.has_environment("PONG_TEST"):
		OS.shell_open(MapPack.LINK)

func close_map_help() -> void:
	game._test_waits = false
	game._extra_waits = false
	game.renderer.menu_map_modal = false
	if MapPack.asking:
		MapPack.try_as_player(false)

func ask_map() -> void:
	note("CHOISIS LE .ZIP DU JEU" if (OS.has_feature("android") or OS.has_feature("mobile")) else "GLISSE LE .ZIP SUR LE JEU")
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show("Pong Overdrive (.zip)", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.zip"],
			func(ok: bool, paths: PackedStringArray, _filter: int) -> void:
				if ok and not paths.is_empty():
					take_map.call_deferred(paths[0]))

# --- Pause menu ---

func build_pause_items() -> Array[Dictionary]:
	if game.state == "start":
		return [{"label": "RESTER", "action": "resume"}, {"label": "REGLAGES", "action": "settings"}, {"label": "QUITTER LE JEU", "action": "quit"}]
	var f: OverdriveFight = game.fight
	var is_run := f != null and f.boss and not (f.s20_standalone or f.beta or f.trial)
	var items: Array[Dictionary] = [{"label": "REPRENDRE", "action": "resume"}]
	var again_lbl := "RECOMMENCER LA COURSE A ZERO" if is_run else "RECOMMENCER"
	if game.pause_sure == "again":
		again_lbl = "SUR ? TOUT SERA PERDU" if f.uses_course_checkpoint() else "SUR ? RECOMMENCER"
	items.append({"label": again_lbl, "action": "again"})
	items.append({"label": "REGLAGES", "action": "settings"})
	var menu_lbl := "ABANDONNER LA COURSE" if is_run else "MENU"
	if game.pause_sure == "menu":
		menu_lbl = "SUR ? RETOUR AU MENU"
		if f.uses_course_checkpoint() and game.save.course_at > 0:
			menu_lbl = "SUR ? REPRISE AU BOSS %d" % (game.save.course_at + 1)
	items.append({"label": menu_lbl, "action": "menu"})
	return items

func sync_pause_ui() -> void:
	var r: PongArenaRenderer = game.renderer
	r.pause_open = game.paused
	r.pause_at = game.pause_at
	r.pause_count = game.pause_count
	var labels: Array[String] = []
	for item in build_pause_items():
		labels.append(str(item["label"]))
	r.pause_items = labels

func open_pause() -> void:
	if game.paused or not (game.state == "start" or (game.state == "fight" and game.fight != null and not game.fight.over)):
		return
	if game.state == "fight" and game.fight != null and game.fight.is_animation_locked():
		return
	game.paused = true
	game.trophies.fact["pause"] = int(game.trophies.fact["pause"]) + 1
	game.pause_at = 0
	game.pause_count = 0.0
	game.pause_sure = ""
	if game.state == "fight":
		game.music_bank.set_paused(true)
	sync_pause_ui()

func close_pause() -> void:
	if not game.paused:
		return
	if game.state == "start":
		game.paused = false
	else:
		game.pause_count = 0.0 if game.pause_count > 0.0 else PAUSE_RESUME_COUNTDOWN_SEC
	sync_pause_ui()

func trigger_pause_item(idx: int) -> void:
	var items: Array[Dictionary] = build_pause_items()
	if idx < 0 or idx >= items.size():
		return
	var act: String = str(items[idx]["action"])
	var is_run: bool = game.fight != null and game.fight.boss
	match act:
		"resume":
			close_pause()
		"again":
			if is_run and game.pause_sure != "again":
				game.pause_sure = "again"
			else:
				game.mode_launcher.restart_match(false)
				return
		"settings":
			game.settings.show(game.state == "start")
		"quit":
			game.save.write_save()
			game.get_tree().quit()
		"menu":
			if is_run and game.pause_sure != "menu":
				game.pause_sure = "menu"
			else:
				game.mode_launcher.return_to_menu()
				return
	sync_pause_ui()

func handle_pause_motion(gx: float, gy: float) -> void:
	if game.pause_count > 0.0:
		return
	var idx: int = int(floor((gy - Layout.PAUSE_ROW_TOP_Y_PX) / Layout.PAUSE_ROW_HEIGHT_PX))
	if idx != game.pause_at and gx >= Layout.PAUSE_PANEL_MIN_X_PX and gx <= Layout.PAUSE_PANEL_MAX_X_PX and idx >= 0 and idx < game.renderer.pause_items.size():
		game.pause_at = idx
		game.pause_sure = "" # only on another line: a trembling mouse used to cancel the confirmation, again and again
		sync_pause_ui()
		game.sounds.play("ui_hover") # V3-C03: pause hover

func handle_pause_click(gx: float, gy: float) -> void:
	if game.pause_count > 0.0:
		return
	var idx: int = int(floor((gy - Layout.PAUSE_ROW_TOP_Y_PX) / Layout.PAUSE_ROW_HEIGHT_PX))
	if gx >= Layout.PAUSE_PANEL_MIN_X_PX and gx <= Layout.PAUSE_PANEL_MAX_X_PX and idx >= 0 and idx < game.renderer.pause_items.size():
		game.pause_at = idx
		game.sounds.play("ui_click") # V3-C03: pause click
		trigger_pause_item(idx)

func handle_pause_key(keycode: int) -> void:
	if game.pause_count > 0.0 and keycode != KEY_ESCAPE:
		return
	if keycode == KEY_ESCAPE:
		close_pause()
	elif keycode == KEY_UP or keycode == KEY_W or keycode == KEY_Z:
		game.pause_at = (game.pause_at - 1 + game.renderer.pause_items.size()) % game.renderer.pause_items.size()
		game.pause_sure = ""
		sync_pause_ui()
	elif keycode == KEY_DOWN or keycode == KEY_S:
		game.pause_at = (game.pause_at + 1) % game.renderer.pause_items.size()
		game.pause_sure = ""
		sync_pause_ui()
	elif keycode == KEY_ENTER or keycode == KEY_SPACE:
		trigger_pause_item(game.pause_at)

# --- Settings & host toggles ---

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	game.save.fullscreen = on
	game.save.write_save()
	if on:
		game.trophies.unlock(game.save, "full", game.sounds)

func toggle_language() -> void:
	game.locale.english = not game.locale.english
	game.save.english = game.locale.english
	game.save.write_save()

func change_graphics(id: String, dir: int) -> void:
	if id == "preset":
		var all: Array[String] = ["LEGER", "NORMAL", "MAX"]
		var i: int = all.find(game.save.graphics())
		game.save.set_graphics(all[posmod(i + (dir if dir != 0 else 1), 3)] if i >= 0 else "NORMAL")
	else:
		game.save.change_effect(id, dir)
	game.light_mode = game.save.light_mode
	game.max_light = game.save.max_light
	game.save.write_save()

func toggle_sound() -> void:
	game.save.sound_off = not game.save.sound_off
	game.save.write_save()
	game.music_bank.muted = game.save.sound_off

func toggle_auto_update() -> void:
	game.save.auto_update = not game.save.auto_update
	game.save.write_save()
	game.updater.set_auto(game.save.auto_update)
	game.sounds.play("move")
	if GameUpdater.own_build(): # the public game does not have all his bosses
		note("TA VERSION PERSO N'EST JAMAIS REMPLACEE")
	elif game.save.auto_update:
		note("LES MISES A JOUR S'INSTALLENT TOUTES SEULES")

func adjust_volume(delta_dir: int) -> void:
	game.save.sound_off = false
	var pct: int = clampi(roundi(game.save.sound_vol * 100.0 / float(VOLUME_STEP_PCT)) * VOLUME_STEP_PCT + delta_dir * VOLUME_STEP_PCT, 0, 100)
	game.save.sound_vol = float(pct) / 100.0
	game.save.write_save()
	game.music_bank.muted = false
	game.music_bank.master_vol = game.save.sound_vol
	game.renderer.volume_note_t = NOTE_QUICK_DUR_SEC
	game.renderer.volume_note_text = "VOLUME %d %%" % pct

func adjust_offset(delta_ms: int) -> void:
	game.save.audio_offset_ms = clampi(game.save.audio_offset_ms + delta_ms, AUDIO_OFFSET_MIN_MS, AUDIO_OFFSET_MAX_MS)
	game.save.write_save()
	game.music_bank.set_offset_ms(float(game.save.audio_offset_ms))
	var sgn: String = "+" if game.save.audio_offset_ms > 0 else ""
	game.renderer.volume_note_t = NOTE_QUICK_DUR_SEC
	game.renderer.volume_note_text = "DECALAGE SON %s%d MS" % [sgn, game.save.audio_offset_ms]

func close_settings() -> void:
	game.settings.hide()
	sync_menu_ui()
	game.sounds.play("move")

func settings_action(id: String, dir: int = 0) -> void:
	var st: SettingsMenu = game.settings
	var launcher = game.mode_launcher
	match id:
		"sound": toggle_sound()
		"volume": adjust_volume(dir if dir != 0 else 1)
		"offset": adjust_offset(AUDIO_OFFSET_STEP_MS * (dir if dir != 0 else 1))
		"full": set_fullscreen(not is_fullscreen())
		"effects": st.turn(true)
		"effects_back": st.turn(false)
		"controls": st.turn_controls(true)
		"controls_back": st.turn_controls(false)
		"osu_page": st.turn_osu(true)
		"osu_back": st.turn_osu(false)
		"preset", "pulse", "shake", "glow", "floor", "rays": change_graphics(id, dir)
		"bubbles":
			game.save.bubbles = not game.save.bubbles
			game.save.write_save()
		"pixels":
			game.save.pixels_nets = not game.save.pixels_nets
			game._apply_pixels()
			game.save.write_save()
		"smash":
			game.save.click_smash = not game.save.click_smash
			game.save.write_save()
		"key_pong":
			st.binding_slot = 3
		"key1":
			st.binding_slot = 1
		"key2":
			st.binding_slot = 2
		"lang": toggle_language()
		"voice": game._next_voice()
		"auto": toggle_auto_update()
		"chats": st.turn_chats(true)
		"chats_back": st.turn_chats(false)
		"chat_intro":
			st.hide()
			game.show_first = ""
			launcher.start_chat(false, true, false, true)
			return
		"chat_mapper":
			st.hide()
			launcher.start_mapper_chat(false)
			return
		"chat_final":
			st.hide()
			launcher.start_final_boss_chat(false)
			return
		"chat_after":
			st.hide()
			launcher.start_chat(true, true, false)
			return
		"chat_pro":
			st.hide()
			launcher.start_chat(true, true, true)
			return
		"name":
			st.hide()
			ask_name()
		"credits": game.renderer.menu_info_modal = true
		"back":
			close_settings()
			return
	game.sounds.play("move")

func settings_mouse(gx: float, gy: float, click: bool) -> void:
	var list: Array[Dictionary] = game.settings.items(game.save, is_fullscreen(), game.debug_mode)
	var i: int = game.settings.row_at(gx, gy, list.size())
	if i < 0:
		return
	if click:
		game.sounds.play("ui_click") # V3-C03: settings click
		game.settings.at = i
		settings_action(str(list[i]["id"]), -1 if gx < SettingsMenu.VALUE_X else 1)
		return
	if i != game.settings.at:
		game.sounds.play("ui_hover") # V3-C03: settings hover
	game.settings.at = i

func settings_key(key: int) -> void:
	var st: SettingsMenu = game.settings
	var s: SaveData = game.save
	if st.binding_slot > 0:
		if key == KEY_ESCAPE:
			st.binding_slot = 0
			game.sounds.play("move")
			return
		if SaveData.is_forbidden_bind(key):
			return
		if st.binding_slot == 3:
			# Intentional (owner, 2026-12-29): single regular-map/Pong key may freely share a key with osu_key_1/osu_key_2 (zero conflict).
			s.osu_key_pong = key
		elif st.binding_slot == 1:
			if key == s.osu_key_2:
				s.osu_key_2 = s.osu_key_1
			s.osu_key_1 = key
		else:
			if key == s.osu_key_1:
				s.osu_key_1 = s.osu_key_2
			s.osu_key_2 = key
		st.binding_slot = 0
		s.write_save()
		game.sounds.play("hit", 0)
		return
	var list: Array[Dictionary] = st.items(s, is_fullscreen(), game.debug_mode)
	if key == KEY_ESCAPE and st.effects:
		settings_action("effects_back")
	elif key == KEY_ESCAPE and st.controls:
		settings_action("controls_back")
	elif key == KEY_ESCAPE and st.osu_page:
		settings_action("osu_back")
	elif key == KEY_ESCAPE and st.chats:
		settings_action("chats_back")
	elif key == KEY_ESCAPE or key == KEY_R:
		close_settings()
	elif key in [KEY_UP, KEY_W, KEY_Z]:
		st.at = posmod(st.at - 1, list.size())
	elif key in [KEY_DOWN, KEY_S]:
		st.at = posmod(st.at + 1, list.size())
	elif key in [KEY_LEFT, KEY_A, KEY_Q] and list[st.at].has("adjust"):
		settings_action(str(list[st.at]["id"]), -1)
	elif key in [KEY_RIGHT, KEY_D] and list[st.at].has("adjust"):
		settings_action(str(list[st.at]["id"]), 1)
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		settings_action(str(list[st.at]["id"]))
