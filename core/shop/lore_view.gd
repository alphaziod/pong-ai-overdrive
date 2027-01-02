extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

# Modular AI Lore page ("LORE IA") rendered inside ShopOverlay.
# Why: keeps the 22-boss lore dataset loading, pixel-accurate text wrapping, and
# silly-AI card rendering decoupled from ShopOverlay's economy and input routing.

## Path to the bilingual 22-boss AI lore dataset.
const LORE_PATH: String = "res://assets/data/lore.json"

## Controls whether dossiers are immediately readable or gated behind beating each boss.
## Valid values: "always" (all 22 cards readable immediately, showing a BEATEN badge when won),
## "beaten" (locked until save.done contains "b-<boss_id>").
const UNLOCK_MODE: String = "always"

## Card layout geometry (virtual 400x256 canvas, aligned on ArcadeGfx's 12..388 grid).
const CARD_X_PX := 106.0
const CARD_W_PX := ArcadeGfx.RIGHT - CARD_X_PX
const CARD_PAD_X_PX := 10.0
const CARD_PAD_Y_PX := 6.0
const CARD_INNER_W_PX := CARD_W_PX - CARD_PAD_X_PX * 2
const ICON_SIZE_PX := 26.0
const HEADER_HEIGHT_PX := 32.0
const CARD_TOP := 36
const CARD_STEP := 205
const CARD_HEIGHT := 199
const TITLE_SCALE := 1.5
const BODY_SCALE := 1.0
const LINE_HEIGHT_PX := 7.0
const SECTION_GAP_PX := 5.0
const HEADER_NAME_COL := "#ffffff"
const BEATEN_COL := UI.MINT
const CARD_BG_COL := UI.GLASS
const LOCKED_BG_COL := UI.GLASS
const LOCKED_BORDER_COL := UI.LINE
const LOCKED_TEXT_COL := UI.MUTED
const JOKE_COL := UI.GOLD
const WEAKNESS_COL := "#ff86c1"
const FACT_COL := "#d6f8ff"
const CHEAT_COL := "#9de6ff"
const QUOTE_COL := UI.MINT
const SOURCE_COL := "#a3b2db"

static var _entries: Array[Dictionary] = []

