class_name ShopOverlay
extends RefCounted

# Direct port of Shop, Purse, PACKS, ICONES, PAID (boutique.js) and DBG (debug.js).
# Renders directly onto the HUD Canvas2D with live pixel-art previews of cards, icons, paddles, and nick colours.

const BOOSTER_COST: int = 3000
const PER_PACK: int = 2
const GAIN_MAX: int = 900

const RANG: Dictionary = {
	"ultra": {"n": "ULTRA RARE", "c": "#ffd23f", "p": 5},
	"rare": {"n": "RARE", "c": "#35e0ff", "p": 20},
	"commune": {"n": "COMMUNE", "c": "#a9b6e0", "p": 75},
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
var tab: String = "shop" # shop, album, icones, barres, pseudos, succes, debug, reveal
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
	if f.beta:
		return 0
	var pay: float = float(ArcadeGfx.LEVELS[clampi(f.level_idx, 0, ArcadeGfx.LEVELS.size() - 1)].get("pay", 1.0)) if not f.boss else 1.4
	var won: bool = f.over and f.score[0] > f.score[1]
	var raw: int = roundi(float(f.score[0] * 45 + (200 if won else 0) + (50 if f.over else 0)) * pay)
	return mini(GAIN_MAX, maxi(0, raw))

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
	for _i in range(PER_PACK):
		var c: Dictionary = pick_item(pool)
		var cid: String = str(c["id"])
		var n: int = int(save.own.get(cid, 0)) + 1
		save.own[cid] = n
		if n > 1 and trophies != null:
			trophies.fact["double"] = true
		out.append({"c": c, "n": n, "flipped": false})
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
				"gemma": dbg_gemma_force = not dbg_gemma_force
		"dbg_place":
			dbg_place = int(arg)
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
	gfx.rect(x, y, w, h, col)
	if not filled:
		gfx.rect(x + 1.0, y + 1.0, w - 2.0, h - 2.0, "#0b102a")
	gfx.mid(label, x + w * 0.5, y + (h - 5.0 * scale) * 0.5, "#080a18" if filled else col, scale)
	_add_zone(x, y, w, h, act, arg)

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
		"album": _draw_album(gfx, save)
		"icones": _draw_icones(gfx, save)
		"barres": _draw_barres(gfx, barres, save, now)
		"pseudos": _draw_pseudos(gfx, save, now)
		"succes": _draw_succes(gfx, save, trophies)
		"debug": _draw_debug(gfx, save, fight)

	# Last, so that what is scrolled slides under it: it used to cover the tabs and to steal their clicks.
	# Top header bar + coin counter
	gfx.rect(0.0, 0.0, ArcadeGfx.W, 24.0, "#0e1538")
	gfx.rect(0.0, 24.0, ArcadeGfx.W, 1.0, "#35e0ff")
	var titles: Dictionary = {
		"shop": "BOUTIQUE", "album": "COLLECTION", "icones": "ICONES",
		"barres": "BARRES", "pseudos": "PSEUDO", "succes": "SUCCES", "debug": "DEBUG", "reveal": "BOOSTER",
	}
	gfx.draw_text(str(titles.get(tab, "BOUTIQUE")), 6.0, 4.0, "#35e0ff", 1.5)
	gfx.stamp(ArcadeGfx.W - 56.0, 8.0, 3.5, "#ffd23f")
	gfx.draw_raw_text(str(save.coins), ArcadeGfx.W - 49.0, 5.0, "#ffd23f", 1.2)
	_btn(gfx, ArcadeGfx.W - 36.0, 14.0, 34.0, 9.0, "RETOUR", "#ff3fa4", "close")
	# Nav tabs
	var nav: Array = [
		["shop", "BOUTIQUE", "#ffd23f"],
		["album", "CARTES", "#35e0ff"],
		["icones", "ICONES", "#b26bff"],
		["barres", "BARRES", "#ff8a3d"],
		["pseudos", "PSEUDO", "#ff6fbb"],
		["succes", "SUCCES", "#3dffb0"],
	]
	if debug_on:
		nav.append(["debug", "F2", "#c8ff3d"])
	var nx: float = 4.0
	for item in nav:
		var lbl: String = str(item[1])
		var bw: float = maxf(26.0, gfx.text_width(lbl) + 8.0)
		_btn(gfx, nx, 14.0, bw, 9.0, lbl, str(item[2]), "tab", str(item[0]), tab == str(item[0]))
		nx += bw + 2.0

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
		var y: float = 42.0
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
	gfx.mid("JOUE POUR EN GAGNER, ENVIRON 450 PAR PARTIE", 200.0, 210.0, "#a9b6e0")
	gfx.mid("MUSIQUE : " + MusicBank.title_of("funky"), 200.0, 238.0, "#ffd36b")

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
			gfx.mid("DOUBLON X%d" % cnt if cnt > 1 else "NOUVELLE !", x + 56.0, y + 135.0, "#a9b6e0" if cnt > 1 else "#3ddc97")
	if not all_flipped:
		gfx.mid("CLIQUE SUR LES CARTES", 200.0, 206.0, "#a9b6e0")
	else:
		_btn(gfx, 100.0, 204.0, 92.0, 16.0, "ENCORE UN", "#ffd23f", "tab", "shop")
		var dest: String = "album" if reveal_kind == "cards" else ("icones" if reveal_kind == "icons" else ("barres" if reveal_kind == "bars" else "pseudos"))
		_btn(gfx, 204.0, 204.0, 104.0, 16.0, "MA COLLECTION", "#35e0ff", "tab", dest)

func _draw_album(gfx: ArcadeGfx, save: SaveData) -> void:
	var list: Array[Dictionary] = cartes()
	for i in range(list.size()):
		var c: Dictionary = list[i]
		var col_i: int = i % 4
		var row_i: int = i / 4
		var x: float = 16.0 + float(col_i) * 94.0
		var y: float = 34.0 + float(row_i) * 106.0
		var cnt: int = int(save.own.get(str(c["id"]), 0))
		var rcol: String = str(RANG[str(c["rarete"])]["c"])
		gfx.rect(x, y, 84.0, 98.0, rcol if cnt > 0 else "#222b52")
		gfx.rect(x + 1.0, y + 1.0, 82.0, 96.0, "#0b1028")
		if cnt > 0:
			var tex: Texture2D = gfx.get_img("cartes/" + str(c["id"]))
			if tex != null:
				gfx.g.image_smoothing = true
				gfx.g.draw_image(tex, x + 14.0, y + 4.0, 56.0, 74.0)
				gfx.g.image_smoothing = false
			_add_zone(x, y, 84.0, 98.0, "zoom", c)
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
		var x: float = 12.0 + float(i % cols) * cell_w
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
		gfx.img(str(c["icon"]), x + 16.0, y + 4.0, 24.0)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 9) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 31.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if cid.is_empty() else ("X%d" % cnt if cnt > 1 else "")), x + (cell_w - 4.0) * 0.5, y + 38.0, "#3dffb0" if on else rcol)
		if cnt > 0:
			_add_zone(x, y, cell_w - 4.0, cell_h - 4.0, "equip_face", str(c["icon"]))
	gfx.mid("MOLETTE / HAUT-BAS : DEFILER", 200.0, 247.0, "#5f6da0")

