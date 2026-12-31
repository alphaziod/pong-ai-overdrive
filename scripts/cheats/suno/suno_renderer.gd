extends RefCounted

# Canvas2D / ArcadeGfx rendering for SunoCheat (incoming notes, glide ribbons,
# rebound bumpers, squash barrier, counter-shots, judgement pops, and HUD prompt).

const Patterns = preload("res://scripts/cheats/suno/suno_patterns.gd")


static func _draw_glide_ribbon(gfx: ArcadeGfx, g: Canvas2D, n: Dictionary, c: float, v: float, from_y: Callable, is_dead: bool) -> void:
	if n["got"] == true:
		return
	var t_start: float = maxf(c, float(n["T"]))
	var t_end: float = float(n["T1"])
	var pts := PackedVector2Array()
	var t_cur: float = t_start
	while t_cur <= t_end + 0.0001:
		var x: float = 24.0 + (t_cur - c) * v
		if x > 372.0:
			break
		pts.append(Vector2(x, from_y.call(Patterns.glide_y(n, t_cur), x)))
		t_cur += 0.02
	if pts.size() < 2:
		return
	var col: String = "#5a6070" if is_dead else gfx.ramp(ArcadeGfx.RAINBOW, float(Patterns.y_row(float(n["y"]))) / 12.0)
	gfx.light(func() -> void:
		g.global_alpha = 0.18
		g.stroke_round_polyline(pts, 22.0, col)
	)
	g.global_alpha = 0.25 if is_dead else 0.75
	g.stroke_round_polyline(pts, 11.0, col)
	g.global_alpha = 0.2 if is_dead else 0.85
	g.stroke_round_polyline(pts, 2.0, "#ffffff")


static func _draw_note(gfx: ArcadeGfx, g: Canvas2D, n: Dictionary, c: float, v: float, from_y: Callable, is_dead: bool) -> void:
	var nT: float = float(n["T"])
	var x: float = 24.0 + (nT - c) * v
	var y: float
	if n.has("wall"):
		var w: Dictionary = n["wall"]
		var wT: float = float(w["T"])
		if c < wT:
			return
		var span: float = maxf(0.001, nT - wT)
		x = 24.0 + 146.0 * maxf(0.0, 1.0 - absf(1.0 - 2.0 * (c - wT) / span)) + minf(0.0, nT - c) * v
		y = float(w["y"]) + (float(n["y"]) - float(w["y"])) * clampf((c - wT) / span, 0.0, 1.0)
	else:
		y = from_y.call(float(n["y"]), x)
	if x > 372.0 or n["got"] == true:
		return
	var is_drum: bool = bool(n.get("drum", false))
	var fcol: String = "#5a6070" if is_dead else (ArcadeGfx.P["sun"] if is_drum else gfx.ramp(ArcadeGfx.RAINBOW, float(Patterns.y_row(float(n["y"]))) / 12.0))
	var rad: float = 7.0 if is_drum else 6.0
	if not is_dead:
		gfx.light(func() -> void:
			g.global_alpha = 0.2
			gfx.oval(x, y, rad + 5.0, rad + 5.0, 0.0, fcol)
			for q_i in range(1, 5):
				g.global_alpha = 0.16 - float(q_i) * 0.03
				gfx.oval(x + float(q_i * 6), y, rad - float(q_i) * 0.7, rad - float(q_i) * 0.7, 0.0, fcol)
		)
	g.global_alpha = 0.3 if is_dead else 1.0
	gfx.oval(x, y, rad, rad, 0.0, fcol)
	g.global_alpha = 0.2 if is_dead else 0.9
	gfx.oval(x - 1.0, y - 1.0, rad * 0.45, rad * 0.45, 0.0, "#ffffff")
	if is_drum and not is_dead:
		g.global_alpha = 0.9
		g.set_stroke("#ffffff")
		g.line_width = 1.5
		g.begin_path()
		g.arc(x, y, rad + 3.0 + 14.0 * clampf((nT - c) / 0.7, 0.0, 1.0), 0.0, 6.2832)
		g.stroke()


