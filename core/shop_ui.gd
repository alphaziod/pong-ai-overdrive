class_name ShopOverlay
extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

# Direct port of Shop, Purse, PACKS, ICONES, PAID (boutique.js) and DBG (debug.js).
# Renders directly onto the HUD Canvas2D with live previews; page views live in shop_views.gd and F2 debug lives in debug_menu_ui.gd.

const AlbumView = preload("res://core/shop/album_view.gd")
const DebugMenuUI = preload("res://core/shop/debug_menu_ui.gd")
const LoreView = preload("res://core/shop/lore_view.gd")
const ShopViews = preload("res://core/shop/shop_views.gd")

# Economy tuning (2026-12-31 rebalance ~x3): boosters and special bosses feel earned while payouts stay steady.
# Token price per 2-item booster pack across all 4 cosmetic categories.
const BOOSTER_COST: int = 3000
const BOSS_PAY: int = 200 # Overdrive tokens awarded per beaten boss.
const RUN_PAY: int = 2000 # Completion bonus for clearing the final Overdrive stage.
# Token refund granted when a booster rolls an already-owned item (scaled to ~x3 booster cost).
const REFUND: Dictionary = {"commune": 250, "rare": 600, "ultra": 1200, "prismatic": 2500}
const PER_PACK: int = 2
const GAIN_MAX: int = 900

# 4-tier rarity table: UP (Ultra Prismatique, 3% very rare), UR (Ultra Rare, 14%), R (Rare, 28%), C (Commune, 55%).
# Non-card pools (icons, bars, names) without "prismatic" automatically normalize across UR/R/C in pick_item().
const RANG: Dictionary = {
	"prismatic": {"n": "ULTRA PRISMATIQUE", "s": "UP", "c": "#ff55ff", "p": 3},
	"ultra": {"n": "ULTRA RARE", "s": "UR", "c": "#ffd23f", "p": 14},
	"rare": {"n": "RARE", "s": "R", "c": "#35e0ff", "p": 28},
	"commune": {"n": "COMMUNE", "s": "C", "c": "#a9b6e0", "p": 55},
}

const PAID_INFO: Dictionary = {
	"suno": {
		"what": "IL TIRE EN MUSIQUE",
		"how": ["8 MINI-JEUX DANS SES TIRS", "NOTES, RUBAN, BATTERIE, ACCENTS...", "LA DERNIERE NOTE EST LA BALLE", "UN RATE : TA FRAPPE EST NULLE", "6 PARFAITS : IL EST SONNE"],
	},
	"mapper": {
		"what": "IL MAPPE LE TERRAIN EN DIRECT",
		"how": ["CERCLE : ESPACE QUAND IL SE FERME", "300 : LA BALLE FONCE SUR LUI", "RATE : IL REPREND LA BALLE", "REVERSE : CERCLE RATE, GROSSE MINE", "EVENT RELAX : MONTRE TON AIM"],
	},
}

const ICONES_RAW: Array = [
	["boom", "CERVEAU EXPLOSE", "ultra"], ["cool", "COOL", "ultra"], ["hype", "HYPE", "ultra"],
	["ko", "K.O.", "ultra"], ["love", "LOVE", "ultra"], ["boba", "BOBA", "rare"],
	["choc", "CHOC", "rare"], ["colere", "COLERE", "rare"], ["cookie", "COOKIE", "rare"],
	["coucou", "COUCOU", "rare"], ["dort", "DODO", "rare"], ["paix", "PAIX", "rare"],
	["palm", "FACEPALM", "rare"], ["panik", "PANIQUE", "rare"], ["pleure", "LARMES", "rare"],
	["plz", "PITIE", "rare"], ["rire", "MDR", "rare"], ["salut", "SALUT", "rare"],
	["think", "HMM", "rare"], ["timide", "TIMIDE", "rare"], ["afrique_du_sud", "AFRIQUE DU SUD", "commune"],
	["algerie", "ALGERIE", "commune"], ["allemagne", "ALLEMAGNE", "commune"], ["argentine", "ARGENTINE", "commune"],
	["bangladesh", "BANGLADESH", "commune"], ["bresil", "BRESIL", "commune"], ["canada", "CANADA", "commune"],
	["chine", "CHINE", "commune"], ["colombie", "COLOMBIE", "commune"], ["coree_du_sud", "COREE DU SUD", "commune"],
	["egypte", "EGYPTE", "commune"], ["espagne", "ESPAGNE", "commune"], ["etats_unis", "ETATS-UNIS", "commune"],
	["france", "FRANCE", "commune"], ["inde", "INDE", "commune"], ["indonesie", "INDONESIE", "commune"],
	["irak", "IRAK", "commune"], ["iran", "IRAN", "commune"], ["italie", "ITALIE", "commune"],
	["japon", "JAPON", "commune"], ["maroc", "MAROC", "commune"], ["mexique", "MEXIQUE", "commune"],
	["nigeria", "NIGERIA", "commune"], ["pakistan", "PAKISTAN", "commune"], ["philippines", "PHILIPPINES", "commune"],
	["royaume_uni", "ROYAUME-UNI", "commune"], ["russie", "RUSSIE", "commune"], ["thailande", "THAILANDE", "commune"],
	["turquie", "TURQUIE", "commune"], ["vietnam", "VIETNAM", "commune"],
]

