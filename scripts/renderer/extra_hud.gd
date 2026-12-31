extends RefCounted

const HEADER_EXIT_PX: float = -60.0
const STATS_EXIT_PX: float = 38.0
const EXIT_END_FRACTION: float = 0.28

static func _remaining_stage_hp(fight: OverdriveFight) -> int:
	var cap: int = mini(fight.limit(0), (fight.extra_stage + 1) * OverdriveFight.EXTRA_STAGE_HP)
	return clampi(cap - fight.score[0], 0, OverdriveFight.EXTRA_STAGE_HP)

static func draw_hearts(view: PongArenaRenderer, left: float, y: float) -> void:
	for i in range(3):
		var x: float = left + float(i) * 11.0
		var on: bool = i < view.fight.hearts
		var c: String = "#ff2f4f" if on else "#33203a"
		view.gfx.rect(x, y, 3.0, 3.0, c)
		view.gfx.rect(x + 4.0, y, 3.0, 3.0, c)
		view.gfx.rect(x, y + 2.0, 7.0, 2.0, c)
		view.gfx.rect(x + 1.0, y + 4.0, 5.0, 1.0, c)
		view.gfx.rect(x + 2.0, y + 5.0, 3.0, 1.0, c)
		view.gfx.rect(x + 3.0, y + 6.0, 1.0, 1.0, c)
		if on:
			view.gfx.rect(x + 1.0, y + 1.0, 1.0, 1.0, "#ffd0d8")

# ============================================================================
# MODE EXTRA (MAPPERATORINATOR BOSS RUSH) SKIN-INSPIRED HUD
# Inspired by Saya's miku HR V2 skin (cyan paint drips, sleek cyan line+ring,
# slanted hot-pink halftone bar, dark shards) with reactive chibi Arch-chan + player name.
# ============================================================================
static func extra_arch_face(view: PongArenaRenderer) -> String:
	if view.fight.outcome == "win":
		return "arch-love"
	if view.fight.outcome == "lose":
		return "arch-ko"
	if view.fight.extra_switching:
		return "arch-boom"
	var p_hp: int = maxi(0, view.fight.limit(1) - view.fight.score[1])
	if view.fight.falling or p_hp <= roundi(float(view.fight.limit(1)) * 0.25):
		return "arch-panik"
	var combo: int = 0
	if view.fight.cheats.has("mapper"):
		var mc: MapperCheat = view.fight.cheats["mapper"]
		combo = int(mc.osu.get("combo", 0))
	var has_fire: bool = view.fight.balls.any(func(b: PongBall) -> bool: return b.fire != 0)
	if combo >= 8 or has_fire:
		return "arch-hype"
	return "arch-cool"

static func draw_slanted_bar(view: PongArenaRenderer, x: float, y: float, w: float, h: float, frac: float, fill_col: String, dot_col: String, lean: float, halftone: bool) -> void:
	var g: Canvas2D = view.canvas
	MapSelect._lean(g, x, y, w, h, "#180922", lean)
	var fw: float = maxf(0.0, w * clampf(frac, 0.0, 1.0))
	if fw > 1.0:
		MapSelect._lean(g, x, y, fw, h, fill_col, lean)
		if halftone and fw > 8.0:
			var dx: float = x + 6.0
			var row_i: int = 0
			while dx < x + fw - 4.0:
				var dot_y: float = y + (2.0 if row_i % 2 == 0 else h - 2.5)
				view.gfx.rect(dx, dot_y, 2.0, 1.5, dot_col)
				dx += 6.0
				row_i += 1
			var sx: float = x + fw - minf(18.0, fw * 0.35)
			g.global_alpha = 0.65
			MapSelect._lean(g, sx, y, 2.5, h, "#ffffff", lean)
			if fw > 28.0:
				MapSelect._lean(g, sx + 5.0, y, 1.5, h, "#ffd1ec", lean)
			g.global_alpha = 1.0

