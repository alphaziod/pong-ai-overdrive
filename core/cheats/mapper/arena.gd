extends RefCounted

# Pre-cached darkened Color pairs per hex skin tint so dense stream rendering allocates zero Strings per frame.
static var _disc_tint_cache: Dictionary = {}
static var _circle_tint_cache: Dictionary = {}
static var _border_color_cache: Color = Color(0.352941, 0.411765, 0.517647, 1.0)
static var _border_color_key: String = ""

static func skin_pic(engine, gfx: ArcadeGfx, g: Canvas2D, key: String, at_x: float, y: float, w: float, tint: Variant = null, rot: float = 0.0) -> void:
	var x: float = engine.px(at_x)
	var tex: Texture2D = gfx.get_img("osu-" + key)
	if tex == null or tex.get_width() <= 0:
		return
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	g.image_smoothing = true
	if absf(rot) > 1e-5:
		g.save()
		g.translateXY(x, y)
		g.rotateRad(rot)
		g.draw_image_tinted(tex, -w * 0.5, -h * 0.5, w, h, tint)
		g.restore()
	else:
		g.draw_image_tinted(tex, x - w * 0.5, y - h * 0.5, w, h, tint)
	g.image_smoothing = false

static func draw_body(engine, g: Canvas2D, p: Dictionary, grow: float, alpha: float) -> void:
	if _border_color_key != engine.SKIN_BORDER:
		_border_color_key = engine.SKIN_BORDER
		_border_color_cache = Color.from_string(engine.SKIN_BORDER, Color.WHITE)
	var complete := grow >= float(p.L)
	if complete and p.has("body_gpu") and p.body_wide == engine._wide:
		g.global_alpha = alpha
		g.slider_body(p.body_gpu, engine.radius * 2.0, _border_color_cache, int(p.body_count))
		g.global_alpha = 1.0
		return
	var P: Array = p["P"]
	var pts := PackedVector2Array()
	for pt in P:
		if float(pt[2]) < grow:
			pts.append(Vector2(engine.px(float(pt[0])), float(pt[1])))
	var tip: Vector2 = engine._at_path(p, grow)
	pts.append(Vector2(engine.px(tip.x), tip.y))
	if pts.size() < 2:
		pts.append(pts[0] + Vector2(0.01, 0.0))
	if complete:
		var few := Canvas2D.slider_points(pts)
		p.body = few
		p.body_count = few.size()
		if few.size() < 64:
			var padded := few.duplicate()
			padded.resize(64)
			p.body_gpu = padded
		else:
			p.body_gpu = few
		p.body_wide = engine._wide
		g.global_alpha = alpha
		g.slider_body(p.body_gpu, engine.radius * 2.0, _border_color_cache, int(p.body_count))
		g.global_alpha = 1.0
		return
	g.global_alpha = alpha
	g.slider_body(pts, engine.radius * 2.0, _border_color_cache)
	g.global_alpha = 1.0

# The follow points of HIS skin (owner: never drawn by us), with the timing of osu!: one every 32 units of the map, on its way
# 0.8 s before the cursor passes there. His picture is empty for the first 0.4 s, then a thin line that fades behind.
static func follow_points(engine, gfx: ArcadeGfx, g: Canvas2D, a: Vector2, z: Vector2, from_t: float, to_t: float) -> void:
	var tex: Texture2D = gfx.get_img("osu-point")
	if tex == null:
		return
	var one: float = engine.radius / 36.48
	var way: Vector2 = z - a
	var dist: float = way.length()
	var w: float = 128.0 / 73.0 * 36.5 * one * 1.14
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	var d: float = 48.0 * one
	g.image_smoothing = true
	while d < dist - 32.0 * one:
		var left: float = lerpf(from_t, to_t, d / dist)
		if left < 0.4 and left > -0.2:
			var at: Vector2 = a + way * (d / dist)
			g.save()
			g.translateXY(at.x, at.y)
			g.rotateRad(way.angle())
			g.global_alpha = clampf(1.0 + left / 0.4, 0.0, 1.0)
			g.draw_image_tinted(tex, -w * 0.5, -h * 0.5, w, h, null)
			g.restore()
		d += 32.0 * one
	g.image_smoothing = false
	g.global_alpha = 1.0

