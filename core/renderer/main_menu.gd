extends RefCounted

const PREVIEW_PERIOD_SEC: float = 1.6
const PREVIEW_COUNT: int = 20

# Every box of the main menu, on three equal columns. The drawing and the clicks both read it.
static func menu_boxes(view: PongArenaRenderer) -> Dictionary:
	var out: Dictionary = {"wins": ArcadeGfx.cell(2, 3, 4.0, 13.0), "play": ArcadeGfx.cell(0, 1, 170.0, 20.0)}
	for i in range(ArcadeGfx.LEVELS.size()):
		out["level%d" % i] = ArcadeGfx.cell(i, 5, 90.0, 14.0, 1, 2.0, 16.0, 384.0)
	# Intentional (owner, 2026-12-31): keep only the top-left Mapperatorinator download/launch button (GET_BOX)
	# and drop the duplicate "T : TEST MAPPERATORINATOR" row button so OVERDRIVE / FULL CHEAT span cleanly.
	var debug: bool = view.game != null and view.game.debug_mode
	var has_mapper_btn: bool = not debug and (view.menu_seen_overdrive or view.menu_won_overdrive or view.menu_been)
	if ReworkRoster.ENABLED:
		out["over" if view.menu_seen_overdrive or view.menu_won_overdrive else "locked"] = ArcadeGfx.cell(0, 2, 194.0, 15.0)
		out["refit"] = ArcadeGfx.cell(1, 2, 194.0, 15.0)
	elif view.menu_won_overdrive:
		out["over"] = ArcadeGfx.cell(0, 2, 194.0, 15.0)
		out["pro"] = ArcadeGfx.cell(1, 2, 194.0, 15.0)
	elif view.menu_seen_overdrive or not view.menu_been:
		out["over" if view.menu_seen_overdrive else "locked"] = ArcadeGfx.cell(0, 1, 194.0, 15.0)
	if debug:
		out["show"] = PongArenaRenderer.SHOW_BOX
	if has_mapper_btn or (not debug and MapPack.needs_update()):
		out["getmap"] = PongArenaRenderer.GET_BOX
	var row: Array[String] = ["shop", "album", "lore", "settings"]
	for i in range(row.size()):
		out[row[i]] = ArcadeGfx.cell(i, row.size(), 213.0, 15.0)
	out["extra"] = ArcadeGfx.cell(0, 1, 232.0, 15.0)
	if view.game != null and view.game.updater != null and view.game.updater.visible():
		if view.game.updater.has_update():
			out["update"] = Rect2(137.0, 2.0, 126.0, 17.0)
		elif debug:
			out["update"] = Rect2(139.0, 4.0, 82.0, 13.0)
		else:
			out["update"] = ArcadeGfx.cell(1, 3, 4.0, 13.0)
	return out

