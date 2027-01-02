extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

# F2 Debug Menu overlay (4-tab developer panel) extracted from ShopOverlay.
# Why: separates developer cheats, match controls, and stage testing from player-facing shop/collection logic.
# Uses untyped `shop` parameter to prevent a cyclic preload <-> class_name reference with ShopOverlay.

# Sub-tab definitions (kept concise so every section fits cleanly without cramped scrolling).
const PAGES: Array = [
	["boss", "MATCH / BOSS", "#c8ff3d"],
	["extra", "OSU / EXTRA", "#ff66ab"],
	["special", "SPECIAL / IA", "#ff8a3d"],
	["save", "CHATS / SAVE", "#35e0ff"],
]
# Selectable Overdrive run positions exposed in F2 Debug.
const PLACES: Array[int] = [1, 5, 10, 15, 20]
# Selectable osu! Pong play modes in F2 Debug.
const OSU_MODES: Array = [
	["boss", "BOSS (BRUT)", "#ff66ab"],
	["predict_normal", "PREDICT N", "#35e0ff"],
	["predict_boss", "PREDICT B", "#ffd23f"],
]
# Debug-only Deity Mode (SYS_404) CS presets & legacy direct actions.
const S20_CS_MAP: Dictionary = {"final_boss": 4.0, "final_boss_425": 4.25, "final_boss_45": 4.5}
const S20_CS_LIST: Array[float] = [4.0, 4.25, 4.5]
# Selectable osu!/Extra max stake caps exposed in F2 Debug for live A/B playtesting (10 vs 15 HP).
const OSU_STAKE_OPTS: Array[int] = [10, 15]

const VISIBLE_MIN_Y_PX: float = 16.0
const VISIBLE_MAX_Y_PX: float = 242.0
const SCROLL_BOTTOM_PAD_PX: float = 238.0
const ROW_STEP_PX: float = 15.0
const BTN_HEIGHT_PX: float = 11.0
const BOSS_GRID_COLS: int = 6
const BOSS_CELL_HEIGHT_PX: float = 18.0
const BOSS_ROW_STEP_PX: float = 21.0
const DEBUG_COINS_GRANT: int = 10000

# Executes F2 Debug actions and returns true when the action belonged to the debug menu.
static func run_action(shop: RefCounted, act: String, arg: Variant, game: Node) -> bool:
	var save: SaveData = game.save
	match act:
		"dbg_page":
			shop.dbg_page = str(arg)
			shop.scroll_y = 0.0
		"dbg_toggle":
			match str(arg):
				"over": shop.dbg_over = not shop.dbg_over
				"god":
					shop.dbg_god = not shop.dbg_god
					game._debug_choices()
				"fast": shop.dbg_fast = not shop.dbg_fast
				"rage": shop.dbg_rage = not shop.dbg_rage
				"pro": shop.dbg_pro = not shop.dbg_pro
				"show": shop.dbg_show = not shop.dbg_show
				"gemma":
					shop.dbg_gemma_force = not shop.dbg_gemma_force
					game._debug_choices()
				"s20_crash": shop.dbg_s20_crash = not shop.dbg_s20_crash
				_:
					push_warning("Unknown debug toggle key: %s" % str(arg))
		"dbg_place":
			shop.dbg_place = int(arg)
		"dbg_osu_mode":
			save.osu_mode = str(arg)
			save.write_save()
			if game.fight != null:
				game.fight.osu_play_mode = str(arg)
		"dbg_mapper_force":
			shop.dbg_mapper_force = arg
			game._debug_choices()
		"dbg_suno_force":
			shop.dbg_suno_force = str(arg)
			game._debug_choices()
		"dbg_attack":
			shop.dbg_attack = str(arg)
			game._debug_choices()
		"dbg_trio_force":
			shop.dbg_trio_force = int(arg)
			game._debug_choices()
		"dbg_ernie_force":
			shop.dbg_ernie_force = int(arg)
			game._debug_choices()
		"dbg_s20_cs":
			shop.dbg_s20_cs = float(arg)
		"dbg_s20_hp":
			shop.dbg_s20_hp = clampi(int(arg), 0, MapperCheat.S20Health.S20_PRESETS.size() - 1)
			MapperCheat.S20Health.set_s20_tier(shop.dbg_s20_hp)
			game._debug_choices()
		"dbg_b01_hp":
			shop.dbg_b01_hp = clampi(int(arg), 0, B01Hp.PRESETS.size() - 1)
			B01Hp.set_tier(shop.dbg_b01_hp)
			game._debug_choices()
		"dbg_osu_stake":
			shop.dbg_osu_stake = 15 if int(arg) == 15 else 10
			game._debug_choices()
		"dbg_boss":
			shop.hide()
			shop.dbg_attack = "" # Force an attack for one fight only, never leaking into subsequent runs.
			game.debug_launch_boss(str(arg))
		"dbg_match":
			shop.hide()
			game.debug_match_action(str(arg))
		"dbg_screen":
			shop.hide()
			game.debug_open_screen(str(arg))
		"dbg_unlock":
			shop.unlock_all(save)
			game._sync_menu_ui()
		"dbg_lock":
			shop.lock_all(save)
			game._sync_menu_ui()
		"dbg_unlock_s20":
			save.secret["final_chat"] = true
			save.secret["s20_played"] = true
			save.write_save()
			game._note("SYS_404 DEBLOQUEE")
		"dbg_unlock_b01":
			save.secret["final_chat"] = true
			save.secret["sys_404_clear"] = true
			save.write_save()
			game._note("B01 (L1L1TH.ERR) DEBLOQUEE")
		"dbg_coins":
			save.coins += DEBUG_COINS_GRANT
			save.write_save()
			game._sync_menu_ui()
		_:
			return false
	return true

