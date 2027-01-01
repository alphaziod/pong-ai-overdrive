extends RefCounted

static func draw_rx(engine, s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, skin: Canvas2D, beats: bool) -> void:
	var c: float = (engine.clock_time(s) - float(engine.rx["c0"])) if s.song_clock_live else float(engine.rx.get("c", 0.0))
	engine._wide = 1.0
	engine.radius = engine.BIG
	var ar: float = engine.AR # the one of the map, like its circles (CS 4): never ours
	var pre: float = 1.2 - 0.15 * (ar - 5.0)
	var fade_in: float = maxf(0.1, 0.8 - 0.1 * (ar - 5.0)) # exact osu! TimeFadeIn (AR >= 5)
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H)
	g.clip()
	var shown: float = 1.0 if engine.rx.has("had") else clampf(float(engine.rx["t"]) * 4.0, 0.0, 1.0)
	g.global_alpha = shown
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
	# Intentional (owner, 2026-12-26): RELAX is osu!, nothing of the arena is left, not even the picture of the map, which is its floor.
	var song_t: float = c if engine.is_manual_song() else engine.RX0 + c
	if not engine.s20.is_empty():
		engine.draw_s20_background(gfx, g, true, beats)
	var rx_song_t: float = song_t - engine.LAG
	if beats and engine.is_kiai_song(rx_song_t):
		var beat: Vector2 = engine.beat_grid(song_t)
		var ku: float = fposmod((song_t - beat.x) / maxf(0.1, beat.y), 1.0)
		var kp: float = pow(1.0 - ku, 1.75)
		var kon: float = engine.kiai_onset_song(rx_song_t)
		var kcol: String = "#00eeff" if s.extra_rush else "#ff66ab"
		var kcol2: String = "#ff66ab" if s.extra_rush else "#ffd1e6"
		var ka: float = shown * (0.22 + 0.58 * kp + 0.18 * kon)
		for i in range(6):
			g.global_alpha = minf(0.10, ka * 0.06 * float(6 - i) / 6.0)
			gfx.rect(-ArcadeGfx.SIDE, float(i * 3), ArcadeGfx.WW, 3.0, kcol if i >= 2 else kcol2)
			gfx.rect(-ArcadeGfx.SIDE, ArcadeGfx.H - float((i + 1) * 3), ArcadeGfx.WW, 3.0, kcol if i >= 2 else kcol2)
		g.global_alpha = minf(0.36, ka * 0.30)
		gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, 1.5, kcol2)
		gfx.rect(-ArcadeGfx.SIDE, ArcadeGfx.H - 1.5, ArcadeGfx.WW, 1.5, kcol2)
		for k_i in range(10):
			var ph: float = fposmod(float(engine.rx["t"]) * (0.6 + float(k_i % 3) * 0.2) + float(k_i) * 0.41, 1.0)
			var sx: float = -ArcadeGfx.SIDE + 16.0 + fposmod(float(k_i) * 53.3, ArcadeGfx.WW - 32.0)
			var sy: float = (4.0 + ph * 12.0) if k_i % 2 == 0 else (ArcadeGfx.H - 4.0 - ph * 12.0)
			g.global_alpha = minf(0.42, sin(ph * PI) * shown * (0.28 + 0.42 * kp))
			gfx.rect(sx - 1.5, sy - 0.5, 3.0, 1.0, "#ffffff")
			gfx.rect(sx - 0.5, sy - 1.5, 1.0, 3.0, "#ffffff")
	g.global_alpha = 1.0
	if not s.extra_rush:
		for p in engine.rx["pops"]: # each good click flies to the boss, under the circles
			var fly: float = float(p["a"]) / engine.FLY
			if str(p["t"]) == "hit" and fly >= 0.0 and fly < 1.0:
				var from := Vector2(float(p["x"]), float(p["y"]))
				for tail in range(5):
					var u_f: float = maxf(0.0, fly - float(tail) * 0.05)
					var at_f: Vector2 = from.lerp(engine.FACE, u_f * u_f)
					g.global_alpha = 0.5 * (1.0 - float(tail) / 5.0)
					g.disc(at_f.x, at_f.y, 2.6 - float(tail) * 0.4, str(p["c"]))
	g.global_alpha = 1.0
	var N_arr: Array = engine.rx["N"]
	var vis: Array = []
	for i in range(int(engine.rx["i"]), N_arr.size()):
		var n_cand: Dictionary = N_arr[i]
		var lead_lim: float = maxf(pre, engine.S20_LEAD + 0.05) if (not engine.s20.is_empty() and bool(n_cand.get("river_born", false))) else pre
		if float(n_cand["T"]) >= c + lead_lim:
			break
		vis.append(n_cand)
	for i in range(maxi(1, int(engine.rx["i"])), N_arr.size()):
		var to: Dictionary = N_arr[i]
		if float(to["T"]) >= c + 1.2:
			break
		if int(to["n"]) == 1: # a new combo
			continue
		var fr: Dictionary = N_arr[i - 1]
		var out := Vector2(float(fr["x"]), float(fr["y"]))
		if fr.has("P") and int(fr["times"]) % 2 == 1:
			out = Vector2(float(fr["P"][-1][0]), float(fr["P"][-1][1]))
		engine.Arena.follow_points(engine, gfx, g, out, Vector2(float(to["x"]), float(to["y"])), maxf(float(fr["T"]), float(fr["z"])) - c, float(to["T"]) - c)
	for i in range(vis.size() - 1, -1, -1):
		var n: Dictionary = vis[i]
		var nT: float = float(n["T"])
		var is_born: bool = not engine.s20.is_empty() and bool(n.get("river_born", false))
		var a: float = 1.0 if is_born else clampf((pre - (nT - c)) / fade_in if (nT - c < pre) else 0.0, 0.0, 1.0)
		if n.has("P") and c < float(n["z"]) + 0.15:
			var gone: float = 1.0 - clampf((c - float(n["z"])) / 0.15, 0.0, 1.0)
			var way_in: float = 1.0 if is_born else clampf((pre - (nT - c)) / 0.08, 0.0, 1.0) # Intentional (owner): the whole way is there at once, before the circle is
			engine.Arena.draw_body(engine, g, n, float(n["L"]), way_in * gone)
			# Draw remaining slider ticks along the body
			var ticks: Array = n.get("ticks", [])
			for ti_k in range(int(n.get("tick_i", 0)), ticks.size()):
				var t_dot: float = float(ticks[ti_k])
				if t_dot > c:
					var tp_dot: Vector2 = engine.rx_point(n, t_dot)
					g.global_alpha = a * gone * 0.75
					g.disc(tp_dot.x, tp_dot.y, maxf(1.8, engine.radius * 0.11), "#ffffff")
			var times_n: int = int(n["times"])
			if times_n > 1:
				var P: Array = n["P"]
				var span_cur: int = 0 if c < nT else mini(times_n - 1, int(floor(clampf((c - nT) / maxf(1e-4, float(n["z"]) - nT), 0.0, 0.9999) * float(times_n))))
				var rem_reps: int = times_n - 1 - span_cur
				if rem_reps >= (1 if span_cur % 2 == 0 else 2): # reverse arrow on tail, hidden as soon as the ball bounces off it
					var pz: Array = P[P.size() - 1]
					var pw: Array = P[P.size() - 2]
					g.global_alpha = a * gone
					engine.Arena.skin_pic(engine, gfx, g, "arrow", float(pz[0]), float(pz[1]), engine.radius * 1.5, null, atan2(float(pw[1]) - float(pz[1]), float(pw[0]) - float(pz[0])))
				if times_n >= 3 and rem_reps >= (1 if span_cur % 2 == 1 else 2): # reverse arrow on head for 3+ pass sliders
					var p0: Array = P[0]
					var p1: Array = P[1]
					g.global_alpha = a * gone
					engine.Arena.skin_pic(engine, gfx, g, "arrow", float(p0[0]), float(p0[1]), engine.radius * 1.5, null, atan2(float(p1[1]) - float(p0[1]), float(p1[0]) - float(p0[0])))
			if c >= nT:
				var bpos: Vector2 = engine.rx_point(n, c)
				var grip: float = float(n["grip"])
				if grip > 0.0:
					g.global_alpha = grip * gone
					engine.Arena.skin_pic(engine, gfx, g, "follow", bpos.x, bpos.y, engine.radius * lerpf(2.8, 6.6, grip), engine.SOFT)
					var s_prog: float = clampf((c - nT) / maxf(0.05, float(n["z"]) - nT), 0.0, 1.0)
					g.global_alpha = grip * gone * 0.85
					g.set_stroke("#00eeff" if s_prog < 0.85 else "#ffd23f")
					g.line_width = 2.2
					g.begin_path()
					g.arc(bpos.x, bpos.y, engine.radius * 1.32, -PI * 0.5, -PI * 0.5 + TAU * s_prog)
					g.stroke()
					g.line_width = 1.0
				g.global_alpha = gone
				engine.Arena.skin_pic(engine, gfx, g, "ball", bpos.x, bpos.y, engine.radius * 4.2, engine.SOFT)
		if int(n["head"]) == 0 or c >= nT and int(n["head"]) > 0:
			continue
		engine.Arena.draw_circle(engine, gfx, g, float(n["x"]), float(n["y"]), int(n["n"]), str(n["c"]), a, 1.0, "s" if n.has("P") else "")
		var rt: float = nT - c
		if rt > 0.0:
			g.global_alpha = a * 0.75
			engine.Arena.skin_pic(engine, gfx, g, "ring", float(n["x"]), float(n["y"]), engine.radius * 2.0 * (1.0 + 3.0 * rt / pre), str(n["c"]))
	for p in engine.rx["pops"]:
		var pa: float = float(p["a"])
		if pa < 0.0:
			continue
		var u_p: float = pa / 0.6
		var pk: String = str(p["t"])
		if pk == "hit":
			var k_h: float = clampf(pa / 0.24, 0.0, 1.0)
			if k_h < 1.0:
				engine.Arena.draw_circle(engine, gfx, g, float(p["x"]), float(p["y"]), 0, str(p["c"]), 0.6 * (1.0 - k_h), 1.0 + k_h * 0.4, str(p.get("k", "")))
		else:
			g.global_alpha = 1.0 - u_p * u_p
			engine.Arena.skin_pic(engine, gfx, g, pk, float(p["x"]), float(p["y"]) + (u_p * u_p * 14.0 if pk == "miss" else -u_p * 8.0), 44.0 if pk == "miss" else 32.0)
	# Active osu! spinner rendering in manual Final Boss Song mode
	var is_man_draw: bool = bool(engine.rx.get("manual", false))
	if is_man_draw:
		for sp in engine.rx.get("spins", []):
			var t0: float = float(sp["t0"])
			var t1: float = float(sp["t1"])
			if c >= t0 - 0.35 and c <= t1 + 0.2:
				var sp_a: float = clampf((c - (t0 - 0.35)) / 0.35, 0.0, 1.0) * clampf((t1 + 0.2 - c) / 0.2, 0.0, 1.0)
				var sp_u: float = clampf((c - t0) / maxf(0.1, t1 - t0), 0.0, 1.0)
				var sp_prog: float = clampf(float(sp["turns"]) / maxf(1.0, float(sp["need"])), 0.0, 1.0)
				g.global_alpha = sp_a * 0.9
				engine.Arena.skin_pic(engine, gfx, g, "spin-circle", engine.SPIN_AT.x, engine.SPIN_AT.y, 170.0, null, float(sp["rot"]))
				g.set_stroke("#00eeff" if not bool(sp["done"]) else "#3dffb0")
				g.line_width = 2.5
				g.begin_path()
				g.arc(engine.SPIN_AT.x, engine.SPIN_AT.y, maxf(12.0, 88.0 * (1.0 - sp_u)), 0.0, TAU)
				g.stroke()
				g.set_stroke("#ff66ab" if not bool(sp["done"]) else "#ffd23f")
				g.line_width = 4.0
				g.begin_path()
				g.arc(engine.SPIN_AT.x, engine.SPIN_AT.y, 44.0, -PI * 0.5, -PI * 0.5 + TAU * sp_prog)
				g.stroke()
				g.line_width = 1.0
				if bool(sp["done"]):
					engine.Arena.skin_pic(engine, gfx, g, "spin-clear", engine.SPIN_AT.x, engine.SPIN_AT.y - 16.0, 120.0)
					engine.TransitionView.draw_spinner_bonus(gfx, g, engine.SPIN_AT, int(sp.get("bonus_pts", 0)), float(sp.get("bonus_pop", 0.0)), sp_a)
				elif c >= t0:
					gfx.mid("MAINTIENS ET TOURNE !", engine.SPIN_AT.x, engine.SPIN_AT.y - 54.0, "#ffffff", 2.0, "#000000")
				g.global_alpha = 1.0
	engine.S20Visuals.draw_s20_sparks(engine, gfx, g, true)
	var built: float = 1.0 if engine.rx.has("had") else float(engine.rx["t"]) / 0.28
	var trail: Array = engine.rx["trail"] if built >= 1.0 else []
	var c_pop_rx: float = float(engine.rx.get("cursor_pop", 0.0))
	var cur_w_rx: float = engine.RX_CURSOR_W * (1.0 + 0.24 * c_pop_rx)
	if trail.size() > 1:
		engine._draw_cursor(gfx, skin, trail, null, 72.0, engine.RX_CURSOR_W)
	g.global_alpha = 1.0
	BuiltCursor.draw(gfx, skin, gfx.get_img("osu-cursor"), engine.aim_at(s).x, s.cur_pos.y, cur_w_rx, built)
	if is_man_draw:
		engine.S20Visuals.draw_ur_bar(engine, gfx, g, 245.0)
		if float(engine.rx.get("milestone_t", 0.0)) > 0.0:
			var mu: float = clampf(float(engine.rx["milestone_t"]) / 0.65, 0.0, 1.0)
			g.global_alpha = sin(mu * PI) * 0.85
			gfx.mid("%dx COMBO!" % int(engine.rx.get("milestone_n", 25)), 200.0, 32.0 - (1.0 - mu) * 8.0, "#ffd23f", 2.0, "#000000")
			g.global_alpha = 1.0
	if built < 1.0:
		gfx.mid("SOURIS EN CONSTRUCTION", clampf(engine.aim_at(s).x, 70.0, 330.0), s.cur_pos.y + (36.0 if s.cur_pos.y < 200.0 else -44.0), "#ff66ab", 1.0, "#000000")
	var done_cnt: int = engine._rx_done_count()
	var pct: float = 100.0 * float(engine.rx["sum"]) / float(300 * done_cnt) if done_cnt > 0 else 100.0
	engine.Arena.skin_text(engine, gfx, g, "%.1f%%" % pct, 424.0, 8.0, 15.0, true)
	if s.extra_rush:
		# Live smooth osu!-style Mode Extra 100 HP bar at top-left during RELAX (glides smoothly both down & up).
		var p_max: int = maxi(1, s.limit(1))
		var p_real: float = clampf(1.0 - float(s.score[1]) / float(p_max), 0.0, 1.0)
		var p_fr: float = clampf(s.extra_hp_vis, 0.0, 1.0)
		var p_hp: int = roundi(p_fr * float(p_max))
		var rx_x: float = -22.0
		var face_k: String = "arch-panik" if p_fr <= 0.25 else ("arch-hype" if int(engine.rx["combo"]) >= 12 else "arch-cool")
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
	if int(engine.rx["combo"]) > 0:
		var tall: float = 26.0 * (1.0 + 0.16 * float(engine.rx["up"]))
		engine.Arena.skin_text(engine, gfx, g, "%dx" % int(engine.rx["combo"]), -24.0, 246.0 - tall, tall)
	if not s.extra_rush:
		var hurt: float = float(engine.rx["hurt"]) # the boss takes the clicks: his face jumps and his life goes down
		var kick: float = hurt * 3.0
		gfx.img(s.ai_id, engine.FACE.x - 15.0 + kick, engine.FACE.y - 15.0, 30.0 + kick)
		var life: float = clampf(1.0 - float(engine.rx["bar"]) / float(s.limit(0)), 0.0, 1.0)
		gfx.rect(engine.FACE.x - 5.0, 72.0, 10.0, 132.0, "#5a4a2a")
		gfx.rect(engine.FACE.x - 4.0, 73.0, 8.0, 130.0, "#12060a")
		gfx.rect(engine.FACE.x - 4.0, 73.0 + 130.0 * (1.0 - life), 8.0, 130.0 * life, "#" + Color("#c21f3c").lerp(Color("#ff66ab"), hurt * 0.6).to_html(false))
		gfx.mid("-%d" % maxi(0, floori(float(engine.rx["bar"]) - float(s.score[0]) + 0.05)), engine.FACE.x, 208.0, "#ffffff", 3.0, "#000000")
		gfx.mid("PV", engine.FACE.x, 224.0, "#ff9ac4", 1.0, "#000000")
	var end_lim: float = float(engine.rx.get("out_end", engine.OUT))
	if is_man_draw:
		# Live 2-key overlay (K1 / K2) on the right side + remaining song timer at top center!
		var rem_s: int = maxi(0, ceili(end_lim - c))
		var hp_lbl: String = "%.1f" % float(engine.rx.get("hp_eff", engine.S20Health.s20_hp_effective()))
		gfx.draw_raw_text("SYS_404  %d:%02d  [HP %s]" % [rem_s / 60, rem_s % 60, hp_lbl], 200.0 - gfx.raw_text_width("SYS_404  %d:%02d  [HP %s]" % [rem_s / 60, rem_s % 60, hp_lbl]) * 0.5, 7.0, "#ff66ab")
		if s.extra_rush:
			var score_text := ExtraScore.fmt_score(s.extra_score.compute_score(false, s.hearts))
			gfx.draw_raw_text(score_text, 200.0 - gfx.raw_text_width(score_text) * 0.5, 16.0, ArcadeGfx.P["sun"])
		var kx: float = 396.0
		var ky0: float = 104.0
		for ki in range(2):
			var ky: float = ky0 + float(ki) * 32.0
			var is_h: bool = bool(engine.rx["key_held"][ki])
			var fl: float = float(engine.rx["key_flash"][ki])
			var kcol: String = "#00eeff" if ki == 0 else "#ff66ab"
			var klbl: String = str(engine.rx.get("k1_lbl" if ki == 0 else "k2_lbl", "W" if ki == 0 else "X"))
			gfx.rect(kx, ky, 26.0, 26.0, "#ffffff" if is_h else kcol)
			gfx.rect(kx + 2.0, ky + 2.0, 22.0, 22.0, kcol if (is_h or fl > 0.35) else "#120a24")
			gfx.draw_raw_text(klbl, kx + 13.0 - gfx.raw_text_width(klbl) * 0.5, ky + 5.0, "#090612" if is_h else "#ffffff")
			var cnt_s: String = str(int(engine.rx["key_count"][ki]))
			gfx.draw_raw_text(cnt_s, kx + 13.0 - gfx.raw_text_width(cnt_s) * 0.5, ky + 15.0, "#090612" if is_h else "#c8d0f0")
	gfx.rect(-ArcadeGfx.SIDE, 253.0, ArcadeGfx.WW * clampf(c / maxf(1.0, end_lim), 0.0, 1.0), 3.0, "#ff66ab")
	if is_man_draw:
		if c < (engine.health.first if engine.s20.is_empty() else engine.next_section()):
			engine.S20Visuals.s20_prompt(engine, gfx, engine.rx, 232.0)
		if not engine.s20.is_empty() and engine.s20.sections[engine.s20.next].end - c <= engine.S20_PONG_WARNING:
			gfx.mid("PONG  >>", 200.0, 234.0, "#66ccff", 1.5, "#000000")
		if not engine.s20.is_empty() and engine.s20.next == 0 and c > engine.health.first and c < 3.8:
			gfx.mid("MAINTIENS ET SUIS LE SLIDER", 200.0, 234.0, "#00eeff", 1.2, "#000000")
	elif not N_arr.is_empty():
		var w_t: float = float(N_arr[0]["T"]) - 0.35 - c
		if w_t > 0.0:
			g.global_alpha = clampf(w_t * 4.0, 0.0, 1.0)
			gfx.mid("MONTRE-MOI TON AIM !", 200.0, 116.0, "#ff66ab", 3.0, "#000000")
			gfx.mid("RELAX : VISE A LA SOURIS, NE CLIQUE PAS", 200.0, 142.0, "#ffffff", 1.0, "#000000")
			gfx.mid("%s, AR %.1f" % [engine.DIFF, ar], 200.0, 154.0, "#c38bff", 1.0, "#000000")
	g.restore()
	g.global_alpha = 1.0