func _draw_barres(gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float) -> void:
	var cols: int = 5
	var cell_w: float = 76.0
	var cell_h: float = 54.0
	_scroll_max = maxf(0.0, 34.0 + ceilf(float(Barres.PLAYER_BARS.size()) / float(cols)) * cell_h - 240.0)
	for i in range(Barres.PLAYER_BARS.size()):
		var c: Dictionary = Barres.PLAYER_BARS[i]
		var x: float = 10.0 + float(i % cols) * cell_w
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
		gfx.mid(str(c["nom"]).substr(0, 11) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 36.0, "#ffffff" if cnt > 0 else "#6b77a8")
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
		var x: float = 10.0 + float(i % cols) * cell_w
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
		gfx.mid(str(c["nom"]).substr(0, 14) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 16.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if pid == "vert" else str(RANG[str(c["rarete"])]["n"])), x + (cell_w - 4.0) * 0.5, y + 24.0, "#3dffb0" if on else rcol)
		if cnt > 0:
			_add_zone(x, y, cell_w - 4.0, cell_h - 4.0, "equip_nick", pid)

func _draw_succes(gfx: ArcadeGfx, save: SaveData, trophies: Trophies) -> void:
	var y: float = 32.0 - scroll_y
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
			gfx.draw_text(str(grp["n"]), 10.0, y, gcol, 1.3)
			gfx.right("%d / %d" % [done_g, items.size()], 390.0, y + 2.0, "#a9b6e0")
		y += 12.0
		for i in range(items.size()):
			var a: Dictionary = items[i]
			var bx: float = 10.0 + float(i % 2) * 192.0
			var by: float = y + float(i / 2) * 26.0
			if by + 24.0 >= 28.0 and by <= 246.0:
				var ok: bool = save.done.has(str(a["id"]))
				gfx.rect(bx, by, 188.0, 23.0, gcol if ok else "#222b52")
				gfx.rect(bx + 1.0, by + 1.0, 186.0, 21.0, "#121a3c" if ok else "#090d1f")
				gfx.draw_text(str(a["n"]), bx + 4.0, by + 3.0, "#ffffff" if ok else "#8b97c9")
				var desc: String = str(a["d"]) if (ok or gid != "c") else "???"
				gfx.draw_text(desc.substr(0, 32), bx + 4.0, by + 12.0, "#a9b6e0" if ok else "#5c6894")
				gfx.right(("" if ok else "+") + str(a["t"]), bx + 184.0, by + 3.0, "#3dffb0" if ok else "#ffd23f")
		y += float((items.size() + 1) / 2) * 26.0 + 8.0
	_scroll_max = maxf(0.0, y + scroll_y - 240.0)
	gfx.rect(0.0, 245.0, ArcadeGfx.W, 12.0, "#070a1a") # the rows slide under it
	gfx.mid("SUCCES %d / %d  -  HAUT/BAS : DEFILER" % [trophies.done_count(save), trophies.total_count()], 200.0, 248.0, "#ffd23f")

