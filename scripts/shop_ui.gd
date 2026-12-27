class_name ShopOverlay
extends RefCounted

# Direct port of Shop, Purse, PACKS, ICONES, PAID (boutique.js) and DBG (debug.js).
# Renders directly onto the HUD Canvas2D with live pixel-art previews of cards, icons, paddles, and nick colours.

# Money (owner, 2026-12-26: "a better balance"). Before: 1.17 million tokens for the whole collection, and a whole Overdrive run paid like one game.
const BOOSTER_COST: int = 1000
const BOSS_PAY: int = 200 # Overdrive, paid at each boss beaten
const RUN_PAY: int = 2000 # and for the last one
const REFUND: Dictionary = {"commune": 100, "rare": 250, "ultra": 500} # a duplicate gives tokens back
const PER_PACK: int = 2
const GAIN_MAX: int = 900

const RANG: Dictionary = {
	"ultra": {"n": "ULTRA RARE", "c": "#ffd23f", "p": 5},
	"rare": {"n": "RARE", "c": "#35e0ff", "p": 20},
	"commune": {"n": "COMMUNE", "c": "#a9b6e0", "p": 75},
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

static var _cartes: Array[Dictionary] = []
static var _icones: Array[Dictionary] = []

var debug_on: bool = false
var open: bool = false
var tab: String = "shop" # shop, bosses, album, icones, barres, pseudos, succes, debug, reveal
var scroll_y: float = 0.0
var _scroll_max: float = 0.0 # it used to scroll forever, down to an empty page
var reveal_cards: Array[Dictionary] = []
var reveal_kind: String = "cards"
var zoomed_card: Dictionary = {}
var rng := PongRNG.new(777)
var _zones: Array[Dictionary] = []

# Debug state matching debug.js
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

# boutique.js:6 - gain(s)
static func gain_for_fight(f: OverdriveFight) -> int:
	if f == null or f.auto:
		return 0
	if f.beta or (f.run_mode and (f.trial or f.own_course)): # the debug app never earns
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

# boutique.js:27 - Purse.pick(ALL)
func pick_item(pool: Array[Dictionary]) -> Dictionary:
	if pool.is_empty():
		return {}
	var by_r: Dictionary = {"ultra": [], "rare": [], "commune": []}
	for item in pool:
		var r: String = str(item.get("rarete", "commune"))
		if by_r.has(r):
			by_r[r].append(item)
	if by_r["commune"].is_empty():
		return pool[rng.next_int(pool.size())]
	var avail: Array[String] = []
	var total_p: int = 0
	for r in ["ultra", "rare", "commune"]:
		if not by_r[r].is_empty():
			avail.append(r)
			total_p += int(RANG[r]["p"])
	var x: float = rng.next() * float(total_p)
	var picked_r: String = avail[0]
	for r in avail:
		x -= float(RANG[r]["p"])
		if x < 0.0:
			picked_r = r
			break
	var bucket: Array = by_r[picked_r]
	return bucket[rng.next_int(bucket.size())]

# boutique.js:29 - Purse.buy(kind)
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
		var c: Dictionary = pick_item(missing if i == 0 and not missing.is_empty() else pool) # the first one is always new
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
	reveal_cards = out
	reveal_kind = kind
	tab = "reveal"
	scroll_y = 0.0
	return out

# boutique.js:31 - Purse.hire(a)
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
	save.coins = BOOSTER_COST
	save.done.clear()
	save.equipped_face = "arch-app"
	save.equipped_bar = "vert"
	save.equipped_nick = "vert"
	save.write_save()

func show(target_tab: String, save: SaveData, trophies: Trophies = null) -> void:
	open = true
	tab = target_tab
	scroll_y = 0.0
	_scroll_max = 0.0
	zoomed_card = {}
	if target_tab == "shop" and save != null and save.coins < BOOSTER_COST and trophies != null:
		trophies.fact["window"] = true
	if target_tab == "succes" and trophies != null:
		trophies.fact["look"] = true

func hide() -> void:
	open = false
	zoomed_card = {}

func scroll(delta_y: float) -> void:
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
	for pad in [0.0, 4.0]: # a click just beside a button still counts
		for i in range(_zones.size() - 1, -1, -1):
			var z: Dictionary = _zones[i]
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
		scroll(-24.0)
		return true
	if keycode == KEY_DOWN or keycode == KEY_S:
		if keycode == KEY_S and tab != "succes":
			show("succes", game.save, game.trophies)
		else:
			scroll(24.0)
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
		if r == "ultra":
			game.sounds.play("smash")
			game.sounds.play("win")
		else:
			game.sounds.play("combo", 2)

func _run_action(act: String, arg: Variant, game: Node) -> void:
	var save: SaveData = game.save
	var sounds: PongSoundBoard = game.sounds
	if sounds != null:
		sounds.play("move")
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
		"dbg_toggle":
			match str(arg):
				"over": dbg_over = not dbg_over
				"god": dbg_god = not dbg_god
				"fast": dbg_fast = not dbg_fast
				"rage": dbg_rage = not dbg_rage
				"pro": dbg_pro = not dbg_pro
				"show": dbg_show = not dbg_show
				"gemma": dbg_gemma_force = not dbg_gemma_force
		"dbg_place":
			dbg_place = int(arg)
		"dbg_mapper_force":
			dbg_mapper_force = arg
			game._debug_choices()
		"dbg_suno_force":
			dbg_suno_force = str(arg)
			game._debug_choices()
		"dbg_attack":
			dbg_attack = str(arg)
			game._debug_choices()
		"dbg_ernie_force":
			dbg_ernie_force = int(arg)
			game._debug_choices()
		"dbg_boss":
			hide()
			dbg_attack = "" # an attack is chosen for one fight, not for all the next ones
			game.debug_launch_boss(str(arg))
		"dbg_match":
			hide()
			game.debug_match_action(str(arg))
		"dbg_screen":
			hide()
			game.debug_open_screen(str(arg))
		"dbg_unlock":
			unlock_all(save)
			game._sync_menu_ui()
		"dbg_lock":
			lock_all(save)
			game._sync_menu_ui()
		"dbg_coins":
			save.coins += 10000
			save.write_save()
			game._sync_menu_ui()

func _btn(gfx: ArcadeGfx, x: float, y: float, w: float, h: float, label: String, col: String, act: String, arg: Variant = null, filled: bool = false, scale: float = 1.0) -> void:
	_cell(gfx, Rect2(x, y, w, h), label, col, act, arg, filled, scale)

func _cell(gfx: ArcadeGfx, r: Rect2, label: String, col: String, act: String, arg: Variant = null, filled: bool = false, scale: float = 1.0) -> void:
	gfx.button(r, label, col, filled, scale)
	_add_zone(r.position.x, r.position.y, r.size.x, r.size.y, act, arg)

# The line at the bottom of every page: what scrolls slides under it.
func _foot(gfx: ArcadeGfx, text: String, col: String = "#7f8fc0") -> void:
	gfx.rect(-ArcadeGfx.SIDE, 242.0, ArcadeGfx.WW, 14.0, "#0e1538")
	gfx.rect(-ArcadeGfx.SIDE, 242.0, ArcadeGfx.WW, 1.0, "#33407a")
	gfx.mid(text, 200.0, 247.0, col)

func draw(gfx: ArcadeGfx, g: Canvas2D, barres: Barres, save: SaveData, trophies: Trophies, now: float, fight: OverdriveFight = null) -> void:
	if not open:
		return
	_zones.clear()
	g.global_alpha = 0.3 if gfx.on_wall else 0.96
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#06091a")
	g.global_alpha = 1.0
	match tab:
		"shop": _draw_shop(gfx, barres, save, now)
		"reveal": _draw_reveal(gfx, barres, now)
		"bosses": _draw_bosses(gfx, barres, save, now)
		"album": _draw_album(gfx, save)
		"icones": _draw_icones(gfx, save)
		"barres": _draw_barres(gfx, barres, save, now)
		"pseudos": _draw_pseudos(gfx, save, now)
		"succes": _draw_succes(gfx, save, trophies)
		"debug": _draw_debug(gfx, save, fight)

	# Last, so that what is scrolled slides under it: it used to cover the tabs and to steal their clicks.
	# Top header bar + coin counter
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, 28.0, "#0e1538")
	gfx.rect(-ArcadeGfx.SIDE, 28.0, ArcadeGfx.WW, 1.0, "#35e0ff")
	var titles: Dictionary = {
		"shop": "BOUTIQUE", "bosses": "BOSS", "album": "COLLECTION", "icones": "ICONES",
		"barres": "BARRES", "pseudos": "PSEUDO", "succes": "SUCCES", "debug": "DEBUG", "reveal": "BOOSTER",
	}
	gfx.draw_text(str(titles.get(tab, "BOUTIQUE")), ArcadeGfx.LEFT, 4.0, "#35e0ff", 1.5)
	gfx.right("%d TOKENS" % save.coins, ArcadeGfx.RIGHT, 5.0, "#ffd23f")
	var nav: Array = [
		["shop", "BOUTIQUE", "#ffd23f"],
		["album", "CARTES", "#35e0ff"],
		["icones", "ICONES", "#b26bff"],
		["barres", "BARRES", "#ff8a3d"],
		["pseudos", "PSEUDO", "#ff6fbb"],
		["succes", "SUCCES", "#3dffb0"],
	]
	if save.has_been_overdrive() or tab == "bosses" or tab == "debug":
		nav.insert(1, ["bosses", "BOSS", "#ff66ab"])
	if debug_on:
		nav.append(["debug", "F2", "#c8ff3d"])
	for i in range(nav.size()):
		_cell(gfx, ArcadeGfx.cell(i, nav.size() + 1, 14.0, 11.0, 1, 2.0), str(nav[i][1]), str(nav[i][2]), "tab", str(nav[i][0]), tab == str(nav[i][0]))
	_cell(gfx, ArcadeGfx.cell(nav.size(), nav.size() + 1, 14.0, 11.0, 1, 2.0), "RETOUR", "#ff3fa4", "close")
	match tab:
		"shop": _foot(gfx, "MUSIQUE : " + MusicBank.title_of("funky"), "#ffd36b")
		"bosses": _foot(gfx, "UN BOSS ACHETE REJOINT L'OVERDRIVE POUR TOUJOURS")
		"succes": _foot(gfx, "SUCCES %d / %d  -  HAUT/BAS : DEFILER" % [trophies.done_count(save), trophies.total_count()], "#ffd23f")
		"icones", "barres", "pseudos", "debug": _foot(gfx, "MOLETTE / HAUT-BAS : DEFILER" if _scroll_max > 0.0 else "")
		"album": _foot(gfx, "")

	if not zoomed_card.is_empty():
		g.global_alpha = 0.88
		gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#03040c")
		g.global_alpha = 1.0
		var zc: String = str(RANG[str(zoomed_card["rarete"])]["c"])
		gfx.rect(128.0, 22.0, 144.0, 198.0, zc)
		var tex: Texture2D = gfx.get_img("cartes/" + str(zoomed_card["id"]))
		if tex != null:
			g.image_smoothing = true
			g.draw_image(tex, 131.0, 25.0, 138.0, 192.0)
			g.image_smoothing = false
		gfx.mid(str(zoomed_card["nom"]).to_upper(), 200.0, 226.0, "#ffffff", 1.5)
		gfx.mid("CLIC : RETOUR", 200.0, 240.0, ArcadeGfx.P["muted"])