# Re-exported debug presets so external callers (mode_launcher.gd, tests) keep referencing ShopOverlay.DEBUG_*.
const DEBUG_PAGES: Array = DebugMenuUI.PAGES
const DEBUG_PLACES: Array[int] = DebugMenuUI.PLACES
const DEBUG_OSU_MODES: Array = DebugMenuUI.OSU_MODES
const DEBUG_S20_CS: Dictionary = DebugMenuUI.S20_CS_MAP
const DEBUG_S20_CS_LIST: Array[float] = DebugMenuUI.S20_CS_LIST

const CLICK_HITBOX_PAD_PX: float = 4.0
const SCROLL_DURATION_MS := 110.0
const SCROLL_STEP_PX: float = 24.0

static var _cartes: Array[Dictionary] = []
static var _icones: Array[Dictionary] = []

var debug_on: bool = false
var open: bool = false
var tab: String = "shop" # shop, bosses, album, icones, barres, pseudos, succes, lore, debug, reveal
var scroll_y: float = 0.0
var visible_y := 0.0
var _scroll_start := 0.0
var _scroll_ms := 0
var _scroll_max: float = 0.0 # Clamps scroll so pages never scroll past their content.
var reveal_cards: Array[Dictionary] = []
var reveal_kind: String = "cards"
var zoomed_card: Dictionary = {}
var album_cat: String = "all" # all, os, tech, soft, ai
var album_rar: String = "all" # all, prismatic, ultra, rare, commune
var lore_quotes: Dictionary = {} # boss_id -> active quote index cycled by clicking a boss dossier
var rng := PongRNG.new(777)
var _zones: Array[Dictionary] = []

# Debug state exposed on ShopOverlay for ModeLauncher & tests.
var dbg_page: String = "boss" # boss, extra, special, save
var dbg_over: bool = true
var dbg_place: int = 10
var dbg_god: bool = false
var dbg_fast: bool = true
var dbg_rage: bool = false
var dbg_pro: bool = false
var dbg_show: bool = false
var dbg_tube: int = -1
var dbg_mapper_only: String = ""
var dbg_mapper_force: Variant = null
var dbg_suno_force: String = ""
var dbg_attack: String = ""
var dbg_gemma_force: bool = false
var dbg_trio_force: int = -1
var dbg_ernie_force: int = -1
var dbg_ernie_side: int = -1
var dbg_s20_hp: int = 1
var dbg_s20_cs: float = 4.5
var dbg_s20_crash: bool = true
var dbg_b01_hp: int = 0
var dbg_osu_stake: int = 10

static func cartes() -> Array[Dictionary]:
	if _cartes.is_empty():
		var txt: String = FileAccess.get_file_as_string("res://assets/data/cartes.json")
		if not txt.is_empty():
			var p: Variant = JSON.parse_string(txt)
			if p is Array:
				for item in p:
					if item is Dictionary:
						_cartes.append(item)
	return _cartes

static func icones() -> Array[Dictionary]:
	if _icones.is_empty():
		for item in ICONES_RAW:
			_icones.append({"id": "i-" + str(item[0]), "icon": "arch-" + str(item[0]), "nom": str(item[1]), "rarete": str(item[2])})
	return _icones

static func teintes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in ArcadeGfx.NICK_STYLES:
		if str(c["pseudo"]) != "vert":
			out.append(c)
	return out

static func tirage_barres() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in Barres.PLAYER_BARS:
		if str(c["barre"]) != "vert":
			out.append(c)
	return out

