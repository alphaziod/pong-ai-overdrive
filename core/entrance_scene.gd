class_name EntranceScene
extends RefCounted

# Every boss and sub-boss walks in big before the match: face, name, title, and a joke.
# Entrance animations are locked against skipping/quitting to preserve atmosphere and honor every boss.
# The first boss of a run lands on the drop of its own song.

const BEAT: float = OverdriveFight.SHOW / 8.0

# From big to its size, with a small bounce.
static func _land(t: float, long: float = 0.13) -> float:
	var k: float = clampf(t / long, 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)

static func _shape(g: Canvas2D, points: Array[Vector2], col: Variant) -> void:
	g.set_fill(col)
	g.begin_path()
	g.move_to(points[0].x, points[0].y)
	for i in range(1, points.size()):
		g.line_to(points[i].x, points[i].y)
	g.fill()

static func _top(x: float) -> float:
	return 80.0 - (x + 44.0) * 0.09

static func _low(x: float) -> float:
	return 176.0 - (x + 44.0) * 0.045

# The biggest size that fits, on the pixel grid.
static func _fit(gfx: ArcadeGfx, text: String, wide: float, most: float) -> float:
	return maxf(1.0, floorf(minf(most, wide / gfx.text_width(text)) * 3.0) / 3.0)

# "leave" from 0 to 1: the card opens by itself, and its face flies to "land" (the maps of Mapperatorinator).
static func draw(r: PongArenaRenderer, fight: OverdriveFight, now: float, leave: float = -1.0, land: Vector2 = Vector2.ZERO) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var t: float = fight.intro_len - fight.intro
	var calm: bool = r.game.light_mode
	var info: Dictionary = CheatRegistry.ai_info(fight.ai_id)
	var meta: Dictionary = CheatRegistry.meta_for(fight.ai_id)
	var col := Color(str(info["col"]))
	var out: float = 1.0 - clampf(fight.intro / 0.3, 0.0, 1.0)
	out *= out
	if leave >= 0.0:
		out = leave
	var kick: float = 0.0
	for n in range(3):
		if t >= float(n) * BEAT:
			kick = maxf(kick, exp(-(t - float(n) * BEAT) * 11.0) * (1.0 - 0.25 * float(n)))
	g.save()
	if not calm:
		kick *= float(r.game.save.fx_shake) / 100.0
		g.translateXY(sin(now * 97.0) * 7.0 * kick, cos(now * 83.0) * 5.0 * kick)

	# The dark opens like a shutter at the end.
	var shut: float = 140.0 * (1.0 - out)
	g.set_fill("#070815")
	g.fill_rect(-44.0, -12.0, 488.0, shut)
	g.fill_rect(-44.0, 268.0 - shut, 488.0, shut)
	g.global_alpha = 1.0 - out
	_shape(g, [Vector2(-44, _top(-44)), Vector2(444, _top(444)), Vector2(444, _low(444)), Vector2(-44, _low(-44))], col.darkened(0.68))
	g.global_alpha = 0.16 * (1.0 - out)
	for i in range(9):
		var x: float = fposmod(float(i) * 66.0 - now * (30.0 if calm else 260.0), 594.0) - 90.0
		_shape(g, [Vector2(x, _top(x)), Vector2(x + 24.0, _top(x + 24.0)), Vector2(x - 16.0, _low(x - 16.0)), Vector2(x - 40.0, _low(x - 40.0))], col)
	g.global_alpha = 1.0 - out
	_shape(g, [Vector2(-44, _top(-44) - 3), Vector2(444, _top(444) - 3), Vector2(444, _top(444)), Vector2(-44, _top(-44))], col)
	_shape(g, [Vector2(-44, _low(-44)), Vector2(444, _low(444)), Vector2(444, _low(444) + 3), Vector2(-44, _low(-44) + 3)], col)
	g.global_alpha = 1.0

	# Its face: falls on the screen, breathes on the beat, then flies to the scoreboard.
	var beat: float = exp(-fposmod(t, BEAT) * 8.0)
	var size: float = lerpf(420.0, 136.0, _land(t)) * (1.0 + 0.07 * beat)
	var at := Vector2(312.0, 106.0).lerp(Vector2(ArcadeGfx.W - 24.0, 20.0) if leave < 0.0 else land, out)
	size = lerpf(size, 28.0 if leave < 0.0 else 16.0, out)
	var face: Texture2D = gfx.get_img(fight.ai_id)
	g.image_smoothing = true
	for ghost in [[Vector2(-0.07, -0.04), col, 0.45], [Vector2(0.05, 0.06), Color("#05060f"), 0.85]]:
		g.global_alpha = float(ghost[2]) * (1.0 - out)
		g.draw_image_tinted(face, at.x + size * (ghost[0].x - 0.5), at.y + size * (ghost[0].y - 0.5), size, size, ghost[1])
	g.global_alpha = 1.0
	g.draw_image(face, at.x - size * 0.5, at.y - size * 0.5, size, size)
	g.image_smoothing = false

	# Name and title, from the left.
	var away: float = -300.0 * out
	var badge: String = ("MODE EXTRA  -  %d PV" % fight.limit(0)) if fight.extra_rush else (("PRO  -  " if fight.pro else "") + ("TEST" if fight.beta else "BOSS %d / %d" % [fight.boss_round + 1, fight.order_ids.size()]))
	gfx.draw_text(badge, 14.0 + away, 22.0, "#00eeff" if fight.extra_rush else ArcadeGfx.P["sun"], 2.0, "#05060f")
	gfx.draw_text("MUSIQUE : " + MusicBank.title_of(fight.song_name), 14.0 + away, 40.0, ArcadeGfx.P["muted"])
	var named: float = t - BEAT
	if named >= 0.0:
		var z: float = _fit(gfx, str(info["name"]), 208.0, 9.0)
		gfx.draw_raw_text(str(info["name"]), lerpf(-260.0, 14.0, _land(named)) + away, 112.0 - 2.5 * z, "#ffffff", z, col.darkened(0.35))
	var titled: float = t - BEAT * 1.5
	if titled >= 0.0:
		var title: String = str(meta["title"])
		var z: float = _fit(gfx, title, 214.0, 2.0)
		var x: float = lerpf(-260.0, 10.0, _land(titled)) + away
		gfx.rect(x, 142.0, gfx.text_width(title, z) + 10.0, 5.0 * z + 6.0, col)
		gfx.draw_text(title, x + 5.0, 145.0, "#05060f", z)

	# The joke, typed fast, and what it changes in the code.
	var joked: float = t - BEAT * 2.0
	if leave > 0.0:
		g.translateXY(0.0, 90.0 * out)
	if joked >= 0.0 and (out <= 0.0 or leave >= 0.0):
		gfx.rect(-28.0, 188.0, 456.0, 32.0, "#05060f")
		gfx.rect(-28.0, 188.0, 456.0, 1.0, str(info["col"]))
		gfx.rect(-28.0, 219.0, 456.0, 1.0, str(info["col"]))
		var line: String = gfx.tr_str(fight.hello)
		var z: float = _fit(gfx, line, 392.0, 2.67)
		gfx.draw_raw_text(line.left(int(joked * 90.0) + 1), 200.0 - gfx.raw_text_width(line, z) * 0.5, 201.0 - 2.5 * z, "#ffffff", z)
		gfx.mid(str(meta["hack"]), 200.0, 211.0, ArcadeGfx.P["ok"])
	if (out <= 0.0 or leave >= 0.0) and not fight.beta:
		r._draw_ladder(228.0)
	g.restore()
