extends RefCounted

const Cut = preload("cut.gd")
const FACE := Vector2(313, 102)
const BEAT := OverdriveFight.SHOW / 8.0

static func _fit(width: float, limit: float, cap: float) -> float:
	return floorf(minf(cap, limit / maxf(width, 1)) * 3.0) / 3.0

static func _backdrop(g: Canvas2D, color: Color, t: float, light: bool) -> void:
	g.set_fill(Cut.INK)
	g.fill_rect(-28, 0, 456, 256)
	g.save()
	g.translateXY(FACE.x, FACE.y)
	g.rotateRad(-0.09)
	g.set_fill(color.darkened(0.73))
	g.fill_rect(-380, -77, 540, 130)
	g.set_fill(color)
	g.fill_rect(-380, -77, 540, 2)
	g.fill_rect(-380, 53, 540, 5)
	if not light:
		for i in 29:
			var x := fposmod(float(i * 83) - t * (70 + 75 * (i % 3)), 570.0) - 445
			g.global_alpha = 0.13 + (i % 4) * 0.065
			g.fill_rect(x, -94 + i * 6, 20 + i * 23 % 86, 0.5 + i % 2)
		g.global_alpha = 1.0
	g.rotateRad(0.47)
	g.set_fill(color.darkened(0.56))
	g.fill_rect(-81, -200, 300, 400)
	g.set_fill(color)
	g.fill_rect(-93, -200, 6, 400)
	g.set_fill(Color.WHITE)
	g.fill_rect(-84, -200, 3, 400)
	# A fan of tapered rays behind the silhouette, kept clear of the name.
	if not light:
		g.rotateRad(0.085 * t)
		for i in 23:
			var direction := 0.085 * t + i * TAU / 23
			var reach := 80.0 / maxf(0.05, -cos(direction))
			var length := minf(100.0 + (i * 43) % 46, reach)
			g.set_fill(color.darkened(0.32) if i % 2 == 0 else color.darkened(0.7))
			g.begin_path()
			g.move_to(0, 0)
			g.line_to(length, -2 - i % 5)
			g.line_to(length, 2 + i % 10)
			g.fill()
			g.rotateRad(TAU / 23.0)
	g.restore()

static func _name(view: PongArenaRenderer, t: float, name: String, title: String, color: Color, light: bool) -> void:
	var g := view.canvas
	var gfx := view.gfx
	var slam := smoothstep(BEAT - 0.24, BEAT, t)
	if slam <= 0.0:
		return
	g.save()
	g.translateXY(3.0 - (0.0 if light else 252.0 * (1.0 - slam)), 110)
	g.rotateRad(-0.09)
	var z := _fit(gfx.raw_text_width(name), 200, 10)
	g.global_alpha = slam
	gfx.draw_raw_text(name, 4, -2.5 * z + 6, Cut.INK, z)
	gfx.draw_raw_text(name, 2, -2.5 * z + 3, color, z)
	gfx.draw_raw_text(name, 0, -2.5 * z, Color.WHITE, z)
	var badge := smoothstep(1.35 * BEAT, 2.0 * BEAT, t)
	if badge > 0.0:
		var s := _fit(gfx.text_width(title), 195, 2.33)
		g.translateXY(0, 37 + (0.0 if light else 11.0 * (1.0 - badge)))
		g.global_alpha = badge
		gfx.rect(-3, -3, gfx.text_width(title, s) + 10, 5 * s + 6, color.lightened(0.32))
		gfx.draw_text(title, 2, 0, Cut.INK, s)
	g.restore()

static func _details(view: PongArenaRenderer, f: OverdriveFight, t: float, hack: String, color: Color) -> void:
	var g := view.canvas
	var gfx := view.gfx
	var badge := "TEST" if f.beta else "BOSS %d / %d" % [f.boss_round + 1, f.order_ids.size()]
	if f.extra_rush:
		badge = "MODE EXTRA  -  %d PV" % f.limit(0)
	elif f.pro:
		badge = "PRO  -  " + badge
	gfx.rect(2, 12, 4, 22, color)
	gfx.draw_text(badge, 12, 13, ArcadeGfx.P["sun"], 2.0)
	var song := "MUSIQUE : " + MusicBank.title_of(f.song_name)
	gfx.draw_text(song, 12, 28, "#c8d1ef", _fit(gfx.text_width(song), 236, 1.0))
	gfx.rect(-28, 184, 456, 72, Cut.INK)
	gfx.rect(-28, 183, 456, 2, color)
	if not f.beta:
		view._draw_ladder(230.0)
	var line := gfx.tr_str(f.hello)
	var z := _fit(gfx.raw_text_width(line), 418, 2.67)
	var pct := smoothstep(1.5 * BEAT, 2.12 * BEAT, t)
	g.global_alpha = pct
	gfx.draw_raw_text(line, 200.0 - gfx.raw_text_width(line, z) * 0.5, 200.0 - 2.5 * z, Color.WHITE, z)
	gfx.mid(hack, 200, 213, ArcadeGfx.P["ok"], _fit(gfx.text_width(hack), 410, 1.33))
	g.global_alpha = 1.0

static func draw(view: PongArenaRenderer, f: OverdriveFight, color: Color, t: float, out: float) -> void:
	var g := view.canvas
	var light: bool = view.game.light_mode
	var info := CheatRegistry.ai_info(f.ai_id)
	var meta := CheatRegistry.meta_for(f.ai_id)
	g.save()
	g.translateXY(0, 400 * out) # Move the rotated panels fully past the map selector.
	_backdrop(g, color, t, light)
	_name(view, t, str(info.name), str(meta.title), color, light)
	_details(view, f, t, str(meta.hack), color)
	g.restore()


static func portrait(view: PongArenaRenderer, t: float, out: float, land: Vector2, target_px: float) -> void:
	var g := view.canvas
	var light: bool = view.game.light_mode
	var enter := 1.0 - smoothstep(0.0, 0.34, t)
	var size := 148.0 if light else 148.0 + 108.0 * enter + 4.0 * sin(t * TAU / (4.0 * BEAT))
	var at := FACE
	if not light:
		at += Vector2(94 * enter, -22 * enter + 2.5 * sin(t * 3.0))
	at = at.lerp(land, out)
	if not light:
		at.x += 21.0 * sin(out * PI)
	size = lerpf(size, target_px, out)
	var tex := view.gfx.get_img(view.fight.ai_id)
	g.save()
	g.image_smoothing = true
	var pos := at - Vector2.ONE * (size * 0.5)
	g.global_alpha = 1.0 - out
	g.draw_image_tinted(tex, pos.x + 5, pos.y + 7, size, size, Cut.INK)
	g.draw_image_tinted(tex, pos.x - 2, pos.y - 2, size, size, Cut.INK)
	g.global_alpha = smoothstep(0.11, 0.29, t)
	g.draw_image(tex, pos.x, pos.y, size, size)
	g.restore()
	if not light and t < 0.64:
		Cut.flare(g, at + Vector2(51, -35), 34 * sin(PI * smoothstep(0.22, 0.64, t)), Color.WHITE)
