extends RefCounted

static func draw_back(_engine, gfx: ArcadeGfx, g: Canvas2D, u: float, tick: int) -> void:
	var cols: Array[String] = ["#ff66ab", "#66ccff", "#ffffff", "#8a5cff"]
	for i in range(19 * 16):
		var x: float = -28.0 + float(i % 19) * 24.0
		var y: float = float(i / 19) * 16.0
		var due: float = 0.12 + 0.6 * Vector2((x + 12.0 - 200.0) / 228.0, (y + 8.0 - 128.0) / 128.0).length() / 1.42 + 0.2 * BuildScene._hash(i, 1)
		var slips: bool = u < 0.85 and BuildScene._hash(i, tick) < 0.05 # it holds, then lets go once more
		if u >= due and not slips:
			var fresh: float = (u - due) / 0.09
			if fresh < 1.0: # it lands with a bright edge
				g.global_alpha = (1.0 - fresh) * 0.85
				gfx.rect(x, y, 24.0, 1.0, cols[i % 4])
				gfx.rect(x, y, 1.0, 16.0, cols[i % 4])
				g.global_alpha = 1.0
			continue
		gfx.rect(x, y, 24.0, 16.0, "#05040b")
		if due - u < 0.14 and BuildScene._hash(i, tick + 7) < 0.5: # garbage, just before
			gfx.rect(x + 8.0 * BuildScene._hash(i, tick + 2), y + 13.0 * BuildScene._hash(i, tick + 5), 4.0 + 12.0 * BuildScene._hash(i, tick + 3), 2.0, cols[(i + tick) % 4])
	for i in range(int(7.0 * (1.0 - u))):
		g.add_copy_strip(floorf(BuildScene._hash(i, tick) * 236.0), 3.0 + floorf(BuildScene._hash(i, tick + 1) * 14.0), roundf((BuildScene._hash(i, tick + 2) - 0.5) * 34.0 * (1.0 - u)))

static func draw_stop(engine, gfx: ArcadeGfx, g: Canvas2D) -> void:
	var t: float = engine._tape_t()
	var on: float = clampf(t / 0.18, 0.0, 1.0)
	g.global_alpha = 0.72 * on
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
	g.global_alpha = on
	var z: float = 1.0 + 0.8 * pow(1.0 - on, 2.0)
	for side in [-1.0, 1.0]:
		gfx.rect(200.0 + side * 15.0 * z - 7.0 * z, 104.0 - 25.0 * z, 14.0 * z, 50.0 * z, "#ff66ab")
	gfx.mid("STOP !", 200.0, 140.0, "#ffffff", 4.0, "#000000")
	gfx.mid("ON REJOUE MON DROP, A MA FACON", 200.0, 176.0, "#ff66ab", 1.0, "#000000")
	g.global_alpha = 1.0

