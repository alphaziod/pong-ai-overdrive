extends RefCounted

# DAW state construction, mid-fight tube swapping, background melody streaming,
# and 8-mode shot choreography generator for SunoCheat.

const KINDS: Dictionary = {
	"mel": "MELODIE : RENVOIE LES NOTES",
	"gli": "GLISSE : SUIS LE RUBAN",
	"bat": "BATTERIE : ESPACE SUR CHAQUE NOTE",
	"syn": "SYNCOPE : ESPACE EN RYTHME",
	"acc": "ACCENTS : ESPACE SUR LES DOREES",
	"gam": "GAMME : SUIS L'ESCALIER",
	"reb": "REBONDS : ELLE RICOCHE, REAGIS !",
	"squ": "SQUASH : ELLE REVIENT !",
}
const KIND_KEYS: Array[String] = ["mel", "gli", "bat", "syn", "acc", "gam", "reb", "squ"]

const ARENA_CENTER_Y: float = 146.0
const MIN_NOTE_Y: float = 64.0
const MAX_NOTE_Y: float = 226.0
const ROW_STEP_Y: float = 14.7 # vertical spacing between the 12 chromatic piano-roll rows (px)
const TOP_ROW_INDEX: float = 11.0
const FOLD_WALL_TOP_Y: float = 50.0
const FOLD_SPAN_Y: float = 192.0 # arena bounce height between top/bottom walls (px)
const GLIDE_TICK_COUNT: int = 8


static func row_y(r: int) -> float:
	return MIN_NOTE_Y + ROW_STEP_Y * (TOP_ROW_INDEX - float(r))


static func y_row(y: float) -> int:
	return clampi(roundi(TOP_ROW_INDEX - (y - MIN_NOTE_Y) / ROW_STEP_Y), 0, 11)


# Walls reflect vertical motion cleanly via triangle-wave folding across the arena bounds.
static func fold_y(y: float, vy: float, t: float) -> float:
	var u: float = fposmod(y + vy * t - FOLD_WALL_TOP_Y, FOLD_SPAN_Y * 2.0)
	return FOLD_WALL_TOP_Y + (FOLD_SPAN_Y * 2.0 - u if u > FOLD_SPAN_Y else u)


static func glide_y(n: Dictionary, t: float) -> float:
	var t0: float = float(n["T"])
	var D: float = maxf(0.001, float(n["T1"]) - t0)
	var u: float = clampf((t - t0) / D, 0.0, 1.0)
	var A: float = float(n["gli_A"])
	var m: float = float(n["gli_m"])
	var up: float = float(n["gli_up"])
	var val: float
	if bool(n["gli_turn"]):
		val = 0.45 * sin(u * PI * float(n["gli_cycles"]))
	else:
		val = (1.0 - cos(u * PI)) / 1.2
	return clampf(A + m * up * val, MIN_NOTE_Y, MAX_NOTE_Y)


static func tol(s: OverdriveFight, heat_lvl: int) -> float:
	return s.half(0) - 1.0 - minf(10.0, float(s.get_rank()) * 1.3 + float(heat_lvl) * 1.1)


static func pace(s: OverdriveFight, heat_lvl: int) -> float:
	return 250.0 + 32.0 * float(mini(6, s.get_rank())) + (25.0 if s.rage else 0.0) + 24.0 * float(heat_lvl)


static func open_daw(s: OverdriveFight, tubes: Dictionary, key: String, at_beat: float) -> Dictionary:
	var K: Dictionary = tubes[key]
	var loop_spec: Array = MusicBank.LOOPS.get(key, [0.0, float(K["L"]) * 0.36])
	var G_val: float = float(loop_spec[0])
	var Z_val: float = float(loop_spec[1])
	var B_val: float = (Z_val - G_val) / float(K["L"])
	var others: Array[String] = []
	for k in MusicBank.SUNO_TUBES:
		if k != key:
			others.append(k)
	var next_k: String = others[s.rng.next_int(others.size())]
	return {
		"key": key, "K": K, "G": G_val, "B": B_val, "from": at_beat * B_val, "to": at_beat,
		"t": 0.0, "L": [], "bg": [], "pops": [], "shots": [],
		"good": 0, "bad": 0, "clean": 0, "heat": 1, "n": 0, "kind": "", "seen": {},
		"last": 0.0, "has_last": false, "fresh": false, "mad": false,
		"left": float(15 - mini(5, s.get_rank()) + s.rng.next_int(4)),
		"next": next_k, "ready": MusicBank.LOOPS.has(next_k),
		"bump": [], "end": {}, "v": 400.0, "y0": s.them, "told": 9.0,
	}


