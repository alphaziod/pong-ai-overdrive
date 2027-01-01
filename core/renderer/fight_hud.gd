extends RefCounted

const ExtraHud = preload("extra_hud.gd")
const TURN_HINT_SEC: float = 0.8

static func tag_size(view: PongArenaRenderer, n: String) -> float:
	return 2.0 if view.gfx.text_width(n, 2.0) <= 62.0 else 1.0

static func turn_canvas(view: PongArenaRenderer, g: Canvas2D) -> void:
	var t: float = smoothstep(0.0, 1.0, view.fight.turned)
	g.save()
	g.translateXY(200.0, lerpf(146.0, 128.0, t))
	g.rotateRad(-PI * 0.5 * t)
	g.scaleXY(lerpf(1.0, OverdriveFight.TURN_LOW, t), lerpf(1.0, OverdriveFight.TURN_WIDE, t))
	g.translateXY(-200.0, -146.0)

static func draw_turned_paddle(view: PongArenaRenderer, side: int, x: float, y: float, half: float, flash: float, lagged: bool) -> void:
	var g: Canvas2D = view.canvas
	var t: float = smoothstep(0.0, 1.0, view.fight.turned)
	var p: Vector2 = view.at(x + 4.0, y)
	g.save()
	g.translateXY(p.x, p.y)
	g.rotateRad(-PI * 0.5 * t)
	g.global_alpha = 0.45 if lagged else 1.0
	var bar: String = view.game.save.equipped_bar if (view.game != null and view.game.save != null) else "vert"
	view.barres.draw_paddle(view.fight.ai_id if side == 1 else bar, -4.0, 0.0, half * lerpf(1.0, OverdriveFight.TURN_WIDE, t), view.now, flash, side == 1)
	g.restore()
	g.global_alpha = 1.0
	var cc: Variant = view.fight.cheats.get("claude", null)
	var show_turn_hint: bool = side == 0 and view.fight.turned > 0.45 and (view.fight.freeze > 0.0 or (cc is LegacyClaudeCheat and (cc.phase == "in" or (cc.phase == "play" and cc.left > LegacyClaudeCheat.REFACTO - TURN_HINT_SEC))))
	if show_turn_hint:
		view.gfx.mid("SOURIS", 200.0, p.y - 26.0, ArcadeGfx.P["ok"], 2.0, "#000000")
		var push: float = 34.0 + absf(sin(view.now * 6.0)) * 6.0
		view.gfx.arrow(200.0 - push, p.y - 21.0, -1.0, 7.0, ArcadeGfx.P["ok"])
		view.gfx.arrow(200.0 + push, p.y - 21.0, 1.0, 7.0, ArcadeGfx.P["ok"])

# Decision (owner): during REFACTO the boss's life bar stands on the left, where the player was.
static func draw_turned_bars(view: PongArenaRenderer) -> void:
	var v: float = clampf(1.0 - float(view.fight.score[0]) / float(view.fight.limit(0)), 0.0, 1.0)
	view.canvas.global_alpha = smoothstep(0.5, 1.0, view.fight.turned)
	var h: float = 200.0
	var x: float = 38.0
	var y: float = 28.0
	view.gfx.rect(x - 2.0, y - 2.0, 12.0, h + 4.0, "#5a4a2a")
	view.gfx.rect(x, y, 8.0, h, "#12060a")
	view.gfx.rect(x, y + h * (1.0 - clampf(view.fight.life[1], 0.0, 1.0)), 8.0, h * clampf(view.fight.life[1], 0.0, 1.0), ArcadeGfx.P["sun"])
	view.gfx.rect(x, y + h * (1.0 - v), 8.0, h * v, "#ff3b2f" if view.fight.rage else "#a3182c")
	view.gfx.rect(x, y + h * (1.0 - v), 2.0, h * v, "#ff7a6a")
	var i: int = 25
	while i < view.fight.limit(0):
		view.gfx.rect(x, roundf(y + h * float(i) / float(view.fight.limit(0))), 8.0, 1.0, "#12060a")
		i += 25
	view.gfx.right(str(CheatRegistry.ai_info(view.fight.ai_id)["name"]), x - 8.0, 124.0, "#e8dcc0")
	if view.fight.rage:
		view.gfx.right("PHASE 2", x - 8.0, 134.0, "#ff3b2f")
	view.canvas.global_alpha = 1.0