# The spinner of his skin. Intentional (owner): the face in the middle is the one of the AI, filled as it turns. Behind, the map runs with its own notes.
# In Stage 20, runs a true continuous A->B->C->D->E->F choreographed physical transformation (background, HUD, keycaps <-> paddles, ball <-> spinner <-> cursor)!
static func draw_tape(engine, s: OverdriveFight, r: PongArenaRenderer, gfx: ArcadeGfx, g: Canvas2D, skin: Canvas2D, now: float) -> void:
	var tp: Dictionary = engine.mods["tape"]
	var st_s: float = float(tp.get("stop", engine.TAPE_STOP))
	var sp_n: float = float(tp.get("spins", engine.SPINS))
	var run: float = float(tp["t"]) - st_s
	var near: float = engine.Transitions.tape_u(engine, tp) # 0.0 -> 1.0 over the entire 3.5s switch
	var u: float = clampf(float(tp["turns"]) / sp_n, 0.0, 1.0)
	var done: bool = tp["clear"]
	var show: float = clampf(run / 0.22, 0.0, 1.0)
	var fast: float = clampf(absf(float(tp["vel"])) / TAU / 6.0, 0.0, 1.0)
	var kick: float = tp["kick"]
	var is_s20: bool = not engine.s20.is_empty()
	var to_rx: bool = is_s20 and engine.is_manual_song()
	engine._wide = 1.0
	engine.radius = engine.BIG
	var tick: int = int(run * 13.0)

	# === STAGE 20: TRUE CONTINUOUS A->B->C->D->E->F PHYSICAL TRANSFORMATION ===
	if is_s20:
		if to_rx:
			engine.S20Visuals.draw_s20_tape_to_rx(engine, s, r, gfx, g, skin, tp, run, near, u, done, fast, kick, sp_n, now)
			return
		# VALIDATED RX (2-Key) -> Pong choreography (preserved untouched):
		var stage_morph: float = smoothstep(0.10, 0.78, near)
		var stage_lock: float = smoothstep(0.74, 0.90, near)
		var is_finale: bool = engine.S20.finale(engine)
		var stage_exit: float = smoothstep(0.70 if is_finale else 0.80, 1.0, near)
		var morph_pong: float = stage_morph
		var dim_k: float = smoothstep(0.04, 0.22, near) * (1.0 - smoothstep(0.78, 0.98, near))

		# 1. BACKGROUND CONTINUOUSLY MORPHS (0..256 -> 46..246)
		var hud_mask_a: float = 1.0 - smoothstep(0.55, 0.90, near)
		engine.S20Visuals.draw_s20_background_morph(engine, gfx, g, morph_pong, true, dim_k, hud_mask_a)

		# 2. PONG CENTER DASHED NET & TOP/BOTTOM NEON RAILS ZIPPING OUTWARD FROM CENTER
		var top_y_m: float = lerpf(0.0, 46.0, morph_pong)
		var bot_y_m: float = lerpf(256.0, 246.0, morph_pong)
		var rail_u: float = smoothstep(0.16, 0.74, near)
		if rail_u > 0.01:
			var half_rw: float = 228.0 * rail_u
			var rail_col: String = "#ffd23f" if is_finale else "#ff66ab"
			g.global_alpha = 0.75 * rail_u
			gfx.rect(200.0 - half_rw, top_y_m, half_rw * 2.0, 1.5, rail_col)
			gfx.rect(200.0 - half_rw, bot_y_m - 1.5, half_rw * 2.0, 1.5, rail_col)
			var net_span: float = 98.0 * rail_u
			g.global_alpha = 0.44 * rail_u
			for ny in range(50, 246, 12):
				if absf(float(ny) - 146.0) <= net_span:
					gfx.rect(199.0, float(ny), 2.0, 6.0, rail_col)
			g.global_alpha = 1.0

		# 3. EXACT PHYSICAL MORPH: [K1] / [K2] KEYCAPS -> PLAYER / BOSS PADDLES
		var p_pad_x: float = PongArenaRenderer.wide_x(18.0) - 4.0
		var b_pad_x: float = PongArenaRenderer.wide_x(382.0) - 4.0
		var p_pad_y: float = 146.0 if is_finale else s.me
		var b_pad_y: float = 146.0 if is_finale else s.them
		var p_half: float = s.half(0)
		var b_half: float = s.half(1)
		var k1_pos := Vector2(396.0 + 13.0, 104.0 + 13.0)
		var k2_pos := Vector2(396.0 + 13.0, 136.0 + 13.0)
		var p_pos := Vector2(p_pad_x + 4.0, p_pad_y)
		var b_pos := Vector2(b_pad_x + 4.0, b_pad_y)
		var k1_lbl: String = str(engine.s20.manual.get("k1_lbl", "W"))
		var k2_lbl: String = str(engine.s20.manual.get("k2_lbl", "X"))
		var p_bar_id: String = r.game.save.equipped_bar if (r.game != null and r.game.save != null) else "vert"
		var actor_u: float = smoothstep(0.08, 0.78, near)
		var ease_a: float = actor_u * actor_u * (3.0 - 2.0 * actor_u)
		var k_to_pad: float = ease_a
		var pos_1: Vector2 = engine._quad_bezier(k1_pos, Vector2(185.0, 62.0), p_pos, ease_a)
		var pos_2: Vector2 = engine._quad_bezier(k2_pos, Vector2(405.0, 188.0), b_pos, ease_a)
		for idx_a in range(2):
			var ap: Vector2 = pos_1 if idx_a == 0 else pos_2
			var h_pad: float = p_half if idx_a == 0 else b_half
			var col_k: String = "#00eeff" if idx_a == 0 else "#ff66ab"
			var lbl_k: String = k1_lbl if idx_a == 0 else k2_lbl
			var pad_a: float = smoothstep(0.72, 0.94, k_to_pad)
			if pad_a < 0.99:
				var w_m: float = lerpf(26.0, 8.0, k_to_pad)
				var h_m: float = lerpf(26.0, h_pad * 2.0, k_to_pad)
				g.global_alpha = 1.0 - pad_a
				gfx.rect(ap.x - w_m * 0.5, ap.y - h_m * 0.5, w_m, h_m, col_k)
				if k_to_pad < 0.72:
					var inner_a: float = (1.0 - clampf(k_to_pad / 0.72, 0.0, 1.0)) * (1.0 - pad_a)
					g.global_alpha = inner_a
					gfx.rect(ap.x - w_m * 0.5 + 2.0, ap.y - h_m * 0.5 + 2.0, maxf(1.0, w_m - 4.0), maxf(1.0, h_m - 4.0), "#120a24")
					gfx.draw_raw_text(lbl_k, ap.x - gfx.raw_text_width(lbl_k) * 0.5, ap.y - 8.0, "#ffffff")
					var cnt_s: String = str(int(engine.s20.manual.get("key_count", [0, 0])[idx_a]))
					gfx.draw_raw_text(cnt_s, ap.x - gfx.raw_text_width(cnt_s) * 0.5, ap.y + 2.0, "#c8d0f0")
				g.global_alpha = 1.0
			if pad_a > 0.01:
				var flash_l: float = (1.0 - stage_lock) * 0.55
				g.global_alpha = pad_a
				r.barres.draw_paddle(s.ai_id if idx_a == 1 else p_bar_id, ap.x - 4.0, ap.y, h_pad, now, flash_l, idx_a == 1)
				g.global_alpha = 1.0

		# 4. 2-KEY HUD SLIDING SMOOTHLY OUT
		var hp_slide: float = 1.0 - smoothstep(0.0, 0.30, near)
		if hp_slide > 0.01:
			var rx_x: float = lerpf(-170.0, -22.0, hp_slide)
			var p_fr: float = clampf(s.extra_hp_vis, 0.0, 1.0)
			var p_hp: int = roundi(p_fr * float(maxi(1, s.limit(1))))
			g.global_alpha = hp_slide
			g.set_fill("#0d0718")
			g.begin_path()
			g.arc(rx_x + 12.0, 16.0, 11.0, 0.0, TAU)
			g.fill()
			gfx.img("arch-cool" if p_fr > 0.25 else "arch-panik", rx_x + 3.0, 7.0, 18.0)
			g.set_stroke("#ff0088")
			g.line_width = 1.6
			g.begin_path()
			g.arc(rx_x + 12.0, 16.0, 11.0, 0.0, TAU)
			g.stroke()
			gfx.rect(rx_x + 26.0, 10.0, maxf(14.0, 96.0 * p_fr), 1.5, "#00eeff")
			MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0, 6.0, "#180922", 3.0)
			if p_fr > 0.01:
				MapSelect._lean(g, rx_x + 26.0, 15.0, 96.0 * p_fr, 6.0, "#ff0088" if p_fr > 0.25 else "#ff2f4f", 3.0)
			gfx.draw_text("%d/100" % p_hp, rx_x + 126.0, 16.0, "#ffffff")
			g.line_width = 1.0
			g.global_alpha = 1.0

		# 5. SPINNER CONDENSING DIRECTLY ONTO PONG SERVE CENTER (200, 146)
		var pink := Color("#ffd23f") if is_finale else Color("#00eeff")
		var accent_hex: String = "#ffd23f" if is_finale else "#00eeff"
		var spin_bloom: float = engine._ease_out_back(clampf(near / 0.14, 0.0, 1.0))
		var spin_center: Vector2 = engine.SPIN_AT
		var spin_scale: float = spin_bloom
		var spin_alpha: float = clampf(near / 0.10, 0.0, 1.0)
		if stage_exit > 0.0:
			var ex_e: float = stage_exit * stage_exit * (3.0 - 2.0 * stage_exit)
			spin_center = engine.SPIN_AT.lerp(Vector2(200.0, 146.0), ex_e)
			spin_scale = maxf(0.0, 1.0 - ex_e)
			spin_alpha = 1.0 - smoothstep(0.65, 1.0, stage_exit)
		if spin_scale > 0.02 and spin_alpha > 0.01:
			var extra_rot: float = 0.0 if is_finale else stage_exit * stage_exit * 9.0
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
		if stage_exit > 0.20:
			var fin_u: float = clampf((stage_exit - 0.20) / 0.80, 0.0, 1.0)
			# Soft aura & ripple welcoming the detaching cursor into exact Pong serve center (200, 146)
			g.global_alpha = fin_u * 0.16
			g.disc(200.0, 146.0, lerpf(18.0, 11.0, fin_u), accent_hex)
			g.global_alpha = (1.0 - fin_u) * 0.78
			g.set_stroke(accent_hex)
			g.line_width = 2.6 * (1.0 - fin_u) + 0.8
			g.begin_path()
			g.arc(spin_center.x, spin_center.y, 10.0 + fin_u * 85.0, 0.0, TAU)
			g.stroke()
			g.line_width = 1.0
			g.global_alpha = 1.0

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
		var lbl_a: float = smoothstep(0.08, 0.24, near) * (1.0 - smoothstep(0.76, 0.94, near))
		if lbl_a > 0.01:
			g.global_alpha = lbl_a
			gfx.mid("FINALE" if is_finale else "PONG", 200.0, lerpf(16.0, 54.0, morph_pong) - (1.0 - lbl_a) * 10.0, accent_hex, 2.2, "#000000")
			if done:
				var pop_d: float = clampf((float(tp["t"]) - float(tp["cleared"])) / 0.15, 0.0, 1.0)
				g.global_alpha = pop_d * clampf(4.0 - (float(tp["t"]) - float(tp["cleared"])) * 4.0, 0.0, 1.0)
				engine.Arena.skin_pic(engine, gfx, g, "spin-clear", spin_center.x, spin_center.y - 14.0, 140.0 * (1.3 - 0.3 * pop_d))
				draw_spinner_bonus(gfx, g, spin_center, int(tp.get("bonus_pts", 0)), float(tp.get("bonus_pop", 0.0)), lbl_a)
		if s.extra_rush:
			var sc_s20: String = ExtraScore.fmt_score(s.extra_score.compute_score(false, s.hearts))
			g.global_alpha = lbl_a
			gfx.mid(sc_s20, 200.0, 6.0, ArcadeGfx.P["sun"], 1.3, "#000000")
		g.global_alpha = 1.0
		# Intentional (owner, 2026-12-29): right at the end of RX -> Pong, player loses cursor control and THAT SAME
		# standardized cursor smoothly detaches from the hand and glides to (200, 146) to become the Pong ball!
		if stage_exit <= 0.001:
			tp["detach_from"] = engine.aim_at(s)
			tp["detach_trail"] = (tp["trail"] as Array).duplicate()
			if run > 0.25 and (tp["trail"] as Array).size() > 1:
				engine._draw_cursor(gfx, skin, tp["trail"], null, 90.0 + 170.0 * fast, engine.STD_CURSOR_W)
			engine.Arena.draw_pointer(engine, s, gfx, skin, 1.0)
		else:
			detach_cursor(engine, gfx, skin, tp.get("detach_from", engine.aim_at(s)), Vector2(200.0,146.0), stage_exit, tp.get("detach_trail", []))
		return

	# === REGULAR 19 MAPS SPINNER (Unified River-to-Sea A->B->C->D->E->F entry matching S20 Pong -> RX!) ===
	var reg_morph_pong: float = 1.0 - smoothstep(0.04, 0.42, near)
	var reg_top_m: float = lerpf(0.0, 46.0, reg_morph_pong)
	var reg_bot_m: float = lerpf(256.0, 246.0, reg_morph_pong)
	var reg_exit: float = smoothstep(0.76, 1.0, near)

	# 1. Stage A->C: Continuous viewport expansion (46..246 -> 0..256) onto full-screen osu! RELAX floor (#05040b)
	g.global_alpha = 0.78 + 0.22 * smoothstep(0.0, 0.28, near)
	gfx.rect(-ArcadeGfx.SIDE, reg_top_m, ArcadeGfx.WW, reg_bot_m - reg_top_m, "#05040b")
	if reg_top_m > 0.2:
		g.global_alpha = smoothstep(0.0, 0.22, near)
		gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, reg_top_m, "#05060f")
	if reg_bot_m < 255.8:
		g.global_alpha = smoothstep(0.0, 0.22, near)
		gfx.rect(-ArcadeGfx.SIDE, reg_bot_m, ArcadeGfx.WW, 256.0 - reg_bot_m, "#05060f")
	g.global_alpha = 1.0
	if s.extra_rush and near < 0.30:
		r.draw_s20_pong_hud_depart(near)

	# 2. Stage A: Pong center dashed net & neon rails unzipping inward toward center
	var reg_rail_u: float = 1.0 - smoothstep(0.02, 0.32, near)
	if reg_rail_u > 0.01:
		var half_rw_r: float = 228.0 * reg_rail_u
		g.global_alpha = 0.72 * reg_rail_u
		gfx.rect(200.0 - half_rw_r, reg_top_m, half_rw_r * 2.0, 1.5, "#00eeff")
		gfx.rect(200.0 - half_rw_r, reg_bot_m - 1.5, half_rw_r * 2.0, 1.5, "#00eeff")
		var net_span_r: float = 98.0 * reg_rail_u
		g.global_alpha = 0.44 * reg_rail_u
		for ny in range(50, 246, 12):
			if absf(float(ny) - 146.0) <= net_span_r:
				gfx.rect(199.0, float(ny), 2.0, 6.0, "#ff66ab")
		g.global_alpha = 1.0

	# 3. Stage A->B: Both equipped Pong paddles gracefully glide off-screen as the arena opens up
	var pad_out: float = smoothstep(0.04, 0.30, near)
	if pad_out < 0.99:
		var p_bar_reg: String = r.game.save.equipped_bar if (r.game != null and r.game.save != null) else "vert"
		var px_r: float = PongArenaRenderer.wide_x(16.0) - 4.0 - pad_out * 36.0
		var bx_r: float = PongArenaRenderer.wide_x(384.0) - 4.0 + pad_out * 36.0
		g.global_alpha = 1.0 - pad_out
		r.barres.draw_paddle(p_bar_reg, px_r, float(tp.get("me0", s.me)), s.half(0), now, (1.0 - pad_out) * 0.4, false)
		r.barres.draw_paddle(s.ai_id, bx_r, float(tp.get("them0", s.them)), s.half(1), now, (1.0 - pad_out) * 0.4, true)
		g.global_alpha = 1.0

	# 4. Stage A: Captured Pong ball & trail arcing smoothly into SPIN_AT before blooming the spinner
	var reg_ball_u: float = clampf(near / 0.10, 0.0, 1.0)
	if reg_ball_u < 1.0:
		var rb0: Vector2 = tp.get("ball0", Vector2(200.0, 146.0))
		var rctrl := Vector2((rb0.x + engine.SPIN_AT.x) * 0.5, minf(rb0.y, engine.SPIN_AT.y) - 34.0)
		var re_b: float = reg_ball_u * reg_ball_u * (3.0 - 2.0 * reg_ball_u)
		var rpts: Array[Vector2] = []
		for ri in range(6):
			var ru: float = maxf(0.0, re_b - float(ri) * 0.04)
			rpts.append(engine._quad_bezier(rb0, rctrl, engine.SPIN_AT, ru))
		if reg_ball_u < 0.55:
			for old_pt in tp.get("ball_trail0", []):
				if rpts.size() >= 14:
					break
				rpts.append(old_pt)
		engine._draw_cursor(gfx, skin, rpts, null, lerpf(80.0, 42.0, reg_ball_u), engine.STD_CURSOR_W)

	# 5. Stage C->D: Exact RELAX HUD docking pixel-exact onto _draw_rx coordinates (zero frame-1 pop!)
	var reg_hud: float = smoothstep(0.42, 0.82, near)
	if reg_hud > 0.01:
		var ease_rh: float = 1.0 - pow(1.0 - reg_hud, 3.0)
		g.global_alpha = ease_rh
		engine.Arena.skin_text(engine, gfx, g, "100.0%", lerpf(470.0, 424.0, ease_rh), 8.0, 15.0, true)
		if s.extra_rush:
			var rx_x_r: float = lerpf(-170.0, -22.0, ease_rh)
			var p_max_r: int = maxi(1, s.limit(1))
			var p_fr_r: float = clampf(s.extra_hp_vis, 0.0, 1.0)
			var p_hp_r: int = roundi(p_fr_r * float(p_max_r))
			g.set_fill("#0d0718")
			g.begin_path()
			g.arc(rx_x_r + 12.0, 16.0, 11.0, 0.0, TAU)
			g.fill()
			gfx.img("arch-cool" if p_fr_r > 0.25 else "arch-panik", rx_x_r + 3.0, 7.0, 18.0)
			g.set_stroke("#ff0088")
			g.line_width = 1.6
			g.begin_path()
			g.arc(rx_x_r + 12.0, 16.0, 11.0, 0.0, TAU)
			g.stroke()
			var ll_r: float = maxf(14.0, 96.0 * p_fr_r)
			gfx.rect(rx_x_r + 26.0, 10.0, ll_r, 1.5, "#00eeff")
			g.set_stroke("#00eeff")
			g.line_width = 1.3
			g.begin_path()
			g.arc(rx_x_r + 26.0 + ll_r + 2.0, 10.75, 2.0, 0.0, TAU)
			g.stroke()
			MapSelect._lean(g, rx_x_r + 26.0, 15.0, 96.0, 6.0, "#180922", 3.0)
			if p_fr_r > 0.01:
				MapSelect._lean(g, rx_x_r + 26.0, 15.0, 96.0 * p_fr_r, 6.0, "#ff0088" if p_fr_r > 0.25 else "#ff2f4f", 3.0)
			gfx.draw_text("%d/%d" % [p_hp_r, p_max_r], rx_x_r + 126.0, 16.0, "#ffffff" if p_fr_r > 0.25 else "#ff5577")
			g.line_width = 1.0
		else:
			var fx_r: float = lerpf(-60.0, engine.FACE.x, ease_rh)
			var life: float = clampf(1.0 - float(tp["bar"]) / float(s.limit(0)), 0.0, 1.0)
			gfx.img(s.ai_id, fx_r - 15.0, engine.FACE.y - 15.0, 30.0)
			gfx.rect(fx_r - 5.0, 72.0, 10.0, 132.0, "#5a4a2a")
			gfx.rect(fx_r - 4.0, 73.0, 8.0, 130.0, "#12060a")
			gfx.rect(fx_r - 4.0, 73.0 + 130.0 * (1.0 - life), 8.0, 130.0 * life, "#c21f3c")
		g.global_alpha = 1.0

	# 6. Stage B->E->F: Interactive Spinner blooming from ball impact -> sweeping straight into RELAX Note #1!
	var reg_n0_pos: Vector2 = tp.get("n0_pos", Vector2(200.0, 128.0))
	var reg_n0_col: String = str(tp.get("n0_col", "#ff66ab"))
	var pink := Color("#ff66ab")
	var accent_hex: String = "#ff66ab"
	var spin_bloom_r: float = engine._ease_out_back(clampf((near - 0.07) / 0.11, 0.0, 1.0))
	var spin_center_r: Vector2 = engine.SPIN_AT
	var spin_scale: float = spin_bloom_r
	var spin_alpha: float = clampf((near - 0.06) / 0.08, 0.0, 1.0)
	if reg_exit > 0.0:
		var ctrl_rn := Vector2((engine.SPIN_AT.x + reg_n0_pos.x) * 0.5, minf(engine.SPIN_AT.y, reg_n0_pos.y) - 28.0)
		var ex_r: float = reg_exit * reg_exit * (3.0 - 2.0 * reg_exit)
		spin_center_r = engine._quad_bezier(engine.SPIN_AT, ctrl_rn, reg_n0_pos, ex_r)
		spin_scale = maxf(0.0, 1.0 - ex_r)
		spin_alpha = 1.0 - smoothstep(0.62, 1.0, reg_exit)
	if spin_scale > 0.02 and spin_alpha > 0.01:
		var extra_rot_r: float = reg_exit * reg_exit * 9.0
		gfx.light(func() -> void:
			for i in range(3):
				g.global_alpha = spin_alpha * (0.04 + 0.11 * near + 0.09 * minf(1.0, kick))
				g.disc(spin_center_r.x, spin_center_r.y, (48.0 + float(i) * (14.0 + 10.0 * fast)) * spin_scale, "#ff66ab")
			for w in tp["waves"]:
				g.global_alpha = spin_alpha * 0.70 * pow(1.0 - float(w), 2.0)
				g.line_width = 1.0 + 4.0 * (1.0 - float(w))
				g.set_stroke("#ffffff")
				g.begin_path()
				g.arc(spin_center_r.x, spin_center_r.y, 50.0 + 120.0 * sqrt(float(w)), 0.0, TAU)
				g.stroke()
			for i in range(14):
				var turned: float = float(tp["rot"]) * (0.5 + 0.11 * float(i % 5)) + float(i) * 2.4 + extra_rot_r
				g.global_alpha = spin_alpha * 0.36 * fast * fast
				g.line_width = 1.0 + float(i % 3) * 0.6
				g.set_stroke("#ff9ac4" if i % 2 == 0 else "#ffffff")
				g.begin_path()
				g.arc(spin_center_r.x, spin_center_r.y, (92.0 + float((i * 37) % 70)) * spin_scale, turned, turned + 0.35 + 0.9 * fast)
				g.stroke())
		var disc: float = 200.0 * (1.0 + 0.06 * minf(1.3, kick)) * spin_scale
		for i in range(2, 0, -1):
			if fast > 0.12:
				g.global_alpha = spin_alpha * 0.38 * fast / float(i)
				engine.Arena.skin_pic(engine, gfx, g, "spin-circle", spin_center_r.x, spin_center_r.y, disc, null, float(tp["rot"]) + extra_rot_r - float(tp["vel"]) * 0.011 * float(i))
		g.global_alpha = spin_alpha
		engine.Arena.skin_pic(engine, gfx, g, "spin-circle", spin_center_r.x, spin_center_r.y, disc, null, float(tp["rot"]) + extra_rot_r)
		g.line_width = maxf(1.0, 5.0 * spin_scale)
		for i in range(int(sp_n)):
			var a0: float = -PI / 2.0 + TAU * float(i) / sp_n + 0.05
			var lap: float = float(tp["turns"]) - floorf(float(tp["turns"]) / sp_n) * sp_n
			var full: float = clampf(lap - float(i), 0.0, 1.0)
			g.global_alpha = spin_alpha * (0.9 if done else 0.25)
			g.set_stroke(accent_hex if done else "#5a6984")
			g.begin_path()
			g.arc(spin_center_r.x, spin_center_r.y, 53.0 * spin_scale, a0, a0 + TAU / sp_n - 0.1)
			g.stroke()
			if full > 0.01:
				g.global_alpha = spin_alpha
				g.set_stroke("#" + (Color("#ffd23f") if done else pink.lerp(Color.WHITE, 0.55 * minf(1.0, kick))).to_html(false))
				g.begin_path()
				g.arc(spin_center_r.x, spin_center_r.y, 53.0 * spin_scale, a0, a0 + (TAU / sp_n - 0.1) * full)
				g.stroke()
		g.line_width = 1.0
		var face: Texture2D = gfx.get_img(s.ai_id)
		if face != null:
			var fw: float = float(face.get_width())
			var fh: float = float(face.get_height())
			var z: float = 84.0 * (1.0 + 0.16 * minf(1.3, kick)) * spin_scale
			g.save()
			g.translateXY(spin_center_r.x + sin(run * 31.0) * 2.6 * fast, spin_center_r.y + cos(run * 27.0) * 2.0 * fast)
			g.rotateRad(sin(run * 13.0) * 0.3 * fast + signf(float(tp["vel"])) * 0.14 * fast)
			g.global_alpha = spin_alpha * 0.22
			g.draw_image(face, -z * 0.5, -z * 0.5, z, z)
			g.global_alpha = spin_alpha
			if u > 0.01:
				g.draw_image_region(face, 0.0, fh * (1.0 - u), fw, fh * u, -z * 0.5, z * (0.5 - u), z, z * u)
			g.restore()
	if reg_exit > 0.20:
		var fin_r: float = clampf((reg_exit - 0.20) / 0.80, 0.0, 1.0)
		g.global_alpha = sin(fin_r * PI) * 0.72
		g.set_stroke(reg_n0_col)
		g.line_width = lerpf(3.0, 1.6, fin_r)
		g.begin_path()
		g.arc(reg_n0_pos.x, reg_n0_pos.y, lerpf(engine.radius * 3.4, engine.radius * 1.15, fin_r), 0.0, TAU)
		g.stroke()
		g.global_alpha = sin(fin_r * PI) * 0.22
		g.disc(reg_n0_pos.x, reg_n0_pos.y, engine.radius * 0.95, reg_n0_col)
		g.line_width = 1.0
		g.global_alpha = 1.0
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
	if run < 2.5 and int(tp["hits"]) < 3:
		g.global_alpha = show * (1.0 - reg_exit)
		gfx.mid("TOURNE !", 200.0, 14.0, "#ffffff", 3.0, "#000000")
	if done:
		var pop: float = clampf((float(tp["t"]) - float(tp["cleared"])) / 0.15, 0.0, 1.0)
		g.global_alpha = pop * clampf(4.0 - (float(tp["t"]) - float(tp["cleared"])) * 4.0, 0.0, 1.0) * (1.0 - reg_exit)
		engine.Arena.skin_pic(engine, gfx, g, "spin-clear", spin_center_r.x, spin_center_r.y - 14.0, 150.0 * (1.3 - 0.3 * pop))
		draw_spinner_bonus(gfx, g, spin_center_r, int(tp.get("bonus_pts", 0)), float(tp.get("bonus_pop", 0.0)), 1.0 - reg_exit)
	if s.extra_rush:
		var sc_reg: String = ExtraScore.fmt_score(s.extra_score.compute_score(false, s.hearts))
		g.global_alpha = show * (1.0 - reg_exit)
		gfx.mid(sc_reg, 200.0, 6.0, ArcadeGfx.P["sun"], 1.3, "#000000")
	g.global_alpha = 1.0
	if run > 0.35 and (tp["trail"] as Array).size() > 1:
		engine._draw_cursor(gfx, skin, tp["trail"], null, lerpf(90.0 + 170.0 * fast, 72.0, reg_exit), engine.STD_CURSOR_W)
	engine.Arena.draw_pointer(engine, s, gfx, skin, minf(1.0, run / 0.35))


