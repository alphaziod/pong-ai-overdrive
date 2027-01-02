extends RefCounted

const Layout = preload("menu_layout.gd")
const Icons = preload("menu_icons.gd")

static func draw(view: PongArenaRenderer, boxes: Dictionary, reveal: float) -> void:
	if reveal <= 0.0:
		return
	var g := view.canvas
	var gfx := view.gfx
	var focus := view.menu_focus
	g.save()
	g.translateXY(0, -28 * (1.0 - reveal))
	gfx.rect(0, 0, 400, 28, "#080c24")
	gfx.rect(12, 27, 376, 1, "#243868")
	if focus in Layout.SYSTEM and boxes.has(focus) and boxes[focus] != Layout.AUX:
		var box: Rect2 = boxes[focus]
		gfx.rect(box.position.x, box.position.y, box.size.x, box.size.y, "#174478")
		gfx.rect(box.position.x, box.end.y, box.size.x, 1, "#35e0ff")
	var profile := Layout.PROFILE
	var name := view.player_name
	var size := minf(1.5, (profile.size.x - 29) / maxf(gfx.raw_text_width(name), 1.0))
	if focus != "profile":
		gfx.rect(profile.position.x + 2, 5, profile.size.x - 4, 18, "#14204a")
		gfx.rect(profile.position.x, 7, profile.size.x, 14, "#14204a")
	gfx.img(view.game.save.equipped_face, profile.position.x + 2, 5, 18)
	# Give solid nickname skins a soft pulse without moving the baseline.
	var shade := Color(0.08, 0.63, 1.0, 0.22 + 0.14 * sin(view.now * 2.4))
	gfx.nick_draw(name, profile.position.x + 24, 14 - 2.5 * size, size, view.now, shade)
	var coin_x := Layout.TOKENS.position.x + 8
	gfx.stamp(coin_x, 14, 5, "#ffd23f")
	gfx.stamp(coin_x, 14, 3, "#e07c20")
	gfx.rect(coin_x - 1, 12, 2, 5, "#fff29e")
	var coins := str(view.menu_coins)
	gfx.draw_text(coins, coin_x + 10, 6, "#ffd23f", minf(1.5, 46.0 / gfx.raw_text_width(coins)))
	gfx.draw_text("TOKENS", coin_x + 10, 16, "#c8ac72")
	Icons.draw(g, "wins", Layout.WINS.position + Vector2(9, 10))
	gfx.mid("%d/%d" % [view.menu_wins, view.menu_total_wins], Layout.WINS.get_center().x + 8, 12, "#ffe881")
	Icons.draw(g, "settings", Layout.GEAR.get_center())
	if boxes.has("update"):
		_update(view)
	g.restore()
	if focus == "settings":
		gfx.frame(Rect2(320, 25, 68, 10), "#35e0ff", "#0c254c")
		gfx.mid("R : REGLAGES", 354, 27, "#ffffff")
	if boxes.has("getmap") or boxes.has("show"):
		var debug := boxes.has("show")
		var needed := not debug and view.menu_map_update
		var label := "CHOISIR LE BOSS" if debug else ("MAJ MAPPERATOR" if needed else ("LANCER" if view.menu_map_ready else "DEBLOQUER"))
		var r := Layout.AUX
		g.save()
		g.global_alpha = reveal
		gfx.frame(r, "#ffd23f" if needed else "#ff60b6", "#572053" if focus in ["show", "getmap"] else "#230f34")
		gfx.img("claude" if debug else "mapper", r.position.x + 4, r.position.y + 2, 14)
		gfx.mid(label, r.get_center().x + 8, r.position.y + 2, "#ffffff")
		gfx.mid("PRESENTATION" if debug else "MAPPERATORINATOR", r.get_center().x + 8, r.position.y + 10, "#ff9ac4")
		g.restore()

static func _update(view: PongArenaRenderer) -> void:
	var up: GameUpdater = view.game.updater
	var gfx := view.gfx
	var box := Layout.UPDATE
	var eng: bool = view.game.save.english
	var active := up.has_update()
	var color := "#ff647e" if up.state == "error" else ("#3dffb0" if up._flash_ok > 0 else "#35e0ff")
	if active:
		gfx.frame(box, color, "#164e79" if view.menu_focus == "update" else "#0e274d")
		if up.state == "load":
			gfx.rect(box.position.x + 1, box.end.y - 3, (box.size.x - 2) * up.progress(), 2, color)
		gfx.mid(up.sublabel(eng), box.get_center().x + 6, 15, color)
	Icons.draw(view.canvas, "update", box.position + Vector2(8, 10))
	var label := up.label(eng)
	var size := minf(1.0, (box.size.x - 20) / maxf(1.0, gfx.text_width(label)))
	gfx.mid(label, box.get_center().x + 6, 7 if active else 12, "#ffffff" if active else "#aaccf8", size)