func _draw_debug(gfx: ArcadeGfx, _save: SaveData, fight: OverdriveFight) -> void:
	var y: float = 30.0 - scroll_y
	if fight != null and not fight.over and not fight.auto:
		if y > 24.0 and y < 246.0:
			gfx.draw_text("MATCH", 8.0, y + 3.0, "#a9b6e0")
			var mx: float = 48.0
			if fight.boss:
				_btn(gfx, mx, y, 52.0, 12.0, "PHASE 2", "#ff8a3d", "dbg_match", "phase")
				mx += 56.0
				_btn(gfx, mx, y, 64.0, 12.0, "TRICHE NOW", "#ff8a3d", "dbg_match", "cheat")
				mx += 68.0
			_btn(gfx, mx, y, 48.0, 12.0, "GAGNER", "#3dffb0", "dbg_match", "win")
			_btn(gfx, mx + 52.0, y, 48.0, 12.0, "PERDRE", "#ff5263", "dbg_match", "lose")
		y += 16.0
	# Mode + toggles
	if y > 24.0 and y < 246.0:
		_btn(gfx, 8.0, y, 66.0, 12.0, "OVERDRIVE" if dbg_over else "PONG NORMAL", "#3dffb0" if dbg_over else "#35e0ff", "dbg_toggle", "over", dbg_over)
		_btn(gfx, 78.0, y, 66.0, 12.0, "INVINCIBLE", "#3dffb0" if dbg_god else "#6f7db8", "dbg_toggle", "god", dbg_god)
		_btn(gfx, 148.0, y, 62.0, 12.0, "FAST CHEAT", "#3dffb0" if dbg_fast else "#6f7db8", "dbg_toggle", "fast", dbg_fast)
		_btn(gfx, 214.0, y, 54.0, 12.0, "PHASE 2", "#3dffb0" if dbg_rage else "#6f7db8", "dbg_toggle", "rage", dbg_rage)
		_btn(gfx, 272.0, y, 52.0, 12.0, "PRO 1V", "#3dffb0" if dbg_pro else "#6f7db8", "dbg_toggle", "pro", dbg_pro)
		_btn(gfx, 328.0, y, 64.0, 12.0, "GEMMA DROP", "#3dffb0" if dbg_gemma_force else "#6f7db8", "dbg_toggle", "gemma", dbg_gemma_force)
	y += 16.0
	# Boss grid (all 22)
	if y > 20.0 and y < 246.0:
		gfx.draw_text("LANCER UN BOSS (22) :", 8.0, y, "#c8ff3d")
	y += 9.0
	for i in range(ArcadeGfx.AIS.size()):
		var a: Dictionary = ArcadeGfx.AIS[i]
		var bx: float = 8.0 + float(i % 6) * 64.0
		var by: float = y + float(i / 6) * 20.0
		if by + 18.0 >= 26.0 and by <= 246.0:
			_btn(gfx, bx, by, 61.0, 17.0, str(a["name"]).substr(0, 10), str(a["col"]), "dbg_boss", str(a["id"]))
	y += float((ArcadeGfx.AIS.size() + 5) / 6) * 20.0 + 4.0
	if fight != null and fight.boss and fight.cheats.has(fight.ai_id) and not fight.cheats[fight.ai_id].attacks().is_empty() and y > 24.0 and y < 246.0:
		gfx.draw_text("ATTAQUE", 8.0, y + 3.0, "#a9b6e0")
		var list: Array[String] = [""]
		list.append_array(fight.cheats[fight.ai_id].attacks())
		for i in range(list.size()):
			_btn(gfx, 58.0 + float(i * 66), y, 63.0, 11.0, "RND" if list[i].is_empty() else list[i].to_upper(), "#ff8a3d" if dbg_attack == list[i] else "#6f7db8", "dbg_attack", list[i], dbg_attack == list[i])
		y += 14.0
	# Screens + Save shortcuts
	if y > 24.0 and y < 246.0:
		_btn(gfx, 8.0, y, 64.0, 12.0, "CHAT PLOT", "#ff6fbb", "dbg_screen", "chat_plot")
		_btn(gfx, 76.0, y, 64.0, 12.0, "CHAT FIN", "#ff6fbb", "dbg_screen", "chat_after")
		_btn(gfx, 144.0, y, 72.0, 12.0, "UNLOCK ALL", "#3dffb0", "dbg_unlock")
		_btn(gfx, 220.0, y, 62.0, 12.0, "LOCK ALL", "#ff5263", "dbg_lock")
		_btn(gfx, 286.0, y, 68.0, 12.0, "+10000 TOK", "#ffd23f", "dbg_coins")
		_btn(gfx, 358.0, y, 36.0, 12.0, "MENU", "#35e0ff", "dbg_screen", "menu")
	_scroll_max = maxf(0.0, y + scroll_y + 14.0 - 240.0)
