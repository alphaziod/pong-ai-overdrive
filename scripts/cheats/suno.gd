class_name SunoCheat
extends BossCheat

# Direct port of MORE.suno (JE GENERE, TU RENVOIES) from reference-2/maquette-arcade/modeles.js:431-533.
# 150 PV rhythm boss: 8 shot kinds (mel, gli, bat, syn, acc, gam, reb, squ), heat versions 0..4,
# double/triple balls, 2 PV max per shot, 6 clean shots stun, mid-fight song swap across 10 TUBES.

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

static var _tubes: Dictionary = {}

var daw: Dictionary = {}
var mix: Array[String] = []
var force: String = "" # optional forced shot kind for tests
var allow_swap: bool = true

static func _ensure_tubes() -> void:
	if not _tubes.is_empty():
		return
	for path in ["res://assets/data/suno_tubes.json", "res://assets/data/suno_songs.json"]: # the public game only has the second one
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_tubes.merge(parsed)

static func get_tubes() -> Dictionary:
	_ensure_tubes()
	return _tubes

func id() -> String:
	return "suno"

func display_name() -> String:
	return "JE GENERE, TU RENVOIES"

func intro_line() -> String:
	return "DONNE-MOI UN PROMPT. J'EN FAIS UN TUBE."

func boss_title() -> String:
	return "COMPOSITEUR SANS OREILLES"

func hack_line() -> String:
	return "+ PISTE12.GENERE()"

func has_daw() -> bool:
	return not daw.is_empty()

static func row_y(r: int) -> float:
	return 64.0 + 14.7 * (11.0 - float(r))

static func y_row(y: float) -> int:
	return clampi(roundi(11.0 - (y - 64.0) / 14.7), 0, 11)

# The walls send the ball back.
static func fold_y(y: float, vy: float, t: float) -> float:
	var u: float = fposmod(y + vy * t - 50.0, 384.0)
	return 50.0 + (384.0 - u if u > 192.0 else u)

func heat() -> int:
	return int(daw.get("heat", 0))

func tol(s: OverdriveFight) -> float:
	return s.half(0) - 1.0 - minf(10.0, float(s.get_rank()) * 1.3 + float(heat()) * 1.1)

func pace(s: OverdriveFight) -> float:
	return 250.0 + 32.0 * float(mini(6, s.get_rank())) + (25.0 if s.rage else 0.0) + 24.0 * float(heat())

func clock_time(s: OverdriveFight) -> float:
	return s.song_clock(daw, str(daw.get("key", "")), float(daw.get("G", 0.0)) + float(daw.get("from", 0.0)))

static func _glide_y(n: Dictionary, t: float) -> float:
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
	return clampf(A + m * up * val, 64.0, 226.0)

func _open(s: OverdriveFight, key: String, at_beat: float) -> Dictionary:
	_ensure_tubes()
	var K: Dictionary = _tubes[key]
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

func _swap(s: OverdriveFight) -> void:
	var o: Dictionary = daw
	var nk: String = str(o["next"])
	var nl: int = int(_tubes[nk]["L"])
	var phrase_beat: float = float(16 * s.rng.next_int(maxi(1, nl / 16)))
	var d: Dictionary = _open(s, nk, phrase_beat)
	for k in ["shots", "good", "bad", "clean", "heat", "pops", "kind", "seen", "n"]:
		d[k] = o[k]
	d["fresh"] = true
	daw = d
	for b in s.balls: # they followed the clock of the old song: with several balls, the others jumped across the field
		b.meta.erase("suno_song")
	s.song_name = nk
	s.emit_song_jump(nk, float(d["G"]) + float(d["from"]))
	s.emit_sfx("zap")
	s.emit_word("NOUVEAU TUBE !", "#ff8a3d", 4.0, 132.0)

func _write_bg(d: Dictionary, c: float) -> void:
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

