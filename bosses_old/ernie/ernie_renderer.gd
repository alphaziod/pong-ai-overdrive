extends RefCounted

# Canvas2D / ArcadeGfx rendering for LegacyErnieCheat (test track, cabs, cat sprite, dilemma UI, particles).

const Rides = preload("res://bosses_old/ernie/ernie_rides.gd")

const CAT_SPRITE: Array[String] = [
	"#...#......",
	"#####.....#",
	"#o#o#....#.",
	"#####....#.",
	".########..",
	".########..",
	".#.#..#.#..",
]


static func _lit_choice(r: Dictionary) -> int:
	var rt: float = float(r["t"])
	if rt < 0.5:
		return int(r["side"])
	return int(floor(sqrt(maxf(0.0, rt - 0.5)) * 7.0)) % 2


static func _box2(g: Canvas2D, x: float, y: float, w: float, h: float, rad: float, c: String) -> void:
	g.set_fill(c)
	g.begin_path()
	g.round_rect(x, y, w, h, rad)
	g.fill()


static func _kitty(gfx: ArcadeGfx, x: float, y: float, now: float) -> void:
	for pass_spec in [[1.0, true], [0.0, false]]:
		var d: float = pass_spec[0]
		var dark: bool = pass_spec[1]
		for j in range(CAT_SPRITE.size()):
			var line: String = CAT_SPRITE[j]
			for i in range(line.length()):
				var ch: String = line[i]
				if ch != ".":
					var bob: float = sin(now * 14.0 + float(i)) * 0.8 if j > 5 else 0.0
					var col: String = "#0a0c18" if dark else ("#3dffb0" if ch == "o" else "#ff9a3d")
					gfx.rect(x - 13.0 + float(i) * 2.4 + d, y - 9.0 + float(j) * 2.4 + d + bob, 2.6, 2.6, col)


static func _heart(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, k: float, a: float = 1.0) -> void:
	g.global_alpha = a
	for m in [-1.0, 1.0]:
		gfx.oval(x + m * 2.2 * k, y, 2.7 * k, 2.7 * k, 0.0, "#ff5a8a")
	g.set_fill("#ff5a8a")
	g.begin_path()
	g.move_to(x - 4.6 * k, y + 1.2 * k)
	g.line_to(x + 4.6 * k, y + 1.2 * k)
	g.line_to(x, y + 6.4 * k)
	g.fill()
	gfx.oval(x - 2.6 * k, y - 0.9 * k, 0.8 * k, 0.8 * k, 0.0, "#ffffff")
	g.global_alpha = 1.0


