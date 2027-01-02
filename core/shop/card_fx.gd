extends RefCounted

# Modular visual filters and bounded texture cache for collectible trading cards.
# Why: centralizes all 4 rarity visual treatments (C / R / UR / UP) so Album grid,
# Booster Reveal, and Full-Screen Zoom share one single source of truth.

## Maximum card textures kept hot in memory while scrolling the 732-card album.
## Evicts oldest entries so scrolling the full catalog never spikes VRAM.
const CARD_TEX_CACHE_MAX: int = 72

## Single-variable filter opacity & animation tunables per rarity tier.
## C (commune): intentionally zero overlay (clean, normal look per owner request).
const RARE_SHEEN_ALPHA: float = 0.14
const RARE_SHEEN_PERIOD_SEC: float = 4.2
const ULTRA_FOIL_ALPHA: float = 0.22
const ULTRA_FOIL_PERIOD_SEC: float = 3.2
const ULTRA_SPARKLE_COUNT: int = 5
const PRISM_HOLO_ALPHA: float = 0.24
const PRISM_SCAN_ALPHA: float = 0.055
const PRISM_CYCLE_SPEED: float = 0.55
const PRISM_SPARKLE_COUNT: int = 9
const PRISM_PERIMETER_STEPS: int = 20

const PRISM_PALETTE: Array[String] = [
	"#ff4fd8", "#35e0ff", "#ffe45c", "#3dffb0", "#b26bff", "#ff4fd8",
]

static var _tex_cache: Dictionary = {}
static var _tex_order: Array[String] = []

## Loads a card texture lazily with an LRU cap so 732 cards stay lightweight in VRAM.
static func get_card_tex(card_id: String) -> Texture2D:
	if card_id.is_empty():
		return null
	if _tex_cache.has(card_id):
		var idx: int = _tex_order.find(card_id)
		if idx >= 0 and idx != _tex_order.size() - 1:
			_tex_order.remove_at(idx)
			_tex_order.append(card_id)
		return _tex_cache[card_id] as Texture2D
	var path: String = "res://assets/img/cartes/%s.webp" % card_id
	var tex: Texture2D = null
	# Decode raw .webp bytes directly (zero .ctex re-encode bloat, 100% original quality across PC & Android).
	if FileAccess.file_exists(path):
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if not raw.is_empty():
			var img := Image.new()
			if img.load_webp_from_buffer(raw) == OK:
				tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		return null
	_tex_cache[card_id] = tex
	_tex_order.append(card_id)
	while _tex_order.size() > CARD_TEX_CACHE_MAX:
		var old_id: String = _tex_order.pop_front()
		_tex_cache.erase(old_id)
	return tex

## Returns the live accent color for a rarity tier (animated rainbow for prismatic UP).
static func rarity_color(gfx: ArcadeGfx, rarete: String, rang: Dictionary, now: float, phase: float = 0.0) -> String:
	if rarete == "prismatic":
		return gfx.ramp(PRISM_PALETTE, fposmod(now * PRISM_CYCLE_SPEED + phase, 1.0))
	if rang.has(rarete):
		return str(rang[rarete]["c"])
	return "#a9b6e0"

## Draws a clipped diagonal foil sheen ribbon across the given card art rectangle.
static func _draw_sheen_band(g: Canvas2D, x: float, y: float, w: float, h: float, progress: float, band_w: float, col: String, alpha: float) -> void:
	var span: float = w + h + band_w * 2.0
	var cx: float = x - h - band_w + progress * span
	g.global_alpha = alpha
	g.set_fill(col)
	g.begin_path()
	g.move_to(cx, y + h)
	g.line_to(cx + band_w, y + h)
	g.line_to(cx + band_w + h * 0.65, y)
	g.line_to(cx + h * 0.65, y)
	g.fill()

## Draws a crisp pixel 4-point star sparkle at (cx, cy).
static func _draw_sparkle(gfx: ArcadeGfx, cx: float, cy: float, arm: float, col: String) -> void:
	gfx.rect(cx - arm, cy - 0.5, arm * 2.0 + 1.0, 1.0, col)
	gfx.rect(cx - 0.5, cy - arm, 1.0, arm * 2.0 + 1.0, col)
	gfx.rect(cx - 0.5, cy - 0.5, 1.0, 1.0, "#ffffff")