static func draw_side(view: PongArenaRenderer, face: String, ai_name: String, ai_col: String, mine: int, his: int) -> void:
	var g: Canvas2D = view.canvas
	g.save()
	g.translateXY(100.0 * (1.0 - smoothstep(0.5, 1.0, view.fight.turned)), 0.0)
	view.gfx.img(view.fight.ai_id, PongArenaRenderer.SIDE_X - 15.0, 6.0, 30.0)
	view.gfx.mid(ai_name, PongArenaRenderer.SIDE_X, 41.0, ai_col, 2.0 if view.gfx.text_width(ai_name, 2.0) < 80.0 else 1.0)
	view.gfx.mid(str(his), PongArenaRenderer.SIDE_X, 57.0, ArcadeGfx.P["text"], 5.0)
	view.gfx.mid("TRICHE %d %%" % view.fight.triche_pct, PongArenaRenderer.SIDE_X, 88.0, ArcadeGfx.P["muted"])
	if not view.fight.talk.is_empty() and view.game.save.bubbles:
		var rows: Array[String] = ChatScene._fold(view.gfx, view.gfx.tr_str(str(view.fight.talk["t"])), 74.0)
		var tall: float = float(rows.size()) * 8.0 + 5.0
		view.gfx.rect(PongArenaRenderer.SIDE_X - 42.0, 101.0, 84.0, tall, ArcadeGfx.P["text"])
		view.gfx.rect(PongArenaRenderer.SIDE_X - 2.0, 98.0, 4.0, 3.0, ArcadeGfx.P["text"])
		for i in range(rows.size()):
			view.gfx.draw_raw_text(rows[i], PongArenaRenderer.SIDE_X - 37.0, 104.0 + float(i) * 8.0, ArcadeGfx.P["dark"])
	var life: float = clampf(1.0 - float(view.fight.score[1]) / float(view.fight.limit(1)), 0.0, 1.0)
	view.gfx.rect(PongArenaRenderer.SIDE_X - 41.0, 171.0, 82.0, 5.0, "#5a4a2a")
	view.gfx.rect(PongArenaRenderer.SIDE_X - 40.0, 172.0, 80.0, 3.0, "#12060a")
	view.gfx.rect(PongArenaRenderer.SIDE_X - 40.0, 172.0, 80.0 * life, 3.0, "#2fae5a")
	view.gfx.mid(str(mine), PongArenaRenderer.SIDE_X, 181.0, ArcadeGfx.P["text"], 5.0)
	view.gfx.nick_draw(view.player_name, PongArenaRenderer.SIDE_X - view.gfx.text_width(view.player_name) * 0.5, 211.0, 1.0, view.now, ArcadeGfx.P["dark"])
	view._draw_hearts(PongArenaRenderer.SIDE_X - 14.5, 220.0)
	view.gfx.img(face, PongArenaRenderer.SIDE_X - 13.0, 229.0, 26.0)
	g.restore()