static func draw_circle(engine, gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, num: int, col: String, alpha: float, z: float = 1.0, kind: String = "") -> void:
	var w: float = engine.radius * 2.0 * z
	g.global_alpha = alpha
	# Intentional (owner): pure saturated skin colors, as-is everywhere (no desaturation or color changes outside Kiai).
	var disc_col: Color
	var body_col: Color
	if _disc_tint_cache.has(col):
		disc_col = _disc_tint_cache[col]
		body_col = _circle_tint_cache[col]
	else:
		var tint: Color = Color.from_string(col, Color.WHITE)
		disc_col = tint.darkened(0.62)
		body_col = tint.darkened(0.3)
		_disc_tint_cache[col] = disc_col
		_circle_tint_cache[col] = body_col
	g.disc(engine.px(x), y, w * 0.49, disc_col)
	skin_pic(engine, gfx, g, kind + "circle", x, y, w, body_col)
	skin_pic(engine, gfx, g, ("s" if not kind.is_empty() else "") + "over", x, y, w, engine.SOFT)
	if num > 0:
		skin_pic(engine, gfx, g, "n%d" % num, x, y, w * 0.34)

static func reverse_arrow(engine, gfx: ArcadeGfx, g: Canvas2D, points: Array, c: float, alpha: float, at_head := false) -> void:
	var tip: Array = points[0] if at_head else points[-1]
	var direction := Vector2.ZERO
	for i in range(1, points.size()):
		var pt: Array = points[i] if at_head else points[-1 - i]
		direction = Vector2((pt[0] - tip[0]) * engine._wide, pt[1] - tip[1])
		if direction.length_squared() >= 36.0:
			break
	var beat := fposmod((c - engine.G) / engine.B, 1.0)
	g.global_alpha = alpha
	skin_pic(engine, gfx, g, "arrow", tip[0], tip[1], engine.radius * 1.5 * (1.3 - 0.3 * beat), null, direction.angle())
	g.global_alpha = 1.0

# The objects of a run, the first one on top. "ring" draws the circle that closes: only on what the player clicks.
static func draw_run(engine, gfx: ArcadeGfx, g: Canvas2D, run: Dictionary, c: float, pre: float, ring: Callable) -> void:
	var R_arr: Array = run.R
	for i in range(1, R_arr.size()):
		var ra: Dictionary = R_arr[i - 1]
		var rz: Dictionary = R_arr[i]
		var ax: float = float(ra["x"])
		var ay: float = float(ra["y"])
		var at_t: float = float(ra["T"])
		if ra.has("slide"):
			at_t += float(ra["slide"].get("shown", ra["slide"]["for"]))
			if int(ra["slide"]["times"]) % 2 == 1:
				var end_pt: Array = ra["slide"]["P"][-1]
				ax = float(end_pt[0])
				ay = float(end_pt[1])
		follow_points(engine, gfx, g, Vector2(engine.px(ax), ay), Vector2(engine.px(float(rz["x"])), float(rz["y"])), at_t - c, float(rz["T"]) - c)
	for i in range(R_arr.size() - 1, -1, -1):
		var rn: Dictionary = R_arr[i]
		var r_left: float = float(rn["T"]) - c
		if rn.has("slide") and r_left < pre and c < float(rn["T"]) + float(rn["slide"].get("shown", rn["slide"]["for"])): # a jump slider is a slider
			var sl: Dictionary = rn["slide"]
			var sl_a: float = clampf((pre - r_left) / 0.08, 0.0, 1.0)
			draw_body(engine, g, sl, float(sl["L"]), sl_a)
			var times_n: int = int(sl["times"])
			if times_n > 1:
				var sP: Array = sl["P"]
				var sdur: float = maxf(1e-4, float(sl.get("shown", sl["for"])))
				var span_cur: int = 0 if c < float(rn["T"]) else mini(times_n - 1, int(floor(clampf((c - float(rn["T"])) / sdur, 0.0, 0.9999) * float(times_n))))
				var rem_reps: int = times_n - 1 - span_cur
				if rem_reps >= (1 if span_cur % 2 == 0 else 2):
					reverse_arrow(engine, gfx, g, sP, c, sl_a)
				if times_n >= 3 and rem_reps >= (1 if span_cur % 2 == 1 else 2):
					reverse_arrow(engine, gfx, g, sP, c, sl_a, true)
		var instant := rn.has("show_on_contact")
		if bool(rn["done"]) or float(rn["hit"]) >= 0.0 or (r_left > pre and not instant):
			continue
		var is_bad: bool = bool(rn["bad"])
		var ca: float = 1.0 if instant and not is_bad else clampf((pre - r_left) / (pre * 0.35), 0.0, 0.5 if is_bad else 1.0)
		draw_circle(engine, gfx, g, float(rn["x"]), float(rn["y"]), int(rn["n"]), "#5a6070" if is_bad else str(rn["c"]), ca)
		if not is_bad and ring.is_valid():
			ring.call(float(rn["x"]), float(rn["y"]), r_left, str(rn["c"]), instant)

