extends RefCounted

# Draws Note #1 being physically carved/born out of the transition river using the exact same osu! skin primitives as _draw_rx,
# guaranteeing zero pixel, texture, color, or velocity discontinuity on the gameplay handoff frame.
static func draw_s20_river_note(engine, gfx: ArcadeGfx, g: Canvas2D, n0: Dictionary, body_u: float, head_a: float, ring_w: float, ring_a: float, ring_pos: Vector2 = Vector2(-9999.0, -9999.0)) -> void:
	if n0.is_empty():
		return
	engine._wide = 1.0
	engine.radius = (54.4 - 4.48 * engine.S20_CS) * engine.OSU
	var col_s: String = str(n0.get("c", engine.SKIN_COLS[1]))
	if n0.has("P") and body_u > 0.005:
		var total_l: float = float(n0["L"])
		var grow_l: float = total_l * clampf(body_u, 0.0, 1.0)
		var body_a: float = clampf(body_u * 1.45, 0.0, 1.0)
		engine.Arena.draw_body(engine, g, n0, grow_l, body_a)
		var ticks: Array = n0.get("ticks", [])
		var span_dur: float = maxf(1e-4, (float(n0["z"]) - float(n0["T"])) / float(maxi(1, int(n0["times"]))))
		for ti_k in range(int(n0.get("tick_i", 0)), ticks.size()):
			var t_dot: float = float(ticks[ti_k])
			var tp_dot: Vector2 = engine.rx_point(n0, t_dot)
			var u_span: float = clampf((t_dot - float(n0["T"])) / span_dur, 0.0, 2.0)
			var dist_frac: float = (2.0 - u_span) if u_span > 1.0 else u_span
			var tk_a: float = clampf((body_u - dist_frac * 0.82) / 0.18, 0.0, 1.0)
			if tk_a > 0.01:
				g.global_alpha = head_a * tk_a * 0.75
				g.disc(tp_dot.x, tp_dot.y, maxf(1.8, engine.radius * 0.11), "#ffffff")
		if int(n0.get("times", 1)) > 1:
			var P_arr: Array = n0["P"]
			if P_arr.size() >= 2:
				var arr_a: float = smoothstep(0.80, 1.0, body_u) * head_a
				if arr_a > 0.01:
					var pz: Array = P_arr[P_arr.size() - 1]
					var pw: Array = P_arr[P_arr.size() - 2]
					g.global_alpha = arr_a
					engine.Arena.skin_pic(engine, gfx, g, "arrow", float(pz[0]), float(pz[1]), engine.radius * 1.5, null, atan2(float(pw[1]) - float(pz[1]), float(pw[0]) - float(pz[0])))
		if body_u < 0.995:
			var tip_p: Vector2 = engine._at_path(n0, grow_l)
			var spark_a: float = sin(clampf(body_u, 0.0, 1.0) * PI)
			g.global_alpha = 0.34 * spark_a
			g.disc(tip_p.x, tip_p.y, engine.radius * 0.78, col_s)
			g.global_alpha = 0.92 * spark_a
			gfx.oval(tip_p.x, tip_p.y, 4.6, 4.6, 0.0, "#ffffff")
	if head_a > 0.005:
		engine.Arena.draw_circle(engine, gfx, g, float(n0["x"]), float(n0["y"]), int(n0.get("n", 1)), col_s, head_a, 1.0, "s" if n0.has("P") else "")
	if ring_a > 0.005 and ring_w > 1.0:
		var rx_p: float = ring_pos.x if ring_pos.x > -9000.0 else float(n0["x"])
		var ry_p: float = ring_pos.y if ring_pos.x > -9000.0 else float(n0["y"])
		g.global_alpha = ring_a
		engine.Arena.skin_pic(engine, gfx, g, "ring", rx_p, ry_p, ring_w, col_s)
	g.global_alpha = 1.0

static func spawn_hit_sparks(engine, x: float, y: float, col: String, is_great: bool, screen_space: bool) -> void:
	var n_sp: int = 8 if is_great else 4
	var spd_lo: float = 85.0 if is_great else 45.0
	var spd_hi: float = 210.0 if is_great else 110.0
	for i in range(n_sp):
		if engine._s20_sparks.size() >= 110:
			break
		var ang: float = TAU * float(i) / float(n_sp) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(spd_lo, spd_hi)
		var sc: String = "#ffd23f" if (is_great and i % 3 == 0) else (col if i % 2 == 0 else "#ffffff")
		engine._s20_sparks.append({
			"x": x, "y": y, "vx": cos(ang) * spd, "vy": sin(ang) * spd,
			"a": 0.0, "dur": randf_range(0.18, 0.34), "c": sc, "screen": screen_space,
		})
	# Crisp expanding hit-ring stored alongside sparks
	engine._s20_sparks.append({
		"ring": true, "x": x, "y": y, "a": 0.0, "dur": 0.22 if is_great else 0.16,
		"c": "#ffffff" if is_great else col, "c2": col, "screen": screen_space, "great": is_great,
	})

static func add_ur_tick(engine, dt_signed: float, is_300: bool, is_100: bool) -> void:
	var col: String = "#33e6ff" if is_300 else ("#57e86b" if is_100 else "#ffaa33")
	engine._s20_ur.append({"dt": clampf(dt_signed, -0.15, 0.15), "c": col, "a": 0.0})
	if engine._s20_ur.size() > 24:
		engine._s20_ur.pop_front()

