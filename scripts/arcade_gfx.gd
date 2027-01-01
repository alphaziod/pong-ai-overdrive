class_name ArcadeGfx
extends RefCounted

# Direct port of drawing helpers, palette, 5-row pixel font, cached static layers,
# and visual juice from reference-2/maquette-arcade/arcade.js, overdrive.js, modeles.js.

# arcade.js:3-31
const W: float = 400.0
const H: float = 256.0
const SIDE: float = 28.0
const WW: float = 456.0
const K: float = 3.0

const P: Dictionary = {
	"bg": "#080a18", "ink": "#0d1230", "panel": "#0d1230", "line": "#26305f",
	"text": "#eafcff", "muted": "#7f8fc0", "acc": "#35e0ff", "warm": "#d6f8ff",
	"deep": "#7b4dff", "dark": "#0b0820", "ok": "#3dffb0", "red": "#ff3fa4", "sun": "#ffe45c",
}
const N: Dictionary = {
	"cy": "#35e0ff", "ar": "#1793d1", "mg": "#ff3fa4", "vi": "#7b4dff",
	"nv": "#080a18", "ink": "#0d1230", "ice": "#d6f8ff", "tube": "#070a1c", "beak": "#ffa53d",
}
const RAINBOW: Array[String] = ["#35e0ff", "#7b4dff", "#ff3fa4"]

# Token cost to permanently unlock each special paid boss (Mapperatorinator, Suno) in the Shop.
const PAID_BOSS_COST: int = 30000

# arcade.js:8-30
const AIS: Array[Dictionary] = [
	{"id": "claude", "name": "CLAUDE", "col": "#d97757"},
	{"id": "openai", "name": "CHATGPT", "col": "#e8e8e8"},
	{"id": "gemini", "name": "GEMINI", "col": "#6f9bff"},
	{"id": "kimi", "name": "KIMI", "col": "#3f8cff"},
	{"id": "deepseek", "name": "DEEPSEEK", "col": "#5b78ff"},
	{"id": "minimax", "name": "MINIMAX", "col": "#ff4f7b"},
	{"id": "grok", "name": "GROK", "col": "#aeb9c9"},
	{"id": "mistral", "name": "MISTRAL", "col": "#ff8205"},
	{"id": "qwen", "name": "QWEN", "col": "#7f7bff"},
	{"id": "llama", "name": "LLAMA", "col": "#4a9bff"},
	{"id": "glm", "name": "GLM", "col": "#9db8ff"},
	{"id": "internlm", "name": "INTERNLM", "col": "#b9bfd6"},
	{"id": "yi", "name": "YI", "col": "#e9f4ec"},
	{"id": "gemma", "name": "GEMMA", "col": "#6fb1ff"},
	{"id": "longcat", "name": "LONGCAT", "col": "#29e154"},
	{"id": "ernie", "name": "ERNIE", "col": "#5fe0ff"},
	{"id": "doubao", "name": "DOUBAO", "col": "#36e2c0"},
	{"id": "hunyuan", "name": "HUNYUAN", "col": "#ffd34d"},
	{"id": "nova", "name": "NOVA", "col": "#e0489a"},
	{"id": "rwkv", "name": "RWKV", "col": "#8f7bff"},
	{"id": "mapper", "name": "MAPPERATORINATOR", "col": "#ff66ab", "paid": PAID_BOSS_COST},
]

# arcade.js:287-293
const LEVELS: Array[Dictionary] = [
	{"n": "GRATUIT", "c": "#35e0ff", "bot": 250.0, "spite": 0.13, "miss": 88.0, "pay": 0.9},
	{"n": "PLUS", "c": "#ffe45c", "bot": 280.0, "spite": 0.2, "miss": 62.0, "pay": 1.0},
	{"n": "PRO", "c": "#ff7a3d", "bot": 315.0, "spite": 0.26, "miss": 36.0, "pay": 1.15},
	{"n": "MAX", "c": "#ff3fa4", "bot": 355.0, "spite": 0.33, "miss": 14.0, "pay": 1.3},
	{"n": "MAX X20", "c": "#ff2f4f", "bot": 382.0, "cap": 415.0, "spite": 0.38, "miss": -5.0, "calm": 190.0, "step": 26.0, "pay": 1.4},
]