static func _cab(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, rot: float, now: float, opts: Dictionary = {}) -> void:
	var a: float = float(opts.get("a", 1.0))
	if a <= 0.0:
		return
	var k: float = float(opts.get("k", 1.0))
	var hot: bool = bool(opts.get("hot", false))
	var burn: bool = bool(opts.get("burn", false))
	var has_ball: bool = bool(opts.get("ball", false))
	var is_stop: bool = bool(opts.get("stop", false))
	var has_look: bool = opts.has("look")
	var look: float = float(opts.get("look", 0.0))
	g.save()
	g.translateXY(x, y)
	g.rotateRad(rot)
	g.scaleXY(k, k)
	if not burn:
		gfx.light(func() -> void:
			var beam_y: float = 70.0 if hot else 46.0
			for m in [-5.0, 5.0]:
				g.global_alpha = a * (0.34 if hot else 0.17)
				g.set_fill("#ffd9a0" if hot else "#fff2b0")
				g.begin_path()
				g.move_to(m - 2.0, 14.0)
				g.line_to(m + 2.0, 14.0)
				g.line_to(m * 2.2 + 7.0, beam_y)
				g.line_to(m * 2.2 - 7.0, beam_y)
				g.fill()
		)
	g.global_alpha = a * 0.45
	_box2(g, -9.0, -14.0, 20.0, 31.0, 6.0, "#000000")
	g.global_alpha = a
	for wh in [[-9.5, -11.0], [6.5, -11.0], [-9.5, 5.0], [6.5, 5.0]]:
		_box2(g, wh[0], wh[1], 3.0, 7.0, 1.0, "#07080f")
	var bcols: Array = ["#4a4038", "#2b2624", "#191616"] if burn else ["#ffe27a", "#ffc928", "#d99a0c"]
	_box2(g, -8.5, -15.0, 17.0, 30.0, 5.0, bcols[2])
	_box2(g, -8.0, -15.0, 16.0, 29.0, 5.0, bcols[1])
	_box2(g, -6.5, 5.0, 13.0, 8.0, 3.0, bcols[0])
	if not burn:
		for i in range(6):
			for m in [-8.0, 6.0]:
				gfx.rect(m + float(i % 2), -7.0 + float(i * 2), 1.0, 2.0, "#0a0c18")
	_box2(g, -6.5, 0.0, 13.0, 7.0, 2.5, "#0c1226")
	_box2(g, -5.5, -13.0, 11.0, 3.5, 1.5, "#0c1226")
	_box2(g, -6.0, -9.0, 12.0, 9.5, 2.5, bcols[0])
	for m in [-1.0, 1.0]:
		_box2(g, m * 5.5 - 1.7, 12.6, 3.4, 2.0, 1.0, "#3a3532" if burn else "#ffffff")
		_box2(g, m * 5.5 - 1.7, -15.4, 3.4, 1.8, 0.8, "#3a1512" if burn else ("#ff2f4f" if is_stop else "#a3182c"))
	if not burn:
		if not has_look:
			for m in [-3.0, 3.0]:
				_box2(g, m - 1.4, 2.6, 2.8, 1.4, 0.6, "#5fe0ff")
		else:
			var shut: bool = fposmod(now, 1.7) < 0.09
			for m in [-3.1, 3.1]:
				_box2(g, m - 2.4, 3.2 if shut else 1.0, 4.8, 0.8 if shut else 5.0, 1.6, "#ff5a6e" if hot else "#dff6ff")
				if not shut:
					gfx.oval(m + look * 1.2, 3.9, 1.2, 1.5, 0.0, "#0a0c18")
	if has_ball:
		gfx.oval(0.0, -4.5, 5.4, 5.4, 0.0, "#0c1226")
		gfx.oval(0.0, -4.5, 4.2, 4.2, 0.0, "#ff7a3d" if hot else ArcadeGfx.N["cy"])
		gfx.oval(0.0, -4.5, 3.0, 3.0, 0.0, "#ffffff")
	elif not burn:
		gfx.oval(0.0, -4.5, 3.0, 3.0, 0.0, "#27304f")
		var q: float = now * 9.0
		gfx.oval(cos(q) * 1.6, -4.5 + sin(q) * 1.6, 1.0, 1.0, 0.0, "#5fe0ff")
	g.restore()
	g.global_alpha = 1.0


