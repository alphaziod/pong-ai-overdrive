extends RefCounted

const Icons = preload("menu_icons.gd")
const NAVY := "#040716"
const BAR := "#080c24"
const GLASS := "#0b1129"
const TILE := "#10193c"
const LINE := "#293e70"
const TEXT := "#d2defc"
const MUTED := "#91a6d8"
const CYAN := "#35e0ff"
const MINT := "#3dffb0"
const GOLD := "#ffd23f"
const PINK := "#ff3fa4"
const VIOLET := "#c77dff"
const FOOT := 238
const CONTENT := 33

static func horizon(gfx: ArcadeGfx, y: float) -> void:
	for x in range(12, 388, 4):
		gfx.rect(x, y, 4, 1, gfx.ramp(ArcadeGfx.RAINBOW, (x - 12) / 376.0))

static func coin(gfx: ArcadeGfx, x: float, y: float) -> void:
	gfx.stamp(x, y, 5, GOLD)
	gfx.stamp(x, y, 3, "#e07c20")
	gfx.rect(x - 1, y - 2, 2, 5, "#fff29e")

static func backdrop(gfx: ArcadeGfx, opacity := 0.94) -> void:
	gfx.g.global_alpha = opacity
	gfx.rect(0, 0, 400, 256, NAVY)
	gfx.g.global_alpha = 1.0
	# Fixed stars keep the margins alive without competing with animated artwork.
	for i in 84:
		gfx.rect((i * 197) % 456 - 28, (i * i * 31 + i * 13) % 231 + 5, 1, 1, LINE if i % 5 else "#4b508a")

static func header(gfx: ArcadeGfx, icon: String, title: String, accent: String) -> void:
	gfx.rect(0, 0, 400, 19, BAR)
	Icons.draw(gfx.g, icon, Vector2(20, 9))
	gfx.draw_text(title, 34, 5, "#ffffff", 2)
	gfx.rect(12, 18, 376, 1, LINE)
	gfx.rect(12, 18, 16, 1, accent)

static func footer(gfx: ArcadeGfx, hint: String, col := TEXT, back := "ECHAP   RETOUR") -> void:
	gfx.rect(0, FOOT, 400, 256 - FOOT, BAR)
	horizon(gfx, FOOT)
	gfx.draw_text(hint, 12, 245, col)
	gfx.right(back, 388, 245, CYAN)

static func panel(gfx: ArcadeGfx, box: Rect2, accent: String, hot := false) -> void:
	var tint := Color(accent)
	if hot:
		gfx.frame(box.grow(2), Color(tint, 0.18), GLASS)
	gfx.frame(box, "#f0ffff" if hot else Color(LINE).lerp(tint, 0.48), Color(TILE if hot else GLASS).lerp(tint, 0.18 if hot else 0.03))
	var w := minf(24, box.size.x * 0.25)
	gfx.rect(box.position.x, box.position.y, w, 2, accent)
	gfx.rect(box.end.x - w, box.end.y - 2, w, 2, accent)

static func row(gfx: ArcadeGfx, box: Rect2, accent: String, hot: bool) -> void:
	var p := box.position
	gfx.rect(p.x, p.y, box.size.x, box.size.y, Color(TILE).lerp(Color(accent), 0.23) if hot else TILE)
	if hot:
		gfx.rect(p.x, p.y, 3, box.size.y, accent)
		gfx.rect(p.x, box.end.y - 1, box.size.x, 1, accent)

static func button(gfx: ArcadeGfx, box: Rect2, label: String, accent: String, hot := false, scale := 1.0) -> void:
	var s := minf(scale, (box.size.x - 4) / maxf(1, gfx.text_width(label)))
	var p := box.position
	gfx.rect(p.x, p.y, box.size.x, box.size.y, accent if hot else Color(TILE).lerp(Color(accent), 0.07))
	gfx.rect(p.x, box.end.y - 1, box.size.x, 1, "#ffffff" if hot else Color(LINE).lerp(Color(accent), 0.66))
	gfx.mid(label, box.get_center().x, box.get_center().y - s * 2.5, NAVY if hot else TEXT, s)

static func scrollbar(gfx: ArcadeGfx, top: float, pos: float, limit: float) -> void:
	if limit <= 0:
		return
	var height := FOOT - top - 4
	var thumb := maxf(10, roundf(height * height / (limit + height)))
	gfx.rect(392, top + 2, 2, height, LINE)
	gfx.rect(392, top + 2 + roundf((height - thumb) * pos / limit), 2, thumb, CYAN)

static func memory_strip(gfx: ArcadeGfx, y: float, accent: String, now: float) -> void:
	gfx.rect(12, y, 376, 12, GLASS)
	gfx.draw_raw_text("0X00FF", 17, y + 3, accent)
	var cursor := floori(now * 8) % 16
	for i in 16:
		var x := 56 + i * 21
		if i == cursor:
			gfx.rect(x - 4, y, 16, 12, accent)
		gfx.draw_raw_text("%02X" % ((i * 43 + 0xAD) % 256), x, y + 3, NAVY if i == cursor else MUTED)