func _next_kind(s: OverdriveFight, d: Dictionary) -> String:
	if mix.is_empty():
		mix = KIND_KEYS.duplicate()
		for i in range(mix.size() - 1, 0, -1):
			var j: int = s.rng.next_int(i + 1)
			var tmp: String = mix[i]
			mix[i] = mix[j]
			mix[j] = tmp
		if mix[0] == str(d["kind"]):
			var first_k: String = mix.pop_front()
			mix.append(first_k)
	return mix.pop_front()

func _hop(s: OverdriveFight, d: Dictionary, b: PongBall) -> void:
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
	var far: float = pace(s) * 1.35 * (t_fin - 0.2) + 18.0
	var dir_y: float = 1.0 if s.rng.next_int(2) != 0 else -1.0
	var Y: float = clampf(s.me + dir_y * far * (0.4 + 0.6 * s.rng.next()), 64.0, 226.0)
	var pT2: float = float(p["T"])
	b.meta["suno_song"] = {
		"T": pT2 + t_fin, "c0": pT2, "x": qx, "y": qy,
		"v": (qx - 24.0) / t_fin, "vy": (Y - qy) / t_fin,
	}
	d["good"] = 1
	s.emit_sfx("whoosh")

func _twin(s: OverdriveFight, d: Dictionary, b: PongBall, c: float, t: float, Y: float, fire: int) -> Array:
	var B_val: float = float(d["B"])
	var u: float = t + maxf(1.0, ceilf(0.4 / B_val * 2.0) * 0.5) * B_val
	var dir_z: float = -1.0 if Y > 146.0 else 1.0
	var Z: float = clampf(Y + dir_z * pace(s) * 1.5 * (u - t - 0.12) * (0.7 + s.rng.next() * 0.3), 64.0, 226.0)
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

func _aim(s: OverdriveFight, d: Dictionary, b: PongBall, c: float) -> void:
	if bool(d["mad"]):
		var t_mad: float = 0.62 - 0.028 * float(mini(6, s.get_rank()))
		var far: float = pace(s) * 2.3 * (t_mad - 0.2) + 14.0
		var dir_m: float = -1.0 if s.me > 146.0 else 1.0
		var Y_m: float = clampf(s.me + dir_m * far * (0.65 + s.rng.next() * 0.35), 64.0, 226.0)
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
			_twin(s, d, b, c, t_mad, Y_m, 1)
		return
	var V: float = pace(s)
	var hard: int = mini(9, mini(6, s.get_rank()) + heat())
	var G_val: float = float(d["G"])
	var B_val: float = float(d["B"])
	var beat_fn := func(tv: float) -> float: return G_val + roundf((tv - G_val) / B_val * 2.0) * 0.5 * B_val
	var k: String = force if not force.is_empty() else _next_kind(s, d)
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
		return clampf(yv, maxf(64.0, from_y - reach), minf(226.0, from_y + reach))
	var cur_y: float = clampf(s.me, 64.0, 226.0)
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
		var low: bool = cur_y > 146.0
		var turn_i: int = n_cnt - 2 if hard > 3 else n_cnt
		var stair: float = minf(17.0, minf(V * gap * 0.6, 150.0 / float(n_cnt))) * (-1.0 if low else 1.0)
		cur_y = near_fn.call(200.0 + float(s.rng.next_int(26)) if low else 64.0 + float(s.rng.next_int(26)), t0, cur_y, cur_at)
		for i in range(n_cnt):
			L_notes.append({"T": t0 + float(i) * gap, "y": cur_y, "got": null, "drum": false, "pv": 0 if (i % 2 != 0) else 1})
			cur_y = clampf(cur_y + (stair if i < turn_i else -stair), 64.0, 226.0)
		cur_at = T - 0.05
	elif k == "squ":
		var gap: float = 0.36 - 0.012 * float(hard)
		var n_cnt: int = maxi(2, mini(4 if hard > 2 else 3, int(floor((T - 0.26 - first_t) / gap)) + 1))
		var prev_w: Variant = null
		for i in range(n_cnt):
			var t_n: float = T - 0.26 - float(n_cnt - 1 - i) * gap
			var Y: float = near_fn.call(64.0 + float(s.rng.next_int(162)), t_n, cur_y, cur_at)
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
		var m_s: float = -1.0 if A > 146.0 else 1.0
		var D_span: float = maxf(0.05, T1 - first_t)
		var up: float = minf(V, 270.0) * 0.62 * D_span / 1.6
		var turn_b: bool = s.rng.next() < 0.3 + 0.1 * float(hard)
		var cycles: float = 2.0 if hard > 3 else 1.5
		var ticks_arr: Array = []
		for i in range(8):
			ticks_arr.append({"T": first_t + D_span * (float(i) + 0.5) / 8.0, "got": null})
		var rib: Dictionary = {
			"T": first_t, "T1": T1, "y": A, "got": null, "drum": false, "pv": 2,
			"ticks": ticks_arr, "gli_A": A, "gli_m": m_s, "gli_up": up, "gli_turn": turn_b, "gli_cycles": cycles,
		}
		L_notes.append(rib)
		cur_y = _glide_y(rib, T1)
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
	if heat() > 1 and s.balls.size() < 2 and s.rng.next() < 0.1 + 0.14 * float(heat()):
		var q_twin: Array = _twin(s, d, b, c, t_ball, Y_ball, 0)
		var three: bool = heat() > 3 and s.rng.next_int(2) != 0
		if three:
			_twin(s, d, b, c, float(q_twin[0]), float(q_twin[1]), 0)
		s.emit_word("TRIPLE !" if three else "DOUBLE !", "#ff8a3d", 3.0, 78.0)