# Draws the active F2 Debug sub-tab and returns the updated scroll_max bound.
static func draw(shop: RefCounted, gfx: ArcadeGfx, save: SaveData, fight: OverdriveFight, now := 0.0) -> float:
	var y: float = ArcadeGfx.PAGE - shop.scroll_y
	UI.memory_strip(gfx, y, UI.MINT, now)
	y += 15
	var tabs: Array = []
	for p in PAGES:
		var active: bool = shop.dbg_page == str(p[0])
		tabs.append([str(p[1]), str(p[2]) if active else "#6f7db8", "dbg_page", str(p[0]), active])
	y = _row(shop, gfx, y, "", "", tabs, tabs.size()) + 2.0
	if _seen(y):
		gfx.rect(ArcadeGfx.LEFT, y - 2.0, ArcadeGfx.RIGHT - ArcadeGfx.LEFT, 1.0, "#24305c")
	y += 3.0

	match shop.dbg_page:
		"boss":
			y = _draw_boss(shop, gfx, y, fight)
		"extra":
			y = _draw_extra(shop, gfx, y, save)
		"special":
			y = _draw_special(shop, gfx, y)
		"save":
			y = _draw_save(shop, gfx, y, save)
	return maxf(0.0, y + shop.scroll_y - SCROLL_BOTTOM_PAD_PX)

static func _section(gfx: ArcadeGfx, y: float, label: String, col: String) -> float:
	if _seen(y):
		gfx.rect(12, y, 376, 8, Color(col, 0.13))
		gfx.rect(12, y, 2, 8, col)
		gfx.draw_text(label, ArcadeGfx.LEFT + 6.0, y + 1.0, col)
		gfx.right("SYS // F2", 382, y + 1, col)
	return y + 11.0

