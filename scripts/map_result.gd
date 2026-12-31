class_name MapResult
extends RefCounted

const PLAY := Rect2(93, 210, 214, 30)
const RETRY_L := Rect2(38, 210, 152, 30)
const OTHER_R := Rect2(210, 210, 152, 30)

var open := false
var age := 0.0
var hot := ""
var next := false
var failed := false
var can_other := false
var info: Dictionary
var score: Dictionary
var picture: Texture2D

func show(data: Dictionary, map: Dictionary, art: Texture2D, another: bool, allow_other: bool = false) -> void:
	score = data
	info = map
	picture = art
	next = another
	failed = bool(data.get("failed", false))
	can_other = allow_other
	age = 0.0
	hot = ""
	open = true

func zone(x: float, y: float) -> String:
	if age < 0.4:
		return ""
	var p := Vector2(x, y)
	if failed:
		if can_other:
			if RETRY_L.has_point(p):
				return "retry"
			if OTHER_R.has_point(p):
				return "other"
			return ""
		return "retry" if PLAY.has_point(p) else ""
	return "play" if PLAY.has_point(p) else ""

func draw(gfx: ArcadeGfx, g: Canvas2D) -> void:
	g.save()
	if picture != null:
		g.image_smoothing = true
		g.global_alpha = 0.32
		g.draw_image(picture, -ArcadeGfx.SIDE, 0, ArcadeGfx.WW, 256)
		g.image_smoothing = false
	g.global_alpha = 1.0
	MapSelect._lean(g, -48, 10, 455, 56, "#211529ef", 12)
	MapSelect._lean(g, -48, 10, 455, 2, "#ff2f4f" if failed else MapSelect.PINK, 12)
	gfx.draw_raw_text(MapSelect._cut(gfx, str(info.title), 397, 2), -8, 19, "#ffffff", 2)
	gfx.draw_raw_text(MapSelect._cut(gfx, str(info.artist), 398), -8, 35, "#dfd2eb")
	var diff := "[" + MapSelect._cut(gfx, str(info.diff), 180) + "]"
	gfx.draw_raw_text(diff, -8, 50, "#ff2f4f" if failed else MapSelect.PINK)
	var by := gfx.tr_str("MAP PAR") + " " + str(info.mapper)
	gfx.draw_raw_text(MapSelect._cut(gfx, by, 195), gfx.raw_text_width(diff) + 6, 50, "#dfd2eb")
	var color := str(score.c)
	MapLoader.ring(g, 68, 136, 49, 1, "#493747", 5)
	MapLoader.ring(g, 68, 136, 49, float(score.acc) * MapSelect._out(clampf(age / 0.65, 0, 1)), color, 5)
	gfx.mid(str(score.g), 68, 111, color, 8)
	gfx.mid("ECHEC" if failed else "RELAX", 68, 160, "#ff5577" if failed else "#dfd2eb")
	MapSelect._lean(g, 139, 86, 260, 100, "#211529ef", 10)
	gfx.draw_text("PRECISION", 158, 95, "#decedf")
	gfx.draw_text("%.1f %%" % (float(score.acc) * 100), 157, 108, "#ffffff", 3)
	gfx.draw_text("COMBO MAX", 263, 95, "#decedf")
	gfx.draw_text("%dX" % int(score.max), 263, 108, "#ffffff", 2)
	gfx.draw_text("PV RESTANTS", 342, 95, "#decedf")
	gfx.draw_text(str(score.get("boss_pv", score.pv)), 342, 108, color, 2)
	gfx.rect(153, 135, 233, 1, "#594156")
	for i in range(3):
		var x := 156.0 + i * 78.0
		gfx.draw_text(["300", "100", "RATES"][i], x, 146, ["#91ddff", "#a9e677", "#ff8e9b"][i])
		gfx.draw_text(str(score.hits[i]), x, 160, "#ffffff", 2)
	if failed and can_other:
		MapSelect._lean(g, RETRY_L.position.x - 3, RETRY_L.position.y, RETRY_L.size.x, RETRY_L.size.y, "#ffffff" if hot == "retry" else "#00eeff", 6)
		gfx.mid("REJOUER LA MAP", RETRY_L.get_center().x, 221, "#0b0713", 1.5)
		MapSelect._lean(g, OTHER_R.position.x - 3, OTHER_R.position.y, OTHER_R.size.x, OTHER_R.size.y, "#ffffff" if hot == "other" else MapSelect.PINK, 6)
		gfx.mid("AUTRE MAP", OTHER_R.get_center().x, 221, "#0b0713" if hot == "other" else "#ffffff", 1.5)
	elif failed:
		MapSelect._lean(g, PLAY.position.x - 3, PLAY.position.y, PLAY.size.x, PLAY.size.y, "#ffffff" if hot == "retry" else "#00eeff", 6)
		gfx.mid("REJOUER LA MAP", 200, 220, "#0b0713", 2)
	else:
		MapSelect._lean(g, PLAY.position.x - 3, PLAY.position.y, PLAY.size.x, PLAY.size.y, "#ffffff" if hot == "play" else MapSelect.PINK, 6)
		gfx.mid("JOUER UNE AUTRE MAP" if next else "CONTINUER", 200, 220, "#0b0713" if hot == "play" else "#ffffff", 2) # as JOUER on the map choice
	g.restore()
