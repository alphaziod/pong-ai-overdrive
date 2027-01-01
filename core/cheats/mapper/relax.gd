extends RefCounted

static func manual_head(engine, s: OverdriveFight, n: Dictionary, grade: int) -> bool:
	if n.get("new_combo", false):
		engine.health.combo_bonus = 7.0
	if not engine.s20.is_empty():
		var dp: Dictionary = engine.S20Health.s20_preset()
		var combo_end: bool = not n.has("P") and bool(n.get("last_combo", false))
		var d_rx: float
		match grade:
			0: d_rx = float(dp["rx_miss"])
			50: d_rx = float(dp["rx_50"])
			100: d_rx = float(dp["rx_100"])
			_: d_rx = float(dp["rx_300"]) + (float(dp["rx_combo_end"]) if combo_end else 0.0)
		return engine.lazer_hp_add(s, d_rx, grade == 0)
	return engine.lazer_hp_add(s, engine.health.judgement(grade, not n.has("P") and n.get("last_combo", false)))

static func on_manual_key(engine, s: OverdriveFight, slot: int, pressed: bool) -> void:
	if not engine.is_manual_song() or engine.mods.has("tape"):
		return
	var held: Array = engine.rx["key_held"]
	var idx_s: int = clampi(slot, 0, 2)
	if held[idx_s] == pressed:
		return
	var c: float = (engine.clock_time(s) - float(engine.rx["c0"])) if s.song_clock_live else float(engine.rx.c)
	var was_held := held.has(true)
	held[idx_s] = pressed
	if was_held != held.has(true):
		engine.rx.key_edges.append([c, was_held])
	if not pressed:
		return
	if idx_s < 2:
		engine.rx["key_count"][idx_s] = int(engine.rx["key_count"][idx_s]) + 1
		engine.rx["key_flash"][idx_s] = 1.0
	var w300: float = (floorf(80.0 - 6.0 * engine.OD) - 0.5) / 1000.0
	var w100: float = (floorf(140.0 - 8.0 * engine.OD) - 0.5) / 1000.0
	var w50: float = (floorf(200.0 - 10.0 * engine.OD) - 0.5) / 1000.0
	var cur_aim: Vector2 = engine.aim_at(s)
	var prev_aim: Vector2 = engine.rx.get("prev_aim", cur_aim)
	var flick_segs: Array[Vector2] = [prev_aim]
	for raw_p in s.cur_path:
		flick_segs.append(raw_p if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(raw_p.x), raw_p.y))
	flick_segs.append(cur_aim)
	var N_arr: Array = engine.rx["N"]
	var start_i: int = int(engine.rx["i"])
	# Tactile osu! cursor expand kick on every key tap!
	engine.rx["cursor_pop"] = 1.0
	# osu!lazer note-lock: find earliest unjudged hitobject within w50 under the cursor/flick polyline.
	# An unhit earlier object whose beat has not yet arrived (c < nT) locks later overlapping stream notes
	# against accidental early-50 leapfrogging; once c >= nT, clean recovery onto the next note is permitted!
	var hit_n: Dictionary = {}
	var hit_idx: int = -1
	for i in range(start_i, N_arr.size()):
		var n: Dictionary = N_arr[i]
		var nT: float = float(n["T"])
		if nT > c + w50:
			break
		if int(n["head"]) >= 0 or int(n["got"]) >= 0:
			continue
		var n_pos := Vector2(float(n["x"]), float(n["y"]))
		var reach_m: float = engine.radius * 1.15 + 1.0
		if absf(c - nT) <= w50 and (cur_aim.distance_to(n_pos) <= reach_m or engine._seg_dist(n_pos, flick_segs) <= reach_m):
			hit_n = n
			hit_idx = i
			break
		if c < nT:
			break
	if hit_n.is_empty():
		return
	# Cleanly expire any bypassed post-beat unhit note(s) before scoring hit_n so stream recovery stays chronological.
	for j_miss in range(start_i, hit_idx):
		var missed_n: Dictionary = N_arr[j_miss]
		if int(missed_n["head"]) < 0 and int(missed_n["got"]) < 0:
			missed_n["head"] = 0
			if int(engine.rx["combo"]) > 9:
				s.emit_sfx("osu_break", 100)
			rx_break(engine)
			if missed_n.has("P"):
				if manual_head(engine, s, missed_n, 0):
					return
			else:
				rx_finish_note(engine, s, missed_n, 0, float(missed_n["x"]), float(missed_n["y"]))
				if manual_head(engine, s, missed_n, 0):
					return
	var nT: float = float(hit_n["T"])
	var dt_signed: float = c - nT
	var dt_abs: float = absf(dt_signed)
	var slide: bool = hit_n.has("P")
	var nx: float = float(hit_n["x"])
	var ny: float = float(hit_n["y"])
	var j: int = 300 if dt_abs <= w300 else (100 if dt_abs <= w100 else 50)
	# ExtraScore groups non-perfect hits together. Health distinguishes the 50 window.
	hit_n["head"] = maxi(j, 100)
	engine.rx["combo"] = int(engine.rx["combo"]) + 1
	engine.rx["max"] = maxi(int(engine.rx["max"]), int(engine.rx["combo"]))
	engine.rx["up"] = 1.0
	engine.rx_sound(s, hit_n, 0)
	engine.rx["pops"].append({"x": nx, "y": ny, "t": "hit", "c": str(hit_n["c"]), "k": "s" if slide else "", "a": 0.0, "great": j == 300})
	if not engine.s20.is_empty():
		engine.S20Visuals.add_ur_tick(engine, dt_signed, j == 300, j >= 100)
		engine.S20Visuals.spawn_hit_sparks(engine, nx, ny, str(hit_n["c"]), j == 300, true)
		if j == 300 and int(engine.rx["combo"]) % 25 == 0:
			engine.rx["milestone_t"] = 0.65
			engine.rx["milestone_n"] = int(engine.rx["combo"])
			s.emit_sfx("power")
		s.shake = maxf(s.shake, 0.045 if j == 300 else 0.02)
	if slide:
		hit_n["hits"] = int(hit_n["hits"]) + 1
		hit_n["follow"] = true
		if c >= nT:
			hit_n["grip"] = 1.0
	else:
		rx_finish_note(engine, s, hit_n, int(hit_n["head"]), nx, ny)
	manual_head(engine, s, hit_n, j)