# arcade.js:301
const BONUS: Dictionary = {
	"fork": {"n": "FORK()", "c": "#35e0ff", "s": "X2"},
	"sudo": {"n": "SUDO", "c": "#3dffb0", "s": "XL"},
	"over": {"n": "OVERCLOCK", "c": "#ff7a3d", "s": ">>"},
	"lag": {"n": "ERREUR 429", "c": "#ff3fa4", "s": "429"},
}

# arcade.js:46 - exact 5-row pixel font
const FONT_RAW: String = "A.#.|#.#|###|#.#|#.#;B##.|#.#|##.|#.#|##.;C.##|#..|#..|#..|.##;D##.|#.#|#.#|#.#|##.;E###|#..|##.|#..|###;F###|#..|##.|#..|#..;G.##|#..|#.#|#.#|.##;H#.#|#.#|###|#.#|#.#;I#|#|#|#|#;J..#|..#|..#|#.#|.#.;K#.#|#.#|##.|#.#|#.#;L#..|#..|#..|#..|###;M#...#|##.##|#.#.#|#...#|#...#;N#..#|##.#|#.##|#..#|#..#;O.#.|#.#|#.#|#.#|.#.;P##.|#.#|##.|#..|#..;Q.##.|#..#|#..#|#.#.|.#.#;R##.|#.#|##.|#.#|#.#;S.##|#..|.#.|..#|##.;T###|.#.|.#.|.#.|.#.;U#.#|#.#|#.#|#.#|###;V#.#|#.#|#.#|#.#|.#.;W#...#|#...#|#.#.#|##.##|#...#;X#.#|#.#|.#.|#.#|#.#;Y#.#|#.#|.#.|.#.|.#.;Z###|..#|.#.|#..|###;0###|#.#|#.#|#.#|###;1.#|##|.#|.#|.#;2##.|..#|.#.|#..|###;3##.|..#|.#.|..#|##.;4#.#|#.#|###|..#|..#;5###|#..|##.|..#|##.;6.##|#..|###|#.#|###;7###|..#|.#.|.#.|.#.;8###|#.#|###|#.#|###;9###|#.#|###|..#|##.;##.#|###|#.#|###|#.#;!#|#|#|.|#;?##.|..#|.#.|...|.#.;..|.|.|.|#;,.|.|.|#|#;:.|#|.|#|.;-...|...|##.|...|...;'#|#|.|.|.;/..#|..#|.#.|#..|#..;>#..|##.|###|##.|#..;+...|.#.|###|.#.|...;%#.#|..#|.#.|#..|#.#;(.#|#.|#.|#.|.#;)#.|.#|.#|.#|#.;=...|###|...|###|...;@.#.|#.#|###|#..|.##;_...|...|...|...|###;\"#.#|#.#|...|...|..."

# pseudos.js:7-28 - all 23 nickname colour styles
const NICK_STYLES: Array[Dictionary] = [
	{"id": "p-gamer", "pseudo": "gamer", "nom": "GAMER RGB", "rarete": "ultra"},
	{"id": "p-or", "pseudo": "or", "nom": "OR MASSIF", "rarete": "ultra"},
	{"id": "p-bug", "pseudo": "bug", "nom": "BUG D'AFFICHAGE", "rarete": "ultra"},
	{"id": "p-matrice", "pseudo": "matrice", "nom": "PLUIE DE CODE", "rarete": "ultra"},
	{"id": "p-plasma", "pseudo": "plasma", "nom": "PLASMA", "rarete": "ultra"},
	{"id": "p-feu", "pseudo": "feu", "nom": "FEU", "rarete": "rare"},
	{"id": "p-ocean", "pseudo": "ocean", "nom": "OCEAN", "rarete": "rare"},
	{"id": "p-soir", "pseudo": "soir", "nom": "COUCHER DE SOLEIL", "rarete": "rare"},
	{"id": "p-bonbon", "pseudo": "bonbon", "nom": "BONBON", "rarete": "rare"},
	{"id": "p-toxique", "pseudo": "toxique", "nom": "TOXIQUE", "rarete": "rare"},
	{"id": "p-vapeur", "pseudo": "vapeur", "nom": "VAPORWAVE", "rarete": "rare"},
	{"id": "p-france", "pseudo": "france", "nom": "BLEU BLANC ROUGE", "rarete": "rare"},
	{"id": "p-neon", "pseudo": "neon", "nom": "NEON FATIGUE", "rarete": "rare"},
	{"id": "p-vert", "pseudo": "vert", "nom": "VERT", "rarete": "commune"},
	{"id": "p-rose", "pseudo": "rose", "nom": "ROSE", "rarete": "commune"},
	{"id": "p-bleu", "pseudo": "bleu", "nom": "BLEU", "rarete": "commune"},
	{"id": "p-violet", "pseudo": "violet", "nom": "VIOLET", "rarete": "commune"},
	{"id": "p-cyan", "pseudo": "cyan", "nom": "CYAN", "rarete": "commune"},
	{"id": "p-jaune", "pseudo": "jaune", "nom": "JAUNE", "rarete": "commune"},
	{"id": "p-rouge", "pseudo": "rouge", "nom": "ROUGE", "rarete": "commune"},
	{"id": "p-orange", "pseudo": "orange", "nom": "ORANGE", "rarete": "commune"},
	{"id": "p-blanc", "pseudo": "blanc", "nom": "BLANC", "rarete": "commune"},
	{"id": "p-citron", "pseudo": "citron", "nom": "CITRON", "rarete": "commune"},
]