static func draw(engine, s: OverdriveFight, r: PongArenaRenderer, _now: float) -> void:
	if engine.osu.is_empty() or engine.is_rx_active():
		return
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var spread: bool = r._in_field
	r.field_off()
	engine._wide = PongArenaRenderer.WIDE if spread else 1.0
	g.solid = false # a slider is not a wall of light: with LUMIERE MAX it threw a huge shadow
	var pre: float = engine.ar_pre()
	var c: float = engine.clock_time(s)
	var tc: float = engine.turn_time(c)
	var t_song: float = tc - engine.LAG
	var kiai: bool = engine.is_kiai_song(t_song)
	var onset: float = engine.kiai_onset_song(t_song)
	var dt_v: float = clampf(_now - engine._kiai_prev_now, 0.0, 0.05) if engine._kiai_prev_now >= 0.0 else 0.016
	engine._kiai_prev_now = _now
	var k_rate: float = 28.0 if kiai else 7.5
	engine._kiai_env = lerpf(engine._kiai_env, 1.0 if kiai else 0.0, 1.0 - exp(-dt_v * k_rate))
	engine.radius = engine.BIG if (not engine.s20.is_empty() or engine.behavior.use_chart_cs) else engine.R_NORMAL
	g.save()
	g.begin_path()
	if engine.s20.is_empty() and not engine.behavior.use_chart_cs:
		g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	else:
		g.rect_path(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, 256.0)
		g.begin_playfield_clip()
	g.clip()
	if engine._kiai_env > 0.02:
		var u: float = fposmod((c - engine.G) / maxf(0.1, engine.B), 1.0)
		var pulse: float = pow(1.0 - u, 1.75)
		var beat_n: int = floori((c - engine.G) / maxf(0.1, engine.B))
		var env: float = engine._kiai_env
		var main_col: String = ("#00eeff" if beat_n % 2 == 0 else "#ff66ab") if s.extra_rush else "#ff66ab"
		var accent_col: String = ("#ff66ab" if beat_n % 2 == 0 else "#00eeff") if s.extra_rush else "#ffd1e6"
		gfx.light(func() -> void:
			# Layered beat-synced top & bottom Kiai neon curtains + softened onset flash
			var cur_a: float = env * (0.24 + 0.62 * pulse + 0.18 * onset)
			for i in range(9):
				var fall: float = pow(float(9 - i) / 9.0, 1.55)
				g.global_alpha = minf(0.15, cur_a * 0.08 * fall)
				var col_i: String = accent_col if i < 2 else main_col
				gfx.rect(-ArcadeGfx.SIDE, 46.0 + float(i * 4), ArcadeGfx.WW, 4.0, col_i)
				gfx.rect(-ArcadeGfx.SIDE, 242.0 - float(i * 4), ArcadeGfx.WW, 4.0, col_i)
			# Crisp border rim lines pulsing gently on every Kiai beat
			g.global_alpha = minf(0.46, env * (0.18 + 0.28 * pulse + 0.16 * onset))
			gfx.rect(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 1.5, accent_col)
			gfx.rect(-ArcadeGfx.SIDE, 244.5, ArcadeGfx.WW, 1.5, accent_col)
			# Far left/right outer wing glow (strictly outside the playfield so notes stay 100% readable)
			for i in range(5):
				var wf: float = float(5 - i) / 5.0
				g.global_alpha = minf(0.11, cur_a * 0.055 * wf)
				gfx.rect(-ArcadeGfx.SIDE + float(i * 5), 48.0, 5.0, 196.0, main_col)
				gfx.rect(ArcadeGfx.W + ArcadeGfx.SIDE - float((i + 1) * 5), 48.0, 5.0, 196.0, main_col)
			# Subtle osu! Kiai starlight sparkles drifting along the outer top & bottom margins
			for k_i in range(14):
				var ph: float = fposmod(_now * (0.55 + float(k_i % 3) * 0.22) + float(k_i) * 0.37, 1.0)
				var sx: float = -ArcadeGfx.SIDE + 18.0 + fposmod(float(k_i) * 41.7 + float(beat_n / 4) * 19.0, ArcadeGfx.WW - 36.0)
				var top_side: bool = k_i % 2 == 0
				var sy: float = (48.0 + ph * 16.0) if top_side else (243.0 - ph * 16.0)
				var sa: float = sin(ph * PI) * env * (0.30 + 0.40 * pulse)
				g.global_alpha = minf(0.52, sa)
				var sz: float = 1.4 + pulse * 0.9
				var sc: String = "#ffffff" if k_i % 3 == 0 else accent_col
				gfx.rect(sx - sz, sy - 0.5, sz * 2.0, 1.0, sc)
				gfx.rect(sx - 0.5, sy - sz, 1.0, sz * 2.0, sc)
		)
		g.global_alpha = 1.0
	var br: Dictionary = engine._break_at(c)
	if not br.is_empty() and s.intro <= 0.0 and not s.over:
		var left_s: float = float(br["left"])
		var u_br: float = float(br["u"])
		var fade: float = minf(clampf((tc - float(br["from"])) / 0.35, 0.0, 1.0), clampf(left_s / 0.4, 0.0, 1.0))
		if fade > 0.01:
			engine._wide = 1.0
			g.global_alpha = 0.22 * fade
			var bar_w: float = 110.0 * (1.0 - u_br)
			gfx.rect(200.0 - bar_w * 0.5, 160.0, bar_w, 2.0, "#ffffff")
			g.global_alpha = 0.28 * fade
			gfx.mid("PAUSE", 200.0, 128.0, "#c8bbd4", 1.0)
			if left_s > 0.35:
				gfx.mid("%d" % ceili(left_s), 200.0, 141.0, "#ffffff", 2.0)
				g.set_stroke("#ffffff")
				g.line_width = 1.6
				for side in [-1.0, 1.0]:
					g.begin_path()
					g.move_to(200.0 + side * 24.0, 142.0)
					g.line_to(200.0 + side * 30.0, 147.0)
					g.line_to(200.0 + side * 24.0, 152.0)
					g.stroke()
				g.line_width = 1.0
			engine._wide = PongArenaRenderer.WIDE if spread else 1.0
			g.global_alpha = 1.0
	var draw_ring := func(rx_x: float, rx_y: float, rt: float, col: String, instant: bool = false) -> void:
		if rt <= 0.0:
			return
		g.global_alpha = 0.75 if instant else clampf((pre - rt) / (pre * 0.4), 0.0, 0.75)
		skin_pic(engine, gfx, g, "ring", rx_x, rx_y, engine.radius * 2.0 * (1.0 + 3.0 * clampf(rt / pre, 0.0, 1.0)), col)
	var has_rail: bool = false
	var show_hold := false
	for b in s.balls:
		var p_val: Variant = b.meta.get("mapper_path", null)
		var q_val: Variant = b.meta.get("mapper_rail", null)
		if p_val is Dictionary:
			var p: Dictionary = p_val
			var a: float = clampf(float(p["age"]) * 7.0, 0.0, 1.0)
			var grow: float = float(p["L"]) # Intentional (owner): the whole way is seen at once, to know where it goes
			var P: Array = p["P"]
			var end_pt: Array = P[P.size() - 1]
			var ex: float = float(end_pt[0])
			var ey: float = float(end_pt[1])
			if p.has("chain"): # he plays it: no ring to click
				draw_run(engine, gfx, g, p, c, pre, Callable())
			else:
				draw_body(engine, g, p, grow, a)
				# The first turn looks identical whether or not a bonus traversal follows.
				if (p.rev or p.get("trips", 1) > 1) and p.get("leg", 0) == 0:
					reverse_arrow(engine, gfx, g, P, c, a)
			if p.has("chain") and not p.R[-1].has("slide") and engine._told(s, p, c):
				var th: float = atan2(float(p["vy"]), float(p["vx"]) * engine._wide)
				var ax: float = ex
				var ay: float = ey
				g.save()
				g.translateXY(engine.px(ax), ay)
				g.rotateRad(th)
				var mine: int = int(p["mine"])
				g.set_line_dash([3.0, 5.0])
				g.line_width = 1.4 + 0.9 * float(mine)
				g.set_stroke(engine.MINE_COL[mine])
				g.global_alpha = 0.6 * a
				g.begin_path()
				g.move_to(engine.radius + 3.0, 0.0)
				g.line_to(engine.radius + 28.0, 0.0)
				g.stroke()
				g.set_line_dash([])
				g.line_width = 2.0 + 1.2 * float(mine)
				g.global_alpha = 0.85 * a
				g.begin_path()
				g.move_to(engine.radius + 28.0, -4.0)
				g.line_to(engine.radius + 33.0, 0.0)
				g.line_to(engine.radius + 28.0, 4.0)
				g.stroke()
				g.restore()
			if p.has("chain"):
				pass
			elif not bool(p["on"]):
				var head: Dictionary = p["head"]
				if float(head["hit"]) < 0.0:
					var bad: bool = bool(head["bad"])
					draw_circle(engine, gfx, g, float(P[0][0]), float(P[0][1]), int(p["n"]), "#5a6070" if bad else str(p["c"]), a * (0.5 if bad else 1.0), 1.0, "s")
					if p.rev and not bad:
						draw_ring.call(float(P[0][0]), float(P[0][1]), float(p["T0"]) - c, str(p["c"]))
			else:
				var bp_s: Vector2 = engine.ball_court_at(b, c)
				g.global_alpha = 1.0
				skin_pic(engine, gfx, g, "follow", bp_s.x, bp_s.y, engine.radius * 3.3, engine.SOFT)
				skin_pic(engine, gfx, g, "ball", bp_s.x, bp_s.y, engine.radius * 4.0, engine.SOFT)
		if q_val is Dictionary:
			has_rail = true
			draw_run(engine, gfx, g, q_val, c, pre, draw_ring)
			if q_val.has("chart"):
				var bp_q: Vector2 = engine.ball_court_at(b, c)
				for note in q_val.R:
					if not note.has("hold_until") or note.done or note.T - c > pre:
						continue
					show_hold = true
					if note.has("hold_key") and c >= note.T and not note.get("short_hold", false):
						skin_pic(engine, gfx, g, "follow", bp_q.x, bp_q.y, engine.radius * 3.3, engine.SOFT)
						var h_prog: float = clampf((c - float(note.T)) / maxf(0.05, float(note.slide["for"])), 0.0, 1.0)
						g.global_alpha = 0.88
						g.set_stroke("#00eeff" if h_prog < 0.85 else "#ffd23f")
						g.line_width = 2.4
						g.begin_path()
						g.arc(engine.px(bp_q.x), bp_q.y, engine.radius * 1.35, -PI * 0.5, -PI * 0.5 + TAU * h_prog)
						g.stroke()
						g.line_width = 1.0
						g.global_alpha = 1.0
						break
		if (p_val is Dictionary or q_val is Dictionary) and not engine.draws_ball(s):
			var bp_o: Vector2 = engine.ball_court_at(b, c)
			g.global_alpha = 1.0
			gfx.oval(engine.px(bp_o.x), bp_o.y, 5.4, 5.4, 0.0, ArcadeGfx.P["sun"] if b.fire != 0 else ArcadeGfx.N["cy"])
			gfx.oval(engine.px(bp_o.x), bp_o.y, 3.6, 3.6, 0.0, "#ffffff")
	for pop in engine.osu["pops"]:
		var pa: float = float(pop["a"])
		var u_p: float = pa / 0.7
		var pk: String = str(pop["t"])
		if pk == "hit":
			var k_h: float = clampf(pa / 0.24, 0.0, 1.0)
			if k_h < 1.0:
				draw_circle(engine, gfx, g, float(pop["x"]), float(pop["y"]), 0, str(pop["c"]), 0.6 * (1.0 - k_h), 1.0 + k_h * 0.45)
		else:
			g.global_alpha = 1.0 - u_p * u_p
			if pk == "miss":
				skin_pic(engine, gfx, g, "miss", float(pop["x"]) + 12.0, float(pop["y"]) + u_p * u_p * 24.0, 96.0, null, u_p * 0.2)
			else:
				skin_pic(engine, gfx, g, "100", float(pop["x"]) + 5.0, float(pop["y"]) - u_p * 8.0, 62.0)
	engine.S20Visuals.draw_s20_sparks(engine, gfx, g, false)
	g.global_alpha = 1.0
	var combo_val: int = int(engine.osu.get("combo", 0))
	engine._wide = 1.0
	if combo_val > 0:
		var combo_str: String = "%dx" % combo_val
		var c_pop: float = float(engine.osu.get("combo_pop", 0.0))
		var ch: float = 22.0 * (1.0 + 0.18 * c_pop)
		var cx: float = 36.0
		for i in range(combo_str.length()):
			var d_ch: String = combo_str[i]
			var tex: Texture2D = gfx.get_img("osu-c" + d_ch)
			var cw: float = ch * float(tex.get_width()) / float(tex.get_height()) if (tex != null and tex.get_height() > 0) else 12.0
			skin_pic(engine, gfx, g, "c" + d_ch, cx + cw * 0.5, 212.0 - (ch - 22.0) * 0.35, cw)
			cx += cw * 0.86
	if not engine.s20.is_empty() or engine.behavior.use_chart_cs:
		engine.S20Visuals.draw_ur_bar(engine, gfx, g, 240.0 if not engine.s20.is_empty() else 222.0)
		g.end_playfield_clip()
	g.restore()
	g.global_alpha = 1.0
	g.solid = true
	if spread:
		r.field_on()
	var ot: float = float(engine.osu.get("t", 0.0))
	if s.b01_hide_ball:
		pass
	elif show_hold and ot < 14.0:
		r.tell("MAINTIENS ET SUIS LE SLIDER", "#ff66ab")
	elif ot < 2.4:
		r.tell("MAP GENEREE EN 4 S (COPIEE SUR %s)" % str(engine.osu.get("by", MapPack.info()["mapper"])).to_upper(), "#ff66ab")
	elif ot < 14.0 and has_rail:
		r.tell("ESPACE QUAND LE CERCLE SE FERME", "#ff66ab")

