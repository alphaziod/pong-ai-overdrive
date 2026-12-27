class_name MapLoader
extends RefCounted

const FLASH := 0.13
const GLITCH_IN := 1.35
const LOGO := preload("res://assets/img/mapper.png")
var open := false
var age := 0.0
var duration := 0.0
var phase := 0.0
var info: Dictionary
var art: Texture2D

func show(map: Dictionary, picture: Texture2D, song_time: float) -> void:
	info = map
	art = picture
	var beat := float(info.beat)
	phase = fposmod(song_time - float(info.drop), beat)
	duration = ceilf((3.3 + phase) / beat) * beat - phase
	age = 0.0
	open = true

func progress() -> float:
	return clampf(age / (duration - FLASH), 0.0, 1.0)

# Intentional (owner, 2026-12-27): Mapperatorinator's loading screen is non-skippable; it sets the boss atmosphere.
func step(dt: float) -> bool:
	age += dt
	open = age < duration
	return not open

static func _draw_glitch(gfx: ArcadeGfx, g: Canvas2D, u: float, tick: int, light_mode: bool, tear_scale: float) -> void:
	var cols: Array[String] = ["#ff66ab", "#66ccff", "#ffffff", "#8a5cff"]
	for i in range(19 * 16):
		var x: float = -28.0 + float(i % 19) * 24.0
		var y: float = float(i / 19) * 16.0
		var due: float = 0.12 + 0.6 * Vector2((x + 12.0 - 200.0) / 228.0, (y + 8.0 - 128.0) / 128.0).length() / 1.42 + 0.2 * BuildScene._hash(i, 1)
		var slips: bool = u < 0.85 and BuildScene._hash(i, tick) < 0.05
		if u >= due and not slips:
			var fresh: float = (u - due) / 0.09
			if fresh < 1.0:
				g.global_alpha = (1.0 - fresh) * 0.85
				gfx.rect(x, y, 24.0, 1.0, cols[i % 4])
				gfx.rect(x, y, 1.0, 16.0, cols[i % 4])
				g.global_alpha = 1.0
			continue
		gfx.rect(x, y, 24.0, 16.0, "#05040b")
		if due - u < 0.14 and BuildScene._hash(i, tick + 7) < 0.5:
			gfx.rect(x + 8.0 * BuildScene._hash(i, tick + 2), y + 13.0 * BuildScene._hash(i, tick + 5), 4.0 + 12.0 * BuildScene._hash(i, tick + 3), 2.0, cols[(i + tick) % 4])
	if not light_mode and tear_scale > 0.01:
		for i in range(int(7.0 * tear_scale)):
			g.add_copy_strip(floorf(BuildScene._hash(i, tick) * 236.0), 3.0 + floorf(BuildScene._hash(i, tick + 1) * 14.0), roundf((BuildScene._hash(i, tick + 2) - 0.5) * 34.0 * tear_scale))

static func ring(g: Canvas2D, x: float, y: float, radius: float, fill: float, color: String, width: float) -> void:
	if fill <= 0.0:
		return
	g.begin_path()
	g.set_stroke(color)
	g.line_width = width
	g.arc(x, y, radius, -PI / 2.0, -PI / 2.0 + TAU * fill)
	g.stroke()

static func centered(gfx: ArcadeGfx, text: String, y: float, width: float, color: String, size := 1.0) -> void:
	var line := MapSelect._cut(gfx, text, width, size)
	gfx.draw_raw_text(line, 200.0 - gfx.raw_text_width(line, size) * 0.5, y, color, size)

func draw(gfx: ArcadeGfx, g: Canvas2D, light_mode: bool) -> void:
	g.save()
	gfx.rect(-ArcadeGfx.SIDE, 0, ArcadeGfx.WW, 256, "#100d19")
	g.image_smoothing = true
	if art != null:
		g.global_alpha = 0.35
		g.draw_image(art, -ArcadeGfx.SIDE, 0, ArcadeGfx.WW, 256)
	g.global_alpha = 1.0
	var p := progress()
	var pulse := pow(1.0 - fposmod(age + phase, float(info.beat)) / float(info.beat), 2)
	var tick: int = int(age * 14.0)
	var u_in: float = clampf(age / GLITCH_IN, 0.0, 1.0)
	var tear_k: float = maxf(1.0 - u_in, (0.55 if p >= 1.0 else (0.32 * pulse if pulse > 0.72 else 0.0)))
	if u_in < 1.0 or tear_k > 0.01:
		_draw_glitch(gfx, g, u_in, tick, light_mode, tear_k)
	var size := 66.0 + 4.0 * pulse
	g.draw_image(LOGO, 200.0 - size / 2.0, 73.0 - size / 2.0, size, size)
	g.image_smoothing = false
	ring(g, 200, 73, 46, 1.0, "#432638", 6)
	if not light_mode:
		ring(g, 200, 73, 46, p, "#ff66ab44", 10)
	ring(g, 200, 73, 46, p, MapSelect.PINK if p < 1.0 else "#fff2f8", 6)
	centered(gfx, str(info.title), 134, 410, "#ffffff", 2)
	centered(gfx, str(info.artist), 150, 410, "#e6def0")
	var diff := "[" + MapSelect._cut(gfx, str(info.diff), 260) + "]"
	var width := gfx.raw_text_width(diff) + 18.0
	MapSelect._lean(g, 198 - width / 2, 162, width, 15, "#654089", 4)
	centered(gfx, diff, 167, 300, "#ffffff")
	centered(gfx, gfx.tr_str("MAP PAR") + " " + str(info.mapper), 184, 400, MapSelect.PINK)
	MapSelect._lean(g, -40, 211, 480, 45, "#170f20ed")
	var status := gfx.tr_str("GENERATION DE LA MAP") if p < 0.34 else gfx.tr_str("PLACEMENT DES SLIDERS")
	if p >= 0.76:
		status = gfx.tr_str("COPIEE SUR") + " " + str(info.mapper)
	centered(gfx, status, 220, 315, "#ffffff")
	gfx.right("%d%%" % roundi(p * 100), 416, 220, MapSelect.PINK)
	centered(gfx, "BPM %s     CS %s     AR %s     OD %s" % [info.bpm, info.cs, info.ar, info.od], 239, 415, "#c8bbd4")
	g.restore()