var g: Canvas2D
var locale: PongLocale = null
var nick_style: String = "vert"
var font_map: Dictionary = {}
static var _font_tex: ImageTexture
static var _font_at: Dictionary = {} # letter -> place in the picture
static var _plain: Dictionary = {}
var imgs: Dictionary = {}
var layers: Dictionary = {}
var lit_windows: Dictionary = {}
var ramp_cache: Dictionary = {}
var on_wall: bool = false # the lit wall of EclatPipeline is behind this page
var in_pong: bool = false

func _init(canvas: Canvas2D) -> void:
	g = canvas
	font_map["["] = PackedStringArray(["##", "#.", "#.", "#.", "##"])
	font_map["]"] = PackedStringArray(["##", ".#", ".#", ".#", "##"])
	for entry in FONT_RAW.split(";"):
		if entry.length() > 1:
			font_map[entry[0]] = entry.substr(1).split("|")
	if _font_tex == null:
		_paint_font()
	_load_images()

func _paint_font() -> void:
	var wide: int = 0
	var high: int = 0
	for rows in font_map.values():
		wide += rows[0].length() + 2
		high = maxi(high, rows.size())
	var img_font := Image.create_empty(wide, high + 2, false, Image.FORMAT_RGBA8)
	img_font.fill(Color(1.0, 1.0, 1.0, 0.0))
	var x: int = 1
	for ch in font_map:
		var rows: PackedStringArray = font_map[ch]
		for j in range(rows.size()):
			for i in range(rows[j].length()):
				if rows[j][i] == "#":
					img_font.set_pixel(x + i, 1 + j, Color.WHITE)
		_font_at[ch] = Rect2(x, 1, rows[0].length(), rows.size())
		x += rows[0].length() + 2
	_font_tex = ImageTexture.create_from_image(img_font)

func _load_images() -> void:
	var names: Array[String] = ["arch-app", "arch-hype", "arch-panik", "arch-cool"]
	for a in AIS:
		names.append(a["id"])
	for n in names:
		var p: String = "res://assets/img/%s.png" % n
		if ResourceLoader.exists(p):
			imgs[n] = load(p) as Texture2D
	if ResourceLoader.exists("res://assets/img/bg-mapper.jpg"):
		imgs["bg-mapper"] = load("res://assets/img/bg-mapper.jpg") as Texture2D
	var osu_names: Array[String] = [
		"osu-100", "osu-arrow", "osu-ball", "osu-circle", "osu-cursor", "osu-cx",
		"osu-follow", "osu-miss", "osu-over", "osu-point", "osu-ring", "osu-scircle", "osu-sover", "osu-trail", "osu-spin-circle", "osu-spin-clear", "osu-spin-rpm",
	]
	for d in range(10):
		osu_names.append("osu-c%d" % d)
		osu_names.append("osu-n%d" % d)
	for n in osu_names:
		var p: String = "res://assets/img/%s.png" % n
		if ResourceLoader.exists(p):
			imgs[n] = load(p) as Texture2D

func get_img(n: String) -> Texture2D:
	if imgs.has(n):
		return imgs[n] as Texture2D
	var candidates: Array[String] = [
		"res://assets/img/%s.png" % n,
		"res://assets/img/%s.webp" % n,
		"res://assets/img/%s.jpg" % n,
	]
	for p in candidates:
		if ResourceLoader.exists(p):
			var tex: Texture2D = load(p) as Texture2D
			if tex != null:
				imgs[n] = tex
				return tex
	return null