func _back(s: OverdriveFight, d: Dictionary, b: PongBall) -> void:
	for n in d["L"]:
		if n["got"] == null:
			_judge(s, d, n, false)
	var total: int = int(d["good"]) + int(d["bad"])
	if total <= 0:
		return
	if int(d["bad"]) > 0:
		d["clean"] = 0
		# Intentional (Saya): a miss never makes him easier, nobody wins by losing on purpose.
		d["mad"] = true
		b.vx = clampf(s.pace() * 0.75, 200.0, 360.0)
		b.fire = 0
		b.miss = 0.0
		b.has_miss = true
		s.emit_word("FRAPPE NULLE !", "#ff3b4f", 3.0, 96.0)
	else:
		d["clean"] = int(d["clean"]) + 1
		if int(d["heat"]) < 4:
			d["heat"] = int(d["heat"]) + 1
			s.emit_word("VERSION %d GENEREE" % (int(d["heat"]) + 1), "#ff8a3d", 3.0, 132.0)
			s.emit_sfx("zap")
		b.vx = minf(780.0, maxf(b.vx, s.pace()) * 1.2)
		b.fire = 1
		s.emit_sfx("whoosh")
		if int(d["clean"]) % 6 == 0:
			s.lag = 0.95
			b.miss = 0.0
			b.has_miss = true
			s.emit_word("IL EST SONNE !", ArcadeGfx.P["sun"], 4.0, 96.0)
			s.emit_sfx("crush")
		else:
			b.miss = 8.0
			b.has_miss = true
			s.emit_word("FRAPPE PARFAITE !", ArcadeGfx.P["ok"], 3.0, 96.0)
			s.feat("m-suno")
	d["good"] = 0
	d["bad"] = 0

func _judge(s: OverdriveFight, d: Dictionary, n: Dictionary, ok: bool) -> void:
	n["got"] = ok
	var ny: float = _glide_y(n, float(n["T1"])) if n.has("ticks") else float(n["y"])
	if ok:
		d["good"] = int(d["good"]) + 1
		s.hit[0] = 0.1
		var note_row: int = int(n["row"]) if n.has("row") else y_row(ny)
		s.emit_sfx("note", note_row)
		d["pops"].append({"y": ny, "t": 0.0, "ok": true})
		if bool(n.get("drum", false)):
			s.emit_sfx("hit", 4)
			s.emit_bang(24.0, ny, ArcadeGfx.P["sun"], 2)
		if int(n.get("pv", 1)) != 0 and (n.has("T1") or int(d["good"]) < 3):
			d["shots"].append({"x": 26.0, "y": ny, "pv": 2 if n.has("T1") else 1})
	else:
		d["bad"] = int(d["bad"]) + 1
		s.emit_sfx("couac")
		d["pops"].append({"y": ny, "t": 0.0, "ok": false})
		if int(d["bad"]) == 1 and s.score[0] > 0:
			var pv: int = mini(s.score[0], 1)
			s.score[0] -= pv
			s.emit_word("+%d PV" % pv, "#ff3b4f", 2.0, 66.0)

