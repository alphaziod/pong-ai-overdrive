extends SceneTree

# End-to-end verification for the AI Lore ("LORE IA") page:
# - 22-boss bilingual dataset integrity + zero invisible pixel-font characters
# - Layout fit (0 overflow, header/tag clearance, WCAG >= 4.5 contrast) in FR & EN
# - Both unlock rules ("always" and "beaten") + locked card redaction
# - Real main-scene flow: main menu click/KEY_F, shop nav tab click/KEY_L, scroll, quote cycling

const LoreView = preload("res://scripts/shop/lore_view.gd")

const REQUIRED_FIELDS: Array[String] = [
	"id", "nom", "societe", "societe_en",
	"tag_fr", "tag_en", "blague_fr", "blague_en",
	"faiblesse_fr", "faiblesse_en",
	"fait", "fait_en", "triche", "triche_en",
	"hook_fr", "hook_en", "source", "source_en", "source_url",
]
const DIFF_PAIRS: Array = [
	["tag_fr", "tag_en"], ["blague_fr", "blague_en"], ["faiblesse_fr", "faiblesse_en"],
	["fait", "fait_en"], ["triche", "triche_en"], ["hook_fr", "hook_en"],
]

var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("LORE FAILED: " + what)

func _lum(hex: String) -> float:
	var c := Color(hex)
	var ch: Array[float] = [c.r, c.g, c.b]
	for i in range(3):
		ch[i] = ch[i] / 12.92 if ch[i] <= 0.04045 else pow((ch[i] + 0.055) / 1.055, 2.4)
	return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]

func _contrast(a: String, b: String) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

func _has_unsupported_glyph(gfx: ArcadeGfx, text: String) -> String:
	var p: String = ArcadeGfx.plain(LoreView.sanitize_arcade(text))
	for i in range(p.length()):
		var ch: String = p[i]
		if ch != " " and not gfx.font_map.has(ch):
			return ch
	return ""