static func tick_s20_juice(engine, dt: float) -> void:
	if not engine.osu.is_empty():
		engine.osu["combo_pop"] = maxf(0.0, float(engine.osu.get("combo_pop", 0.0)) - dt * 7.5)
	if not engine.rx.is_empty():
		engine.rx["cursor_pop"] = maxf(0.0, float(engine.rx.get("cursor_pop", 0.0)) - dt * 9.0)
		if float(engine.rx.get("milestone_t", 0.0)) > 0.0:
			engine.rx["milestone_t"] = maxf(0.0, float(engine.rx["milestone_t"]) - dt)
	var sp_arr: Array[Dictionary] = engine._s20_sparks
	var sw_i: int = 0
	for sp in sp_arr:
		sp["a"] = float(sp["a"]) + dt
		if float(sp["a"]) >= float(sp["dur"]):
			continue
		if not bool(sp.get("ring", false)):
			var damp: float = exp(-dt * 6.5)
			sp["vx"] = float(sp["vx"]) * damp
			sp["vy"] = float(sp["vy"]) * damp
			sp["x"] = float(sp["x"]) + float(sp["vx"]) * dt
			sp["y"] = float(sp["y"]) + float(sp["vy"]) * dt
		sp_arr[sw_i] = sp
		sw_i += 1
	if sw_i < sp_arr.size():
		sp_arr.resize(sw_i)
	var ur_arr: Array[Dictionary] = engine._s20_ur
	var uw_i: int = 0
	for ut in ur_arr:
		ut["a"] = float(ut["a"]) + dt
		if float(ut["a"]) < 1.8:
			ur_arr[uw_i] = ut
			uw_i += 1
	if uw_i < ur_arr.size():
		ur_arr.resize(uw_i)

static func draw_s20_sparks(engine, gfx: ArcadeGfx, g: Canvas2D, screen_space: bool) -> void:
	if engine._s20_sparks.is_empty():
		return
	for sp in engine._s20_sparks:
		if bool(sp.get("screen", false)) != screen_space:
			continue
		var u: float = clampf(float(sp["a"]) / maxf(0.01, float(sp["dur"])), 0.0, 1.0)
		var sx: float = float(sp["x"]) if screen_space else engine.px(float(sp["x"]))
		var sy: float = float(sp["y"])
		if bool(sp.get("ring", false)):
			var r_exp: float = engine.radius * lerpf(0.95, 1.95 if bool(sp.get("great", true)) else 1.5, 1.0 - pow(1.0 - u, 2.0))
			g.global_alpha = (1.0 - u) * (0.82 if bool(sp.get("great", true)) else 0.55)
			g.set_stroke(str(sp["c2"]))
			g.line_width = (2.4 if bool(sp.get("great", true)) else 1.5) * (1.0 - u * 0.65)
			g.begin_path()
			g.arc(sx, sy, r_exp, 0.0, TAU)
			g.stroke()
		else:
			var vx: float = float(sp["vx"])
			var vy: float = float(sp["vy"])
			g.global_alpha = (1.0 - u) * 0.92
			g.set_stroke(str(sp["c"]))
			g.line_width = 1.6 * (1.0 - u * 0.5)
			g.begin_path()
			g.move_to(sx - vx * 0.022, sy - vy * 0.022)
			g.line_to(sx, sy)
			g.stroke()
	g.line_width = 1.0
	g.global_alpha = 1.0

static func draw_ur_bar(engine, gfx: ArcadeGfx, g: Canvas2D, y: float) -> void:
	if engine._s20_ur.is_empty():
		return
	var cx: float = 200.0
	var half_w: float = 64.0
	# Subtle osu!lazer-style hit-error bar (50 orange / 100 green / 300 cyan)
	g.global_alpha = 0.45
	gfx.rect(cx - half_w, y, half_w * 2.0, 2.0, "#ffaa33")
	gfx.rect(cx - half_w * 0.58, y, half_w * 1.16, 2.0, "#57e86b")
	gfx.rect(cx - half_w * 0.26, y, half_w * 0.52, 2.0, "#33e6ff")
	g.global_alpha = 0.85
	gfx.rect(cx - 0.5, y - 3.0, 1.0, 8.0, "#ffffff")
	for ut in engine._s20_ur:
		var fade_u: float = clampf(1.0 - float(ut["a"]) / 1.8, 0.0, 1.0)
		var tx: float = cx + clampf(float(ut["dt"]) / 0.135, -1.0, 1.0) * half_w
		g.global_alpha = fade_u * 0.9
		gfx.rect(tx - 0.75, y - 3.0, 1.5, 8.0, str(ut["c"]))
	g.global_alpha = 1.0

static func draw_s20_shift_echo(engine, s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D) -> void:
	var sf: float = float(engine.s20.get("shift_fx", 0.0))
	if sf <= 0.0:
		return
	var u: float = clampf(1.0 - sf / 0.48, 0.0, 1.0)
	if not bool(engine.s20.get("shift_to_rx", false)):
		return
	# Subtle outward water-ripple ring dissolving around Note #1 as the river enters live 2-Key (zero dark veil).
	var k: float = pow(1.0 - u, 2.0)
	var n_list: Array = engine.rx.get("N", [])
	var cp: Vector2 = Vector2(float(n_list[0]["x"]), float(n_list[0]["y"])) if not n_list.is_empty() else engine.aim_at(s)
	var r_col: String = str(n_list[0].get("c", "#ff66ab")) if not n_list.is_empty() else "#ff66ab"
	g.global_alpha = k * 0.24
	g.set_stroke(r_col)
	g.line_width = 1.6 * k + 0.5
	g.begin_path()
	g.arc(cp.x, cp.y, lerpf(engine.radius * 2.2, engine.radius * 5.6, u), 0.0, TAU)
	g.stroke()
	g.line_width = 1.0
	g.global_alpha = 1.0