# Icons are pre-scaled once per display size at the K pixel grid (1368x768 reference)
# with a Lanczos downscale and mipmaps, then cached: no real-time rescale per frame.
const ICON_DENSITY: float = 3.0
var icon_cache: Dictionary = {}

func icon_scaled(n: String, z: float) -> Texture2D:
	var tex: Texture2D = get_img(n)
	if tex == null:
		return null
	var src: Image = tex.get_image()
	if src == null:
		return null
	if src.is_compressed():
		src.decompress()
	var side: int = clampi(int(roundf(z * ICON_DENSITY)), 1, maxi(src.get_width(), src.get_height()))
	var key: String = "%s@%d" % [n, side]
	if icon_cache.has(key):
		return icon_cache[key] as Texture2D
	var out: Image = src.duplicate()
	if out.get_width() != side or out.get_height() != side:
		out.resize(side, side, Image.INTERPOLATE_LANCZOS)
	out.generate_mipmaps()
	var scaled: ImageTexture = ImageTexture.create_from_image(out)
	icon_cache[key] = scaled
	return scaled

func tr_str(t: String) -> String:
	return locale.tr_str(t) if locale != null else t

# arcade.js:34
static func px(v: float) -> float:
	return roundf(v * K) / K

# arcade.js:48
static func plain(t: String) -> String:
	if _plain.has(t):
		return _plain[t]
	var out: String = t.to_upper()
	for pair in [["É", "E"], ["È", "E"], ["Ê", "E"], ["Ë", "E"], ["À", "A"], ["Â", "A"], ["Ä", "A"], ["Ù", "U"], ["Û", "U"], ["Ü", "U"], ["Î", "I"], ["Ï", "I"], ["Ô", "O"], ["Ö", "O"], ["Ç", "C"], ["Œ", "OE"]]:
		out = out.replace(pair[0], pair[1])
	if _plain.size() > 3000:
		_plain.clear()
	_plain[t] = out
	return out

# arcade.js:49
func raw_text_width(t: String, s: float = 1.0) -> float:
	var p: String = plain(t)
	var total: float = -s
	for i in range(p.length()):
		var ch: String = p[i]
		var w: int = font_map[ch][0].length() if font_map.has(ch) else 2
		total += float(w + 1) * s
	return total

func text_width(t: String, s: float = 1.0) -> float:
	return raw_text_width(tr_str(t), s)

# arcade.js:50-55
func draw_raw_text(t: String, x: float, y: float, c: Variant, s: float = 1.0, shade: Variant = null) -> void:
	if g.squeeze != 1.0:
		g.save()
		g.unwiden(x, y)
		draw_raw_text(t, x, y, c, s, shade)
		g.restore()
		return
	if shade != null:
		draw_raw_text(t, x + s, y + s, shade, s, null)
	g.set_fill(c)
	var cx: float = px(x)
	var cy: float = px(y)
	var p: String = plain(t)
	var col: Color = g._eff_color(g.fill_style)
	if col.a <= 0.0005:
		return
	var rid: RID = g.letters_begin(_font_tex)
	if rid.is_valid():
		var tex: RID = _font_tex.get_rid()
		for ch in p:
			if _font_at.has(ch):
				var from: Rect2 = _font_at[ch]
				RenderingServer.canvas_item_add_texture_rect_region(rid, Rect2(Vector2(cx, cy), from.size * s), tex, from, col)
				cx += (from.size.x + 1.0) * s
			else:
				cx += 3.0 * s
		g.letters_end(rid)
		return
	for idx in range(p.length()):
		var ch: String = p[idx]
		if font_map.has(ch):
			var rows: PackedStringArray = font_map[ch]
			for j in range(rows.size()):
				var row: String = rows[j]
				for i in range(row.length()):
					if row[i] == "#":
						g.fill_rect(cx + i * s, cy + j * s, s, s)
			cx += float(rows[0].length() + 1) * s
		else:
			cx += 3.0 * s

func draw_text(t: String, x: float, y: float, c: Variant, s: float = 1.0, shade: Variant = null) -> void:
	draw_raw_text(tr_str(t), x, y, c, s, shade)

func mid(t: String, x: float, y: float, c: Variant, s: float = 1.0, shade: Variant = null) -> void:
	draw_text(t, x - text_width(t, s) * 0.5 / g.squeeze, y, c, s, shade)