static func rx_finish_note(engine, s: OverdriveFight, n: Dictionary, got: int, nx: float, ny: float) -> void:
	var was_unjudged: bool = int(n.get("got", -1)) < 0
	n["got"] = got
	if was_unjudged:
		var N_cur: Array = engine.rx.get("N", [])
		if is_same(engine.rx.get("done_ref"), N_cur):
			engine.rx["done"] = int(engine.rx.get("done", 0)) + 1
		else:
			engine._rx_done_count()
	engine.rx["sum"] = int(engine.rx["sum"]) + got
	if got < 300:
		engine.rx["pops"].append({"x": nx, "y": ny, "t": "100" if got == 100 else "miss", "a": 0.0})
	if not s.extra_rush:
		return
	var is_man: bool = bool(engine.rx.get("manual", false))
	engine.extra_hits[0 if got == 300 else (1 if got == 100 else 2)] += 1
	engine.extra_max_combo = maxi(engine.extra_max_combo, int(engine.rx["max"]))
	s.extra_score.on_note(got, int(engine.rx["combo"]), s.extra_stage, true)
	if is_man:
		return
	var rx_hp: int = 0
	if got == 300:
		var acc_h: int = int(engine.rx.get("heal_acc", 0)) + 1
		if acc_h >= 4:
			engine.rx["heal_acc"] = 0
			rx_hp = 3
		else:
			engine.rx["heal_acc"] = acc_h
	else:
		rx_hp = -7 if got == 100 else -12
	if rx_hp != 0 and s.extra_hp_delta(float(rx_hp), got == 0):
		var N_arr: Array = engine.rx["N"]
		var f_hits := [0, 0, 0]
		var f_done: int = 0
		for note in N_arr:
			var ng := int(note["got"])
			if ng >= 0:
				f_done += 1
				f_hits[0 if ng == 300 else (1 if ng == 100 else 2)] += 1
		var f_acc: float = float(engine.rx["sum"]) / float(300 * maxi(1, f_done))
		var f_max: int = int(engine.rx["max"])
		engine.rx.clear()
		engine.osu["has_last"] = false
		engine.mods["res"] = {"g": "F", "c": "#ff2f4f", "acc": f_acc, "max": f_max, "pv": 0, "hits": f_hits, "failed": true}
		if s.ai_id == "mapper":
			s._event("map_result", engine.mods["res"])
		s.emit_sfx("osu_break", 120)
		s.shake = 0.6