# A light that runs along a frame. The shop lives with light, nothing moves (owner).
func _run_light(gfx: ArcadeGfx, x: float, y: float, w: float, h: float, col: String, at: float) -> void:
	var g: Canvas2D = gfx.g
	var round_trip: float = 2.0 * (w + h)
	gfx.light(func() -> void:
		for i in range(26):
			var d: float = fposmod(at - float(i) * 2.0, round_trip)
			var px: float = x + (d if d < w else (w if d < w + h else (2.0 * w + h - d if d < 2.0 * w + h else 0.0)))
			var py: float = y + (0.0 if d < w else (d - w if d < w + h else (h if d < 2.0 * w + h else round_trip - d)))
			var k: float = 1.0 - float(i) / 26.0
			g.global_alpha = k * k * 0.9
			gfx.rect(px - 1.0, py - 1.0, 2.0, 2.0, "#ffffff" if i < 3 else col)
	)
	g.global_alpha = 1.0

func _draw_shop(gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float) -> void:
	var packs: Array = [
		["cards", "OS-CHAN", "2 CARTES", "#35e0ff"],
		["icons", "ARCH-CHAN", "2 ICONES", "#b26bff"],
		["bars", "BARRES", "2 BARRES", "#ff8a3d"],
		["names", "PSEUDO", "2 COULEURS", "#ff6fbb"],
	]
	var can_buy: bool = save.coins >= BOOSTER_COST
	for i in range(packs.size()):
		var pk: Array = packs[i]
		var x: float = 12.0 + float(i) * 96.0
		var y: float = 38.0
		var col: String = str(pk[3])
		gfx.rect(x, y, 88.0, 148.0, col if can_buy else "#28325a")
		gfx.rect(x + 1.0, y + 1.0, 86.0, 146.0, "#0f1636")
		gfx.rect(x + 2.0, y + 2.0, 84.0, 6.0, col)
		gfx.rect(x + 2.0, y + 140.0, 84.0, 6.0, col)
		_run_light(gfx, x, y, 88.0, 148.0, col, now * 46.0 + float(i) * 118.0)
		if pk[0] == "cards":
			var dos: Texture2D = gfx.get_img("cartes/dos")
			if dos != null:
				gfx.g.image_smoothing = true
				gfx.g.draw_image(dos, x + 20.0, y + 16.0, 48.0, 66.0)
				gfx.g.image_smoothing = false
		elif pk[0] == "icons":
			gfx.img("arch-love", x + 8.0, y + 24.0, 28.0)
			gfx.img("arch-app", x + 30.0, y + 18.0, 30.0)
			gfx.img("arch-cool", x + 52.0, y + 24.0, 28.0)
		elif pk[0] == "bars":
			var demos: Array[String] = ["laser", "pingouin", "arcenciel", "baguette", "gpu"]
			for j in range(demos.size()):
				barres.draw_player(demos[j], x + 10.0 + float(j) * 15.0, y + 22.0, 44.0, now)
		else:
			var n_demos: Array[String] = ["gamer", "feu", "or", "vapeur", "matrice"]
			for j in range(n_demos.size()):
				gfx.nick_draw(save.player_name.substr(0, 8), x + 12.0, y + 18.0 + float(j) * 11.0, 1.0, now, null, n_demos[j])
		gfx.mid(str(pk[1]), x + 44.0, y + 92.0, "#ffffff", 1.4)
		gfx.mid(str(pk[2]), x + 44.0, y + 108.0, "#ffd23f")
		if can_buy:
			_btn(gfx, x + 6.0, y + 120.0, 76.0, 14.0, "OUVRIR : %d" % BOOSTER_COST, "#ffd23f", "buy_pack", str(pk[0]))
		else:
			gfx.mid("ENCORE %d" % (BOOSTER_COST - save.coins), x + 44.0, y + 124.0, "#ff3fa4")
	gfx.mid("1 NOUVEAUTE GARANTIE  -  UN DOUBLON REND DES TOKENS", 200.0, 200.0, "#ffd23f")
	gfx.mid("PONG : ENVIRON 450 PAR PARTIE  -  OVERDRIVE : %d PAR BOSS" % BOSS_PAY, 200.0, 212.0, "#a9b6e0")

