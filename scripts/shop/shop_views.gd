extends RefCounted

# Player-facing Shop, Booster Reveal, Paid Bosses, Collection Grids, and Trophies views.
# Why: isolates Canvas2D page rendering from ShopOverlay's economy state and input routing.
# Card album & rarity visual filters live in album_view.gd and card_fx.gd.
# Uses untyped `shop` parameter to avoid cyclic preload <-> class_name dependencies.

const AlbumView = preload("res://scripts/shop/album_view.gd")
const CardFx = preload("res://scripts/shop/card_fx.gd")

const GRID_TOP_Y_PX: float = 34.0
const SCROLL_CLIP_MIN_Y_PX: float = 28.0
const SCROLL_CLIP_MAX_Y_PX: float = 248.0
const SCROLL_BOTTOM_PAD_PX: float = 240.0
const LIGHT_TRAIL_STEPS: int = 26
const LIGHT_TRAIL_SPACING_PX: float = 2.0
const LIGHT_SPEED_PX_SEC: float = 46.0

# Running perimeter light around a booster frame; the shop stays still except for light (owner intent).
static func _run_light(gfx: ArcadeGfx, x: float, y: float, w: float, h: float, col: String, at: float) -> void:
	var g: Canvas2D = gfx.g
	var round_trip: float = 2.0 * (w + h)
	gfx.light(func() -> void:
		for i in range(LIGHT_TRAIL_STEPS):
			var d: float = fposmod(at - float(i) * LIGHT_TRAIL_SPACING_PX, round_trip)
			var px: float = x + (d if d < w else (w if d < w + h else (2.0 * w + h - d if d < 2.0 * w + h else 0.0)))
			var py: float = y + (0.0 if d < w else (d - w if d < w + h else (h if d < 2.0 * w + h else round_trip - d)))
			var k: float = 1.0 - float(i) / float(LIGHT_TRAIL_STEPS)
			g.global_alpha = k * k * 0.9
			gfx.rect(px - 1.0, py - 1.0, 2.0, 2.0, "#ffffff" if i < 3 else col)
	)
	g.global_alpha = 1.0

static func draw_shop(shop: RefCounted, gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float, booster_cost: int, boss_pay: int) -> void:
	var packs: Array = [
		["cards", "CARTES CHAN", "2 CARTES", "#35e0ff"],
		["icons", "ARCH-CHAN", "2 ICONES", "#b26bff"],
		["bars", "BARRES", "2 BARRES", "#ff8a3d"],
		["names", "PSEUDO", "2 COULEURS", "#ff6fbb"],
	]
	var can_buy: bool = save.coins >= booster_cost
	for i in range(packs.size()):
		var pk: Array = packs[i]
		var x: float = 12.0 + float(i) * 96.0
		var y: float = 38.0
		var col: String = str(pk[3])
		gfx.rect(x, y, 88.0, 148.0, col if can_buy else "#28325a")
		gfx.rect(x + 1.0, y + 1.0, 86.0, 146.0, "#0f1636")
		gfx.rect(x + 2.0, y + 2.0, 84.0, 6.0, col)
		gfx.rect(x + 2.0, y + 140.0, 84.0, 6.0, col)
		_run_light(gfx, x, y, 88.0, 148.0, col, now * LIGHT_SPEED_PX_SEC + float(i) * 118.0)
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
		gfx.mid(str(pk[1]), x + 44.0, y + 89.0, "#ffffff", 1.3)
		gfx.mid(str(pk[2]), x + 44.0, y + 101.0, "#ffd23f")
		# Live collection progress right on each booster card so the player knows what remains before spending.
		var pool: Array[Dictionary] = shop.pool_for(str(pk[0]))
		var owned_n: int = 0
		if save != null:
			for it in pool:
				if int(save.own.get(str(it["id"]), 0)) > 0:
					owned_n += 1
		var prog_col: String = "#3dffb0" if (not pool.is_empty() and owned_n >= pool.size()) else "#a9b6e0"
		gfx.mid("%d / %d" % [owned_n, pool.size()], x + 44.0, y + 110.0, prog_col)
		if can_buy:
			shop._btn(gfx, x + 6.0, y + 121.0, 76.0, 14.0, "OUVRIR : %d" % booster_cost, "#ffd23f", "buy_pack", str(pk[0]))
		else:
			gfx.frame(Rect2(x + 6.0, y + 121.0, 76.0, 14.0), "#3a4570", "#0b0f24")
			gfx.mid("ENCORE %d" % (booster_cost - save.coins), x + 44.0, y + 126.0, "#ff5c93")
	gfx.mid("1 NOUVEAUTE GARANTIE  -  UN DOUBLON REND DES TOKENS", 200.0, 200.0, "#ffd23f")
	gfx.mid("PONG : ENVIRON 450 PAR PARTIE  -  OVERDRIVE : %d PAR BOSS" % boss_pay, 200.0, 212.0, "#a9b6e0")