static func swap_song(s: OverdriveFight, old_daw: Dictionary, tubes: Dictionary) -> Dictionary:
	var nk: String = str(old_daw["next"])
	var nl: int = int(tubes[nk]["L"])
	var phrase_beat: float = float(16 * s.rng.next_int(maxi(1, nl / 16)))
	var d: Dictionary = open_daw(s, tubes, nk, phrase_beat)
	for k in ["shots", "good", "bad", "clean", "heat", "pops", "kind", "seen", "n"]:
		d[k] = old_daw[k]
	d["fresh"] = true
	# Clear per-ball clock anchors so multi-ball volleys don't warp when the song clock resets.
	for b in s.balls:
		b.meta.erase("suno_song")
	s.song_name = nk
	s.emit_song_jump(nk, float(d["G"]) + float(d["from"]))
	s.emit_sfx("zap")
	s.emit_word("NOUVEAU TUBE !", "#ff8a3d", 4.0, 132.0)
	return d


static func write_bg(d: Dictionary, c: float) -> void:
	var G_val: float = float(d["G"])
	var B_val: float = float(d["B"])
	var want: float = (c - G_val) / B_val + 3.0 / B_val
	var to_v: float = float(d["to"])
	if want < to_v + 1.0:
		return
	var K: Dictionary = d["K"]
	var L_beats: float = float(K["L"])
	var D_arr: Array = K["D"]
	var N_arr: Array = K["N"]
	var bg: Array = d["bg"]
	var q: int = int(floor(to_v / L_beats))
	while float(q) * L_beats < want:
		for item in N_arr:
			var at_16: float = float(item[0])
			var r_semi: int = int(item[1])
			var u: float = float(q) * L_beats + at_16 * 0.25
			if u < to_v or u >= want:
				continue
			var w: float = at_16 / 64.0
			var e: int = mini(D_arr.size() - 2, maxi(0, int(floor(w))))
			var drift: float = float(D_arr[e]) + (float(D_arr[e + 1]) - float(D_arr[e])) * (w - float(e))
			var row_v: int = (r_semi + 7) % 12 if (int(floor(u * 0.25)) % 2 != 0) else r_semi
			bg.append({"u": u, "T": G_val + u * B_val + drift / 1000.0, "row": row_v})
		q += 1
	d["to"] = want
	bg.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["T"]) < float(b["T"]))


static func next_kind(s: OverdriveFight, d: Dictionary, mix: Array[String]) -> String:
	if mix.is_empty():
		mix.assign(KIND_KEYS)
		for i in range(mix.size() - 1, 0, -1):
			var j: int = s.rng.next_int(i + 1)
			var tmp: String = mix[i]
			mix[i] = mix[j]
			mix[j] = tmp
		if mix[0] == str(d["kind"]):
			var first_k: String = mix.pop_front()
			mix.append(first_k)
	return mix.pop_front()


static func hop_bounce(s: OverdriveFight, d: Dictionary, b: PongBall, heat_lvl: int) -> void:
	var p: Dictionary = b.meta["suno_song"]
	var q: Dictionary = p["at"]
	var way: Array = p["way"]
	q["hit"] = 1.0
	var qy: float = float(q["y"])
	var qx: float = float(q["x"])
	s.emit_sfx("note", y_row(qy))
	s.emit_bang(qx, qy, ArcadeGfx.RAINBOW[y_row(qy) % 3], 1)
	if not way.is_empty():
		var nxt: Dictionary = way.pop_front()
		var gap: float = float(p["gap"])
		var pT: float = float(p["T"])
		b.meta["suno_song"] = {
			"T": pT + gap, "c0": pT, "x": qx, "y": qy,
			"v": (qx - float(nxt["x"])) / gap, "vy": (float(nxt["y"]) - qy) / gap,
			"at": nxt, "way": way, "gap": gap,
		}
		return
	var t_fin: float = maxf(0.53 - 0.016 * float(mini(6, s.get_rank())), (qx - 24.0) / 640.0)
	var far: float = pace(s, heat_lvl) * 1.35 * (t_fin - 0.2) + 18.0
	var dir_y: float = 1.0 if s.rng.next_int(2) != 0 else -1.0
	var Y: float = clampf(s.me + dir_y * far * (0.4 + 0.6 * s.rng.next()), MIN_NOTE_Y, MAX_NOTE_Y)
	var pT2: float = float(p["T"])
	b.meta["suno_song"] = {
		"T": pT2 + t_fin, "c0": pT2, "x": qx, "y": qy,
		"v": (qx - 24.0) / t_fin, "vy": (Y - qy) / t_fin,
	}
	d["good"] = 1
	s.emit_sfx("whoosh")


