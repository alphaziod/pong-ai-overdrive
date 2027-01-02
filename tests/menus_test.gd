extends SceneTree
# Every menu on the same grid, a click where the box is drawn, and a debug app that shares nothing with the real game.
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("MENUS FAILED: ", what)

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)

func _point(g: Node, id: String, click := false) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new()
	if click:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
	var center: Vector2 = g.renderer.menu_boxes()[id].get_center()
	var view: Rect2 = g.eclat.view
	event.position = view.position + (center + Vector2(ArcadeGfx.SIDE, 0)) * view.size / Vector2(ArcadeGfx.WW, ArcadeGfx.H)
	root.push_input(event, true)

func _dashboard(g: Node) -> void:
	var r: PongArenaRenderer = g.renderer
	var level: int = g.save.pong_level
	check(r.menu_focus == "play", "Play has initial focus")
	_point(g, "locked")
	check(r.menu_focus == "locked" and r.menu_hot.is_empty(), "disabled tile explains the unlock on hover")
	check(not r.menu_boxes().has("hero") and not r.menu_boxes().has("level0"), "no active area behind locked preview")
	_point(g, "locked", true)
	_key(KEY_ENTER)
	check(g.state == "start" and not g.gate.open, "locked Overdrive cannot launch")
	_key(KEY_LEFT)
	_key(KEY_LEFT)
	check(r.menu_focus == "lore" and g.save.pong_level == level, "wrap left without changing difficulty")
	_key(KEY_RIGHT)
	check(r.menu_focus == "play", "wrap right")
	_point(g, "album")
	check(r.menu_hot == "album" and r.menu_focus == "album", "mouse hover selects Collection")
	check(not r.menu_boxes().has("level1"), "Collection hides difficulty targets")
	_point(g, "hero", true)
	check(g.shop.open and g.shop.tab == "album" and g.save.pong_level == level, "hero opens Collection")
	_key(KEY_ESCAPE)
	_key(KEY_UP)
	check(r.menu_focus == "settings" and r.menu_hot.is_empty(), "keyboard takes over from mouse")
	_key(KEY_LEFT)
	check(r.menu_focus == "wins", "system strip left")
	_key(KEY_RIGHT)
	_key(KEY_ENTER)
	check(g.settings.open, "Enter on gear opens settings")
	_key(KEY_ESCAPE)
	_key(KEY_DOWN)
	check(not g.settings.open and r.menu_focus == "album", "restore previous ribbon selection")
	var card_id: String = ShopOverlay.cartes()[0].id
	g.save.own[card_id] = 3
	g._sync_menu_ui()
	check(r.menu_cards == 1 and ShopOverlay.cartes().size() == 732, "album counts distinct cards, not copies")
	g.save.own.erase(card_id)
	_key(KEY_SPACE)
	check(g.shop.open and g.shop.tab == "album", "Space opens Collection")
	_key(KEY_ESCAPE)
	_point(g, "settings", true)
	check(g.settings.open, "click gear without a motion event")
	_key(KEY_ESCAPE)
	_key(KEY_R)
	check(g.settings.open, "R opens settings")
	_key(KEY_ESCAPE)
	for pair in [[KEY_B, "shop"], [KEY_C, "album"], [KEY_H, "lore"], [KEY_S, "succes"]]:
		_key(pair[0])
		check(g.shop.open and g.shop.tab == pair[1], "shortcut opens " + pair[1])
		_key(KEY_ESCAPE)
	if ReworkRoster.ENABLED:
		_key(KEY_P)
		check(g.reworks.opened, "P opens Reworks")
		_key(KEY_ESCAPE)
	_key(KEY_E)
	check(r.menu_extra_modal, "E opens Extra")
	_key(KEY_ESCAPE)
	_point(g, "extra")
	_key(KEY_ENTER)
	check(r.menu_extra_modal and r.menu_hot == "extra-mapper", "Enter focuses Mapper")
	_key(KEY_RIGHT)
	_key(KEY_DOWN)
	check(r.menu_hot == "extra-soon2", "arrows follow Extra grid")
	_key(KEY_DOWN)
	_key(KEY_ENTER)
	check(not r.menu_extra_modal, "Extra back button works with Enter")
	_point(g, "hero", true)
	_key(KEY_SPACE)
	check(r.menu_extra_modal and g.state == "start", "Space cannot start Pong behind Extra")
	_key(KEY_ESCAPE)
	_point(g, "play")
	_point(g, "level1", true)
	check(g.save.pong_level == 1 and r.menu_focus == "play", "choose difficulty by mouse")
	_key(KEY_D)
	check(g.save.pong_level == 2, "D raises difficulty")
	_key(KEY_Q)
	check(g.save.pong_level == 1, "Q lowers difficulty")
	g.save.set_level(level)
	g._sync_menu_ui()
	_key(KEY_ENTER)
	check(g.state == "fight" and g.fight != null and not g.fight.boss, "Enter launches regular Pong")
	g.return_to_menu()