# Continuous background morph for Stage 20 transitions:
# morph_pong = 0.0 -> EXACT 2-Key full screen (top=0, h=256, alpha=0.26)
# morph_pong = 1.0 -> EXACT Pong arena viewport (top=46, h=200, alpha=0.32)
# hud_mask_alpha controls the top/bottom #05060f veil so the real Pong Top HUD underneath smoothly emerges/hides!
static func draw_s20_background_morph(engine, gfx: ArcadeGfx, g: Canvas2D, morph_pong: float, pulse: bool = false, dim_k: float = 0.0, hud_mask_alpha: float = 1.0) -> void:
	var mp: float = clampf(morph_pong, 0.0, 1.0)
	var tex_main: Texture2D = gfx.imgs.get("s20-bg")
	if tex_main == null:
		return
	var tex_alt: Texture2D = gfx.imgs.get("s20-bg-alt")
	if tex_alt == null:
		tex_alt = tex_main
	var t: float = engine.s20.time
	var beat: Vector2 = engine.beat_grid(t)
	var phase: float = (t - beat.x) / maxf(0.1, beat.y)
	var glow := 0.5 + 0.5 * cos(TAU * phase) if pulse else 0.0
	var intensity := 0.0
	for k in engine.KIAIS:
		if t >= k[0] and t <= k[1]:
			intensity = smoothstep(0.0, 0.8, t - k[0]) * smoothstep(0.0, 0.8, k[1] - t)
			break
	var top := lerpf(0.0, 46.0, mp)
	var h := lerpf(256.0, 200.0, mp)
	var to_alt: bool = engine.S20.alt_background(t)
	var tex: Texture2D = tex_alt if to_alt else tex_main
	# Subtle continuous breath in zoom during morph, landing pixel-exact at mp=0 and mp=1!
	var morph_arc: float = sin(mp * PI)
	var zoom := 1.055 + 0.014 * sin(t * 0.28) + 0.018 * intensity + 0.035 * morph_arc
	var base_alpha := (lerpf(0.26, 0.32, mp) + 0.04 * intensity + 0.012 * glow) * (1.0 - 0.32 * dim_k)
	g.save()
	# Progressive #05060f mask over top 0..top and bottom top+h..256 so real Pong Top HUD smoothly fades in/out!
	var mask_a: float = clampf(hud_mask_alpha, 0.0, 1.0)
	if mask_a > 0.005:
		g.global_alpha = mask_a
		if top > 0.2:
			gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, top, "#05060f")
		if top + h < 255.8:
			gfx.rect(-ArcadeGfx.SIDE, top + h, ArcadeGfx.WW, 256.0 - (top + h), "#05060f")
	g.global_alpha = 1.0
	gfx.rect(-ArcadeGfx.SIDE, top, ArcadeGfx.WW, h, "#05040b")
	g.image_smoothing = true
	var w := float(tex.get_width()) / zoom
	var crop_h := h * w / ArcadeGfx.WW
	var x := (tex.get_width() - w) * (0.5 + 0.43 * sin(t * 0.19))
	var y := (tex.get_height() - crop_h) * (0.5 + 0.18 * cos(t * 0.24))
	g.global_alpha = base_alpha
	g.draw_image_region(tex, x, y, w, crop_h, -ArcadeGfx.SIDE, top, ArcadeGfx.WW, h)
	g.image_smoothing = false
	g.global_alpha = 0.82 * (1.0 - 0.35 * dim_k)
	engine.s20.sb.draw(g, t - engine.LAG, mp < 0.5)
	g.restore()