static func rx_break(engine) -> void:
	engine.rx["combo"] = 0

# Time of dispatch on the heard-song clock, in the same order as the raw mouse path.
static func rx_motion(engine, s: OverdriveFight, heard: float) -> void:
	if engine.rx.is_empty() or engine.mods.has("tape") or s.cur_path.is_empty():
		return
	if not engine.rx.has("times"):
		engine.rx.times = []
	var stamp: float = heard - float(engine.rx.c0)
	var stamps: Array = engine.rx.times
	if stamps.size() < s.cur_path.size():
		while stamps.size() < s.cur_path.size():
			stamps.append(stamp)
	elif not stamps.is_empty() and s.cur_path.size() >= s.MAX_CURSOR_PATH_SAMPLES:
		stamps[stamps.size() - 1] = stamp

# A key-up delivered just before this step can still be after the slider checkpoint.
static func held_at(engine, t: float) -> bool:
	for edge in engine.rx.key_edges:
		if edge[0] > t:
			return edge[1]
	return engine.rx.key_held.has(true)

static func tracked_at(engine, n: Dictionary, t: float, segs: Array[Vector2], times: Array, reach: float, fallback: bool) -> bool:
	if times[0] >= t or times[-1] < t:
		return fallback
	for i in range(1, times.size()):
		if times[i] >= t:
			var u := inverse_lerp(float(times[i-1]), float(times[i]), t)
			return segs[i-1].lerp(segs[i], u).distance_squared_to(engine.rx_point(n, t)) <= reach * reach
	return fallback