## Draws the outer frame + rarity halo around a card slot (grid, reveal, or zoom).
static func draw_card_frame(gfx: ArcadeGfx, box: Rect2, rarete: String, rang: Dictionary, now: float, owned: bool = true, phase: float = 0.0, big: bool = false) -> String:
	var g: Canvas2D = gfx.g
	if not owned:
		gfx.frame(box, "#222b52", "#0b1028")
		return "#222b52"
	var col: String = rarity_color(gfx, rarete, rang, now, phase)
	if rarete == "commune":
		# C (Commune): deliberately clean, normal, zero flashy effects.
		gfx.frame(box, "#7d8bb2", "#0b1028")
		return "#7d8bb2"
	if rarete == "rare":
		gfx.frame(box, col, "#0b112c")
		# Subtle corner accents keep R crisp and clearly distinct from C.
		var csz: float = 3.0 if big else 2.0
		gfx.rect(box.position.x + 1.0, box.position.y + 1.0, csz, 1.0, "#c8f7ff")
		gfx.rect(box.end.x - 1.0 - csz, box.position.y + 1.0, csz, 1.0, "#c8f7ff")
		return col
	if rarete == "ultra":
		gfx.light(func() -> void:
			g.global_alpha = 0.16 if big else 0.10
			var pad: float = 3.0 if big else 1.5
			gfx.rect(box.position.x - pad, box.position.y - pad, box.size.x + pad * 2.0, box.size.y + pad * 2.0, "#ffd23f")
		)
		g.global_alpha = 1.0
		gfx.frame(box, col, "#141026", 2.0 if big else 1.0)
		if big:
			gfx.frame(box.grow(-2.0), "#ff9d2e", "#0d0c20", 1.0)
		return col
	# UP (Ultra Prismatique): animated rainbow border + outer prismatic aura + perimeter light trail.
	var col2: String = gfx.ramp(PRISM_PALETTE, fposmod(now * PRISM_CYCLE_SPEED + phase + 0.35, 1.0))
	gfx.light(func() -> void:
		g.global_alpha = 0.24 if big else 0.14
		var pad: float = 4.0 if big else 2.0
		gfx.rect(box.position.x - pad, box.position.y - pad, box.size.x + pad * 2.0, box.size.y + pad * 2.0, col)
		g.global_alpha = 0.16 if big else 0.09
		gfx.rect(box.position.x - pad * 0.5, box.position.y - pad * 0.5, box.size.x + pad, box.size.y + pad, col2)
	)
	g.global_alpha = 1.0
	gfx.frame(box, col, "#100c28", 2.0 if big else 1.0)
	if big:
		gfx.frame(box.grow(-2.0), col2, "#0b0920", 1.0)
	# Running prismatic perimeter spark on reveal & zoom (and subtle dot on grid).
	var steps: int = PRISM_PERIMETER_STEPS if big else 8
	var w: float = box.size.x
	var h: float = box.size.y
	var peri: float = 2.0 * (w + h)
	var head: float = fposmod((now * (85.0 if big else 44.0) + phase * 97.0), peri)
	gfx.light(func() -> void:
		for i in range(steps):
			var d: float = fposmod(head - float(i) * 2.2, peri)
			var px: float = box.position.x + (d if d < w else (w if d < w + h else (2.0 * w + h - d if d < 2.0 * w + h else 0.0)))
			var py: float = box.position.y + (0.0 if d < w else (d - w if d < w + h else (h if d < 2.0 * w + h else peri - d)))
			var k: float = 1.0 - float(i) / float(steps)
			g.global_alpha = k * k * (0.95 if big else 0.7)
			var sc: String = "#ffffff" if i < 2 else gfx.ramp(PRISM_PALETTE, fposmod(now * 0.9 + float(i) * 0.08 + phase, 1.0))
			gfx.rect(px - 1.0, py - 1.0, 2.0, 2.0, sc)
	)
	g.global_alpha = 1.0
	return col

