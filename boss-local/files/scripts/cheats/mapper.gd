class_name MapperCheat
extends BossCheat

# Direct port of MORE.mapper (MAP GENEREE) from reference-2/maquette-arcade/modeles.js:255-430.
# Follows [Endless Fear] beatmap clock: 3 tempo gears, jump circles, all 7 slider families,
# reverse & buzz sliders, combo counter, and 10.9s Relax (RX) aim event with mercy(15 PV).

const GREAT_TABLE: Array[float] = [0.06, 0.056, 0.053, 0.05, 0.047, 0.045, 0.043]
const WILD: float = 0.24
const R_NORMAL: float = 17.0
const BIG: float = 20.5
const CURSOR_SCALE: float = 0.4
const GEARS: Array[float] = [3.0, 2.5, 2.0]
const COST: int = 10
const B: float = 0.296237780191567
const G: float = 3.422
const LAG: float = 0.027
const FROM: float = 9.336
const LEN: float = 40.288338
const KIAI: float = 30.6
const SLOW: float = 364.0 / (4.0 * B)
const REST: int = 4
const BUZZ: Array = [[13763, 1.0], [27242, 1.5], [32870, 1.0], [44424, 1.5]]
const RX0: float = 29.376
const OUT: float = 10.9
const SKIN_COLS: Array[String] = ["#e4cfa0", "#b99bf6", "#87dcaa", "#fface5"]
const SKIN_BORDER: String = "#5a6984"
const MOST_BY_KIND: Dictionary = {
	"line": 0.0, "arc": 1.5, "wave": 4.5, "angle": 1.8,
	"loop": 1.1, "art": 1.1, "sotarks": 1.15, "saya": 1.1,
}

static var _data: Dictionary = {}

var radius: float = R_NORMAL
var osu: Dictionary = {}
var rx: Dictionary = {}
var mods: Dictionary = {}
var force: Variant = null # null, true, false, "buzz", "rx"
var only: String = "" # optional slider family name for tests

static func _ensure_data() -> void:
	if not _data.is_empty():
		return
	var txt: String = FileAccess.get_file_as_string("res://assets/data/mapper_data.json")
	if not txt.is_empty():
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			_data = parsed

func id() -> String:
	return "mapper"

func display_name() -> String:
	return "MAP GENEREE"

func intro_line() -> String:
	return "JE GENERE DES MAPS OSU. LA TIENNE EST INJOUABLE."

func boss_title() -> String:
	return "MAPPEUR SANS MAINS"

func hack_line() -> String:
	return "+ BEATMAP.GENERE()"

# Intentional (owner): his own ramp, like every boss. It starts readable, goes up every 2 exchanges, hit or missed, and
# never comes down. Before, it followed his place in the run: fought first or alone he stayed at the easiest all along.
const DIFFS: Array[String] = ["", "DIFF : HARD", "DIFF : INSANE", "DIFF : EXTRA", "DIFF : TOP DIFF"]
const RANKS: Array[int] = [0, 2, 4, 6, 6] # what each step is worth on the web's scale (approach, timing, traps)
const GEAR_MIN: Array[int] = [0, 0, 1, 2, 2]
const CIRCLES: Array[int] = [3, 4, 4, 5, 6]
const REVERSE: Array[float] = [0.12, 0.2, 0.3, 0.4, 0.45]
const GIVES: Array[float] = [0.18, 0.15, 0.12, 0.1, 0.08] # how often he misses a perfect series, plus 0.02 per circle

var turns: int = 0 # exchanges since the beginning of the fight
var heat: int = 0

func new_fight() -> void: # a lost heart does not calm him down, a new boss does
	turns = 0
	heat = 0

func _heat_up(s: OverdriveFight) -> void:
	var h: int = s.level()
	if s.ai_id == "mapper":
		h = mini(4, turns / 2 + (1 if s.get_rank() > 2 else 0))
		if s.rage:
			h = maxi(h, 3)
	if h <= heat and s.ai_id == "mapper":
		return
	heat = h
	if s.ai_id == "mapper" and turns > 0:
		s.emit_word(DIFFS[heat], "#ff66ab", 3.0, 96.0)
		s.shake = maxf(s.shake, 0.35)

func rank(s: OverdriveFight) -> int:
	return maxi(RANKS[heat], s.get_rank() if s.ai_id == "mapper" else 0)

func get_gear() -> int:
	return maxi(int(osu.get("gear", 0)), GEAR_MIN[heat])

func is_rx_active() -> bool:
	return not rx.is_empty()

func great(s: OverdriveFight) -> float:
	return GREAT_TABLE[mini(6, rank(s))]

func late(s: OverdriveFight) -> float:
	return great(s) + 0.05

func early(s: OverdriveFight) -> float:
	return great(s) + 0.07

func top_speed(s: OverdriveFight, more: int = 0) -> float:
	var idx: int = mini(2, get_gear() + more)
	return 364.0 / (GEARS[idx] * B)

func tempo(s: OverdriveFight, v: float, more: int = 0) -> float:
	return clampf(v, SLOW, top_speed(s, more))

func spit(s: OverdriveFight) -> float:
	return minf(520.0, top_speed(s))

func room_time(s: OverdriveFight) -> float:
	return B * (2.0 if (rank(s) < 2 and get_gear() == 0) else 1.5)

func exit_speed(s: OverdriveFight, x: float) -> float:
	var t: float = room_time(s)
	var limit_v: float = spit(s) * 1.04
	while (x - 24.0) / t > limit_v:
		t += B * 0.5
	return (x - 24.0) / t

func pre_time(s: OverdriveFight) -> float:
	return 1.2 - 0.15 * (3.0 + float(rank(s)) * 0.3)

func clock_time(s: OverdriveFight) -> float:
	return s.song_clock(osu, "move", 30.675)

func turn_time(c: float) -> float:
	if c < FROM:
		return c
	return FROM + fposmod(c - FROM, LEN)

static func fold_y(y: float, vy: float, t: float) -> float:
	var u: float = fposmod(y + vy * t - 50.0, 384.0)
	return 50.0 + (384.0 - u if u > 192.0 else u)

func next_beat(t: float, d: float = B * 0.5) -> float:
	return G + ceilf((t - G) / d - 0.001) * d

func file_time(ms: float) -> float:
	return ms / 1000.0 + LAG - RX0

func _pay(s: OverdriveFight) -> void:
	var n: int = mini(COST, s.stake())
	if n <= 0:
		return
	s.emit_word("-%d DEGATS" % n, "#ff3b4f", 3.0, 80.0)
	while n > 0 and not s.pot.is_empty():
		var v: int = int(s.pot.pop_back())
		if v > n:
			s.pot.append(v - n)
		n -= v

func _leave(s: OverdriveFight, pts: Array, rev: bool, out_v: float) -> Array:
	var g_val: int = get_gear()
	var top_vy: float = minf(400.0, 230.0 + 45.0 * float(g_val) + 12.0 * float(mini(6, rank(s))) if g_val > 0 else 230.0)
	var L: Array = pts if rev else pts.duplicate()
	if not rev:
		L.reverse()
	var e: Array = L[0]
	var i: int = 1
	while i < L.size() - 1 and Vector2(float(e[0]) - float(L[i][0]), float(e[1]) - float(L[i][1])).length() < 12.0:
		i += 1
	var dx: float = float(e[0]) - float(L[i][0])
	var dy: float = float(e[1]) - float(L[i][1])
	var vy: float = clampf(dy / maxf(1.0, absf(dx)) * out_v, -top_vy, top_vy)
	var a: float = atan2(dy, dx) - atan2(vy, -out_v)
	return [vy, absf(atan2(sin(a), cos(a)))]