static func rx_play(engine, s: OverdriveFight, dt: float) -> void:
	engine.radius = engine.BIG
	s.talk = {}
	s.wait = 2.0
	engine.rx["t"] = float(engine.rx["t"]) + dt
	engine.osu["t"] = float(engine.osu["t"]) + dt
	var previous: float = engine.rx["c"]
	var c: float
	if engine.is_manual_song():
		# The full song starts at zero. CUE is the mid-song drop used by RELAX.
		if engine.s20.is_empty():
			c = maxf(previous, s.song_heard_time) if s.song_clock_live else previous + dt
		else:
			c = engine.s20.time
	elif bool(engine.rx.get("seek_guard", false)) and s.song_clock_live:
		if absf(s.song_heard_time - (float(engine.rx["c0"]) + previous)) < 1.5:
			engine.rx.erase("seek_guard")
			c = maxf(previous, s.song_heard_time - float(engine.rx["c0"]))
		else:
			c = previous + dt
	else:
		c = engine.clock_time(s) - float(engine.rx["c0"])
	engine.rx["c"] = c
	var lead: float = clampf(s.song_lag + 0.005, 0.012, 0.08)
	# Exact osu! OD hit windows (OsuHitWindows.cs): 300 = floor(80 - 6*OD) - 0.5 ms, miss = floor(200 - 10*OD) - 0.5 ms.
	var w300: float = (floorf(80.0 - 6.0 * engine.OD) - 0.5) / 1000.0
	var w50: float = (floorf(200.0 - 10.0 * engine.OD) - 0.5) / 1000.0
	engine.rx["hurt"] = maxf(0.0, float(engine.rx["hurt"]) - dt * 6.0)
	engine.rx["up"] = maxf(0.0, float(engine.rx["up"]) - dt * 6.0)
	engine.rx["bar"] = float(s.score[0]) if s.extra_rush else lerpf(float(engine.rx["bar"]), minf(float(s.limit(0) - 1), float(s.score[0]) + engine._rx_pv()), 1.0 - exp(-dt * 14.0))
	var pops: Array = engine.rx["pops"]
	var pw_i: int = 0
	for p in pops:
		var before: float = float(p["a"])
		p["a"] = before + dt
		if str(p["t"]) == "hit" and before < engine.FLY and float(p["a"]) >= engine.FLY:
			engine.rx["hurt"] = 1.0
		if float(p["a"]) < 0.6:
			pops[pw_i] = p
			pw_i += 1
	if pw_i < pops.size():
		pops.resize(pw_i)
	var cur_aim: Vector2 = engine.aim_at(s)
	var trail: Array = engine.rx["trail"]
	trail.push_front(cur_aim)
	if trail.size() > 40:
		trail.resize(40)
	# Build unaccumulated cursor polyline from previous tick through all raw OS mouse events to cur_aim.
	var prev_aim: Vector2 = engine.rx.get("prev_aim", cur_aim)
	var segs: Array[Vector2] = [prev_aim]
	var stamps: Array = engine.rx.get("times", [])
	var timed := not stamps.is_empty() and stamps.size() == s.cur_path.size()
	var times := [previous if timed else c]
	for k in range(s.cur_path.size()):
		var raw_p := s.cur_path[k]
		segs.append(raw_p if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(raw_p.x), raw_p.y))
		times.append(clampf(stamps[k], times[-1], maxf(previous, c)) if timed else c)
	stamps.clear()
	s.cur_path.clear()
	segs.append(cur_aim)
	times.append(c)
	engine.rx["prev_aim"] = cur_aim
	var is_man: bool = bool(engine.rx.get("manual", false))
	var any_held: bool = false
	if is_man:
		var kh: Array = engine.rx["key_held"]
		any_held = bool(kh[0]) or bool(kh[1]) or bool(kh[2])
		for ki in range(2):
			engine.rx["key_flash"][ki] = maxf(0.0, float(engine.rx["key_flash"][ki]) - dt * 6.0)
		var elapsed: float = engine.health.active_seconds(previous, c) if engine.s20.is_empty() else 0.0 # S20 drains in _s20_tick
		if elapsed > 0.0:
			engine.lazer_hp_add(s, -engine.health.rate * elapsed, false)
	var N_arr: Array = engine.rx["N"]
	var i_idx: int = int(engine.rx["i"])
	for i in range(i_idx, N_arr.size()):
		if engine.rx.is_empty():
			return
		var n: Dictionary = N_arr[i]
		var nT: float = float(n["T"])
		if nT > c + 0.1:
			break
		if int(n["got"]) >= 0:
			if i == i_idx and c > maxf(nT, float(n["z"])) + 0.15:
				i_idx += 1
			continue
		var slide: bool = n.has("P")
		var nx: float = float(n["x"])
		var ny: float = float(n["y"])
		var got: int = -1
		if int(n["head"]) < 0:
			var contact: float = n.get("contact", INF)
			if not is_man and contact == INF and c >= nT - maxf(w300, lead):
				contact = engine._rx_contact(Vector2(nx, ny), segs, times, engine.radius + 0.5, nT - maxf(w300, lead), nT + w50)
				if contact != INF:
					n.contact = contact
			if not is_man and c >= nT - lead and contact != INF:
				n["head"] = 300 if contact <= nT + w300 else 100
				engine.rx["combo"] = int(engine.rx["combo"]) + 1
				engine.rx["up"] = 1.0
				engine.rx["cursor_pop"] = 0.85
				engine.rx_sound(s, n, 0)
				engine.rx["pops"].append({"x": nx, "y": ny, "t": "hit", "c": str(n["c"]), "k": "s" if slide else "", "a": minf(0.0, c - nT)})
				engine.S20Visuals.spawn_hit_sparks(engine, nx, ny, str(n["c"]), int(n["head"]) == 300, true)
				if slide:
					n["hits"] = int(n["hits"]) + 1
					n["follow"] = true # immediate 2.4x follow area (also covers late-head catch-up like osu!lazer SliderInputManager)
					if c >= nT:
						n["grip"] = 1.0
				else:
					got = int(n["head"])
			elif c > nT + w50 or (not engine.s20.is_empty() and c >= engine.s20.sections[engine.s20.next].end):
				n["head"] = 0
				if int(engine.rx["combo"]) > 9:
					s.emit_sfx("osu_break", 100)
				rx_break(engine)
				if is_man and slide and manual_head(engine, s, n, 0):
					return
				if not slide:
					got = 0
		if slide and c >= nT: # real osu! slider tracking: 2.4x while tracking, 1.0x to catch/recatch, ticks, repeats, -36 ms tail leniency
			var at_b: Vector2 = engine.rx_point(n, c)
			var track_r: float = engine.radius * (2.4 if bool(n["follow"]) else 1.0) + 0.5
			var in_zone: bool = engine._seg_dist(at_b, segs) <= track_r
			n["follow"] = in_zone and (any_held if is_man else true)
			n["grip"] = move_toward(float(n["grip"]), 1.0 if bool(n["follow"]) else 0.0, dt / 0.12)
			# Slider ticks
			var ticks: Array = n["ticks"]
			var ti: int = int(n["tick_i"])
			while ti < ticks.size() and c >= float(ticks[ti]):
				var caught := (not is_man or held_at(engine, ticks[ti])) and tracked_at(engine, n, ticks[ti], segs, times, track_r, in_zone)
				if caught:
					n["hits"] = int(n["hits"]) + 1
					engine.rx["combo"] = int(engine.rx["combo"]) + 1
					engine.rx["up"] = 1.0
					var tk_p: Vector2 = engine.rx_point(n, float(ticks[ti]))
					engine.S20Visuals.spawn_hit_sparks(engine, tk_p.x, tk_p.y, str(n["c"]), false, true)
				else:
					if int(engine.rx["combo"]) > 9:
						s.emit_sfx("osu_break", 100)
					rx_break(engine)
				if is_man:
					var dp_tk: Dictionary = engine.S20Health.s20_preset()
					var d_tk: float = (float(dp_tk["rx_tick_hit"]) if caught else float(dp_tk["rx_tick_miss"])) if not engine.s20.is_empty() else engine.health.slider_part(caught, true, false)
					if engine.lazer_hp_add(s, d_tk, false if not engine.s20.is_empty() else true):
						return
				ti += 1
			n["tick_i"] = ti
			# Repeat edge hitsounds (early by lead) and judgement
			var times_n: int = int(n["times"])
			var edge: int = int(n["edge"])
			while edge <= times_n and c >= lerpf(nT, float(n["z"]), float(edge) / float(times_n)) - lead:
				if bool(n["follow"]):
					engine.rx_sound(s, n, edge)
				edge += 1
			n["edge"] = edge
			var rep_i: int = int(n["rep_i"])
			while rep_i < times_n and c >= lerpf(nT, float(n["z"]), float(rep_i) / float(times_n)):
				var turn_at := lerpf(nT, n.z, float(rep_i) / float(times_n))
				var caught := (not is_man or held_at(engine, turn_at)) and tracked_at(engine, n, turn_at, segs, times, track_r, in_zone)
				if caught:
					n["hits"] = int(n["hits"]) + 1
					engine.rx["combo"] = int(engine.rx["combo"]) + 1
					engine.rx["up"] = 1.0
					var rb_p: Vector2 = engine.rx_point(n, turn_at)
					engine.S20Visuals.spawn_hit_sparks(engine, rb_p.x, rb_p.y, str(n["c"]), true, true)
				else:
					if int(engine.rx["combo"]) > 9:
						s.emit_sfx("osu_break", 100)
					rx_break(engine)
				if is_man:
					var dp_rp: Dictionary = engine.S20Health.s20_preset()
					var d_rp: float = (float(dp_rp["rx_tick_hit"]) if caught else float(dp_rp["rx_tick_miss"])) if not engine.s20.is_empty() else engine.health.slider_part(caught, false, false)
					if engine.lazer_hp_add(s, d_rp, false if not engine.s20.is_empty() else true):
						return
				rep_i += 1
			n["rep_i"] = rep_i
			# Exact osu! LegacyLastTickOffset (-36 ms, clamped to half duration)
			var tail_t: float = maxf(nT + (float(n["z"]) - nT) * 0.5, float(n["z"]) - 0.036)
			var crossed_tail := previous < tail_t and c >= tail_t
			var held_tail := crossed_tail and (not is_man or held_at(engine, tail_t)) and tracked_at(engine, n, tail_t, segs, times, track_r, in_zone)
			if not n.tail and c >= tail_t and (n.follow or held_tail):
				n["tail"] = true
				n["hits"] = int(n["hits"]) + 1
			if c >= float(n["z"]) and int(n["head"]) >= 0:
				var h_cnt: int = int(n["hits"])
				var tot_cnt: int = maxi(2, int(n["total"]))
				got = 300 if h_cnt >= tot_cnt else (100 if h_cnt > 0 else 0)
				nx = at_b.x
				ny = at_b.y
				if bool(n["tail"]):
					engine.rx["combo"] = int(engine.rx["combo"]) + 1
					engine.rx["up"] = 1.0
					engine.S20Visuals.spawn_hit_sparks(engine, nx, ny, str(n["c"]), got == 300, true)
		engine.rx["max"] = maxi(int(engine.rx["max"]), int(engine.rx["combo"]))
		if got < 0:
			continue
		rx_finish_note(engine, s, n, got, nx, ny)
		if is_man:
			if slide:
				var dp_tl: Dictionary = engine.S20Health.s20_preset()
				var d_tl: float = ((float(dp_tl["rx_tick_hit"]) + (float(dp_tl["rx_combo_end"]) if bool(n["last_combo"]) else 0.0)) if bool(n["tail"]) else 0.0) if not engine.s20.is_empty() else engine.health.slider_part(n["tail"], false, true, n["last_combo"])
				engine.lazer_hp_add(s, d_tl, false)
			else:
				manual_head(engine, s, n, got)
		if engine.rx.is_empty():
			return
	# Manual spinner windows, including the transition back to Pong.
	if is_man:
		engine.rx.key_edges.clear()
		for sp in engine.rx.get("spins", []):
			var t0: float = float(sp["t0"])
			var t1: float = float(sp["t1"])
			sp["bonus_pop"] = float(sp.get("bonus_pop", 0.0)) * exp(-dt / 0.14)
			if c >= t0 and c < t1:
				var rel: Vector2 = cur_aim - engine.SPIN_AT
				if any_held and rel.length() > 8.0:
					var ang: float = atan2(rel.y, rel.x)
					if bool(sp["has_ang"]):
						var da: float = absf(wrapf(ang - float(sp["prev_ang"]), -PI, PI))
						if da > 0.02 and da < 2.2:
							var old_turns := floori(sp["turns"])
							sp["rot"] = float(sp["rot"]) + da
							sp["turns"] = float(sp["turns"]) + da / TAU
							var turns := floori(sp["turns"])
							var req_sp: int = maxi(1, ceili(float(sp["need"])))
							for turn_i in range(old_turns + 1, mini(turns, int(sp["max_turns"])) + 1):
								engine.lazer_hp_add(s, 0.85 if turn_i <= int(sp["need"]) + 2 else 1.0, false)
								if s.extra_rush and not s.b01_mode:
									var sp_res: Dictionary = s.extra_score.on_spinner_turn(turn_i, req_sp)
									if bool(sp_res.get("bonus", false)):
										sp["bonus_pts"] = int(sp.get("bonus_pts", 0)) + int(sp_res["pts"])
										sp["bonus_pop"] = 1.0
										s.emit_sfx("hit", mini(14, 6 + (turn_i - req_sp) / 2))
							if not bool(sp["done"]) and float(sp["turns"]) >= float(sp["need"]):
								sp["done"] = true
								s.emit_sfx("power")
					sp["prev_ang"] = ang
					sp["has_ang"] = true
				else:
					sp["has_ang"] = false
			elif c >= t1 and not bool(sp["judged"]):
				sp["judged"] = true
				var progress := float(sp["turns"]) / float(sp["need"])
				var grade := 300 if progress >= 1.0 else (100 if progress > 0.9 else (50 if progress > 0.75 else 0))
				if grade > 0:
					engine.rx["combo"] = int(engine.rx["combo"]) + 1
					engine.rx["max"] = maxi(int(engine.rx["max"]), int(engine.rx["combo"]))
					engine.rx["pops"].append({"x": engine.SPIN_AT.x, "y": engine.SPIN_AT.y, "t": "hit", "c": "#3dffb0", "k": "", "a": 0.0})
				else:
					rx_break(engine)
				s.extra_score.on_note(100 if grade == 50 else grade, int(engine.rx["combo"]), s.extra_stage, true)
				engine.health.combo_bonus = 7.0
				var dp_sp: Dictionary = engine.S20Health.s20_preset()
				var d_sp: float = (8.0 if grade == 300 else (float(dp_sp["rx_100"]) if grade == 100 else (float(dp_sp["rx_50"]) if grade == 50 else float(dp_sp["rx_miss"])))) if not engine.s20.is_empty() else engine.health.judgement(grade, true)
				if engine.lazer_hp_add(s, d_sp, grade == 0):
					return
	engine.rx["i"] = i_idx
	var end_limit: float = float(engine.rx.get("out_end", engine.OUT))
	if c < end_limit and (is_man or float(engine.rx["t"]) < end_limit + 4.0):
		return
	if is_man:
		engine.final_win(s)
		return
	var total_n: int = maxi(1, N_arr.size())
	var acc: float = float(engine.rx["sum"]) / float(300 * total_n)
	var k: int = 0 if acc >= 0.95 else (1 if acc >= 0.88 else (2 if acc >= 0.76 else (3 if acc >= 0.6 else 4)))
	# Intentional (owner, 2026-12-27): in Mode Extra RELAX, the boss takes 0 PV — it is a pure fun survival challenge (player can still fail at 0 HP).
	var pv: int = 0 if s.extra_rush else mini(floori(engine._rx_pv() + 0.001), maxi(0, s.limit(0) - 1 - s.score[0]))
	var grades: String = "SABCD"
	var grade_cols: Array[String] = [ArcadeGfx.P["sun"], ArcadeGfx.P["ok"], "#7fb8ff", "#c38bff", "#ff3b4f"]
	var hits := [0, 0, 0]
	for note in N_arr:
		var got := int(note["got"])
		hits[0 if got == 300 else (1 if got == 100 else 2)] += 1
	var max_combo: int = int(engine.rx["max"])
	engine.rx.clear()
	engine.osu["has_last"] = false
	engine.mods["t"] = 0.0
	engine.mods["back"] = 0.0
	engine.mods["detach_from"] = engine.aim_at(s)
	engine.pointer_seen = -1.0 # Smoothly detach cursor into the served Pong ball instead of breaking it apart under the mouse!
	s.emit_sfx("zap")
	engine.mods["res"] = {"g": grades[k], "c": grade_cols[k], "acc": acc, "max": max_combo, "pv": pv, "hits": hits}
	if s.ai_id == "mapper":
		s._event("map_result", engine.mods["res"])
	s.score[0] += pv
	s.serve(1 if k < 4 else -1)
	s.hold = 0.0
	s.freeze = 0.1 # until the arena is whole
	if k < 2 and not s.balls.is_empty():
		var b: PongBall = s.balls[0]
		b.fire = 1
		b.vx *= 1.5 # a strong ball, but he may send it back: a sure goal on top was far more than 5 PV
	if pv > 0:
		s.emit_bang(374.0, s.them, ArcadeGfx.P["sun"], 4)
	s.emit_sfx("crush" if k < 4 else "laugh")
	s.shake = 0.6