static func gain_for_fight(f: OverdriveFight) -> int:
	if f == null or f.auto:
		return 0
	if f.beta or (f.run_mode and (f.trial or f.own_course)): # Debug/trial fights never pay tokens.
		return 0
	if f.run_mode:
		return boss_pay(f) + RUN_PAY * (2 if f.pro else 1) if f.outcome == "win" else 0
	var pay: float = float(ArcadeGfx.LEVELS[clampi(f.level_idx, 0, ArcadeGfx.LEVELS.size() - 1)].get("pay", 1.0)) if not f.boss else 1.4
	var won: bool = f.over and f.score[0] > f.score[1]
	var raw: int = roundi(float(f.score[0] * 45 + (200 if won else 0) + (50 if f.over else 0)) * pay)
	return mini(GAIN_MAX, maxi(0, raw))

static func boss_pay(f: OverdriveFight) -> int:
	if f == null or f.auto or f.beta or f.trial or f.own_course or not f.run_mode:
		return 0
	return BOSS_PAY * (2 if f.pro else 1)

func pool_for(kind: String) -> Array[Dictionary]:
	match kind:
		"cards": return cartes()
		"icons": return icones()
		"bars": return tirage_barres()
		"names": return teintes()
		_: return cartes()

func pick_item(pool: Array[Dictionary]) -> Dictionary:
	if pool.is_empty():
		return {}
	var by_r: Dictionary = {"prismatic": [], "ultra": [], "rare": [], "commune": []}
	for item in pool:
		var r: String = str(item.get("rarete", "commune"))
		if by_r.has(r):
			by_r[r].append(item)
	var avail: Array[String] = []
	var total_p: int = 0
	for r in ["prismatic", "ultra", "rare", "commune"]:
		if not by_r[r].is_empty():
			avail.append(r)
			total_p += int(RANG[r]["p"])
	if avail.is_empty() or total_p <= 0:
		return pool[rng.next_int(pool.size())]
	var x: float = rng.next() * float(total_p)
	var picked_r: String = avail[0]
	for r in avail:
		x -= float(RANG[r]["p"])
		if x < 0.0:
			picked_r = r
			break
	var bucket: Array = by_r[picked_r]
	return bucket[rng.next_int(bucket.size())]

func buy_pack(save: SaveData, trophies: Trophies, kind: String, sounds: PongSoundBoard = null) -> Array[Dictionary]:
	var pool: Array[Dictionary] = pool_for(kind)
	if save == null or save.coins < BOOSTER_COST or pool.is_empty():
		return []
	save.coins -= BOOSTER_COST
	save.stats["pack"] = int(save.stats.get("pack", 0)) + 1
	save.stats["spent"] = int(save.stats.get("spent", 0)) + BOOSTER_COST
	var out: Array[Dictionary] = []
	for i in range(PER_PACK):
		var missing: Array[Dictionary] = pool.filter(func(it: Dictionary) -> bool: return int(save.own.get(str(it["id"]), 0)) == 0)
		var c: Dictionary = pick_item(missing if i == 0 and not missing.is_empty() else pool) # Guarantee at least 1 unowned item per pack.
		var cid: String = str(c["id"])
		var n: int = int(save.own.get(cid, 0)) + 1
		save.own[cid] = n
		var back: int = int(REFUND.get(str(c.get("rarete", "commune")), 0)) if n > 1 else 0
		save.coins += back
		if n > 1 and trophies != null:
			trophies.fact["double"] = true
		out.append({"c": c, "n": n, "back": back, "flipped": false})
	save.write_save()
	if sounds != null:
		sounds.play("boom")
		sounds.play("coin_2tone") # V3-C03: shop coin
	reveal_cards = out
	reveal_kind = kind
	tab = "reveal"
	_jump(0.0)
	return out

func hire_boss(save: SaveData, boss_id: String, sounds: PongSoundBoard = null) -> int:
	if save == null:
		return 0
	var ai: Dictionary = CheatRegistry.ai_info(boss_id)
	var cost: int = int(ai.get("paid", 0))
	if cost <= 0 or int(save.own.get("x-" + boss_id, 0)) > 0 or save.coins < cost:
		return 0
	save.coins -= cost
	save.own["x-" + boss_id] = 1
	save.stats["spent"] = int(save.stats.get("spent", 0)) + cost
	save.write_save()
	if sounds != null:
		sounds.play("smash")
		sounds.play("win")
		sounds.play("coin_2tone") # V3-C03: shop coin
	return cost