static func draw_bars(view: PongArenaRenderer) -> void:
	if view.fight.extra_rush:
		view._draw_extra_bars()
		return
	if view.fight.turned >= 0.5:
		view._draw_turned_bars()
		return
	view.canvas.global_alpha = 1.0 - 2.0 * view.fight.turned
	for spec in [[1, 60.0, 238.0, 280.0], [0, 50.0, 35.0, 80.0]]:
		var s: int = spec[0]
		var x: float = spec[1]
		var y: float = spec[2]
		var w: float = spec[3]
		var v: float = clampf(1.0 - float(view.fight.score[1 - s]) / float(view.fight.limit(1 - s)), 0.0, 1.0)
		var bar_h: float = 4.0 if s == 1 else 3.0
		view.gfx.rect(x - 1.0, y - 1.0, w + 2.0, bar_h + 2.0, "#5a4a2a")
		view.gfx.rect(x, y, w, bar_h, "#12060a")
		view.gfx.rect(x, y, w * clampf(view.fight.life[s], 0.0, 1.0), bar_h, ArcadeGfx.P["sun"])
		view.gfx.rect(x, y, w * v, bar_h, ("#ff3b2f" if view.fight.rage else "#a3182c") if s == 1 else "#2fae5a")
		view.gfx.rect(x, y, w * v, 1.0, "#ff7a6a" if s == 1 else "#8dffb8")
	for spec in [[60.0, 238.0, 280.0, view.fight.limit(0), 4.0], [50.0, 35.0, 80.0, view.fight.limit(1), 3.0]]:
		var x: float = spec[0]
		var y: float = spec[1]
		var w: float = spec[2]
		var n: int = spec[3]
		var h: float = spec[4]
		var step: int = 25 if n > 50 else 5
		var i: int = step
		while i < n:
			view.gfx.rect(roundf(x + w * float(i) / float(n)), y, 1.0, h, "#12060a")
			i += step
	var ai_i: Dictionary = CheatRegistry.ai_info(view.fight.ai_id)
	var ai_m: Dictionary = CheatRegistry.meta_for(view.fight.ai_id)
	view.gfx.draw_text(str(ai_i["name"]) + ", " + str(ai_m["title"]), 60.0, 229.0, "#e8dcc0")
	if view.fight.rage:
		view.gfx.right("PHASE 2", 340.0, 229.0, "#ff3b2f")
	view.canvas.global_alpha = 1.0

static func draw_band(view: PongArenaRenderer, ids: Array[String]) -> void:
	if view.fight.turned > 0.0 or view.fight.soon > 0.0:
		return
	var parts: Array = []
	if not view.told.is_empty():
		parts.append([view.told, view.told_col])
	else:
		for cid in ids:
			var own: Array = view.fight.cheats[cid].hack() if view.fight.cheats.has(cid) else []
			if own.is_empty():
				own = [CheatRegistry.meta_for(cid)["hack"]]
			for l in own:
				parts.append([str(l), ArcadeGfx.P["red"] if str(l).begins_with("-") else ArcadeGfx.P["ok"]])
		if view.fight.aimbot > 0:
			parts.append(["+ AIMBOT = OUI", ArcadeGfx.P["ok"]])
	var x: float = 8.0
	for q in parts:
		var w: float = view.gfx.text_width(q[0])
		if x + w > (340.0 if view.fight.talk.is_empty() else 346.0 - view.gfx.text_width(str(view.fight.talk["t"])) - 12.0):
			break
		view.canvas.global_alpha = 0.7
		view.gfx.rect(x - 4.0, PongArenaRenderer.BAND, w + 8.0, 10.0, "#05060f")
		view.canvas.global_alpha = 1.0
		view.gfx.rect(x - 4.0, PongArenaRenderer.BAND, 1.0, 10.0, q[1])
		view.gfx.draw_text(q[0], x, PongArenaRenderer.BAND + 3.0, q[1])
		x += w + 12.0

static func draw_purse(view: PongArenaRenderer) -> void:
	# Why: Deity Mode (SYS_404) is a fixed 5:39 survival song where boss HP is locked until the outro,
	# so the rally damage stake counter is meaningless clutter on screen.
	if view.fight._s20_active():
		return
	var t: int = view.fight.stake()
	if t <= 0:
		return
	if view.fight.turned > 0.0:
		if view.fight.turned >= 1.0:
			view.gfx.mid("-%d" % t, PongArenaRenderer.SIDE_X, 150.0, ArcadeGfx.P["sun"], 3.0, "#000000")
		return
	var c: String = view.gfx.ramp(["#d6f8ff", ArcadeGfx.P["sun"], "#ff7a3d", "#ff2f4f"], float(t) / float(view.fight.max_stake()))
	view.gfx.mid("-%d" % t, 200.0, 30.0, c, 2.0, "#000000")