func start(s: OverdriveFight) -> void:
	_ensure_tubes()
	s.active_cheats["suno"] = 7.0

func step(s: OverdriveFight, _dt: float) -> void:
	if not daw.is_empty():
		return
	_ensure_tubes()
	var key: String = s.song_name if (_tubes.has(s.song_name) and MusicBank.LOOPS.has(s.song_name)) else MusicBank.SUNO_TUBES[s.rng.next_int(MusicBank.SUNO_TUBES.size())]
	daw = _open(s, key, 0.0)
	s.emit_sfx("zap")

func always(s: OverdriveFight, dt: float) -> void:
	if daw.is_empty():
		return
	var d: Dictionary = daw
	d["t"] = float(d["t"]) + dt
	d["told"] = float(d.get("told", 9.0)) + dt
	var c: float = clock_time(s)
	var has_last: bool = bool(d["has_last"])
	var last_c: float = float(d["last"])
	var cut: bool = has_last and not bool(d["fresh"]) and (c < last_c - 0.3 or c > last_c + 0.3)
	s.active_cheats["suno"] = maxf(float(s.active_cheats.get("suno", 0.0)), 0.3)
	s.gift = {}
	s.wait = 2.0
	if not has_last or bool(d["fresh"]) or c < last_c - 0.3 or c > last_c + 5.0:
		d["bg"] = []
		d["to"] = maxf(0.0, (c - float(d["G"])) / float(d["B"]))
	if cut:
		d["L"] = []
		d["bump"] = []
		d["end"] = {}
		d["good"] = 0
		d["bad"] = 0
		for b in s.balls:
			b.meta.erase("suno_song")
	d["fresh"] = false
	d["last"] = c
	d["has_last"] = true
	_write_bg(d, c)
	for q in d["bump"]:
		q["t"] = float(q["t"]) + dt
		if float(q["hit"]) > 0.0:
			q["hit"] = maxf(0.01, float(q["hit"]) - dt * 3.0)
	var kept_pops: Array = []
	for p in d["pops"]:
		p["t"] = float(p["t"]) + dt
		if float(p["t"]) < 0.4:
			kept_pops.append(p)
	d["pops"] = kept_pops
	var bg: Array = d["bg"]
	while not bg.is_empty() and float(bg[0]["T"]) < c - 2.6:
		bg.pop_front()
	var at_tol: float = tol(s)
	for n in d["L"]:
		if n["got"] != null:
			continue
		if n.has("ticks"):
			var hit_cnt: int = 0
			for h in n["ticks"]:
				if h["got"] == null and c >= float(h["T"]):
					var ok_h: bool = absf(s.me - _glide_y(n, float(h["T"]))) <= s.half(0) + 3.0
					h["got"] = ok_h
					if ok_h:
						s.hit[0] = 0.05
						s.emit_sfx("note", y_row(_glide_y(n, float(h["T"]))))
				if h["got"] == true:
					hit_cnt += 1
			if c >= float(n["T1"]):
				_judge(s, d, n, hit_cnt >= 6)
			continue
		var nT: float = float(n["T"])
		var on_pad: bool = absf(s.me - float(n["y"])) <= at_tol
		if bool(n.get("drum", false)):
			if absf(nT - c) < 0.25:
				s.cool = minf(s.cool, 0.08)
			if c >= nT - 0.02 and s.strike > 0.0 and on_pad:
				s.strike = 0.0
				s.cool = 0.0
				_judge(s, d, n, true)
			elif c > nT + 0.1:
				_judge(s, d, n, false)
		elif c >= nT - 0.03 and on_pad:
			_judge(s, d, n, true)
		elif c > nT + 0.06:
			_judge(s, d, n, false)
	var kept_shots: Array = []
	for q in d["shots"]:
		q["x"] = float(q["x"]) + dt * 700.0
		if float(q["x"]) >= 372.0:
			var pv: int = int(q["pv"])
			s.score[0] = mini(s.limit(0) - 1, s.score[0] + pv)
			s.emit_word("-%d PV" % pv, ArcadeGfx.P["ok"], 2.0, 66.0)
			s.emit_bang(374.0, float(q["y"]), ArcadeGfx.P["sun"], 1)
			s.hit[1] = 0.12
			s.emit_sfx("point_lose")
		else:
			kept_shots.append(q)
	d["shots"] = kept_shots
	var kept_L: Array = []
	for n in d["L"]:
		var end_t: float = float(n["T1"]) if n.has("T1") else float(n["T"])
		if end_t > c - 0.3:
			kept_L.append(n)
	d["L"] = kept_L
	var dead_balls: Array[PongBall] = []
	for b in s.balls.duplicate():
		if b.vx > 0.0 and bool(b.meta.get("suno_twin", false)):
			b.meta["suno_twin"] = false
			var other_alive: bool = false
			for o in s.balls:
				if o != b and not dead_balls.has(o):
					other_alive = true
					break
			if other_alive:
				dead_balls.append(b)
				s.emit_bang(b.x, b.y, "#ff8a3d", 2)
				continue
		if b.vx > 0.0:
			b.meta.erase("suno_song")
			d["bump"] = []
			d["end"] = {}
			if int(b.meta.get("suno_side", 0)) == -1 and b.x < 60.0:
				_back(s, d, b)
				if allow_swap and float(d["left"]) <= 0.0 and bool(d["ready"]) and _tubes.has(s.song_name):
					b.meta["suno_side"] = 1
					_swap(s)
					return
			b.meta["suno_side"] = 1
			continue
		if int(b.meta.get("suno_side", 0)) != -1:
			b.meta["suno_side"] = -1
			if b.x > 335.0 and not b.fresh:
				_aim(s, d, b, c)
		var p_val: Variant = b.meta.get("suno_song", null)
		if not (p_val is Dictionary):
			continue
		var p: Dictionary = p_val
		if c < float(p["c0"]) - 0.05 or float(p["c0"]) < c - 12.0: # the song changed or started again: this ball flies on its own
			b.meta.erase("suno_song")
			continue
		var u: float = minf(c, float(p["T"])) - float(p["c0"])
		b.x = float(p["x"]) - float(p["v"]) * u
		b.y = fold_y(float(p["y"]), float(p["vy"]), u)
		b.vx = -200.0 if p.has("at") else -float(p["v"])
		var dy_probe: float = fold_y(float(p["y"]), float(p["vy"]), u + 0.004) - b.y
		var sign_y: float = 1.0 if dy_probe >= 0.0 else -1.0
		b.vy = sign_y * minf(330.0, absf(float(p["vy"])))
		if c >= float(p["T"]):
			if p.has("at"):
				_hop(s, d, b)
			else:
				b.meta.erase("suno_song")
	for db in dead_balls:
		s.balls.erase(db)
	d["left"] = float(d["left"]) - dt