func _draw_reveal(gfx: ArcadeGfx, barres: Barres, now: float) -> void:
	var all_flipped: bool = true
	for i in range(reveal_cards.size()):
		var entry: Dictionary = reveal_cards[i]
		var c: Dictionary = entry["c"]
		var flipped: bool = bool(entry["flipped"])
		if not flipped:
			all_flipped = false
		var x: float = 72.0 + float(i) * 144.0
		var y: float = 42.0
		var r_info: Dictionary = RANG[str(c.get("rarete", "commune"))]
		var col: String = str(r_info["c"]) if flipped else "#35e0ff"
		gfx.rect(x, y, 112.0, 146.0, col)
		gfx.rect(x + 2.0, y + 2.0, 108.0, 142.0, "#0b1028")
		if not flipped:
			var dos: Texture2D = gfx.get_img("cartes/dos")
			if dos != null:
				gfx.g.image_smoothing = true
				gfx.g.draw_image(dos, x + 16.0, y + 12.0, 80.0, 110.0)
				gfx.g.image_smoothing = false
			gfx.mid("CLIC", x + 56.0, y + 128.0, "#ffd23f")
			_add_zone(x, y, 112.0, 146.0, "flip", entry)
		else:
			if c.has("barre"):
				barres.draw_player(str(c["barre"]), x + 52.0, y + 24.0, 68.0, now)
			elif c.has("pseudo"):
				gfx.nick_draw(str(c["nom"]).substr(0, 10), x + 14.0, y + 54.0, 1.4, now, null, str(c["pseudo"]))
			elif c.has("icon"):
				gfx.img(str(c["icon"]), x + 28.0, y + 26.0, 56.0)
			else:
				var tex: Texture2D = gfx.get_img("cartes/" + str(c["id"]))
				if tex != null:
					gfx.g.image_smoothing = true
					gfx.g.draw_image(tex, x + 18.0, y + 8.0, 76.0, 104.0)
					gfx.g.image_smoothing = false
			gfx.mid(str(c["nom"]).to_upper(), x + 56.0, y + 116.0, "#ffffff")
			gfx.mid(str(r_info["n"]), x + 56.0, y + 125.0, str(r_info["c"]))
			var cnt: int = int(entry["n"])
			gfx.mid("DOUBLON : +%d TOKENS" % int(entry.get("back", 0)) if cnt > 1 else "NOUVELLE !", x + 56.0, y + 135.0, "#a9b6e0" if cnt > 1 else "#3ddc97")
	if not all_flipped:
		gfx.mid("CLIQUE SUR LES CARTES", 200.0, 206.0, "#a9b6e0")
	else:
		_btn(gfx, 100.0, 204.0, 92.0, 16.0, "ENCORE UN", "#ffd23f", "tab", "shop")
		var dest: String = "album" if reveal_kind == "cards" else ("icones" if reveal_kind == "icons" else ("barres" if reveal_kind == "bars" else "pseudos"))
		_btn(gfx, 204.0, 204.0, 104.0, 16.0, "MA COLLECTION", "#35e0ff", "tab", dest)