static func draw_reveal(shop: RefCounted, gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float, rang: Dictionary, booster_cost: int) -> void:
	var all_flipped: bool = true
	for i in range(shop.reveal_cards.size()):
		var entry: Dictionary = shop.reveal_cards[i]
		var c: Dictionary = entry["c"]
		var flipped: bool = bool(entry["flipped"])
		if not flipped:
			all_flipped = false
		var x: float = 72.0 + float(i) * 144.0
		var y: float = 42.0
		var rarete: String = str(c.get("rarete", "commune"))
		var r_info: Dictionary = rang.get(rarete, rang["commune"])
		var box := Rect2(x, y, 112.0, 146.0)
		var col: String = CardFx.draw_card_frame(gfx, box, rarete, rang, now, flipped, float(i) * 0.25, true) if flipped else "#35e0ff"
		if not flipped:
			gfx.rect(x, y, 112.0, 146.0, "#35e0ff")
			gfx.rect(x + 2.0, y + 2.0, 108.0, 142.0, "#0b1028")
			var dos: Texture2D = gfx.get_img("cartes/dos")
			if dos != null:
				gfx.g.image_smoothing = true
				gfx.g.draw_image(dos, x + 16.0, y + 12.0, 80.0, 110.0)
				gfx.g.image_smoothing = false
			gfx.mid("CLIC", x + 56.0, y + 128.0, "#ffd23f")
			shop._add_zone(x, y, 112.0, 146.0, "flip", entry)
		else:
			if c.has("barre"):
				barres.draw_player(str(c["barre"]), x + 52.0, y + 24.0, 68.0, now)
			elif c.has("pseudo"):
				gfx.nick_draw(str(c["nom"]).substr(0, 10), x + 14.0, y + 54.0, 1.4, now, null, str(c["pseudo"]))
			elif c.has("icon"):
				gfx.img(str(c["icon"]), x + 28.0, y + 26.0, 56.0)
			else:
				CardFx.draw_card_art(gfx, str(c["id"]), rarete, x + 18.0, y + 8.0, 76.0, 102.0, now, float(i) * 0.25, true)
			var nm_txt: String = AlbumView.fit_label(gfx, str(c["nom"]), 104.0, 1.0)
			gfx.draw_raw_text(nm_txt, x + 56.0 - gfx.raw_text_width(nm_txt, 1.0) * 0.5, y + 114.0, "#ffffff", 1.0)
			var rn_txt: String = gfx.tr_str(str(r_info["n"]))
			var rn_fit: String = AlbumView.fit_label(gfx, rn_txt, 104.0, 1.0)
			gfx.draw_raw_text(rn_fit, x + 56.0 - gfx.raw_text_width(rn_fit, 1.0) * 0.5, y + 123.0, col, 1.0)
			var cnt: int = int(entry["n"])
			gfx.mid("DOUBLON : +%d TOKENS" % int(entry.get("back", 0)) if cnt > 1 else "NOUVELLE !", x + 56.0, y + 134.0, "#a9b6e0" if cnt > 1 else "#3ddc97")
	if not all_flipped:
		gfx.mid("CLIQUE SUR LES CARTES", 200.0, 206.0, "#a9b6e0")
	else:
		# Why: "ENCORE UN" directly opens another pack of the same kind when affordable, while "RETOUR" returns to the Shop tab.
		if save != null and save.coins >= booster_cost:
			shop._btn(gfx, 96.0, 204.0, 96.0, 16.0, "ENCORE UN", "#ffd23f", "buy_pack", shop.reveal_kind)
		else:
			gfx.frame(Rect2(96.0, 204.0, 96.0, 16.0), "#45507a", "#101530")
			var need_tok: int = maxi(0, booster_cost - (save.coins if save != null else 0))
			gfx.mid("ENCORE %d" % need_tok, 144.0, 209.0, "#ff3fa4")
		shop._btn(gfx, 208.0, 204.0, 96.0, 16.0, "RETOUR", "#35e0ff", "tab", "shop")