func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	if daw.is_empty():
		return
	var d: Dictionary = daw
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var c: float = clock_time(s)
	var v: float = float(d.get("v", 400.0))
	var y0: float = float(d.get("y0", s.them))
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	var from_y := func(yv: float, xv: float) -> float:
		var k: float = clampf((372.0 - xv) / 110.0, 0.0, 1.0)
		return y0 + (yv - y0) * k * k * (3.0 - 2.0 * k)
	var has_wall: bool = false
	for n in d["L"]:
		var is_dead: bool = n["got"] == false
		if n.has("ticks"):
			if n["got"] == true:
				continue
			var t_start: float = maxf(c, float(n["T"]))
			var t_end: float = float(n["T1"])
			var pts := PackedVector2Array()
			var t_cur: float = t_start
			while t_cur <= t_end + 0.0001:
				var x: float = 24.0 + (t_cur - c) * v
				if x > 372.0:
					break
				pts.append(Vector2(x, from_y.call(_glide_y(n, t_cur), x)))
				t_cur += 0.02
			if pts.size() < 2:
				continue
			var col: String = "#5a6070" if is_dead else gfx.ramp(ArcadeGfx.RAINBOW, float(y_row(float(n["y"]))) / 12.0)
			gfx.light(func() -> void:
				g.global_alpha = 0.18
				g.stroke_round_polyline(pts, 22.0, col)
			)
			g.global_alpha = 0.25 if is_dead else 0.75
			g.stroke_round_polyline(pts, 11.0, col)
			g.global_alpha = 0.2 if is_dead else 0.85
			g.stroke_round_polyline(pts, 2.0, "#ffffff")
			continue
		if n.has("wall") and n["got"] == null:
			has_wall = true
		var nT: float = float(n["T"])
		var x: float = 24.0 + (nT - c) * v
		var y: float
		if n.has("wall"):
			var w: Dictionary = n["wall"]
			var wT: float = float(w["T"])
			if c < wT:
				continue
			var span: float = maxf(0.001, nT - wT)
			x = 24.0 + 146.0 * maxf(0.0, 1.0 - absf(1.0 - 2.0 * (c - wT) / span)) + minf(0.0, nT - c) * v
			y = float(w["y"]) + (float(n["y"]) - float(w["y"])) * clampf((c - wT) / span, 0.0, 1.0)
		else:
			y = from_y.call(float(n["y"]), x)
		if x > 372.0 or n["got"] == true:
			continue
		var is_drum: bool = bool(n.get("drum", false))
		var fcol: String = "#5a6070" if is_dead else (ArcadeGfx.P["sun"] if is_drum else gfx.ramp(ArcadeGfx.RAINBOW, float(y_row(float(n["y"]))) / 12.0))
		var rad: float = 7.0 if is_drum else 6.0
		if not is_dead:
			gfx.light(func() -> void:
				g.global_alpha = 0.2
				gfx.oval(x, y, rad + 5.0, rad + 5.0, 0.0, fcol)
				for q_i in range(1, 5):
					g.global_alpha = 0.16 - float(q_i) * 0.03
					gfx.oval(x + float(q_i * 6), y, rad - float(q_i) * 0.7, rad - float(q_i) * 0.7, 0.0, fcol)
			)
		g.global_alpha = 0.3 if is_dead else 1.0
		gfx.oval(x, y, rad, rad, 0.0, fcol)
		g.global_alpha = 0.2 if is_dead else 0.9
		gfx.oval(x - 1.0, y - 1.0, rad * 0.45, rad * 0.45, 0.0, "#ffffff")
		if is_drum and not is_dead:
			g.global_alpha = 0.9
			g.set_stroke("#ffffff")
			g.line_width = 1.5
			g.begin_path()
			g.arc(x, y, rad + 3.0 + 14.0 * clampf((nT - c) / 0.7, 0.0, 1.0), 0.0, 6.2832)
			g.stroke()
	for q in d["bump"]:
		var active_p: Variant = null
		for b in s.balls:
			var sp: Variant = b.meta.get("suno_song", null)
			if sp is Dictionary and sp.get("at", null) == q:
				active_p = sp
				break
		var is_last: bool = q == d["end"]
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qh: float = float(q["hit"])
		var fcol: String = ArcadeGfx.P["sun"] if is_last else gfx.ramp(ArcadeGfx.RAINBOW, float(y_row(qy)) / 12.0)
		var z: float = clampf(float(q["t"]) / 0.18, 0.0, 1.0)
		gfx.light(func() -> void:
			g.global_alpha = (0.16 + 0.5 * qh) * z
			gfx.oval(qx, qy, 15.0 + 8.0 * qh, 15.0 + 8.0 * qh, 0.0, fcol)
		)
		g.global_alpha = (0.35 + 0.65 * qh) if qh > 0.0 else 1.0
		gfx.oval(qx, qy, 9.0 * z, 9.0 * z, 0.0, fcol)
		g.set_stroke("#ffffff")
		g.line_width = 1.5
		g.begin_path()
		g.arc(qx, qy, 9.0 * z, 0.0, 6.2832)
		g.stroke()
		gfx.oval(qx - 2.0, qy - 2.0, 3.0 * z, 3.0 * z, 0.0, "#ffffff")
		if active_p is Dictionary:
			g.global_alpha = 0.95
			g.set_stroke(fcol)
			g.line_width = 2.0
			g.begin_path()
			var pspan: float = maxf(0.001, float(active_p["T"]) - float(active_p["c0"]))
			g.arc(qx, qy, 11.0 + 22.0 * clampf((float(active_p["T"]) - c) / pspan, 0.0, 1.0), 0.0, 6.2832)
			g.stroke()
	if has_wall:
		gfx.light(func() -> void:
			g.global_alpha = 0.25
			gfx.rect(170.0, 46.0, 9.0, 200.0, "#7fd6ff")
		)
		g.global_alpha = 0.9
		gfx.rect(173.0, 46.0, 3.0, 200.0, "#dff6ff")
	for q in d["shots"]:
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qpv: float = float(q["pv"])
		gfx.light(func() -> void:
			for i in range(7):
				g.global_alpha = 0.4 - float(i) * 0.05
				var rad: float = 4.0 + qpv - float(i) * 0.5
				gfx.oval(qx - float(i * 7), qy, rad, rad, 0.0, ArcadeGfx.P["ok"])
		)
	for p in d["pops"]:
		var pt: float = float(p["t"])
		var py: float = float(p["y"])
		g.global_alpha = clampf(1.0 - pt / 0.4, 0.0, 1.0)
		if bool(p["ok"]):
			g.set_stroke(ArcadeGfx.P["ok"])
			g.line_width = 2.0
			g.begin_path()
			g.arc(24.0, py, 6.0 + pt * 40.0, 0.0, 6.2832)
			g.stroke()
		else:
			gfx.mid("X", 30.0, py - 5.0, "#ff3b4f", 2.0)
	for b in s.balls:
		if b.meta.has("suno_song"):
			g.global_alpha = 0.9
			g.set_stroke("#ff3b4f" if int(d["bad"]) > 0 else "#ffffff")
			g.line_width = 1.4
			g.begin_path()
			g.arc(b.x, b.y, 9.0 + sin(now * 16.0), 0.0, 6.2832)
			g.stroke()
	g.restore()
	g.global_alpha = 1.0
	var dt_v: float = float(d["t"])
	var kind_s: String = str(d["kind"])
	if dt_v < 2.2:
		var prompt_s: String = str(d["K"]["p"])
		r.tell("PROMPT : " + r.gfx.tr_str(prompt_s).substr(0, int(floor(dt_v * 30.0))), "#ff8a3d")
	elif not kind_s.is_empty() and float(d.get("told", 9.0)) < 1.7:
		var pcol: String = ArcadeGfx.P["sun"] if kind_s in ["bat", "syn", "acc"] else "#ff8a3d"
		r.tell(str(KINDS[kind_s]), pcol)
	elif dt_v < 7.0:
		r.tell(MusicBank.title_of(str(d["key"])), "#ff8a3d")

func stop(_s: OverdriveFight) -> void:
	pass

func clear(s: OverdriveFight) -> void:
	daw.clear()
	mix.clear()
	for b in s.balls:
		b.meta.erase("suno_song")
		b.meta.erase("suno_side")
		b.meta.erase("suno_twin")