func _draw_bosses(gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float) -> void:
	var paid_ids: Array[String] = ["mapper"]
	for i in range(paid_ids.size()):
		var bid: String = paid_ids[i]
		var ai: Dictionary = CheatRegistry.ai_info(bid)
		var info: Dictionary = PAID_INFO[bid]
		var box: Rect2 = ArcadeGfx.cell(i, paid_ids.size(), ArcadeGfx.PAGE, 200.0)
		var x: float = box.get_center().x - 89.0
		var y: float = 46.0
		var col: String = str(ai["col"])
		var mine: bool = int(save.own.get("x-" + bid, 0)) > 0
		var cost: int = int(ai.get("paid", 10000))
		gfx.frame(box, "#3dffb0" if mine else col, "#0b1028")
		gfx.img(bid, x + 46.0, y + 10.0, 36.0)
		barres.draw_foe(bid, x + 114.0, y + 10.0, 36.0, now)
		gfx.mid(str(ai["name"]), x + 89.0, y + 54.0, "#ffffff", 1.3)
		gfx.mid(str(info["what"]), x + 89.0, y + 66.0, col)
		var lines: Array = info["how"]
		for j in range(lines.size()):
			gfx.mid(str(lines[j]), x + 89.0, y + 82.0 + float(j * 11), "#a9b6e0")
		if bid == "mapper" and not MapPack.ready():
			_btn(gfx, x + 28.0, y + 144.0, 122.0, 18.0, "TELECHARGER LE .ZIP", "#3dffb0", "get_map")
		elif mine and bid == "mapper" and GameUpdater.own_build(): # the owner has the song in his build: he can still try the way of the players
			gfx.mid("DANS TON OVERDRIVE", x + 89.0, y + 139.0, "#3dffb0", 1.2)
			_btn(gfx, x + 28.0, y + 150.0, 122.0, 18.0, "TELECHARGER LE .ZIP", "#3dffb0", "get_map")
		elif mine:
			gfx.mid("DANS TON OVERDRIVE", x + 89.0, y + 150.0, "#3dffb0", 1.2)
		elif save.coins >= cost:
			_btn(gfx, x + 28.0, y + 144.0, 122.0, 18.0, "ACHETER : %d" % cost, "#ffd23f", "hire", bid)
		else:
			gfx.mid("ENCORE %d TOKENS" % (cost - save.coins), x + 89.0, y + 150.0, "#ff3fa4")