static func draw_bosses(shop: RefCounted, gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float, paid_info: Dictionary) -> void:
	var paid_ids: Array[String] = ["mapper"]
	for i in range(paid_ids.size()):
		var bid: String = paid_ids[i]
		var ai: Dictionary = CheatRegistry.ai_info(bid)
		var info: Dictionary = paid_info[bid]
		var box: Rect2 = ArcadeGfx.cell(i, paid_ids.size(), ArcadeGfx.PAGE, 200.0)
		var x: float = box.get_center().x - 89.0
		var y: float = 46.0
		var col: String = str(ai["col"])
		var mine: bool = int(save.own.get("x-" + bid, 0)) > 0
		var cost: int = int(ai.get("paid", ArcadeGfx.PAID_BOSS_COST))
		gfx.frame(box, "#3dffb0" if mine else col, "#0b1028")
		gfx.img(bid, x + 46.0, y + 10.0, 36.0)
		barres.draw_foe(bid, x + 114.0, y + 10.0, 36.0, now)
		gfx.mid(str(ai["name"]), x + 89.0, y + 54.0, "#ffffff", 1.3)
		gfx.mid(str(info["what"]), x + 89.0, y + 66.0, col)
		var lines: Array = info["how"]
		for j in range(lines.size()):
			gfx.mid(str(lines[j]), x + 89.0, y + 82.0 + float(j * 11), "#a9b6e0")
		if bid == "mapper" and not MapPack.ready():
			shop._btn(gfx, x + 28.0, y + 144.0, 122.0, 18.0, "TELECHARGER LE .ZIP", "#3dffb0", "get_map")
		elif bid == "mapper" and MapPack.needs_update():
			gfx.mid("MAJ .ZIP DISPO", x + 89.0, y + 139.0, "#ffe45c", 1.1)
			shop._btn(gfx, x + 28.0, y + 150.0, 122.0, 18.0, "METTRE A JOUR .ZIP", "#ffe45c", "get_map")
		elif mine and bid == "mapper":
			gfx.mid("DEBLOQUE - MODE EXTRA", x + 89.0, y + 150.0, "#00eeff", 1.1)
		elif mine:
			gfx.mid("DANS TON OVERDRIVE", x + 89.0, y + 150.0, "#3dffb0", 1.2)
		elif save.coins >= cost:
			shop._btn(gfx, x + 28.0, y + 144.0, 122.0, 18.0, "ACHETER : %d" % cost, "#ffd23f", "hire", bid)
		else:
			gfx.mid("ENCORE %d TOKENS" % (cost - save.coins), x + 89.0, y + 150.0, "#ff3fa4")