static func draw(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	_backdrop(view, g)
	var intro = view.game.boot if view.game != null else null
	var boxes := view.menu_boxes()
	_title(view, g, intro)
	var ai := _preview(view, g, boxes, intro)
	_actions(view, g, boxes, intro)
	_shortcuts(view, g, boxes, ai, intro)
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
	else:
		for x in range(-28, 428, 4):
			view.gfx.rect(float(x), 211.0, 4.0, 1.0, view.gfx.ramp(ArcadeGfx.RAINBOW, clampf(float(x) / ArcadeGfx.W, 0.0, 1.0)))

static func _title(view: PongArenaRenderer, g: Canvas2D, intro = null) -> void:
	# Bouncing rainbow PONG (edition.js:17) — revealed letter by letter as Claude places them.
	var letters: String = "PONG"
	for i in range(4):
		var ls: float = intro.letter_scale(i) if intro != null else 1.0
		if ls <= 0.0:
			continue
		var c: String = letters[i]
		var lx: float = 134.0 + float(i) * 34.0
		var ly: float = 21.0 + sin(view.now * 3.0 + float(i) * 0.6) * 2.0
		var q: String = view.gfx.ramp(ArcadeGfx.RAINBOW, float(i) / 3.0)
		var scaled: bool = absf(ls - 1.0) > 0.001
		if scaled:
			_pop(g, Vector2(lx + (16.0 if i == 2 else 12.0), ly + 20.0), ls)
		view.gfx.light(func() -> void:
			g.global_alpha = 0.05
			for e in [6.0, 3.0]:
				view.gfx.rect(lx - e, ly - e, 28.0 + e * 2.0, 40.0 + e * 2.0, q)
		)
		g.global_alpha = 1.0
		view.gfx.draw_text(c, lx + 3.0, ly + 3.0, ArcadeGfx.P["dark"], 8.0)
		view.gfx.draw_text(c, lx - 1.0, ly, "#ffffff", 8.0)
		view.gfx.draw_text(c, lx + 1.0, ly + 1.0, q, 8.0)
		if intro != null:
			var flash: float = intro.letter_flash(i)
			if flash > 0.0:
				g.global_alpha = flash * 0.85
				view.gfx.draw_text(c, lx + 1.0, ly + 1.0, "#ffffff", 8.0)
				g.global_alpha = 1.0
		if scaled:
			g.restore()

	var sub_s: float = intro.subtitle_scale if intro != null else 1.0
	if sub_s <= 0.0:
		return
	var sub_scaled: bool = absf(sub_s - 1.0) > 0.001
	if sub_scaled:
		_pop(g, Vector2(200.0, 62.0), sub_s)

	# Slanted stamp (edition.js:19, V2-D01 supersampled texture)
	BallFx.draw_tilted_stamp(g, view.gfx, 328.0, 50.0, -0.22)
	g.global_alpha = 1.0

	# AI OVERDRIVE subtitle (edition.js:20)
	var sub_x: float = 200.0 - view.gfx.text_width("AI OVERDRIVE", 3.0) * 0.5
	view.gfx.draw_text("AI OVERDRIVE", sub_x + 1.0, 67.0, "#5a0f2a", 3.0)
	view.gfx.draw_text("AI", sub_x, 66.0, ArcadeGfx.N["cy"], 3.0)
	view.gfx.draw_text("OVERDRIVE", sub_x + view.gfx.text_width("AI ", 3.0) + 3.0, 66.0, "#ffffff" if fposmod(view.now, 3.0) < 0.08 else "#ff4f7a", 3.0)
	if sub_scaled:
		g.restore()

static func _preview(view: PongArenaRenderer, g: Canvas2D, boxes: Dictionary, intro = null) -> Dictionary:
	# Preview arena box (edition.js:21-24)
	var field: Rect2 = ArcadeGfx.cell(0, 1, 86.0, 80.0)
	var bx: float = field.position.x
	var by: float = 86.0
	var bw: float = field.size.x
	var middle: float = roundf(field.get_center().x)
	var bh: float = 80.0
	var b_off: float = sin(view.now * 3.7) * 22.0
	var mid_y: float = by + 49.0
	var ai: Dictionary = ArcadeGfx.AIS[int(floor(view.now / PREVIEW_PERIOD_SEC)) % PREVIEW_COUNT]
	var arena_s: float = intro.arena_scale if intro != null else 1.0
	if arena_s <= 0.0:
		return ai
	var arena_scaled: bool = absf(arena_s - 1.0) > 0.001
	if arena_scaled:
		g.save()
		g.translateXY(200.0, 126.0)
		g.scaleXY(maxf(0.001, arena_s), 0.78 + 0.22 * clampf(arena_s, 0.0, 1.0))
		g.translateXY(-200.0, -126.0)
	view.gfx.light(func() -> void:
		g.global_alpha = 0.07
		for e in [7.0, 4.0, 2.0]:
			view.gfx.rect(bx - e, by - e, bw + e * 2.0, bh + e * 2.0, ArcadeGfx.P["ok"])
	)
	g.global_alpha = 1.0
	view.gfx.rect(bx, by, bw, bh, ArcadeGfx.P["ok"])
	view.gfx.rect(bx + 2.0, by + 2.0, bw - 4.0, bh - 4.0, "#0a0f26")
	for q in range(1, ceili(bw / 12.0)):
		view.gfx.rect(bx + float(q) * 12.0, by + 2.0, 1.0, bh - 4.0, "#10204a")
	for q in range(1, 7):
		view.gfx.rect(bx + 2.0, by + float(q) * 12.0, bw - 4.0, 1.0, "#10204a")
	var content_a: float = intro.field_scale if intro != null else 1.0
	if content_a > 0.0:
		g.global_alpha = clampf(content_a, 0.0, 1.0)
		var qy: float = 4.0
		while qy < bh - 6.0:
			view.gfx.rect(middle - 1.0, by + qy, 2.0, 5.0, ArcadeGfx.N["vi"])
			qy += 10.0
		var p_face: String = view.game.save.equipped_face if (view.game != null and view.game.save != null) else "arch-app"
		var p_bar: String = view.game.save.equipped_bar if (view.game != null and view.game.save != null) else "vert"
		view.gfx.img(p_face, bx + 24.0, mid_y - 20.0 + b_off * 0.35)
		view.barres.draw_paddle(p_bar, bx + 78.0, mid_y + b_off * 0.6, 12.0, view.now, 0.0, false)
		view.barres.draw_paddle(ai["id"], bx + bw - 86.0, mid_y - b_off * 0.5, 12.0, view.now, 0.0, true)
		view.gfx.img(ai["id"], bx + bw - 58.0, mid_y - 14.0 - b_off * 0.35)
		for q in range(7, -1, -1):
			var tq: float = view.now - float(q) * 0.03
			view.gfx.stamp(middle + sin(tq * 2.4) * (bw * 0.5 - 96.0), mid_y + sin(tq * 3.7) * 22.0, 1.0 if q > 3 else (2.0 if q > 0 else 3.0), view.gfx.ramp([ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["mg"]], float(q) / 7.0))
		_levels(view, boxes)
		g.global_alpha = 1.0
	if arena_scaled:
		g.restore()
	return ai

static func _levels(view: PongArenaRenderer, boxes: Dictionary) -> void:
	for i in range(ArcadeGfx.LEVELS.size()):
		var lv: Dictionary = ArcadeGfx.LEVELS[i]
		var lb: Rect2 = boxes["level%d" % i]
		var on: bool = i == view.menu_level
		var is_open: bool = i <= view.menu_top_level
		view.gfx.frame(lb, lv["c"] if on else ("#33407a" if is_open else "#1a2147"), "#231a56" if on else ArcadeGfx.N["ink"])
		var cx: float = lb.get_center().x
		if is_open:
			view.gfx.mid(lv["n"], cx, 95.0, "#ffffff" if on else lv["c"])
		else:
			view.gfx.rect(cx - 3.0, 96.0, 7.0, 5.0, "#4a568f")
			view.gfx.rect(cx - 2.0, 93.0, 1.0, 3.0, "#4a568f")
			view.gfx.rect(cx + 2.0, 93.0, 1.0, 3.0, "#4a568f")
			view.gfx.rect(cx - 2.0, 93.0, 5.0, 1.0, "#4a568f")

static func _begin_row(g: Canvas2D, intro, row_idx: int, y_center: float) -> bool:
	if intro == null:
		return true
	var rs: float = intro.row_scale(row_idx)
	if rs <= 0.0:
		return false
	var ox: float = intro.row_offset_x(row_idx)
	g.save()
	g.translateXY(200.0 + ox, y_center)
	g.scaleXY(clampf(rs, 0.001, 1.12), clampf(rs, 0.001, 1.12))
	g.translateXY(-200.0, -y_center)
	return true

static func _end_row(view: PongArenaRenderer, g: Canvas2D, intro, row_idx: int, flash_rect: Rect2) -> void:
	if intro == null:
		return
	var fl: float = intro.row_flash(row_idx)
	if fl > 0.0:
		g.global_alpha = fl * 0.45
		view.gfx.rect(flash_rect.position.x, flash_rect.position.y, flash_rect.size.x, flash_rect.size.y, "#ffffff")
		g.global_alpha = 1.0
	g.restore()

static func _actions(view: PongArenaRenderer, g: Canvas2D, boxes: Dictionary, intro = null) -> void:
	# Row 0: JOUER button (below the preview so both paddles stay visible).
	var play: Rect2 = boxes["play"]
	if _begin_row(g, intro, 0, play.get_center().y):
		var play_hot: bool = view.menu_hot == "play"
		g.global_alpha = 0.35
		var halo: float = 2.0 if play_hot else sin(view.now * 4.0) * 0.6 + 0.6
		view.gfx.rect(play.position.x - halo, play.position.y - halo, play.size.x + halo * 2.0, play.size.y + halo * 2.0, ArcadeGfx.P["ok"])
		g.global_alpha = 1.0
		view.gfx.button(play, "JOUER", ArcadeGfx.P["ok"], play_hot, 2.0, "#0b2a22")
		g.set_fill("#04150f" if play_hot else ArcadeGfx.P["ok"])
		g.begin_path()
		g.move_to(166.0, 175.0)
		g.line_to(174.0, 180.0)
		g.line_to(166.0, 185.0)
		g.fill()
		_end_row(view, g, intro, 0, play)

	var blink: String = "#ff6fbb" if fposmod(view.now * 3.0, 2.0) < 1.0 else ArcadeGfx.P["red"]
	var rich: bool = view.menu_coins >= ShopOverlay.BOOSTER_COST

	# Row 1: OVERDRIVE / REFONTES / FULL CHEAT / LOCKED
	var row1_rect: Rect2 = ArcadeGfx.cell(0, 1, 194.0, 15.0)
	if _begin_row(g, intro, 1, row1_rect.get_center().y):
		for row in [["over", "O : OVERDRIVE VAINCU" if view.menu_won_overdrive else "O : OVERDRIVE", ArcadeGfx.P["sun"] if view.menu_won_overdrive else blink, 1.0, "#3a0a2a"],
				["refit", "P : REFONTES  /  BETA", "#55ffec", 1.0, "#072836"],
				["pro", "P : OVERDRIVE FULL CHEAT", blink, 1.0, "#3a0a2a"],
				["locked", "BATS LE NIVEAU MAX X20...", "#4a568f", 1.0, "#0b102a"]]:
			if boxes.has(row[0]):
				view.gfx.button(boxes[row[0]], row[1], row[2], view.menu_hot == row[0], row[3], row[4])
		_end_row(view, g, intro, 1, row1_rect)

	# Row 2: BOUTIQUE / COLLECTION / LORE / REGLAGES
	var row2_rect: Rect2 = ArcadeGfx.cell(0, 1, 213.0, 15.0)
	if _begin_row(g, intro, 2, row2_rect.get_center().y):
		for row in [["shop", "B : BOUTIQUE", "#ffffff" if rich and fposmod(view.now * 2.0, 2.0) < 1.0 else ArcadeGfx.P["sun"], 1.5, ArcadeGfx.N["ink"]],
				["album", "C : COLLECTION", ArcadeGfx.N["cy"], 1.5, ArcadeGfx.N["ink"]],
				["lore", "H : LORE IA", "#c77dff", 1.5, ArcadeGfx.N["ink"]],
				["settings", "R : REGLAGES", "#a9b6e0", 1.5, ArcadeGfx.N["ink"]]]:
			if boxes.has(row[0]):
				view.gfx.button(boxes[row[0]], row[1], row[2], view.menu_hot == row[0], row[3], row[4])
		_end_row(view, g, intro, 2, row2_rect)

	# Row 3: MODE EXTRA
	var extra_rect: Rect2 = boxes["extra"]
	if _begin_row(g, intro, 3, extra_rect.get_center().y):
		var ex_col: String = "#00eeff" if view.menu_won_extra else "#ff4da6"
		var ex_label: String = "E : MODE EXTRA  -  ULTIME DEBLOQUE !" if view.menu_won_extra else "E : MODE EXTRA  -  BOSS SPECIAUX"
		view.gfx.button(extra_rect, ex_label, ex_col, view.menu_hot == "extra", 1.0, "#1d0924")
		_end_row(view, g, intro, 3, extra_rect)

static func _shortcuts(view: PongArenaRenderer, g: Canvas2D, boxes: Dictionary, ai: Dictionary, intro = null) -> void:
	var hs: float = intro.hud_scale if intro != null else 1.0
	if hs <= 0.0:
		return
	var hud_anim: bool = hs < 1.0
	if hud_anim:
		g.save()
		g.translateXY(0.0, -18.0 * (1.0 - hs))
		g.global_alpha = clampf(hs, 0.0, 1.0)
	# Top row: tokens, update, trophies
	view.gfx.frame(ArcadeGfx.cell(0, 3, 4.0, 13.0), "#33407a", ArcadeGfx.N["ink"])
	view.gfx.stamp(21.0, 10.0, 4.0, ArcadeGfx.P["sun"])
	view.gfx.stamp(21.0, 10.0, 2.0, "#c98a10")
	view.gfx.mid("%d TOKENS" % view.menu_coins, 74.0, 8.0, ArcadeGfx.P["sun"])
	view.gfx.button(boxes["wins"], "S : SUCCES %d / %d" % [view.menu_wins, view.menu_total_wins], ArcadeGfx.P["sun"] if view.menu_hot == "wins" else "#33407a", view.menu_hot == "wins", 1.0, ArcadeGfx.N["ink"])
	if view.menu_hot != "wins":
		view.gfx.mid("S : SUCCES %d / %d" % [view.menu_wins, view.menu_total_wins], boxes["wins"].get_center().x, 8.0, ArcadeGfx.P["sun"])
	if boxes.has("update"):
		var up: GameUpdater = view.game.updater
		var ub: Rect2 = boxes["update"]
		var hot_u: bool = view.menu_hot == "update"
		var eng: bool = view.game.save != null and view.game.save.english
		if up.has_update():
			# Wallora-style 1-click update pill: calm vivid electric blue, gentle subtle glow (no harsh strobing).
			var err: bool = up.state == "error"
			var pulse_u: float = 0.5 + 0.5 * sin(view.now * 2.2)
			var main_col: String = "#ff4f5e" if err else "#4cc9ff"
			var glow_col: String = "#ff4f5e" if err else "#0099ff"
			g.global_alpha = 0.22 * (0.7 + 0.3 * pulse_u)
			view.gfx.rect(ub.position.x - 1.5, ub.position.y - 1.5, ub.size.x + 3.0, ub.size.y + 3.0, glow_col)
			g.global_alpha = 1.0
			var fill_col: String = glow_col if hot_u else ("#3a0e18" if err else "#0b4f8c")
			view.gfx.frame(ub, main_col, fill_col, 2.0)
			if not hot_u and up.state == "load":
				var pw: float = (ub.size.x - 4.0) * up.progress()
				view.gfx.rect(ub.position.x + 2.0, ub.position.y + 2.0, pw, ub.size.y - 4.0, "#0088dd")
				if pw > 2.0:
					view.gfx.rect(ub.position.x + pw, ub.position.y + 2.0, 2.0, ub.size.y - 4.0, "#8ce8ff")
			var ax: float = ub.position.x + 11.0
			var ic: String = ArcadeGfx.N["ink"] if hot_u else "#ffffff"
			view.gfx.rect(ax - 1.5, ub.position.y + 3.5, 3.0, 5.0, ic)
			g.set_fill(ic)
			g.begin_path()
			g.move_to(ax - 4.5, ub.position.y + 8.0)
			g.line_to(ax + 4.5, ub.position.y + 8.0)
			g.line_to(ax, ub.position.y + 12.2)
			g.fill()
			view.gfx.rect(ax - 4.5, ub.position.y + 13.2, 9.0, 1.5, ic)
			var tx: float = ub.position.x + 71.0
			view.gfx.mid(up.label(eng), tx, ub.position.y + 3.0, ArcadeGfx.N["ink"] if hot_u else "#ffffff")
			view.gfx.mid(up.sublabel(eng), tx, ub.position.y + 10.0, ArcadeGfx.N["ink"] if hot_u else ("#ff9aa2" if err else "#8ce8ff"))
		else:
			# Wallora-style top-bar update button: clean, clearly visible blue pill with icon + OS badge (1 click checks GitHub).
			var ok_flash: bool = up._flash_ok > 0.0
			var idle_col: String = "#3dffb0" if ok_flash else ("#6cd4ff" if hot_u or up.state == "check" else "#2f9eff")
			view.gfx.frame(ub, idle_col, "#134272" if hot_u else "#0c203c")
			var ax0: float = ub.position.x + 9.0
			var ic0: String = "#ffffff" if hot_u else ("#3dffb0" if ok_flash else "#4cc9ff")
			view.gfx.rect(ax0 - 1.0, ub.position.y + 3.0, 2.0, 4.0, ic0)
			g.set_fill(ic0)
			g.begin_path()
			g.move_to(ax0 - 3.5, ub.position.y + 6.5)
			g.line_to(ax0 + 3.5, ub.position.y + 6.5)
			g.line_to(ax0, ub.position.y + 9.8)
			g.fill()
			view.gfx.rect(ax0 - 3.5, ub.position.y + 10.5, 7.0, 1.0, ic0)
			var lbl_idle: String = up.short_label(eng) if ub.size.x < 100.0 else up.label(eng)
			view.gfx.mid(lbl_idle, ub.position.x + ub.size.x * 0.5 + 5.0, ub.position.y + 4.0, "#ffffff" if hot_u else ("#3dffb0" if ok_flash else "#e2f4ff"))
		if view.game.debug_mode and not up.has_update():
			view.gfx.button(Rect2(223.0, 4.0, 38.0, 13.0), "F2:DBG", "#c8ff3d", false, 1.0, ArcadeGfx.N["ink"])
	elif view.game.debug_mode:
		view.gfx.button(ArcadeGfx.cell(1, 3, 4.0, 13.0), "F2 : DEBUG", "#c8ff3d", false, 1.0, ArcadeGfx.N["ink"])
	if boxes.has("show"):
		var sb: Rect2 = boxes["show"]
		var hot_s: bool = view.menu_hot == "show"
		var ink: String = "#080a18" if hot_s else "#ff6fbb"
		view.gfx.frame(sb, "#ff6fbb", "#ff6fbb" if hot_s else "#2a0a20", 2.0)
		view.gfx.mid("PRESENTATION", sb.get_center().x, 29.0, ink, 1.5)
		view.gfx.mid("CHAT, OVERDRIVE, COMBAT", sb.get_center().x, 40.0, "#080a18" if hot_s else "#ffffff")
		view.gfx.img(ai["id"], sb.get_center().x - 9.0, 48.0, 18.0)
		view.gfx.mid("CHOISIR LE BOSS", sb.get_center().x, 70.0, "#080a18" if hot_s else ArcadeGfx.P["sun"])
	if boxes.has("getmap"):
		var mb: Rect2 = boxes["getmap"]
		var need_up: bool = MapPack.needs_update()
		var here: bool = MapPack.ready() and not need_up # zip already imported with right ID: starts the boss cleanly
		var hot_g: bool = view.menu_hot == "getmap"
		if need_up:
			g.global_alpha = 0.22
			view.gfx.rect(mb.position.x - 1.5, mb.position.y - 1.5, mb.size.x + 3.0, mb.size.y + 3.0, "#ffe45c")
			g.global_alpha = 1.0
		var border_col: String = "#ffe45c" if need_up else "#ff66ab"
		view.gfx.frame(mb, border_col, "#ff66ab" if hot_g else ("#3a1428" if need_up else "#2a0a20"), 2.0 if need_up else 1.0)
		view.gfx.img("mapper", mb.position.x + 3.0, mb.position.y + 6.0, 18.0)
		view.gfx.mid("MAJ MAPPERATOR" if need_up else ("LANCER" if here else "DEBLOQUER"), mb.position.x + 64.0, mb.position.y + 8.0, "#080a18" if hot_g else ("#ffe45c" if need_up else "#ffffff"))
		view.gfx.mid("NOUVEAU .ZIP DISPO" if need_up else "MAPPERATORINATOR", mb.position.x + 64.0, mb.position.y + 18.0, "#080a18" if hot_g else ("#ffffff" if need_up else "#ff9ac4"))
	if hud_anim:
		g.global_alpha = 1.0
		g.restore()