static func _draw_bumpers(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, d: Dictionary, c: float) -> void:
	for q in d["bump"]:
		var active_p: Variant = null
		for b in s.balls:
			var sp: Variant = b.meta.get("suno_song", null)
			if sp is Dictionary and sp.get("at", null) == q:
				active_p = sp
				break
		var is_last: bool = q == d["end"]
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qh: float = float(q["hit"])
		var fcol: String = ArcadeGfx.P["sun"] if is_last else gfx.ramp(ArcadeGfx.RAINBOW, float(Patterns.y_row(qy)) / 12.0)
		var z: float = clampf(float(q["t"]) / 0.18, 0.0, 1.0)
		gfx.light(func() -> void:
			g.global_alpha = (0.16 + 0.5 * qh) * z
			gfx.oval(qx, qy, 15.0 + 8.0 * qh, 15.0 + 8.0 * qh, 0.0, fcol)
		)
		g.global_alpha = (0.35 + 0.65 * qh) if qh > 0.0 else 1.0
		gfx.oval(qx, qy, 9.0 * z, 9.0 * z, 0.0, fcol)
		g.set_stroke("#ffffff")
		g.line_width = 1.5
		g.begin_path()
		g.arc(qx, qy, 9.0 * z, 0.0, 6.2832)
		g.stroke()
		gfx.oval(qx - 2.0, qy - 2.0, 3.0 * z, 3.0 * z, 0.0, "#ffffff")
		if active_p is Dictionary:
			g.global_alpha = 0.95
			g.set_stroke(fcol)
			g.line_width = 2.0
			g.begin_path()
			var pspan: float = maxf(0.001, float(active_p["T"]) - float(active_p["c0"]))
			g.arc(qx, qy, 11.0 + 22.0 * clampf((float(active_p["T"]) - c) / pspan, 0.0, 1.0), 0.0, 6.2832)
			g.stroke()


static func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, d: Dictionary, c: float, now: float) -> void:
	if d.is_empty():
		return
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var v: float = float(d.get("v", 400.0))
	var y0: float = float(d.get("y0", s.them))
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	var from_y := func(yv: float, xv: float) -> float:
		var k: float = clampf((372.0 - xv) / 110.0, 0.0, 1.0)
		return y0 + (yv - y0) * k * k * (3.0 - 2.0 * k)
	var has_wall: bool = false
	for n in d["L"]:
		var is_dead: bool = n["got"] == false
		if n.has("ticks"):
			_draw_glide_ribbon(gfx, g, n, c, v, from_y, is_dead)
			continue
		if n.has("wall") and n["got"] == null:
			has_wall = true
		_draw_note(gfx, g, n, c, v, from_y, is_dead)
	_draw_bumpers(s, gfx, g, d, c)
	if has_wall:
		gfx.light(func() -> void:
			g.global_alpha = 0.25
			gfx.rect(170.0, 46.0, 9.0, 200.0, "#7fd6ff")
		)
		g.global_alpha = 0.9
		gfx.rect(173.0, 46.0, 3.0, 200.0, "#dff6ff")
	for q in d["shots"]:
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qpv: float = float(q["pv"])
		gfx.light(func() -> void:
			for i in range(7):
				g.global_alpha = 0.4 - float(i) * 0.05
				var rad: float = 4.0 + qpv - float(i) * 0.5
				gfx.oval(qx - float(i * 7), qy, rad, rad, 0.0, ArcadeGfx.P["ok"])
		)
	for p in d["pops"]:
		var pt: float = float(p["t"])
		var py: float = float(p["y"])
		g.global_alpha = clampf(1.0 - pt / 0.4, 0.0, 1.0)
		if bool(p["ok"]):
			g.set_stroke(ArcadeGfx.P["ok"])
			g.line_width = 2.0
			g.begin_path()
			g.arc(24.0, py, 6.0 + pt * 40.0, 0.0, 6.2832)
			g.stroke()
		else:
			gfx.mid("X", 30.0, py - 5.0, "#ff3b4f", 2.0)
	for b in s.balls:
		if b.meta.has("suno_song"):
			g.global_alpha = 0.9
			g.set_stroke("#ff3b4f" if int(d["bad"]) > 0 else "#ffffff")
			g.line_width = 1.4
			g.begin_path()
			g.arc(b.x, b.y, 9.0 + sin(now * 16.0), 0.0, 6.2832)
			g.stroke()
	g.restore()
	g.global_alpha = 1.0
	var dt_v: float = float(d["t"])
	var kind_s: String = str(d["kind"])
	if dt_v < 2.2:
		var prompt_s: String = str(d["K"]["p"])
		r.tell("PROMPT : " + r.gfx.tr_str(prompt_s).substr(0, int(floor(dt_v * 30.0))), "#ff8a3d")
	elif not kind_s.is_empty() and float(d.get("told", 9.0)) < 1.7:
		var pcol: String = ArcadeGfx.P["sun"] if kind_s in ["bat", "syn", "acc"] else "#ff8a3d"
		r.tell(str(Patterns.KINDS[kind_s]), pcol)
	elif dt_v < 7.0:
		r.tell(MusicBank.title_of(str(d["key"])), "#ff8a3d")
