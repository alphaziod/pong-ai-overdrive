class_name MapResult
extends RefCounted

const PLAY := Rect2(93, 210, 214, 30)
var open := false
var age := 0.0
var hot := false
var next := false
var info: Dictionary
var score: Dictionary
var picture: Texture2D

func show(data: Dictionary, map: Dictionary, art: Texture2D, another: bool) -> void:
	score = data
	info = map
	picture = art
	next = another
	age = 0.0
	hot = false
	open = true

func zone(x: float, y: float) -> bool:
	return age >= 0.4 and PLAY.has_point(Vector2(x, y))

func draw(gfx: ArcadeGfx, g: Canvas2D) -> void:
	g.save()
	if picture != null:
		g.image_smoothing = true
		g.global_alpha = 0.32
		g.draw_image(picture, -ArcadeGfx.SIDE, 0, ArcadeGfx.WW, 256)
		g.image_smoothing = false
	g.global_alpha = 1.0
	MapSelect._lean(g, -48, 10, 455, 56, "#211529ef", 12)
	MapSelect._lean(g, -48, 10, 455, 2, MapSelect.PINK, 12)
	gfx.draw_raw_text(MapSelect._cut(gfx, str(info.title), 397, 2), -8, 19, "#ffffff", 2)
	gfx.draw_raw_text(MapSelect._cut(gfx, str(info.artist), 398), -8, 35, "#dfd2eb")
	var diff := "[" + MapSelect._cut(gfx, str(info.diff), 180) + "]"
	gfx.draw_raw_text(diff, -8, 50, MapSelect.PINK)
	var by := gfx.tr_str("MAP PAR") + " " + str(info.mapper)
	gfx.draw_raw_text(MapSelect._cut(gfx, by, 195), gfx.raw_text_width(diff) + 6, 50, "#dfd2eb")
	var color := str(score.c)
	MapLoader.ring(g, 68, 136, 49, 1, "#493747", 5)
	MapLoader.ring(g, 68, 136, 49, float(score.acc) * MapSelect._out(clampf(age / 0.65, 0, 1)), color, 5)
	gfx.mid(str(score.g), 68, 111, color, 8)
	gfx.mid("RELAX", 68, 160, "#dfd2eb")
	MapSelect._lean(g, 139, 86, 260, 100, "#211529ef", 10)
	gfx.draw_text("PRECISION", 158, 95, "#decedf")
	gfx.draw_text("%.1f %%" % (float(score.acc) * 100), 157, 108, "#ffffff", 3)
	gfx.draw_text("COMBO MAX", 263, 95, "#decedf")
	gfx.draw_text("%dX" % int(score.max), 263, 108, "#ffffff", 2)
	gfx.draw_text("PV PRIS", 342, 95, "#decedf")
	gfx.draw_text(str(score.pv), 342, 108, color, 2)
	gfx.rect(153, 135, 233, 1, "#594156")
	for i in range(3):
		var x := 156.0 + i * 78.0
		gfx.draw_text(["300", "100", "RATES"][i], x, 146, ["#91ddff", "#a9e677", "#ff8e9b"][i])
		gfx.draw_text(str(score.hits[i]), x, 160, "#ffffff", 2)
	MapSelect._lean(g, PLAY.position.x - 3, PLAY.position.y, PLAY.size.x, PLAY.size.y, "#ffffff" if hot else MapSelect.PINK, 6)
	gfx.mid("JOUER UNE AUTRE MAP" if next else "CONTINUER", 200, 220, "#0b0713" if hot else "#ffffff", 2) # as JOUER on the map choice
	g.restore()