func _init() -> void:
	# This suite writes in the save: never in the real one (it happened on 2026-12-26). Use ../outils-publication/suites.sh.
	if OS.get_environment("XDG_DATA_HOME").is_empty() and OS.get_environment("CI").is_empty():
		print("MENUS FAILED: no XDG_DATA_HOME, it would write in the real save")
		quit(1)
		return
	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await process_frame
	g.renderer.menu_name_modal = false
	# A prior Overdrive clear also unlocks TEST even if secret.ready is false.
	g.save.done.erase("red")
	g.debug_mode = false # true in the editor
	for s in [{"ready": false, "seen": false, "won": false, "pro": false}, {"ready": true, "seen": true, "won": false, "pro": false}, {"ready": true, "seen": true, "won": true, "pro": false}]:
		for at in [0, 3]:
			g.save.secret = s.duplicate()
			g.save.course_at = at
			g.save.pong_open = 2
			g._sync_menu_ui()
			var boxes: Dictionary = g.renderer.menu_boxes()
			for a in boxes:
				var r: Rect2 = boxes[a]
				check(r.position.x >= 12.0 and r.end.x <= 388.0 and r == Rect2(r.position.round(), r.size.round()), "%s on the grid: %s" % [a, r])
				var shut: bool = a == "locked" or (a.begins_with("level") and int(a.trim_prefix("level")) > g.save.top_level())
				check(g._menu_zone_at(r.get_center().x, r.get_center().y) == ("" if shut else a), "a click on %s" % a)
				for b in boxes:
					check(a == b or not r.intersects(boxes[b]), "%s over %s" % [a, b])
			var order := ["play"]
			if ReworkRoster.ENABLED or s.ready or at == 0:
				order.append("over" if s.ready else "locked")
			if ReworkRoster.ENABLED or s.won:
				order.append("refit" if ReworkRoster.ENABLED else "pro")
			order.append_array(["extra", "shop", "album", "lore"])
			var previous := 0.0
			for id in order:
				check(boxes.has(id) and boxes[id].position.x > previous and boxes[id].position.y == boxes.extra.position.y, "ribbon order and alignment: " + id)
				previous = boxes[id].position.x
			check(boxes.settings.end.y < boxes.play.position.y and boxes.wins.position.y == boxes.settings.position.y, "separate system strip")
			if not s.ready and at == 0:
				_dashboard(g)
			check(boxes.has("refit") == ReworkRoster.ENABLED, "beta picker")
			check(boxes.has("pro") == (not ReworkRoster.ENABLED and bool(s["won"])), "PRO only after a real win")
	# Every tile shares the bottom row. Auto-update remains in Settings.
	var extra_box: Rect2 = g.renderer.menu_boxes()["extra"]
	check(not g.renderer.menu_boxes().has("auto") and not SaveData.new("user://nothing.json").auto_update and g.renderer.menu_boxes().values().all(func(r: Rect2) -> bool: return r.position.y <= extra_box.position.y), "MAJ AUTO is in Settings, MODE EXTRA sits at the bottom of the menu")
	for want in [true, false]:
		g._settings_action("auto")
		var again := SaveData.new(g.save.path)
		again.load_save()
		check(g.save.auto_update == want and g.updater.auto == want and again.auto_update == want, "Settings MAJ AUTO %s" % want)
	# Mapperatorinator download/launch button (getmap): appears once level 5 is beaten, no duplicate row TEST button.
	g.save.course_at = 0
	g.save.pong_open = 2
	for s in [[false, false], [true, false], [true, true]]:
		g.save.secret = {"ready": s[0], "seen": false, "won": s[1], "pro": false}
		g._sync_menu_ui()
		check(not g.renderer.menu_boxes().has("test") and g.renderer.menu_boxes().has("getmap") == s[0], "single getmap button from level 5 (no duplicate test): %s" % [s])
		g.debug_mode = true
		check(not g.renderer.menu_boxes().has("test") and not g.renderer.menu_boxes().has("getmap"), "no getmap in the debug app")
		g.debug_mode = false
	g.save.secret = {"ready": true, "seen": false, "won": false, "pro": false, "mapper_chat": true}
	g._sync_menu_ui()
	var at_t: Vector2 = g.renderer.menu_boxes()["getmap"].get_center()
	g._handle_menu_click(g._menu_zone_at(at_t.x, at_t.y))
	if MapPack.ready():
		check(g.state == "start" and g.renderer.menu_extra_rules and not g.renderer.menu_map_modal, "getmap opens the devkit Extra confirmation gate")
		g.renderer.render_frame()
		var refuse_pt: Vector2 = g.renderer.extra_rules_boxes()["extra-refuse"].get_center()
		g._handle_menu_click(g._menu_zone_at(refuse_pt.x, refuse_pt.y))
		check(g.state == "start" and not g.renderer.menu_extra_rules, "REFUSER closes the Mapperatorinator PC-terminal gate")
		g._handle_menu_click("getmap")
		check(g.renderer.menu_extra_rules, "re-opening getmap shows PC-terminal gate again")
		var accept_pt: Vector2 = g.renderer.extra_rules_boxes()["extra-accept"].get_center()
		g._handle_menu_click(g._menu_zone_at(accept_pt.x, accept_pt.y))
		check(g.state == "fight" and g.fight != null and g.fight.extra_rush and g.fight.ai_id == "mapper", "OVERDRIVE launches the real Mode Extra Mapperatorinator Boss Rush")
	else:
		check(g.state == "start" and g.renderer.menu_map_modal, "no map yet: Mapperatorinator button opens download modal")
		g.close_map_help()
	g.return_to_menu()
	# Settings & Pause UI smoke render checks (FR + EN).
	g.settings.show(true)
	g.renderer.render_frame()
	g.settings.hide()
	g.menu_router.open_pause()
	g.renderer.render_frame()
	g.menu_router.close_pause()
	# PRESENTATION: only in the debug app, then the chat, the OVERDRIVE scene, and the boss he picked, whoever it is
	check(not g.renderer.menu_boxes().has("show"), "no PRESENTATION in the normal game")
	g.debug_mode = true
	for pick in ["mistral", "kimi", "claude"]:
		g.return_to_menu()
		g._sync_menu_ui()
		var all: Dictionary = g.renderer.menu_boxes()
		for a in all:
			for b in all:
				check(a == b or not all[a].intersects(all[b]), "debug: %s over %s" % [a, b])
		var at_b: Vector2 = all["show"].get_center()
		g._handle_menu_click(g._menu_zone_at(at_b.x, at_b.y))
		check(g.renderer.menu_show_modal and g.renderer.show_boxes().size() == 22, "the 21 bosses to pick, and the box OVERDRIVE")
		at_b = g.renderer.show_boxes()["show-" + pick].get_center()
		g._handle_menu_click(g._menu_zone_at(at_b.x, at_b.y))
		check(g.state == "chat" and g.chat.shown_n < g.chat.lines.size() and not g.renderer.menu_show_modal, "1. the chat, from its first line")
		while not g.chat.is_full():
			g.chat.next_line()
		g.chat.guard = 0.0
		g.chat.on_click(320.0, 190.0)
		check(g.chat.action == "start_overdrive", "the red button")
		g.chat = null
		g.start_overdrive_run()
		check(g.state == "fight" and g.fight.building and g.fight.intro > 1.0, "2. the OVERDRIVE scene")
		check(g.fight.ai_id == pick and g.fight.boss, "3. his boss: %s" % g.fight.ai_id)
	# the box OVERDRIVE of PRESENTATION: no chat, straight to the scene, then his boss
	for pick in ["kimi", "claude"]:
		g.return_to_menu()
		g._sync_menu_ui()
		g._handle_menu_click("show")
		var spots: Dictionary = g.renderer.show_boxes()
		for a in spots:
			check(a == "no-chat" or not spots[a].intersects(spots["no-chat"]), "the box over %s" % a)
		var at_c: Vector2 = spots["no-chat"].get_center()
		if not g.renderer.show_no_chat:
			g._handle_menu_click(g._menu_zone_at(at_c.x, at_c.y))
		check(g.renderer.show_no_chat and g.renderer.menu_show_modal, "ticked, and the bosses stay there")
		at_c = spots["show-" + pick].get_center()
		g._handle_menu_click(g._menu_zone_at(at_c.x, at_c.y))
		check(g.state == "fight" and g.chat == null and g.fight.building and g.fight.ai_id == pick, "OVERDRIVE at once, without the chat: %s" % pick)
	g.renderer.show_no_chat = false
	g.debug_mode = false
	g.return_to_menu()
	# Mapperatorinator with two maps: chat, OVERDRIVE scene, his presentation, choice of the map, match
	if MapPack.list().size() > 1:
		g.save.own["x-mapper"] = 1
		g.start_show("mapper")
		check(g.state == "chat" and not g.maps.open, "the chat comes first")
		g.chat = null
		g.start_overdrive_run()
		check(g.fight.building and not g.maps.open and g.fight.ai_id == "mapper", "then the OVERDRIVE scene")
		check(MapPack.current == "make-a-move", "Make a Move is the reference: proposed first")
		g._ask_song(0.01)
		check(not g.maps.open and g.fight.await_song, "not during the scene")
		var playing: SongClock = g.music_bank.clock
		var bare: bool = false
		for i in range(260 * 6): # the sound is a little late, like on a real sound card: the scene waits for the drop
			g.fight.song_time = g.fight.song_from + maxf(0.0, float(i) / 260.0 - 0.4)
			g.fight.step(1.0 / 260.0)
			bare = bare or not g.renderer.on_stage()
			if not g.fight.building:
				break
		check(g.fight.opening and not bare, "the arena never shows between the scene and the card of the boss")
		for i in range(260 * 6):
			g.fight.song_time += 1.0 / 260.0
			g.fight.step(1.0 / 260.0)
			g._ask_song(1.0 / 260.0)
			if g.maps.open:
				break
			bare = bare or not g.renderer.on_stage()
		var bars: float = (g.fight.song_time - g.fight.drop_time) / (4.0 * float(MapPack.info()["beat"]))
		check(not bare, "the arena never shows before the maps")
		check(g.maps.open and g.maps_in_run and not g.pointer_hidden() and absf(bars - 3.0) < 0.02, "then the choice of the map, on a bar (%.2f)" % bars)
		check(g.music_bank.clock == playing and g.maps.maps[g.maps.at] == "make-a-move", "the same song goes on")
		var balls: Array = g.fight.balls.map(func(b: PongBall) -> float: return b.x)
		for i in range(30):
			g._process(0.016)
		check(balls == g.fight.balls.map(func(b: PongBall) -> float: return b.x), "the match waits")
		var alt_key: String = g.maps.maps[1] if g.maps.maps.size() > 1 else "make-a-move"
		for key in [alt_key, "make-a-move"]:
			g._maps_key(KEY_DOWN if key == alt_key else KEY_UP)
			g._maps_key(KEY_ENTER)
			check(g.maps.open and g.maps.leaving >= 0.0, "the maps go out first")
			g.maps.step(1.0)
			check(g.loader.open, "the chosen map loads")
			g._process(4.0)
			check(not g.maps.open and g.state == "fight" and MapPack.current == key and not g.fight.building and g.fight.intro <= 0.0 and g.fight.ai_id == "mapper", "PLAY: the match, on %s" % MapPack.current)
			check(is_equal_approx(g.fight.drop_time, MusicBank.cue("move")) and g.fight.song_from < g.fight.drop_time and not g.fight.dropped, "the drop of this song")
			g._ask_song(5.0)
			check(not g.maps.open, "asked once")
			g._song_asked = ""
			g._ask_song(5.0)
			check(g.maps.open, "another arrival: asked again")
		g._maps_key(KEY_ESCAPE)
		g.maps.step(1.0)
		check(g.loader.open, "the chosen map loads")
		g._process(4.0)
		check(g.state == "fight" and g.fight != null and not g.maps.open, "ESC: the match, on the map shown")
		g.return_to_menu()
		for key in ["make-a-move", alt_key, "make-a-move"]: # the arena shows the picture of the map that plays
			g._use_map(key)
			g.eclat.set_floor("mapper", g.renderer.main_gfx.get_img("bg-mapper"))
			var shown: Texture2D = g.eclat.floor_mat.get_shader_parameter("face")
			check(shown == g.renderer.main_gfx.get_img("bg-mapper") and shown.get_size() == MapPack.floor_art(key).get_size() and (key == "make-a-move") == (shown == load("res://assets/img/bg-mapper.jpg")), "the picture of %s in the arena" % key)
		print("SONG CHOICE CHECKED")
	# the shop: every button inside the grid, whatever the page
	g.shop.debug_on = true
	for tab in ["shop", "bosses", "album", "icones", "barres", "pseudos", "succes", "lore", "debug"]:
		g.shop.show(tab, g.save, g.trophies)
		g.renderer.render_frame()
		for z in g.shop._zones:
			check(float(z["x"]) >= 12.0 and float(z["x"]) + float(z["w"]) <= 388.0, "%s: %s" % [tab, z])
	g.shop.hide()
	# the debug save
	DirAccess.remove_absolute(SaveData.DEBUG_PATH)
	g.save.coins = 1234
	g.save.own.clear()
	g.save.player_name = "SAYA"
	g.save.sound_vol = 0.3
	g.save.secret["won"] = false
	g.save.write_save()
	var before: String = FileAccess.get_file_as_string(g.save.path)
	var d: SaveData = SaveData.for_debug()
	check(d.path == SaveData.DEBUG_PATH and d.player_name == "SAYA" and d.sound_vol == 0.3 and d.secret["won"] and d.course_at == 0 and d.own.size() > 90, "debug: his settings, everything open")
	d.coins = 5
	d.write_save()
	check(SaveData.for_debug().coins == 5, "debug keeps its own save")
	check(FileAccess.get_file_as_string(g.save.path) == before, "the real save is untouched")
	g.trophies.off = true
	g.trophies.toasts.clear()
	check(not g.trophies.unlock(d, "smash") and g.trophies.toasts.is_empty(), "no trophies in debug")
	# the welcome, once
	for lang in ["ja", "en"]:
		for i in range(1, 6):
			check(ResourceLoader.exists("res://assets/voix/%s/hi%d.ogg" % [lang, i]), "hi%d %s" % [i, lang])
	g.sounds.voice_name = ""
	g._teto_hello = 0.1
	g._teto_welcome(0.2)
	check(g.sounds.voice_name.contains("/hi"), "she says hello (%s)" % g.sounds.voice_name)
	g.sounds.voice_name = ""
	g._teto_welcome(9.0)
	check(g.sounds.voice_name.is_empty(), "once")
	print("MENUS OK" if bad == 0 else "MENUS: %d FAILED" % bad)
	quit(1 if bad > 0 else 0)