func unlock_all(save: SaveData) -> void:
	if save == null:
		return
	for c in cartes():
		save.own[str(c["id"])] = maxi(1, int(save.own.get(str(c["id"]), 0)))
	for c in icones():
		save.own[str(c["id"])] = maxi(1, int(save.own.get(str(c["id"]), 0)))
	for c in tirage_barres():
		save.own[str(c["id"])] = maxi(1, int(save.own.get(str(c["id"]), 0)))
	for c in teintes():
		save.own[str(c["id"])] = maxi(1, int(save.own.get(str(c["id"]), 0)))
	for a in Trophies.ACH:
		if not save.done.has(str(a["id"])):
			save.done.append(str(a["id"]))
	save.unlock_all()

func lock_all(save: SaveData) -> void:
	if save == null:
		return
	save.own.clear()
	save.coins = SaveData.STARTING_COINS
	save.done.clear()
	save.equipped_face = "arch-app"
	save.equipped_bar = "vert"
	save.equipped_nick = "vert"
	save.write_save()

func show(target_tab: String, save: SaveData, trophies: Trophies = null) -> void:
	open = true
	tab = target_tab
	_jump(0.0)
	_scroll_max = 0.0
	zoomed_card = {}
	if target_tab == "shop" and save != null and save.coins < BOOSTER_COST and trophies != null:
		trophies.fact["window"] = true
	if target_tab == "succes" and trophies != null:
		trophies.fact["look"] = true

func hide() -> void:
	open = false
	zoomed_card = {}

func _jump(y: float) -> void:
	scroll_y = y
	visible_y = y
	_scroll_start = y

func scroll(delta_y: float) -> void:
	_scroll_start = visible_y
	_scroll_ms = Time.get_ticks_msec()
	scroll_y = clampf(scroll_y + delta_y, 0.0, _scroll_max)

func _add_zone(x: float, y: float, w: float, h: float, act: String, arg: Variant = null) -> void:
	_zones.append({"x": x, "y": y, "w": w, "h": h, "act": act, "arg": arg})

func handle_click(gx: float, gy: float, game: Node) -> bool:
	if not open:
		return false
	if not zoomed_card.is_empty():
		zoomed_card = {}
		if game.sounds != null:
			game.sounds.play("move")
		return true
	if tab == "album" and (gx < ArcadeGfx.LEFT or gx > ArcadeGfx.RIGHT):
		return true
	var top: float = AlbumView.CLIP_TOP_Y_PX if tab == "album" else UI.CONTENT
	var in_grid: bool = gy >= top and gy < UI.FOOT
	for pad in [0.0, CLICK_HITBOX_PAD_PX]: # Second pass with small padding forgives near-miss edge clicks.
		for i in range(_zones.size() - 1, -1, -1):
			var z: Dictionary = _zones[i]
			if z.act.begins_with("dbg_") and not in_grid:
				continue
			# Forgive narrow gaps between tiles, never a click in a fixed bar.
			if pad > 0 and not in_grid and z.act in ["zoom", "equip_face", "equip_bar", "equip_nick", "lore_quote", "lore_jump"]:
				continue
			if Rect2(float(z["x"]), float(z["y"]), float(z["w"]), float(z["h"])).grow(pad).has_point(Vector2(gx, gy)):
				_run_action(str(z["act"]), z["arg"], game)
				return true
	return true

func handle_key(keycode: int, game: Node) -> bool:
	if not open:
		return false
	if keycode == KEY_ESCAPE:
		if not zoomed_card.is_empty():
			zoomed_card = {}
		else:
			hide()
		return true
	if keycode == KEY_F2:
		hide()
		return true
	if keycode == KEY_UP or keycode == KEY_W or keycode == KEY_Z:
		scroll(-SCROLL_STEP_PX)
		return true
	if keycode == KEY_DOWN or keycode == KEY_S:
		if keycode == KEY_S and tab != "succes":
			show("succes", game.save, game.trophies)
		else:
			scroll(SCROLL_STEP_PX)
		return true
	if keycode == KEY_B:
		show("shop", game.save, game.trophies)
	elif keycode == KEY_C:
		show("album", game.save, game.trophies)
	elif keycode == KEY_I:
		show("icones", game.save, game.trophies)
	elif keycode == KEY_R:
		show("barres", game.save, game.trophies)
	elif keycode == KEY_P:
		show("pseudos", game.save, game.trophies)
	elif keycode == KEY_L or keycode == KEY_H:
		show("lore", game.save, game.trophies)
	elif keycode == KEY_SPACE or keycode == KEY_ENTER:
		if tab == "reveal":
			for card in reveal_cards:
				if not bool(card["flipped"]):
					_flip_card(card, game)
					return true
			show("shop", game.save, game.trophies)
	return true