static func draw_extra_hud(view: PongArenaRenderer, in_rx: bool) -> void:
	view.canvas.save()
	view.canvas.translateXY(0.0, HEADER_EXIT_PX if in_rx else 0.0)
	var p_max := maxi(1, view.fight.limit(1))
	var actual := clampf(1.0 - float(view.fight.score[1]) / p_max, 0.0, 1.0)
	var vis := clampf(view.fight.extra_hp_vis, 0.0, 1.0)
	view.draw_extra_header(view._extra_arch_face(), view.fight.hearts, p_max, actual, vis, clampf(view.fight.life[0], vis, 1.0))
	var b_hp := maxi(0, view.fight.limit(0) - view.fight.score[0])
	var b_max := maxi(1, view.fight.limit(0))
	view.gfx.right("%d / %d PV" % [b_hp, b_max], 358.0, 8.0, "#ffffff", 2.0)
	if view.fight.b01_mode:
		view.gfx.right("SR 12  -  FULL PONG", 358.0, 25.0, "#00eeff")
	else:
		var st_now: int = mini(view.fight.extra_stage + 1, view.fight.extra_maps_total)
		var st_rem: int = _remaining_stage_hp(view.fight)
		view.gfx.right("MAP %d/%d  -  %d PV  -  MAX" % [st_now, view.fight.extra_maps_total, st_rem], 358.0, 25.0, "#00eeff")
	view.canvas.restore()

