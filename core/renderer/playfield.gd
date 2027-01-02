extends RefCounted

const SPEED_LINE_START_PX_PER_SEC: float = 330.0
const SPEED_LINE_RANGE_PX_PER_SEC: float = 420.0

# Intentional (Saya): in both tricks of ChatGPT the real ball is red, among the invented ones and among the three paddles.
static func is_real(view: PongArenaRenderer, b: PongBall) -> bool:
	return b.vx < 0.0 and not view.fight.fakes.items.is_empty()

static func mark_real(view: PongArenaRenderer, at: Vector2) -> void:
	view.gfx.light(func() -> void:
		view.canvas.global_alpha = 0.22
		view.gfx.stamp(at.x, at.y, 9.0, "#ff2038")
	)
	view.canvas.global_alpha = 1.0
	view.gfx.stamp(at.x, at.y, 4.0, "#ff2038")
	view.gfx.stamp(at.x, at.y, 2.0, "#ff8f9c")

# overdrive.js:158-165 - TRIO.draw (no red tell; all 3 paddles visibly charge their white-laser spell before firing)
static func draw_trio(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	var m: float = view.fight.half(1)
	if view.fight.trio.active():
		var curr_t: float = float(view.fight.trio.current["t"])
		var draw_t: float = lerpf(view.prev_trio_t, curr_t, view.interp_alpha) if view.prev_trio_active else curr_t
		var real_idx: int = int(view.fight.trio.current["real"])
		var end_t: float = float(view.fight.trio.current["end"])
		var k: float = clampf((draw_t - 0.35) / maxf(0.01, end_t - 0.35), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(view.now * (10.0 + 28.0 * k))
		for i in range(3):
			var y: float = view.fight.trio.paddle_y_at(i, draw_t)
			var jitter: float = sin(view.now * 67.0 + float(i) * 2.1) * maxf(0.0, k - 0.65) * 3.0
			var cy: float = y + jitter
			if i != real_idx:
				view.barres.draw_paddle("openai", 378.0, y, m, view.now, k * 0.55, true)
			# Spell charge visuals: converging sparks, contracting focus ring, growing white flare, and charge gauge
			if draw_t > 0.35:
				view.gfx.light(func() -> void:
					g.global_alpha = 0.12 + k * 0.34
					view.gfx.stamp(366.0, cy, 8.0 + roundf(k * 9.0), "#d8f8ff")
					g.global_alpha = 0.2 + k * 0.55
					g.set_stroke("#ffffff" if pulse > 0.5 else "#9ef6ff")
					g.line_width = 1.0 + k * 1.4
					g.begin_path()
					g.arc(366.0, cy, maxf(4.5, 22.0 * (1.0 - k * 0.78)), 0.0, TAU)
					g.stroke()
					# Converging energy sparks pulled into the charging core
					for sp in range(6):
						var phase: float = fposmod(view.now * (2.4 + 3.2 * k) + float(sp) / 6.0 + float(i) * 0.17, 1.0)
						var ang: float = float(sp) * (TAU / 6.0) + view.now * (1.8 + 4.0 * k) + float(i)
						var r_out: float = (1.0 - phase) * (24.0 + 6.0 * k)
						var r_in: float = maxf(2.0, r_out - 5.5)
						g.global_alpha = phase * (0.35 + 0.65 * k)
						g.set_stroke("#ffffff" if sp % 2 == 0 else "#9ef6ff")
						g.line_width = 1.2
						g.begin_path()
						g.move_to(366.0 + cos(ang) * r_out, cy + sin(ang) * r_out)
						g.line_to(366.0 + cos(ang) * r_in, cy + sin(ang) * r_in)
						g.stroke()
					# Vertical & horizontal laser lens flare at high charge
					if k > 0.45:
						var fl: float = (k - 0.45) / 0.55
						g.global_alpha = fl * (0.45 + 0.45 * pulse)
						view.gfx.rect(365.0, cy - (6.0 + fl * 18.0), 2.0, 12.0 + fl * 36.0, "#ffffff")
						view.gfx.rect(366.0 - (10.0 + fl * 36.0), cy - 0.75, 10.0 + fl * 36.0, 1.5, "#ffffff")
				)
				g.line_width = 1.0
				g.global_alpha = 0.75
				var bar_h: float = m * 2.0 * k
				view.gfx.rect(376.0, y + m - bar_h, 1.5, bar_h, "#ffffff")
			g.global_alpha = 1.0
			view.gfx.stamp(366.0, cy, 4.0 + k * 2.0, "#dff8ff")
			view.gfx.stamp(366.0, cy, 3.0 + k * 1.5, "#ffffff")
			if draw_t < 0.4:
				view.gfx.tear(376.0, y, 44.0, m * 2.0 + 12.0, 1.0 - draw_t / 0.4, view.now)
		if draw_t > 0.35:
			for i in range(3):
				var py: float = view.fight.trio.paddle_y_at(i, draw_t)
				view.gfx.mid("?", 348.0, py - 3.0 + roundf(sin(view.now * (5.0 + 8.0 * k) + float(i))), "#ffffff" if k > 0.75 and pulse > 0.5 else "#e8f0ee")
	elif not view.fight.trio.gone.is_empty():
		var k: float = float(view.fight.trio.gone["t"]) / 0.45
		if view.fight.trio.gone.has("shot_y"):
			var sy: float = float(view.fight.trio.gone["shot_y"])
			var flash: float = clampf((k - 0.45) / 0.55, 0.0, 1.0)
			if flash > 0.01:
				view.gfx.light(func() -> void:
					g.global_alpha = flash * 0.75
					g.set_stroke("#ffffff")
					g.line_width = 2.0 * flash
					g.begin_path()
					g.arc(370.0, sy, 6.0 + (1.0 - flash) * 28.0, 0.0, TAU)
					g.stroke()
					view.gfx.rect(368.0, sy - 24.0 * flash, 4.0, 48.0 * flash, "#ffffff")
				)
				g.line_width = 1.0
		for py in view.fight.trio.gone["positions"]:
			var y: float = float(py)
			if k > 0.5:
				view.barres.draw_paddle("openai", 378.0, y, m, view.now, 0.0, true)
				view.gfx.tear(376.0, y, 60.0, m * 2.0 + 16.0, 1.2 - k * 0.6, view.now)
			g.global_alpha = clampf(k, 0.0, 1.0)
			view.gfx.mid("404", 356.0, y - 3.0, "#ff5263")
			g.global_alpha = 1.0

static func draw_room(view: PongArenaRenderer, g: Canvas2D) -> void:
	if view.fight.refit != null and view.game.reworks.room != null:
		var room = view.game.reworks.room
		room.update_frame(view)
		g.draw_image(room.get_texture(), -28, 46, 456, 200)
		return
	var playing_cli: bool = view.fight.intro <= 0.0 and view.fight.soon <= 0.0 and view.fight.active_cheat_ids().is_empty()
	if view.fight.boss:
		if view.fight.turned > 0.0:
			view._turn_canvas(g)
			view.salles.draw_room(view.fight.ai_id, view.now, view.fight.rage, false, view.j_beat, view.player_name, view.fight, view.lit_floor)
			g.restore()
			g.global_alpha = view.fight.turned # the sides are free: life bar on the left, scores on the right
			for x_side in [-ArcadeGfx.SIDE, 340.0]:
				view.gfx.rect(x_side, 0.0, 88.0, ArcadeGfx.H, "#0a0a10")
			g.global_alpha = 1.0
		else:
			view.salles.draw_room(view.fight.ai_id, view.now, view.fight.rage, playing_cli, view.j_beat, view.player_name, view.fight, view.lit_floor)
			if view.fight._s20_active() and not view.fight.cheats.mapper.is_rx_active():
				view.fight.cheats.mapper.draw_s20_background(view.gfx, g, false, view.game.save.fx_pulse)
				g.global_alpha = 0.44
				for y in range(50, 246, 12):
					view.gfx.rect(199.0, float(y), 2.0, 6.0, "#ff66ab")
				g.global_alpha = 1.0
	else:
		view.salles.draw_pong_room(view.lit_floor)

static func draw_pickup(view: PongArenaRenderer, g: Canvas2D) -> void:
	# Bonus pickup (arcade.js:375)
	if not view.fight.gift.is_empty():
		var q: Dictionary = view.fight.gift
		var b_spec: Dictionary = ArcadeGfx.BONUS[q["kind"]]
		var g_at: Vector2 = view.at(float(q["x"]), float(q["y"]))
		var gx: float = g_at.x
		var gy: float = g_at.y + sin(view.now * 4.0) * 3.0
		if float(q["t"]) > 2.0 or fposmod(view.now * 8.0, 2.0) < 1.0:
			view.gfx.light(func() -> void:
				g.global_alpha = 0.1
				view.gfx.stamp(gx, gy, 17.0, b_spec["c"])
				view.gfx.stamp(gx, gy, 13.0, b_spec["c"])
			)
			g.global_alpha = 1.0
			view.gfx.stamp(gx, gy, 10.0, b_spec["c"])
			view.gfx.stamp(gx, gy, 9.0, ArcadeGfx.N["tube"])
			view.gfx.mid(b_spec["s"], gx + 0.5, gy - 2.0, b_spec["c"])
			view.gfx.mid(b_spec["n"], gx, gy + 14.0, b_spec["c"])

static func draw_speed_lines(view: PongArenaRenderer, g: Canvas2D) -> void:
	if view.fight.refit != null:
		return
	# Speed lines + smash gash (arcade.js:376)
	var max_vx: float = 0.0
	for b in view.fight.balls:
		max_vx = maxf(max_vx, absf(b.vx))
	var k_spd: float = clampf((max_vx - SPEED_LINE_START_PX_PER_SEC) / SPEED_LINE_RANGE_PX_PER_SEC, 0.0, 1.0)
	if k_spd > 0.0 and not view.fight.over and view.fight.outcome.is_empty() and view.fight.turned <= 0.0:
		var sgn: float = signf(view.fight.balls[0].vx) if not view.fight.balls.is_empty() else 1.0
		if sgn == 0.0:
			sgn = 1.0
		view.gfx.light(func() -> void:
			var count: int = int(30.0 * k_spd)
			for i in range(count):
				var sy: float = float(50 + (i * 71) % 194)
				var sl: float = 20.0 + k_spd * 60.0 + float((i * 13) % 30)
				var sx: float = fposmod(sgn * view.now * float(500 + i * 40) + float(i * 97), ArcadeGfx.WW + sl) - sl - ArcadeGfx.SIDE
				g.global_alpha = 0.05 + k_spd * 0.09
				view.gfx.rect(sx, sy, sl, 1.0, ArcadeGfx.N["vi"] if i % 3 != 0 else ArcadeGfx.P["red"])
		)
		g.global_alpha = 1.0
	if view.fight.gash > 0.0 and view.fight.turned <= 0.0:
		var gw: float = view.fight.gash / 0.35 * 10.0
		var py: float = view.player_draw_y()
		view.gfx.light(func() -> void:
			for i in range(8): # short, and gone before the ball comes back
				g.global_alpha = 0.3 * (1.0 - float(i) / 8.0)
				view.gfx.rect(PongArenaRenderer.wide_x(20.0) + float(i) * 12.0, py - gw * 0.25, 12.0, gw * 0.5, ArcadeGfx.P["sun"])
		)
		g.global_alpha = 1.0

static func draw_trails(view: PongArenaRenderer, g: Canvas2D, own_ball: bool) -> void:
	if view.fight.refit != null and view.fight.refit.custom_trail:
		return
	for b in view.fight.balls:
		if own_ball:
			break
		var pos: Vector2 = view.ball_draw_pos(b)
		if bool(b.meta.get("openai_laser", false)) and b.vx < 0.0:
			var from_p: Vector2 = b.meta.get("openai_laser_from", Vector2(370.0, b.y))
			var dir: Vector2 = Vector2(b.vx * PongArenaRenderer.WIDE, b.vy).normalized()
			var back_len: float = minf(195.0, pos.distance_to(view.at(from_p.x, from_p.y)))
			var tail: Vector2 = pos - dir * back_len
			view.gfx.light(func() -> void:
				g.global_alpha = 0.35
				g.set_stroke("#c8f6ff")
				g.line_width = 9.0
				g.begin_path()
				g.move_to(tail.x, tail.y)
				g.line_to(pos.x, pos.y)
				g.stroke()
				g.global_alpha = 0.95
				g.set_stroke("#ffffff")
				g.line_width = 3.5
				g.begin_path()
				g.move_to(tail.x, tail.y)
				g.line_to(pos.x, pos.y)
				g.stroke()
			)
			g.line_width = 1.0
			g.global_alpha = 1.0
			continue
		var n_tr: int = 24 if b.fire != 0 else 16
		var pts: Array[Vector2] = [pos]
		for p in b.trail:
			if pts.size() >= n_tr:
				break
			pts.append(view.at(p.x, p.y))
		var stops: Array = ["#ffffff", ArcadeGfx.P["sun"], "#ff7a3d", ArcadeGfx.N["mg"]] if b.fire != 0 else ([ArcadeGfx.N["ice"], ArcadeGfx.N["mg"], "#ff7a3d", ArcadeGfx.N["vi"]] if view.fight.rally > 13 else [ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["vi"], ArcadeGfx.N["mg"]])
		var is_real_ball: bool = view._is_real(b)
		var is_blood_jet: bool = bool(b.meta.get("blood_jet", false))
		if is_blood_jet:
			# MiniMax arterial blood eruption: pure dark-crimson ribbon, zero yellow/white fire laser.
			stops = ["#e81430", "#9c0218", "#52000b", "#180003"]
		elif is_real_ball:
			stops = ["#ff8f9c", "#ff2038", "#ff2038", "#3a0a14"]
		elif b.meta.has("tint"):
			stops = ["#ffd9dd", b.meta["tint"], b.meta["tint"], "#3a0a14"]
		var base_alpha: float = 0.92 if is_blood_jet else (0.85 if b.fire != 0 else 0.6)
		var base_width: float = 12.0 if is_blood_jet else (10.0 if b.fire != 0 else 7.0)
		# Ribbon trail (V2-D01): per-vertex taper, clipped joins, no double alpha.
		BallFx.draw_trail(g, view.gfx, pts, stops, base_alpha, base_width, n_tr)
		# Additive laser core on fire/smash balls or fast rallies (> 13), disabled on MiniMax pure-blood jet.
		if not is_blood_jet:
			BallFx.draw_laser_core(g, view.gfx, pts, base_width, n_tr, b.fire != 0, view.fight.rally, is_real_ball, false)
	g.global_alpha = 1.0

static func draw_guard(view: PongArenaRenderer, g: Canvas2D) -> void:
	var f := view.fight
	if not f.uses_guard() or f.over or f.intro > 0.0 or f.falling or f.pause_left > 0.0:
		return
	if f.turned > 0.0:
		view._turn_canvas(g)
	else:
		view.field_on()
	var size := PongCore.Rally.corner(f)
	var gold: String = ArcadeGfx.P["sun"]
	for y in [PongCore.TOP + 4.0, PongCore.BOTTOM - 4.0 - size]:
		view.gfx.rect(387.0, y, 4.0, size, "#693d16")
		view.gfx.rect(388.0, y, 2.0, size, gold)
		view.gfx.rect(383.0, y, 8.0, 1.0, gold)
		view.gfx.rect(383.0, y + size - 1.0, 8.0, 1.0, gold)
	if f.turned > 0.0:
		g.restore()
	else:
		view.field_off()

static func draw_players(view: PongArenaRenderer, g: Canvas2D, ai_col: String, glow_on: bool, own_ball: bool) -> void:
	# Paddles (arcade.js:378)
	g.solid = true
	if view.fight.refit == null:
		draw_guard(view, g)
	var paddle_specs: Array = [
		[0, 14.0, view.player_draw_y(), ArcadeGfx.P["ok"]],
		[1, 378.0, view.boss_draw_y(), ai_col],
	]
	var aiming: MapperCheat = view.fight.cheats.get("mapper", null) as MapperCheat
	if aiming != null and aiming.is_rx_active(): # RELAX hides the table: their shade was still seen at the edges
		paddle_specs = []
	for spec in paddle_specs:
		var side: int = spec[0]
		var px_base: float = spec[1]
		var py: float = spec[2]
		var c0: String = spec[3]
		var h_hit: float = view.fight.hit[side]
		var lagged: bool = view.fight.lag > 0.0 if side == 1 else view.fight.stunned
		var col: String = "#5f6da0" if lagged else c0
		var m: float = view.fight.half(side)
		var px_draw: float = px_base + (h_hit * 25.0 if side == 1 else (5.0 if view.fight.strike > 0.0 else -h_hit * 25.0))
		px_draw += view.squash_fx.paddle_offset(side, view.game != null and view.game.light_mode)
		if side == 0 and view.fight._s20_active():
			px_draw = px_base # Keep contact flash aligned with the actual collision plane.
		if view.fight.turned > 0.0:
			view._draw_turned_paddle(side, px_draw, py, m, 0.75 if h_hit > 0.0 else 0.0, lagged)
			continue
		px_draw = view.at(px_draw + 4.0, py).x - 4.0
		if not glow_on:
			view.gfx.light(func() -> void:
				for pair in [[6.0, 0.05], [4.0, 0.08], [2.0, 0.12]]:
					var q: float = pair[0]
					g.global_alpha = pair[1]
					view.gfx.pill(px_draw - q, py - m - 1.0 - q, 8.0 + q * 2.0, m * 2.0 + 2.0 + q * 2.0, col)
			)
			g.global_alpha = 1.0
		if lagged:
			g.global_alpha = 0.45
		var flash: float = 0.75 if h_hit > 0.0 else (0.6 if side == 0 and view.fight.strike > 0.0 else 0.0)
		var p_bar_id: String = view.game.save.equipped_bar if (view.game != null and view.game.save != null) else "vert"
		if view.fight.refit != null and (side==1 or p_bar_id=="vert"):
			preload("../reworks/hud.gd").paddle(view,px_draw,py,m,side,flash)
		else:
			view.barres.draw_paddle(view.fight.ai_id if side == 1 else p_bar_id, px_draw, py, m, view.now, flash, side == 1)
		g.global_alpha = 1.0
		if lagged:
			view.gfx.mid("LAG" if side == 1 else "429", px_draw + 3.0, py - m - 11.0, ArcadeGfx.N["mg"])

	# Balls (arcade.js:379)
	if not own_ball and (not view.fight.over and view.fight.outcome.is_empty() and view.fight.hold <= 0.0) or (not own_ball and view.fight.hold > 0.0 and fposmod(view.now * 8.0, 2.0) < 1.0):
		for b in view.fight.balls:
			var pos: Vector2 = view.ball_draw_pos(b)
			var is_laser: bool = bool(b.meta.get("openai_laser", false)) and b.vx < 0.0
			var is_blood_jet: bool = bool(b.meta.get("blood_jet", false))
			var c: String = "#ffffff" if is_laser else ("#c80822" if is_blood_jet else ("#ff2038" if view._is_real(b) else str(b.meta.get("tint", ArcadeGfx.P["sun"] if b.fire != 0 else ArcadeGfx.N["cy"]))))
			var z: float = float(b.meta.get("size", 1.0))
			var k: float = 0.55 if is_laser else clampf(Vector2(b.vx, b.vy).length() / 1500.0, 0.0, 0.42)
			var boost: float = view.squash_fx.stretch_for(b, view.game != null and view.game.light_mode)
			if boost > 0.0:
				k = clampf(k + boost, 0.0, BallSquash.MAX_STRETCH)
			var a: float = atan2(b.vy, b.vx)
			if view.fight.turned > 0.0:
				a = (view.at(200.0 + b.vx, 146.0 + b.vy) - Vector2(200.0, 146.0)).angle()
			if is_laser or not glow_on:
				view.gfx.light(func() -> void:
					g.global_alpha = 0.35 if is_laser else 0.14
					view.gfx.oval(pos.x, pos.y, 12.0 if is_laser else 10.0, 12.0 if is_laser else 10.0, 0.0, "#dff8ff" if is_laser else c)
				)
				g.global_alpha = 1.0
			if view.fight.refit != null:
				view.gfx.oval(pos.x,pos.y,5.8*z*(1+k),5.8*z*(1-k*.5),a,"#02101d")
				if not b.fire and not b.meta.has("tint"):
					c = "#ffe490"
			view.gfx.oval(pos.x, pos.y, 5.0 * z * (1.0 + k), 5.0 * z * (1.0 - k * 0.5), a, c)
			view.gfx.oval(pos.x, pos.y, 3.7 * z * (1.0 + k), 3.7 * z * (1.0 - k * 0.5), a, "#ff5a6c" if view._is_real(b) and not is_laser else "#ffffff")

	g.solid = false

static func draw_decoys(view: PongArenaRenderer, g: Canvas2D, own_ball: bool) -> void:
	if view.fight.refit != null:
		return
	# Overdrive ambient red veil (overdrive.js:285)
	var rank_val: float = float(roundi(float(view.fight.boss_round) * 6.0 / maxf(1.0, float(view.fight.order_ids.size() - 1))))
	view.gfx.light(func() -> void:
		g.global_alpha = 0.1 if view.fight.soon > 0.0 else 0.012 * rank_val
		view.gfx.rect(0.0, 46.0 if view.fight.turned <= 0.0 else 0.0, ArcadeGfx.W, 200.0 if view.fight.turned <= 0.0 else ArcadeGfx.H, ArcadeGfx.P["red"])
	)
	g.global_alpha = 1.0

	# Fake balls (overdrive.js:289)
	for f in view.fight.fakes.items:
		if own_ball:
			break
		var pos: Vector2 = view.fake_draw_pos(f)
		var f_fire: bool = int(f["fire"]) != 0
		var fc: String = ArcadeGfx.P["sun"] if f_fire else ArcadeGfx.N["cy"]
		var fn: int = 24 if f_fire else 14
		var stops: Array = ["#ffffff", ArcadeGfx.P["sun"], "#ff7a3d", ArcadeGfx.N["mg"]] if f_fire else ([ArcadeGfx.N["ice"], ArcadeGfx.N["mg"], "#ff7a3d", ArcadeGfx.N["vi"]] if view.fight.rally > 13 else [ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["vi"], ArcadeGfx.N["mg"]])
		for q in range(1, fn):
			var fx: float = pos.x - float(f["vx"]) * float(q) * 0.008 * PongArenaRenderer.WIDE
			if fx > PongArenaRenderer.wide_x(376.0):
				break
			g.global_alpha = (0.75 if f_fire else 0.5) * (1.0 - float(q) / float(fn))
			var sr: float = float(maxi(1, 5 - (q >> 2))) if f_fire else (3.0 if q < 5 else (2.0 if q < 10 else 1.0))
			view.gfx.stamp(fx, pos.y - float(f["vy"]) * float(q) * 0.008, sr, view.gfx.ramp(stops, float(q) / float(fn)))
		view.gfx.light(func() -> void:
			g.global_alpha = 0.12
			view.gfx.stamp(pos.x, pos.y, 11.0, fc)
			view.gfx.stamp(pos.x, pos.y, 8.0, fc)
		)
		g.global_alpha = 1.0
		g.solid = true
		view.gfx.stamp(pos.x, pos.y, 4.0, fc)
		view.gfx.stamp(pos.x, pos.y, 3.0, "#ffffff")
		g.solid = false

	# Trio + faint pink heart on real ball when fakes exist (overdrive.js:290-291)
	if view.fight.trio.active() or not view.fight.trio.gone.is_empty():
		view.field_on()
		g.solid = true
		view._draw_trio()
		g.solid = false
		view.field_off()
	if view.fight.is_cheat_active("openai") and view.fight.hallu == 1:
		view.tell("LEQUEL EST LE VRAI ?", "#e8f0ee")
	for b in view.fight.balls:
		if view._is_real(b):
			view._mark_real(view.ball_draw_pos(b))

	# Aimbot blink (overdrive.js:301)
	view.field_on()
	if view.fight.blink_left > 0.0:
		g.global_alpha = clampf(view.fight.blink_left * 2.0, 0.0, 1.0)
		var low: float = minf(view.fight.blink_y, view.fight.them)
		var bh: float = absf(view.fight.blink_y - view.fight.them)
		view.gfx.rect(378.0, view.fight.blink_y - 18.0, 8.0, 36.0, ArcadeGfx.P["red"])
		var y_off: int = 0
		while float(y_off) < bh:
			view.gfx.rect(372.0 + float((y_off * 7) % 16), low + float(y_off), 8.0, 2.0, ArcadeGfx.P["red"] if y_off % 8 != 0 else "#ffffff")
			y_off += 4
		g.global_alpha = 1.0
