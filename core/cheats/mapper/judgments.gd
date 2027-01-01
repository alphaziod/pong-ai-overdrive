extends RefCounted

# Speed multiplier applied to `engine.SLOW` when returning the ball to the boss after a player circle miss.
# Raised from 1.0 to 1.35 (capped at `top_speed`) so a miss zips back crisply instead of creating a slow dead-flight wait.
const MISS_RETURN_SPEED_MULT: float = 1.35
# Crisp miss-return horizontal speed (px/s) exclusively in B01 (SR 12) so missed volleys keep high tempo without 4-star lobs.
const B01_MISS_RETURN_SPEED_PX: float = 850.0

static func judge(engine, s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	if float(r["hit"]) < 0.0:
		engine.turns += 1 # a series is over, missed here, hit in _release: counted before the end of a slider, the tempo went up two steps at once
	r["done"] = true
	b.clear_miss()
	var is_showcase: bool = bool(q.get("showcase", false))
	if float(r["hit"]) < 0.0:
		if is_showcase:
			engine._pop(float(r["x"]), float(r["y"]), "miss")
			if int(engine.osu["combo"]) > 2:
				s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
				s.emit_sfx("osu_break", 120)
			engine.osu["combo"] = 0
			q["clean"] = false
			for e in q["R"]:
				if not bool(e["done"]):
					return
			engine._release(s, b, r)
			return
		b.meta.erase("mapper_rail")
		engine._pop(float(r["x"]), float(r["y"]), "miss")
		if int(engine.osu["combo"]) > 2:
			s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
			s.emit_sfx("osu_break", 120)
		# Intentional (owner, 2026-12-26): a miss costs nothing on the stack any more. The boss gets the ball back every time, that is enough.
		engine.osu["combo"] = 0 # the tempo stays up (Saya): a miss never makes him easier
		engine.osu["fc_streak"] = 0
		engine.osu["goal_pressure"] = 0.0
		if s.extra_rush and engine.s20.is_empty() and not s.b01_mode:
			engine.osu["punish"] = true # Arm a fast corner counter-attack so misses carry real Pong goal threat.
		b.vx = B01_MISS_RETURN_SPEED_PX if s.b01_mode else minf(engine.top_speed(s), engine.SLOW * MISS_RETURN_SPEED_MULT)
		b.meta.erase("legs")
		b.vy = clampf((s.them - b.y) / maxf(0.2, (382.0 - b.x) / b.vx), -130.0, 130.0)
		b.fire = 0
		b.miss = 0.0
		b.has_miss = true
		b.meta["mapper_easy"] = true
		b.trail.clear()
		s.emit_bang(b.x, b.y, "#ff3b4f", 3)
		s.emit_sfx("crush")
		s.shake = maxf(s.shake, 0.35)
		s.emit_glitch(0.2)
		if s.extra_rush:
			engine.extra_hits[2] += 1
			s.extra_score.on_note(0, 0, s.extra_stage)
			var miss_d: float = float(B01Hp.preset()["hp_miss"]) if s.b01_mode else -30.0
			engine.pong_hp(s, 0, roundi(miss_d), true) # Mode Extra / b01 miss HP penalty (fatal at 0 HP)
		return
	var is_great: bool = float(r["hit"]) < engine.great(s) and not r.get("short_hold", false)
	if r.has("hold_key"):
		engine._log_timing(s, "own_slider", r.signed_hit, engine.great(s), "300" if is_great else "100")
	engine.osu["combo"] = int(engine.osu["combo"]) + 1
	engine.extra_max_combo = maxi(engine.extra_max_combo, int(engine.osu["combo"]))
	if int(engine.osu["combo"]) == 30:
		s.feat("m-mapper")
	if not is_great:
		q["clean"] = false
		q["soft"] = int(q.get("soft", 0)) + 1
		engine._pop(float(r["x"]), float(r["y"]) - 6.0, "100")
	if s.extra_rush:
		engine.extra_hits[0 if is_great else 1] += 1
		s.extra_score.on_note(300 if is_great else 100, int(engine.osu["combo"]), s.extra_stage)
		# Mode Extra emotional elevator (or balanced B01Hp preset on b01_mode): 300 heals, 100 drains without killing on its own.
		var hp_d: float
		if s.b01_mode:
			var bp: Dictionary = B01Hp.preset()
			hp_d = float(bp["hp_300"]) if is_great else (0.0 if is_showcase else float(bp["hp_100_streak"] if int(q.get("soft", 0)) >= 3 else bp["hp_100"]))
		else:
			hp_d = 9.0 if is_great else (0.0 if is_showcase else (-20.0 if int(q.get("soft", 0)) >= 3 else -15.0))
		if absf(hp_d) > 0.01 and engine.pong_hp(s, 300 if is_great else 100, roundi(hp_d), false):
			b.meta.erase("mapper_rail")
			return
	for e in q["R"]:
		if not bool(e["done"]):
			return
	if q.has("chart"):
		return # Timed charts release in step(), after the actual tail.
	punch(engine, s, b, r)
	engine._release(s, b, r)

static func punch(engine, s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	var is_clean: bool = bool(q["clean"])
	var big_volley: bool = (q.get("R", []) as Array).size() >= 5
	s.emit_bang(b.x, b.y, str(r["c"]), (5 if big_volley else 3) if is_clean else 1)
	if is_clean:
		b.fire = 1
		s.emit_sfx("whoosh")
		if not engine.s20.is_empty():
			s.shake = maxf(s.shake, 0.26 if big_volley else 0.14)
			if big_volley:
				s.emit_sfx("smash")

static func judge_head(engine, s: OverdriveFight, p: Dictionary) -> void:
	var h: Dictionary = p["head"]
	var t: float = float(p["t"])
	h["t"] = t
	var hit: float = float(h["hit"])
	if (t > 0.0) if hit >= 0.0 else not ((bool(h["bad"]) and t <= 0.0) or t < -engine.late(s)):
		return
	h["done"] = true
	engine.turns += 1
	var mine: int = 2 if hit < 0.0 else (0 if hit < engine.great(s) * engine.HEAD_OD else 1)
	p["mine"] = mine
	p["told"] = engine.clock_time(s)
	p["vx"] = float(p["vx"]) * engine.MINE[mine]
	p["vy"] = float(p["vy"]) * engine.MINE[mine]
	if mine == 2:
		engine._pop(float(h["x"]), float(h["y"]), "miss")
		if int(engine.osu["combo"]) > 2:
			s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
		s.emit_sfx("osu_break", 120)
		s.shake = maxf(s.shake, 0.3)
		engine.osu["combo"] = 0
		engine.osu["fc_streak"] = 0
		engine.osu["goal_pressure"] = 0.0
		if s.extra_rush:
			engine.extra_hits[2] += 1
			s.extra_score.on_note(0, 0, s.extra_stage)
			engine.pong_hp(s, 0, -30, true)
		return
	engine.osu["combo"] = int(engine.osu["combo"]) + 1
	engine.extra_max_combo = maxi(engine.extra_max_combo, int(engine.osu["combo"]))
	if int(engine.osu["combo"]) == 30:
		s.feat("m-mapper")
	if s.extra_rush:
		engine.extra_hits[0 if mine == 0 else 1] += 1
		s.extra_score.on_note(300 if mine == 0 else 100, int(engine.osu["combo"]), s.extra_stage)
		if mine == 0 and bool(p.get("rev", false)):
			# Intentional (owner, 2026-12-29): nailing a reverse slider with a 300 awards a +20 HP bonus!
			if not engine.s20.is_empty():
				engine.lazer_hp_add(s, 20.0, false)
			else:
				engine.pong_hp(s, 300, 20, false)
		else:
			engine.pong_hp(s, 300 if mine == 0 else 100, 9 if mine == 0 else -10, false)
	if mine == 1:
		engine._pop(float(h["x"]), float(h["y"]) - 6.0, "100")

# Why: osu!lazer multi-key slider hold tracking. Pressing K2 while holding K1 and then releasing K1 hands
# the slider hold seamlessly to K2 instead of dropping `short_hold`; `short_hold` triggers only when the last
# held tap key is released before `hold_until` (or when `KEY_NONE` cancels holds on pause).
static func release_slider(engine, s: OverdriveFight, key: int) -> void:
	var had_tracked_keys: bool = not engine._pong_held_keys.is_empty()
	if key == KEY_NONE:
		engine._pong_held_keys.clear()
	elif engine._pong_held_keys.has(key):
		engine._pong_held_keys.erase(key)
	elif had_tracked_keys:
		return
	var still_holding_other: bool = not engine._pong_held_keys.is_empty()
	var c: float = engine.clock_time(s)
	for b in s.balls:
		var q: Dictionary = b.meta.get("mapper_rail", {})
		for r in q.get("R", []):
			if r.done or not r.has("hold_key"):
				continue
			if still_holding_other:
				if r.hold_key == key:
					r.hold_key = engine._pong_held_keys[-1]
				continue
			if not had_tracked_keys and key != KEY_NONE and r.hold_key != key:
				continue
			if c < r.hold_until:
				r.short_hold = true

static func on_swing(engine, s: OverdriveFight) -> bool:
	if engine.osu.is_empty():
		return false
	if not engine.rx.is_empty() or engine.mods.has("tape"):
		return true
	var c: float = engine.clock_time(s)
	var best: Variant = null
	var best_kind: String = "circle"
	var late_w: float = engine.late(s)
	for b in s.balls:
		var q: Variant = b.meta.get("mapper_rail", null)
		var p: Variant = b.meta.get("mapper_path", null)
		if q is Dictionary:
			# Strict osu!lazer chronological note-lock on rails: only the earliest unjudged, unhit note
			# whose late window has not expired can receive a tap (never leapfrog or brick later stream notes).
			for r in q["R"]:
				if not bool(r["done"]):
					var rt: float = float(r["T"]) - c
					r["t"] = rt
					if not bool(r["bad"]) and float(r["hit"]) < 0.0 and rt > -late_w:
						if rt < engine.WILD and (best == null or float(r["T"]) < float(best["T"])):
							best = r
							best_kind = "own_slider" if r.has("slide") else "circle"
						break
		elif p is Dictionary and bool(p.get("rev", false)):
			var h: Dictionary = p["head"]
			if not bool(h["done"]):
				var rt_h: float = float(h["T"]) - c
				h["t"] = rt_h
				if not bool(h["bad"]) and float(h["hit"]) < 0.0 and rt_h < engine.WILD and rt_h > -late_w:
					if best == null or float(h["T"]) < float(best["T"]):
						best = h
						best_kind = "rev_slider"
	if best == null:
		return false
	var bt: float = float(best["t"])
	var win: float = engine.great(s) * (engine.HEAD_OD if best_kind == "rev_slider" else 1.0)
	if bt > engine.early(s):
		for b in s.balls:
			if b.vx < 0.0 and b.x < 100.0:
				return false
		if best_kind == "rev_slider":
			best["bad"] = true
			engine._log_timing(s, best_kind, -bt, win, "early")
			s.emit_sfx("osu_hit", 90)
			return true
		# osu!lazer early-hit protection on player rails: block premature tap outside [-early, +late]
		# without poisoning the upcoming circle/slider into an unclickable `bad` miss.
		return true
	best["hit"] = absf(bt)
	if best.has("hold_until"):
		best.hold_key = engine.s20.get("swing_key", engine._last_swing_key) if not engine.s20.is_empty() else engine._last_swing_key
		best.signed_hit = -bt
	else:
		engine._log_timing(s, best_kind, -bt, win, "300" if absf(bt) < win else "100")
	if best.has("source"):
		engine.S20.s20_sound(engine, s, best, 0)
	elif best.has("hs"):
		engine.rx_sound(s, best, 0)
	else:
		s.emit_sfx("osu_hit", 110)
	engine._pop(float(best["x"]), float(best["y"]), "hit", str(best["c"]), int(best["n"]))
	engine.osu["combo_pop"] = 1.0
	engine.S20Visuals.spawn_hit_sparks(engine, float(best["x"]), float(best["y"]), str(best["c"]), absf(bt) < win, false)
	if not engine.s20.is_empty() or engine.behavior.use_chart_cs:
		engine.S20Visuals.add_ur_tick(engine, -bt, absf(bt) < win, true)
		s.shake = maxf(s.shake, 0.06 if absf(bt) < win else 0.03)
	if best.has("b01_idx") and int(best["b01_idx"]) == 0 and engine.behavior.has_method("mark_first_circle_hit"):
		engine.behavior.mark_first_circle_hit(c)
	return true