static func draw_extra_header(view: PongArenaRenderer, face: String, hearts: int, p_max: int, p_real_frac: float, p_vis: float, trail_fr: float) -> void:
	var g := view.canvas
	g.save()
	# Dark angular shards behind top-left (scorebar-bg motif)
	g.global_alpha = 0.85
	MapSelect._lean(g, 28.0, 2.0, 18.0, 12.0, "#0b0514", 6.0)
	MapSelect._lean(g, 52.0, 2.0, 9.0, 7.0, "#0b0514", 4.0)
	g.global_alpha = 1.0

	# Neon-cyan paint drips under the circular Arch-chan badge
	var drips: Array = [[12.0, 32.0, 2.0, 8.0], [16.0, 34.0, 2.0, 11.0], [21.0, 35.0, 2.5, 6.0], [27.0, 33.0, 1.5, 9.0], [31.0, 31.0, 1.5, 5.0]]
	for d in drips:
		view.gfx.rect(float(d[0]), float(d[1]), float(d[2]), float(d[3]), "#00eeff")
	view.gfx.rect(16.0, 46.0, 2.0, 2.0, "#00eeff")
	view.gfx.rect(27.0, 43.0, 1.5, 1.5, "#7af8ff")

	# Circular medallion with reactive chibi Arch-chan
	var cx: float = 21.0
	var cy: float = 19.0
	var r: float = 15.5
	g.set_fill("#0d0718")
	g.begin_path()
	g.arc(cx, cy, r, 0.0, TAU)
	g.fill()
	var pulse_b: float = view.j_beat * 1.4
	view.gfx.img(face, cx - 12.0 - pulse_b * 0.5, cy - 12.0 - pulse_b * 0.5, 24.0 + pulse_b)
	g.set_stroke("#ff0088")
	g.line_width = 2.0
	g.begin_path()
	g.arc(cx, cy, r, 0.0, TAU)
	g.stroke()
	g.set_stroke("#00eeff")
	g.line_width = 1.5
	g.begin_path()
	g.arc(cx, cy, r + 1.5, 0.4, 2.75)
	g.stroke()

	# Player name in bold hot-pink/magenta + cyan hearts right beside it
	var tag_z: float = 2.0 if view.gfx.text_width(view.player_name, 2.0) < 92.0 else 1.0
	view.gfx.draw_raw_text(view.player_name, 42.0, 5.0 if tag_z > 1.0 else 8.0, "#120418", tag_z)
	view.gfx.draw_raw_text(view.player_name, 41.0, 4.0 if tag_z > 1.0 else 7.0, "#ff2a9d", tag_z)
	var hx: float = 45.0 + view.gfx.text_width(view.player_name, tag_z)
	for i in range(3):
		var full_h: bool = i < hearts
		var hcol: String = "#00eeff" if full_h else "#2a1632"
		var xh: float = hx + float(i) * 10.0
		var yh: float = 7.0
		view.gfx.rect(xh, yh, 3.0, 3.0, hcol)
		view.gfx.rect(xh + 4.0, yh, 3.0, 3.0, hcol)
		view.gfx.rect(xh, yh + 2.0, 7.0, 2.0, hcol)
		view.gfx.rect(xh + 1.0, yh + 4.0, 5.0, 1.0, hcol)
		view.gfx.rect(xh + 2.0, yh + 5.0, 3.0, 1.0, hcol)
		view.gfx.rect(xh + 3.0, yh + 6.0, 1.0, 1.0, hcol)

	# Smooth osu!-style animated HP bar (glides smoothly both down on damage and up on heals!)
	var p_hp_disp: int = roundi(p_vis * float(p_max))
	# Sleek neon-cyan accent line ending in a hollow cyan ring (scorebar-colour signature)
	var line_len: float = maxf(18.0, 118.0 * p_vis)
	view.gfx.rect(42.0, 19.0, line_len, 1.5, "#00eeff")
	g.set_stroke("#00eeff")
	g.line_width = 1.5
	g.begin_path()
	g.arc(42.0 + line_len + 2.5, 19.75, 2.3, 0.0, TAU)
	g.stroke()

	# Slanted hot-pink halftone HP bar (fluid drain + wake, fluid heal + cyan shimmer)
	MapSelect._lean(g, 42.0, 24.0, 118.0, 7.0, "#180922", 4.0)
	if trail_fr > p_vis + 0.005:
		MapSelect._lean(g, 42.0, 24.0, 118.0 * trail_fr, 7.0, "#ffd23f", 4.0)
	elif p_real_frac > p_vis + 0.005:
		MapSelect._lean(g, 42.0, 24.0, 118.0 * p_real_frac, 7.0, "#00eeff", 4.0)
	if p_vis > 0.01:
		view._draw_slanted_bar(42.0, 24.0, 118.0 * p_vis, 7.0, 1.0, "#ff0088" if p_vis > 0.25 else "#ff2f4f", "#ff77cc", 4.0, true)
	view.gfx.draw_text("%d/%d" % [p_hp_disp, p_max], 165.0, 25.0, "#ffffff" if p_vis > 0.25 else "#ff5577")

	# Top-right Boss Rush panel (Mapperatorinator total HP + stage + MAX SPEED)
	g.global_alpha = 0.88
	MapSelect._lean(g, 206.0, 3.0, 174.0, 32.0, "#150920", -5.0)
	g.global_alpha = 1.0
	MapSelect._lean(g, 206.0, 3.0, 174.0, 2.0, "#ff0088", -5.0)
	view.gfx.rect(206.0, 5.0, 2.0, 28.0, "#00eeff")
	var mcx: float = 379.0
	var mcy: float = 19.0
	g.set_fill("#14071e")
	g.begin_path()
	g.arc(mcx, mcy, 15.0, 0.0, TAU)
	g.fill()
	view.gfx.img("mapper", mcx - 12.0, mcy - 12.0, 24.0)
	g.set_stroke("#ff2a9d")
	g.line_width = 2.0
	g.begin_path()
	g.arc(mcx, mcy, 15.0, 0.0, TAU)
	g.stroke()
	g.restore()