func _flip_card(entry: Dictionary, game: Node) -> void:
	entry["flipped"] = true
	if game.sounds != null:
		var r: String = str(entry["c"].get("rarete", "commune"))
		if r == "prismatic":
			game.sounds.play("smash")
			game.sounds.play("win")
			game.sounds.play("power")
		elif r == "ultra":
			game.sounds.play("smash")
			game.sounds.play("win")
		else:
			game.sounds.play("combo", 2)

func _run_action(act: String, arg: Variant, game: Node) -> void:
	var save: SaveData = game.save
	var sounds: PongSoundBoard = game.sounds
	if sounds != null:
		sounds.play("move")
	if DebugMenuUI.run_action(self, act, arg, game):
		return
	match act:
		"tab":
			show(str(arg), save, game.trophies)
		"close":
			hide()
		"buy_pack":
			buy_pack(save, game.trophies, str(arg), sounds)
		"flip":
			_flip_card(arg, game)
		"get_map":
			game.get_map()
		"hire":
			hire_boss(save, str(arg), sounds)
		"zoom":
			zoomed_card = arg
		"album_cat":
			album_cat = str(arg)
			_jump(0.0)
		"album_rar":
			album_rar = str(arg)
			_jump(0.0)
		"equip_face":
			save.equipped_face = str(arg)
			save.write_save()
			if sounds != null:
				sounds.play("power")
		"equip_bar":
			save.equipped_bar = str(arg)
			save.write_save()
			if sounds != null:
				sounds.play("power")
		"equip_nick":
			save.equipped_nick = str(arg)
			save.write_save()
			if sounds != null:
				sounds.play("power")
		"lore_jump":
			_jump(float(arg))
		"lore_quote":
			var bid: String = str(arg)
			lore_quotes[bid] = int(lore_quotes.get(bid, 0)) + 1
			if sounds != null:
				sounds.play("combo", 1)

func _btn(gfx: ArcadeGfx, x: float, y: float, w: float, h: float, label: String, col: String, act: String, arg: Variant = null, filled: bool = false, scale: float = 1.0) -> void:
	_cell(gfx, Rect2(x, y, w, h), label, col, act, arg, filled, scale)

func _cell(gfx: ArcadeGfx, r: Rect2, label: String, col: String, act: String, arg: Variant = null, filled: bool = false, scale: float = 1.0) -> void:
	UI.button(gfx, r, label, col, filled, scale)
	_add_zone(r.position.x, r.position.y, r.size.x, r.size.y, act, arg)