func right(t: String, x: float, y: float, c: Variant, s: float = 1.0) -> void:
	draw_text(t, x - text_width(t, s) / g.squeeze, y, c, s, null)

# The one grid of every menu (owner, 2026-12-26: "square and clean"): same edges, same gaps, whole pixels.
const LEFT: float = 12.0
const RIGHT: float = 388.0
const GAP: float = 4.0
const PAGE: float = 34.0 # top of the content of a page
const WINDOW := Vector2(64.0, 336.0) # every window in the middle of the screen, 8 px of margin inside

# Column i out of n, or several of them.
static func cell(i: int, n: int, y: float, h: float, wide: int = 1, gap: float = GAP, left: float = LEFT, right: float = RIGHT) -> Rect2:
	var step_x: float = (right - left + gap) / float(n)
	var x: float = roundf(left + float(i) * step_x)
	return Rect2(x, y, roundf(left + float(i + wide) * step_x) - gap - x, h)

func frame(r: Rect2, col: Variant, inside: Variant = "#0b102a", border: float = 1.0) -> void:
	rect(r.position.x, r.position.y, r.size.x, r.size.y, col)
	rect(r.position.x + border, r.position.y + border, r.size.x - border * 2.0, r.size.y - border * 2.0, inside)

func button(r: Rect2, label: String, col: Variant, filled: bool = false, s: float = 1.0, inside: Variant = "#0b102a") -> void:
	if text_width(label, s) > r.size.x - 4.0:
		s = 1.0
	frame(r, col, col if filled else inside)
	mid(label, r.position.x + r.size.x * 0.5, r.position.y + (r.size.y - 5.0 * s) * 0.5, "#080a18" if filled else col, s)

# arcade.js:35
func rect(x: float, y: float, w: float, h: float, c: Variant) -> void:
	g.set_fill(c)
	var rx: float = x
	var rw: float = w
	if rw >= W * 0.5:
		if rx + rw >= W:
			rw += SIDE
		if rx <= 0.0:
			rx -= SIDE
			rw += SIDE
	g.fill_rect(px(rx), px(y), rw, h)

# arcade.js:40
func img(n: String, x: float, y: float, s: float = -1.0) -> void:
	var mini: bool = n.begins_with("mini-")
	var key: String = n.substr(5) if mini else n
	var z: float = s if s > 0.0 else (13.0 if mini else (36.0 if n.begins_with("arch-") else 28.0))
	var tex: Texture2D = icon_scaled(key, z)
	if tex == null:
		return
	g.save()
	g.unwiden(x + z * 0.5, y)
	g.image_smoothing = true
	g.draw_image(tex, px(x), px(y), z, z)
	g.image_smoothing = false
	g.restore()

# arcade.js:42-43
func oval(x: float, y: float, a: float, b: float, r: float, c: Variant) -> void:
	g.set_fill(c)
	g.begin_path()
	g.ellipse(x, y, a, b, r, 0.0, 6.2832)
	g.fill()

# The font has no "<": an arrow, dir -1 to the left, 1 to the right.
func arrow(x: float, y: float, dir: float, size: float, c: Variant) -> void:
	for i in range(int(size)):
		rect(x - dir * float(i), y - float(i), 1.0, float(i) * 2.0 + 1.0, c)

func pill(x: float, y: float, w: float, h: float, c: Variant) -> void:
	g.set_fill(c)
	g.begin_path()
	g.round_rect(x, y, w, h, minf(w, h) * 0.5)
	g.fill()

# arcade.js:60
static func lighter(c: String, k: float) -> String:
	var col := Color.from_string(c, Color.WHITE)
	var r: int = clampi(int(roundf(col.r * 255.0 * k)), 0, 255)
	var gr: int = clampi(int(roundf(col.g * 255.0 * k)), 0, 255)
	var b: int = clampi(int(roundf(col.b * 255.0 * k)), 0, 255)
	return "#%02x%02x%02x" % [r, gr, b]

# arcade.js:61
func disc(x: float, y: float, r: int, c: Variant) -> void:
	g.set_fill(c)
	var cx: float = px(x)
	var cy: float = px(y)
	for j in range(-r, r + 1):
		var w: int = int(floor(sqrt((float(r) + 0.4) * (float(r) + 0.4) - float(j * j))))
		g.fill_rect(cx - w, cy + j, w * 2 + 1, 1.0)