static func _draw_boss(shop: RefCounted, gfx: ArcadeGfx, y: float, fight: OverdriveFight) -> float:
	if fight != null and not fight.over and not fight.auto:
		var now_match: Array = []
		if fight.b01_mode:
			now_match = [
				["HP MAX", "#3dffb0", "dbg_match", "heal", false],
				["BOSS 1 PV", "#ffd23f", "dbg_match", "boss_1hp", false],
				["REJOUER", "#35e0ff", "dbg_match", "restart", false],
				["GAGNER", "#3dffb0", "dbg_match", "win", false],
				["PERDRE", "#ff5263", "dbg_match", "lose", false],
				["QUITTER", "#ff66ab", "dbg_screen", "menu", false],
			]
		else:
			if fight.boss:
				now_match.append_array([
					["PHASE 2", "#ff8a3d", "dbg_match", "phase", false],
					["TRICHE", "#ff8a3d", "dbg_match", "cheat", false],
				])
			now_match.append_array([
				["HP MAX", "#35e0ff", "dbg_match", "heal", false],
				["REJOUER", "#ffd23f", "dbg_match", "restart", false],
				["GAGNER", "#3dffb0", "dbg_match", "win", false],
				["PERDRE", "#ff5263", "dbg_match", "lose", false],
			])
		y = _row(shop, gfx, y, "EN COURS", "#35e0ff", now_match, now_match.size()) + 1.0
	var opts: Array = []
	for o in [
		["OVERDRIVE" if shop.dbg_over else "PONG", shop.dbg_over, "over"],
		["GOD MODE", shop.dbg_god, "god"],
		["FAST CHEAT", shop.dbg_fast, "fast"],
		["PHASE 2", shop.dbg_rage, "rage"],
		["PRO 1V", shop.dbg_pro, "pro"],
		["PRESENT.", shop.dbg_show, "show"],
	]:
		opts.append([o[0], "#3dffb0" if o[1] else "#6f7db8", "dbg_toggle", o[2], o[1]])
	y = _row(shop, gfx, y, "OPTIONS", "#a9b6e0", opts, opts.size())
	var places: Array = []
	for pl in PLACES:
		var on_p: bool = shop.dbg_place == pl
		places.append(["BOSS %d" % pl, "#ffd23f" if on_p else "#6f7db8", "dbg_place", pl, on_p])
	y = _row(shop, gfx, y, "RANG", "#ffd23f", places, places.size()) + 2.0
	y = _section(gfx, y, "PRESENTATION : CHOISIS LE BOSS N.1" if shop.dbg_show else "LANCER UN BOSS (22)", "#ff6fbb" if shop.dbg_show else "#c8ff3d")
	for i in range(ArcadeGfx.AIS.size()):
		var a: Dictionary = ArcadeGfx.AIS[i]
		var by: float = y + float(i / BOSS_GRID_COLS) * BOSS_ROW_STEP_PX
		if _seen(by):
			var nm: String = str(a["name"])
			var box := ArcadeGfx.cell(i % BOSS_GRID_COLS, BOSS_GRID_COLS, by, BOSS_CELL_HEIGHT_PX)
			UI.row(gfx, box, a.col, false)
			gfx.img(a.id, box.position.x + 2, by + 2, 14)
			gfx.draw_raw_text(nm, box.position.x + 18, by + 7, a.col, minf(1, (box.size.x - 20) / gfx.raw_text_width(nm)))
			gfx.rect(box.position.x, box.end.y - 1, box.size.x, 1, a.col)
			shop._add_zone(box.position.x, by, box.size.x, box.size.y, "dbg_boss", a.id)
	y += float((ArcadeGfx.AIS.size() + 5) / BOSS_GRID_COLS) * BOSS_ROW_STEP_PX + 3.0
	if fight != null and fight.boss and not fight.b01_mode and fight.cheats.has(fight.ai_id) and not fight.cheats[fight.ai_id].attacks().is_empty():
		var list: Array[String] = [""]
		list.append_array(fight.cheats[fight.ai_id].attacks())
		var hits: Array = []
		for k in list:
			hits.append(["RND" if k.is_empty() else k.to_upper(), "#ff8a3d" if shop.dbg_attack == k else "#6f7db8", "dbg_attack", k, shop.dbg_attack == k])
		y = _row(shop, gfx, y, "ATTAQUE", "#ff8a3d", hits, maxi(5, hits.size()))
	return y

