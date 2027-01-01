extends RefCounted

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
const CARD_X_PX: float = ArcadeGfx.LEFT
const CARD_W_PX: float = ArcadeGfx.RIGHT - ArcadeGfx.LEFT # 376.0 px
const CARD_PAD_X_PX: float = 6.0
const CARD_PAD_Y_PX: float = 5.0
const CARD_GAP_PX: float = 6.0
const CARD_INNER_W_PX: float = CARD_W_PX - CARD_PAD_X_PX * 2.0 # 364.0 px
const ICON_SIZE_PX: float = 18.0
const HEADER_HEIGHT_PX: float = 21.0
const BANNER_HEIGHT_PX: float = 22.0

## Typography scales and vertical line pitches (pixel font is 5 px tall at scale 1.0).
const TITLE_SCALE: float = 1.2
const BODY_SCALE: float = 1.0
const LINE_HEIGHT_PX: float = 7.0
const SECTION_GAP_PX: float = 2.0

## Viewport clip limits between ShopOverlay's top nav bar (y=29) and bottom footer (y=242).
const CLIP_TOP_Y_PX: float = 29.0
const CLIP_BOTTOM_Y_PX: float = 242.0
const SCROLL_BOTTOM_PAD_PX: float = 240.0

## High-contrast arcade palette (>= 4.5:1 contrast against CARD_BG #0b1028).
const CARD_BG_COL: String = "#0b1028"
const LOCKED_BG_COL: String = "#090d1f"
const LOCKED_BORDER_COL: String = "#25305c"
const LOCKED_TEXT_COL: String = "#8b97c9"
const HEADER_NAME_COL: String = "#ffffff"
const JOKE_COL: String = "#ffe45c"
const WEAKNESS_COL: String = "#ff6fbb"
const FACT_COL: String = "#d6f8ff"
const CHEAT_COL: String = "#9de6ff"
const QUOTE_COL: String = "#3dffb0"
const SOURCE_COL: String = "#8b9ad0"
const BEATEN_COL: String = "#3dffb0"
const TAG_BG_COL: String = "#171f46"
const BANNER_BG_COL: String = "#11183c"
const BANNER_BORDER_COL: String = "#ffe45c"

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
	var weak_lbl: String = "WEAKNESS: " if english else "POINT FAIBLE : "
	var weak_lines: Array[String] = wrap_text(gfx, weak_lbl + field(entry, "faiblesse", english), CARD_INNER_W_PX, BODY_SCALE)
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
	var fact_lbl: String = "REAL FACT: " if english else "VRAI FAIT : "
	var fact_lines: Array[String] = wrap_text(gfx, fact_lbl + field(entry, "fait", english), CARD_INNER_W_PX, BODY_SCALE)
	for j in range(fact_lines.size()):
		rows.append({"k": "fait", "t": fact_lines[j], "c": FACT_COL, "s": BODY_SCALE, "h": LINE_HEIGHT_PX + (SECTION_GAP_PX if j == fact_lines.size() - 1 else 0.0)})

	var cheat_lbl: String = "THE CHEAT: " if english else "SA TRICHE : "
	var cheat_lines: Array[String] = wrap_text(gfx, cheat_lbl + field(entry, "triche", english), CARD_INNER_W_PX, BODY_SCALE)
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