## Draws the card artwork plus its live rarity filter cleanly clipped inside (x, y, w, h).
static func draw_card_art(gfx: ArcadeGfx, card_id: String, rarete: String, x: float, y: float, w: float, h: float, now: float, phase: float = 0.0, big: bool = false) -> void:
	var g: Canvas2D = gfx.g
	var tex: Texture2D = get_card_tex(card_id)
	if tex != null:
		g.image_smoothing = true
		g.draw_image(tex, x, y, w, h)
		g.image_smoothing = false
	if rarete == "commune":
		# C (Commune): pure, untouched normal card art.
		return

	g.save()
	g.begin_path()
	g.rect_path(x, y, w, h)
	g.clip()

	if rarete == "rare":
		# R (Rare): soft diagonal silver-cyan sheen + delicate cool rim tint.
		var u: float = fposmod(now / RARE_SHEEN_PERIOD_SEC + phase, 1.0)
		if u < 0.55:
			_draw_sheen_band(g, x, y, w, h, u / 0.55, w * 0.24, "#b8f4ff", RARE_SHEEN_ALPHA)
		g.global_alpha = 0.18
		gfx.rect(x, y, w, 1.0, "#7ceeff")
		gfx.rect(x, y + h - 1.0, w, 1.0, "#35e0ff")

	elif rarete == "ultra":
		# UR (Ultra Rare): warm golden foil sweep + subtle corner gold sheen + twinkling stars.
		var u: float = fposmod(now / ULTRA_FOIL_PERIOD_SEC + phase, 1.0)
		if u < 0.65:
			var p: float = u / 0.65
			_draw_sheen_band(g, x, y, w, h, p, w * 0.28, "#ffd23f", ULTRA_FOIL_ALPHA)
			_draw_sheen_band(g, x, y, w, h, clampf(p + 0.06, 0.0, 1.0), w * 0.10, "#fff8cc", ULTRA_FOIL_ALPHA * 1.15)
		g.global_alpha = 0.22
		gfx.rect(x, y, w, 1.0, "#fff2a6")
		gfx.rect(x, y + h - 1.0, w, 1.0, "#ffae2b")
		var sp_n: int = ULTRA_SPARKLE_COUNT if big else 3
		for i in range(sp_n):
			var t_sp: float = fposmod(now * 1.3 + phase * 3.7 + float(i) * 0.37, 1.0)
			var pulse: float = sin(t_sp * PI)
			if pulse > 0.15:
				var sx: float = x + 6.0 + fposmod(float(i * 37 + 13) + phase * 53.0, maxf(8.0, w - 12.0))
				var sy: float = y + 6.0 + fposmod(float(i * 59 + 19) + phase * 71.0, maxf(8.0, h - 12.0))
				g.global_alpha = pulse * 0.9
				_draw_sparkle(gfx, sx, sy, (2.5 if big else 1.5) * pulse, "#ffe875")

	elif rarete == "prismatic":
		# UP (Ultra Prismatique): multi-ribbon diagonal rainbow holo + micro iridescent scan + prism sparkles.
		var base_p: float = fposmod(now * 0.42 + phase, 1.0)
		var bands: Array = [
			[0.00, 0.26, 0.00, 1.00],
			[0.10, 0.20, 0.28, 0.90],
			[0.20, 0.18, 0.56, 0.85],
			[0.06, 0.07, 0.15, 1.25], # crisp specular white/rainbow core
		]
		for b in bands:
			var prog: float = fposmod(base_p + float(b[0]), 1.0)
			var col_b: String = "#ffffff" if float(b[3]) > 1.1 else gfx.ramp(PRISM_PALETTE, fposmod(now * PRISM_CYCLE_SPEED + float(b[2]) + phase, 1.0))
			_draw_sheen_band(g, x, y, w, h, prog, w * float(b[1]), col_b, PRISM_HOLO_ALPHA * float(b[3]))

		# Delicate horizontal prismatic foil micro-lines (reads like real holo cardstock without washing out the art).
		var step_y: float = 4.0 if big else 5.0
		var sy_line: float = y + fposmod(now * 14.0, step_y)
		while sy_line < y + h:
			var col_l: String = gfx.ramp(PRISM_PALETTE, fposmod((sy_line - y) / maxf(1.0, h) + now * 0.45 + phase, 1.0))
			g.global_alpha = PRISM_SCAN_ALPHA
			gfx.rect(x, sy_line, w, 1.0, col_l)
			sy_line += step_y

		# Pulsing holographic sparkles.
		var sp_n: int = PRISM_SPARKLE_COUNT if big else 4
		for i in range(sp_n):
			var t_sp: float = fposmod(now * 1.7 + phase * 5.3 + float(i) * 0.29, 1.0)
			var pulse: float = sin(t_sp * PI)
			if pulse > 0.12:
				var sx: float = x + 5.0 + fposmod(float(i * 41 + 11) + phase * 67.0, maxf(8.0, w - 10.0))
				var sy: float = y + 5.0 + fposmod(float(i * 67 + 17) + phase * 83.0, maxf(8.0, h - 10.0))
				var sp_col: String = gfx.ramp(PRISM_PALETTE, fposmod(now * 0.8 + float(i) * 0.17, 1.0))
				g.global_alpha = pulse * 0.95
				_draw_sparkle(gfx, sx, sy, (3.0 if big else 1.8) * pulse, sp_col)

	g.restore()
	g.global_alpha = 1.0
