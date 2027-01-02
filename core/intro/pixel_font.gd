extends RefCounted

# Builds a crisp integer-scaled bitmap FontFile directly from the game's 5-row
# ArcadeGfx alphabet (with French diacritics) so 2D Labels and 3D Label3Ds in
# the boot intro share the exact arcade typography of the rest of the game.
static func make(glyphs: Dictionary) -> Font:
	var source: Dictionary = glyphs if not glyphs.is_empty() else _fallback_glyphs()
	var font := FontFile.new()
	font.fixed_size = 8
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.set_cache_ascent(0, 8, 7)
	font.set_cache_descent(0, 8, 1)

	var atlas := Image.create(512, 8, false, Image.FORMAT_RGBA8)
	var cursor_x: int = 0
	var accented_bases := {
		"É": "E", "È": "E", "Ê": "E",
		"Î": "I", "À": "A", "Ô": "O", "Ç": "C",
	}
	var extra_punct := {
		"·": PackedStringArray(["..", "..", "#.", "..", ".."]),
	}

	var chars: Array = [" "]
	for k in source.keys():
		chars.append(k)
	for k in extra_punct.keys():
		if not source.has(k):
			chars.append(k)
	for k in accented_bases.keys():
		chars.append(k)

	for ch in chars:
		var rows: PackedStringArray
		if ch == " ":
			rows = PackedStringArray([".."])
		elif extra_punct.has(ch):
			rows = extra_punct[ch]
		else:
			rows = source.get(accented_bases.get(ch, ch), PackedStringArray([".."]))
		var width: int = rows[0].length()
		# Shift base glyph down by 2 rows (y + 2) so French diacritics fit cleanly on rows 0..1.
		var y_offset: int = 2
		for row_idx in rows.size():
			for col_idx in rows[row_idx].length():
				if rows[row_idx][col_idx] == "#":
					atlas.set_pixel(cursor_x + col_idx, mini(7, row_idx + y_offset), Color.WHITE)
		_draw_diacritic(atlas, ch, cursor_x, width)

		var codes: Array[int] = [ch.unicode_at(0)]
		var lower_code: int = ch.to_lower().unicode_at(0)
		if lower_code != codes[0]:
			codes.append(lower_code)
		for code in codes:
			font.set_glyph_advance(0, 8, code, Vector2(width + 1, 0))
			font.set_glyph_offset(0, Vector2i(8, 0), code, Vector2(0, -7))
			font.set_glyph_size(0, Vector2i(8, 0), code, Vector2(width, 8))
			font.set_glyph_uv_rect(0, Vector2i(8, 0), code, Rect2(cursor_x, 0, width, 8))
			font.set_glyph_texture_idx(0, Vector2i(8, 0), code, 0)
		cursor_x += width + 1

	font.set_texture_image(0, Vector2i(8, 0), 0, atlas)
	return font

static func _draw_diacritic(atlas: Image, ch: String, x: int, width: int) -> void:
	match ch:
		"É":
			atlas.set_pixel(x + mini(2, width - 1), 0, Color.WHITE)
			atlas.set_pixel(x + mini(1, width - 1), 1, Color.WHITE)
		"È", "À":
			atlas.set_pixel(x, 0, Color.WHITE)
			atlas.set_pixel(x + mini(1, width - 1), 1, Color.WHITE)
		"Ê", "Ô":
			atlas.set_pixel(x + mini(1, width - 1), 0, Color.WHITE)
			atlas.set_pixel(x, 1, Color.WHITE)
			atlas.set_pixel(x + mini(2, width - 1), 1, Color.WHITE)
		"Î":
			atlas.set_pixel(x, 0, Color.WHITE)
		"Ç":
			atlas.set_pixel(x + mini(1, width - 1), 7, Color.WHITE)

static func _fallback_glyphs() -> Dictionary:
	var map: Dictionary = {}
	for entry in ArcadeGfx.FONT_RAW.split(";"):
		if entry.length() > 1:
			map[entry[0]] = entry.substr(1).split("|")
	return map