func _draw_album(gfx: ArcadeGfx, save: SaveData) -> void:
	var list: Array[Dictionary] = cartes()
	for i in range(list.size()):
		var c: Dictionary = list[i]
		var col_i: int = i % 4
		var row_i: int = i / 4
		var box: Rect2 = ArcadeGfx.cell(col_i, 4, ArcadeGfx.PAGE + float(row_i) * 102.0, 98.0)
		var x: float = box.get_center().x - 42.0
		var y: float = box.position.y
		var cnt: int = int(save.own.get(str(c["id"]), 0))
		var rcol: String = str(RANG[str(c["rarete"])]["c"])
		gfx.frame(box, rcol if cnt > 0 else "#222b52", "#0b1028")
		if cnt > 0:
			var tex: Texture2D = gfx.get_img("cartes/" + str(c["id"]))
			if tex != null:
				gfx.g.image_smoothing = true
				gfx.g.draw_image(tex, x + 14.0, y + 4.0, 56.0, 74.0)
				gfx.g.image_smoothing = false
			_add_zone(box.position.x, y, box.size.x, 98.0, "zoom", c)
		else:
			var dos: Texture2D = gfx.get_img("cartes/dos")
			if dos != null:
				gfx.g.global_alpha = 0.35
				gfx.g.draw_image(dos, x + 14.0, y + 4.0, 56.0, 74.0)
				gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).to_upper() if cnt > 0 else "???", x + 42.0, y + 81.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid(str(RANG[str(c["rarete"])]["n"]) + (" X%d" % cnt if cnt > 1 else ""), x + 42.0, y + 89.0, rcol)