static func spawn_twin(s: OverdriveFight, d: Dictionary, b: PongBall, c: float, t: float, Y: float, fire: int, heat_lvl: int) -> Array:
	var B_val: float = float(d["B"])
	var u: float = t + maxf(1.0, ceilf(0.4 / B_val * 2.0) * 0.5) * B_val
	var dir_z: float = -1.0 if Y > ARENA_CENTER_Y else 1.0
	var Z: float = clampf(Y + dir_z * pace(s, heat_lvl) * 1.5 * (u - t - 0.12) * (0.7 + s.rng.next() * 0.3), MIN_NOTE_Y, MAX_NOTE_Y)
	var e: PongBall = s.make_ball(b.x, b.y, b.vx, 0.0)
	e.fire = fire
	e.meta["suno_side"] = -1
	e.meta["suno_twin"] = true
	e.meta["suno_song"] = {
		"T": c + u, "c0": c, "x": b.x, "y": b.y,
		"vy": (Z - b.y) / u, "v": (b.x - 24.0) / u,
	}
	s.balls.append(e)
	return [u, Z]


static func aim_shot(s: OverdriveFight, d: Dictionary, b: PongBall, c: float, mix: Array[String], force: String) -> void:
	var heat_lvl: int = int(d.get("heat", 0))
	if bool(d["mad"]):
		var t_mad: float = 0.62 - 0.028 * float(mini(6, s.get_rank()))
		var far: float = pace(s, heat_lvl) * 2.3 * (t_mad - 0.2) + 14.0
		var dir_m: float = -1.0 if s.me > ARENA_CENTER_Y else 1.0
		var Y_m: float = clampf(s.me + dir_m * far * (0.65 + s.rng.next() * 0.35), MIN_NOTE_Y, MAX_NOTE_Y)
		d["mad"] = false
		d["L"] = []
		d["bump"] = []
		d["end"] = {}
		d["good"] = 0
		d["bad"] = 0
		b.fire = 1
		b.meta["suno_song"] = {
			"T": c + t_mad, "c0": c, "x": b.x, "y": b.y,
			"vy": (Y_m - b.y) / t_mad, "v": (b.x - 24.0) / t_mad,
		}
		var two: bool = s.get_rank() > 2 and s.balls.size() < 2
		s.emit_word("SUNO SMASH X2 !" if two else "SUNO SMASH !", "#ff8a3d", 4.0, 78.0)
		s.emit_sfx("smash")
		if two:
			spawn_twin(s, d, b, c, t_mad, Y_m, 1, heat_lvl)
		return
	var V: float = pace(s, heat_lvl)
	var hard: int = mini(9, mini(6, s.get_rank()) + heat_lvl)
	var G_val: float = float(d["G"])
	var B_val: float = float(d["B"])
	var beat_fn := func(tv: float) -> float: return G_val + roundf((tv - G_val) / B_val * 2.0) * 0.5 * B_val
	var k: String = force if not force.is_empty() else next_kind(s, d, mix)
	d["n"] = int(d["n"]) + 1
	d["kind"] = k
	d["good"] = 0
	d["bad"] = 0
	var kept_L: Array = []
	for n in d["L"]:
		if n["got"] == null and float(n["T"]) > c and not n.has("ticks"):
			kept_L.append(n)
	d["L"] = kept_L
	var seen: Dictionary = d["seen"]
	seen[k] = int(seen.get(k, 0)) + 1
	d["told"] = 0.0
	d["bump"] = []
	d["end"] = {}
	if k == "reb":
		var hits: int = 2 + int(floor(float(hard + 1) / 2.5)) + (1 if s.rage else 0)
		var L_pts: Array = []
		for _i in range(400):
			if L_pts.size() >= hits + 3:
				break
			var px: float = 118.0 + float(s.rng.next_int(190))
			var py: float = 74.0 + float(s.rng.next_int(144))
			var ok_far: bool = true
			for q in L_pts:
				if Vector2(float(q["x"]) - px, float(q["y"]) - py).length() <= 46.0:
					ok_far = false
					break
			if ok_far:
				L_pts.append({"x": px, "y": py, "t": 0.0, "hit": 0.0})
		d["bump"] = L_pts
		var way: Array = L_pts.slice(0, mini(hits, L_pts.size()))
		d["end"] = way[way.size() - 1]
		var half_b: float = B_val * 0.5
		var gap: float = maxf(1.0, ceilf(0.17 / half_b)) * half_b
		var t0: float = beat_fn.call(c + 0.42)
		if t0 < c + 0.34:
			t0 += half_b
		var q0: Dictionary = way.pop_front()
		var t_seg: float = maxf(0.05, t0 - c)
		b.fire = 0
		b.meta["suno_song"] = {
			"T": t0, "c0": c, "x": b.x, "y": b.y,
			"vy": (float(q0["y"]) - b.y) / t_seg, "v": (b.x - float(q0["x"])) / t_seg,
			"at": q0, "way": way, "gap": gap,
		}
		return
	var lo_span: float = 1.2 - 0.035 * float(hard) - (0.05 if s.rage else 0.0) + (0.3 if k == "squ" else 0.0)
	var T: float = beat_fn.call(c + clampf((b.x - 24.0) / maxf(1.0, absf(b.vx)), lo_span, 1.6))
	if T - c < 1.02:
		T += B_val * 0.5
	var first_t: float = c + 0.54 - 0.014 * float(hard)
	var near_fn := func(yv: float, tv: float, from_y: float, at_t: float) -> float:
		var reach: float = V * maxf(0.0, tv - at_t)
		return clampf(yv, maxf(MIN_NOTE_Y, from_y - reach), minf(MAX_NOTE_Y, from_y + reach))
	var cur_y: float = clampf(s.me, MIN_NOTE_Y, MAX_NOTE_Y)
	var cur_at: float = c + 0.25
	var L_notes: Array = d["L"]
	if k == "mel" or k == "acc":
		var most: int = 3 + (1 if s.rage else 0) + int(floor(float(hard + 1) / 2.5))
		var gap: float = 0.22 if hard < 2 else (0.18 if k == "acc" else 0.13)
		var picked: Array = []
		for n in d["bg"]:
			var nT: float = float(n["T"])
			var prev_T: float = float(picked[picked.size() - 1]["T"]) if not picked.is_empty() else 0.0
			if nT > first_t and nT < T - 0.24 and nT - prev_T > gap:
				picked.append(n)
		if picked.size() > most:
			picked = picked.slice(picked.size() - most)
		if picked.is_empty():
			picked = [{"T": beat_fn.call(first_t + 0.1), "row": s.rng.next_int(12)}]
		for i in range(picked.size()):
			var n: Dictionary = picked[i]
			var nT: float = float(n["T"])
			var Y: float = near_fn.call(row_y(int(n["row"])), nT, cur_y, cur_at)
			L_notes.append({
				"T": nT, "y": Y, "row": int(n["row"]), "got": null,
				"drum": k == "acc" and ((picked.size() - 1 - i) % 2 == 0), "pv": 1,
			})
			cur_y = Y
			cur_at = nT
	elif k == "bat":
		var gap: float = maxf(1.0, ceilf((0.16 if hard > 2 else 0.24) / B_val * 2.0) * 0.5) * B_val
		var Y: float = near_fn.call(row_y(1 + s.rng.next_int(10)), first_t, cur_y, cur_at)
		var t_cur: float = T - gap
		var added: int = 0
		while t_cur > first_t and added < 5:
			L_notes.append({"T": t_cur, "y": Y, "got": null, "drum": true, "pv": 1})
			t_cur -= gap
			added += 1
		if added == 0:
			L_notes.append({"T": maxf(first_t, T - gap), "y": Y, "got": null, "drum": true, "pv": 1})
		cur_y = Y
		cur_at = T - 0.05
	elif k == "syn":
		var gap: float = 0.24 if hard < 2 else 0.16
		var Y: float = near_fn.call(row_y(1 + s.rng.next_int(10)), first_t, cur_y, cur_at)
		var picked: Array = []
		for n in d["bg"]:
			var nT: float = float(n["T"])
			var prev_T: float = float(picked[picked.size() - 1]["T"]) if not picked.is_empty() else 0.0
			if nT > first_t and nT < T - 0.24 and nT - prev_T > gap:
				picked.append(n)
		var cap_n: int = 4 + int(hard / 3)
		if picked.size() > cap_n:
			picked = picked.slice(picked.size() - cap_n)
		if picked.is_empty():
			picked = [{"T": beat_fn.call(first_t + 0.1), "row": s.rng.next_int(12)}]
		for n in picked:
			L_notes.append({"T": float(n["T"]), "y": Y, "row": int(n["row"]), "got": null, "drum": true, "pv": 1})
		cur_y = Y
		cur_at = T - 0.05
	elif k == "gam":
		var gap: float = B_val / (3.0 if B_val * 0.25 < 0.1 else 4.0)
		var n_cnt: int = maxi(4, mini(5 + int(hard / 2), int(floor((T - first_t) / gap))))
		var t0: float = T - float(n_cnt) * gap
		var low: bool = cur_y > ARENA_CENTER_Y
		var turn_i: int = n_cnt - 2 if hard > 3 else n_cnt
		var stair: float = minf(17.0, minf(V * gap * 0.6, 150.0 / float(n_cnt))) * (-1.0 if low else 1.0)
		cur_y = near_fn.call(200.0 + float(s.rng.next_int(26)) if low else MIN_NOTE_Y + float(s.rng.next_int(26)), t0, cur_y, cur_at)
		for i in range(n_cnt):
			L_notes.append({"T": t0 + float(i) * gap, "y": cur_y, "got": null, "drum": false, "pv": 0 if (i % 2 != 0) else 1})
			cur_y = clampf(cur_y + (stair if i < turn_i else -stair), MIN_NOTE_Y, MAX_NOTE_Y)
		cur_at = T - 0.05
	elif k == "squ":
		var gap: float = 0.36 - 0.012 * float(hard)
		var n_cnt: int = maxi(2, mini(4 if hard > 2 else 3, int(floor((T - 0.26 - first_t) / gap)) + 1))
		var prev_w: Variant = null
		for i in range(n_cnt):
			var t_n: float = T - 0.26 - float(n_cnt - 1 - i) * gap
			var Y: float = near_fn.call(MIN_NOTE_Y + float(s.rng.next_int(162)), t_n, cur_y, cur_at)
			var entry: Dictionary = {"T": t_n, "y": Y, "got": null, "drum": false, "pv": 1}
			if prev_w != null:
				entry["wall"] = prev_w
			L_notes.append(entry)
			prev_w = {"T": t_n, "y": Y}
			cur_y = Y
			cur_at = t_n
	else: # gli
		var T1: float = T - 0.16
		var A: float = near_fn.call(row_y(1 + s.rng.next_int(10)), first_t, cur_y, cur_at)
		var m_s: float = -1.0 if A > ARENA_CENTER_Y else 1.0
		var D_span: float = maxf(0.05, T1 - first_t)
		var up: float = minf(V, 270.0) * 0.62 * D_span / 1.6
		var turn_b: bool = s.rng.next() < 0.3 + 0.1 * float(hard)
		var cycles: float = 2.0 if hard > 3 else 1.5
		var ticks_arr: Array = []
		for i in range(GLIDE_TICK_COUNT):
			ticks_arr.append({"T": first_t + D_span * (float(i) + 0.5) / float(GLIDE_TICK_COUNT), "got": null})
		var rib: Dictionary = {
			"T": first_t, "T1": T1, "y": A, "got": null, "drum": false, "pv": 2,
			"ticks": ticks_arr, "gli_A": A, "gli_m": m_s, "gli_up": up, "gli_turn": turn_b, "gli_cycles": cycles,
		}
		L_notes.append(rib)
		cur_y = glide_y(rib, T1)
		cur_at = T1
	L_notes.sort_custom(func(a: Dictionary, b2: Dictionary) -> bool: return float(a["T"]) < float(b2["T"]))
	d["v"] = 346.0 / maxf(0.45, float(L_notes[0]["T"]) - c)
	d["y0"] = s.them
	var Y_ball: float = near_fn.call(row_y(s.rng.next_int(12)), T, cur_y, cur_at) if k == "mel" else cur_y
	var t_ball: float = maxf(0.05, T - c)
	var wall_vys: Array[float] = []
	for z_val in [100.0 - Y_ball, 484.0 - Y_ball]:
		var wvy: float = (z_val - b.y) / t_ball
		if absf(wvy) < 230.0:
			wall_vys.append(wvy)
	var final_vy: float = wall_vys[0] if (not wall_vys.is_empty() and s.rng.next() < 0.05 * float(hard)) else (Y_ball - b.y) / t_ball
	b.meta["suno_song"] = {
		"T": T, "c0": c, "x": b.x, "y": b.y,
		"vy": final_vy, "v": (b.x - 24.0) / t_ball,
	}
	b.fire = 0
	if heat_lvl > 1 and s.balls.size() < 2 and s.rng.next() < 0.1 + 0.14 * float(heat_lvl):
		var q_twin: Array = spawn_twin(s, d, b, c, t_ball, Y_ball, 0, heat_lvl)
		var three: bool = heat_lvl > 3 and s.rng.next_int(2) != 0
		if three:
			spawn_twin(s, d, b, c, float(q_twin[0]), float(q_twin[1]), 0, heat_lvl)
		s.emit_word("TRIPLE !" if three else "DOUBLE !", "#ff8a3d", 3.0, 78.0)