# arcade.js:91
func ramp(stops: Array, t: float) -> String:
	var k: int = clampi(int(roundf(t * 15.0)), 0, 15)
	var id: String = ",".join(PackedStringArray(stops)) + ":" + str(k)
	if ramp_cache.has(id):
		return ramp_cache[id]
	var u: float = float(k) / 15.0 * float(stops.size() - 1)
	var i: int = mini(stops.size() - 2, int(floor(u)))
	var a := Color.from_string(str(stops[i]), Color.WHITE)
	var b := Color.from_string(str(stops[i + 1]), Color.WHITE)
	var f: float = u - float(i)
	var r: int = int(roundf(lerpf(a.r, b.r, f) * 255.0))
	var gr: int = int(roundf(lerpf(a.g, b.g, f) * 255.0))
	var bl: int = int(roundf(lerpf(a.b, b.b, f) * 255.0))
	var out: String = "#%02x%02x%02x" % [clampi(r, 0, 255), clampi(gr, 0, 255), clampi(bl, 0, 255)]
	ramp_cache[id] = out
	return out

# arcade.js:94
func stamp(x: float, y: float, r: float, c: Variant) -> void:
	if in_pong:
		oval(x + 0.5, y + 0.5, r + 0.5, r + 0.5, 0.0, c)
	else:
		disc(x, y, int(roundf(r)), c)

# arcade.js:97
func light(f: Callable) -> void:
	g.save()
	g.composite = "lighter"
	f.call()
	g.restore()

# arcade.js:98
func plate(t: String, x: float, y: float, c: String = "#ff3fa4") -> void:
	var w: float = text_width(t)
	var cx: float = clampf(x - w * 0.5, 8.0, W - w - 8.0)
	var cy: float = maxf(8.0, y)
	rect(cx - 4.0, cy - 3.0, w + 8.0, 11.0, c)
	rect(cx - 3.0, cy - 2.0, w + 6.0, 9.0, N["nv"])
	draw_text(t, cx, cy, N["ice"])

# arcade.js:84
func banner(a: String, b: String, c: String = "#35e0ff") -> void:
	rect(0.0, 104.0, W, 46.0, "#080a18e0")
	rect(0.0, 104.0, W, 1.0, c)
	rect(0.0, 149.0, W, 1.0, c)
	mid(a, W * 0.5, 113.0, c, 3.0, P["dark"])
	if not b.is_empty():
		mid(b, W * 0.5, 137.0, P["text"])

# arcade.js:37 - painted background + mirrored side strips
func back(tex: Texture2D, plain_edge: bool = false) -> void:
	g.image_smoothing = false
	g.draw_image(tex, 0.0, 0.0)
	if plain_edge:
		g.draw_image_region(tex, 0.0, 0.0, 1.0, H, -SIDE, 0.0, SIDE, H)
		g.draw_image_region(tex, W - 1.0, 0.0, 1.0, H, W, 0.0, SIDE, H)
		return
	for x_edge in [0.0, W]:
		g.save()
		g.translateXY(x_edge * 2.0, 0.0)
		g.scaleXY(-1.0, 1.0)
		var a: float = W - SIDE if x_edge > 0.0 else 0.0
		g.draw_image_region(tex, a, 0.0, SIDE, H, a, 0.0, SIDE, H)
		g.restore()

# Offscreen software painter matching arcade.js:101-107 layer() R(x,y,a,b,c,o) + R.r(n)
class LayerPainter extends RefCounted:
	var img: Image
	var seed_val: int = 11

	func _init() -> void:
		img = Image.create(int(W), int(H), false, Image.FORMAT_RGBA8)

	func r(n: int) -> int:
		seed_val = (seed_val * 16807) % 2147483647
		return seed_val % n

	func put(x: float, y: float, w: float, h: float, c_hex: String, o: float = 1.0) -> void:
		var col := Color.from_string(c_hex, Color.WHITE)
		var a: float = col.a * o
		if a <= 0.0:
			return
		var x0: int = maxi(0, int(roundf(x)))
		var y0: int = maxi(0, int(roundf(y)))
		var x1: int = mini(int(W), int(roundf(x)) + int(ceilf(w)))
		var y1: int = mini(int(H), int(roundf(y)) + int(ceilf(h)))
		if a >= 0.999:
			var opaque := Color(col.r, col.g, col.b, 1.0)
			for py in range(y0, y1):
				for px_i in range(x0, x1):
					img.set_pixel(px_i, py, opaque)
		else:
			var inv: float = 1.0 - a
			for py in range(y0, y1):
				for px_i in range(x0, x1):
					var dst: Color = img.get_pixel(px_i, py)
					img.set_pixel(px_i, py, Color(dst.r * inv + col.r * a, dst.g * inv + col.g * a, dst.b * inv + col.b * a, 1.0))