static func draw_post_always(engine, s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var tp_stop: float = float(engine.mods["tape"].get("stop", engine.TAPE_STOP)) if engine.mods.has("tape") else engine.TAPE_STOP
	if engine._tape_t() >= tp_stop:
		if engine.s20.is_empty() or engine.is_manual_song():
			engine.pointer_seen = now
		else:
			engine.pointer_seen = -1.0
		engine.TransitionView.draw_tape(engine, s, r, gfx, g, r.skin_canvas(), now)
		return
	if not engine.rx.is_empty():
		engine.pointer_seen = now
		engine.RelaxView.draw_rx(engine, s, gfx, g, r.skin_canvas(), r.game == null or r.game.save.fx_pulse)
		engine.S20Visuals.draw_s20_shift_echo(engine, s, gfx, g)
		return
	if engine.mods.has("back") and engine.s20.is_empty():
		# The handoff owns the only cursor until the physical serve takes over.
		engine.pointer_seen = -1.0
		engine._wide = 1.0
		var u: float = clampf(engine.mods.back / engine.BACK_FOR, 0.0, 1.0)
		engine._draw_back(gfx, g, u, int(now * 14.0))
		if not engine.mods.has("detach_from"):
			engine.mods.detach_from = engine.aim_at(s)
		var dest := r.ball_draw_pos(s.balls[0]) if not s.balls.is_empty() else Vector2(200.0, 146.0)
		engine.TransitionView.detach_cursor(engine, gfx, r.skin_canvas(), engine.mods.detach_from, dest, u)
		return
	if now >= engine.pointer_seen and now < engine.pointer_seen + BuiltCursor.BREAK and engine.pointer_seen >= 0.0:
		draw_pointer(engine, s, gfx, r.skin_canvas(), minf(0.99, 1.0 - (now - engine.pointer_seen) / BuiltCursor.BREAK))
		g.global_alpha = 1.0
	if engine.draws_ball(s) and s.pause_left <= 0.0 and not s.b01_hide_ball:
		engine._wide = 1.0
		if s.hold <= 0.0 or fposmod(now * 8.0, 2.0) < 1.0:
			var c_draw: float = engine.clock_time(s)
			for b in s.balls:
				var head_pos: Vector2
				if b.meta.has("mapper_rail") or b.meta.has("mapper_path"):
					var cp_b: Vector2 = engine.ball_court_at(b, c_draw)
					head_pos = r.at(cp_b.x, cp_b.y)
				else:
					head_pos = r.ball_draw_pos(b)
				var pts: Array[Vector2] = [head_pos]
				for q in b.trail:
					pts.append(r.at(q.x, q.y))
				draw_cursor(engine, gfx, r.skin_canvas(), pts, g if b.fire != 0 else null)
		for f in s.fakes.items: # a fake has to look the same (standardized on skin_canvas!)
			var fp: Vector2 = r.fake_draw_pos(f)
			draw_cursor(engine, gfx, r.skin_canvas(), [fp, fp - Vector2(float(f["vx"]) * PongArenaRenderer.WIDE, float(f["vy"])) * 0.12], g if int(f["fire"]) != 0 else null)
	if engine._tape_t() >= 0.0:
		engine.TransitionView.draw_stop(engine, gfx, g)
	if not engine.s20.is_empty():
		var until: float = engine.next_section() - float(engine.s20.time)
		# River-to-sea Pong handoff: the SAME standardized cursor that detached from the player's hand now sits at (200, 146)
		# on skin_canvas(), charging with a tightening ring across s20.stop + mods.back until _s20_serve(s) launches it!
		if engine.s20.stop > 0.0 or engine.mods.has("back"):
			var is_fin_prep: bool = int(engine.s20.get("next", 0)) >= engine.S20_RX.size()
			var prep_col: String = "#ffd23f" if is_fin_prep else "#00eeff"
			var total_prep: float = engine.S20_STOP + engine.S20_BUILD
			var elapsed_prep: float = (engine.S20_STOP - float(engine.s20.stop)) if engine.s20.stop > 0.0 else (engine.S20_STOP + float(engine.mods["back"]))
			var charge_u: float = clampf(elapsed_prep / maxf(0.01, total_prep), 0.0, 1.0)
			var prep_a: float = clampf(1.0 - charge_u * 1.15, 0.0, 1.0)
			if prep_a > 0.01:
				g.global_alpha = prep_a * 0.85
				gfx.mid("FINALE" if is_fin_prep else "PONG", 200.0, 52.0, prep_col, 2.0, "#000000")
			# Tightening lock-on energy ring behind the standardized osu! cursor ball at exact serve center (200, 146)
			var ring_r: float = lerpf(28.0, 7.0, charge_u * charge_u)
			g.global_alpha = 0.16 + 0.28 * charge_u
			g.disc(200.0, 146.0, lerpf(11.0, 15.0, charge_u), prep_col)
			g.global_alpha = 0.55 + 0.40 * charge_u
			g.set_stroke("#ffffff" if charge_u > 0.78 else prep_col)
			g.line_width = lerpf(1.4, 2.4, charge_u)
			g.begin_path()
			g.arc(200.0, 146.0, ring_r, 0.0, TAU)
			g.stroke()
			g.line_width = 1.0
			g.global_alpha = 1.0
			# Single standardized osu! cursor on skin_canvas() (exact same canvas & size as _s20_serve -> zero swap/flash!)
			var skin_c: Canvas2D = r.skin_canvas()
			var cur_tex_p: Texture2D = gfx.get_img("osu-cursor")
			if cur_tex_p != null:
				skin_c.image_smoothing = true
				skin_c.global_alpha = 1.0
				skin_c.draw_image(cur_tex_p, 200.0 - engine.STD_CURSOR_W * 0.5, 146.0 - engine.STD_CURSOR_W * 0.5, engine.STD_CURSOR_W, engine.STD_CURSOR_W)
				skin_c.image_smoothing = false
		elif engine.s20.has("finish"):
			# Soft golden victory halo expanding gently as the final ball settles into the center!
			var fin_d: Dictionary = engine.s20["finish"]
			var ph_f: String = str(fin_d.get("phase", ""))
			if ph_f == "center" or ph_f == "hold":
				var fin_k: float = clampf(float(fin_d.get("t", 0.0)) / (float(fin_d.duration) if ph_f == "center" else 0.60), 0.0, 1.0)
				var halo_r: float = lerpf(16.0, 42.0, fin_k) if ph_f == "center" else lerpf(42.0, 78.0, fin_k)
				g.global_alpha = (0.35 if ph_f == "center" else 0.50 * (1.0 - fin_k * 0.4))
				g.set_stroke("#ffd23f")
				g.line_width = 2.0
				g.begin_path()
				g.arc(engine.S20_OUTRO_AT.x, engine.S20_OUTRO_AT.y, halo_r, 0.0, TAU)
				g.stroke()
				g.line_width = 1.0
				g.global_alpha = 1.0
		if until < engine.S20_RX_WARNING and until > engine.S20_LEAD:
			var warn_span: float = maxf(0.1, engine.S20_RX_WARNING - engine.S20_LEAD)
			var warn_u: float = clampf((engine.S20_RX_WARNING - until) / warn_span, 0.0, 1.0)
			if until < engine.S20_LEAD + engine.S20_BRAKE:
				# Gentle progressive pre-dim matching frame 0 of the incoming transition (zero brightness snap).
				var pre_dim: float = 1.0 - smoothstep(engine.S20_LEAD, engine.S20_LEAD + engine.S20_BRAKE, until)
				g.global_alpha = pre_dim * 0.14
				gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
				g.global_alpha = 1.0
			var prompt_a: float = sin(warn_u * PI)
			if prompt_a > 0.02:
				g.global_alpha = prompt_a * 0.92
				engine.S20Visuals.s20_prompt(engine, gfx, engine.s20.manual, 55.0 - (1.0 - prompt_a) * 5.0)
				g.global_alpha = 1.0
		engine.S20Visuals.draw_s20_shift_echo(engine, s, gfx, g)

# Intentional (owner): the pictures of his skin as they are, never tinted. The fire of a mine burns behind them.
static func draw_cursor(engine, gfx: ArcadeGfx, g: Canvas2D, pts: Array, fire: Canvas2D, long: float = 80.0, w: float = -1.0) -> void:
	if w < 0: w = engine.CURSOR_W
	var most: float = 130.0 if fire != null else long
	var d: float = 0.0
	var dots: Array[Vector3] = []
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var z: Vector2 = pts[i]
		var leg: float = a.distance_to(z)
		var u: float = 0.0
		while u < leg and d < most:
			var at: Vector2 = a.lerp(z, u / leg)
			dots.append(Vector3(at.x, at.y, d))
			u += 4.0
			d += 4.0
	for i in range(dots.size() - 1, -1, -1):
		if fire != null:
			fire.global_alpha = 0.7 * (1.0 - dots[i].z / most)
			gfx.oval(engine.px(dots[i].x), dots[i].y, 8.5 * (1.0 - 0.6 * dots[i].z / most), 8.5 * (1.0 - 0.6 * dots[i].z / most), 0.0, "#ff6a2a")
		if dots[i].z < long:
			g.global_alpha = 0.55 * (1.0 - dots[i].z / long)
			skin_pic(engine, gfx, g, "trail", dots[i].x, dots[i].y, w)
	if fire != null:
		fire.global_alpha = 1.0
	g.global_alpha = 1.0
	if engine.rx.is_empty(): # RX draws its live pointer once, above this trail.
		skin_pic(engine, gfx, g, "cursor", pts[0].x, pts[0].y, w)

# A number in the font of his skin.
static func skin_text(_engine, gfx: ArcadeGfx, g: Canvas2D, text: String, x: float, y: float, h: float, to_left: bool = false) -> void:
	var keys: Array[String] = []
	var wide: float = 0.0
	for ch in text:
		keys.append("osu-s" + ({"%": "pct", ".": "dot"}.get(ch, ch) as String))
	for key in keys:
		var tex: Texture2D = gfx.get_img(key)
		wide += h * (float(tex.get_width()) / float(tex.get_height()) - 0.2) if tex != null else 0.0
	var at: float = x - wide if to_left else x
	g.image_smoothing = true
	for key in keys:
		var tex: Texture2D = gfx.get_img(key)
		if tex != null:
			var w: float = h * float(tex.get_width()) / float(tex.get_height())
			g.draw_image(tex, at, y, w, h)
			at += w - h * 0.2 # ComboOverlap of the skin
	g.image_smoothing = false

static func draw_pointer(engine, s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, k: float) -> void:
	BuiltCursor.draw(gfx, g, gfx.get_img("osu-cursor"), engine.aim_at(s).x, s.cur_pos.y, engine.RX_CURSOR_W, k)
