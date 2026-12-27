extends SceneTree
# Every menu on the same grid, a click where the box is drawn, and a debug app that shares nothing with the real game.
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("MENUS FAILED: ", what)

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
			check(boxes.has("pro") == bool(s["won"]), "PRO only after a real win")
	# MAJ AUTO, the last line of the menu (owner): off at first, one click, kept in the save
	var auto_box: Rect2 = g.renderer.menu_boxes()["auto"]
	check(not SaveData.new("user://nothing.json").auto_update and g.renderer.menu_boxes().values().all(func(r: Rect2) -> bool: return r.position.y <= auto_box.position.y), "MAJ AUTO is off at first, at the end of the menu")
	for want in [true, false]:
		g._handle_menu_click(g._menu_zone_at(auto_box.get_center().x, auto_box.get_center().y))
		var again := SaveData.new(g.save.path)
		again.load_save()
		check(g.save.auto_update == want and g.updater.auto == want and again.auto_update == want, "MAJ AUTO %s" % want)
	# TEST: level 5 beaten is enough, one click, no chat, the whole way of a run, nothing earned. Never in the debug app.
	g.save.course_at = 0
	g.save.pong_open = 2
	for s in [[false, false], [true, false], [true, true]]:
		g.save.secret = {"ready": s[0], "seen": false, "won": s[1], "pro": false}
		g._sync_menu_ui()
		check(g.renderer.menu_boxes().has("test") == s[0] and g.renderer.menu_boxes().has("getmap") == s[0], "TEST and the maps from level 5: %s" % [s])
		g.debug_mode = true
		check(not g.renderer.menu_boxes().has("test") and not g.renderer.menu_boxes().has("getmap"), "no TEST in the debug app")
		g.debug_mode = false
	g.save.secret = {"ready": true, "seen": false, "won": false, "pro": false}
	g._sync_menu_ui()
	var had: Array = [g.save.coins, g.save.done.duplicate(), g.save.course_at, g.save.secret.duplicate()]
	var smashed: int = int(g.save.stats.get("smash", 0))
	var at_t: Vector2 = g.renderer.menu_boxes()["getmap"].get_center()
	g._handle_menu_click(g._menu_zone_at(at_t.x, at_t.y))
	if MapPack.ready():
		check(g.state == "fight" and g.fight.tryout and g.fight.ai_id == "mapper" and not g.renderer.menu_map_modal, "his maps are there: the big button starts the boss")
	else:
		check(g.state == "start" and g.renderer.menu_map_modal, "no map yet: the big button is the download")
		g.close_map_help()
	g.return_to_menu()
	at_t = g.renderer.menu_boxes()["test"].get_center()
	g._handle_menu_click(g._menu_zone_at(at_t.x, at_t.y))
	if MapPack.ready():
		check(g.state == "fight" and g.chat == null and g.fight.tryout and g.fight.building and g.fight.ai_id == "mapper", "TEST: the OVERDRIVE scene at once, without the chat")
		if MapPack.list().size() > 1:
			for i in range(260 * 12):
				g.fight.song_time += 1.0 / 260.0
				g.fight.step(1.0 / 260.0)
				g._ask_song(1.0 / 260.0)
				if g.maps.open:
					break
			check(g.maps.open and g.maps_in_run, "TEST: then the card and the choice of the map")
			g._maps_key(KEY_ENTER)
			g.maps.step(1.0)
			check(g.loader.open, "the chosen map loads")
			g._process(4.0)
			check(g.state == "fight" and g.fight.tryout and not g.fight.building and g.fight.ai_id == "mapper", "TEST: then the match")
		g.fight.score[0] = g.fight.limit(0) - 1
		g.fight.outcome = "win"
		check(ShopOverlay.gain_for_fight(g.fight) == 0 and ShopOverlay.boss_pay(g.fight) == 0, "TEST pays nothing")
		g.trophies.unlock(g.save, "smash")
		g.trophies.fact["rally"] = 99
		g.save.stats["smash"] = int(g.save.stats.get("smash", 0)) + 7
		g.return_to_menu()
		check(int(g.trophies.fact["rally"]) != 99 and int(g.save.stats.get("smash", 0)) == smashed and not g.trophies.off, "TEST counts for no trophy, and they work again after it")
		check(had == [g.save.coins, g.save.done, g.save.course_at, g.save.secret], "TEST changes nothing in the save")
	else:
		check(g.renderer.menu_map_modal and g._test_waits, "TEST without his maps: how to get them")
		g.close_map_help()
		check(not g._test_waits, "closed: nothing waits")
	g.return_to_menu()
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
		for key in ["im-addicted", "make-a-move"]:
			g._maps_key(KEY_DOWN if key == "im-addicted" else KEY_UP)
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
		for key in ["make-a-move", "im-addicted", "make-a-move"]: # the arena shows the picture of the map that plays
			g._use_map(key)
			g.eclat.set_floor("mapper", g.renderer.main_gfx.get_img("bg-mapper"))
			var shown: Texture2D = g.eclat.floor_mat.get_shader_parameter("face")
			check(shown == g.renderer.main_gfx.get_img("bg-mapper") and shown.get_size() == MapPack.floor_art(key).get_size() and (key == "make-a-move") == (shown == load("res://assets/img/bg-mapper.jpg")), "the picture of %s in the arena" % key)
		print("SONG CHOICE CHECKED")
	# the shop: every button inside the grid, whatever the page
	g.shop.debug_on = true
	for tab in ["shop", "bosses", "album", "icones", "barres", "pseudos", "succes", "debug"]:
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