# arcade.js:101-107
func layer(layer_name: String, paint_fn: Callable, from_x: int = 400, low_y: int = 256) -> Texture2D:
	if layers.has(layer_name):
		return layers[layer_name]
	var painter := LayerPainter.new()
	var lit: Array = []
	lit_windows[layer_name] = lit
	painter.put(0, 0, W, H, N["nv"], 1.0)
	for y in range(int(H)):
		var yf: float = float(y) / H
		painter.put(0, y, W, 1, N["vi"], 0.02 + yf * 0.13)
		painter.put(0, y, W, 1, N["mg"], maxf(0.0, yf - 0.6) * 0.18)
	for spec in [[9, "#161a44", 0], [7, "#0a0d24", 1]]:
		var n_rng: int = spec[0]
		var col: String = spec[1]
		var e: int = spec[2]
		var x: int = from_x
		while x < int(W):
			var b: int = 9 + painter.r(n_rng)
			var t: int = low_y - (44 if e != 0 else 68) + painter.r(26)
			painter.put(x, t, b, low_y - t, col, 1.0)
			painter.put(x, t, b, 1, N["cy"] if painter.r(2) != 0 else N["mg"], 0.7)
			if painter.r(3) == 0:
				painter.put(x + (b >> 1), t - 6, 1, 6, col, 1.0)
			if e != 0:
				var wy: int = t + 4
				while wy < low_y - 14:
					var wx: int = x + 2
					while wx < x + b - 1:
						if painter.r(3) != 0:
							var wc: String = [N["cy"], N["mg"], "#ffd98a"][painter.r(3)]
							lit.append([wx, wy, wc])
						wx += 3
					wy += 5
			x += b + 1
	paint_fn.call(painter)
	var tex := ImageTexture.create_from_image(painter.img)
	layers[layer_name] = tex
	return tex

# arcade.js:108
func windows(layer_name: String, now: float) -> void:
	if not lit_windows.has(layer_name):
		return
	var lit: Array = lit_windows[layer_name]
	for i in range(lit.size()):
		if sin(now * 0.7 + float(i) * 1.9) > -0.55:
			var item: Array = lit[i]
			rect(float(item[0]), float(item[1]), 1.0, 2.0, item[2])

static func _nick_tick(t: float, n: float, k: float = 0.0) -> float:
	var q: float = sin(floor(t * n) * 12.9898 + k * 78.233) * 43758.5453
	return q - floor(q)

func _nick_color(style: String, u: float, v: int, t: float, i: int) -> String:
	var vf: float = float(v)
	match style:
		"gamer":
			return "hsl(%d 100%% 62%%)" % int(fposmod(u * 300.0 - t * 200.0, 360.0))
		"or":
			var k: float = absf(fposmod(t * 0.7, 1.8) - 0.3 - u + vf * 0.03)
			return "#ffffff" if k < 0.07 else ramp(["#fff3a0", "#ffd23f", "#e89a10"], vf / 4.0)
		"bug":
			if _nick_tick(t, 9.0, vf) > 0.8:
				return "#ff2f9a"
			return "#35e0ff" if _nick_tick(t, 7.0, float(i + 9)) > 0.85 else "#ffffff"
		"matrice":
			var k: float = fposmod(t * 7.0 + float(i) * 2.7 - vf, 7.0)
			return "#eafff0" if k < 1.0 else ("#28ff6a" if k < 4.0 else "#12a044")
		"plasma":
			return "hsl(%d 100%% 68%%)" % int(fposmod(270.0 + sin(u * 7.0 + t * 3.0) * 45.0 + cos(vf + t * 2.0) * 25.0, 360.0))
		"feu":
			return ramp(["#fff0a0", "#ffb01f", "#ff5a1a", "#e8203a"], clampf(1.0 - vf / 4.0 + sin(t * 11.0 + float(i * 2)) * 0.18, 0.0, 1.0))
		"ocean":
			return ramp(["#8ff5ff", "#2f9dff", "#4b6bff"], clampf(vf / 4.0 + sin(u * 8.0 + t * 3.0) * 0.25, 0.0, 1.0))
		"soir":
			return ramp(["#ffe27a", "#ff8a3d", "#ff3fa4"], vf / 4.0)
		"bonbon":
			return "#ff7ac0" if i % 2 != 0 else "#8ae6ff"
		"toxique":
			return ramp(["#eaff3d", "#6dff3a", "#eaff3d"], u)
		"vapeur":
			return ramp(["#ff71ce", "#b98aff", "#35e0ff"], u)
		"france":
			return "#4d86ff" if u < 0.334 else ("#ffffff" if u < 0.667 else "#ff4152")
		"neon":
			return "#6a2048" if (i == 1 and _nick_tick(t, 12.0, 3.0) > 0.45) else "#ff4fae"
		"rose": return "#ff6fbb"
		"bleu": return "#5b9dff"
		"violet": return "#b48aff"
		"cyan": return "#35e0ff"
		"jaune": return "#ffd23f"
		"rouge": return "#ff5263"
		"orange": return "#ff8a3d"
		"blanc": return "#f4f8ff"
		"citron": return "#c8ff3d"
		_:
			return P["ok"]