## Loads and caches the 22 bilingual AI lore entries from disk (fails loudly if corrupt).
static func entries() -> Array[Dictionary]:
	if not _entries.is_empty():
		return _entries
	var raw: String = FileAccess.get_file_as_string(LORE_PATH)
	assert(not raw.is_empty(), "LoreView: failed to read %s" % LORE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	assert(parsed is Array, "LoreView: %s must parse as a JSON array" % LORE_PATH)
	for item in parsed:
		if item is Dictionary:
			_entries.append(item)
	return _entries

## Returns true when the given boss has been defeated at least once in Overdrive.
static func is_beaten(boss_id: String, save: SaveData) -> bool:
	if save == null or boss_id.is_empty():
		return false
	return save.done.has("b-" + boss_id)

## Evaluates whether a boss dossier is unlocked under the requested rule ("always" or "beaten").
static func is_unlocked(boss_id: String, save: SaveData, mode: String = UNLOCK_MODE) -> bool:
	if boss_id.is_empty():
		return false
	if mode == "always":
		return true
	return is_beaten(boss_id, save)

## Counts how many of the 22 dossiers are currently unlocked for footer status display.
static func unlocked_count(save: SaveData, mode: String = UNLOCK_MODE) -> int:
	var n: int = 0
	for item in entries():
		if is_unlocked(str(item.get("id", "")), save, mode):
			n += 1
	return n

## Counts how many of the 22 bosses have been defeated in this save.
static func beaten_count(save: SaveData) -> int:
	var n: int = 0
	for item in entries():
		if is_beaten(str(item.get("id", "")), save):
			n += 1
	return n

## Selects the locale-appropriate field from a lore entry (FR when english == false, EN otherwise).
static func field(entry: Dictionary, key: String, english: bool) -> String:
	match key:
		"nom": return str(entry.get("nom", ""))
		"url": return str(entry.get("source_url", ""))
		"societe": return str(entry.get("societe_en" if english else "societe", ""))
		"tag": return str(entry.get("tag_en" if english else "tag_fr", ""))
		"blague": return str(entry.get("blague_en" if english else "blague_fr", ""))
		"faiblesse": return str(entry.get("faiblesse_en" if english else "faiblesse_fr", ""))
		"fait": return str(entry.get("fait_en" if english else "fait", ""))
		"triche": return str(entry.get("triche_en" if english else "triche", ""))
		"hook": return str(entry.get("hook_en" if english else "hook_fr", ""))
		"source": return str(entry.get("source_en" if english else "source", ""))
		_: return ""

## Normalizes typographic punctuation so ArcadeGfx's 5-row pixel font never renders blank gaps.
## Note: ';' is the record separator in ArcadeGfx.FONT_RAW and therefore has no glyph, so it maps to ','.
static func sanitize_arcade(text: String) -> String:
	var s: String = text
	for pair in [["« ", "\""], [" »", "\""], ["«", "\""], ["»", "\""], ["—", "-"], ["–", "-"], ["→", ">"], ["…", "..."], ["’", "'"], ["$", " USD"], [" ; ", ", "], [";", ","]]:
		s = s.replace(pair[0], pair[1])
	while s.contains("  "):
		s = s.replace("  ", " ")
	return s.strip_edges()

## Returns the selectable list of goofy quotes for a boss (lore hook + EntranceJokes).
static func quote_pool(entry: Dictionary, english: bool) -> Array[String]:
	var pool: Array[String] = []
	var hook: String = sanitize_arcade(field(entry, "hook", english))
	if not hook.is_empty():
		pool.append(hook)
	var id: String = str(entry.get("id", ""))
	for pair in EntranceJokes.ALL.get(id, []):
		var line: String = sanitize_arcade(str(pair[1 if english else 0]))
		if not line.is_empty() and not pool.has(line):
			pool.append(line)
	return pool

## Word-wraps a string to stay strictly within max_w_px measured via ArcadeGfx.raw_text_width.
static func wrap_text(gfx: ArcadeGfx, text: String, max_w_px: float, scale: float = BODY_SCALE) -> Array[String]:
	var clean: String = sanitize_arcade(text)
	if clean.is_empty():
		return []
	var out: Array[String] = []
	var words: PackedStringArray = clean.split(" ", false)
	var cur: String = ""
	for w in words:
		var cand: String = w if cur.is_empty() else (cur + " " + w)
		if gfx.raw_text_width(cand, scale) <= max_w_px + 0.01:
			cur = cand
		else:
			if not cur.is_empty():
				out.append(cur)
			if gfx.raw_text_width(w, scale) <= max_w_px + 0.01:
				cur = w
			else:
				# Hard-split an extra-long token by character so nothing ever overflows the card frame.
				var chunk: String = ""
				for ch in w:
					var next_chunk: String = chunk + ch
					if not chunk.is_empty() and gfx.raw_text_width(next_chunk, scale) > max_w_px + 0.01:
						out.append(chunk)
						chunk = ch
					else:
						chunk = next_chunk
				cur = chunk
	if not cur.is_empty():
		out.append(cur)
	return out

## Computes the complete layout of one boss card (rows, colors, total pixel height) for both rendering and tests.
static func build_card(gfx: ArcadeGfx, entry: Dictionary, idx: int, total: int, unlocked: bool, beaten: bool, english: bool, quote_idx: int = 0) -> Dictionary:
	var id: String = str(entry.get("id", ""))
	if not unlocked:
		var locked_word: String = "LOCKED" if english else "VERROUILLE"
		var locked_hint: String = "BEAT IN OVERDRIVE TO UNLOCK" if english else "BATS CE BOSS EN OVERDRIVE"
		var line: String = "%02d / %02d  -  ???  -  %s (%s)" % [idx + 1, total, locked_word, locked_hint]
		return {
			"id": id,
			"locked": true,
			"beaten": false,
			"accent": LOCKED_BORDER_COL,
			"h": CARD_PAD_Y_PX * 2.0 + LINE_HEIGHT_PX + 2.0,
			"rows": [{"k": "locked", "t": line, "c": LOCKED_TEXT_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX}],
		}

	var ai: Dictionary = CheatRegistry.ai_info(id)
	var accent: String = str(ai.get("col", "#35e0ff"))
	var rows: Array[Dictionary] = []

	# 1. Silly AI-humor punchline (always first so the joke hits immediately).
	var joke_lines: Array[String] = wrap_text(gfx, "> " + field(entry, "blague", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(joke_lines.size()):
		rows.append({"k": "blague", "t": joke_lines[j], "c": JOKE_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == joke_lines.size() - 1 else 0.0)})

	# 2. Silly weakness line.
	var weak_lbl: String = "WEAKNESS" if english else "POINT FAIBLE"
	rows.append({"k": "badge", "t": weak_lbl, "c": WEAKNESS_COL, "s": BODY_SCALE, "h": 10.0})
	var weak_lines: Array[String] = wrap_text(gfx, field(entry, "faiblesse", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(weak_lines.size()):
		rows.append({"k": "faiblesse", "t": weak_lines[j], "c": WEAKNESS_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == weak_lines.size() - 1 else 0.0)})

	# 3. Interactive boss quote (clicking the card cycles between the lore hook and EntranceJokes).
	var quotes: Array[String] = quote_pool(entry, english)
	var quote_txt: String = quotes[posmod(quote_idx, quotes.size())] if not quotes.is_empty() else ""
	var quote_lbl: String = "QUOTE: \"" if english else "CITATION : \""
	var quote_lines: Array[String] = wrap_text(gfx, quote_lbl + quote_txt + "\"", CARD_INNER_W_PX, BODY_SCALE)
	for j in range(quote_lines.size()):
		rows.append({"k": "quote", "t": quote_lines[j], "c": QUOTE_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == quote_lines.size() - 1 else 0.0)})

	# 4. Real-world AI fact + how it connects to the Pong cheat.
	var fact_lbl: String = "REAL FACT" if english else "VRAI FAIT"
	rows.append({"k": "badge", "t": fact_lbl, "c": FACT_COL, "s": BODY_SCALE, "h": 10.0})
	var fact_lines: Array[String] = wrap_text(gfx, field(entry, "fait", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(fact_lines.size()):
		rows.append({"k": "fait", "t": fact_lines[j], "c": FACT_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == fact_lines.size() - 1 else 0.0)})

	var cheat_lbl: String = "THE CHEAT" if english else "SA TRICHE"
	rows.append({"k": "badge", "t": cheat_lbl, "c": CHEAT_COL, "s": BODY_SCALE, "h": 10.0})
	var cheat_lines: Array[String] = wrap_text(gfx, field(entry, "triche", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(cheat_lines.size()):
		rows.append({"k": "triche", "t": cheat_lines[j], "c": CHEAT_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == cheat_lines.size() - 1 else 0.0)})

	# 5. Compact source line (plain label only, never raw URL or shell_open).
	var src_lines: Array[String] = wrap_text(gfx, "SOURCE : " + field(entry, "source", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(src_lines.size()):
		rows.append({"k": "source", "t": src_lines[j], "c": SOURCE_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX})

	var total_h: float = CARD_PAD_Y_PX * 2.0 + HEADER_HEIGHT_PX + 2.0
	for r in rows:
		total_h += float(r["h"])

	return {
		"id": id,
		"locked": false,
		"beaten": beaten,
		"accent": accent,
		"head": "%02d  %s" % [idx + 1, sanitize_arcade(field(entry, "nom", english))],
		"sub": sanitize_arcade(field(entry, "societe", english)),
		"tag": sanitize_arcade(field(entry, "tag", english)),
		"h": total_h,
		"rows": rows,
	}

# Fixed pitch keeps the selected boss in place when a longer quote replaces a short one.
static func draw(shop: RefCounted, gfx: ArcadeGfx, save: SaveData) -> float:
	var english := gfx.locale != null and gfx.locale.english
	var list := entries()
	var active := roundi(shop.visible_y / CARD_STEP)
	for i in list.size():
		var entry := list[i]
		var id: String = entry.id
		var unlocked := is_unlocked(id, save, UNLOCK_MODE)
		var beaten := is_beaten(id, save)
		var rail := Rect2(12, CARD_TOP + i * 9, 88, 8)
		UI.row(gfx, rail, UI.VIOLET, i == active)
		gfx.draw_text("%02d" % (i + 1), 18, rail.position.y + 2, UI.MINT if beaten else UI.MUTED)
		gfx.draw_raw_text(sanitize_arcade(entry.nom) if unlocked else "???", 31, rail.position.y + 2, "#ffffff" if active == i else UI.TEXT)
		shop._add_zone(12, rail.position.y, 88, 8, "lore_jump", i * CARD_STEP)
		var y: float = CARD_TOP + i * CARD_STEP - shop.visible_y
		if y + CARD_HEIGHT <= UI.CONTENT or y >= UI.FOOT:
			continue
		var card := build_card(gfx, entry, i, list.size(), unlocked, beaten, english, shop.lore_quotes.get(id, 0))
		var box := Rect2(CARD_X_PX, y, CARD_W_PX, CARD_HEIGHT)
		UI.panel(gfx, box, card.accent)
		if card.locked:
			gfx.mid(card.rows[0].t, box.get_center().x, y + 96, LOCKED_TEXT_COL)
			continue
		_draw_dossier(gfx, card, y)
		var visible := box.intersection(Rect2(12, UI.CONTENT, 376, UI.FOOT - UI.CONTENT))
		shop._add_zone(CARD_X_PX, visible.position.y, CARD_W_PX, visible.size.y, "lore_quote", id)
	return maxf(0, (list.size() - 1) * CARD_STEP)

static func _draw_dossier(gfx: ArcadeGfx, card: Dictionary, y: float) -> void:
	var x := CARD_X_PX + CARD_PAD_X_PX
	var top := y + CARD_PAD_Y_PX
	var hx := x + ICON_SIZE_PX + 6
	gfx.img(card.id, x, top, ICON_SIZE_PX)
	gfx.draw_raw_text(card.head, hx, top + 3, HEADER_NAME_COL, TITLE_SCALE)
	gfx.draw_raw_text(card.sub, hx, top + 17, card.accent)
	var tag_x := x + CARD_INNER_W_PX - gfx.raw_text_width(card.tag)
	gfx.draw_raw_text(card.tag, tag_x, top + 4, JOKE_COL)
	if card.beaten:
		UI.button(gfx, Rect2(334, top + 14, 44, 10), "VAINCU", BEATEN_COL, true)
	var ry := top + HEADER_HEIGHT_PX
	gfx.rect(x, ry - 4, CARD_INNER_W_PX, 1, UI.LINE)
	gfx.right("CLIC   AUTRE CITATION", 378, y + CARD_HEIGHT - 13, UI.MINT)
	for row in card.rows:
		if row.k == "badge":
			var width := gfx.raw_text_width(row.t) + 6
			gfx.rect(x, ry - 1, width, 8, row.c)
			gfx.draw_raw_text(row.t, x + 3, ry + 1, UI.NAVY)
		else:
			if row.k == "quote":
				gfx.rect(x - 4, ry - 2, CARD_INNER_W_PX + 8, LINE_HEIGHT_PX + 2, "#113345")
				gfx.rect(x - 5, ry - 2, 2, LINE_HEIGHT_PX + 2, UI.MINT)
			gfx.draw_raw_text(row.t, x, ry, row.c)
		ry += row.h