static func _draw_scene_prop(gfx: ArcadeGfx, g: Canvas2D, sc: int, x: float, y: float, now: float) -> void:
	match sc:
		0:
			for i in range(6):
				var u: float = fposmod(now * 0.9 + float(i) / 6.0, 1.0)
				g.global_alpha = 0.55 * (1.0 - u)
				gfx.stamp(x + 20.0 + u * 26.0, y - 6.0 + sin(float(i * 9)) * 8.0 - u * 10.0, 2.0 + u * 5.0, "#8f96ad")
			g.global_alpha = 1.0
		2:
			gfx.rect(x - 24.0, y + 18.0, 48.0, 6.0, "#0a0c18")
			gfx.rect(x - 23.0, y + 19.0, 46.0 * minf(0.99, fposmod(now, 2.4) / 1.6), 4.0, ArcadeGfx.P["ok"])
		4:
			for pud in [[70.0, 9.0, 26.0], [112.0, -14.0, 34.0], [165.0, 6.0, 30.0], [206.0, -13.0, 22.0]]:
				g.global_alpha = 0.6
				gfx.oval(pud[0], y + pud[1], pud[2] * 0.5, 5.0, 0.0, "#2f7fd6")
				g.global_alpha = 0.5 + sin(now * 5.0 + pud[0]) * 0.3
				gfx.rect(pud[0] - pud[2] * 0.25, y + pud[1] - 2.0, pud[2] / 3.0, 1.0, "#d6f8ff")
			g.global_alpha = 1.0
		5:
			if fposmod(now * 3.0, 2.0) < 1.4:
				gfx.mid("PLUS VITE !", x + 8.0, y + 34.0, "#ff7a3d")
		6:
			g.save()
			g.translateXY(76.0, y)
			g.rotateRad(sin(now * 2.3) * 3.0)
			gfx.rect(-9.0, -2.0, 14.0, 4.0, ArcadeGfx.P["ok"])
			for q in range(6):
				gfx.rect(5.0 + float(q), -6.0 + float(q), 1.0, 12.0 - float(q * 2), ArcadeGfx.P["ok"])
			g.restore()
			gfx.mid("?", 52.0, y - 5.0, "#ffffff", 2.0)