# pseudos.js:32 - Nick.draw supporting all 23 teintes
func nick_draw(player_name: String, x: float, y: float, s: float, t: float, shade: Variant = null, style_override: String = "") -> void:
	var st: String = style_override if not style_override.is_empty() else nick_style
	if shade != null:
		draw_raw_text(player_name, x + s, y + s, shade, s, null)
	var w: float = maxf(1.0, raw_text_width(player_name, s))
	var bx: float = px(x)
	var by: float = px(y)
	var cx: float = bx
	var letter_i: int = 0
	var p: String = plain(player_name)
	for idx in range(p.length()):
		var ch: String = p[idx]
		if font_map.has(ch):
			var rows: PackedStringArray = font_map[ch]
			for v in range(rows.size()):
				var o: float = 0.0
				if st == "bug" and _nick_tick(t, 9.0, float(v)) > 0.8:
					o = (1.5 if _nick_tick(t, 9.0, float(v + 5)) > 0.5 else -1.5) * s * 0.5
				var row_s: String = rows[v]
				for k in range(row_s.length()):
					if row_s[k] == "#":
						var u: float = clampf((cx - bx + float(k) * s) / w, 0.0, 1.0)
						g.set_fill(_nick_color(st, u, v, t, letter_i))
						g.fill_rect(cx + float(k) * s + o, by + float(v) * s, s, s)
			letter_i += 1
			cx += float(rows[0].length() + 1) * s
		else:
			cx += 3.0 * s

# modeles.js:8-18 - tear(x, y, w, h, k, now)
func tear(x: float, y: float, w: float, h: float, k: float, now: float) -> void:
	var f: float = floor(now * 22.0)
	var r_fn := func(i: int) -> float:
		var v: float = sin(float(i) * 12.9898 + f * 78.233) * 43758.5453
		return v - floor(v)
	g.save()
	g.begin_path()
	g.rect_path(-SIDE, 46.0, WW, 200.0)
	g.clip()
	var i: int = 0
	var cy: float = y - h * 0.5
	while cy < y + h * 0.5:
		var ch: float = 2.0 + floor(r_fn.call(i) * 5.0)
		var d: float = (r_fn.call(i + 40) - 0.5) * 70.0 * k
		var cx: float = clampf(x - w * 0.5, 0.0, W - w)
		if r_fn.call(i + 80) < 0.35 + k * 0.6 and cy > 46.0 and cy + ch < 246.0:
			g.add_copy_strip(cy, ch, d, cx, cx + w)
			g.global_alpha = 0.55 * k
			rect(x + d * 1.5 - 7.0, cy, 9.0 + r_fn.call(i + 9) * 12.0, 1.4, "#22e6ff")
			rect(x - d * 1.2 - 5.0, cy + 1.4, 7.0 + r_fn.call(i + 5) * 12.0, 1.4, "#ff3d9a")
		cy += ch
		i += 1
	var count: int = int(ceilf(9.0 * k))
	var cols: Array[String] = ["#22e6ff", "#ff3d9a", "#ffffff", "#5f8dff"]
	for j in range(count):
		g.global_alpha = 0.8
		rect(x + (r_fn.call(j + 200) - 0.5) * w, y + (r_fn.call(j + 300) - 0.5) * h, 2.0 + r_fn.call(j + 400) * 7.0, 2.0, cols[j % 4])
	g.restore()
	g.global_alpha = 1.0
