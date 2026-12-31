extends RefCounted

# Scrollable, filterable trading card Album and Full-Screen Zoom view.
# Why: supports 400+ cards cleanly with viewport culling, category (OS/TECH/SOFT/AI)
# and rarity (UP/UR/R/C) filters, and live rarity effects via CardFx.

const CardFx = preload("res://scripts/shop/card_fx.gd")

const FILTER_ROW1_Y_PX: float = 30.0
const FILTER_ROW2_Y_PX: float = 42.0
const FILTER_ROW_H_PX: float = 10.0
const GRID_TOP_Y_PX: float = 55.0
const GRID_COLS: int = 4
const CARD_H_PX: float = 96.0
const CARD_ROW_STEP_PX: float = 100.0
const CLIP_TOP_Y_PX: float = 53.0
const CLIP_BOTTOM_Y_PX: float = 242.0
const SCROLL_BOTTOM_PAD_PX: float = 240.0

const CAT_FILTERS: Array = [
	["all", "TOUT", "#eafcff"],
	["os", "OS", "#35e0ff"],
	["tech", "TECH", "#ff8a3d"],
	["soft", "SOFT", "#3dffb0"],
	["ai", "AI", "#ff6fbb"],
]

const RAR_FILTERS: Array = [
	["all", "TOUTES", "#eafcff"],
	["prismatic", "UP", "#ff55ff"],
	["ultra", "UR", "#ffd23f"],
	["rare", "R", "#35e0ff"],
	["commune", "C", "#a9b6e0"],
]

const CAT_LABELS: Dictionary = {
	"os": "OS",
	"tech": "TECH",
	"soft": "SOFT",
	"ai": "AI",
}

const CAT_COLS: Dictionary = {
	"os": "#35e0ff",
	"tech": "#ff8a3d",
	"soft": "#3dffb0",
	"ai": "#ff6fbb",
}

## Counts how many unique cards in the given list the player owns.
static func owned_count(save: SaveData, list: Array[Dictionary]) -> int:
	if save == null:
		return 0
	var n: int = 0
	for c in list:
		if int(save.own.get(str(c["id"]), 0)) > 0:
			n += 1
	return n

## Returns the subset of cards matching active category and rarity filters.
static func filtered_cards(list: Array[Dictionary], cat_filter: String, rar_filter: String) -> Array[Dictionary]:
	if cat_filter == "all" and rar_filter == "all":
		return list
	var out: Array[Dictionary] = []
	for c in list:
		if cat_filter != "all" and str(c.get("cat", "os")) != cat_filter:
			continue
		if rar_filter != "all" and str(c.get("rarete", "commune")) != rar_filter:
			continue
		out.append(c)
	return out

## Fits a card display name cleanly inside max_w_px without overflowing its tile.
static func fit_label(gfx: ArcadeGfx, text: String, max_w_px: float, scale: float = 1.0) -> String:
	var s: String = text.to_upper()
	if gfx.raw_text_width(s, scale) <= max_w_px:
		return s
	while s.length() > 3 and gfx.raw_text_width(s + "..", scale) > max_w_px:
		s = s.left(-1)
	return s.strip_edges() + ".."