static func _draw_extra(shop: RefCounted, gfx: ArcadeGfx, y: float, save: SaveData) -> float:
	y = _section(gfx, y, "MODE EXTRA / MAPS OSU", "#ff66ab")
	y = _row(shop, gfx, y, "EXTRA", "#ff66ab", [
		["LANCER EXTRA", "#ff66ab", "dbg_screen", "extra", false],
		["CHOISIR MAP", "#35e0ff", "dbg_screen", "maps", false],
		["CHAT MAPPER", "#ffd23f", "dbg_screen", "chat_mapper", false],
	], 3)
	var modes: Array = []
	for md in OSU_MODES:
		var on_m: bool = save.osu_mode == str(md[0])
		modes.append([str(md[1]), str(md[2]) if on_m else "#6f7db8", "dbg_osu_mode", str(md[0]), on_m])
	y = _row(shop, gfx, y, "STYLE", "#a9b6e0", modes, modes.size())
	var mforce: Array = []
	for m in [["RND", null], ["RX", "rx"], ["REV", true], ["NO REV", false]]:
		var on_f: bool = typeof(shop.dbg_mapper_force) == typeof(m[1]) and shop.dbg_mapper_force == m[1]
		mforce.append([m[0], "#ff66ab" if on_f else "#6f7db8", "dbg_mapper_force", m[1], on_f])
	y = _row(shop, gfx, y, "FORCE", "#ff66ab", mforce, mforce.size())
	var stk_row: Array = []
	for sv in OSU_STAKE_OPTS:
		var on_st: bool = shop.dbg_osu_stake == sv
		stk_row.append(["STACK %d" % sv, "#00eeff" if on_st else "#6f7db8", "dbg_osu_stake", sv, on_st])
	y = _row(shop, gfx, y, "DEGATS", "#00eeff", stk_row, stk_row.size()) + 3.0

	# Deity Mode (SYS_404) — attached directly to the real route (crash intro ON by default).
	y = _section(gfx, y, "DEITY MODE (SYS_404)", "#ffd23f")
	y = _row(shop, gfx, y, "LANCER", "#ffd23f", [
		["SYS_404 (ROUTE)", "#ffd23f", "dbg_screen", "final_boss_route", true],
		["CRASH : ON" if shop.dbg_s20_crash else "CRASH : OFF", "#3dffb0" if shop.dbg_s20_crash else "#ff8a3d", "dbg_toggle", "s20_crash", shop.dbg_s20_crash],
		["CHAT FINAL", "#ff2f4f", "dbg_screen", "chat_final", false],
	], 3)
	var cs_row: Array = []
	for cs_v in S20_CS_LIST:
		var on_c: bool = is_equal_approx(shop.dbg_s20_cs, cs_v)
		cs_row.append(["CS %.2f" % cs_v if cs_v == 4.25 else "CS %.1f" % cs_v, "#ffd23f" if on_c else "#6f7db8", "dbg_s20_cs", cs_v, on_c])
	y = _row(shop, gfx, y, "PONG CS", "#ffd23f", cs_row, cs_row.size())
	var dhp: Array = []
	for ti in range(MapperCheat.S20Health.S20_PRESETS.size()):
		var p: Dictionary = MapperCheat.S20Health.S20_PRESETS[ti]
		var on_d: bool = shop.dbg_s20_hp == ti
		dhp.append([str(p["btn"]), str(p["col"]) if on_d else "#6f7db8", "dbg_s20_hp", ti, on_d])
	y = _row(shop, gfx, y, "S20 HP", "#ffd23f", dhp, dhp.size()) + 3.0

	# Bonus 01 (L1L1TH.ERR / Kobaryo).
	y = _section(gfx, y, "BONUS 01 - L1L1TH.ERR (KOBARYO)", "#00eeff")
	y = _row(shop, gfx, y, "LANCER", "#00eeff", [
		["B01 DIRECT", "#00eeff", "dbg_screen", "b01_direct", true],
		["B01 PACTE", "#ff66ab", "dbg_screen", "b01_pact", false],
	], 2)
	var bhp: Array = []
	for bi in range(B01Hp.PRESETS.size()):
		var bp: Dictionary = B01Hp.PRESETS[bi]
		var on_b: bool = shop.dbg_b01_hp == bi
		bhp.append([str(bp["btn"]), str(bp["col"]) if on_b else "#6f7db8", "dbg_b01_hp", bi, on_b])
	y = _row(shop, gfx, y, "B01 HP", "#00eeff", bhp, bhp.size())
	return y