# Shared cosmetic cell frame for icons, paddles, and nick styles: draws the border, registers click zone, and dims locked items.
static func _cosmetic_cell_frame(shop: RefCounted, gfx: ArcadeGfx, x: float, y: float, cell_w: float, cell_h: float, owned: bool, equipped: bool, rcol: String, act: String, arg: String) -> void:
	gfx.rect(x, y, cell_w - 4.0, cell_h - 4.0, rcol)
	gfx.rect(x + 1.0, y + 1.0, cell_w - 6.0, cell_h - 6.0, "#10183a" if equipped else "#0a0e22")
	if owned:
		shop._add_zone(x, y, cell_w - 4.0, cell_h - 4.0, act, arg)

static func draw_icones(shop: RefCounted, gfx: ArcadeGfx, save: SaveData, icon_list: Array[Dictionary], rang: Dictionary) -> float:
	var all_ic: Array[Dictionary] = [{"id": "", "icon": "arch-app", "nom": "ARCH-CHAN", "rarete": "commune"}]
	all_ic.append_array(icon_list)
	var cols: int = 6
	var cell_h: float = 48.0
	var scroll_max: float = maxf(0.0, GRID_TOP_Y_PX + ceilf(float(all_ic.size()) / float(cols)) * cell_h - SCROLL_BOTTOM_PAD_PX)
	for i in range(all_ic.size()):
		var c: Dictionary = all_ic[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		var cell_w: float = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = GRID_TOP_Y_PX + float(i / cols) * cell_h - shop.scroll_y
		if y + cell_h < SCROLL_CLIP_MIN_Y_PX or y > SCROLL_CLIP_MAX_Y_PX:
			continue
		var cid: String = str(c["id"])
		var cnt: int = 1 if cid.is_empty() else int(save.own.get(cid, 0))
		var on: bool = save.equipped_face == str(c["icon"])
		var rcol: String = "#3dffb0" if on else (str(rang[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		_cosmetic_cell_frame(shop, gfx, x, y, cell_w, cell_h, cnt > 0, on, rcol, "equip_face", str(c["icon"]))
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		gfx.img(str(c["icon"]), x + roundf((cell_w - 28.0) * 0.5), y + 4.0, 24.0)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 14) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 29.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if cid.is_empty() else ("X%d" % cnt if cnt > 1 else "")), x + (cell_w - 4.0) * 0.5, y + 36.0, "#3dffb0" if on else rcol)
	return scroll_max

static func draw_barres(shop: RefCounted, gfx: ArcadeGfx, barres: Barres, save: SaveData, now: float, rang: Dictionary) -> float:
	var cols: int = 5
	var cell_h: float = 54.0
	var scroll_max: float = maxf(0.0, GRID_TOP_Y_PX + ceilf(float(Barres.PLAYER_BARS.size()) / float(cols)) * cell_h - SCROLL_BOTTOM_PAD_PX)
	for i in range(Barres.PLAYER_BARS.size()):
		var c: Dictionary = Barres.PLAYER_BARS[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		var cell_w: float = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = GRID_TOP_Y_PX + float(i / cols) * cell_h - shop.scroll_y
		if y + cell_h < SCROLL_CLIP_MIN_Y_PX or y > SCROLL_CLIP_MAX_Y_PX:
			continue
		var bid: String = str(c["barre"])
		var cnt: int = 1 if bid == "vert" else int(save.own.get(str(c["id"]), 0))
		var on: bool = save.equipped_bar == bid
		var rcol: String = "#3dffb0" if on else (str(rang[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		_cosmetic_cell_frame(shop, gfx, x, y, cell_w, cell_h, cnt > 0, on, rcol, "equip_bar", bid)
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		barres.draw_player(bid, x + (cell_w - 12.0) * 0.5, y + 5.0, 28.0, now)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 17) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 36.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if bid == "vert" else str(rang[str(c["rarete"])]["n"]).substr(0, 6)), x + (cell_w - 4.0) * 0.5, y + 43.0, "#3dffb0" if on else rcol)
	return scroll_max

static func draw_pseudos(shop: RefCounted, gfx: ArcadeGfx, save: SaveData, now: float, rang: Dictionary) -> float:
	var cols: int = 4
	var cell_h: float = 36.0
	var scroll_max: float = maxf(0.0, GRID_TOP_Y_PX + ceilf(float(ArcadeGfx.NICK_STYLES.size()) / float(cols)) * cell_h - SCROLL_BOTTOM_PAD_PX)
	for i in range(ArcadeGfx.NICK_STYLES.size()):
		var c: Dictionary = ArcadeGfx.NICK_STYLES[i]
		var box: Rect2 = ArcadeGfx.cell(i % cols, cols, 0.0, 0.0)
		var cell_w: float = box.size.x + 4.0
		var x: float = box.position.x
		var y: float = GRID_TOP_Y_PX + float(i / cols) * cell_h - shop.scroll_y
		if y + cell_h < SCROLL_CLIP_MIN_Y_PX or y > SCROLL_CLIP_MAX_Y_PX:
			continue
		var pid: String = str(c["pseudo"])
		var cnt: int = 1 if pid == "vert" else int(save.own.get(str(c["id"]), 0))
		var on: bool = save.equipped_nick == pid
		var rcol: String = "#3dffb0" if on else (str(rang[str(c["rarete"])]["c"]) if cnt > 0 else "#222b52")
		_cosmetic_cell_frame(shop, gfx, x, y, cell_w, cell_h, cnt > 0, on, rcol, "equip_nick", pid)
		gfx.g.global_alpha = 1.0 if cnt > 0 else 0.25
		var preview: String = save.player_name.substr(0, 10)
		var pw: float = gfx.raw_text_width(preview)
		gfx.nick_draw(preview, x + (cell_w - 4.0 - pw) * 0.5, y + 6.0, 1.0, now, null, pid)
		gfx.g.global_alpha = 1.0
		gfx.mid(str(c["nom"]).substr(0, 21) if cnt > 0 else "???", x + (cell_w - 4.0) * 0.5, y + 16.0, "#ffffff" if cnt > 0 else "#6b77a8")
		gfx.mid("PORTEE" if on else ("OFFERTE" if pid == "vert" else str(rang[str(c["rarete"])]["n"])), x + (cell_w - 4.0) * 0.5, y + 24.0, "#3dffb0" if on else rcol)
	return scroll_max

static func draw_succes(gfx: ArcadeGfx, save: SaveData, scroll_y: float) -> float:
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
		if y > 24.0 and y < SCROLL_CLIP_MAX_Y_PX:
			gfx.draw_text(str(grp["n"]), ArcadeGfx.LEFT, y, gcol, 1.3)
			gfx.right("%d / %d" % [done_g, items.size()], ArcadeGfx.RIGHT, y + 2.0, "#a9b6e0")
		y += 12.0
		for i in range(items.size()):
			var a: Dictionary = items[i]
			var box: Rect2 = ArcadeGfx.cell(i % 2, 2, 0.0, 22.0)
			var bx: float = box.position.x
			var by: float = y + float(i / 2) * 26.0
			if by + 24.0 >= SCROLL_CLIP_MIN_Y_PX and by <= 246.0:
				var ok: bool = save.done.has(str(a["id"]))
				gfx.frame(Rect2(bx, by, box.size.x, 22.0), gcol if ok else "#222b52", "#121a3c" if ok else "#090d1f")
				gfx.draw_text(str(a["n"]), bx + 4.0, by + 3.0, "#ffffff" if ok else "#8b97c9")
				var desc: String = str(a["d"]) if (ok or gid != "c") else "???"
				gfx.draw_text(desc.substr(0, 32), bx + 4.0, by + 12.0, "#a9b6e0" if ok else "#5c6894")
				gfx.right(("" if ok else "+") + str(a["t"]), bx + box.size.x - 4.0, by + 3.0, "#3dffb0" if ok else "#ffd23f")
		y += float((items.size() + 1) / 2) * 26.0 + 8.0
	return maxf(0.0, y + scroll_y - SCROLL_BOTTOM_PAD_PX)