# One continuous, dim layer behind Pong and RX. Use the already decoded cover, with a clean
# crossfade + neon scan-wipe when switching between primary and alternate backgrounds hors-switch.
static func draw_s20_background(engine, gfx: ArcadeGfx, g: Canvas2D, full: bool, pulse: bool, alpha_mul: float = 1.0) -> void:
	if alpha_mul <= 0.004:
		return
	var tex_main: Texture2D = gfx.imgs.get("s20-bg")
	if tex_main == null:
		return
	var tex_alt: Texture2D = gfx.imgs.get("s20-bg-alt")
	if tex_alt == null:
		tex_alt = tex_main
	var t: float = engine.s20.time
	var beat: Vector2 = engine.beat_grid(t)
	var phase: float = (t - beat.x) / maxf(0.1, beat.y)
	var glow := 0.5 + 0.5 * cos(TAU * phase) if pulse else 0.0
	var intensity := 0.0
	for k in engine.KIAIS:
		if t >= k[0] and t <= k[1]:
			intensity = smoothstep(0.0, 0.8, t - k[0]) * smoothstep(0.0, 0.8, k[1] - t)
			break
	var h := 256.0 if full else 200.0
	var top := 0.0 if full else 46.0
	var trans_u := -1.0
	var to_alt: bool = engine.S20.alt_background(t)
	for st in engine.S20.S20_BG_SWITCH:
		var dt := t - float(st)
		if dt >= 0.0 and dt < engine.S20.S20_BG_FADE:
			trans_u = smoothstep(0.0, engine.S20.S20_BG_FADE, dt)
			break
	var kick := 0.036 * pow(1.0 - trans_u, 2.0) if trans_u >= 0.0 else 0.0
	var zoom := 1.055 + 0.014 * sin(t * 0.28) + 0.018 * intensity + kick
	var base_alpha := ((0.26 if full else 0.32) + 0.04 * intensity + 0.012 * glow) * alpha_mul
	g.save()
	g.global_alpha = alpha_mul
	gfx.rect(-ArcadeGfx.SIDE, top, ArcadeGfx.WW, h, "#05040b")
	g.image_smoothing = true
	if trans_u >= 0.0 and tex_alt != tex_main:
		var tex_from: Texture2D = tex_main if to_alt else tex_alt
		var tex_to: Texture2D = tex_alt if to_alt else tex_main
		for pair in [[tex_from, 1.0 - trans_u], [tex_to, trans_u]]:
			var tx: Texture2D = pair[0]
			var a: float = float(pair[1])
			if a <= 0.005:
				continue
			var w := float(tx.get_width()) / zoom
			var crop_h := h * w / ArcadeGfx.WW
			var x := (tx.get_width() - w) * (0.5 + 0.43 * sin(t * 0.19))
			var y := (tx.get_height() - crop_h) * (0.5 + 0.18 * cos(t * 0.24))
			g.global_alpha = base_alpha * a
			g.draw_image_region(tx, x, y, w, crop_h, -ArcadeGfx.SIDE, top, ArcadeGfx.WW, h)
		var accent := "#ff66ab" if to_alt else "#66ccff"
		var sweep_x := -ArcadeGfx.SIDE + ArcadeGfx.WW * trans_u
		var bell := sin(PI * trans_u)
		g.global_alpha = 0.09 * pow(1.0 - trans_u, 2.0) * alpha_mul
		gfx.rect(-ArcadeGfx.SIDE, top, ArcadeGfx.WW, h, accent)
		g.global_alpha = 0.12 * bell * alpha_mul
		gfx.rect(sweep_x - 16.0, top, 16.0, h, accent)
		g.global_alpha = 0.38 * bell * alpha_mul
		gfx.rect(sweep_x - 1.5, top, 3.0, h, accent)
	else:
		var tex: Texture2D = tex_alt if to_alt else tex_main
		var w := float(tex.get_width()) / zoom
		var crop_h := h * w / ArcadeGfx.WW
		var x := (tex.get_width() - w) * (0.5 + 0.43 * sin(t * 0.19))
		var y := (tex.get_height() - crop_h) * (0.5 + 0.18 * cos(t * 0.24))
		g.global_alpha = base_alpha
		g.draw_image_region(tex, x, y, w, crop_h, -ArcadeGfx.SIDE, top, ArcadeGfx.WW, h)
	g.global_alpha = 0.82 * alpha_mul
	engine.s20.sb.draw(g, t - engine.LAG, full)
	g.restore()

static func s20_prompt(_engine, gfx: ArcadeGfx, keys: Dictionary, y: float) -> void:
	var msg: String = gfx.tr_str("VISE ET CLIQUE") + "  " + keys.k1_lbl + " / " + keys.k2_lbl
	var w := gfx.raw_text_width(msg, 1.5)
	gfx.rect(192.0 - w * 0.5, y - 4.0, w + 16.0, 16.0, "#160e2b")
	gfx.rect(192.0 - w * 0.5, y - 4.0, 2.0, 16.0, "#ff66ab")
	gfx.draw_raw_text(msg, 200.0 - w * 0.5, y, "#ffffff", 1.5)