func draw(gfx: ArcadeGfx, g: Canvas2D, barres: Barres, save: SaveData, trophies: Trophies, now: float, fight: OverdriveFight = null, pointer := Vector2.INF) -> void:
	if not open:
		return
	_zones.clear()
	UI.backdrop(gfx, 0.86 if gfx.on_wall else 0.97)
	# Keep keyboard and wheel targets immediate. Draw and hit-test the same eased position.
	var t := clampf((Time.get_ticks_msec() - _scroll_ms) / SCROLL_DURATION_MS, 0, 1)
	visible_y = scroll_y if tab == "debug" else roundf(lerpf(_scroll_start, scroll_y, 1 - pow(1 - t, 3)))
	var revealed := false
	match tab:
		"shop": ShopViews.draw_shop(self, gfx, barres, save, now, BOOSTER_COST, BOSS_PAY)
		"reveal": revealed = ShopViews.draw_reveal(self, gfx, barres, save, now, RANG, BOOSTER_COST)
		"bosses": ShopViews.draw_bosses(self, gfx, barres, save, now, PAID_INFO)
		"album": _scroll_max = AlbumView.draw(self, gfx, save, cartes(), RANG, now)
		"icones": _scroll_max = ShopViews.draw_icones(self, gfx, save, icones(), RANG)
		"barres": _scroll_max = ShopViews.draw_barres(self, gfx, barres, save, now, RANG)
		"pseudos": _scroll_max = ShopViews.draw_pseudos(self, gfx, save, now, RANG)
		"succes": _scroll_max = ShopViews.draw_succes(gfx, save, visible_y)
		"lore": _scroll_max = LoreView.draw(self, gfx, save)
		"debug": _scroll_max = DebugMenuUI.draw(self, gfx, save, fight, now)

	if scroll_y > _scroll_max:
		_jump(_scroll_max)
	UI.scrollbar(gfx, AlbumView.CLIP_TOP_Y_PX if tab == "album" else UI.CONTENT, visible_y, _scroll_max)
	_navigation(gfx, save)
	match tab:
		"shop": UI.footer(gfx, "MUSIQUE : " + MusicBank.title_of("funky"), "#ffd36b")
		"reveal": UI.footer(gfx, "ENTREE   RETOUR BOUTIQUE" if revealed else "ENTREE   CARTE SUIVANTE")
		"bosses": UI.footer(gfx, "UN BOSS ACHETE REJOINT L'OVERDRIVE POUR TOUJOURS")
		"succes": UI.footer(gfx, "SUCCES %d / %d  -  HAUT/BAS : DEFILER" % [trophies.done_count(save), trophies.total_count()], "#ffd23f")
		"lore": UI.footer(gfx, "LORE IA %d / %d  -  MOLETTE / HAUT-BAS : DEFILER" % [LoreView.beaten_count(save), LoreView.entries().size()], "#ffe45c")
		"icones", "barres", "pseudos", "debug": UI.footer(gfx, "MOLETTE / HAUT-BAS : DEFILER" if _scroll_max > 0.0 else "")
		"album": UI.footer(gfx, "CARTES %d / %d  -  MOLETTE / HAUT-BAS : DEFILER" % [AlbumView.owned_count(save, cartes()), cartes().size()], "#35e0ff")

	if not zoomed_card.is_empty():
		AlbumView.draw_zoom(gfx, g, save, zoomed_card, RANG, now)
	else:
		for zone in _zones:
			var box := Rect2(zone.x, zone.y, zone.w, zone.h)
			if box.has_point(pointer) and box.size.y >= 8:
				gfx.rect(zone.x, zone.y, 2, zone.h, "#ffffff")
				gfx.rect(zone.x + zone.w - 2, zone.y, 2, zone.h, "#ffffff")
				break

func _navigation(gfx: ArcadeGfx, save: SaveData) -> void:
	var nav := [
		["shop", "BOUTIQUE", UI.GOLD, "shop"],
		["album", "CARTES", UI.CYAN, "album"],
		["icones", "ICONES", UI.VIOLET, "icones"],
		["barres", "BARRES", "#ff8a3d", "barres"],
		["pseudos", "PSEUDO", UI.PINK, "pseudos"],
		["succes", "SUCCES", UI.MINT, "wins"],
		["lore", "LORE", UI.VIOLET, "lore"],
	]
	if save.has_been_overdrive() or tab in ["bosses", "debug"]:
		nav.insert(1, ["bosses", "BOSS", UI.PINK, "over"])
	if debug_on or tab == "debug":
		nav.append(["debug", "F2", "#c8ff3d", "settings"])
	var titles := {"album": "COLLECTION", "lore": "LORE IA", "debug": "SLOPBOX DEVKIT", "reveal": "BOOSTER"}
	# Mask the scrolled content before painting tabs last for click priority.
	gfx.rect(0, 0, 400, UI.CONTENT, UI.BAR)
	for i in nav.size():
		var entry: Array = nav[i]
		var active: bool = entry[0] == ("shop" if tab == "reveal" else tab)
		if active:
			UI.header(gfx, entry[3], titles.get(tab, entry[1]), entry[2])
		var box := ArcadeGfx.cell(i, nav.size(), 20, 11, 1, 2)
		var icon: String = entry[3]
		var size := minf(1, (box.size.x - 12) / gfx.text_width(entry[1]))
		UI.button(gfx, box, "", entry[2], active)
		UI.Icons.draw(gfx.g, icon, box.position + Vector2(6, 5), 1 if icon in ["icones", "barres", "pseudos"] else 0.5)
		gfx.mid(entry[1], box.get_center().x + 4, 23, UI.NAVY if active else UI.TEXT, size)
		_add_zone(box.position.x, box.position.y, box.size.x, box.size.y, "tab", entry[0])
	gfx.rect(224, 2, 88, 14, UI.TILE)
	UI.coin(gfx, 233, 9)
	gfx.right("%d TOKENS" % save.coins, 307, 7, UI.GOLD)
	_btn(gfx, 318, 2, 70, 14, "ECHAP   RETOUR", UI.PINK, "close")