## Draws the scrollable, filterable card album and returns scroll_max.
static func draw(shop: RefCounted, gfx: ArcadeGfx, save: SaveData, all_cards: Array[Dictionary], rang: Dictionary, now: float) -> float:
	var filtered: Array[Dictionary] = filtered_cards(all_cards, shop.album_cat, shop.album_rar)
	var rows_n: int = ceili(float(filtered.size()) / float(GRID_COLS))
	var scroll_max: float = maxf(0.0, GRID_TOP_Y_PX + float(rows_n) * CARD_ROW_STEP_PX - SCROLL_BOTTOM_PAD_PX)

	# 1. Draw visible cards first (clipped cleanly under the filter bar and above the footer).
	if filtered.is_empty():
		gfx.mid("AUCUNE CARTE DANS CE FILTRE", 200.0, 128.0, "#7f8fc0")
	else:
		var first_row: int = maxi(0, int(floor((shop.scroll_y - 8.0) / CARD_ROW_STEP_PX)))
		var last_row: int = mini(rows_n - 1, int(ceil((shop.scroll_y + (CLIP_BOTTOM_Y_PX - GRID_TOP_Y_PX) + 8.0) / CARD_ROW_STEP_PX)))
		for row_i in range(first_row, last_row + 1):
			var y: float = GRID_TOP_Y_PX + float(row_i) * CARD_ROW_STEP_PX - shop.scroll_y
			if y + CARD_H_PX < CLIP_TOP_Y_PX or y > CLIP_BOTTOM_Y_PX:
				continue
			for col_i in range(GRID_COLS):
				var idx: int = row_i * GRID_COLS + col_i
				if idx >= filtered.size():
					break
				var c: Dictionary = filtered[idx]
				var cid: String = str(c["id"])
				var rarete: String = str(c.get("rarete", "commune"))
				var cat: String = str(c.get("cat", "os"))
				var box: Rect2 = ArcadeGfx.cell(col_i, GRID_COLS, y, CARD_H_PX)
				var cnt: int = int(save.own.get(cid, 0)) if save != null else 0
				var owned: bool = cnt > 0
				var phase: float = float(idx % 17) * 0.13
				var rcol: String = CardFx.draw_card_frame(gfx, box, rarete, rang, now, owned, phase, false)
				var art_w: float = 54.0
				var art_h: float = 72.0
				var art_x: float = roundf(box.get_center().x - art_w * 0.5)
				var art_y: float = y + 4.0

				if owned:
					CardFx.draw_card_art(gfx, cid, rarete, art_x, art_y, art_w, art_h, now, phase, false)
					# Clip clickable zone strictly to the scrollable viewport so filter bars/footer always win.
					var vis_top: float = maxf(y, CLIP_TOP_Y_PX)
					var vis_bot: float = minf(y + CARD_H_PX, CLIP_BOTTOM_Y_PX)
					if vis_bot > vis_top:
						shop._add_zone(box.position.x, vis_top, box.size.x, vis_bot - vis_top, "zoom", c)
				else:
					var dos: Texture2D = gfx.get_img("cartes/dos")
					if dos != null:
						gfx.g.global_alpha = 0.30
						gfx.g.image_smoothing = true
						gfx.g.draw_image(dos, art_x, art_y, art_w, art_h)
						gfx.g.image_smoothing = false
						gfx.g.global_alpha = 1.0

				# Card display name (<Nom>-chan) + compact rarity/category/count footer.
				var title_txt: String = fit_label(gfx, str(c["nom"]), box.size.x - 6.0, 1.0) if owned else "???"
				gfx.draw_raw_text(title_txt, box.get_center().x - gfx.raw_text_width(title_txt, 1.0) * 0.5, y + 79.0, "#ffffff" if owned else "#6b77a8", 1.0)
				var short_r: String = str(rang.get(rarete, {}).get("s", "C"))
				var cat_lbl: String = str(CAT_LABELS.get(cat, "OS"))
				var meta_txt: String = "%s - %s%s" % [short_r, cat_lbl, (" X%d" % cnt if cnt > 1 else "")]
				var meta_col: String = rcol if owned else CardFx.rarity_color(gfx, rarete, rang, now, phase)
				gfx.draw_raw_text(meta_txt, box.get_center().x - gfx.raw_text_width(meta_txt, 1.0) * 0.5, y + 87.0, meta_col, 1.0)

	# 2. Draw opaque filter backdrop & buttons LAST so scrolled cards clip cleanly underneath them.
	gfx.rect(-ArcadeGfx.SIDE, 29.0, ArcadeGfx.WW, 25.0, "#0b102a")
	gfx.rect(-ArcadeGfx.SIDE, 53.0, ArcadeGfx.WW, 1.0, "#26305f")

	# Row 1: Category buttons (left 5 pills) + filtered owned counter (right).
	var cat_right: float = 310.0
	for i in range(CAT_FILTERS.size()):
		var cf: Array = CAT_FILTERS[i]
		var r: Rect2 = ArcadeGfx.cell(i, CAT_FILTERS.size(), FILTER_ROW1_Y_PX, FILTER_ROW_H_PX, 1, 2.0, ArcadeGfx.LEFT, cat_right)
		shop._cell(gfx, r, str(cf[1]), str(cf[2]), "album_cat", str(cf[0]), shop.album_cat == str(cf[0]))
	var shown_owned: int = owned_count(save, filtered)
	var cnt_str: String = "%d / %d" % [shown_owned, filtered.size()]
	gfx.right(cnt_str, ArcadeGfx.RIGHT, FILTER_ROW1_Y_PX + 3.0, "#ffd23f")

	# Row 2: Rarity buttons (TOUTES, UP, UR, R, C).
	for i in range(RAR_FILTERS.size()):
		var rf: Array = RAR_FILTERS[i]
		var rkey: String = str(rf[0])
		var col_rf: String = CardFx.rarity_color(gfx, "prismatic", rang, now, 0.0) if rkey == "prismatic" else str(rf[2])
		var r: Rect2 = ArcadeGfx.cell(i, RAR_FILTERS.size(), FILTER_ROW2_Y_PX, FILTER_ROW_H_PX, 1, 2.0)
		shop._cell(gfx, r, str(rf[1]), col_rf, "album_rar", rkey, shop.album_rar == rkey)

	return scroll_max

## Draws the full-screen zoomed card with its live rarity filter, full name, category, and subtitle.
static func draw_zoom(gfx: ArcadeGfx, g: Canvas2D, save: SaveData, zoomed_card: Dictionary, rang: Dictionary, now: float) -> void:
	g.global_alpha = 0.90
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#03040c")
	g.global_alpha = 1.0
	var cid: String = str(zoomed_card["id"])
	var rarete: String = str(zoomed_card.get("rarete", "commune"))
	var cat: String = str(zoomed_card.get("cat", "os"))
	var box := Rect2(128.0, 14.0, 144.0, 192.0)
	var rcol: String = CardFx.draw_card_frame(gfx, box, rarete, rang, now, true, 0.0, true)
	CardFx.draw_card_art(gfx, cid, rarete, 132.0, 18.0, 136.0, 184.0, now, 0.0, true)

	var nom_txt: String = str(zoomed_card["nom"]).to_upper()
	var nom_scale: float = 1.4 if gfx.raw_text_width(nom_txt, 1.4) <= 360.0 else 1.0
	gfx.draw_raw_text(nom_txt, 200.0 - gfx.raw_text_width(nom_txt, nom_scale) * 0.5, 211.0, "#ffffff", nom_scale)

	var r_name: String = gfx.tr_str(str(rang.get(rarete, {}).get("n", "COMMUNE")))
	var cat_lbl: String = str(CAT_LABELS.get(cat, "OS"))
	var sub: String = str(zoomed_card.get("sub", "")).to_upper()
	var cnt: int = int(save.own.get(cid, 0)) if save != null else 1
	var detail: String = "%s  -  %s" % [cat_lbl, r_name]
	if not sub.is_empty():
		detail += "  -  " + sub
	if cnt > 1:
		detail += "  X%d" % cnt
	gfx.draw_raw_text(detail, 200.0 - gfx.raw_text_width(detail, 1.0) * 0.5, 224.0, rcol, 1.0)
	gfx.mid("CLIC : RETOUR", 200.0, 238.0, ArcadeGfx.P["muted"])