func _mean(s: OverdriveFight) -> bool:
	var g_val: int = get_gear()
	var p: float = (0.35 + 0.15 * float(g_val) + 0.04 * float(mini(6, rank(s))) + (0.1 if s.rage else 0.0)) if g_val > 0 else 0.1
	return s.rng.next() < p

func _notes(a: float, z: float, easy: bool = false) -> Array[float]:
	_ensure_data()
	var out: Array[float] = []
	var move_n: Array = _data.get("MOVE", {}).get("n", [])
	var k: int = maxi(0, int(floor((a - FROM) / LEN)))
	for q in [k, k + 1]:
		for nv in move_n:
			var t: float = float(nv) / 1000.0 + LAG + float(q) * LEN
			if t < a or t > z:
				continue
			var f: float = (float(nv) / 1000.0 + LAG - G) / B
			if not easy or absf(f - roundf(f)) < 0.05:
				out.append(t)
	return out

func _shape(s: OverdriveFight, times: Array[float]) -> Array:
	_ensure_data()
	if times.size() < 2:
		return [[190.0 + float(s.rng.next_int(110)), 84.0 + float(s.rng.next_int(80))]]
	var move_n: Array = _data.get("MOVE", {}).get("n", [])
	var move_at: Array = _data.get("MOVE_AT", [])
	var raw: Array = []
	for t in times:
		var u: float = (turn_time(t) - LAG) * 1000.0
		var best_i: int = 0
		var best_d: float = absf(float(move_n[0]) - u)
		for k in range(1, move_n.size()):
			var d: float = absf(float(move_n[k]) - u)
			if d < best_d:
				best_d = d
				best_i = k
		raw.append([float(move_at[best_i * 2]), float(move_at[best_i * 2 + 1])])
	var fitted: Array = _fit_shape(raw)
	var is_far: bool = true
	for i in range(1, fitted.size()):
		if Vector2(float(fitted[i][0]) - float(fitted[i - 1][0]), float(fitted[i][1]) - float(fitted[i - 1][1])).length() <= 52.0:
			is_far = false
			break
	if is_far:
		return fitted
	var a: float = s.rng.next() * 6.2832
	var w: float = 1.0 if s.rng.next_int(2) != 0 else -1.0
	var fallback: Array = []
	var order4: Array[int] = [0, 2, 1, 3]
	var star: float = 2.5133 if times.size() == 5 else 2.0944 + 0.35 # 5 and more: a star, always far jumps
	for i in range(times.size()):
		var u_ang: float = a + w * (float(i) * star if times.size() > 4 else (float(order4[i]) * 1.5708 if times.size() > 3 else float(i) * 2.0944))
		fallback.append([cos(u_ang) * 90.0, sin(u_ang) * 62.0])
	return _fit_shape(fallback)

static func _fit_shape(Q: Array) -> Array:
	var x0: float = float(Q[0][0])
	var x1: float = x0
	var y0: float = float(Q[0][1])
	var y1: float = y0
	for p in Q:
		x0 = minf(x0, float(p[0]))
		x1 = maxf(x1, float(p[0]))
		y0 = minf(y0, float(p[1]))
		y1 = maxf(y1, float(p[1]))
	var k: float = minf(190.0 / maxf(1.0, x1 - x0), minf(100.0 / maxf(1.0, y1 - y0), 0.8))
	var out: Array = []
	for p in Q:
		out.append([214.0 + (float(p[0]) - (x0 + x1) * 0.5) * k, 124.0 + (float(p[1]) - (y0 + y1) * 0.5) * k])
	return out

func _free(s: OverdriveFight, b: PongBall, a: float, z: float = -1e9) -> bool:
	if z < -1e8:
		z = a
	for o in s.balls:
		if o == b:
			continue
		var op: Variant = o.meta.get("mapper_path", null)
		if op is Dictionary and a < float(op["T1"]) + 0.12 and z > float(op["T0"]) - 0.12:
			return false
		var oq: Variant = o.meta.get("mapper_rail", null)
		if oq is Dictionary:
			for r in oq["R"]:
				if not bool(r["done"]) and float(r["T"]) > a - 0.12 and float(r["T"]) < z + 0.12:
					return false
	return true

# Like in osu!: every group is a new combo, it starts again at 1 with the next colour of the skin.
func _new_combo() -> String:
	osu["n"] = int(osu["n"]) + 1
	return SKIN_COLS[(int(osu["n"]) - 1) % 4]

