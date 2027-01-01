extends RefCounted

const MAX_DEBRIS: int = 420
const MAX_CRACKS: int = 5
const MAX_FLOOR_HITS: int = 6
const WORD_LIFETIME_SEC: float = 0.85

static func burst(view: PongArenaRenderer, x: float, y: float, color: Variant, amount: int, vel: float) -> void:
	var col: String = color if color is String else "#" + (color as Color).to_html(false)
	for _i in range(amount):
		var a: float = view.fx_rng.next() * 6.28
		var s: float = vel * (0.3 + view.fx_rng.next())
		view.particles.append({"x": x, "y": y, "c": col, "vx": cos(a) * s, "vy": sin(a) * s, "t": 0.25 + view.fx_rng.next() * 0.45})

static func add_debris(view: PongArenaRenderer, x: float, y: float, col: String, n: int) -> void:
	for i in range(n):
		if view.bits.size() >= MAX_DEBRIS:
			break
		var a: float = view.fx_rng.next() * 6.283
		var v: float = 60.0 + view.fx_rng.next() * 260.0
		view.bits.append({"c": col if i % 4 != 0 else "#ffffff", "z": 1 + view.fx_rng.next_int(4), "x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v - 60.0, "t": 0.4 + view.fx_rng.next() * 0.7})

static func add_crack(view: PongArenaRenderer, x: float, y: float, col: String, p: int) -> void:
	var segs: Array = []
	var n: int = 5 + p
	for i in range(n):
		var a: float = float(i) / float(n) * 6.283 + view.fx_rng.next() * 0.6
		var cx: float = x
		var cy: float = y
		var m: int = 3 + view.fx_rng.next_int(3)
		for _k in range(m):
			var d: float = 6.0 + view.fx_rng.next() * (6.0 + float(p) * 4.0)
			var u: float = cx + cos(a) * d
			var v: float = cy + sin(a) * d
			segs.append([cx, cy, u, v])
			cx = u
			cy = v
			a += (view.fx_rng.next() - 0.5) * 1.3
	view.cracks.append({"L": segs, "c": col, "t": 1.6})
	if view.cracks.size() > MAX_CRACKS:
		view.cracks.pop_front()

static func add_word(view: PongArenaRenderer, t: String, col: String, s: float, y: float) -> void:
	view.pop_words = view.pop_words.filter(func(w: Dictionary) -> bool: return absf(float(w["y"]) - y) > 12.0)
	view.pop_words.append({"t": t, "c": col, "s": s, "y": y, "a": 0.0})

# The floor keeps the last six hits: it ripples, cracks or glows there.
static func floor_hit(view: PongArenaRenderer, x: float, y: float, power: float) -> void:
	view.floor_hits.append(Vector4(x, y, 0.0, power))
	if view.floor_hits.size() > MAX_FLOOR_HITS:
		view.floor_hits.pop_front()

# V2-D08: every glitch spends the budget (1 per second, GLITCH option, reduce motion).
static func _spend_glitch(view: PongArenaRenderer, amount: float) -> void:
	var g: float = view.fx_budget.request_glitch(amount)
	if g > 0.0:
		view.j_glitch = maxf(view.j_glitch, g)

# arcade.js:128-130 (bang). impact: the bang is a ball contact (smash, boss hit, goal, bonus);
# only contacts may freeze the simulation, never an event on the ball's trajectory (V2-D08).
static func bang(view: PongArenaRenderer, x: float, y: float, col: String, p: int, impact: bool = false) -> void:
	view.floor_hit(x, y, clampf(float(p) * 0.28, 0.0, 1.0))
	view.rings.append({"x": x, "y": y, "c": col, "r": 2.0, "max": 14.0 + float(p) * 15.0, "t": 1.0})
	if p > 2:
		view.rings.append({"x": x, "y": y, "c": "#ffffff", "r": 0.0, "max": 24.0 + float(p) * 26.0, "t": 1.0})
	if view.fx_budget.request_shake(float(p)) > 0.0: # SECOUSSES also scales box_move()
		view.j_punch = maxf(view.j_punch, float(p) * 0.26)
		view.j_tilt = (-1.0 if view.fx_rng.next() < 0.5 else 1.0) * float(p) * 0.25
		if view.fight != null:
			view.fight.shake = maxf(view.fight.shake, float(p) * 0.09)
	if p > 1 and impact:
		view.j_stop = maxf(view.j_stop, view.fx_budget.request_hitstop(float(p) * (0.03 if p > 2 else 0.022)))
	if p > 2:
		_spend_glitch(view, float(p) * 0.07)
		view.add_debris(x, y, col, p * 5)
		var flash: float = view.fx_budget.request_flash(minf(0.18, float(p) * 0.042))
		if flash > 0.0:
			view.j_flash = maxf(view.j_flash, flash)
			view.j_col = col
	if p > 3:
		view.add_crack(x, y, col, p)
		if view.j_calm <= 0.0:
			view.j_frame = 0.05
			view.j_calm = 0.4
	view.burst(x, y, col, p * 14, 70.0 + float(p) * 40.0)
	if p > 1:
		view.burst(x, y, "#ffffff", p * 4, 60.0 + float(p) * 45.0)

# How much of the frame the game really plays (arcade.js main loop). Mapper and Suno follow the song: never slowed.
static func game_delta(view: PongArenaRenderer, delta: float) -> float:
	if view.fight.on_beat():
		view.j_stop = 0.0
		view.j_slow = 0.0
	if view.j_stop > 0.0:
		view.j_stop -= delta
		return 0.0
	if view.j_slow > 0.0:
		view.j_slow -= delta
		return delta * 0.3
	return delta

# overdrive.js: explosions during the pause after a K.O. or a revival. Returns the noises to play.
static func run_blasts(view: PongArenaRenderer) -> Array[String]:
	var noises: Array[String] = []
	while not view._blasts.is_empty() and float(view._blasts[0]) > view.fight.pause_left:
		view._blasts.pop_front()
		var cols: Array = [CheatRegistry.ai_info(view.fight.ai_id)["col"], ArcadeGfx.P["red"], ArcadeGfx.P["sun"]]
		view.bang(300.0 + float(view.fx_rng.next_int(90)), 50.0 + float(view.fx_rng.next_int(180)), str(cols[view.fx_rng.next_int(3)]), 3)
		noises.append("boom")
	if view._laugh_due and view.fight.rising and view.fight.pause_left <= 1.7:
		view._laugh_due = false
		_spend_glitch(view, 1.2)
		view.bang(200.0, 120.0, ArcadeGfx.P["red"], 5)
		noises.append_array(["laugh", "crush"])
	return noises

static func step_visuals(view: PongArenaRenderer, dt: float) -> void:
	view.now += dt
	var light: bool = view.game != null and view.game.light_mode
	view.squash_fx.update(dt, light)
	view.fx_budget.sync_options(view.game.save if view.game != null else null, light)
	view.fx_budget.update(dt)
	for st in view.menu_stars:
		st[0] = float(st[0]) - float(st[2]) * 9.0 * dt
		if float(st[0]) < 0.0:
			st[0] = ArcadeGfx.W
	var net: bool = view._is_rallying()
	if view.fight != null and view.fight.boss:
		var sc: SunoCheat = view.fight.cheats.get("suno", null) as SunoCheat
		if sc != null and sc.has_daw():
			view.cracks.clear()
			view.j_glitch = minf(view.j_glitch, 0.08)
		var mc: MapperCheat = view.fight.cheats.get("mapper", null) as MapperCheat
		if mc != null and mc.is_rx_active():
			view.cracks.clear()
	for i in range(view.particles.size() - 1, -1, -1):
		var p: Dictionary = view.particles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["y"] = float(p["y"]) + float(p["vy"]) * dt
		p["vy"] = float(p["vy"]) + 120.0 * dt
		p["t"] = float(p["t"]) - dt * (1.2 if net else 1.0)
		if float(p["t"]) <= 0.0:
			view.particles.remove_at(i)
	for i in range(view.floor_hits.size()):
		view.floor_hits[i].z += dt
	view.j_punch *= pow(0.0005, dt)
	view.j_tilt *= pow(0.0005, dt)
	view.j_flash = maxf(0.0, view.j_flash - dt * 1.6)
	view.j_glitch = maxf(0.0, view.j_glitch - dt * (1.2 if net else 1.0))
	view.j_frame -= dt
	view.j_calm -= dt
	for i in range(view.cracks.size() - 1, -1, -1):
		view.cracks[i]["t"] = float(view.cracks[i]["t"]) - dt * (2.4 if net else 1.0)
		if float(view.cracks[i]["t"]) <= 0.0:
			view.cracks.remove_at(i)
	for i in range(view.rings.size() - 1, -1, -1):
		var r: Dictionary = view.rings[i]
		r["r"] = float(r["r"]) + (float(r["max"]) - float(r["r"])) * minf(1.0, dt * 9.0)
		r["t"] = float(r["t"]) - dt * (3.0 if net else 2.4)
		if float(r["t"]) <= 0.0:
			view.rings.remove_at(i)
	for i in range(view.pop_words.size() - 1, -1, -1):
		view.pop_words[i]["a"] = float(view.pop_words[i]["a"]) + dt * (1.15 if net else 1.0)
		if float(view.pop_words[i]["a"]) >= WORD_LIFETIME_SEC:
			view.pop_words.remove_at(i)
	for i in range(view.bits.size() - 1, -1, -1):
		var b: Dictionary = view.bits[i]
		b["x"] = float(b["x"]) + float(b["vx"]) * dt
		b["y"] = float(b["y"]) + float(b["vy"]) * dt
		b["vy"] = float(b["vy"]) + 260.0 * dt
		b["t"] = float(b["t"]) - dt * (1.6 if net else 1.0)
		if float(b["t"]) <= 0.0:
			view.bits.remove_at(i)

static func event(view: PongArenaRenderer, ev: Dictionary) -> void:
	var kind: String = ev["kind"]
	var data: Dictionary = ev["data"]
	var x: float = float(data.get("x", 200.0))
	var y: float = float(data.get("y", 146.0))
	if view.fight != null and kind != "word":
		var seen: Vector2 = view.at(382.0 if kind == "phase" else x, y)
		x = seen.x
		y = seen.y
	match kind:
		"wall":
			view.burst(x, y, ArcadeGfx.N["vi"], 6, 50.0)
			view.floor_hit(x, y, 0.3)
		"paddle":
			var side: int = int(data.get("side", 0))
			var is_smash: bool = bool(data.get("smash", false))
			if view.fight != null:
				view.squash_fx.on_paddle(side, is_smash, float(data.get("x", 200.0)), float(data.get("y", 146.0)), view.fight.balls, view.game != null and view.game.light_mode)
			var col: String = ArcadeGfx.P["sun"] if (is_smash and side == 0) else (ArcadeGfx.P["ok"] if side == 0 else "#e8e8e8")
			view.bang(x, y, col, 4 if is_smash else 1, true)
			if is_smash:
				var chain: int = int(data.get("chain", 0))
				var bot_name: String = str(CheatRegistry.ai_info(view.fight.ai_id)["name"]) if view.fight != null else "BOT"
				var label: String = ("%s SMASH !" % bot_name) if side == 1 else (("SMASH X%d !" % chain) if chain > 1 else "SMASH !")
				view.add_word(label, "#e8e8e8" if side == 1 else ArcadeGfx.P["sun"], 3.0 if side == 1 else 4.0, 78.0)
				if side == 0 and view.fight != null:
					view.fight.gash = 0.35
			var rally: int = int(data.get("rally", 0))
			if data.get("break", false):
				view.add_word("BREAK !", "#ff8938", 3.5, 78.0)
			elif rally > 0 and rally % 10 == 0:
				view.add_word("%d ECHANGES" % rally, ArcadeGfx.N["cy"], 3.0, 78.0)
		"goal":
			var side: int = int(data.get("side", 0))
			var dmg: int = int(data.get("damage", 1))
			var critical: bool = data.get("critical", false)
			var power := 2 + roundi(2.0 * float(data.get("intensity", 1.0)))
			if critical:
				var label := "CRIT ! -%d" % dmg if view.fight.boss else "CRIT ! +%d" % dmg
				view.add_word(label, ArcadeGfx.P["sun"], 4.0, 78.0)
			elif view.fight != null and not view.fight.boss:
				if side == 0:
					view.add_word(["POINT !", "ENCORE !", "TRIPLE !", "EN FEU !", "INARRETABLE"][clampi(view.fight.row - 1, 0, 4)], ArcadeGfx.P["ok"], 4.0 if view.fight.row > 2 else 3.0, 78.0)
			elif view.fight == null or not view.fight._s20_active():
				view.add_word("-%d PV" % dmg, ArcadeGfx.P["red"] if side == 1 else ArcadeGfx.P["ok"], minf(8.0, 4.0 + floor(float(dmg) / 6.0)), 96.0 if side == 1 else 66.0)
			if dmg > 11:
				_spend_glitch(view, 0.3)
			var color: String = "#e8e8e8" if side == 1 else ArcadeGfx.P["ok"]
			view.bang(clampf(x, 4.0 - ArcadeGfx.SIDE, 396.0 + ArcadeGfx.SIDE), y, ArcadeGfx.P["sun"] if critical else color, power, true)
		"bonus":
			var bkind: String = str(data.get("kind", "fork"))
			var spec: Dictionary = ArcadeGfx.BONUS.get(bkind, ArcadeGfx.BONUS["fork"])
			view.bang(x, y, spec["c"], 3, true)
			view.add_word(spec["n"], spec["c"], 3.0, 78.0)
		"build_beat":
			var beat: int = int(data.get("beat", 0))
			if beat == 0:
				_spend_glitch(view, 1.0)
				view.bang(view.crash_from.x, view.crash_from.y, ArcadeGfx.P["red"], 5)
			else:
				_spend_glitch(view, 0.35)
				view.bang(40.0 + float(view.fx_rng.next_int(320)), 40.0 + float(view.fx_rng.next_int(180)), [ArcadeGfx.N["cy"], ArcadeGfx.N["mg"], ArcadeGfx.P["red"]][beat % 3], 2)
			view.j_stop = 0.0
		"entrance":
			var step: int = int(data.get("beat", 0))
			var ai_col: String = str(CheatRegistry.ai_info(view.fight.ai_id)["col"])
			view.bang([312.0, 120.0, 90.0][step], [106.0, 112.0, 150.0][step], ai_col, [5, 2, 1][step] if view.fight.opening else [3, 2, 1][step])
			view.j_stop = 0.0
		"fury":
			_spend_glitch(view, 0.35)
			view.add_word("TRICHE X%d" % (1 << int(data.get("level", 1))), ArcadeGfx.P["red"], 4.0 + 0.5 * float(int(data.get("level", 1))), 100.0)
		"opened":
			_spend_glitch(view, 0.7)
			view.bang(200.0, 146.0, ArcadeGfx.P["red"], 5)
			view.j_stop = 0.0
			view.crash_tex = null
			view.crash_from = Vector2(200.0, 146.0)
			view.add_word("OVERDRIVE", ArcadeGfx.P["red"], 7.0, 66.0)
		"drop":
			_spend_glitch(view, 0.7)
			view.bang(200.0, 146.0, ArcadeGfx.P["red"], 5)
			var last_boss: bool = view.fight != null and view.fight.run_mode and view.fight.boss_round == view.fight.order_ids.size() - 1
			view.add_word("DERNIER BOSS" if last_boss and not view.fight.beta else "OVERDRIVE", ArcadeGfx.P["red"], 5.0 if last_boss else 7.0, 66.0)
		"phase":
			_spend_glitch(view, 0.6)
			view.bang(x if view.fight.turned > 0.0 else 378.0, y, ArcadeGfx.P["red"], 5)
			var phase_slow: float = view.fx_budget.request_phase_slow(FxBudget.PHASE_SLOW)
			if phase_slow > 0.0:
				view.j_slow = maxf(view.j_slow, phase_slow)
			view.add_word("PHASE 2", ArcadeGfx.P["red"], 6.0, 66.0)
		"cheat_warning":
			_spend_glitch(view, 0.3)
		"cheat_start":
			_spend_glitch(view, 0.45)
		"aimbot":
			if view.fight != null:
				view.prev_them = view.fight.them
			view.bang(x, y, ArcadeGfx.P["red"], 3)
			view.add_word("AIMBOT", ArcadeGfx.P["red"], 5.0, 78.0)
		"trio_start":
			_spend_glitch(view, 0.35)
			view.bang(376.0, view.fight.them if view.fight != null else 146.0, "#e8f0ee", 2)
		"trio_shot":
			view.bang(x, y, "#e8f0ee", 3)
		"revert":
			_spend_glitch(view, 0.6)
			view.bang(180.0, 22.0, ArcadeGfx.P["red"], 4)
			view.add_word("GIT REVERT : +20 PV", ArcadeGfx.P["red"], 3.0, 96.0)
		"revive_pending":
			view.j_slow = 0.9
			view._blasts = [3.3, 3.1, 2.9]
			view._laugh_due = true
		"boss_ko":
			view.j_slow = 0.9
			view._blasts = [2.65, 2.45, 2.3, 2.1, 1.85, 1.5]
			view.add_word("K.O. !", ArcadeGfx.P["red"], 7.0, 66.0)
		"level_unlocked":
			var opened: int = int(data.get("level", 1))
			view.add_word("NIVEAU %d DEBLOQUE !" % (opened + 1), str(ArcadeGfx.LEVELS[opened]["c"]), 3.0, 74.0)
		"retry", "revived":
			view.reset_interpolation()
			view.clear_juice()
			if kind == "revived":
				view.add_word("DEBOUT", ArcadeGfx.P["red"], 5.0, 78.0)
			else:
				view.fx_budget.reset_fight()
				view.death_attempt_at = view.now
				view.death_attempt_clock = true
		"round_enter":
			view.fx_budget.reset_fight() # new boss round: one slow per fight, fresh budget
			view.death_attempt_at = view.now
			view.death_attempt_clock = true
			view.death_broken_records.clear()
			view._death_recorded = -1
		"win":
			view.j_slow = 0.9
			view.add_word("K.O. !", ArcadeGfx.P["red"], 7.0, 66.0)
			view.bang(340.0, 120.0, ArcadeGfx.P["sun"], 5)
		"lose", "heart_lost":
			view.bang(40.0, 146.0, ArcadeGfx.P["red"], 5)
			view.j_slow = 1.6 if view.fight != null and view.fight.boss else 0.9
			view.death_record(kind)
		"word":
			view.add_word(str(data.get("text", "")), str(data.get("col", "#ffffff")), float(data.get("z", 3.0)), float(data.get("y", 90.0)))
		"bang":
			var on_ball: bool = view.fight != null and FxBudget.at_ball(float(data.get("x", 200.0)), float(data.get("y", 146.0)), view.fight.balls)
			view.bang(x, y, str(data.get("col", "#ffffff")), int(data.get("power", 1)), on_ball)
		"glitch":
			_spend_glitch(view, float(data.get("amount", 0.2)))
