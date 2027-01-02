extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

const Layout = preload("menu_layout.gd")
const Ribbon = preload("menu_ribbon.gd")
const SystemBar = preload("menu_system.gd")
const PREVIEW_PERIOD_SEC := 2.8
const PREVIEW_COUNT := 20

static func draw(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	_backdrop(view, g)
	var intro = view.game.boot if view.game != null else null
	var boxes := view.menu_boxes()
	_title(view, g, intro)
	_preview(view, g, boxes, intro)
	Ribbon.draw(view, boxes, intro)
	SystemBar.draw(view, boxes, intro.hud_scale if intro != null else 1.0)
	if not boxes.has("show") and not boxes.has("getmap") and (intro == null or intro.subtitle_scale > 0):
		_pop(g, Layout.AUX.get_center(), 0.52 * (intro.subtitle_scale if intro != null else 1.0))
		BallFx.draw_tilted_stamp(g, view.gfx, Layout.AUX.get_center().x, Layout.AUX.get_center().y, -0.10)
		g.restore()
	preload("overlays.gd").draw_modals(view, g)
	if view.game != null and view.game.reworks.opened:
		view.game.reworks.draw(view)

static func _pop(g: Canvas2D, pivot: Vector2, amount: float) -> void:
	g.save()
	g.translateXY(pivot.x, pivot.y)
	g.scaleXY(maxf(0.001, amount), maxf(0.001, amount))
	g.translateXY(-pivot.x, -pivot.y)

static func _backdrop(view: PongArenaRenderer, g: Canvas2D) -> void:
	view.gfx.in_pong = false
	var menu_tex: Texture2D = view.gfx.layer("menu", func(painter: ArcadeGfx.LayerPainter) -> void:
		painter.put(0.0, 212.0, ArcadeGfx.W, 44.0, "#12082e", 1.0)
		for x in range(int(ArcadeGfx.W)):
			painter.put(float(x), 211.0, 1.0, 2.0, view.gfx.ramp(ArcadeGfx.RAINBOW, float(x) / ArcadeGfx.W), 1.0)
	, 0, 212)
	if view.backdrop.is_empty():
		view.gfx.back(menu_tex, false)
		view.gfx.windows("menu", view.now)

	if view.backdrop.is_empty():
		# Synthwave grid floor (edition.js:15)
		g.save()
		g.begin_path()
		g.rect_path(-ArcadeGfx.SIDE, 213.0, ArcadeGfx.WW, 43.0)
		g.clip()
		for i in range(9):
			var u: float = (float(i) + fposmod(view.now * 0.8, 1.0)) / 9.0
			view.gfx.rect(0.0, 213.0 + u * u * 43.0, ArcadeGfx.W, 1.0, "#5b2a8c")
		g.set_fill("#5b2a8c")
		for i in range(-16, 17):
			for y in range(213, 256):
				g.fill_rect(ArcadeGfx.px(200.0 + float(i) * (12.0 + float(y - 213) * 0.9)), float(y), 1.0, 1.0)
		g.restore()

		# Stars (edition.js:16)
		var star_cols: Array[String] = ["#26305f", ArcadeGfx.N["vi"], ArcadeGfx.N["cy"]]
		for st in view.menu_stars:
			if float(st[1]) < 140.0:
				var z: int = int(st[2])
				view.gfx.rect(float(st[0]), float(st[1]), 2.0 if z > 2 else 1.0, 1.0, star_cols[z - 1])
	# Keep the skyline visible behind the ribbon but quiet under small text.
	g.save()
	g.global_alpha = 0.88
	view.gfx.rect(0, 196, 400, 60, "#080c24")
	g.restore()
	UI.horizon(view.gfx, 212)

const LOGO_LETTERS: Array[Texture2D] = [
	preload("res://assets/img/logo/logo_p.png"),
	preload("res://assets/img/logo/logo_o.png"),
	preload("res://assets/img/logo/logo_n.png"),
	preload("res://assets/img/logo/logo_g.png"),
]
const LOGO_OVERDRIVE: Texture2D = preload("res://assets/img/logo/logo_overdrive.png")
const LOGO_LETTER_W_PX: float = 34.0
const LOGO_LETTER_H_PX: float = 38.0
const LOGO_BADGE_W_PX: float = 136.0
const LOGO_BADGE_H_PX: float = 21.0

static func _title(view: PongArenaRenderer, g: Canvas2D, intro = null) -> void:
	# Clipen vector-baked AA PONG letters + AI OVERDRIVE plaque, keeping per-letter intro reveal and bounce.
	for i in range(4):
		var ls: float = intro.letter_scale(i) if intro != null else 1.0
		if ls <= 0.0:
			continue
		var cx: float = float(Layout.LETTER_X[i])
		var cy: float = float(Layout.TITLE_Y) + sin(view.now * 3.0 + float(i) * 0.6) * 2.0 * (intro.field_scale if intro != null else 1.0)
		var lx: float = cx - LOGO_LETTER_W_PX * 0.5
		var ly: float = cy - LOGO_LETTER_H_PX * 0.5
		var q: String = view.gfx.ramp(ArcadeGfx.RAINBOW, float(i) / 3.0)
		var scaled: bool = absf(ls - 1.0) > 0.001
		if scaled:
			_pop(g, Vector2(cx, cy), ls)
		view.gfx.light(func() -> void:
			g.global_alpha = 0.06
			view.gfx.oval(cx, cy, LOGO_LETTER_W_PX * 0.58, LOGO_LETTER_H_PX * 0.52, 0.0, q)
		)
		g.global_alpha = 1.0
		g.image_smoothing = true
		g.draw_image(LOGO_LETTERS[i], lx, ly, LOGO_LETTER_W_PX, LOGO_LETTER_H_PX)
		g.image_smoothing = false
		if intro != null:
			var flash: float = intro.letter_flash(i)
			if flash > 0.0:
				g.global_alpha = flash * 0.72
				view.gfx.oval(cx, cy, LOGO_LETTER_W_PX * 0.45, LOGO_LETTER_H_PX * 0.45, 0.0, "#ffffff")
				g.global_alpha = 1.0
		if scaled:
			g.restore()

	var sub_s: float = intro.subtitle_scale if intro != null else 1.0
	if sub_s <= 0.0:
		return
	var sub_scaled: bool = absf(sub_s - 1.0) > 0.001
	if sub_scaled:
		_pop(g, Layout.SUBTITLE, sub_s)
	g.image_smoothing = true
	g.draw_image(
		LOGO_OVERDRIVE,
		Layout.SUBTITLE.x - LOGO_BADGE_W_PX * 0.5,
		Layout.SUBTITLE.y - LOGO_BADGE_H_PX * 0.5,
		LOGO_BADGE_W_PX,
		LOGO_BADGE_H_PX
	)
	g.image_smoothing = false
	if sub_scaled:
		g.restore()

static func _preview(view: PongArenaRenderer, g: Canvas2D, boxes: Dictionary, intro) -> void:
	var scale: float = intro.arena_scale if intro != null else 1.0
	if scale <= 0.0:
		return
	var gfx := view.gfx
	var field := Layout.ARENA
	var x := field.position.x
	var y := field.position.y
	var w := field.size.x
	var mid := field.get_center()
	var tint := Color(Ribbon.TINT[view.menu_tile])
	_pop(g, mid, scale)
	gfx.frame(field, Color("1d3056").lerp(tint, 0.58), "#080c24")
	for i in range(1, 18):
		gfx.rect(x + i * 12 + 2, y + 16, 1, 58, "#112042")
	for i in 5:
		gfx.rect(x + 2, y + 16 + i * 12, w - 4, 1, "#112042")
	if view.menu_tile == "play":
		for i in 8:
			gfx.rect(mid.x - 1, y + 17 + i * 7, 2, 4, "#554793")
	for edge in [y, field.end.y - 2]:
		gfx.rect(x, edge, 34, 2, "#35e0ff")
		gfx.rect(field.end.x - 34, edge, 34, 2, "#ff3fa4")
	var content: float = intro.field_scale if intro != null else 1.0
	if content > 0.0:
		g.global_alpha = content
		if view.menu_tile == "play":
			_duel(view, field, tint)
			g.global_alpha = content
			_levels(view, boxes)
		else:
			_showcase(view, field)
	g.restore()

static func _showcase(view: PongArenaRenderer, field: Rect2) -> void:
	var gfx := view.gfx
	var id := view.menu_tile
	var tint: String = Ribbon.TINT[id]
	var x := field.position.x
	var y := field.position.y
	var tick := floori(view.now / PREVIEW_PERIOD_SEC)
	var lift := roundf(2 * sin(view.now * 3))
	var save: SaveData = view.game.save
	var title: String = Ribbon.LABEL[id]
	var headline := ""
	var detail := ""
	var portrait := ""
	if id == "refit":
		for i in view.menu_refits.size():
			var boss: String = view.menu_refits[i]
			var left := x + 4 + i * 107
			var accent := "#ff5263" if boss == "minimax" else UI.CYAN
			view.canvas.draw_image(ReworkRoster.COVERS[boss], left, y + 4, 105, 55)
			if boss == "deepseek":
				view.canvas.draw_image(preload("res://bosses/deepseek/arena/fish.png"), left + 3, y + 6 + lift, 99, 50)
			else:
				view.canvas.draw_image_region(preload("res://bosses/minimax/arena/parts.png"), 44, 12, 578, 576, left + 28, y + 6 - lift, 50, 50)
			gfx.rect(left, y + 59, 105, 1, accent)
			gfx.mid(ReworkRoster.ROOMS[boss], left + 52, y + 64, accent, 1.5)
		UI.button(gfx, Rect2(x + 6, y + 6, 32, 11), "BETA", UI.GOLD, true)
	else:
		match id:
			"over", "pro", "locked":
				var crew := save.crew().filter(func(a): return a.id != "mapper")
				var resume := id == "over" and save.course_at > 0 and not save.course_order.is_empty()
				var total := save.course_order.size() if resume else crew.size()
				var beaten := mini(save.course_at, total - 1) if resume else 0
				portrait = save.course_order[beaten] if resume else crew[tick % crew.size()].id
				headline = "%d / %d BOSS" % [beaten, total]
				var won := view.menu_pro_won if id == "pro" else view.menu_won_overdrive
				detail = "REPRENDRE" if resume else ("VAINCU !  -  REJOUER" if won else "BOSS RUSH")
				if id == "locked":
					detail = "BATS LE NIVEAU MAX X20..."
			"extra":
				portrait = "mapper"
				headline = "MAPPERATORINATOR"
				detail = "MAJ .ZIP DISPO" if view.menu_map_update else ("DEBLOQUER .ZIP" if not view.menu_map_ready else ("VAINCU !  -  REJOUER" if view.menu_won_extra else "MODE EXTRA : PRET"))
			"shop":
				UI.Icons.draw(view.canvas, "shop", Vector2(x + 39, y + 40 + lift), 3.5)
				headline = "BOOSTERS  X%d" % (view.menu_coins / ShopOverlay.BOOSTER_COST)
				detail = "%d / %d TOKENS" % [view.menu_coins, ShopOverlay.BOOSTER_COST]
			"album":
				var cards := ShopOverlay.cartes()
				var card := cards[tick % cards.size()]
				ShopOverlay.AlbumView.CardFx.draw_card_art(gfx, card.id, card.rarete, x + 17, y + 8 + lift, 45, 62, view.now)
				headline = "%d / %d CARTES" % [view.menu_cards, cards.size()]
				detail = str(card.nom).to_upper()
			"lore":
				portrait = ArcadeGfx.AIS[tick % ArcadeGfx.AIS.size()].id
				headline = "%d DOSSIERS IA" % ShopOverlay.LoreView.entries().size()
				detail = "BOSS VAINCUS : %d" % ShopOverlay.LoreView.beaten_count(save)
		if not portrait.is_empty():
			gfx.img(portrait, x + 14, y + 8 + lift, 50)
			gfx.mid(CheatRegistry.ai_info(portrait).name, x + 39, y + 65, tint)
		gfx.draw_text(title, x + 80, y + 12, tint, 1.5)
		gfx.rect(x + 80, y + 25, 130, 1, Color(tint, 0.6))
		gfx.draw_text(headline, x + 80, y + 33, "#ffffff", minf(2, 130 / gfx.text_width(headline)))
		gfx.draw_text(detail, x + 80, y + 55, UI.TEXT, minf(1.25, 130 / maxf(1, gfx.text_width(detail))))
	var launch := "VERROUILLE" if id == "locked" else "ENTREE / CLIC   LANCER"
	UI.button(gfx, Rect2(x + 5, y + 77, 210, 14), launch, "#ffffff" if view.menu_hot == "hero" else tint, id != "locked")

static func _duel(view: PongArenaRenderer, field: Rect2, tint: Color) -> void:
	var gfx := view.gfx
	var x := field.position.x
	var y := field.position.y
	var right := field.end.x
	var middle := field.get_center().x
	var cy := y + 44
	var tick := floori(view.now / PREVIEW_PERIOD_SEC)
	var ai := ArcadeGfx.AIS[tick % PREVIEW_COUNT]
	gfx.draw_text("ARCH-CHAN", x + 7, y + 7, "#35e0ff")
	gfx.stamp(middle - 13, y + 9, 1.7 + 0.4 * sin(view.now * 4), tint)
	gfx.mid("LIVE", middle + 2, y + 7, tint)
	gfx.right(ai.name, right - 7, y + 7, "#ff87c0")
	gfx.rect(x + 5, y + 14, field.size.x - 10, 1, "#233769")
	var wave := sin(view.now * 3.7)
	gfx.img(view.game.save.equipped_face, x + 7, cy - 18 + wave * 4, 36)
	gfx.img(ai.id, right - 39, cy - 15 - wave * 4, 30)
	view.barres.draw_paddle(view.game.save.equipped_bar, x + 48, cy + wave * 11, 11, view.now)
	view.barres.draw_paddle(ai.id, right - 56, cy + sin(view.now * 3.7 + 0.42) * 11, 11, view.now, 0, true)
	for i in range(7, -1, -1):
		var t := view.now - i * 0.024
		var bx := middle + (absf(fposmod(t * 1.65, 2.0) - 1.0) * 2 - 1) * (field.size.x * 0.5 - 60)
		gfx.stamp(bx, cy + sin(t * 3.7) * 15, 1 if i > 3 else (2 if i else 3), gfx.ramp(["#ffffff", "#35e0ff", "#ff3fa4"], i / 7.0))

static func _levels(view: PongArenaRenderer, boxes: Dictionary) -> void:
	for i in range(ArcadeGfx.LEVELS.size()):
		var lv: Dictionary = ArcadeGfx.LEVELS[i]
		var lb: Rect2 = boxes["level%d" % i]
		var on: bool = i == view.menu_level
		var is_open: bool = i <= view.menu_top_level
		view.gfx.frame(lb, lv["c"] if on or view.menu_hot == "level%d" % i else ("#33407a" if is_open else "#1a2147"), "#231a56" if on else ArcadeGfx.N["ink"])
		var cx: float = lb.get_center().x
		var top := lb.position.y
		if is_open:
			view.gfx.mid(lv["n"], cx, top + 4, "#ffffff" if on else lv["c"])
		else:
			view.gfx.rect(cx - 3.0, top + 6, 7.0, 5.0, "#4a568f")
			view.gfx.rect(cx - 2.0, top + 3, 1.0, 3.0, "#4a568f")
			view.gfx.rect(cx + 2.0, top + 3, 1.0, 3.0, "#4a568f")
			view.gfx.rect(cx - 2.0, top + 3, 5.0, 1.0, "#4a568f")