func _buzz(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var all_buzz: bool = force is String and str(force) == "buzz"
	var k: int = maxi(0, int(floor((c - FROM) / LEN)))
	var hit_spec: Array = []
	if all_buzz:
		hit_spec = [next_beat(c + 0.3, B), 1.5]
	else:
		for q in [k, k + 1]:
			for pair in BUZZ:
				var t: float = float(pair[0]) / 1000.0 + LAG + float(q) * LEN
				if hit_spec.is_empty() and t > c + 0.22 and t < c + 1.15:
					hit_spec = [t, float(pair[1])]
	if hit_spec.is_empty():
		return null
	var T0: float = float(hit_spec[0])
	var n_beats: float = float(hit_spec[1])
	var T1: float = T0 + n_beats * B
	if not _free(s, b, T0, T1):
		return null
	var x0: float = clampf(24.0 + spit(s) * room_time(s), 176.0, 230.0)
	var y0: float = clampf(fold_y(b.y, b.vy, T0 - c), 80.0, 168.0)
	var w: float = (1.0 if s.rng.next_int(2) != 0 else -1.0) * 0.35
	var L_len: float = 38.0
	var P: Array = []
	for i in range(9):
		var frac: float = float(i) / 8.0
		P.append([x0 + cos(w) * L_len * frac, y0 + sin(w) * L_len * frac, L_len * frac])
	var out_v: float = exit_speed(s, x0)
	var combo_col: String = _new_combo()
	return {
		"P": P, "L": L_len, "T0": T0, "T1": T1, "rev": true, "buzz": n_beats * 8.0,
		"tick": 0, "half": false, "c0": c, "bx": b.x, "by": b.y, "d": 0.0,
		"kind": "buzz", "vx": -out_v, "vy": -tan(w) * out_v, "age": 0.0, "on": false,
		"c": combo_col, "n": 1, "t": 1.0,
	}

func _form(s: OverdriveFight, T0: float, rev: bool) -> Array:
	_ensure_data()
	var base_bag: Array[String] = ["arc", "arc", "wave", "wave", "angle", "angle", "loop", "loop", "sotarks", "sotarks", "saya", "saya", "saya", "line"]
	if not rev:
		base_bag.append("art")
	var prev_kind: String = str(osu.get("kind", ""))
	var bag: Array[String] = []
	for item in base_bag:
		if item != prev_kind:
			bag.append(item)
	var k: String = only if not only.is_empty() else bag[s.rng.next_int(bag.size())]
	osu["kind"] = k
	if k != "arc":
		var forms_map: Dictionary = _data.get("FORMS", {})
		var arr: Array = forms_map.get(k, forms_map.get("line", []))
		return [k, arr[s.rng.next_int(arr.size())]]
	var move_s: Array = _data.get("MOVE", {}).get("s", [])
	var at_ms: float = turn_time(T0) * 1000.0
	var idx: int = -1
	for i in range(move_s.size()):
		if float(move_s[i][0]) >= at_ms - 200.0:
			idx = i
			break
	if idx < 0:
		idx = 0
	if idx == int(osu.get("shape", -1)):
		idx = (idx + 1) % move_s.size()
	osu["shape"] = idx
	return [k, move_s[idx][1]]

func _curve(s: OverdriveFight, b: PongBall, c: float, rev: bool = false) -> Variant:
	var v: float = absf(b.vx)
	var x0: float = minf(215.0, 24.0 + spit(s) * room_time(s)) if rev else 330.0
	var lo: float = c + (maxf(0.2, (x0 - b.x) / clampf(v, 200.0, 500.0)) if rev else 0.1)
	var cand_notes: Array[float] = _notes(lo, lo + 0.24, false)
	var T0: float = cand_notes[0] if not cand_notes.is_empty() else next_beat(lo)
	var y0: float = clampf(fold_y(b.y, b.vy, T0 - c), 66.0, 178.0)
	var x1: float = (290.0 + float(s.rng.next_int(30))) if rev else minf(268.0, 24.0 + spit(s) * room_time(s))
	var best_P: Variant = null
	var best_score: float = -99.0
	var best_kind: String = "line"
	var best_vy: float = 0.0
	var is_mean: bool = _mean(s)
	var v1: float = exit_speed(s, x0 if rev else x1)
	var miss_ang: float = 9.0
	for _turn in range(4):
		if miss_ang <= 0.2:
			break
		var picked: Array = _form(s, T0, rev)
		var fname: String = str(picked[0])
		var Q: Array = picked[1]
		var most: float = float(MOST_BY_KIND.get(fname, 1.0))
		var N_pts: int = Q.size() / 2
		for n in range(60):
			var xs: float = x0 if rev else (330.0 - float(n % 5) * 14.0)
			var y1: float = 68.0 + float(s.rng.next_int(108))
			var dx: float = x1 - xs
			var dy: float = y1 - y0
			var m_sign: float = 1.0 if (n % 2) != 0 else -1.0
			var back: bool = (n % 4) > 1
			var k_scale: float = most
			var step_k: float = most * 0.11 if most > 0.0 else 1.0
			while k_scale >= most * 0.45 - 1e-6:
				var L: Array = []
				var inside: bool = true
				for j in range(N_pts):
					var idx_q: int = (N_pts - 1 - j) if back else j
					var u: float = (1.0 - float(Q[idx_q * 2])) if back else float(Q[idx_q * 2])
					var vv: float = float(Q[idx_q * 2 + 1]) * k_scale * m_sign
					var px: float = xs + dx * u - dy * vv
					var py: float = y0 + dy * u + dx * vv
					if py <= 63.0 or py >= 180.0 or px <= 100.0 or px >= 356.0:
						inside = false
						break
					L.append([px, py])
				if inside:
					var lv: Array = _leave(s, L, rev, v1)
					var w_vy: float = float(lv[0])
					var off: float = float(lv[1])
					var e_pt: Array = L[0] if rev else L[L.size() - 1]
					var plen: float = 0.0
					for j in range(1, L.size()):
						plen += Vector2(float(L[j][0]) - float(L[j - 1][0]), float(L[j][1]) - float(L[j - 1][1])).length()
					var sc: float = (k_scale / most if most > 0.0 else 1.0) * 0.8 + minf(1.0, plen / 150.0) * 0.7 + s.rng.next() * 0.25 - off * 4.0
					if is_mean:
						sc += absf(fold_y(float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / v1) - s.me) / 110.0
					if sc > best_score:
						best_score = sc
						best_P = L
						best_vy = w_vy
						miss_ang = off
						best_kind = fname
					break
				if most <= 0.0:
					break
				k_scale -= step_k
	if best_P == null:
		best_vy = 0.0
		var fb: Array = []
		var ty: float = clampf(y0 + 30.0, 74.0, 172.0)
		for j in range(9):
			var frac: float = float(j) / 8.0
			fb.append([x0 + (x1 - x0) * frac, y0 + (ty - y0) * frac])
		best_P = fb
	var P_arr: Array = best_P
	var total_L: float = 0.0
	for j in range(P_arr.size()):
		if j > 0:
			total_L += Vector2(float(P_arr[j][0]) - float(P_arr[j - 1][0]), float(P_arr[j][1]) - float(P_arr[j - 1][1])).length()
		P_arr[j].append(total_L)
	var T1: float
	if rev:
		T1 = T0 + 2.0 * B * maxf(1.0, roundf(total_L / clampf(v * 1.1, 260.0, 480.0) / B))
	else:
		T1 = G + roundf((T0 + total_L / clampf(v * 1.1, 260.0, 520.0) - G) / B) * B
	var min_span: float = total_L * (2.0 if rev else 1.0) / 560.0
	while T1 - T0 < min_span:
		T1 += B / (1.0 if rev else 2.0)
	if not _free(s, b, T0, T1):
		return null
	var combo_col: String = _new_combo()
	return {
		"P": P_arr, "L": total_L, "T0": T0, "T1": T1, "rev": rev, "buzz": 0.0,
		"tick": 0, "half": false, "c0": c, "bx": b.x, "by": b.y, "d": 0.0,
		"kind": best_kind, "vx": -v1, "vy": best_vy, "age": 0.0, "on": false,
		"c": combo_col, "n": 1, "t": 1.0,
	}

static func _at_path(p: Dictionary, d: float) -> Vector2:
	var P: Array = p["P"]
	var i: int = 1
	while i < P.size() - 1 and float(P[i][2]) < d:
		i += 1
	var a: Array = P[i - 1]
	var b: Array = P[i]
	var span: float = float(b[2]) - float(a[2])
	var u: float = clampf((d - float(a[2])) / (span if absf(span) > 1e-6 else 1.0), 0.0, 1.0)
	return Vector2(float(a[0]) + (float(b[0]) - float(a[0])) * u, float(a[1]) + (float(b[1]) - float(a[1])) * u)

func _rail(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var most: int = CIRCLES[heat]
	var lo: float = c + 0.42
	var L: Array[float] = []
	for t in _notes(lo, lo + 1.4, rank(s) < 2):
		if L.size() == most or (not L.is_empty() and t - L[L.size() - 1] > 0.34):
			break
		if _free(s, b, t):
			L.append(t)
	if L.is_empty():
		var nt: float = next_beat(lo)
		if _free(s, b, nt):
			L.append(nt)
	if L.is_empty():
		return null
	var Q: Array = _shape(s, L)
	var R_arr: Array = []
	var combo_col: String = _new_combo()
	for i in range(L.size()):
		var T: float = L[i]
		R_arr.append({
			"T": T, "x": float(Q[i][0]), "y": float(Q[i][1]), "t": T - c,
			"hit": -1.0, "bad": false, "done": false,
			"c": combo_col, "n": i + 1,
		})
	return {"c0": c, "x": b.x, "y": b.y, "v0": b.vx, "clean": true, "R": R_arr}

static func _leg(q: Dictionary, c: float) -> Vector2:
	var ax: float = float(q["x"])
	var ay: float = float(q["y"])
	var at: float = float(q["c0"])
	var R_arr: Array = q["R"]
	var z: Dictionary = R_arr[0]
	for r in R_arr:
		z = r
		if c < float(r["T"]):
			break
		at = float(r["T"])
		ax = float(r["x"])
		ay = float(r["y"])
	var span: float = float(z["T"]) - at
	var u: float = clampf((c - at) / (span if absf(span) > 1e-6 else 1.0), 0.0, 1.0)
	return Vector2(ax + (float(z["x"]) - ax) * u, ay + (float(z["y"]) - ay) * u)

func _pop(x: float, y: float, t_kind: String, col: String = "", num: int = 0) -> void:
	osu["pops"].append({"x": x, "y": y, "t": t_kind, "c": col, "n": num, "a": 0.0})

func _judge(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	if float(r["hit"]) < 0.0 or r == q["R"][-1]:
		turns += 1 # a series is over, hit or missed
	r["done"] = true
	b.clear_miss()
	if float(r["hit"]) < 0.0:
		b.meta.erase("mapper_rail")
		_pop(float(r["x"]), float(r["y"]), "miss")
		if int(osu["combo"]) > 2:
			s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
			s.emit_sfx("osu_break", 120)
		_pay(s)
		osu["combo"] = 0 # the tempo stays up (Saya): a miss never makes him easier
		b.vx = SLOW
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
		return
	var is_great: bool = float(r["hit"]) < great(s)
	osu["combo"] = int(osu["combo"]) + 1
	if int(osu["combo"]) == 30:
		s.feat("m-mapper")
	if not is_great:
		q["clean"] = false
		_pop(float(r["x"]), float(r["y"]) - 6.0, "100")
	for e in q["R"]:
		if not bool(e["done"]):
			return
	s.rally += 1
	var is_clean: bool = bool(q["clean"])
	s.emit_bang(b.x, b.y, str(r["c"]), 3 if is_clean else 1)
	b.meta.erase("mapper_rail")
	b.vy = (1.0 if s.rng.next_int(2) != 0 else -1.0) * (40.0 + float(s.rng.next_int(150)))
	if is_clean and get_gear() < 2:
		osu["gear"] = get_gear() + 1
		var g_now: int = get_gear()
		s.emit_word("A FOND !" if g_now > 1 else "PLUS VITE !", "#ff7a3d" if g_now > 1 else ArcadeGfx.P["sun"], 3.0, 96.0)
	b.vx = top_speed(s)
	if is_clean:
		b.fire = 1
		s.emit_sfx("whoosh")
		var miss_p: float = GIVES[heat] + 0.02 * float(q["R"].size())
		if s.rng.next() < miss_p:
			b.miss = (1.0 if s.rng.next_int(2) != 0 else -1.0) * (s.half(1) + 24.0)
			b.has_miss = true
		else:
			b.miss = 0.0
			b.has_miss = true
			b.meta["mapper_easy"] = true

func on_swing(s: OverdriveFight) -> bool:
	if osu.is_empty():
		return false
	if not rx.is_empty():
		return true
	var c: float = clock_time(s)
	var best: Variant = null
	var late_w: float = late(s)
	for b in s.balls:
		var q: Variant = b.meta.get("mapper_rail", null)
		if not (q is Dictionary):
			continue
		for r in q["R"]:
			if not bool(r["done"]):
				var rt: float = float(r["T"]) - c
				r["t"] = rt
				if not bool(r["bad"]) and float(r["hit"]) < 0.0 and rt < WILD and rt > -late_w:
					if best == null or float(r["T"]) < float(best["T"]):
						best = r
	if best == null:
		return false
	var bt: float = float(best["t"])
	if bt > early(s):
		for b in s.balls:
			if b.vx < 0.0 and b.x < 100.0:
				return false
		best["bad"] = true
		s.emit_sfx("osu_hit", 50)
		return true
	best["hit"] = absf(bt)
	s.emit_sfx("osu_hit", 110)
	_pop(float(best["x"]), float(best["y"]), "hit", str(best["c"]), int(best["n"]))
	return true

func mercy_keep(s: OverdriveFight, next_score: int) -> int:
	if next_score <= s.limit(0) - 15 or s.ai_id != "mapper" or s.song_name != "move" or not s.has_cursor or int(mods.get("n", 0)) > 0:
		return 0
	s.emit_word("PAS AVANT LE DROP !", "#ff66ab", 4.0, 96.0)
	return 15

func _check_rx_event(s: OverdriveFight, dt: float) -> bool:
	if mods.is_empty():
		mods = {"n": 0, "t": 0.0, "luck": s.rng.next() < 0.45, "jump": false, "res": {}}
	var all_rx: bool = force is String and str(force) == "rx"
	mods["t"] = float(mods["t"]) + dt
	if s.ai_id != "mapper" or s.song_name != "move" or not s.has_cursor or s.over:
		return false
	if all_rx and not bool(mods["jump"]) and float(mods["t"]) > 2.0:
		mods["jump"] = true
		s.emit_song_jump("move", RX0 - 2.5)
	var at: float = clock_time(s)
	var u: float = fposmod(at - RX0, LEN)
	var m_n: int = int(mods["n"])
	var m_t: float = float(mods["t"])
	var ready: bool
	if all_rx:
		ready = m_n < 1 or m_t > 20.0
	else:
		ready = s.score[0] >= int(s.limit(0) / 2) and (m_t > 60.0 if m_n == 0 else (m_n == 1 and bool(mods["luck"]) and m_t > 20.0))
	if u > 0.4 or not ready:
		return false
	_ensure_data()
	mods["n"] = m_n + 1
	s.balls.clear()
	s.talk = {}
	s.wait = 3.0
	s.emit_sfx("zap")
	s.emit_sfx("crush")
	s.emit_glitch(0.5)
	s.shake = 0.4
	var raw_rx: Array = _data.get("MOVE_RX", [])
	var nodes: Array = []
	var col_idx: int = 0
	for item in raw_rx:
		var ft: float = file_time(float(item[0]))
		if ft <= 1.2 or ft >= OUT - 0.4:
			continue
		var nx: float = 92.5 + float(item[1]) * 0.42
		var ny: float = 66.0 + float(item[2]) * 0.42
		var num: int = (int(item[3]) % 9) + 1
		if num == 1:
			col_idx += 1
		var q: Dictionary = {"T": ft, "x": nx, "y": ny, "n": num, "got": -1, "c": SKIN_COLS[col_idx % 4], "z": 0.0}
		if item.size() >= 7:
			q["z"] = file_time(float(item[4]))
			q["times"] = int(item[5])
			var path_raw: Array = item[6]
			var P: Array = []
			var L_len: float = 0.0
			for i in range(0, path_raw.size(), 2):
				var px: float = 92.5 + float(path_raw[i]) * 0.42
				var py: float = 66.0 + float(path_raw[i + 1]) * 0.42
				if not P.is_empty():
					var prev: Array = P[P.size() - 1]
					L_len += Vector2(px - float(prev[0]), py - float(prev[1])).length()
				P.append([px, py, L_len])
			q["P"] = P
			q["L"] = L_len
		nodes.append(q)
	rx = {"c0": at - u, "t": 0.0, "c": 0.0, "i": 0, "combo": 0, "max": 0, "sum": 0, "pops": [], "trail": [], "N": nodes}
	return true

func _rx_play(s: OverdriveFight, dt: float) -> void:
	radius = BIG
	s.talk = {}
	s.wait = 2.0
	rx["t"] = float(rx["t"]) + dt
	osu["t"] = float(osu["t"]) + dt
	var c: float = clock_time(s) - float(rx["c0"])
	rx["c"] = c
	var pops: Array = rx["pops"]
	var kept_pops: Array = []
	for p in pops:
		p["a"] = float(p["a"]) + dt
		if float(p["a"]) < 0.6:
			kept_pops.append(p)
	rx["pops"] = kept_pops
	var trail: Array = rx["trail"]
	trail.push_front(aim_at(s))
	if trail.size() > 40:
		trail.resize(40)
	var cx: float = aim_at(s).x
	var cy: float = s.cur_pos.y
	var N_arr: Array = rx["N"]
	var i_idx: int = int(rx["i"])
	for i in range(i_idx, N_arr.size()):
		var n: Dictionary = N_arr[i]
		var nT: float = float(n["T"])
		if nT > c + 0.1:
			break
		if int(n["got"]) >= 0:
			if i == i_idx and c > maxf(nT, float(n["z"])) + 0.1:
				i_idx += 1
			continue
		if c >= nT - 0.008 and Vector2(cx - float(n["x"]), cy - float(n["y"])).length() < radius + 2.0:
			var got_val: int = 300 if c < nT + 0.035 else 100
			n["got"] = got_val
			rx["sum"] = int(rx["sum"]) + got_val
			rx["combo"] = int(rx["combo"]) + 1
			rx["max"] = maxi(int(rx["max"]), int(rx["combo"]))
			s.emit_sfx("osu_hit", 90)
			rx["pops"].append({"x": float(n["x"]), "y": float(n["y"]), "t": "hit", "c": str(n["c"]), "a": 0.0})
			if got_val < 300:
				rx["pops"].append({"x": float(n["x"]), "y": float(n["y"]), "t": "100", "a": 0.0})
		elif c > nT + 0.08:
			n["got"] = 0
			rx["pops"].append({"x": float(n["x"]), "y": float(n["y"]), "t": "miss", "a": 0.0})
			if int(rx["combo"]) > 9:
				s.emit_sfx("osu_break", 100)
			rx["combo"] = 0
	rx["i"] = i_idx
	if c < OUT and float(rx["t"]) < 20.0:
		return
	var total_n: int = maxi(1, N_arr.size())
	var acc: float = float(rx["sum"]) / float(300 * total_n)
	var k: int = 0 if acc >= 0.95 else (1 if acc >= 0.88 else (2 if acc >= 0.76 else (3 if acc >= 0.6 else 4)))
	var pv_table: Array[int] = [15, 11, 8, 4, 0]
	var pv: int = mini(pv_table[k], maxi(0, s.limit(0) - 1 - s.score[0]))
	var grades: String = "SABCD"
	var grade_cols: Array[String] = [ArcadeGfx.P["sun"], ArcadeGfx.P["ok"], "#7fb8ff", "#c38bff", "#ff3b4f"]
	var max_combo: int = int(rx["max"])
	rx.clear()
	osu["has_last"] = false
	mods["t"] = 0.0
	mods["res"] = {"g": grades[k], "c": grade_cols[k], "acc": acc, "max": max_combo, "pv": pv, "t": 3.0}
	s.score[0] += pv
	s.serve(1 if k < 4 else -1)
	s.hold = 1.1
	if k < 2 and not s.balls.is_empty():
		var b: PongBall = s.balls[0]
		b.fire = 1
		b.vx *= 1.5
		b.miss = (1.0 if s.rng.next_int(2) != 0 else -1.0) * (s.half(1) + 24.0)
		b.has_miss = true
	if pv > 0:
		s.emit_bang(374.0, s.them, ArcadeGfx.P["sun"], 4)
	s.emit_sfx("crush" if k < 4 else "laugh")
	s.shake = 0.6

func start(s: OverdriveFight) -> void:
	_ensure_data()
	s.active_cheats["mapper"] = 7.0
	osu = {"n": 0, "combo": 0, "t": 0.0, "pops": [], "last": 0.0, "has_last": false, "gear": 0, "since": 0, "kind": "", "shape": -1}
	for b in s.balls:
		b.meta.erase("mapper_path")
		b.meta.erase("mapper_rail")
		b.meta["mapper_way"] = 0

func step(s: OverdriveFight, dt: float) -> void:
	if osu.is_empty():
		return
	_heat_up(s)
	if s.ai_id == "mapper":
		s.active_cheats["mapper"] = maxf(float(s.active_cheats.get("mapper", 0.0)), 1.0)
	if not rx.is_empty():
		_rx_play(s, dt)
		return
	if not mods.is_empty():
		var res: Dictionary = mods.get("res", {})
		if not res.is_empty():
			res["t"] = float(res["t"]) - dt
			if float(res["t"]) <= 0.0:
				mods["res"] = {}
	if _check_rx_event(s, dt):
		return
	osu["t"] = float(osu["t"]) + dt
	var kept_pops: Array = []
	for p in osu["pops"]:
		p["a"] = float(p["a"]) + dt
		if float(p["a"]) < 0.7:
			kept_pops.append(p)
	osu["pops"] = kept_pops
	var c: float = clock_time(s)
	var jump: bool = bool(osu["has_last"]) and absf(c - float(osu["last"])) > 0.5
	osu["last"] = c
	osu["has_last"] = true
	for b in s.balls:
		if jump:
			var jp: Variant = b.meta.get("mapper_path", null)
			if jp is Dictionary:
				b.vx = float(jp["vx"])
				b.vy = float(jp["vy"])
			b.meta.erase("mapper_path")
			b.meta.erase("mapper_rail")
		if bool(b.meta.get("mapper_easy", false)):
			if b.vx < 0.0:
				b.meta["mapper_easy"] = false
			elif b.x > 300.0:
				s.them += clampf(b.y - s.them, -420.0 * dt, 420.0 * dt)
		var way: int = 1 if b.vx > 0.0 else (-1 if b.vx < 0.0 else 0)
		var prev_way: int = int(b.meta.get("mapper_way", 0))
		if prev_way != way:
			b.meta["mapper_sync"] = false
		var has_path: bool = b.meta.has("mapper_path")
		var has_rail: bool = b.meta.has("mapper_rail")
		if not bool(b.meta.get("mapper_sync", false)) and not has_path and not has_rail and s.ai_id == "mapper":
			b.vx = float(way) * tempo(s, absf(b.vx), 1 if (way > 0 and b.fire != 0) else 0)
		if prev_way != way:
			b.meta.erase("mapper_rail")
			b.meta.erase("mapper_path")
			var can_trigger: bool = (b.x > 335.0) if way < 0 else (b.x < 60.0 and not b.fresh)
			if can_trigger:
				b.meta["mapper_way"] = way
				if way < 0:
					var cp: Variant = _curve(s, b, c, false)
					if cp != null:
						b.meta["mapper_path"] = cp
				else:
					osu["since"] = int(osu.get("since", 0)) + 1
					var bp: Variant = null if (force is bool and force == false) else _buzz(s, b, c)
					if bp != null:
						b.meta["mapper_path"] = bp
						osu["since"] = 0
					elif (force is bool and force == true) or (force == null and int(osu["since"]) > REST - heat and s.rng.next() < REVERSE[heat]):
						var rp: Variant = _curve(s, b, c, true)
						if rp != null:
							b.meta["mapper_path"] = rp
							osu["since"] = 0
					if not b.meta.has("mapper_path"):
						var rl: Variant = _rail(s, b, c)
						if rl != null:
							b.meta["mapper_rail"] = rl
		var p_val: Variant = b.meta.get("mapper_path", null)
		var q_val: Variant = b.meta.get("mapper_rail", null)
		if p_val is Dictionary or q_val is Dictionary:
			s.active_cheats["mapper"] = maxf(float(s.active_cheats.get("mapper", 0.0)), 0.3)
		if p_val is Dictionary:
			var p: Dictionary = p_val
			p["age"] = float(p["age"]) + dt
			var pt: float = float(p["T0"]) - c
			p["t"] = pt
			b.vy = 0.0
			if pt > 0.0:
				var span0: float = float(p["T0"]) - float(p["c0"])
				var u0: float = clampf((c - float(p["c0"])) / (span0 if absf(span0) > 1e-6 else 1.0), 0.0, 1.0)
				var p0: Array = p["P"][0]
				b.x = float(p["bx"]) + (float(p0[0]) - float(p["bx"])) * u0
				b.y = float(p["by"]) + (float(p0[1]) - float(p["by"])) * u0
			else:
				if not bool(p["on"]):
					p["on"] = true
					s.emit_sfx("osu_hit", 45)
				var span1: float = float(p["T1"]) - float(p["T0"])
				var u1: float = clampf((c - float(p["T0"])) / (span1 if absf(span1) > 1e-6 else 1.0), 0.0, 1.0)
				var buzz_v: float = float(p["buzz"])
				if buzz_v > 0.0:
					var vv: float = u1 * buzz_v
					var k_tick: int = int(floor(vv * 0.5))
					p["d"] = float(p["L"]) * (1.0 - absf(1.0 - fposmod(vv, 2.0)))
					if k_tick > int(p["tick"]):
						p["tick"] = k_tick
						s.emit_sfx("osu_hit", int((0.5 + 0.5 * u1) * 100.0))
						s.shake = maxf(s.shake, 0.05 + 0.1 * u1)
				else:
					p["d"] = float(p["L"]) * (1.0 - absf(1.0 - 2.0 * u1) if bool(p["rev"]) else u1)
				var half_pt: float = (buzz_v - 1.0) / buzz_v if buzz_v > 0.0 else 0.5
				if bool(p["rev"]) and u1 >= half_pt and not bool(p["half"]):
					p["half"] = true
					s.emit_sfx("osu_hit", 90)
					s.emit_sfx("whoosh")
				var pos: Vector2 = _at_path(p, float(p["d"]))
				b.x = pos.x
				b.y = pos.y
				if c >= float(p["T1"]):
					var w_rem: float = c - float(p["T1"])
					b.vx = float(p["vx"])
					b.vy = float(p["vy"])
					b.meta["mapper_sync"] = true
					b.x += b.vx * w_rem
					b.y += b.vy * w_rem
					b.meta.erase("mapper_path")
					if bool(p["rev"]):
						b.meta["mapper_way"] = -1
						b.fire = 0
						b.clear_miss()
						b.trail.clear()
						s.rally += 1
						s.pot.append(1)
					s.emit_sfx("osu_hit", 45)
		if q_val is Dictionary:
			var q: Dictionary = q_val
			var lpos: Vector2 = _leg(q, c)
			b.x = lpos.x
			b.y = lpos.y
			b.vy = 0.0
			for r in q["R"]:
				var rt: float = float(r["T"]) - c
				r["t"] = rt
				if not bool(r["done"]) and b.meta.has("mapper_rail"):
					var should_judge: bool = (rt <= 0.0) if float(r["hit"]) >= 0.0 else ((bool(r["bad"]) and rt <= 0.0) or rt < -late(s))
					if should_judge:
						_judge(s, b, r)

# The picture of the match is wider than the match. Only the places are spread, never the shapes:
# drawn inside the stretched canvas, the circles were ovals and the sliders too fat.
var _wide: float = 1.0

func px(x: float) -> float:
	return 200.0 + (x - 200.0) * _wide

func _skin_pic(gfx: ArcadeGfx, g: Canvas2D, key: String, at_x: float, y: float, w: float, tint: Variant = null, rot: float = 0.0) -> void:
	var x: float = px(at_x)
	var tex: Texture2D = gfx.get_img("osu-" + key)
	if tex == null or tex.get_width() <= 0:
		return
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	g.image_smoothing = true
	if absf(rot) > 1e-5:
		g.save()
		g.translateXY(x, y)
		g.rotateRad(rot)
		g.draw_image_tinted(tex, -w * 0.5, -h * 0.5, w, h, tint)
		g.restore()
	else:
		g.draw_image_tinted(tex, x - w * 0.5, y - h * 0.5, w, h, tint)
	g.image_smoothing = false

func _draw_body(g: Canvas2D, p: Dictionary, grow: float, alpha: float) -> void:
	var P: Array = p["P"]
	var pts := PackedVector2Array()
	for pt in P:
		if float(pt[2]) < grow:
			pts.append(Vector2(px(float(pt[0])), float(pt[1])))
	var tip: Vector2 = _at_path(p, grow)
	pts.append(Vector2(px(tip.x), tip.y))
	if pts.size() < 2:
		pts.append(pts[0] + Vector2(0.01, 0.0))
	g.global_alpha = alpha
	g.slider_body(pts, radius * 1.85, Color.from_string(SKIN_BORDER, Color.WHITE))
	g.global_alpha = 1.0

func _draw_circle(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, num: int, col: String, alpha: float, z: float = 1.0, kind: String = "") -> void:
	var w: float = radius * 2.0 * z
	g.global_alpha = alpha
	g.disc(px(x), y, w * 0.49, col)
	_skin_pic(gfx, g, kind + "circle", x, y, w, col)
	_skin_pic(gfx, g, ("s" if not kind.is_empty() else "") + "over", x, y, w)
	if num > 0:
		_skin_pic(gfx, g, "n%d" % num, x, y, w * 0.34)

func draw(s: OverdriveFight, r: PongArenaRenderer, _now: float) -> void:
	if osu.is_empty() or not rx.is_empty():
		return
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var spread: bool = r._in_field
	r.field_off()
	_wide = PongArenaRenderer.WIDE if spread else 1.0
	g.solid = false # a slider is not a wall of light: with LUMIERE MAX it threw a huge shadow
	var pre: float = pre_time(s)
	var c: float = clock_time(s)
	var tc: float = turn_time(c)
	var kiai: bool = tc > KIAI and tc < 49.0
	radius = R_NORMAL
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	if kiai:
		var u: float = fposmod((c - G) / B, 1.0)
		gfx.light(func() -> void:
			for i in range(8):
				g.global_alpha = (1.0 - u) * 0.05 * float(8 - i) / 4.0
				gfx.rect(-ArcadeGfx.SIDE, 46.0 + float(i * 5), ArcadeGfx.WW, 5.0, "#ff66ab")
				gfx.rect(-ArcadeGfx.SIDE, 241.0 - float(i * 5), ArcadeGfx.WW, 5.0, "#ff66ab")
		)
		g.global_alpha = 1.0
	var draw_ring := func(rx_x: float, rx_y: float, rt: float, col: String) -> void:
		if rt <= 0.0:
			return
		g.global_alpha = clampf((pre - rt) / (pre * 0.4), 0.0, 0.95)
		_skin_pic(gfx, g, "ring", rx_x, rx_y, radius * 2.0 * (1.0 + 3.0 * clampf(rt / pre, 0.0, 1.0)), col)
	var has_buzz: bool = false
	var has_rev: bool = false
	var has_rail: bool = false
	for b in s.balls:
		var p_val: Variant = b.meta.get("mapper_path", null)
		var q_val: Variant = b.meta.get("mapper_rail", null)
		if p_val is Dictionary:
			var p: Dictionary = p_val
			if float(p["buzz"]) > 0.0:
				has_buzz = true
			if bool(p["rev"]):
				has_rev = true
			var a: float = clampf(float(p["age"]) * 7.0, 0.0, 1.0)
			var grow: float = clampf(float(p["age"]) / 0.2, 0.0, 1.0) * float(p["L"])
			var P: Array = p["P"]
			var end_pt: Array = P[P.size() - 1]
			var ex: float = float(end_pt[0])
			var ey: float = float(end_pt[1])
			_draw_body(g, p, grow, a)
			if bool(p["rev"]) and not bool(p["half"]) and grow >= float(p["L"]):
				var f_idx: int = maxi(0, P.size() - 6)
				var fx: float = float(P[f_idx][0])
				var fy: float = float(P[f_idx][1])
				var u_b: float = fposmod((c - G) / B, 1.0)
				g.global_alpha = a
				_skin_pic(gfx, g, "arrow", ex, ey, radius * 1.5 * (1.3 - 0.3 * u_b), null, atan2(fy - ey, (fx - ex) * _wide))
				if float(p["buzz"]) > 0.0 and bool(p["on"]):
					_skin_pic(gfx, g, "arrow", float(P[0][0]), float(P[0][1]), radius * 1.5 * (1.3 - 0.3 * u_b), null, atan2(ey - fy, (ex - fx) * _wide))
			if (bool(p["on"]) if bool(p["rev"]) else grow >= float(p["L"])):
				var th: float = atan2(float(p["vy"]), float(p["vx"]) * _wide)
				var ax: float = float(P[0][0]) if bool(p["rev"]) else ex
				var ay: float = float(P[0][1]) if bool(p["rev"]) else ey
				g.save()
				g.translateXY(px(ax), ay)
				g.rotateRad(th)
				g.set_line_dash([3.0, 5.0])
				g.line_width = 1.4
				g.set_stroke("#ffffff")
				g.global_alpha = 0.6 * a
				g.begin_path()
				g.move_to(radius + 3.0, 0.0)
				g.line_to(radius + 28.0, 0.0)
				g.stroke()
				g.set_line_dash([])
				g.line_width = 2.0
				g.global_alpha = 0.85 * a
				g.begin_path()
				g.move_to(radius + 28.0, -4.0)
				g.line_to(radius + 33.0, 0.0)
				g.line_to(radius + 28.0, 4.0)
				g.stroke()
				g.restore()
			if not bool(p["on"]):
				_draw_circle(gfx, g, float(P[0][0]), float(P[0][1]), int(p["n"]), str(p["c"]), a, 1.0, "s")
				draw_ring.call(float(P[0][0]), float(P[0][1]), float(p["t"]), str(p["c"]))
			else:
				g.global_alpha = 1.0
				_skin_pic(gfx, g, "follow", b.x, b.y, radius * 3.3)
				_skin_pic(gfx, g, "ball", b.x, b.y, radius * 4.0)
		if q_val is Dictionary:
			has_rail = true
			var R_arr: Array = q_val["R"]
			g.set_stroke("#ffffff")
			g.line_width = 1.2
			g.set_line_dash([2.0, 6.0])
			for i in range(1, R_arr.size()):
				var ra: Dictionary = R_arr[i - 1]
				var rz: Dictionary = R_arr[i]
				var pa_x: float = px(float(ra["x"]))
				var pz_x: float = px(float(rz["x"]))
				var dist: float = Vector2(pz_x - pa_x, float(rz["y"]) - float(ra["y"])).length()
				if dist < 1e-4:
					dist = 1.0
				var k_f: float = (radius + 3.0) / dist
				if bool(ra["done"]) or float(rz["t"]) > pre or dist < radius * 2.0 + 8.0:
					continue
				g.global_alpha = 0.45
				g.begin_path()
				g.move_to(pa_x + (pz_x - pa_x) * k_f, float(ra["y"]) + (float(rz["y"]) - float(ra["y"])) * k_f)
				g.line_to(pz_x - (pz_x - pa_x) * k_f, float(rz["y"]) - (float(rz["y"]) - float(ra["y"])) * k_f)
				g.stroke()
			g.set_line_dash([])
			for i in range(R_arr.size() - 1, -1, -1):
				var rn: Dictionary = R_arr[i]
				if bool(rn["done"]) or float(rn["hit"]) >= 0.0 or float(rn["t"]) > pre:
					continue
				var is_bad: bool = bool(rn["bad"])
				var ca: float = clampf((pre - float(rn["t"])) / (pre * 0.35), 0.0, 0.5 if is_bad else 1.0)
				_draw_circle(gfx, g, float(rn["x"]), float(rn["y"]), int(rn["n"]), "#5a6070" if is_bad else str(rn["c"]), ca)
				if not is_bad:
					draw_ring.call(float(rn["x"]), float(rn["y"]), float(rn["t"]), str(rn["c"]))
		if p_val is Dictionary or q_val is Dictionary:
			g.global_alpha = 1.0
			gfx.oval(px(b.x), b.y, 5.4, 5.4, 0.0, ArcadeGfx.P["sun"] if b.fire != 0 else ArcadeGfx.N["cy"])
			gfx.oval(px(b.x), b.y, 3.6, 3.6, 0.0, "#ffffff")
	for pop in osu["pops"]:
		var pa: float = float(pop["a"])
		var u_p: float = pa / 0.7
		var pk: String = str(pop["t"])
		if pk == "hit":
			var k_h: float = clampf(pa / 0.24, 0.0, 1.0)
			if k_h < 1.0:
				_draw_circle(gfx, g, float(pop["x"]), float(pop["y"]), 0, str(pop["c"]), 1.0 - k_h, 1.0 + k_h * 0.45)
		else:
			g.global_alpha = 1.0 - u_p * u_p
			if pk == "miss":
				_skin_pic(gfx, g, "miss", float(pop["x"]) + 12.0, float(pop["y"]) + u_p * u_p * 24.0, 96.0, null, u_p * 0.2)
			else:
				_skin_pic(gfx, g, "100", float(pop["x"]) + 5.0, float(pop["y"]) - u_p * 8.0, 62.0)
	g.global_alpha = 1.0
	var combo_val: int = int(osu.get("combo", 0))
	_wide = 1.0
	if combo_val > 0:
		var combo_str: String = "%dx" % combo_val
		var ch: float = 22.0
		var cx: float = 36.0
		for i in range(combo_str.length()):
			var d_ch: String = combo_str[i]
			var tex: Texture2D = gfx.get_img("osu-c" + d_ch)
			var cw: float = ch * float(tex.get_width()) / float(tex.get_height()) if (tex != null and tex.get_height() > 0) else 12.0
			_skin_pic(gfx, g, "c" + d_ch, cx + cw * 0.5, 212.0, cw)
			cx += cw * 0.86
	g.restore()
	g.global_alpha = 1.0
	g.solid = true
	if spread:
		r.field_on()
	var ot: float = float(osu.get("t", 0.0))
	if ot < 2.4:
		r.tell("MAP GENEREE EN 4 S (COPIEE SUR SOTARKS)", "#ff66ab")
	elif has_buzz:
		r.tell("BZZZZZZZZZZZ", "#ff66ab")
	elif has_rev:
		r.tell("REVERSE SLIDER : ELLE REVIENT SUR TOI !", "#ff66ab")
	elif ot < 14.0 and has_rail:
		r.tell("ESPACE QUAND LE CERCLE SE FERME", "#ff66ab")

var pointer_seen: float = -1.0 # when the built pointer was last whole: it comes apart from there

func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	if not rx.is_empty():
		pointer_seen = now
		_draw_rx(s, gfx, g)
		return
	if now >= pointer_seen and now < pointer_seen + BuiltCursor.BREAK and pointer_seen >= 0.0:
		_draw_pointer(s, gfx, g, minf(0.99, 1.0 - (now - pointer_seen) / BuiltCursor.BREAK))
		g.global_alpha = 1.0
	var res: Dictionary = mods.get("res", {})
	if not res.is_empty() and s.intro <= 0.0 and not s.over and s.pause_left <= 0.0:
		var rt: float = float(res["t"])
		g.global_alpha = clampf(minf(rt * 3.0, (3.0 - rt) * 8.0), 0.0, 1.0)
		gfx.mid(str(res["g"]), 200.0, 74.0, str(res["c"]), 7.0, "#000000")
		gfx.mid("%.1f %%   COMBO %d" % [float(res["acc"]) * 100.0, int(res["max"])], 200.0, 114.0, "#ffffff", 1.0, "#000000")
		var pv: int = int(res["pv"])
		gfx.mid("-%d PV" % pv if pv > 0 else "MEME RELAX A PITIE DE TOI", 200.0, 125.0, ArcadeGfx.P["ok"] if pv > 0 else "#ff3b4f", 2.0 if pv > 0 else 1.0, "#000000")
		g.global_alpha = 1.0

# RELAX is drawn on the screen, not on the widened field: there its circles were ovals and its texts too fat.
func wide() -> bool:
	return false

# Where the mouse really is on the screen: the circles of RELAX are aimed at there.
static func aim_at(s: OverdriveFight) -> Vector2:
	return s.cur_pos if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(s.cur_pos.x), s.cur_pos.y)

func _draw_pointer(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, k: float) -> void:
	BuiltCursor.draw(gfx, g, gfx.get_img("osu-cursor"), aim_at(s).x, s.cur_pos.y, 72.0 * CURSOR_SCALE, k)

func _draw_rx(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D) -> void:
	var c: float = float(rx.get("c", 0.0))
	_wide = 1.0
	radius = BIG
	var ar: float = 10.0
	var pre: float = 1.2 - 0.15 * (ar - 5.0)
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	g.global_alpha = 0.8 * clampf(float(rx["t"]) * 4.0, 0.0, 1.0)
	gfx.rect(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0, "#05040b")
	g.global_alpha = 1.0
	var N_arr: Array = rx["N"]
	var vis: Array = []
	for i in range(int(rx["i"]), N_arr.size()):
		if float(N_arr[i]["T"]) >= c + pre:
			break
		vis.append(N_arr[i])
	for i in range(vis.size() - 1, -1, -1):
		var n: Dictionary = vis[i]
		var nT: float = float(n["T"])
		var a: float = clampf((pre - (nT - c)) / (pre * 0.4) if (nT - c < pre) else 0.0, 0.0, 1.0)
		if n.has("P") and c < float(n["z"]):
			_draw_body(g, n, float(n["L"]), a)
			if int(n["times"]) > 1:
				var P: Array = n["P"]
				var pz: Array = P[P.size() - 1]
				var pw: Array = P[P.size() - 2]
				g.global_alpha = a
				_skin_pic(gfx, g, "arrow", float(pz[0]), float(pz[1]), radius * 1.5, null, atan2(float(pw[1]) - float(pz[1]), float(pw[0]) - float(pz[0])))
			if c >= nT:
				var times: int = int(n["times"])
				var u: float = clampf((c - nT) / maxf(1e-4, float(n["z"]) - nT), 0.0, 1.0) * float(times)
				var frac: float = (1.0 - fposmod(u, 1.0)) if (int(floor(u)) % 2 == 1) else (float(times % 2) if u >= float(times) else fposmod(u, 1.0))
				var bpos: Vector2 = _at_path(n, float(n["L"]) * frac)
				g.global_alpha = 1.0
				_skin_pic(gfx, g, "follow", bpos.x, bpos.y, radius * 3.3)
				_skin_pic(gfx, g, "ball", bpos.x, bpos.y, radius * 3.0)
		if int(n["got"]) >= 0:
			continue
		_draw_circle(gfx, g, float(n["x"]), float(n["y"]), int(n["n"]), str(n["c"]), a, 1.0, "s" if n.has("P") else "")
		var rt: float = nT - c
		if rt > 0.0:
			g.global_alpha = a * 0.95
			_skin_pic(gfx, g, "ring", float(n["x"]), float(n["y"]), radius * 2.0 * (1.0 + 3.0 * rt / pre), str(n["c"]))
	for p in rx["pops"]:
		var pa: float = float(p["a"])
		var u_p: float = pa / 0.6
		var pk: String = str(p["t"])
		if pk == "hit":
			var k_h: float = clampf(pa / 0.2, 0.0, 1.0)
			if k_h < 1.0:
				_draw_circle(gfx, g, float(p["x"]), float(p["y"]), 0, str(p["c"]), 1.0 - k_h, 1.0 + k_h * 0.45)
		else:
			g.global_alpha = 1.0 - u_p * u_p
			_skin_pic(gfx, g, pk, float(p["x"]), float(p["y"]) + (u_p * u_p * 14.0 if pk == "miss" else -u_p * 8.0), 60.0 if pk == "miss" else 44.0)
	var built: float = float(rx["t"]) / BuiltCursor.BUILD
	var trail: Array = rx["trail"] if built >= 1.0 else []
	for i in range(0, trail.size(), 3):
		var tp: Vector2 = trail[i]
		g.global_alpha = 0.5 * (1.0 - float(i) / 40.0)
		_skin_pic(gfx, g, "trail", tp.x, tp.y, 72.0 * CURSOR_SCALE)
	g.global_alpha = 1.0
	_draw_pointer(s, gfx, g, built)
	if built < 1.0:
		gfx.mid("SOURIS EN CONSTRUCTION", clampf(aim_at(s).x, 70.0, 330.0), s.cur_pos.y + (36.0 if s.cur_pos.y < 200.0 else -44.0), "#ff66ab", 1.0, "#000000")
	var done_cnt: int = 0
	for n in N_arr:
		if int(n["got"]) >= 0:
			done_cnt += 1
	var pct: float = 100.0 * float(rx["sum"]) / float(300 * done_cnt) if done_cnt > 0 else 100.0
	gfx.right("%.1f %%" % pct, 390.0, 52.0, "#ffffff", 2.0)
	gfx.draw_text("RX", 10.0, 52.0, "#7fb8ff", 2.0)
	gfx.draw_text("AR %.1f" % ar, 10.0, 66.0, "#8f96b8")
	if int(rx["combo"]) > 0:
		gfx.draw_text("%dx" % int(rx["combo"]), 10.0, 212.0, "#ffffff", 3.0)
	gfx.rect(-ArcadeGfx.SIDE, 243.0, ArcadeGfx.WW * clampf(c / OUT, 0.0, 1.0), 3.0, "#ff66ab")
	if not N_arr.is_empty():
		var w_t: float = float(N_arr[0]["T"]) - 0.35 - c
		if w_t > 0.0:
			g.global_alpha = clampf(w_t * 4.0, 0.0, 1.0)
			gfx.mid("MONTRE-MOI TON AIM !", 200.0, 116.0, "#ff66ab", 3.0, "#000000")
			gfx.mid("RELAX : VISE A LA SOURIS, NE CLIQUE PAS", 200.0, 142.0, "#ffffff", 1.0, "#000000")
			gfx.mid("TOP DIFF, AR 10", 200.0, 154.0, "#c38bff", 1.0, "#000000")
	g.restore()
	g.global_alpha = 1.0

func stop(_s: OverdriveFight) -> void:
	pass

func clear(s: OverdriveFight) -> void:
	osu.clear()
	rx.clear()
	mods.clear()
	radius = R_NORMAL
	for b in s.balls:
		b.meta.erase("mapper_path")
		b.meta.erase("mapper_rail")
		b.meta.erase("mapper_way")
		b.meta.erase("mapper_sync")
		b.meta.erase("mapper_easy")