static func _draw_track(fight: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, r: Dictionary, now: float) -> void:
	var x0: float = float(r["x0"])
	var y0: float = float(r["y0"])
	var k: float = clampf(float(r["age"]) * 4.0, 0.0, 1.0)
	var left_x: float = x0 - (x0 - 30.0) * k
	var is_go: bool = bool(r["go"])
	var end_kind: String = str(r["end"]) if (is_go or (bool(r["bonus"]) and float(r["t"]) < Rides.LANDS)) else str(r["two"][_lit_choice(r)])
	var col: String = "#ff4f5e" if (is_go or float(r["t"]) < 0.5) else "#ffd34d"
	g.global_alpha = 0.72
	gfx.rect(left_x, y0 - 25.0, x0 - left_x, 50.0, "#10131f")
	g.global_alpha = 1.0
	for cy in [y0 - 29.0, y0 + 25.0]:
		gfx.rect(left_x, cy, x0 - left_x, 4.0, "#0a0c18")
		g.set_fill("#ffc928")
		var cx: float = left_x
		while cx < x0 - 8.0:
			g.begin_path()
			g.move_to(cx + 3.0, cy)
			g.line_to(cx + 8.0, cy)
			g.line_to(cx + 5.0, cy + 4.0)
			g.line_to(cx, cy + 4.0)
			g.fill()
			cx += 9.0
	var dx_dash: float = x0 - 34.0
	while dx_dash > left_x + 8.0:
		gfx.rect(dx_dash, y0 - 1.0, 9.0, 2.0, "#6f7690")
		dx_dash -= 18.0
	var mark_i: int = 1
	while x0 - float(mark_i * 40) > left_x + 6.0:
		var mx: float = x0 - float(mark_i * 40)
		gfx.rect(mx, y0 + 17.0, 1.0, 7.0, "#9aa3c4")
		gfx.mid(str(mark_i * 10), mx, y0 + 10.0, "#6f7690")
		mark_i += 1
	gfx.draw_text("ZONE DE TEST", 40.0, y0 - 21.0, "#ffd34d")
	if k < 1.0:
		return
	if not is_go:
		_draw_scene_prop(gfx, g, int(r["scene"]), x0, y0, now)
	var q_rad: float = 9.0 + sin(now * 8.0)
	var hole: float = float(r["goal"]) if r.has("goal") else (76.0 if fight.me > Rides.ARENA_CENTER_Y else 216.0)
	g.save()
	g.translateXY(18.0, hole if end_kind == "turbo" else fight.me)
	g.rotateRad(now * 1.5)
	for i in range(4):
		g.set_fill("#ffd34d" if i % 2 != 0 else "#0a0c18")
		g.begin_path()
		g.move_to(0.0, 0.0)
		g.arc(0.0, 0.0, q_rad, float(i) * Rides.NOSE, float(i + 1) * Rides.NOSE)
		g.fill()
	g.restore()
	var rd: float = float(r["d"])
	if end_kind == "cat" or (int(r["scene"]) == 1 and not bool(r.get("struck", false))):
		_kitty(gfx, Rides.CAT_X, float(r["cat_y"]), now * (3.0 if is_go else 1.0))
	if end_kind == "wall":
		var wx: float = -16.0
		while wx < 16.0:
			gfx.rect(x0 + wx, 238.0 if rd > 0.0 else 48.0, 7.0, 6.0, "#c2503a")
			wx += 8.0
	if end_kind == "crash" and not is_go:
		_cab(gfx, g, float(r["ox"]), float(r["oy"]), PI if float(r["oy"]) > Rides.ARENA_CENTER_Y else 0.0, now, {"a": 0.45 + sin(now * 6.0) * 0.2, "k": 1.2})
	if is_go or end_kind == "marry":
		return
	if end_kind == "update":
		gfx.mid("99 %", x0 - 60.0, y0 - 12.0, col, 2.0)
		return
	var pts: Array[Vector2] = []
	match end_kind:
		"wall":
			pts = [Vector2(x0, y0), Vector2(x0, 232.0 if rd > 0.0 else 60.0), Vector2(40.0, y0 - rd * 10.0)]
		"turbo":
			pts = [Vector2(x0, y0), Vector2(20.0, hole)]
		"brake":
			pts = [Vector2(x0, y0), Vector2(158.0, y0), Vector2(34.0, y0 + 14.0)]
		"cat":
			pts = [Vector2(x0, y0), Vector2(172.0, y0), Vector2(146.0, y0 + (-84.0 if y0 > Rides.ARENA_CENTER_Y else 84.0))]
		"crash":
			pts = [Vector2(x0, y0), Vector2(float(r["ox"]), float(r["oy"]))]
		"drift":
			for i in range(15):
				pts.append(Vector2(x0 - 40.0 - float(i * 2) + cos(float(i) * 0.9) * 20.0, y0 + sin(float(i) * 0.9 * rd) * 20.0))
	if pts.size() < 2:
		return
	g.save()
	g.set_stroke(col)
	for pass_w in [[9.0, 0.13], [2.0, 0.4]]:
		g.global_alpha = pass_w[1]
		g.line_width = pass_w[0]
		g.begin_path()
		for i in range(pts.size()):
			if i == 0:
				g.move_to(pts[i].x, pts[i].y)
			else:
				g.line_to(pts[i].x, pts[i].y)
		g.stroke()
	g.global_alpha = 1.0
	g.line_width = 2.0
	var o: float = fposmod(now * 46.0, 17.0)
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var dv: Vector2 = pts[i] - a
		var seg_n: float = maxf(1.0, dv.length())
		var ang: float = atan2(dv.y, dv.x)
		while o < seg_n:
			g.save()
			g.translateXY(a.x + dv.x * o / seg_n, a.y + dv.y * o / seg_n)
			g.rotateRad(ang)
			g.begin_path()
			g.move_to(-3.0, -4.0)
			g.line_to(1.0, 0.0)
			g.line_to(-3.0, 4.0)
			g.stroke()
			g.restore()
			o += 17.0
		o -= seg_n
	if end_kind != "crash":
		var ep: Vector2 = pts[pts.size() - 1]
		var z: float = fposmod(now * 1.6, 1.0)
		g.global_alpha = 1.0 - z
		g.begin_path()
		g.arc(ep.x, ep.y, 3.0 + z * 9.0, 0.0, 6.2832)
		g.stroke()
		g.global_alpha = 1.0
		gfx.oval(ep.x, ep.y, 2.5, 2.5, 0.0, col)
	g.restore()