static func draw_lifes(view: PongArenaRenderer) -> void:
	view._draw_hearts(50.0 + view.gfx.text_width(view.player_name, view._tag_size(view.player_name)) + 7.0)

static func draw_bubble(view: PongArenaRenderer, g: Canvas2D, top_bar: bool) -> void:
	if view.fight.talk.is_empty() or not top_bar or not view.game.save.bubbles:
		view._bubble_a = 0.0
		return
	var txt: String = str(view.fight.talk["t"])
	var tw: float = view.gfx.text_width(txt) + 12.0
	var tx: float = ArcadeGfx.W - 44.0 - tw
	var near: bool = false
	for b in view.fight.balls:
		var p: Vector2 = view.ball_draw_pos(b)
		near = near or (p.x > tx - 45.0 and p.y < PongArenaRenderer.BAND + 45.0)
	view._bubble_a = lerpf(view._bubble_a, 0.16 if near else 0.8, 0.12)
	g.global_alpha = view._bubble_a
	view.gfx.rect(tx, PongArenaRenderer.BAND, tw, 11.0, ArcadeGfx.P["text"])
	view.gfx.rect(tx + tw, PongArenaRenderer.BAND + 3.0, 3.0, 3.0, ArcadeGfx.P["text"])
	view.gfx.draw_text(txt, tx + 6.0, PongArenaRenderer.BAND + 3.0, ArcadeGfx.P["dark"])
	g.global_alpha = 1.0

static func draw_top_hud(view: PongArenaRenderer, in_rx: bool) -> void:
	var g: Canvas2D = view.canvas
	if view.fight.extra_rush:
		view._draw_extra_hud(in_rx)
		return
	var eq_face: String = view.game.save.equipped_face if (view.game != null and view.game.save != null) else "arch-app"
	var face_key: String = eq_face
	if eq_face == "arch-app" and view.fight.over:
		face_key = "arch-hype" if view.fight.outcome == "win" else "arch-panik"
	var ai_info: Dictionary = CheatRegistry.ai_info(view.fight.ai_id)
	var ai_name: String = str(ai_info["name"])
	var ai_col: String = str(ai_info["col"])
	g.save()
	g.translateXY(0.0, ExtraHud.HEADER_EXIT_PX if in_rx else ExtraHud.HEADER_EXIT_PX * smoothstep(0.0, 0.5, view.fight.turned))
	var rule := view.fight.refit
	if rule != null:
		if view.hud_kick > 0.08 and not view.fx_budget.reduce_motion:
			g.translateXY(0, 1)
		view.gfx.rect(-28, 0, 456, 46, "#071625" if rule.id() == "deepseek" else "#170e19")
		view.gfx.rect(-28, 41, 456, 1, rule.tint)
	view.gfx.img(face_key, 6.0, 1.0)
	var tag_z: float = view._tag_size(view.player_name)
	view.gfx.nick_draw(view.player_name, 50.0, 10.0 if tag_z > 1.0 else 13.0, tag_z, 0.0, ArcadeGfx.P["dark"])
	view.gfx.draw_text("ESPACE : SMASH", 50.0, 27.0, ArcadeGfx.P["muted"])
	view.gfx.img(view.fight.ai_id, ArcadeGfx.W - 38.0, 6.0)
	var ai_z: float = 1.0 if view.gfx.text_width(ai_name, 2.0) > 90.0 else 2.0
	view.gfx.right(ai_name, ArcadeGfx.W - 45.0, 10.0 if ai_z > 1.0 else 13.0, ai_col, ai_z)
	var sub_right: String = ("TRICHE %d %%" % view.fight.triche_pct) if view.fight.boss else ("UN BOT, PROMIS  -  " + view.fight.level_name)
	view.gfx.right(sub_right, ArcadeGfx.W - 45.0, 27.0, ArcadeGfx.P["muted"])
	var left_tally: int = (view.fight.limit(1) - view.fight.score[1]) if view.fight.boss else view.fight.score[0]
	var right_tally: int = (view.fight.limit(0) - view.fight.score[0]) if view.fight.boss else view.fight.score[1]
	view.gfx.right(str(left_tally), 190.0, 9.0, ArcadeGfx.P["text"], 5.0)
	view.gfx.draw_text(str(right_tally), 210.0, 9.0, ArcadeGfx.P["text"], 5.0)
	view.gfx.mid(":", 200.0, 12.0, ArcadeGfx.P["muted"], 3.0)
	if rule != null and rule.dark > 0:
		g.global_alpha = 0.63 * rule.dark
		view.gfx.rect(-28, 0, 456, 46, "#010617")
		g.global_alpha = 1
	g.restore()