# Smooth parting of Pong Top HUD (upward) and Bottom Boss Rush Bar (downward) during S20 Pong -> 2-Key switch.
static func draw_s20_pong_hud_depart(view: PongArenaRenderer, u: float) -> void:
	if view.fight == null or not view.fight.extra_rush:
		return
	var k: float = smoothstep(0.0, EXIT_END_FRACTION, u)
	if k >= 0.995:
		return
	var g: Canvas2D = view.canvas
	g.save()
	g.global_alpha = 1.0 - k
	g.translateXY(0.0, HEADER_EXIT_PX * k)
	view._draw_extra_hud(false)
	g.restore()
	g.save()
	g.global_alpha = 1.0 - k
	g.translateXY(0.0, STATS_EXIT_PX * k)
	view._draw_extra_bars()
	g.restore()
	g.global_alpha = 1.0

static func draw_extra_bars(view: PongArenaRenderer) -> void:
	var title: String
	var t_str: String
	var done_frac: float
	if view.fight.b01_mode:
		title = preload("res://scripts/bonus/partition.gd").ALIAS
		t_str = ExtraScore.fmt_time(maxf(0.0, view.fight.song_heard_time))
		done_frac = clampf(float(view.fight.score[0]) / float(maxi(1, view.fight.limit(0))), 0.0, 1.0)
	else:
		var m_info: Dictionary = MapPack.info()
		title = str(m_info.get("title", "MAP")).to_upper()
		if title.length() > 16:
			title = title.left(14) + ".."
		var st_rem: int = _remaining_stage_hp(view.fight)
		t_str = ExtraScore.fmt_time(view.fight.extra_score.map_time)
		done_frac = 1.0 - clampf(float(st_rem) / OverdriveFight.EXTRA_STAGE_HP, 0.0, 1.0)
	var combo: int = 0
	if view.fight.cheats.has("mapper"):
		var mc: MapperCheat = view.fight.cheats["mapper"]
		combo = int(mc.osu.get("combo", 0))
	var live_sc: int = view.fight.extra_score.compute_score(false, view.fight.hearts)
	var live_acc: float = view.fight.extra_score.global_acc() * 100.0
	view.draw_extra_stats(title, t_str, combo, live_sc, live_acc)
	view.draw_extra_progress(view.fight.extra_maps_total, view.fight.extra_stage, done_frac)

static func draw_extra_stats(view: PongArenaRenderer, title: String, t_str: String, combo: int, live_sc: int, live_acc: float) -> void:
	view.gfx.draw_text("%s  -  %s" % [title, t_str], 20.0, 229.0, "#ffe4f4")
	var combo_txt: String = ("%dX  " % combo) if combo > 0 else ""
	view.gfx.right("%s%s  -  %.1f%%" % [combo_txt, ExtraScore.fmt_score(live_sc), live_acc], 380.0, 229.0, ArcadeGfx.P["sun"] if live_sc >= 1000000 else ("#00eeff" if combo >= 10 else "#ff66ab"))

static func draw_extra_progress(view: PongArenaRenderer, total: int, current: int, done_frac: float) -> void:
	var g := view.canvas
	# Segmented slanted Boss Rush bar (one 100-PV block per map)
	var total_n: int = maxi(1, total)
	var x0: float = 20.0
	var total_w: float = 360.0
	var gap: float = 2.0
	var seg_w: float = (total_w - gap * float(total_n - 1)) / float(total_n)
	for i in range(total_n):
		var sx: float = x0 + float(i) * (seg_w + gap)
		if i < current:
			MapSelect._lean(g, sx, 238.0, seg_w, 6.0, "#00eeff", 3.0)
		elif i == current:
			MapSelect._lean(g, sx, 238.0, seg_w, 6.0, "#ff0088", 3.0)
			if done_frac > 0.02:
				MapSelect._lean(g, sx, 238.0, seg_w * done_frac, 6.0, "#00eeff", 3.0)
			if fposmod(view.now * 4.0, 2.0) < 1.0:
				view.gfx.rect(sx + 2.0, 237.0, maxf(2.0, seg_w - 2.0), 1.0, "#ffffff")
		else:
			MapSelect._lean(g, sx, 238.0, seg_w, 6.0, "#241136", 3.0)