static func draw_always(renderer: PongArenaRenderer, flung: Dictionary, now: float) -> void:
	if flung.is_empty():
		return
	var g: Canvas2D = renderer.canvas
	# Cat rises toward the camera before spinning off the arena.
	var grow: float = 1.2 + 0.9 * sin(minf(1.0, float(flung["t"]) / 0.5) * PI)
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	g.translateXY(float(flung["x"]), float(flung["y"]))
	g.rotateRad(float(flung["rot"]))
	g.scaleXY(grow, grow)
	_kitty(renderer.gfx, 0.0, 0.0, now * 3.0)
	g.restore()


static func draw(
	fight: OverdriveFight,
	renderer: PongArenaRenderer,
	cabs: Array[Dictionary],
	ride: Dictionary,
	dust: Array[Dictionary],
	skid: Array[Dictionary],
	husks: Array[Dictionary],
	back_t: float,
	now: float
) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if ride.is_empty() and not cabs.is_empty():
		renderer.tell("UN SMASH LE DETRUIT RAREMENT", "#ffd34d")
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	if not ride.is_empty():
		_draw_track(fight, gfx, g, ride, now)
	for q in skid:
		g.save()
		g.translateXY(float(q["x"]), float(q["y"]))
		g.rotateRad(float(q["rot"]))
		g.global_alpha = minf(0.5, float(q["t"]) * 0.5)
		for m in [-7.0, 5.0]:
			gfx.rect(m, -3.0, 2.5, 6.0, "#000000")
		g.restore()
	g.global_alpha = 1.0
	for q in husks:
		var is_b: bool = bool(q["burn"])
		_cab(gfx, g, float(q["x"]), float(q["y"]), float(q["rot"]), now, {"a": clampf(float(q["t"]) * 2.2, 0.0, 1.0), "k": 1.15 if is_b else 1.25, "burn": is_b})
	var has_r: bool = not ride.is_empty()
	for c in cabs:
		if has_r and ride["c"] == c:
			var is_go: bool = bool(ride["go"])
			var hot: bool = is_go or float(ride["t"]) < 0.5
			var z: float = 1.0 + clampf(float(ride["age"]) * 3.0, 0.0, 1.0) * 0.35
			var jitter: float = sin(now * 60.0) * 0.9 if (hot and not is_go) else 0.0
			_cab(gfx, g, float(c["x"]) + jitter, float(c["y"]), float(ride["rot"]), now, {
				"k": z, "hot": hot, "ball": true,
				"look": clampf((fight.me - float(c["y"])) / 45.0, -1.0, 1.0),
				"stop": (not is_go) or (str(ride["end"]) == "brake" and float(c["x"]) < 175.0),
			})
			if not is_go and float(ride["age"]) > 0.35 and not (bool(ride["bonus"]) and float(ride["t"]) < Rides.LANDS):
				var dots: String = ".".repeat(1 + int(floor(now * 4.0)) % 3)
				gfx.mid("!" if hot else "HMM" + dots, float(c["x"]) + 4.0, float(c["y"]) - (40.0 if hot else 34.0), "#ff4f5e" if hot else "#ffffff", 2.0 if hot else 1.0)
			continue
		if has_r and bool(ride["go"]) and str(ride["end"]) == "crash" and ride["o"] == c:
			_cab(gfx, g, float(c["x"]), float(c["y"]), PI if float(c["y"]) > Rides.ARENA_CENTER_Y else 0.0, now, {"a": clampf(float(ride["u"]) * 8.0, 0.0, 1.0), "k": 1.2})
			continue
		if float(c["ko"]) > 0.0:
			continue
		var a: float = (1.0 - float(ride["age"]) * 5.0) if has_r else (-float(c["ko"]) / 0.35 if float(c["ko"]) > -0.35 else 1.0 - clampf(back_t / 0.4, 0.0, 1.0))
		_cab(gfx, g, float(c["x"]), float(c["y"]), 0.0 if float(c["v"]) > 0.0 else PI, now, {"a": clampf(a, 0.0, 1.0)})
	if has_r and bool(ride["bonus"]) and (bool(ride["go"]) or float(ride["t"]) < Rides.LANDS):
		var rc: Dictionary = ride["c"]
		var hx: float = float(rc["x"])
		var hy: float = float(rc["y"])
		_heart(gfx, g, hx, hy - 34.0, 1.5 + sin(now * 7.0) * 0.25)
		if bool(ride["go"]):
			for i in range(5):
				var u: float = fposmod(now * 0.7 + float(i) / 5.0, 1.0)
				_heart(gfx, g, hx + sin(float(i * 7) + u * 5.0) * 16.0, hy - 20.0 - u * 44.0, 0.8, 1.0 - u)
	for q in dust:
		g.global_alpha = minf(0.4, float(q["t"]) * 0.6)
		gfx.oval(float(q["x"]), float(q["y"]), float(q["r"]), float(q["r"]), 0.0, str(q["c"]))
	g.global_alpha = 1.0
	if has_r and not bool(ride["go"]):
		var rt: float = float(ride["t"])
		var sure: bool = rt < 0.5
		var at_idx: int = _lit_choice(ride)
		var rc: Dictionary = ride["c"]
		var box_y: float = 68.0 if float(rc["y"]) > Rides.ARENA_CENTER_Y else 172.0
		g.global_alpha = 0.9
		gfx.rect(24.0, box_y, 212.0, 32.0, "#0a0c18")
		g.global_alpha = 1.0
		for by in [box_y, box_y + 31.0]:
			gfx.rect(24.0, by, 212.0, 1.0, "#ffd34d")
		var is_b8: bool = bool(ride["bonus"]) and rt < Rides.LANDS
		var sc_i: int = int(ride["scene"])
		var head: String = "DECISION PRISE" if sure else ("DILEMME %d / 7 : %s" % [8 if is_b8 else sc_i + 1, "???" if is_b8 else str(Rides.SCENES[sc_i]["t"])])
		gfx.mid(head, 130.0, box_y + 4.0, "#ff4f5e" if sure else "#ffd34d")
		for k_i in range(2):
			var q_sel: bool = k_i == at_idx
			gfx.rect(28.0 + float(k_i) * 103.0, box_y + 14.0, 101.0, 13.0, ("#ff2f4f" if sure else "#ffd34d") if q_sel else "#1a2340")
			var rname: String = str(Rides.RIDE_INFO[str(ride["two"][k_i])]["n"])
			gfx.mid(rname, 78.5 + float(k_i) * 103.0, box_y + 18.0, "#0a0c18" if (q_sel and not sure) else ("#ffffff" if q_sel else ArcadeGfx.P["muted"]))
		if bool(ride["bonus"]) and rt < Rides.LANDS + 0.45:
			var u: float = clampf((Rides.LANDS + 0.45 - rt) / 0.45, 0.0, 1.0)
			var fy: float = 30.0 + (box_y + 13.0 - 30.0) * u * u
			g.save()
			g.translateXY(130.0, fy + 8.0)
			g.rotateRad((1.0 - u) * 0.5 - 0.035)
			gfx.rect(-105.0, -8.0, 210.0, 17.0, "#0a0c18")
			gfx.rect(-103.0, -7.0, 206.0, 15.0, "#ff2f4f" if sure else "#ff8ab0")
			gfx.mid(str(Rides.RIDE_INFO["marry"]["n"]), 0.0, -3.0, "#ffffff" if sure else "#0a0c18")
			g.restore()
	elif has_r and str(ride["end"]) == "update":
		var rc: Dictionary = ride["c"]
		var ux: float = float(rc["x"])
		var uy: float = float(rc["y"])
		gfx.rect(ux - 32.0, uy - 40.0, 64.0, 16.0, "#0a0c18")
		gfx.mid("MISE A JOUR : 99 %", ux, uy - 37.0, "#ffffff")
		gfx.rect(ux - 28.0, uy - 29.0, 56.0, 3.0, "#1a2340")
		gfx.rect(ux - 28.0, uy - 29.0, 54.0 if fposmod(now * 6.0, 2.0) < 1.0 else 55.0, 3.0, ArcadeGfx.P["ok"])
	g.restore()