# Continuous A->B->C->D->E->F river-to-sea choreography for Stage 20 Pong -> RX (2-Key):
# A (0.00->0.16): Pong Top/Bottom HUDs part open, center net unzips, real osu-cursor ball arcs to SPIN_AT.
# B (0.12->0.32): Recalled ball ignites into interactive osu! spinner; left/right Pong paddles lift off walls.
# C (0.24->0.76): Both paddles physically compress, morph shape, and arc into [K1] & [K2] keycaps at (396, 104/136).
# D (0.44->0.84): Full 2-Key HUD (100 HP bar, header, score, 100.0%, carried combo, progress rail, prompt) docks pixel-exact.
# E->F (0.72->1.00): Vortex sweeps onto Note #1, unspools Note #1's real slider body, and condenses with C1-continuous
# AR 9.5 velocity into Note #1's real osu-ring & hitcircle right as music drops at 1.0x speed.
static func draw_s20_tape_to_rx(engine, s: OverdriveFight, r: PongArenaRenderer, gfx: ArcadeGfx, g: Canvas2D, skin: Canvas2D, tp: Dictionary, run: float, near: float, u: float, done: bool, fast: float, kick: float, sp_n: float, now: float) -> void:
	engine._wide = 1.0
	engine.radius = (54.4 - 4.48 * engine.S20_CS) * engine.OSU
	var fx_pulse: bool = r.game == null or r.game.save.fx_pulse
	var morph_pong: float = 1.0 - smoothstep(0.06, 0.72, near)
	var dim_k: float = smoothstep(0.04, 0.20, near) * (1.0 - smoothstep(0.74, 0.96, near))

	# 1. Stage A->C: Continuous viewport expansion (46..246 -> 0..256) + smooth Pong HUD parting (zero 1-frame snap)
	draw_s20_background_morph(engine, gfx, g, morph_pong, fx_pulse, dim_k, 1.0)
	if near < 0.30:
		r.draw_s20_pong_hud_depart(near)

	# 2. Stage A: Pong center dashed net & top/bottom neon rails unzipping inward toward center
	var top_y_m: float = lerpf(0.0, 46.0, morph_pong)
	var bot_y_m: float = lerpf(256.0, 246.0, morph_pong)
	var rail_u: float = 1.0 - smoothstep(0.02, 0.38, near)
	if rail_u > 0.01:
		var half_rw: float = 228.0 * rail_u
		g.global_alpha = 0.75 * rail_u
		gfx.rect(200.0 - half_rw, top_y_m, half_rw * 2.0, 1.5, "#00eeff")
		gfx.rect(200.0 - half_rw, bot_y_m - 1.5, half_rw * 2.0, 1.5, "#00eeff")
		var net_span: float = 98.0 * rail_u
		g.global_alpha = 0.44 * rail_u
		for ny in range(50, 246, 12):
			if absf(float(ny) - 146.0) <= net_span:
				gfx.rect(199.0, float(ny), 2.0, 6.0, "#ff66ab")
		g.global_alpha = 1.0

	# 3. Stage B->C->D: Physical metamorphosis of Player/Boss Pong paddles -> [K1]/[K2] 2-Key keycaps
	var p_pad_x: float = PongArenaRenderer.wide_x(18.0) - 4.0
	var b_pad_x: float = PongArenaRenderer.wide_x(382.0) - 4.0
	var p_pad_y: float = float(tp.get("me0", s.me))
	var b_pad_y: float = float(tp.get("them0", s.them))
	var p_half: float = s.half(0)
	var b_half: float = s.half(1)
	var k1_pos := Vector2(396.0 + 13.0, 104.0 + 13.0)
	var k2_pos := Vector2(396.0 + 13.0, 136.0 + 13.0)
	var p_pos := Vector2(p_pad_x + 4.0, p_pad_y)
	var b_pos := Vector2(b_pad_x + 4.0, b_pad_y)
	var ctrl_1 := Vector2(180.0, 56.0)
	var ctrl_2 := Vector2(352.0, 204.0)
	var k1_lbl: String = str(engine.rx.get("k1_lbl", engine.s20.manual.get("k1_lbl", "W")))
	var k2_lbl: String = str(engine.rx.get("k2_lbl", engine.s20.manual.get("k2_lbl", "X")))
	var p_bar_id: String = r.game.save.equipped_bar if (r.game != null and r.game.save != null) else "vert"
	var actor_u: float = smoothstep(0.08, 0.76, near)
	var ease_a: float = actor_u * actor_u * (3.0 - 2.0 * actor_u)
	var k_to_pad: float = 1.0 - ease_a
	var dock_pulse: float = sin(clampf((near - 0.73) / 0.14, 0.0, 1.0) * PI)
	for idx_a in range(2):
		var start_p: Vector2 = p_pos if idx_a == 0 else b_pos
		var ctrl_p: Vector2 = ctrl_1 if idx_a == 0 else ctrl_2
		var end_p: Vector2 = k1_pos if idx_a == 0 else k2_pos
		var ap: Vector2 = engine._quad_bezier(start_p, ctrl_p, end_p, ease_a)
		var h_pad: float = p_half if idx_a == 0 else b_half
		var col_k: String = "#00eeff" if idx_a == 0 else "#ff66ab"
		var lbl_k: String = k1_lbl if idx_a == 0 else k2_lbl
		# Sleek motion wake along the Bezier flight arc
		if actor_u > 0.03 and actor_u < 0.97:
			for gw in range(1, 4):
				var gu: float = maxf(0.0, actor_u - float(gw) * 0.045)
				var ge: float = gu * gu * (3.0 - 2.0 * gu)
				var gp: Vector2 = engine._quad_bezier(start_p, ctrl_p, end_p, ge)
				var gk: float = 1.0 - ge
				var gw_m: float = lerpf(26.0, 8.0, gk)
				var gh_m: float = lerpf(26.0, h_pad * 2.0, gk)
				g.global_alpha = 0.22 * (1.0 - float(gw) / 4.0) * sin(actor_u * PI)
				gfx.rect(gp.x - gw_m * 0.5, gp.y - gh_m * 0.5, gw_m, gh_m, col_k)
		var pad_a: float = smoothstep(0.72, 0.94, k_to_pad)
		if pad_a < 0.99:
			var w_m: float = lerpf(26.0, 8.0, k_to_pad)
			var h_m: float = lerpf(26.0, h_pad * 2.0, k_to_pad)
			var is_h: bool = bool(engine.rx.get("key_held", [false, false])[idx_a])
			var fl_k: float = float(engine.rx.get("key_flash", [0.0, 0.0])[idx_a])
			if dock_pulse > 0.01:
				var dp: float = 3.5 * dock_pulse
				g.global_alpha = 0.38 * dock_pulse
				gfx.rect(ap.x - w_m * 0.5 - dp, ap.y - h_m * 0.5 - dp, w_m + dp * 2.0, h_m + dp * 2.0, col_k)
			g.global_alpha = 1.0 - pad_a
			gfx.rect(ap.x - w_m * 0.5, ap.y - h_m * 0.5, w_m, h_m, "#ffffff" if is_h else col_k)
			if k_to_pad < 0.72:
				var inner_a: float = (1.0 - clampf(k_to_pad / 0.72, 0.0, 1.0)) * (1.0 - pad_a)
				g.global_alpha = inner_a
				gfx.rect(ap.x - w_m * 0.5 + 2.0, ap.y - h_m * 0.5 + 2.0, maxf(1.0, w_m - 4.0), maxf(1.0, h_m - 4.0), col_k if (is_h or fl_k > 0.35) else "#120a24")
				gfx.draw_raw_text(lbl_k, ap.x - gfx.raw_text_width(lbl_k) * 0.5, ap.y - 8.0, "#090612" if is_h else "#ffffff")
				var cnt_s: String = str(int(engine.rx.get("key_count", [0, 0])[idx_a]))
				gfx.draw_raw_text(cnt_s, ap.x - gfx.raw_text_width(cnt_s) * 0.5, ap.y + 2.0, "#090612" if is_h else "#c8d0f0")
			g.global_alpha = 1.0
		if pad_a > 0.01:
			var lift_flash: float = (1.0 - smoothstep(0.08, 0.24, near)) * 0.5
			g.global_alpha = pad_a
			r.barres.draw_paddle(s.ai_id if idx_a == 1 else p_bar_id, ap.x - 4.0, ap.y, h_pad, now, lift_flash, idx_a == 1)
			g.global_alpha = 1.0

	# 4. Stage D: Complete 2-Key HUD docking pixel-exact onto _draw_rx coordinates (zero Frame-1 pop)
	var hud_in: float = smoothstep(0.44, 0.84, near)
	if hud_in > 0.01:
		var ease_h: float = 1.0 - pow(1.0 - hud_in, 3.0)
		var rx_x: float = lerpf(-170.0, -22.0, ease_h)
		var p_max: int = maxi(1, s.limit(1))
		var p_real: float = clampf(1.0 - float(s.score[1]) / float(p_max), 0.0, 1.0)
		var p_fr: float = clampf(s.extra_hp_vis, 0.0, 1.0)
		var p_hp: int = roundi(p_fr * float(p_max))
		var combo_now: int = int(engine.rx.get("combo", 0))
		var face_k: String = "arch-panik" if p_fr <= 0.25 else ("arch-hype" if combo_now >= 12 else "arch-cool")
		g.global_alpha = ease_h
		g.set_fill("#0d0718")
		g.begin_path()
		g.arc(rx_x + 12.0, 16.0, 11.0, 0.0, TAU)
		g.fill()
		gfx.img(face_k, rx_x + 3.0, 7.0, 18.0)
		g.set_stroke("#ff0088")
		g.line_width = 1.6
		g.begin_path()
		g.arc(rx_x + 12.0, 16.0, 11.0, 0.0, TAU)
		g.stroke()
		var ll: float = maxf(14.0, 96.0 * p_fr)
		gfx.rect(rx_x + 26.0, 10.0, ll, 1.5, "#00eeff")
		g.set_stroke("#00eeff")
		g.line_width = 1.3
		g.begin_path()
		g.arc(rx_x + 26.0 + ll + 2.0, 10.75, 2.0, 0.0, TAU)
		g.stroke()
		MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0, 6.0, "#180922", 3.0)
		var trail_r: float = clampf(s.life[0], p_fr, 1.0)
		if trail_r > p_fr + 0.005:
			MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0 * trail_r, 6.0, "#ffd23f", 3.0)
		elif p_real > p_fr + 0.005:
			MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0 * p_real, 6.0, "#00eeff", 3.0)
		if p_fr > 0.01:
			MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0 * p_fr, 6.0, "#ff0088" if p_fr > 0.25 else "#ff2f4f", 3.0)
		gfx.draw_text("%d/%d" % [p_hp, p_max], rx_x + 126.0, 16.0, "#ffffff" if p_fr > 0.25 else "#ff5577")
		var end_lim_t: float = float(engine.rx.get("out_end", engine.OUT))
		var rem_t: int = maxi(0, ceili(end_lim_t - float(engine.s20.time)))
		var hp_lbl_t: String = "%.1f" % float(engine.rx.get("hp_eff", engine.S20Health.s20_hp_effective()))
		var hdr_t: String = "SYS_404  %d:%02d  [HP %s]" % [rem_t / 60, rem_t % 60, hp_lbl_t]
		gfx.draw_raw_text(hdr_t, 200.0 - gfx.raw_text_width(hdr_t) * 0.5, lerpf(-18.0, 7.0, ease_h), "#ff66ab")
		if s.extra_rush:
			var score_t := ExtraScore.fmt_score(s.extra_score.compute_score(false, s.hearts))
			gfx.draw_raw_text(score_t, 200.0 - gfx.raw_text_width(score_t) * 0.5, lerpf(-9.0, 16.0, ease_h), ArcadeGfx.P["sun"])
		engine.Arena.skin_text(engine, gfx, g, "100.0%", lerpf(470.0, 424.0, ease_h), 8.0, 15.0, true)
		if combo_now > 0:
			var tall_c: float = 26.0 * (1.0 + 0.16 * float(engine.rx.get("up", 0.0)))
			engine.Arena.skin_text(engine, gfx, g, "%dx" % combo_now, lerpf(-96.0, -24.0, ease_h), 246.0 - tall_c, tall_c)
		gfx.rect(-ArcadeGfx.SIDE, lerpf(259.0, 253.0, ease_h), ArcadeGfx.WW * clampf(float(engine.s20.time) / maxf(1.0, end_lim_t), 0.0, 1.0), 3.0, "#ff66ab")
		s20_prompt(engine, gfx, engine.rx, lerpf(268.0, 232.0, ease_h))
		g.line_width = 1.0
		g.global_alpha = 1.0

	# 5. Stage A: Real Pong osu!-cursor ball + live rally ribbon arcing smoothly into SPIN_AT (200, 140)
	var ball_u: float = clampf(near / 0.15, 0.0, 1.0)
	if ball_u < 1.0:
		var b0: Vector2 = tp.get("ball0", Vector2(200.0, 146.0))
		var b_tr0: Array = tp.get("ball_trail0", [b0])
		var b_ctrl := Vector2((b0.x + engine.SPIN_AT.x) * 0.5, minf(b0.y, engine.SPIN_AT.y) - 34.0)
		var b_ease: float = ball_u * ball_u * (3.0 - 2.0 * ball_u)
		var b_cur: Vector2 = engine._quad_bezier(b0, b_ctrl, engine.SPIN_AT, b_ease)
		var ball_fade: float = 1.0 - smoothstep(0.76, 1.0, ball_u)
		for ti_b in range(7, 0, -1):
			var lag_u: float = float(ti_b) * 0.024
			var tp_b: Vector2
			if ball_u >= lag_u:
				var tu_b: float = ball_u - lag_u
				var te_b: float = tu_b * tu_b * (3.0 - 2.0 * tu_b)
				tp_b = engine._quad_bezier(b0, b_ctrl, engine.SPIN_AT, te_b)
			elif b_tr0.size() > 1:
				var back_p: Vector2 = b_tr0[mini(ti_b, b_tr0.size() - 1)]
				tp_b = back_p.lerp(b0, clampf(ball_u / maxf(0.001, lag_u), 0.0, 1.0))
			else:
				tp_b = b0
			skin.global_alpha = 0.52 * (1.0 - float(ti_b) / 8.0) * ball_fade
			engine.Arena.skin_pic(engine, gfx, skin, "trail", tp_b.x, tp_b.y, engine.CURSOR_W)
		skin.global_alpha = ball_fade
		engine.Arena.skin_pic(engine, gfx, skin, "cursor", b_cur.x, b_cur.y, engine.CURSOR_W * lerpf(1.0, 1.32, b_ease))
		skin.global_alpha = 1.0

	# 6. Stage B->E->F: Interactive Vortex -> Sweeps to Note #1 -> Unspools Real Slider & C1-Continuous osu-ring!
	var next_notes: Array = engine.rx.get("N", [])
	var has_n0: bool = not next_notes.is_empty()
	var n0: Dictionary = next_notes[0] if has_n0 else {}
	var n0_pos: Vector2 = Vector2(float(n0["x"]), float(n0["y"])) if has_n0 else Vector2(200.0, 128.0)
	var accent_hex: String = str(n0.get("c", "#ff66ab")) if (has_n0 and near > 0.72) else "#ff2a7a"
	var pink := Color("#ff66ab")
	var mig_u: float = smoothstep(0.72, 0.90, near)
	var mig_ctrl := Vector2((engine.SPIN_AT.x + n0_pos.x) * 0.5, minf(engine.SPIN_AT.y, n0_pos.y) - 26.0)
	var spin_center: Vector2 = engine._quad_bezier(engine.SPIN_AT, mig_ctrl, n0_pos, mig_u)

	# Vortex migration wake guiding the player's eye from center directly onto Note #1
	if mig_u > 0.02 and mig_u < 0.98:
		for mw in range(1, 5):
			var mu_w: float = maxf(0.0, mig_u - float(mw) * 0.055)
			var mp_w: Vector2 = engine._quad_bezier(engine.SPIN_AT, mig_ctrl, n0_pos, mu_w)
			g.global_alpha = 0.24 * (1.0 - float(mw) / 5.0) * sin(mig_u * PI)
			g.set_stroke(accent_hex)
			g.line_width = 1.4
			g.begin_path()
			g.arc(mp_w.x, mp_w.y, lerpf(44.0, engine.radius * 1.1, mu_w), 0.0, TAU)
			g.stroke()
		g.line_width = 1.0
		g.global_alpha = 1.0

	# Stage E->F: Carve Note #1's real slider body, real combo #1 hitcircle, and C1-continuous AR 9.5 approach ring!
	if has_n0 and near > 0.72:
		var body_u: float = smoothstep(0.73, 0.95, near)
		var head_a: float = smoothstep(0.78, 0.94, near)
		var pre_rx: float = 1.2 - 0.15 * (engine.AR - 5.0)
		var rt_end: float = maxf(0.05, float(n0["T"]) - float(engine.s20.time))
		var for_s: float = float(tp.get("for", engine.S20_SPIN_FOR))
		var ring_u: float = clampf((near - 0.84) / 0.16, 0.0, 1.0)
		var w_end: float = engine.radius * 2.0 * (1.0 + 3.0 * rt_end / pre_rx)
		var slope_px: float = engine.radius * 2.0 * (3.0 / pre_rx) * (0.16 * for_s)
		# Quadratic Hermite contraction: 0 radial speed at near=0.84 -> exact -2R*3/pre AR 9.5 speed at near=1.00!
		var ring_w: float = w_end + 0.5 * slope_px * (1.0 - ring_u * ring_u)
		var ring_a: float = 0.75 * smoothstep(0.78, 0.92, near)
		draw_s20_river_note(engine, gfx, g, n0, body_u, head_a, ring_w, ring_a, spin_center)

	var vortex_out: float = smoothstep(0.76, 0.94, near)
	var spin_bloom: float = engine._ease_out_back(clampf((near - 0.10) / 0.14, 0.0, 1.0))
	var spin_scale: float = spin_bloom * lerpf(1.0, 0.24, vortex_out)
	var spin_alpha: float = clampf((near - 0.08) / 0.10, 0.0, 1.0) * (1.0 - vortex_out)
	if spin_scale > 0.02 and spin_alpha > 0.01:
		var extra_rot: float = vortex_out * vortex_out * 8.0
		gfx.light(func() -> void:
			for i in range(3):
				g.global_alpha = spin_alpha * (0.04 + 0.11 * near + 0.09 * minf(1.0, kick))
				g.disc(spin_center.x, spin_center.y, (48.0 + float(i) * (14.0 + 10.0 * fast)) * spin_scale, accent_hex)
			for w in tp["waves"]:
				g.global_alpha = spin_alpha * 0.70 * pow(1.0 - float(w), 2.0)
				g.line_width = 1.0 + 4.0 * (1.0 - float(w))
				g.set_stroke(accent_hex)
				g.begin_path()
				g.arc(spin_center.x, spin_center.y, 50.0 + 120.0 * sqrt(float(w)), 0.0, TAU)
				g.stroke()
			for i in range(12):
				var turned: float = float(tp["rot"]) * (0.5 + 0.11 * float(i % 5)) + float(i) * 2.4 + extra_rot
				g.global_alpha = spin_alpha * 0.36 * fast * fast
				g.line_width = 1.0 + float(i % 3) * 0.6
				g.set_stroke(accent_hex if i % 2 == 0 else "#ffffff")
				g.begin_path()
				g.arc(spin_center.x, spin_center.y, (92.0 + float((i * 37) % 70)) * spin_scale, turned, turned + 0.35 + 0.9 * fast)
				g.stroke())
		var disc: float = 200.0 * (1.0 + 0.06 * minf(1.3, kick)) * spin_scale
		for i in range(2, 0, -1):
			if fast > 0.12:
				g.global_alpha = spin_alpha * 0.38 * fast / float(i)
				engine.Arena.skin_pic(engine, gfx, g, "spin-circle", spin_center.x, spin_center.y, disc, null, float(tp["rot"]) + extra_rot - float(tp["vel"]) * 0.011 * float(i))
		g.global_alpha = spin_alpha
		engine.Arena.skin_pic(engine, gfx, g, "spin-circle", spin_center.x, spin_center.y, disc, null, float(tp["rot"]) + extra_rot)
		g.line_width = maxf(1.0, 5.0 * spin_scale)
		for i in range(int(sp_n)):
			var a0: float = -PI / 2.0 + TAU * float(i) / sp_n + 0.05
			var lap: float = float(tp["turns"]) - floorf(float(tp["turns"]) / sp_n) * sp_n
			var full: float = clampf(lap - float(i), 0.0, 1.0)
			g.global_alpha = spin_alpha * (0.9 if done else 0.25)
			g.set_stroke(accent_hex if done else "#5a6984")
			g.begin_path()
			g.arc(spin_center.x, spin_center.y, 53.0 * spin_scale, a0, a0 + TAU / sp_n - 0.1)
			g.stroke()
			if full > 0.01:
				g.global_alpha = spin_alpha
				g.set_stroke("#" + (Color("#ffd23f") if done else pink.lerp(Color.WHITE, 0.55 * minf(1.0, kick))).to_html(false))
				g.begin_path()
				g.arc(spin_center.x, spin_center.y, 53.0 * spin_scale, a0, a0 + (TAU / sp_n - 0.1) * full)
				g.stroke()
		g.line_width = 1.0
		var face_d: Texture2D = gfx.get_img(s.ai_id)
		if face_d != null:
			var fw_d: float = float(face_d.get_width())
			var fh_d: float = float(face_d.get_height())
			var z_d: float = 84.0 * (1.0 + 0.16 * minf(1.3, kick)) * spin_scale
			g.save()
			g.translateXY(spin_center.x + sin(run * 31.0) * 2.2 * fast, spin_center.y + cos(run * 27.0) * 1.8 * fast)
			g.rotateRad(sin(run * 13.0) * 0.28 * fast + signf(float(tp["vel"])) * 0.12 * fast)
			g.global_alpha = spin_alpha * 0.22
			g.draw_image(face_d, -z_d * 0.5, -z_d * 0.5, z_d, z_d)
			g.global_alpha = spin_alpha
			if u > 0.01:
				g.draw_image_region(face_d, 0.0, fh_d * (1.0 - u), fw_d, fh_d * u, -z_d * 0.5, z_d * (0.5 - u), z_d, z_d * u)
			g.restore()

	# 7. Sparks + Minimalist Mode Header + Smooth Cursor & Trail Handoff
	for sp in tp["sparks"]:
		var left_u: float = 1.0 - float(sp["a"]) / float(sp["for"])
		var head: Vector2 = sp["at"]
		var back_to: Vector2 = head - (sp["v"] as Vector2) * 0.035
		g.global_alpha = left_u
		g.line_width = 1.0 + 1.4 * left_u
		g.set_stroke(str(sp["c"]))
		g.begin_path()
		g.move_to(back_to.x, back_to.y)
		g.line_to(head.x, head.y)
		g.stroke()
	g.line_width = 1.0
	var lbl_a: float = smoothstep(0.08, 0.22, near) * (1.0 - smoothstep(0.68, 0.86, near))
	if lbl_a > 0.01:
		g.global_alpha = lbl_a
		gfx.mid("OSU! 2-KEY", 200.0, lerpf(28.0, 48.0, morph_pong) - (1.0 - lbl_a) * 8.0, "#ff4d94", 2.2, "#000000")
		if done:
			var pop_d: float = clampf((float(tp["t"]) - float(tp["cleared"])) / 0.15, 0.0, 1.0)
			g.global_alpha = pop_d * clampf(4.0 - (float(tp["t"]) - float(tp["cleared"])) * 4.0, 0.0, 1.0) * lbl_a
			engine.Arena.skin_pic(engine, gfx, g, "spin-clear", spin_center.x, spin_center.y - 14.0, 140.0 * (1.3 - 0.3 * pop_d))
			engine.TransitionView.draw_spinner_bonus(gfx, g, spin_center, int(tp.get("bonus_pts", 0)), float(tp.get("bonus_pop", 0.0)), lbl_a)
	g.global_alpha = 1.0
	var trail_len: float = lerpf(90.0 + 170.0 * fast, 72.0, smoothstep(0.80, 1.0, near))
	if run > 0.22 and (tp["trail"] as Array).size() > 1:
		engine._draw_cursor(gfx, skin, tp["trail"], null, trail_len, engine.RX_CURSOR_W)
	engine.Arena.draw_pointer(engine, s, gfx, skin, minf(1.0, run / 0.25))