static func _draw_special(shop: RefCounted, gfx: ArcadeGfx, y: float) -> float:
	y = _section(gfx, y, "FORCER DES COMPORTEMENTS IA", "#ff8a3d")
	var songs: Array = []
	for k in ["", "mel", "gli", "bat", "syn", "acc", "gam", "reb", "squ"]:
		songs.append(["RND" if k.is_empty() else k.to_upper(), "#ff8a3d" if shop.dbg_suno_force == k else "#6f7db8", "dbg_suno_force", k, shop.dbg_suno_force == k])
	y = _row(shop, gfx, y, "SUNO", "#ff8a3d", songs, songs.size())
	y = _row(shop, gfx, y, "GEMMA", "#35e0ff", [
		["GEMMA DROP : ON" if shop.dbg_gemma_force else "GEMMA DROP : OFF", "#3dffb0" if shop.dbg_gemma_force else "#6f7db8", "dbg_toggle", "gemma", shop.dbg_gemma_force],
	], 1)
	var trios: Array = []
	for tv in [-1, 0, 1, 2]:
		var on_t: bool = shop.dbg_trio_force == tv
		trios.append(["RND" if tv < 0 else "VAR %d" % tv, "#ffd23f" if on_t else "#6f7db8", "dbg_trio_force", tv, on_t])
	y = _row(shop, gfx, y, "TRIO", "#ffd23f", trios, trios.size())
	var ernies: Array = []
	for ev in [-1, 0, 1, 2]:
		var on_e: bool = shop.dbg_ernie_force == ev
		ernies.append(["RND" if ev < 0 else "SCENE %d" % ev, "#b26bff" if on_e else "#6f7db8", "dbg_ernie_force", ev, on_e])
	y = _row(shop, gfx, y, "ERNIE", "#b26bff", ernies, ernies.size()) + 4.0

	y = _section(gfx, y, "TERMINAL OVERDRIVE / PORTES", "#35e0ff")
	y = _row(shop, gfx, y, "PORTES", "#35e0ff", [
		["TERMINAL CLAUDE", "#35e0ff", "dbg_screen", "gate_claude", false],
		["GROK 1% TROLL", "#ff2f4f", "dbg_screen", "gate_grok", false],
	], 2)
	return y

static func _draw_save(shop: RefCounted, gfx: ArcadeGfx, y: float, save: SaveData) -> float:
	y = _section(gfx, y, "CHATS / SCENES D'HISTOIRE", "#ff6fbb")
	y = _row(shop, gfx, y, "HISTOIRE", "#ff6fbb", [
		["CHAT PLOT", "#ff6fbb", "dbg_screen", "chat_plot", false],
		["CHAT MAPPER", "#ff66ab", "dbg_screen", "chat_mapper", false],
		["CHAT FINAL", "#ff2f4f", "dbg_screen", "chat_final", false],
	], 3)
	y = _row(shop, gfx, y, "FINS", "#ffd23f", [
		["CHAT FIN", "#ff6fbb", "dbg_screen", "chat_after", false],
		["CHAT PRO", "#ffd23f", "dbg_screen", "chat_pro", false],
		["RESET CHATS", "#ff8a3d", "dbg_screen", "reset_chats", false],
	], 3) + 4.0

	y = _section(gfx, y, "PROFIL / DEBLOCAGES (DEBUG)", "#3dffb0")
	y = _row(shop, gfx, y, "DEBLOC.", "#3dffb0", [
		["UNLOCK ALL", "#3dffb0", "dbg_unlock", null, false],
		["UNLOCK S20", "#ffd23f", "dbg_unlock_s20", null, bool(save.secret.get("final_chat", false))],
		["UNLOCK B01", "#00eeff", "dbg_unlock_b01", null, bool(save.secret.get("sys_404_clear", false))],
		["LOCK ALL", "#ff5263", "dbg_lock", null, false],
	], 4)
	y = _row(shop, gfx, y, "OUTILS", "#35e0ff", [
		["+10000 TOKENS", "#ffd23f", "dbg_coins", null, false],
		["RETOUR MENU", "#35e0ff", "dbg_screen", "menu", false],
	], 2)
	return y

static func _seen(y: float) -> bool:
	return y > VISIBLE_MIN_Y_PX and y < VISIBLE_MAX_Y_PX

# One row of the debug page: label in column 0 of 6, then n equal buttons (or full width when title is empty).
static func _row(shop: RefCounted, gfx: ArcadeGfx, y: float, title: String, col: String, buttons: Array, n: int) -> float:
	if _seen(y):
		var from: float = ArcadeGfx.LEFT if title.is_empty() else ArcadeGfx.cell(1, 6, 0.0, 0.0).position.x
		if not title.is_empty():
			gfx.draw_text(title, ArcadeGfx.LEFT, y + 3.0, col)
		for i in range(buttons.size()):
			var b: Array = buttons[i]
			shop._cell(gfx, ArcadeGfx.cell(i, n, y, BTN_HEIGHT_PX, 1, 4.0 if n < 8 else 2.0, from), str(b[0]), str(b[1]), str(b[2]), b[3], bool(b[4]))
	return y + ROW_STEP_PX