func _draw_icones(gfx: ArcadeGfx, save: SaveData) -> void:
	var all_ic: Array[Dictionary] = [{"id": "", "icon": "arch-app", "nom": "ARCH-CHAN", "rarete": "commune"}]
	all_ic.append_array(icones())
	var cols: int = 6
	var cell_w: float = 62.0
	var cell_h: float = 48.0
	_scroll_max = maxf(0.0, 34.0 + ceilf(float(all_ic.size()) / float(cols)) * cell_h - 240.0)
	for i in range(all_ic.size()):
		var c: Dictionary = all_ic[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		cell_w = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = 34.0 + float(i / cols) * cell_h - scroll_y
		if y + cell_h < 28.0 or y > 248.0:
			continue
		var cid: String = str(c["id"])
		var cnt: int = 1 if cid.is_empty() else int(save.own.get(cid, 0))
		var on: bool = save.equipped_face == str(c["icon"])
		var rcol: String = "#3dffb0" if on else (str(RANG[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		gfx.rect(x, y, cell_w - 4.0, cell_h - 4.0, rcol)
		gfx.rect(x + 1.0, y + 1.0, cell_w - 6.0, cell_h - 6.0, "#10183a" if on else "#0a0e22")
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		gfx.img(str(c["icon"]), x + roundf((cell_w - 28.0) * 0.5), y + 4.0, 24.0)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 14) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 29.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if cid.is_empty() else ("X%d" % cnt if cnt > 1 else "")), x + (cell_w - 4.0) * 0.5, y + 36.0, "#3dffb0" if on else rcol)
		if cnt > 0:
			_add_zone(x, y, cell_w - 4.0, cell_h - 4.0, "equip_face", str(c["icon"]))

func _draw_barres(gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float) -> void:
	var cols: int = 5
	var cell_w: float = 76.0
	var cell_h: float = 54.0
	_scroll_max = maxf(0.0, 34.0 + ceilf(float(Barres.PLAYER_BARS.size()) / float(cols)) * cell_h - 240.0)
	for i in range(Barres.PLAYER_BARS.size()):
		var c: Dictionary = Barres.PLAYER_BARS[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		cell_w = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = 34.0 + float(i / cols) * cell_h - scroll_y
		if y + cell_h < 28.0 or y > 248.0:
			continue
		var bid: String = str(c["barre"])
		var cnt: int = 1 if bid == "vert" else int(save.own.get(str(c["id"]), 0))
		var on: bool = save.equipped_bar == bid
		var rcol: String = "#3dffb0" if on else (str(RANG[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		gfx.rect(x, y, cell_w - 4.0, cell_h - 4.0, rcol)
		gfx.rect(x + 1.0, y + 1.0, cell_w - 6.0, cell_h - 6.0, "#10183a" if on else "#0a0e22")
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		barres.draw_player(bid, x + (cell_w - 12.0) * 0.5, y + 5.0, 28.0, now)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 17) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 36.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if bid == "vert" else str(RANG[str(c["rarete"])]["n"]).substr(0, 6)), x + (cell_w - 4.0) * 0.5, y + 43.0, "#3dffb0" if on else rcol)
		if cnt > 0:
			_add_zone(x, y, cell_w - 4.0, cell_h - 4.0, "equip_bar", bid)

func _draw_pseudos(gfx: ArcadeGfx, save: SaveData, now: float) -> void:
	var cols: int = 4
	var cell_w: float = 95.0
	var cell_h: float = 36.0
	_scroll_max = maxf(0.0, 34.0 + ceilf(float(ArcadeGfx.NICK_STYLES.size()) / float(cols)) * cell_h - 240.0)
	for i in range(ArcadeGfx.NICK_STYLES.size()):
		var c: Dictionary = ArcadeGfx.NICK_STYLES[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		cell_w = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = 34.0 + float(i / cols) * cell_h - scroll_y
		if y + cell_h < 28.0 or y > 248.0:
			continue
		var pid: String = str(c["pseudo"])
		var cnt: int = 1 if pid == "vert" else int(save.own.get(str(c["id"]), 0))
		var on: bool = save.equipped_nick == pid
		var rcol: String = "#3dffb0" if on else (str(RANG[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		gfx.rect(x, y, cell_w - 4.0, cell_h - 4.0, rcol)
		gfx.rect(x + 1.0, y + 1.0, cell_w - 6.0, cell_h - 6.0, "#10183a" if on else "#0a0e22")
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		var preview: String = save.player_name.substr(0, 10)
		var pw: float = gfx.raw_text_width(preview)
		gfx.nick_draw(preview, x + (cell_w - 4.0 - pw) * 0.5, y + 6.0, 1.0, now, null, pid)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 21) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 16.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if pid == "vert" else str(RANG[str(c["rarete"])]["n"])), x + (cell_w - 4.0) * 0.5, y + 24.0, "#3dffb0" if on else rcol)
		if cnt > 0:
			_add_zone(x, y, cell_w - 4.0, cell_h - 4.0, "equip_nick", pid)

func _draw_succes(gfx: ArcadeGfx, save: SaveData, trophies: Trophies) -> void:
	var y: float = ArcadeGfx.PAGE - scroll_y
	for grp in Trophies.GROUPS:
		var gid: String = str(grp["id"])
		var gcol: String = str(grp["c"])
		var items: Array[Dictionary] = []
		var done_g: int = 0
		for a in Trophies.ACH:
			if str(a["g"]) == gid:
				items.append(a)
				if save.done.has(str(a["id"])):
					done_g += 1
		if y > 24.0 and y < 248.0:
			gfx.draw_text(str(grp["n"]), ArcadeGfx.LEFT, y, gcol, 1.3)
			gfx.right("%d / %d" % [done_g, items.size()], ArcadeGfx.RIGHT, y + 2.0, "#a9b6e0")
		y += 12.0
		for i in range(items.size()):
			var a: Dictionary = items[i]
			var box: Rect2 = ArcadeGfx.cell(i % 2, 2, 0.0, 22.0)
			var bx: float = box.position.x
			var by: float = y + float(i / 2) * 26.0
			if by + 24.0 >= 28.0 and by <= 246.0:
				var ok: bool = save.done.has(str(a["id"]))
				gfx.frame(Rect2(bx, by, box.size.x, 22.0), gcol if ok else "#222b52", "#121a3c" if ok else "#090d1f")
				gfx.draw_text(str(a["n"]), bx + 4.0, by + 3.0, "#ffffff" if ok else "#8b97c9")
				var desc: String = str(a["d"]) if (ok or gid != "c") else "???"
				gfx.draw_text(desc.substr(0, 32), bx + 4.0, by + 12.0, "#a9b6e0" if ok else "#5c6894")
				gfx.right(("" if ok else "+") + str(a["t"]), bx + box.size.x - 4.0, by + 3.0, "#3dffb0" if ok else "#ffd23f")
		y += float((items.size() + 1) / 2) * 26.0 + 8.0
	_scroll_max = maxf(0.0, y + scroll_y - 240.0)


func _draw_debug(gfx: ArcadeGfx, _save: SaveData, fight: OverdriveFight) -> void:
	var y: float = ArcadeGfx.PAGE - scroll_y
	if fight != null and not fight.over and not fight.auto:
		var now_match: Array = [["PHASE 2", "#ff8a3d", "dbg_match", "phase", false], ["TRICHE NOW", "#ff8a3d", "dbg_match", "cheat", false]] if fight.boss else []
		now_match.append_array([["GAGNER", "#3dffb0", "dbg_match", "win", false], ["PERDRE", "#ff5263", "dbg_match", "lose", false]])
		y = _dbg_row(gfx, y, "MATCH", "#a9b6e0", now_match, 5)
	var opts: Array = []
	for o in [["OVERDRIVE" if dbg_over else "PONG NORMAL", dbg_over, "over"], ["INVINCIBLE", dbg_god, "god"], ["FAST CHEAT", dbg_fast, "fast"], ["PHASE 2", dbg_rage, "rage"], ["PRO 1V", dbg_pro, "pro"], ["GEMMA DROP", dbg_gemma_force, "gemma"]]:
		opts.append([o[0], "#3dffb0" if o[1] else "#6f7db8", "dbg_toggle", o[2], o[1]])
	y = _dbg_row(gfx, y, "", "", opts, 6) + 3.0
	if _dbg_seen(y):
		gfx.draw_text("CHOISIS LE BOSS N. 1 : CHAT, PUIS OVERDRIVE" if dbg_show else "LANCER UN BOSS (22) :", ArcadeGfx.LEFT, y + 3.0, "#ff6fbb" if dbg_show else "#c8ff3d")
		_cell(gfx, ArcadeGfx.cell(4, 6, y, 11.0, 2), "PRESENTATION", "#ff6fbb" if dbg_show else "#6f7db8", "dbg_toggle", "show", dbg_show)
	y += 15.0
	for i in range(ArcadeGfx.AIS.size()):
		var a: Dictionary = ArcadeGfx.AIS[i]
		var by: float = y + float(i / 6) * 19.0
		if _dbg_seen(by):
			_cell(gfx, ArcadeGfx.cell(i % 6, 6, by, 15.0), str(a["name"]) if str(a["name"]).length() < 14 else str(a["name"]).substr(0, 10), str(a["col"]), "dbg_boss", str(a["id"]))
	y += float((ArcadeGfx.AIS.size() + 5) / 6) * 19.0 + 3.0
	var maps: Array = []
	for m in [["RND", null], ["RX", "rx"], ["REV", true], ["NO REV", false]]:
		var on: bool = typeof(dbg_mapper_force) == typeof(m[1]) and dbg_mapper_force == m[1]
		maps.append([m[0], "#ff66ab" if on else "#6f7db8", "dbg_mapper_force", m[1], on])
	maps.append(["CHOISIR LA MAP", "#ff66ab", "dbg_screen", "maps", false])
	y = _dbg_row(gfx, y, "MAPPER", "#ff66ab", maps, 5)
	var songs: Array = []
	for k in ["", "mel", "gli", "bat", "syn", "acc", "gam", "reb", "squ"]:
		songs.append(["RND" if k.is_empty() else k.to_upper(), "#ff8a3d" if dbg_suno_force == k else "#6f7db8", "dbg_suno_force", k, dbg_suno_force == k])
	y = _dbg_row(gfx, y, "SUNO", "#ff8a3d", songs, 9)
	if fight != null and fight.boss and fight.cheats.has(fight.ai_id) and not fight.cheats[fight.ai_id].attacks().is_empty():
		var list: Array[String] = [""]
		list.append_array(fight.cheats[fight.ai_id].attacks())
		var hits: Array = []
		for k in list:
			hits.append(["RND" if k.is_empty() else k.to_upper(), "#ff8a3d" if dbg_attack == k else "#6f7db8", "dbg_attack", k, dbg_attack == k])
		y = _dbg_row(gfx, y, "ATTAQUE", "#a9b6e0", hits, maxi(5, hits.size()))
	y = _dbg_row(gfx, y + 3.0, "", "", [["CHAT PLOT", "#ff6fbb", "dbg_screen", "chat_plot", false], ["CHAT FIN", "#ff6fbb", "dbg_screen", "chat_after", false], ["UNLOCK ALL", "#3dffb0", "dbg_unlock", null, false],
		["LOCK ALL", "#ff5263", "dbg_lock", null, false], ["+10000 TOK", "#ffd23f", "dbg_coins", null, false], ["MENU", "#35e0ff", "dbg_screen", "menu", false]], 6)
	_scroll_max = maxf(0.0, y + scroll_y - 240.0)

func _dbg_seen(y: float) -> bool:
	return y > 16.0 and y < 242.0

# One row of the debug page: its name in the first of six columns, then n equal buttons. No name: they take the whole width.
func _dbg_row(gfx: ArcadeGfx, y: float, title: String, col: String, buttons: Array, n: int) -> float:
	if _dbg_seen(y):
		var from: float = ArcadeGfx.LEFT if title.is_empty() else ArcadeGfx.cell(1, 6, 0.0, 0.0).position.x
		if not title.is_empty():
			gfx.draw_text(title, ArcadeGfx.LEFT, y + 3.0, col)
		for i in range(buttons.size()):
			var b: Array = buttons[i]
			_cell(gfx, ArcadeGfx.cell(i, n, y, 11.0, 1, 4.0 if n < 8 else 2.0, from), str(b[0]), str(b[1]), str(b[2]), b[3], bool(b[4]))
	return y + 15.0