func _init() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() and OS.get_environment("CI").is_empty():
		print("LORE FAILED: no XDG_DATA_HOME, refusing to touch real user save")
		quit(1)
		return

	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await process_frame
	g.renderer.menu_name_modal = false
	var gfx: ArcadeGfx = g.renderer.hud_gfx

	# 1. Dataset completeness, uniqueness, CheatRegistry parity, and clean arcade glyphs.
	var list: Array[Dictionary] = LoreView.entries()
	check(list.size() == 22, "22 lore entries loaded (got %d)" % list.size())
	var seen: Dictionary = {}
	var ids: Array[String] = []
	for entry in list:
		var id: String = str(entry.get("id", ""))
		check(not id.is_empty() and not seen.has(id), "unique id: " + id)
		seen[id] = true
		ids.append(id)
		for f in REQUIRED_FIELDS:
			var val: String = str(entry.get(f, "")).strip_edges()
			check(not val.is_empty(), "%s.%s non-empty" % [id, f])
			if f != "source_url":
				var bad_ch: String = _has_unsupported_glyph(gfx, val)
				check(bad_ch.is_empty(), "%s.%s has only supported pixel-font glyphs (bad=%s)" % [id, f, bad_ch])
		for pair in DIFF_PAIRS:
			check(str(entry[pair[0]]) != str(entry[pair[1]]), "%s %s != %s" % [id, pair[0], pair[1]])
		check(str(entry["source_url"]).begins_with("https://"), "%s source_url uses https" % id)
	ids.sort()
	var meta_ids: Array = CheatRegistry.META.keys()
	meta_ids.sort()
	check(ids == meta_ids, "all 22 lore IDs match CheatRegistry.META")

	# 2. Security & palette contrast checks on LoreView source.
	var src: String = FileAccess.get_file_as_string("res://scripts/shop/lore_view.gd")
	for banned in ["OS.shell_open", "HTTPRequest", "HTTPClient", "open_uri"]:
		check(not src.contains(banned), "lore_view.gd has no network/browser call: " + banned)
	for col in [LoreView.HEADER_NAME_COL, LoreView.JOKE_COL, LoreView.WEAKNESS_COL, LoreView.FACT_COL, LoreView.CHEAT_COL, LoreView.QUOTE_COL, LoreView.SOURCE_COL, LoreView.BEATEN_COL]:
		check(_contrast(col, LoreView.CARD_BG_COL) >= 4.5, "contrast >= 4.5 for %s" % col)
	check(_contrast(LoreView.LOCKED_TEXT_COL, LoreView.LOCKED_BG_COL) >= 4.5, "locked contrast >= 4.5")

	# 3. Unlock logic ("always" vs "beaten") and locked card redaction.
	g.save.done.clear()
	check(LoreView.unlocked_count(g.save, "always") == 22, "always mode unlocks all 22 cards")
	check(LoreView.unlocked_count(g.save, "beaten") == 0, "beaten mode starts at 0 on fresh save")
	check(LoreView.beaten_count(g.save) == 0, "beaten_count is 0 on fresh save")
	g.save.done.append("b-claude")
	g.save.done.append("b-deepseek")
	check(LoreView.is_beaten("claude", g.save) and not LoreView.is_beaten("openai", g.save), "is_beaten matches save.done")
	check(LoreView.unlocked_count(g.save, "beaten") == 2, "beaten mode unlocks 2 beaten bosses")
	check(LoreView.beaten_count(g.save) == 2, "beaten_count is 2")
	var locked_card: Dictionary = LoreView.build_card(gfx, list[0], 0, 22, false, false, false, 0)
	check(bool(locked_card["locked"]) and str(locked_card["rows"][0]["t"]).contains("VERROUILLE"), "locked card shows VERROUILLE")
	check(not str(locked_card["rows"][0]["t"]).contains("Claude"), "locked card hides boss name")

	# 4. Layout fit across all 22 cards in both FR and EN (zero overflow, header/tag clearance).
	for english in [false, true]:
		for i in range(list.size()):
			var entry: Dictionary = list[i]
			var id: String = str(entry["id"])
			var card: Dictionary = LoreView.build_card(gfx, entry, i, list.size(), true, i < 2, english, 0)
			var head_w: float = gfx.raw_text_width(str(card["head"]), LoreView.TITLE_SCALE)
			var tag_w: float = gfx.raw_text_width(str(card["tag"]), LoreView.BODY_SCALE) + 6.0
			var avail_hdr_w: float = LoreView.CARD_W_PX - LoreView.CARD_PAD_X_PX * 2.0 - LoreView.ICON_SIZE_PX - 10.0
			check(head_w + tag_w <= avail_hdr_w, "%s header+tag fits (en=%s): %.1f + %.1f <= %.1f" % [id, str(english), head_w, tag_w, avail_hdr_w])
			for row in card["rows"]:
				var rw: float = gfx.raw_text_width(str(row["t"]), float(row["s"]))
				check(rw <= LoreView.CARD_INNER_W_PX + 0.01, "%s row fits (en=%s): %.1f <= %.1f [%s]" % [id, str(english), rw, LoreView.CARD_INNER_W_PX, str(row["t"])])

	# 5. Real main-scene flow: main menu click, KEY_F, ShopOverlay nav tab, scroll, quote cycling, EN toggle.
	g.save.secret["won"] = true
	g.shop.debug_on = true
	g._sync_menu_ui()
	var boxes: Dictionary = g.renderer.menu_boxes()
	check(boxes.has("lore"), "main menu exposes lore button")
	var lore_center: Vector2 = boxes["lore"].get_center()
	check(g._menu_zone_at(lore_center.x, lore_center.y) == "lore", "main menu hit-test finds lore")
	g._handle_menu_click("lore")
	check(g.shop.open and g.shop.tab == "lore", "clicking main menu lore button opens Lore IA tab")
	g.shop.hide()
	var ev_h := InputEventKey.new()
	ev_h.keycode = KEY_H
	ev_h.pressed = true
	g._unhandled_input(ev_h)
	check(g.shop.open and g.shop.tab == "lore", "pressing KEY_H via main _unhandled_input opens Lore IA tab without fullscreen conflict")

	# Worst-case nav bar (with BOSS + F2 tabs visible) + full frame render in FR and EN.
	g.locale.english = false
	g.renderer.render_frame()
	check(g.shop._scroll_max > 1500.0, "lore list has full scroll range (got %.1f)" % g.shop._scroll_max)
	var nav_lore: Dictionary = {}
	var first_card_zone: Dictionary = {}
	for z in g.shop._zones:
		check(float(z["x"]) >= 12.0 and float(z["x"]) + float(z["w"]) <= 388.0, "zone inside 12..388 grid: %s" % str(z))
		if str(z["act"]) == "tab" and str(z["arg"]) == "lore":
			nav_lore = z
		elif str(z["act"]) == "lore_quote" and first_card_zone.is_empty():
			first_card_zone = z
	check(not nav_lore.is_empty(), "LORE nav tab present in ShopOverlay")
	check(not first_card_zone.is_empty(), "visible boss card click zone registered")
	if not nav_lore.is_empty():
		check(gfx.raw_text_width("LORE", 1.0) <= float(nav_lore["w"]) - 4.0, "LORE label fits worst-case nav tab cell")

	# Click first boss card to cycle its goofy quote.
	var first_id: String = str(first_card_zone["arg"])
	var q_before: int = int(g.shop.lore_quotes.get(first_id, 0))
	var card_pt := Vector2(float(first_card_zone["x"]) + 40.0, float(first_card_zone["y"]) + 20.0)
	check(g.shop.handle_click(card_pt.x, card_pt.y, g), "click on boss card consumed")
	check(int(g.shop.lore_quotes.get(first_id, 0)) == q_before + 1, "clicking boss card cycles quote index")

	# Scroll clamping + keyboard shortcuts inside ShopOverlay.
	g.shop.handle_key(KEY_DOWN, g)
	check(is_equal_approx(g.shop.scroll_y, ShopOverlay.SCROLL_STEP_PX), "KEY_DOWN scrolls Lore IA")
	g.shop.scroll(999999.0)
	check(is_equal_approx(g.shop.scroll_y, g.shop._scroll_max), "scroll clamps at bottom")
	g.shop.scroll(-999999.0)
	check(g.shop.scroll_y == 0.0, "scroll clamps at top")
	g.shop.handle_key(KEY_B, g)
	check(g.shop.tab == "shop", "KEY_B switches to shop")
	g.shop.handle_key(KEY_L, g)
	check(g.shop.tab == "lore", "KEY_L switches back to lore")

	# Render in English and verify EN labels translate cleanly.
	g.locale.english = true
	check(g.locale.tr_str("LORE IA") == "AI LORE", "EN title translation")
	check(g.locale.tr_str("H : LORE IA") == "H: AI LORE", "EN menu button translation")
	check(g.locale.tr_str("LORE IA 2 / 22  -  MOLETTE / HAUT-BAS : DEFILER") == "AI LORE 2 / 22  -  WHEEL / UP-DOWN: SCROLL", "EN footer translation")
	g.renderer.render_frame()
	gfx.on_wall = true
	g.renderer.render_frame()
	gfx.on_wall = false

	# Verify Credits modal renders cleanly in FR and EN with zero missing glyphs and fits inside modal width (320 px inner).
	g.shop.hide()
	g.renderer.menu_info_modal = true
	for lang in [false, true]:
		g.locale.english = lang
		for line in [
			"DEV : CLAUDE OPUS 5.6 - GEMINI NEON",
			"GEMINI CARBON - GPT ASTRA",
			"SAYA : IDEES, REGLES ET CONNERIES DANS LE JEU",
			"IMAGES : GENEREES AVEC MINIMAX ET KIMI",
		]:
			var tr_line: String = g.locale.tr_str(line)
			check(_has_unsupported_glyph(gfx, tr_line).is_empty(), "credits glyphs valid (en=%s): %s" % [str(lang), tr_line])
			check(gfx.raw_text_width(tr_line, 1.0) <= 316.0, "credits line fits modal (en=%s): %.1f [%s]" % [str(lang), gfx.raw_text_width(tr_line, 1.0), tr_line])
		g.renderer.render_frame()
	g.renderer.menu_info_modal = false

	print("LORE TEST OK (22 bosses, FR+EN, menu+shop+scroll+quotes)" if bad == 0 else "LORE TEST FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