static func draw_warnings(view: PongArenaRenderer, g: Canvas2D, top_bar: bool) -> void:
	# Hazard stripes, pulsing red borders, terminal hack box, warning banner (overdrive.js:304-307)
	var is_rx: bool = view.fight.cheats.has("mapper") and view.fight.cheats["mapper"].has_method("is_rx_active") and bool(view.fight.cheats["mapper"].is_rx_active())
	var has_daw: bool = view.fight.cheats.has("suno") and view.fight.cheats["suno"].has_method("has_daw") and bool(view.fight.cheats["suno"].has_daw())
	var active_ids: Array[String] = view.fight.active_cheat_ids()
	if view.fight.refit != null and view.fight.refit.dark > 0.1:
		view._draw_bars()
		g.global_alpha = 0.72 * view.fight.refit.dark
		view.gfx.rect(-28, 222, 456, 24, "#010617")
		g.global_alpha = 1.0
		return
	if (not active_ids.is_empty() or view.fight.soon > 0.0) and not is_rx and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0:
		var k_h: float = view.hud_kick / 0.12
		view.gfx.light(func() -> void:
			for i in range(7):
				g.global_alpha = float(7 - i) * 0.018 * (0.6 + k_h * 0.6)
				var from_y: float = 46.0 if top_bar else 0.0
				var tall: float = 200.0 if top_bar else ArcadeGfx.H
				view.gfx.rect(float(i * 4) - ArcadeGfx.SIDE, from_y, 4.0, tall, "#ff1f3d")
				view.gfx.rect(ArcadeGfx.W + ArcadeGfx.SIDE - float(i * 4) - 4.0, from_y, 4.0, tall, "#ff1f3d")
		)
		g.global_alpha = 1.0
		if view.fight.turned > 0.0: # the stripes follow the walls
			view._turn_canvas(g)
		for hy in [42.0, 247.0]:
			view.gfx.rect(0.0, hy, ArcadeGfx.W, 4.0, "#12060a")
			var hx: float = -44.0
			while hx < ArcadeGfx.W + ArcadeGfx.SIDE:
				for q in range(4):
					view.gfx.rect(hx + float(q), hy + float(q), 8.0, 1.0, view.fight.refit.tint if view.fight.refit != null else "#ff2f4f")
				hx += 16.0
		if view.fight.turned > 0.0:
			g.restore()
		if not has_daw and view.fight.soon > 0.0:
			var names_arr: PackedStringArray = PackedStringArray()
			for cid in (view.fight.soon_ids if not view.fight.soon_ids.is_empty() else [view.fight.ai_id]):
				names_arr.append(str(CheatRegistry.meta_for(cid)["n"]))
			var cheat_label: String = "!!  " + " + ".join(names_arr) + "  !!"
			view.gfx.rect(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 13.0, "#751426")
			view.gfx.mid(cheat_label, 200.0, 48.0, "#ffffff", 2.0 if view.gfx.text_width(cheat_label, 2.0) < 390.0 else 1.0, "#1a0408")
	if not is_rx and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0 and view.fight.intro <= 0.0:
		var none: Array[String] = []
		view._draw_band(none if has_daw else active_ids)

	# Life bars & rally stake (overdrive.js:308)
	if not is_rx and view.fight.intro <= 0.0 and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0:
		view._draw_bars()
		view._draw_purse()