## Draws the scrollable AI Lore page and returns the computed scroll_max in pixels.
static func draw(shop: RefCounted, gfx: ArcadeGfx, save: SaveData) -> float:
	var english: bool = gfx.locale != null and gfx.locale.english
	var list: Array[Dictionary] = entries()
	var y: float = ArcadeGfx.PAGE - shop.scroll_y

	# Humorous intro banner at the top of the scroll list.
	if y + BANNER_HEIGHT_PX >= CLIP_TOP_Y_PX and y <= CLIP_BOTTOM_Y_PX:
		var brect := Rect2(CARD_X_PX, y, CARD_W_PX, BANNER_HEIGHT_PX)
		gfx.frame(brect, BANNER_BORDER_COL, BANNER_BG_COL)
		var b_title: String = "TOP SECRET FILES (NOT REALLY) - 22 CHEATING AIS" if english else "DOSSIERS ULTRA-SECRETS (PAS VRAIMENT) - 22 IA TRICHEUSES"
		var b_sub: String = "ALL TRUE... EXCEPT THE DUMB PARTS. CLICK A BOSS FOR A NEW QUOTE!" if english else "TOUT EST VRAI... SAUF LE BETE. CLIQUE UN BOSS POUR UNE AUTRE VANNE !"
		gfx.draw_raw_text(b_title, 200.0 - gfx.raw_text_width(b_title, BODY_SCALE) * 0.5, y + 4.0, BANNER_BORDER_COL, BODY_SCALE)
		gfx.draw_raw_text(b_sub, 200.0 - gfx.raw_text_width(b_sub, BODY_SCALE) * 0.5, y + 13.0, FACT_COL, BODY_SCALE)
	y += BANNER_HEIGHT_PX + CARD_GAP_PX

	for i in range(list.size()):
		var entry: Dictionary = list[i]
		var id: String = str(entry.get("id", ""))
		var unlocked: bool = is_unlocked(id, save, UNLOCK_MODE)
		var beaten: bool = is_beaten(id, save)
		var q_idx: int = int(shop.lore_quotes.get(id, 0))
		var card: Dictionary = build_card(gfx, entry, i, list.size(), unlocked, beaten, english, q_idx)
		var card_h: float = float(card["h"])

		if y + card_h >= CLIP_TOP_Y_PX and y <= CLIP_BOTTOM_Y_PX:
			if bool(card["locked"]):
				gfx.frame(Rect2(CARD_X_PX, y, CARD_W_PX, card_h), LOCKED_BORDER_COL, LOCKED_BG_COL)
				var lrow: Dictionary = card["rows"][0]
				gfx.draw_raw_text(str(lrow["t"]), CARD_X_PX + CARD_PAD_X_PX, y + CARD_PAD_Y_PX + 1.0, str(lrow["c"]), float(lrow["s"]))
			else:
				var accent: String = str(card["accent"])
				gfx.frame(Rect2(CARD_X_PX, y, CARD_W_PX, card_h), accent, CARD_BG_COL)
				# Top signature stripe makes each AI boss immediately recognizable while scrolling.
				gfx.rect(CARD_X_PX + 1.0, y + 1.0, CARD_W_PX - 2.0, 2.0, accent)

				# Boss portrait in a crisp mini-frame on the top left.
				var ix: float = CARD_X_PX + CARD_PAD_X_PX
				var iy: float = y + CARD_PAD_Y_PX + 1.0
				gfx.frame(Rect2(ix - 1.0, iy - 1.0, ICON_SIZE_PX + 2.0, ICON_SIZE_PX + 2.0), accent, "#060918")
				gfx.img(id, ix, iy, ICON_SIZE_PX)

				# Boss index + name + company next to the portrait.
				var hx: float = ix + ICON_SIZE_PX + 6.0
				gfx.draw_raw_text(str(card["head"]), hx, iy + 1.0, HEADER_NAME_COL, TITLE_SCALE)
				gfx.draw_raw_text(str(card["sub"]), hx, iy + 11.0, accent, BODY_SCALE)

				# Right-aligned goofy tag pill + optional BEATEN badge.
				var tag_txt: String = str(card["tag"])
				var tag_w: float = gfx.raw_text_width(tag_txt, BODY_SCALE) + 6.0
				var tag_x: float = CARD_X_PX + CARD_W_PX - CARD_PAD_X_PX - tag_w
				gfx.frame(Rect2(tag_x, iy, tag_w, 9.0), accent, TAG_BG_COL)
				gfx.draw_raw_text(tag_txt, tag_x + 3.0, iy + 2.0, JOKE_COL, BODY_SCALE)
				if beaten:
					var b_lbl: String = "BEATEN" if english else "VAINCU"
					gfx.draw_raw_text(b_lbl, CARD_X_PX + CARD_W_PX - CARD_PAD_X_PX - gfx.raw_text_width(b_lbl, BODY_SCALE), iy + 11.0, BEATEN_COL, BODY_SCALE)

				# Subtle divider separating header and dossier body.
				var ry: float = y + CARD_PAD_Y_PX + HEADER_HEIGHT_PX
				gfx.rect(CARD_X_PX + CARD_PAD_X_PX, ry - 1.0, CARD_INNER_W_PX, 1.0, "#1c2654")
				ry += 2.0
				for row in card["rows"]:
					gfx.draw_raw_text(str(row["t"]), CARD_X_PX + CARD_PAD_X_PX, ry, str(row["c"]), float(row["s"]))
					ry += float(row["h"])

				# Clip the clickable card zone strictly to the visible viewport so header/footer clicks never leak through.
				var vis_top: float = maxf(y, CLIP_TOP_Y_PX)
				var vis_bot: float = minf(y + card_h, CLIP_BOTTOM_Y_PX)
				if vis_bot > vis_top:
					shop._add_zone(CARD_X_PX, vis_top, CARD_W_PX, vis_bot - vis_top, "lore_quote", id)

		y += card_h + CARD_GAP_PX

	return maxf(0.0, y + shop.scroll_y - SCROLL_BOTTOM_PAD_PX)