# Shared osu!-style golden spinner bonus readout (+1 000, +2 000...) drawn below any playable spinner once cleared.
static func draw_spinner_bonus(gfx: ArcadeGfx, g: Canvas2D, center: Vector2, bonus_pts: int, bonus_pop: float, alpha: float) -> void:
	if bonus_pts <= 0 or alpha <= 0.01:
		return
	var sc: float = 2.0 + 0.55 * clampf(bonus_pop, 0.0, 1.0)
	g.global_alpha = alpha
	gfx.mid("+" + ExtraScore.fmt_score(bonus_pts), center.x, center.y + 62.0 - bonus_pop * 4.0, "#ffd23f", sc, "#000000")
	g.global_alpha = 1.0

static func detach_cursor(engine, gfx: ArcadeGfx, skin: Canvas2D, from_p: Vector2, to_p: Vector2, stage_exit: float, trail: Array = []) -> void:
	var detach_u: float = stage_exit * stage_exit * (3.0 - 2.0 * stage_exit)
	var ctrl_d: Vector2 = from_p.lerp(to_p, 0.5) + Vector2(0.0, -26.0 * clampf(from_p.distance_to(to_p) / 140.0, 0.25, 1.0))
	var detach_pts: Array[Vector2] = []
	for di in range(6):
		var du: float = maxf(0.0, detach_u - float(di) * 0.05)
		detach_pts.append(engine._quad_bezier(from_p, ctrl_d, to_p, du))
	if detach_u < 0.75:
		for old_pt in trail:
			if detach_pts.size() >= 18:
				break
			detach_pts.append(old_pt)
	engine._draw_cursor(gfx, skin, detach_pts, null, lerpf(110.0, 24.0, detach_u), engine.STD_CURSOR_W)
