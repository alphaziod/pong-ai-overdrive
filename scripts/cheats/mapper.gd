class_name MapperCheat
extends BossCheat

# Direct port of MORE.mapper (MAP GENEREE) from reference-2/maquette-arcade/modeles.js:255-430.
# Follows [Endless Fear] beatmap clock: 3 tempo gears, jump circles, its own sliders,
# reverse sliders with a head to click, combo counter, and 10.9s Relax (RX) aim event with mercy(15 PV).

const GREAT_TABLE: Array[float] = [0.06, 0.056, 0.053, 0.05, 0.047, 0.045, 0.043]
const WILD: float = 0.24
const R_NORMAL: float = 17.0
# RELAX is the real map on the whole screen: one scale for the places, the circles and the sliders, so nothing is out of shape.
const OSU: float = 0.56
static var BIG: float = 36.48 * OSU
const OSU_X: float = 200.0 - 256.0 * OSU
const OSU_Y: float = 128.0 - 192.0 * OSU
# Intentional (owner, 2026-12-26): in this fight the ball IS the osu! cursor, and the cursor of RELAX keeps the very same size.
# The bright core is 26.2 % of the picture: 10.8 px wide, like the ball.
const CURSOR_W: float = 10.8 / 0.262
# Intentional (owner, 2026-12-26): in RELAX it is the size he plays with in lazer, 0.35. The picture is 250 px, on a screen of 1.6 px per osu! px.
const RX_CURSOR_W: float = 250.0 / 1.6 * 0.35 * OSU
const GEARS: Array[float] = [3.0, 2.5, 2.0]
# The map being played (MapPack.info). These are the values of Make a Move, use_map() puts the ones of another map.
static var B: float = 0.296237780191567
static var G: float = 3.422
static var LAG: float = 0.027
static var FROM: float = 9.336
static var LEN: float = 40.288338
static var CUE: float = 30.675
static var KIAI: float = 30.6
static var KIAI_END: float = 49.0
static var SLOW: float = 364.0 / (3.0 * B)
# Intentional (owner, 2026-12-27: "basse slut et ez, make a move est bien plus dure"): a slower song keeps its beat, but its ball runs like Make a Move.
static var PACE: float = 1.0
static var AR: float = 9.5
static var CS: float = 4.0
static var OD: float = 8.0
static var DIFF: String = "TOP DIFF"
const REST: int = 3
# Intentional (owner, 2026-12-26): the head of a reverse slider is clicked like a circle, and that decides how the ball comes back.
# 300: the ball as it should be. 100: a hard shot. MISS: a huge one, and it burns (2 PV). Same path each time, shown by the arrow.
const MINE: Array[float] = [1.0, 1.26, 1.62]
# Intentional (owner): his own sliders shoot a little less hard than the 100 of a reverse (1.3), by level. The arrow shows the path during the whole ride.
# Intentional (owner, 2026-12-26): his shots get harder during the whole fight, up to LONG_RUN exchanges, and each map has its own top.
# AIR: seconds from his shot to the player, at the start and at the top. TELL: how long the arrow is seen before the shot, once he is hot;
# 0 = from the start of the attack. The two together never go under 0.42 s, his rule.
const LONG_RUN: float = 12.0 # 20, then 17: the same top, but the start was too simple for too long
static var AIR: Array[float] = [0.44, 0.3]
static var TELL: float = 0.0
static var TRUE_NOTES: bool = false
static var SHOTS: Array = [] # ms: the sliders of the map that shoot, chosen by the owner
# Intentional (owner, Step 2): reverse slider heads use the same 300 window as circles (no hidden 0.7x penalty).
const HEAD_OD: float = 1.0
const MINE_COL: Array[String] = ["#ffffff", "#ff9a3d", "#ff3b4f"]
static var RX0: float = 29.376
static var OUT: float = 20.0 # Intentional (owner): the whole drop, down to the last circle
const SKIN_COLS: Array[String] = ["#e4cfa0", "#b99bf6", "#87dcaa", "#fface5"]
const SKIN_BORDER: String = "#5a6984"
const SOFT: String = "#a4a9b8" # the white parts of the skin, under the level that makes a halo
static var _data: Dictionary = {}
# Intentional (owner, 2026-12-26): a map is played as it is written, Make a Move too. Half beats at every level, each slider at its own size
# and its own speed, and a long one only where the map has a long one. He attacks with the runs of the map. The wave stays, in Make a Move only.
const TRUE_K: float = 0.62 # from the pixels of osu! to the field
const LONG_PX: float = 100.0
const CHAIN: Array[int] = [3, 4, 4, 5, 5]

var radius: float = R_NORMAL
var osu: Dictionary = {}
var rx: Dictionary = {}
var mods: Dictionary = {}
var force: Variant = null # null, true, false, "rx"
var only: String = "" # optional slider family name for tests

static func forget_map() -> void:
	_data = {}

static func use_map(m: Dictionary) -> void:
	_data = {}
	B = float(m["beat"])
	G = float(m["g"])
	LAG = float(m["lag"])
	FROM = float(m["from"])
	LEN = float(m["end"]) - FROM if m["key"] != "make-a-move" else 40.288338
	CUE = float(m["drop"])
	KIAI = float(m["kiai"])
	KIAI_END = float(m["kiai_end"])
	PACE = float(m.get("pace", 1.0))
	SLOW = 364.0 * PACE / (3.0 * B)
	RX0 = float(m["rx"])
	OUT = float(m["out"])
	AR = clampf(float(m["ar"]), 5.0, 10.5)
	CS = clampf(float(m["cs"]), 2.0, 7.0)
	OD = clampf(float(m.get("od", 8.0)), 2.0, 10.0)
	BIG = (54.4 - 4.48 * CS) * OSU
	AIR.assign(m["air"])
	TELL = float(m["tell"])
	SHOTS = m.get("shots", [])
	TRUE_NOTES = m["key"] == "im-addicted" # Intentional (owner): Make a Move mode (real JUMPS, reverses, phrases) is the default; only im-addicted used TRUE_NOTES
	DIFF = "TOP DIFF" if m["key"] == "make-a-move" else str(m["diff"]).to_upper().left(28)

static func _ensure_data() -> void:
	if not _data.is_empty():
		return
	var txt: String = FileAccess.get_file_as_string("res://assets/data/mapper_data.json")
	if not txt.is_empty():
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			_data = parsed
	if not MapPack.bundled() and MapPack.ready(): # the map comes from the .osz of the player
		_data.merge(MapPack.data(), true)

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
const REVERSE: Array[float] = [0.05, 0.07, 0.09, 0.1, 0.11] # rare, like in the maps
# Intentional (owner, 2026-12-26): "good but not winnable". A perfect series sends him a ball he may well let through, each 100 in it makes the ball
# easier for him, a miss gives it to him. A series without a miss never goes straight to his paddle: he always has to move for it.
const GIVES: Array[float] = [0.45, 0.43, 0.41, 0.39, 0.37] # how often a perfect series beats him, by level. Measured in the game: 45 % then 40 %, his numbers, on every map
const HUNDREDS: Array[float] = [0.27, 0.15, 0.06] # how often he lets it through with 1, 2, 3 hundreds or more
const AWAY: Array[float] = [70.0, 52.0, 38.0] # and how far from his paddle it lands

var turns: int = 0 # exchanges since the beginning of the fight
var map_from: int = 0 # and at the beginning of this map: the second one of a match has its own climb for his shots
var called: int = 0 # the last step he shouted
var spread_last: bool = false # the last run had circles to push apart
var heat: int = 0

func new_fight() -> void: # a lost heart does not calm him down, a new boss does
	turns = 0
	map_from = 0
	heat = 0
	called = 0

func _heat_up(s: OverdriveFight) -> void:
	var h: int = s.level()
	if s.ai_id == "mapper":
		h = mini(4, 1 + turns / 2 + (1 if s.get_rank() > 2 else 0)) # one step higher from the first ball (owner, 2026-12-26)
		if s.rage:
			h = maxi(h, 3)
	if s.ai_id == "mapper" and turns in [8, int(LONG_RUN)] and turns != called: # past his last step he still grows
		called = turns
		s.emit_word("DIFF : 8 ETOILES" if turns < int(LONG_RUN) else "DIFF : 9 ETOILES", "#ff3b4f", 3.0, 96.0)
		s.shake = maxf(s.shake, 0.45)
	if h <= heat and s.ai_id == "mapper":
		return
	heat = h
	if s.ai_id == "mapper" and turns > 0:
		s.emit_word(DIFFS[heat], "#ff66ab", 3.0, 96.0)
		s.shake = maxf(s.shake, 0.35)

# 0 to 1: how far his shots have grown. Never goes down, like his difficulty.
func grow(s: OverdriveFight) -> float:
	return clampf(maxf(float(turns - map_from) / LONG_RUN, float(heat) * 0.1 + (0.1 if s.rage else 0.0)), 0.0, 1.0)

# How much faster than v he shoots from there. Same path: only the speed changes.
# far: how many pixels the player has to run. Intentional (owner, 2026-12-26: "my diff sends horrible balls"): on his map, a ball that crosses
# the whole field leaves up to FAR_AIR seconds more. One out of four did, in 0.27 s.
const FAR_AIR: float = 0.09
func _power(s: OverdriveFight, x: float, v: float, far: float = 0.0) -> float:
	var more: float = FAR_AIR * clampf((far - 70.0) / 90.0, 0.0, 1.0) if MapPack.current == "im-addicted" else 0.0
	return minf(950.0, (x - 24.0) / (lerpf(AIR[0], AIR[1], grow(s)) + more)) / v

# The arrow of his shot is on the screen. Slow curved sliders (e.g. fuego) can feint by revealing the exit arrow late (still >= 0.58s with air).
func _told(s: OverdriveFight, p: Dictionary, c: float) -> bool:
	if p.has("feint"):
		return float(p["T1"]) - c < float(p["feint"])
	return TELL <= 0.0 or grow(s) < 0.4 or float(p["T1"]) - c < TELL

func rank(s: OverdriveFight) -> int:
	return maxi(RANKS[heat], s.get_rank() if s.ai_id == "mapper" else 0)

func get_gear() -> int:
	return maxi(int(osu.get("gear", 0)), GEAR_MIN[heat])

func is_rx_active() -> bool:
	return not rx.is_empty()

func _tape_t() -> float:
	return float(mods["tape"]["t"]) if mods.has("tape") else -1.0

func great(s: OverdriveFight) -> float:
	return GREAT_TABLE[mini(6, rank(s))]

func late(s: OverdriveFight) -> float:
	return great(s) + 0.05

func early(s: OverdriveFight) -> float:
	return great(s) + 0.07

func top_speed(s: OverdriveFight, more: int = 0) -> float:
	var idx: int = mini(2, get_gear() + more)
	return minf(615.0, 364.0 * PACE / (GEARS[idx] * B))

# Intentional (owner, 2026-12-26: "we lost the satisfaction, the fluid and fast exchanges, it lacks mashing"): the series of the player and the shot
# that ends it go at one speed, but a high one. A constant speed must never mean a slow one: that made every jump short and soft.
const RUSH: Array[float] = [1.25, 1.35]
func rush(s: OverdriveFight) -> float:
	return minf(700.0, top_speed(s) * lerpf(RUSH[0], RUSH[1], grow(s)))

func tempo(s: OverdriveFight, v: float, more: int = 0) -> float:
	return clampf(v, SLOW, top_speed(s, more))

func spit(s: OverdriveFight) -> float:
	return minf(520.0, top_speed(s))

func room_time(_s: OverdriveFight) -> float:
	return maxf(B * 1.5 / PACE, 0.44)

func exit_speed(s: OverdriveFight, x: float) -> float:
	var t: float = room_time(s)
	var limit_v: float = spit(s) * 1.04
	while (x - 24.0) / t > limit_v:
		t += B * 0.5
	return (x - 24.0) / t

func pre_time(s: OverdriveFight) -> float:
	return 1.2 - 0.15 * (3.0 + float(rank(s)) * 0.3)

func clock_time(s: OverdriveFight) -> float:
	return s.song_clock(osu, "move", CUE)

func turn_time(c: float) -> float:
	if c < FROM:
		return c
	return FROM + fposmod(c - FROM, LEN)

static func fold_y(y: float, vy: float, t: float) -> float:
	var u: float = fposmod(y + vy * t - 50.0, 384.0)
	return 50.0 + (384.0 - u if u > 192.0 else u)

# The beat and its origin in the current lap, including tempo changes in the chart.
func _grid(t: float) -> Vector2:
	var here := turn_time(t)
	var points: Array = _data.get("TEMPOS", [])
	if points.is_empty():
		return Vector2(G, B)
	var active: Vector2 = points.front()
	for point: Vector2 in points:
		if point.x + LAG > here + 0.00001:
			break
		active = point
	return Vector2(active.x + LAG + t - here, active.y)

func next_beat(t: float, d: float = B * 0.5) -> float:
	if _data.get("TEMPOS", []).is_empty():
		return G + ceilf((t - G) / d - 0.001) * d
	var grid := _grid(t)
	var step := grid.y * d / B
	var snapped := grid.x + ceilf((t - grid.x) / step - 0.001) * step
	var next_grid := _grid(snapped)
	return next_grid.x if next_grid.x > t and next_grid.x <= snapped else snapped

func file_time(ms: float) -> float:
	return ms / 1000.0 + LAG - RX0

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
	return s.rng.next() < p + 0.25

func _notes(a: float, z: float, easy: bool = false) -> Array[float]:
	_ensure_data()
	var out: Array[float] = []
	var move_n: Array = _data.get("MOVE", {}).get("n", [])
	var k: int = maxi(0, int(floor((a - FROM) / LEN)))
	for q in [k, k + 1]:
		for nv in move_n:
			var base_t: float = float(nv) / 1000.0 + LAG
			if base_t > FROM + LEN - 0.02 or (q > 0 and base_t < FROM - 0.02): # the loop wraps [FROM, FROM+LEN) cleanly
				continue
			var t: float = base_t + float(q) * LEN
			if t < a or t > z:
				continue
			if easy:
				var grid := _grid(base_t)
				var f := (base_t - grid.x) / grid.y
				if absf(f - roundf(f)) >= 0.05:
					continue
			out.append(t)
	return out

# Intentional (owner, 2026-12-26): the map is adapted to the game. The raw notes of a map, with their holes and long sliders, could not be played
# in a match. A series starts on a strong beat, all its gaps are half beats, and it never waits. TRUE_NOTES (his own map): never an overmap either,
# the series stops where the map has no note.
# Intentional (owner): where the map goes quiet (the slow part of Make a Move), nothing is added: no note of the map within a beat, before or after.
func _break_at(c: float) -> Dictionary:
	_ensure_data()
	var tc: float = turn_time(c)
	var breaks: Array = _data.get("BREAKS", [])
	if breaks.is_empty(): # bundled map without parsed Events: detect real gaps >= 1.8 s
		var ns: Array = _data.get("MOVE", {}).get("n", [])
		for i in range(1, ns.size()):
			if float(ns[i]) - float(ns[i - 1]) >= 1800.0:
				breaks.append([float(ns[i - 1]) + 200.0, float(ns[i]) - 200.0])
		_data["BREAKS"] = breaks
	for br in breaks:
		var a: float = float(br[0]) / 1000.0 + LAG
		var z: float = float(br[1]) / 1000.0 + LAG
		if tc >= a and tc <= z and z - a >= 1.2:
			return {"from": a, "to": z, "left": z - tc, "u": (tc - a) / (z - a)}
	return {}

func _calm(t: float) -> bool:
	if not _break_at(t).is_empty():
		return true
	var bpm: float = float(MapPack.info().get("bpm", 202.5))
	var near_seam: bool = turn_time(t) >= FROM + LEN - 1.05
	var win: float = maxf(B, 60.0 / maxf(1.0, bpm)) * (3.2 if near_seam else 1.05)
	var k: int = maxi(0, int(floor((t - win - FROM) / LEN)))
	var has_before: bool = false
	var has_after: bool = false
	for q in [k, k + 1]:
		var shift: float = float(q) * LEN
		for row in _data.get("MOVE_RX", []):
			var s0: float = float(row[0]) / 1000.0 + LAG
			if s0 > FROM + LEN - 0.02 or (q > 0 and s0 < FROM - 0.02):
				continue
			var a: float = s0 + shift
			if a > t + win:
				break
			var z: float = (float(row[4]) / 1000.0 + LAG + shift) if row.size() >= 7 else a
			if z >= t - win and a <= t:
				has_before = true
			if a <= t + win and z >= t:
				has_after = true
			if has_before and has_after:
				return false
	return true

func _sound_at(t: float) -> bool:
	_ensure_data()
	var tol: float = 0.022
	var k: int = maxi(0, int(floor((t - tol - FROM) / LEN)))
	for q in [k, k + 1]:
		var shift: float = float(q) * LEN
		for row in _data.get("MOVE_RX", []):
			var s0: float = float(row[0]) / 1000.0 + LAG
			if s0 > FROM + LEN - 0.02 or (q > 0 and s0 < FROM - 0.02):
				continue
			var a: float = s0 + shift
			if a > t + tol:
				break
			if absf(a - t) <= tol:
				return true
			if row.size() >= 7:
				var z: float = float(row[4]) / 1000.0 + LAG + shift
				if z < t - tol:
					continue
				var times: int = maxi(1, int(row[5]))
				for e in range(1, times + 1):
					if absf(lerpf(a, z, float(e) / float(times)) - t) <= tol:
						return true
	return false

func _series(lo: float, most: int) -> Array[float]:
	var strict: bool = not TRUE_NOTES and MapPack.current != "make-a-move"
	var best: Array[float] = []
	for late in range(2 if (TRUE_NOTES or strict) else 1):
		var first: float = next_beat(lo, B) + B * float(late)
		var out: Array[float] = []
		var empty_run: int = 0
		for i in range(most):
			var t: float = first + B * 0.5 * float(i)
			if i > 0 and not _data.get("TEMPOS", []).is_empty():
				t = next_beat(out[-1] + 0.002)
			if strict:
				var snd: bool = _sound_at(t)
				if not snd:
					if i == 0 or _calm(t):
						break
					empty_run += 1
					if empty_run >= 2:
						break
				else:
					empty_run = 0
			elif _notes(t - 0.012, t + 0.012).is_empty() and (TRUE_NOTES or _calm(t)):
				break
			out.append(t)
		if strict: # never finish a series with a shot on silence
			while not out.is_empty() and not _sound_at(out[-1]):
				out.pop_back()
		if out.size() > best.size() + (1 if late > 0 else 0): # one beat later only if it is worth the wait
			best = out
	if TRUE_NOTES and best.size() < 3: # active 1/1 passages (sliders on each beat) still give a series unless the song is truly calm
		var first: float = next_beat(lo, B)
		var out: Array[float] = []
		for i in range(most):
			var t: float = first + B * 0.5 * float(i)
			if _notes(t - 0.012, t + 0.012).is_empty() and _calm(t):
				break
			out.append(t)
		if out.size() > best.size():
			best = out
	return best

func _run(s: OverdriveFight, lo: float, most: int, least: int, speed: float = 0.0) -> Dictionary:
	var L: Array[float] = _series(lo, most)
	if L.size() < least:
		return {}
	var Q: Array = _true_shape(L) if TRUE_NOTES else _shape(s, L)
	if speed > 0.0: # the player: circles on Make a Move; on pack maps, native 1/4 jump sliders + 1/4 bursts as jump sliders
		var allow_js: bool = TRUE_NOTES or MapPack.current != "make-a-move"
		var min_js: float = (0.14 if not TRUE_NOTES and MapPack.current != "make-a-move" else 0.18) * B
		for i in range(Q.size()):
			var q: Array = Q[i]
			if q.size() > 2 and (not allow_js or float(q[2]["for"]) < min_js or float(q[2]["for"]) > 0.31 * B or int(q[2]["times"]) != 1):
				q.resize(2)
			# Intentional (owner, 2026-12-27): on pack maps, 1/4 bursts on the player's turn become crisp 1/4 jump sliders.
			if not TRUE_NOTES and MapPack.current != "make-a-move" and q.size() == 2 and not _notes(L[i] + B * 0.2, L[i] + B * 0.3).is_empty():
				var p0 := Vector2(float(q[0]), float(q[1]))
				var aim := Vector2.RIGHT
				if i + 1 < Q.size():
					var d1 := Vector2(float(Q[i + 1][0]) - p0.x, float(Q[i + 1][1]) - p0.y)
					if d1.length() > 1.0: aim = d1.normalized()
				elif i > 0:
					var d0 := Vector2(p0.x - float(Q[i - 1][0]), p0.y - float(Q[i - 1][1]))
					if d0.length() > 1.0: aim = d0.normalized()
				var tip := p0 + aim * 18.0
				q.append({"P": [[p0.x, p0.y, 0.0], [tip.x, tip.y, 18.0]], "L": 18.0, "for": B * 0.25, "times": 1, "raw": 28.0})
		_even(Q, L, speed)
	_apart(s, L, Q)
	return {"L": L, "Q": Q}

# The notes that would lie on another one while both are seen are moved aside, as little as possible.
func _apart(s: OverdriveFight, L: Array[float], Q: Array) -> void:
	var see: float = pre_time(s)
	var wide: float = PongArenaRenderer.WIDE
	var objs: Array = Q.map(func(o: Array) -> Array: return o[2]["P"].map(func(q: Array) -> Vector2: return Vector2(float(q[0]) * wide, float(q[1]))) if o.size() > 2 else [Vector2(float(o[0]) * wide, float(o[1]))])
	var ends: Array = range(L.size()).map(func(k: int) -> float: return L[k] + (float(Q[k][2]["for"]) if Q[k].size() > 2 else 0.0))
	var moves: Array[Vector2] = _spread(objs, L, ends, see, R_NORMAL, R_NORMAL * 1.5, Rect2(104.0 * wide, 66.0, 222.0 * wide, 142.0))
	spread_last = moves.any(func(v: Vector2) -> bool: return v.length() > 0.01)
	for k in range(Q.size()):
		Q[k][0] = float(Q[k][0]) + moves[k].x / wide
		Q[k][1] = float(Q[k][1]) + moves[k].y
		if Q[k].size() > 2:
			for pt in Q[k][2]["P"]:
				pt[0] = float(pt[0]) + moves[k].x / wide
				pt[1] = float(pt[1]) + moves[k].y

# Intentional (owner, 2026-12-26): his map is respected. What the player taps is the notes of this very moment at their very place, never a jump
# taken from somewhere else. A slider that is over before the next note is drawn as a slider, a longer one keeps its head only.
func _true_shape(L: Array[float]) -> Array:
	var flat: Array = []
	var slides: Dictionary = {}
	for i in range(L.size()):
		var ms: float = (turn_time(L[i]) - LAG) * 1000.0
		var near: Array = []
		for row in _data["MOVE_RX"]:
			if near.is_empty() or absf(float(row[0]) - ms) < absf(float(near[0]) - ms):
				near = row
		var on_note: bool = absf(float(near[0]) - ms) <= 40.0
		if not on_note and near.size() >= 7 and ms > float(near[0]):
			flat.append(near[6][-2])
			flat.append(near[6][-1])
		else:
			flat.append(near[1])
			flat.append(near[2])
		if on_note and near.size() >= 7 and float(near[4]) - float(near[0]) < B * 500.0:
			slides[i] = [float(near[4]) - float(near[0]), int(near[5]), near[6]]
	return _place(flat, 0, L.size(), slides)

# Intentional (owner): the jumps are the ones of the map (Endless Fear by Sotarks), never a pattern of ours: only moved and
# brought to the size of the field, all in one piece. At their moment of the song they are the very same ones.
func _shape(s: OverdriveFight, times: Array[float]) -> Array:
	_ensure_data()
	var n: int = times.size()
	var here: float = (turn_time(times[0]) - LAG) * 1000.0
	var half: bool = n > 1 and times[1] - times[0] < B * 0.75
	var all: Array = []
	for run in _data.get("JUMPS", []):
		var count: int = run[1].size() / 2
		for k in range(0, count - n + 1, 2):
			var own: bool = half and absf(float(run[0]) + float(k) * B * 500.0 - here) < 15.0
			var out: Array = _place(run[1], k, n, run[2] if run.size() > 2 else {})
			if own:
				return out
			if not out.is_empty():
				all.append(out)
	if all.is_empty(): # a map with few jumps: notes that follow each other in it, still never ours
		var at: Array = _data.get("MOVE_AT", [])
		for k in range(0, at.size() / 2 - n + 1, 5):
			all.append(_place(at, k, n))
	var pick: int = s.rng.next_int(all.size())
	if pick == int(osu.get("jump", -1)): # not twice the same in a row
		pick = (pick + 1) % all.size()
	osu["jump"] = pick
	return all[pick]

static func _place(at: Array, from: int, n: int, slides: Dictionary = {}, fastest: float = 1e9) -> Array:
	var box := Rect2(float(at[from * 2]), float(at[from * 2 + 1]), 0.0, 0.0)
	for i in range(from, from + n):
		box = box.expand(Vector2(float(at[i * 2]), float(at[i * 2 + 1])))
		if slides.has(i): # the whole slider stays on the field, not only its head
			for j in range(0, slides[i][2].size(), 2):
				box = box.expand(Vector2(float(slides[i][2][j]), float(slides[i][2][j + 1])))
	var k: float = minf(0.85, minf(210.0 / maxf(1.0, box.size.x), 134.0 / maxf(1.0, box.size.y)))
	for i in slides: # a ball that crosses the field in a blink cannot be read: the run is made smaller, all in one piece
		if i >= from and i < from + n:
			var way: float = 0.0
			for j in range(2, slides[i][2].size(), 2):
				way += Vector2(float(slides[i][2][j]) - float(slides[i][2][j - 2]), float(slides[i][2][j + 1]) - float(slides[i][2][j - 1])).length()
			k = minf(k, fastest * float(slides[i][0]) / 1000.0 / maxf(1.0, way * float(slides[i][1])))
	var mid: Vector2 = box.get_center()
	var out: Array = []
	for i in range(from, from + n):
		out.append([214.0 + (float(at[i * 2]) - mid.x) * k / PongArenaRenderer.WIDE, 136.0 + (float(at[i * 2 + 1]) - mid.y) * k])
		if slides.has(i): # a jump slider: its own shape, at the scale of the run
			var P: Array = []
			var length: float = 0.0
			var flat: Array = slides[i][2]
			for j in range(0, flat.size(), 2):
				var q := Vector2(214.0 + (float(flat[j]) - mid.x) * k / PongArenaRenderer.WIDE, 136.0 + (float(flat[j + 1]) - mid.y) * k)
				if not P.is_empty():
					length += Vector2((q.x - float(P[-1][0])) * PongArenaRenderer.WIDE, q.y - float(P[-1][1])).length()
				P.append([q.x, q.y, length])
			out[-1].append({"P": P, "L": length, "raw": length / maxf(1e-6, k), "for": float(slides[i][0]) / 1000.0, "times": int(slides[i][1])})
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

# Intentional (owner, 2026-12-26): only the real sliders of the map being played, the one it plays at that moment of the song.
# The wave is the only extra shape, and only on the map of Sotarks.
const WAVE_ONE_IN: int = 6

func _wave() -> Array:
	_ensure_data()
	return _data["FORMS"]["wave"]

# The slider the map has at this moment, long enough to be an attack by itself. For a reverse: one of its own long reverses.
func _own_slider(T0: float, rev: bool) -> Array:
	_ensure_data()
	var at_ms: float = (turn_time(T0) - LAG) * 1000.0
	var best: Array = []
	var near: float = 1e12 if rev or only == "map" else 25.0
	if rev and TRUE_NOTES and force == null: # on his map, a reverse only where he put one
		near = B * 1500.0
	var has_rev: bool = rev and _data["MOVE"]["s"].any(func(h: Array) -> bool: return int(h[4]) > 1 and float(h[2]) >= LONG_PX)
	for h in _data["MOVE"]["s"]: # a map without any long reverse: one of its long sliders, there and back (never tiny buzz sliders)
		if (int(h[4]) > 1) != has_rev or float(h[2]) < LONG_PX:
			continue
		if absf(float(h[0]) - at_ms) < near:
			near = absf(float(h[0]) - at_ms)
			best = h
	return best

# Intentional (owner, 2026-12-26): between the combos the boss finds a way to shoot with the sliders of the map. He plays a phrase, its own notes at
# their own time, and the ball leaves the way the last slider ends, only when that angle is good: it can be read. Two or three sliders at the most,
# one alone when nothing better works. SHOTS are the sliders the owner chose himself. Only for his attacks: the player clicks the regular series.
const PHRASE: int = 5
const PHRASE_FAR: int = 8 # Intentional (owner, 2026-12-26): a combo goes on up to the next real slider of the map rather than end on a circle
const PHRASE_SLIDERS: int = 3
const PHRASE_SPEED: float = 800.0 # the fastest the ball goes along a slider
func _fastest(s: OverdriveFight) -> float: # and never much faster than the shot that follows: it would brake when it leaves
	return minf(PHRASE_SPEED, 226.0 * PongArenaRenderer.WIDE * 1.15 / lerpf(AIR[0], AIR[1], grow(s)))
const PHRASE_OFF: float = 0.3 # radians between the end of the slider and the shot
# Intentional (owner, 2026-12-26): what respects the map most always wins. A pattern may be mirrored or turned, whole, so that its last slider ends toward
# a side: his when the boss shoots, the boss's when the player taps it. Only when that is not enough does the last slider turn alone, around its head.
# [the whole pattern, the last slider alone], radians, from the most faithful to the least.
const BENDS: Array = [[0.0, 0.0], [0.17, 0.0], [-0.17, 0.0], [0.35, 0.0], [-0.35, 0.0], [0.52, 0.0], [-0.52, 0.0], [0.0, 0.17], [0.0, -0.17], [0.0, 0.35], [0.0, -0.35],
	[0.35, 0.35], [-0.35, -0.35], [0.0, 0.52], [0.0, -0.52], [0.0, 0.7], [0.0, -0.7], [0.0, 0.87], [0.0, -0.87]]
static func _long(row: Array) -> bool:
	var way: float = 0.0
	for j in range(2, row[6].size(), 2):
		way += Vector2(float(row[6][j]) - float(row[6][j - 2]), float(row[6][j + 1]) - float(row[6][j - 1])).length()
	return way >= LONG_PX

# Intentional (owner, 2026-12-26: "very few patterns with the sliders, and some are great"): on his map, the real sliders first. The tiny jump sliders
# are circles there: they filled the count of sliders, and the boss shot with one of them just before a great one. For a real one he may also
# start up to LATE seconds later, so without the notes before it.
const LATE: float = 0.9
const PHRASE_TRIES: int = 6
func _phrase(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var rows: Array = _data.get("MOVE_RX", [])
	var turn: float = c - turn_time(c)
	var L: Array[float] = []
	var flat: Array = []
	var slides: Dictionary = {}
	var real: Array[bool] = [] # the sliders that count
	var nums: Array = []
	var ends: Array = [] # [how good it is to stop there, the note after the last one, the first one]
	var free: float = c + 0.16
	var stop_scan: bool = false
	for lap in [0, 1]:
		if stop_scan:
			break
		var shift: float = turn + float(lap) * LEN
		for i in range(rows.size()):
			var row: Array = rows[i]
			var base_t: float = float(row[0]) / 1000.0 + LAG
			if base_t > FROM + LEN - 0.02 or (lap > 0 and base_t < FROM - 0.02):
				continue
			var t: float = base_t + shift
			if t < free - 0.02:
				continue
			if L.size() >= PHRASE_FAR * 2 or t > (c + (LATE if TRUE_NOTES else 0.5) if L.is_empty() else free + B * 1.05) or t > c + LATE + 1.9:
				stop_scan = true
				break
			free = t
			L.append(t)
			nums.append(int(row[3]) % 9 + 1)
			flat.append(row[1])
			flat.append(row[2])
			real.append(row.size() >= 7 and (not TRUE_NOTES or _long(row)))
			if row.size() < 7:
				continue
			free = t + (float(row[4]) - float(row[0])) / 1000.0
			slides[L.size() - 1] = [float(row[4]) - float(row[0]), int(row[5]), row[6]]
			if int(row[5]) % 2 == 0: # Intentional (owner): one that comes back never shoots, it points at the boss while the ball goes the other way
				continue
			var great: bool = TRUE_NOTES and real[-1]
			for m in range(L.size() if great else 1):
				var n: int = L.size() - m
				if L[m] > c + (LATE if great else 0.5):
					break
				if n > PHRASE_FAR or free - L[m] > 1.9 and n > 1 or real.slice(m).count(true) > PHRASE_SLIDERS or (MapPack.current != "make-a-move" and free - c < 0.38):
					continue
				var good: float = float(mini(real.slice(m).count(true), 2)) * 2.0 + (1.0 if i + 1 >= rows.size() or int(rows[i + 1][3]) == 0 else 0.0) # the end of a combo
				if not TRUE_NOTES and MapPack.current != "make-a-move" and float(row[4]) - float(row[0]) >= B * 1450.0:
					good += 4.0 # Intentional (owner, 2026-12-27): prefer slow curved sliders (1.5+ beat) for feints on pack maps
				if SHOTS.any(func(ms: int) -> bool: return absf(float(row[0]) - float(ms)) < 2.0):
					good += 100.0
				if great:
					good += 12.0 - 0.4 * float(m)
				if n > PHRASE or n == 1: # only when nothing shorter, or longer than one slider, works
					good -= 10.0
				ends.append([good + float(n) * 0.1, L.size(), m])
	ends.sort_custom(func(a: Array, z: Array) -> bool: return float(a[0]) > float(z[0]))
	for e in ends.slice(0, PHRASE_TRIES): # all in one frame: never long enough to be felt
		var m: int = e[2]
		var n: int = int(e[1]) - m
		var some: Array[float] = L.slice(m, m + n)
		for aside in range(2): # as it is in the map, else with the notes that touch moved aside
			var Q: Array = _place(flat, m, n, slides, _fastest(s))
			if aside == 1:
				if n == 1:
					break
				_apart(s, some, Q)
				if not spread_last: # nothing touched: the very same try
					break
			var p: Variant = _burst(s, b, c, {"L": some, "Q": Q, "N": nums.slice(m), "keep": float(e[0]) >= 90.0})
			if p == null:
				continue
			if float(p["off"]) < PHRASE_OFF and (float(e[0]) >= 90.0 or _clutter(p["R"], pre_time(s)) < 0):
				return p
	return null

# Intentional (owner): never a heap. The first note that lies on another one while both are on the screen (its slider too), -1 = none.
# A burst is a line of notes that touch: it is not a heap.
# heads: only the circle to click counts, against everything that is there before it.
static func _clutter(R: Array, see: float) -> int:
	var seen: Callable = func(o: Dictionary) -> Array:
		var pts: Array = [Vector2(float(o["x"]) * PongArenaRenderer.WIDE, float(o["y"]))]
		if o.has("slide"):
			for e in o["slide"]["P"]:
				pts.append(Vector2(float(e[0]) * PongArenaRenderer.WIDE, float(e[1])))
		return pts
	for j in range(1, R.size()):
		var on: Array = seen.call(R[j])
		for i in range(j):
			var free: float = float(R[i]["T"]) + (float(R[i]["slide"]["for"]) if R[i].has("slide") else 0.0)
			if float(R[j]["T"]) - see >= free or float(R[j]["T"]) - float(R[i]["T"]) < B * 0.3 * float(j - i):
				continue
			var under: Array = seen.call(R[i])
			# Intentional (owner, 2026-12-27): consecutive sliders (Cyaegha 00:43:835 cut-backs, fuego 62.1s/71.7s stacked sliders after _apart)
			# stay playable when the previous slider has finished and heads are cleanly separated.
			if j == i + 1 and R[i].has("slide") and R[j].has("slide") and float(R[j]["T"]) >= free - 0.03 and on[0].distance_to(under[0]) >= R_NORMAL * 1.4:
				continue
			for k in range(on.size()):
				var a: Vector2 = on[k]
				var z: Vector2 = on[mini(k + 1, on.size() - 1)]
				for m in range(under.size()):
					if j == i + 1 and k == 0 and m == under.size() - 1 and m > 0: # it starts where the one before ends, as in any map
						continue
					var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, z, under[m], under[mini(m + 1, under.size() - 1)])
					if near[0].distance_to(near[1]) < R_NORMAL * 0.9:
						return j
	return -1

# Intentional (owner, 2026-12-26): a slider always shoots at the player's side, never at a wall: 4 out of 4. Circles shoot from anywhere.
func _direct(s: OverdriveFight, y: float, vy: float, air: float) -> bool:
	var land: float = y + vy * air
	return land > s.top_y + 6.0 and land < s.low_y - 6.0

# Around a point, as it is seen: the field is drawn wider than it is
static func _pivot(v: Vector2, head: Vector2, a: float) -> Vector2:
	var seen: Vector2 = Vector2((v.x - head.x) * PongArenaRenderer.WIDE, v.y - head.y).rotated(a)
	return Vector2(head.x + seen.x / PongArenaRenderer.WIDE, head.y + seen.y)

# The last slider the player taps: turned toward the boss, away from the notes that are still there. The ball leaves the way it points.
func _to_boss(R: Array) -> void:
	if R.is_empty() or not R[-1].has("slide"):
		return
	var P: Array = R[-1]["slide"]["P"]
	if (float(P[-1][0]) - float(R[-1]["x"])) * PongArenaRenderer.WIDE < -absf(float(P[-1][1]) - float(R[-1]["y"])) * 0.3 and 428.0 - float(R[-1]["x"]) <= 235.0: # it leaves the wrong way: the whole pattern in a mirror if it keeps the last note away from the boss
		for r in R:
			r["x"] = 428.0 - float(r["x"])
			if r.has("slide"):
				for e in r["slide"]["P"]:
					e[0] = 428.0 - float(e[0])
	var head := Vector2(float(R[-1]["x"]), float(R[-1]["y"]))
	var far: Vector2 = Vector2(float(P[-1][0]), float(P[-1][1])) - head
	var is_at: float = atan2(far.y, far.x * PongArenaRenderer.WIDE)
	var best: float = 0.0
	var best_score: float = -1e9
	for want in [0.26, -0.26, 0.17, -0.17, 0.09, -0.09]:
		var a: float = wrapf(want - is_at, -PI, PI)
		var sc: float = -absf(a)
		for e in P:
			var v: Vector2 = _pivot(Vector2(float(e[0]), float(e[1])), head, a)
			if v.y < 66.0 or v.y > 208.0 or v.x > 338.0:
				sc -= 10.0
		var tip: Vector2 = _pivot(head + far, head, a)
		for k in range(R.size() - 1):
			var o := Vector2(float(R[k]["x"]) * PongArenaRenderer.WIDE, float(R[k]["y"]))
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(o, Vector2(head.x * PongArenaRenderer.WIDE, head.y), Vector2(tip.x * PongArenaRenderer.WIDE, tip.y))
			if near.distance_to(o) < R_NORMAL * 2.0 and k >= R.size() - 3:
				sc -= 1.5
		if sc > best_score:
			best_score = sc
			best = a
	for e in P:
		var v: Vector2 = _pivot(Vector2(float(e[0]), float(e[1])), head, best)
		e[0] = v.x
		e[1] = v.y
	R[-1]["out"] = wrapf(is_at + best, -PI, PI)

# Intentional (owner, 2026-12-26: "he sends the ball too often in the same bottom corner"): the sliders of a map mostly go down, so 7 shots out of 10
# landed there. He remembers where the last ones went and prefers another place: the run is mirrored up and down, never bent more than before.
func _again(y: float) -> float:
	var sum: float = 0.0
	var lands: Array = osu.get("lands", [])
	for i in range(lands.size()):
		sum += [1.0, 0.6, 0.4, 0.25][i] * maxf(0.0, 1.0 - absf(y - float(lands[i])) / 60.0)
	return sum

func _lands(p: Dictionary) -> void:
	var lands: Array = osu.get("lands", [])
	var from: Array = p["P"][-1]
	lands.push_front(fold_y(float(from[1]), float(p["vy"]), (float(from[0]) - 24.0) / maxf(1.0, absf(float(p["vx"])))))
	osu["lands"] = lands.slice(0, 4)

# Intentional (owner, 2026-12-26): on his map he never sends an empty ball back. Nothing above works there: he plays the next notes as they are,
# as circles and at their own time, even far apart (the calm bars before the first drop), and the last one shoots.
func _plain(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var turn: float = c - turn_time(c)
	var L: Array[float] = []
	var flat: Array = []
	var nums: Array = []
	var slides: Dictionary = {}
	var free: float = c + 0.14
	var stop_scan: bool = false
	for lap in [0, 1]:
		if stop_scan:
			break
		var shift: float = turn + float(lap) * LEN
		for row in _data.get("MOVE_RX", []):
			var base_t: float = float(row[0]) / 1000.0 + LAG
			if base_t > FROM + LEN - 0.02 or (lap > 0 and base_t < FROM - 0.02):
				continue
			var t: float = base_t + shift
			if t < free - 0.02:
				continue
			if L.size() >= 5 or t > (c + 1.1 if L.is_empty() else L[-1] + B * 2.1) or L.size() > 1 and t > c + 1.9:
				stop_scan = true
				break
			if not L.is_empty() and t - L[-1] < B * 0.45: # a burst: one circle for it
				continue
			L.append(t)
			nums.append(int(row[3]) % 9 + 1)
			flat.append(row[1])
			flat.append(row[2])
			if row.size() >= 7:
				free = t + (float(row[4]) - float(row[0])) / 1000.0
				slides[L.size() - 1] = [float(row[4]) - float(row[0]), int(row[5]), row[6]]
	for n in range(L.size(), 1, -1):
		for bare in range(2): # with its sliders, else the last one is only its circle
			var some: Array[float] = L.slice(0, n)
			var kept: Dictionary = slides.duplicate()
			if bare == 1 and not kept.erase(n - 1):
				break
			var Q: Array = _place(flat, 0, n, kept, _fastest(s))
			_apart(s, some, Q)
			var p: Variant = _burst(s, b, c, {"L": some, "Q": Q, "N": nums})
			if p != null:
				return p
	return null

# His attack on a true map: a run of the map, circles and little sliders, and the last one shoots.
func _burst(s: OverdriveFight, b: PongBall, c: float, phrase: Dictionary = {}) -> Variant:
	var run: Dictionary = phrase if not phrase.is_empty() else _run(s, c + 0.16, maxi(3, CHAIN[heat] + _more(s) - (s.rng.next_int(3) if TELL > 0.0 and heat > 1 else 0)), 2)
	if run.is_empty() or run["L"].size() < 2 and (phrase.is_empty() or run["Q"][-1].size() < 3):
		return null
	var L: Array[float] = run["L"]
	var Q: Array = run["Q"]
	if Q[-1].size() > 2 and int(Q[-1][2]["times"]) % 2 == 0:
		Q[-1].resize(2) # only its circle: a slider that comes back never shoots
	for t in L:
		if not _free(s, b, t):
			return null
	var keep: bool = bool(phrase.get("keep", false)) # a passage the owner chose: as he validated it
	var room: float = 10.0 if keep else 10.0 + s.rng.next() * 60.0 # not always the very corner
	var best: Dictionary = {}
	var best_score: float = -1e9
	var built: Dictionary = {}
	for way in range(4 * BENDS.size() if Q[-1].size() > 2 else 4): # moved, mirrored, never bent
		if way % 4 == 0 and best_score > 4.3 - float(way / 4) * 3.0: # the next ones cannot do better: 0.6 + 2 + 1.6 at the very most, less the turning
			break
		var whole: float = BENDS[way / 4][0]
		var turned: float = BENDS[way / 4][1]
		var key: int = way % 4 + 4 * roundi(whole * 100.0)
		if not built.has(key): # the same notes serve every turn of the last slider
			var mx: float = 1.0 if way % 2 == 0 else -1.0
			var my: float = 1.0 if way % 4 < 2 else -1.0
			var all: Array = []
			var low := Vector2(1e9, 1e9)
			var high := Vector2(-1e9, -1e9)
			for q in Q:
				var one: Array = [Vector2(214.0 + mx * (float(q[0]) - 214.0), 136.0 + my * (float(q[1]) - 136.0))]
				if q.size() > 2:
					for e in q[2]["P"]:
						one.append(Vector2(214.0 + mx * (float(e[0]) - 214.0), 136.0 + my * (float(e[1]) - 136.0)))
				if whole != 0.0:
					for k in range(one.size()):
						one[k] = _pivot(one[k], Vector2(214.0, 136.0), whole)
				if not is_same(q, Q[-1]):
					for v in one:
						low = low.min(v)
						high = high.max(v)
				all.append(one)
			built[key] = [all, low, high]
		var pts: Array = built[key][0]
		var last: Array = pts[-1]
		if turned != 0.0:
			last = last.duplicate()
			for k in range(1, last.size()):
				last[k] = _pivot(last[k], last[0], turned)
		if last.size() > 1: # it ends away from the player: no angle can be good
			var back: int = last.size() - 2
			while back > 1 and last[-1].distance_to(last[back]) < 12.0:
				back -= 1
			if last[-1].x >= last[back].x:
				continue
		var lo: Vector2 = built[key][1]
		var hi: Vector2 = built[key][2]
		for v in last:
			lo = lo.min(v)
			hi = hi.max(v)
		var lo_x: float = lo.x
		var hi_x: float = hi.x
		var dy: float = 0.0
		if way >= 4: # moved in one piece, so that the turned slider stays on the field
			if hi.y - lo.y >= 146.0 or hi_x - lo_x > 244.0:
				continue
			dy = maxf(0.0, 63.0 - lo.y) - maxf(0.0, hi.y - 209.0)
		if turned != 0.0: # turned alone, it may not fall on the notes that were beside it
			var falls: bool = false
			for k in range(maxi(0, pts.size() - 4), pts.size() - 1):
				for v in last.slice(1):
					for o in pts[k]:
						if Vector2((v.x - o.x) * PongArenaRenderer.WIDE, v.y - o.y).length() < R_NORMAL * 1.4:
							falls = true
			if falls:
				continue
		var tail: Array = last.slice(1) if last.size() > 1 else [pts[-2][0], last[0]]
		if dy != 0.0:
			tail = tail.map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y + dy))
		var dx: float = clampf(215.0 + float(s.rng.next_int(54)) - tail[-1].x, 96.0 - lo_x, maxf(96.0 - lo_x, 340.0 - hi_x))
		var end_x: float = tail[-1].x + dx
		if end_x < 130.0 or end_x > 290.0:
			continue
		var ve: float = exit_speed(s, end_x)
		var lv: Array = _leave(s, tail.map(func(v: Vector2) -> Array: return [v.x + dx, v.y]), false, ve)
		var sc: float = s.rng.next() * 0.6 - float(lv[1]) * (1.2 if phrase.is_empty() else 6.0) - float(way / 4) * 3.0 # the most faithful one that works, always
		if last.size() > 1: # any slider that shoots, a phrase or the end of a run
			var air: float = (end_x - 24.0) / ve
			var own_way: float = float(lv[0])
			var own_off: float = float(lv[1])
			for m in [room, 10.0]:
				lv[0] = clampf(own_way, (s.top_y + m - tail[-1].y) / air, (s.low_y - m - tail[-1].y) / air)
				lv[1] = own_off + absf(atan2(float(lv[0]), ve) - atan2(own_way, ve))
				if float(lv[1]) <= PHRASE_OFF:
					break
			if float(lv[1]) > PHRASE_OFF:
				continue
			sc -= absf(atan2(float(lv[0]), ve) - atan2(own_way, ve)) * 6.0
			sc += [2.0, 1.2, 0.6, 0.0][way % 4] # the way it is in the map, else only left and right swapped: the player is on the left
		elif MapPack.current != "make-a-move": # keep circle-ending bursts readable without wild wall-bounce rockets
			var air_c: float = (end_x - 24.0) / ve
			lv[0] = clampf(float(lv[0]), (s.top_y + 10.0 - tail[-1].y) / air_c, (s.low_y - 10.0 - tail[-1].y) / air_c)
		if _mean(s):
			sc += absf(fold_y(tail[-1].y, float(lv[0]), (end_x - 24.0) / ve) - s.me) / 110.0
		if not keep:
			sc -= _again(fold_y(tail[-1].y, float(lv[0]), (end_x - 24.0) / ve)) * 5.0 # stronger than one step of turning, or it never wins
		if sc > best_score:
			best_score = sc
			best = {"pts": pts, "last": last, "dy": dy, "tail": tail, "dx": dx, "ve": ve, "vy": float(lv[0]), "off": float(lv[1])}
	if best.is_empty():
		return null
	var col: String = _new_combo()
	var R_arr: Array = []
	for i in range(L.size()):
		var one: Array = best["last"] if i == L.size() - 1 else best["pts"][i]
		R_arr.append({"T": L[i], "x": one[0].x + float(best["dx"]), "y": one[0].y + float(best["dy"]), "t": L[i] - c, "hit": -1.0, "bad": false, "done": false, "c": col, "n": run["N"][i] if run.has("N") else i + 1})
		if one.size() > 1:
			var P: Array = []
			var far: float = 0.0 # as seen on the screen
			for j in range(1, one.size()):
				if j > 1:
					far += Vector2((one[j].x - one[j - 1].x) * PongArenaRenderer.WIDE, one[j].y - one[j - 1].y).length()
				P.append([one[j].x + float(best["dx"]), one[j].y + float(best["dy"]), far])
			R_arr[-1]["slide"] = {"P": P, "L": far, "for": Q[i][2]["for"], "times": Q[i][2]["times"]}
	_show(R_arr)
	var end: Vector2 = best["tail"][-1] + Vector2(float(best["dx"]), 0.0)
	var push: float = _power(s, end.x, float(best["ve"]), absf(fold_y(end.y, float(best["vy"]), (end.x - 24.0) / float(best["ve"])) - s.me))
	var T1: float = L[-1] + (float(Q[-1][2]["for"]) if Q[-1].size() > 2 else 0.0)
	var out: Dictionary = {
		"chain": true, "off": best["off"], "R": R_arr, "x": b.x, "y": b.y, "P": [[end.x, end.y, 0.0]], "L": 0.0, "T0": L[0], "T1": T1, "rev": false, "mine": 0,
		"head": {"T": L[0], "t": L[0] - c, "x": R_arr[0]["x"], "y": R_arr[0]["y"], "c": col, "n": 1, "hit": -1.0, "bad": false, "done": true},
		"half": false, "c0": c, "bx": b.x, "by": b.y, "d": 0.0, "kind": "chain",
		"vx": -float(best["ve"]) * push, "vy": float(best["vy"]) * push, "age": 0.0, "on": false, "c": col, "n": 1, "t": 1.0,
	}
	if not TRUE_NOTES and MapPack.current != "make-a-move" and Q[-1].size() > 2 and float(Q[-1][2]["for"]) >= B * 1.45:
		out["feint"] = 0.28 # slow slider feint (1.5+ beat): creeps along curve before flashing the exit arrow
	return out

func _curve(s: OverdriveFight, b: PongBall, c: float, rev: bool = false) -> Variant:
	var v: float = absf(b.vx)
	var x0: float = minf(215.0, 24.0 + spit(s) * room_time(s)) if rev else 330.0
	var lo: float = c + (maxf(pre_time(s), (x0 - b.x) / clampf(v, 200.0, 500.0)) if rev else 0.1)
	if rev and not TRUE_NOTES and force == null and _calm(lo + 0.15):
		return null
	var cand_notes: Array[float] = _notes(lo, lo + (0.6 if rev and TRUE_NOTES else 0.24), false)
	if rev and TRUE_NOTES and cand_notes.is_empty(): # nothing there in the map
		return null
	var T0: float = cand_notes[0] if not cand_notes.is_empty() else next_beat(lo)
	var wave: bool = only == "wave" or only.is_empty() and MapPack.current == "make-a-move" and osu.get("kind", "") != "wave" and not _calm(T0) and (bool(osu.get("wave_now", false)) or s.rng.next_int(WAVE_ONE_IN) == 0)
	osu["kind"] = "wave" if wave else "map"
	var own: Array = [] if wave else _own_slider(T0, rev)
	if not wave and own.is_empty():
		return null
	var half_span: float = B * 0.5 * clampf(roundf(maxf(float(own[3]) / 1000.0, 0.25) / (B * 0.5)), 2.0, 3.0) if (rev and not wave) else B
	if rev and not TRUE_NOTES:
		# Intentional (owner, 2026-12-27): boss reverse sliders must be mapped to real beats/sounds in gameplay (head, bounce and release on-grid).
		var best_t: float = -1.0
		var best_hs: float = half_span
		var best_t_sc: float = -1e9
		var spans: Array[float] = [half_span]
		if not is_equal_approx(half_span, B):
			spans.append(B)
		var probe: float = next_beat(lo, B * 0.5)
		while probe <= lo + 0.65:
			if _sound_at(probe):
				var gr := _grid(probe)
				var bf: float = (probe - gr.x) / maxf(1e-4, gr.y)
				var base_sc: float = (1.5 if absf(bf - roundf(bf)) < 0.05 else 0.0) - (probe - lo) * 0.5
				for hs_cand in spans:
					if _calm(probe + hs_cand):
						continue
					var mid_snd: bool = _sound_at(probe + hs_cand)
					if force == null and not mid_snd:
						continue
					var sc_t: float = base_sc + (3.0 if mid_snd else 0.0) + (2.0 if _sound_at(probe + 2.0 * hs_cand) else 0.0) + (0.2 if is_equal_approx(hs_cand, half_span) else 0.0)
					if sc_t > best_t_sc:
						best_t_sc = sc_t
						best_t = probe
						best_hs = hs_cand
			probe = next_beat(probe + 0.002, B * 0.5)
		if best_t >= 0.0:
			T0 = best_t
			half_span = best_hs
		elif force == null:
			return null
	var y0: float = clampf(fold_y(b.y, b.vy, T0 - c), 66.0, 206.0)
	var x1: float = (290.0 + float(s.rng.next_int(46))) if rev else minf(268.0, 24.0 + spit(s) * room_time(s))
	var best_P: Variant = null
	var best_score: float = -99.0
	var best_kind: String = "none"
	var best_vy: float = 0.0
	var best_v: float = 0.0
	var is_mean: bool = _mean(s)
	var v1: float = exit_speed(s, x0 if rev else x1)
	var most_x: float = x1
	var wide_f: float = PongArenaRenderer.WIDE
	var miss_ang: float = 9.0
	for _turn in range(4):
		if miss_ang <= 0.2:
			break
		var Q: Array = _wave()[s.rng.next_int(_wave().size())] if wave else own[1]
		var N_pts: int = Q.size() / 2
		for n in range(90):
			# Intentional (owner): the shape of the map is only moved, turned, mirrored and enlarged, never stretched nor played backwards.
			# Counted as it is seen: the field is drawn wider than it is, and that made every slider flat.
			var xs: float = x0 if rev else (334.0 - float(n % 5) * 12.0)
			var xe: float = x1 if rev else 24.0 + (most_x - 24.0) * (1.0 - 0.32 * s.rng.next())
			var y1: float = 66.0 + float(s.rng.next_int(142))
			var dx: float = (xe - xs) * wide_f
			var dy: float = y1 - y0
			if not wave: # its true size: only turned and moved
				var chord: float = float(own[2]) * TRUE_K
				var turned: float = (s.rng.next() - 0.5) * 2.6
				dx = chord * cos(turned) * (1.0 if rev else -1.0)
				dy = chord * sin(turned)
				if rev:
					xe = xs + dx / wide_f
				else:
					xs = xe - dx / wide_f
			var m_sign: float = 1.0 if (n % 2) != 0 else -1.0
			var L: Array = []
			var inside: bool = true
			for j in range(N_pts):
				var u: float = float(Q[j * 2])
				var vv: float = float(Q[j * 2 + 1]) * m_sign
				var qx: float = xs + (dx * u - dy * vv) / wide_f
				var qy: float = y0 + dy * u + dx * vv
				if qy <= 63.0 or qy >= 210.0 or qx <= 96.0 or qx >= 358.0:
					inside = false
					break
				L.append([qx, qy])
			if not inside:
				continue
			var ve: float = v1 if rev else exit_speed(s, xe)
			var lv: Array = _leave(s, L, rev, ve)
			var w_vy: float = float(lv[0])
			var off: float = float(lv[1])
			var e_pt: Array = L[0] if rev else L[L.size() - 1]
			if wave: # Intentional (owner, 2026-12-26): it keeps its shape, but no slider sends the ball into a wall
				var fly: float = (float(e_pt[0]) - 24.0) / ve
				var bent: float = clampf(w_vy, (s.top_y + 10.0 - float(e_pt[1])) / fly, (s.low_y - 10.0 - float(e_pt[1])) / fly)
				off += absf(atan2(bent, ve) - atan2(w_vy, ve))
				w_vy = bent
			if not wave and ((off > PHRASE_OFF and not rev) or not _direct(s, float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / ve)):
				continue
			var plen: float = 0.0
			for j in range(1, L.size()):
				plen += Vector2((float(L[j][0]) - float(L[j - 1][0])) * wide_f, float(L[j][1]) - float(L[j - 1][1])).length()
			var sc: float = minf(1.0, plen / 260.0) * 1.6 + s.rng.next() * 0.25 - off * 4.0
			if is_mean:
				sc += absf(fold_y(float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / ve) - s.me) / 110.0
			if not rev:
				sc -= _again(fold_y(float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / ve)) * 2.0
			if sc > best_score and _lump(L, R_NORMAL * 1.85) <= LUMP:
				best_score = sc
				best_P = L
				best_vy = w_vy
				best_v = ve
				miss_ang = off
				best_kind = osu["kind"]
	if best_P == null and not wave:
		return null
	if best_P == null:
		best_vy = 0.0
		best_v = v1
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
	if not wave: # its own time, on the grid of the song (reverse bounce + release always on exact half-beat/beat grid)
		T1 = T0 + (2.0 * half_span if rev else maxf(0.08, float(own[3]) / 1000.0 * float(own[4])))
		min_span = 0.0
	while T1 - T0 < min_span:
		T1 += B / (1.0 if rev else 2.0)
	if not _free(s, b, T0, T1):
		return null
	var push: float = 1.0 if rev else _power(s, float(P_arr[-1][0]), best_v, absf(fold_y(float(P_arr[-1][1]), best_vy, (float(P_arr[-1][0]) - 24.0) / best_v) - s.me))
	var combo_col: String = _new_combo()
	return {
		"P": P_arr, "L": total_L, "T0": T0, "T1": T1, "rev": rev, "mine": 0,
		"head": {"T": T0, "t": T0 - c, "x": float(P_arr[0][0]), "y": float(P_arr[0][1]), "c": combo_col, "n": 1, "hit": -1.0, "bad": false, "done": not rev},
		"half": false, "c0": c, "bx": b.x, "by": b.y, "d": 0.0,
		"kind": best_kind, "vx": -best_v * push, "vy": best_vy * push, "age": 0.0, "on": false,
		"c": combo_col, "n": 1, "t": 1.0,
	}

# How much a slider lies on itself, 0 to 1. A tight shape under such a wide body was a black lump: nobody could read it.
const LUMP: float = 0.12
static func _lump(all: Array, width: float) -> float:
	var L: Array = []
	for i in range(18): # 18 points are enough, and it stays quick: up to 240 shapes are tried in one frame
		L.append(all[roundi(float(i) * float(all.size() - 1) / 17.0)])
	var at: Array[float] = [0.0]
	for i in range(1, L.size()):
		at.append(at[i - 1] + Vector2(float(L[i][0]) - float(L[i - 1][0]), float(L[i][1]) - float(L[i - 1][1])).length())
	var pairs: int = 0
	var close: int = 0
	for i in range(L.size()):
		for j in range(i + 1, L.size()):
			if at[j] - at[i] < width * 1.5:
				continue
			pairs += 1
			if Vector2(float(L[j][0]) - float(L[i][0]), float(L[j][1]) - float(L[i][1])).length() < width * 0.95:
				close += 1
	return float(close) / float(pairs) if pairs > 0 else 0.0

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

func _more(s: OverdriveFight) -> int: # one circle more at 9 stars
	return int(grow(s) >= 1.0)

# One speed for the whole series, close to the one the ball leaves with: a jump that is too short or too long for its time is made longer or shorter,
# in its own direction, and what follows moves with it. So the pattern keeps its shape, and the ball neither brakes nor leaps.
const EVEN_LEAST: float = 0.96
const EVEN_MOST: float = 1.15
const LEANS: Array[float] = [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]
func _even(Q: Array, L: Array[float], leaves: float) -> void:
	var wide: float = PongArenaRenderer.WIDE
	var seen: Callable = func(o: Array) -> Vector2: return Vector2(float(o[0]) * wide, float(o[1]))
	var heads: Array[Vector2] = []
	var bodies: Array = [] # every point of the slider, from its head
	var orig_ends: Array[Vector2] = [] # original tail from head, for the map's jump direction
	var ends: Array[Vector2] = [] # where the ball lets go, from the head
	var fars: Array[float] = []
	var lows: Array[Vector2] = []
	var highs: Array[Vector2] = []
	for q in Q:
		var small := Vector2.ZERO
		var large := Vector2.ZERO
		var head: Vector2 = seen.call(q)
		var pts: Array[Vector2] = []
		var far: float = 0.0
		var end := Vector2.ZERO
		if q.size() > 2:
			for o in q[2]["P"]:
				pts.append(Vector2(seen.call(o)) - head)
				small = small.min(pts[-1])
				large = large.max(pts[-1])
			for n in range(1, pts.size()):
				far += pts[n].distance_to(pts[n - 1])
			far *= float(q[2]["times"])
			end = pts[-1] if int(q[2]["times"]) % 2 == 1 else pts[0]
		heads.append(head)
		bodies.append(pts)
		orig_ends.append(end)
		ends.append(end)
		fars.append(far)
		lows.append(small)
		highs.append(large)
	var all: Array = []
	for i in range(1, Q.size()):
		all.append((fars[i - 1] + (heads[i - 1] + orig_ends[i - 1]).distance_to(heads[i])) / (L[i] - L[i - 1]))
	all.sort()
	var v: float = leaves if all.is_empty() else clampf(all[all.size() / 2], leaves, leaves * 1.15)
	# A 1/4 jump slider keeps its shape, direction and true osu! size relative to the circle radius (never stretched).
	for i in range(Q.size()):
		if fars[i] > 1e-3:
			var raw_len: float = float(Q[i][2].get("raw", 0.0))
			var want_body: float = raw_len * R_NORMAL * OSU / BIG if raw_len > 1e-3 else fars[i]
			var sc: float = want_body / fars[i]
			var small := Vector2.ZERO
			var large := Vector2.ZERO
			for n in range(bodies[i].size()):
				bodies[i][n] = (bodies[i][n] as Vector2) * sc
				small = small.min(bodies[i][n])
				large = large.max(bodies[i][n])
			ends[i] = bodies[i][-1] if int(Q[i][2]["times"]) % 2 == 1 else bodies[i][0]
			fars[i] = want_body
			lows[i] = small
			highs[i] = large
	var room := Vector2(218.0 * wide, 138.0)
	var side := Vector2.ONE
	var at: Array[Vector2] = [Vector2.ZERO]
	var sides: Array[Vector2] = [side]
	var low: Vector2 = lows[0]
	var high: Vector2 = highs[0]
	var way := Vector2.RIGHT
	var prev_way := Vector2.ZERO
	var bend_sign: float = 1.0
	for i in range(1, Q.size()):
		var from: Vector2 = at[i - 1] + ends[i - 1] * sides[i - 1]
		var hop: Vector2 = heads[i] - heads[i - 1] - orig_ends[i - 1]
		var hop_len: float = hop.length()
		if hop_len > 1.0:
			way = hop.normalized()
		# Intentional (owner, 2026-12-27): on tech maps (Cyaegha), stacks stay shorter/tighter in aim for musical emphasis (~half jump span),
		# while straight lines (01:28:835) and micro-doublets (01:33:635) bend into crisp Sotarks-style angled jumps.
		var tight_stack: bool = MapPack.current in ["cyaegha", "fuego", "seedy-try", "airman", "no-title", "heart-attack", "ischezayu"] and hop_len < 12.0
		if MapPack.current != "make-a-move" and (hop_len < 28.0 or (prev_way != Vector2.ZERO and prev_way.dot(way * side) > 0.92)):
			var base_dir: Vector2 = (prev_way if prev_way != Vector2.ZERO else way) * side
			var ang: float = 0.55 if tight_stack else (1.85 if hop_len < 28.0 else 2.05)
			way = base_dir.rotated(bend_sign * ang)
			bend_sign = -bend_sign
		var span: float = v * (L[i] - L[i - 1])
		var want: float = clampf(span * 0.64, 60.0, 76.0) if tight_stack else (maxf(20.0, span - fars[i - 1]) if fars[i - 1] > 0.0 else maxf(20.0, clampf(hop_len, span * EVEN_LEAST, span * EVEN_MOST)))
		# At this speed the pattern does not fit the field in one piece. It used to be made smaller, so slower: now what follows is mirrored, as a ball
		# that bounces back, and every jump keeps its length. A long jump that has no room that way leans until it has.
		var best_cost: float = INF
		var best_side: Vector2 = side
		var best_to: Vector2 = from
		for lean in LEANS:
			if absf(lean) * 14.0 >= best_cost:
				break # nothing cheaper is left
			for turn in [side, side * Vector2(-1.0, 1.0), side * Vector2(1.0, -1.0), -side]:
				var to: Vector2 = from + way.rotated(lean) * turn * want
				var over: Vector2 = (high.max(to + (lows[i] * turn).max(highs[i] * turn)) - low.min(to + (lows[i] * turn).min(highs[i] * turn)) - room).max(Vector2.ZERO)
				var cost: float = over.x + over.y + (0.0 if turn == side else 6.0) + absf(lean) * 14.0
				if cost >= best_cost:
					continue
				var tail_i: Vector2 = to + ends[i] * turn
				for n in range(i):
					var min_d: float = minf(50.0, want) if tight_stack and n == i - 1 else 50.0
					cost += maxf(0.0, min_d - at[n].distance_to(to)) * 0.8
					if fars[i] > 0.0:
						cost += maxf(0.0, 42.0 - at[n].distance_to(tail_i)) * 0.8
					if fars[n] > 0.0:
						var tail_n: Vector2 = at[n] + ends[n] * sides[n]
						if n < i - 1:
							cost += maxf(0.0, 42.0 - tail_n.distance_to(to)) * 0.8
						if fars[i] > 0.0:
							cost += maxf(0.0, 42.0 - tail_n.distance_to(tail_i)) * 0.8
				if cost < best_cost:
					best_cost = cost
					best_side = turn
					best_to = to
		side = best_side
		var step_v: Vector2 = best_to - from
		if step_v.length() > 1.0:
			prev_way = step_v.normalized()
		at.append(best_to)
		sides.append(side)
		low = low.min(best_to + (lows[i] * side).min(highs[i] * side))
		high = high.max(best_to + (lows[i] * side).max(highs[i] * side))
	var k: float = minf(1.0, minf(room.x / maxf(1.0, high.x - low.x), room.y / maxf(1.0, high.y - low.y))) # what is left over
	var mid: Vector2 = (low + high) * 0.5
	for i in range(Q.size()):
		var put: Callable = func(o: Array, p: Vector2) -> void:
			o[0] = 214.0 + (p.x - mid.x) * k / wide
			o[1] = 136.0 + (p.y - mid.y) * k
		put.call(Q[i], at[i])
		if Q[i].size() > 2:
			var acc: float = 0.0
			for n in range(bodies[i].size()):
				put.call(Q[i][2]["P"][n], at[i] + bodies[i][n] * sides[i])
				if n > 0:
					acc += ((bodies[i][n] as Vector2) - (bodies[i][n - 1] as Vector2)).length() * k
				Q[i][2]["P"][n][2] = acc
			Q[i][2]["L"] = acc
# Intentional (owner, 2026-12-26, late): the player taps a regular series, nearly all circles, and his last click is the shot. He tried the notes of the
# boss's map, longer series, a later first note, a stop at each empty beat: "it killed the gameplay". Only the speed of the ball was kept.
func _rail(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var run: Dictionary = _run(s, c + 0.42, CIRCLES[heat] + _more(s), 3, rush(s) * PongArenaRenderer.WIDE)
	if run.is_empty():
		return null
	var L: Array[float] = run["L"]
	var Q: Array = run["Q"]
	for i in range(L.size()):
		if not _free(s, b, L[i]):
			L.resize(i)
			break
	if L.is_empty():
		return null
	var R_arr: Array = []
	var combo_col: String = _new_combo()
	for i in range(L.size()):
		var T: float = L[i]
		R_arr.append({
			"T": T, "x": float(Q[i][0]), "y": float(Q[i][1]), "t": T - c,
			"hit": -1.0, "bad": false, "done": false,
			"c": combo_col, "n": i + 1,
		})
		if Q[i].size() > 2:
			R_arr[-1]["slide"] = Q[i][2]
	if R_arr[-1].has("slide") and int(R_arr[-1]["slide"]["times"]) % 2 == 0:
		R_arr[-1].erase("slide")
	if TRUE_NOTES: # a shorter series rather than a heap
		var heap: int = _clutter(R_arr, pre_time(s))
		while heap >= 3:
			R_arr.resize(heap)
			heap = _clutter(R_arr, pre_time(s))
	# Keep the last note far enough from the boss paddle (x=382) so he always has time to react.
	if float(R_arr[-1]["x"]) > 235.0:
		for r in R_arr:
			r["x"] = 428.0 - float(r["x"])
			if r.has("slide"):
				for e in r["slide"]["P"]:
					e[0] = 428.0 - float(e[0])
	_to_boss(R_arr)
	_show(R_arr)
	b.meta["legs"] = rush(s) / top_speed(s)
	return {"c0": c, "x": b.x, "y": b.y, "v0": b.vx, "clean": true, "R": R_arr}

# Intentional (owner, 2026-12-26: "a disgusting brake between the sliders", "the speed has to be clean, constant and right"): from one click to the next
# the ball keeps ONE speed, slider and jump together. It used to crawl along a tiny slider, then to leap to the next note.
static func _leg(q: Dictionary, c: float) -> Vector2:
	var wide: float = PongArenaRenderer.WIDE
	var at: float = float(q["c0"])
	var before: Dictionary = {}
	for r in q["R"]:
		var head := Vector2(float(r["x"]), float(r["y"]))
		if c < float(r["T"]):
			var u: float = clampf((c - at) / maxf(1e-4, float(r["T"]) - at), 0.0, 1.0)
			if before.is_empty():
				return Vector2(float(q["x"]), float(q["y"])).lerp(head, u)
			var body: float = float(before["slide"]["L"]) * float(before["slide"]["times"]) if before.has("slide") else 0.0
			var from: Vector2 = _on_slide(before["slide"], body) if body > 0.0 else Vector2(float(before["x"]), float(before["y"]))
			if before.has("slide") and int(before["slide"]["times"]) > 1:
				var dur: float = maxf(1e-4, float(before["slide"].get("shown", before["slide"]["for"])))
				if c < at + dur:
					return _on_slide(before["slide"], body * clampf((c - at) / dur, 0.0, 1.0))
				return from.lerp(head, clampf((c - at - dur) / maxf(1e-4, float(r["T"]) - at - dur), 0.0, 1.0))
			var hop: float = Vector2((head.x - from.x) * wide, head.y - from.y).length()
			var done: float = u * (body + hop)
			return _on_slide(before["slide"], done) if done < body else from.lerp(head, (done - body) / maxf(1e-4, hop))
		at = float(r["T"])
		before = r
	if not before.has("slide") or not q.has("chain"):
		return Vector2(float(before["x"]), float(before["y"]))
	var long: float = float(before["slide"]["for"])
	var all: float = float(before["slide"]["L"]) * float(before["slide"]["times"])
	var part: float = clampf((c - at) / maxf(1e-4, long), 0.0, 1.0)
	part = _flow(part, Vector2(float(q["vx"]) * wide, float(q["vy"])).length() * long / maxf(1e-4, all))
	return _on_slide(before["slide"], all * part)

# Intentional (owner, 2026-12-26): "a slider may be slow, but a handbrake at its end, no human does that". The slider takes its own time, and the ball
# comes to its end at the speed it leaves with. out: that speed, 1 = the mean speed in the slider. Only to slow down, a little: a shot that is faster
# than the slider simply leaves faster. Speeding up inside the slider was worse to look at than the brake.
static func _flow(u: float, out: float) -> float:
	var z: float = clampf(out, 0.75, 1.0)
	return (2.0 - z) * u + (z - 1.0) * u * u

# A slider stays drawn as long as the ball is in it.
static func _show(R: Array) -> void:
	for i in range(R.size() - 1):
		if R[i].has("slide"):
			if int(R[i]["slide"]["times"]) > 1:
				R[i]["slide"]["shown"] = minf(float(R[i]["slide"]["for"]), (float(R[i + 1]["T"]) - float(R[i]["T"])) * 0.92)
				continue
			var body: float = float(R[i]["slide"]["L"]) * float(R[i]["slide"]["times"])
			var from: Vector2 = _on_slide(R[i]["slide"], body)
			var hop: float = Vector2((float(R[i + 1]["x"]) - from.x) * PongArenaRenderer.WIDE, float(R[i + 1]["y"]) - from.y).length()
			R[i]["slide"]["shown"] = (float(R[i + 1]["T"]) - float(R[i]["T"])) * body / maxf(1e-4, body + hop)

# After d pixels of the ball along a slider, there and back as many times as the map says.
static func _on_slide(sl: Dictionary, d: float) -> Vector2:
	var one: float = maxf(1e-4, float(sl["L"]))
	var lap: int = clampi(int(floor(d / one)), 0, int(sl["times"]) - 1)
	var here: float = clampf(d - one * float(lap), 0.0, one)
	return _at_path(sl, one - here if lap % 2 == 1 else here)

func _pop(x: float, y: float, t_kind: String, col: String = "", num: int = 0) -> void:
	osu["pops"].append({"x": x, "y": y, "t": t_kind, "c": col, "n": num, "a": 0.0})

func _judge(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	if float(r["hit"]) < 0.0:
		turns += 1 # a series is over, missed here, hit in _release: counted before the end of a slider, the tempo went up two steps at once
	r["done"] = true
	b.clear_miss()
	if float(r["hit"]) < 0.0:
		b.meta.erase("mapper_rail")
		_pop(float(r["x"]), float(r["y"]), "miss")
		if int(osu["combo"]) > 2:
			s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
			s.emit_sfx("osu_break", 120)
		# Intentional (owner, 2026-12-26): a miss costs nothing on the stack any more. The boss gets the ball back every time, that is enough.
		osu["combo"] = 0 # the tempo stays up (Saya): a miss never makes him easier
		b.vx = SLOW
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
		return
	var is_great: bool = float(r["hit"]) < great(s)
	osu["combo"] = int(osu["combo"]) + 1
	if int(osu["combo"]) == 30:
		s.feat("m-mapper")
	if not is_great:
		q["clean"] = false
		q["soft"] = int(q.get("soft", 0)) + 1
		_pop(float(r["x"]), float(r["y"]) - 6.0, "100")
	for e in q["R"]:
		if not bool(e["done"]):
			return
	_punch(s, b, r)
	_release(s, b, r)

func _punch(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var is_clean: bool = bool(b.meta["mapper_rail"]["clean"])
	s.emit_bang(b.x, b.y, str(r["c"]), 3 if is_clean else 1)
	if is_clean:
		b.fire = 1
		s.emit_sfx("whoosh")

# ============================================================================
# MAPPERATORINATOR DEDICATED AI & FULL-COMBO MISS INVARIANTS
# Intentional (owner, 2026-12-27 — read before touching Mapper's AI or _release):
#
# PROBLEM THAT USED TO HAPPEN:
# Generic Pong miss logic sets a large `ball.miss` offset (±32 px) so the AI
# stops short of the ball and lets it pass. On Mapperatorinator, that caused
# her to visibly miss/whiff balls landing RIGHT NEXT to her paddle — which
# looks completely broken for an osu! boss that plays at top level.
#
# REQUIRED BEHAVIOUR (DO NOT BREAK):
# 1. A Full Combo (0 misses in the player's series: perfect OR with 100s) that
#    beats her (`beaten == true`) MUST NEVER go near her paddle. It must fire
#    FAR from `s.them` (opposite corner / steep wall bank) fast enough to
#    PHYSICALLY OUTRUN her paddle at 100% full sprint (`_short >= half + 8`).
#    She aims straight at the ball (`abs(b.miss) = 0.5` marker only) and dives
#    at full throttle all the way — never freezing next to the ball.
# 2. She must always know WHERE she is and WHY:
#    - While the player taps a combo (`mapper_rail`), she shadows the jump flow
#      with a slight beat-synced lag (trailing the previous jump note), so a
#      cross-court finish naturally leaves her committed to the other side.
#    - While executing her own osu! attack (`mapper_path`), she holds behind
#      her attack lane.
#    - On calm/non-rail balls near her, she never randomly whiffs beside her.
# 3. Her agility scales with the current osu! map's BPM (`B`) and `PACE` via
#    `_bpm_scale()` so every map (180–210 BPM) feels consistent across fights,
#    while keeping the exact `GIVES` / `HUNDREDS` beaten ratios unchanged.
# ============================================================================
const REF_B: float = 0.296237780191567 # Make a Move (202.5 BPM) reference beat

func _bpm_scale() -> float:
	return clampf((REF_B / maxf(0.15, B)) * PACE, 0.88, 1.12)

func move_ai(s: OverdriveFight, dt: float, top: float, bottom: float) -> void:
	var pad_h: float = s.half(1)
	var lo_pad: float = top + pad_h
	var hi_pad: float = bottom - pad_h
	var bpm_k: float = _bpm_scale()
	var base_v: float = (s.lag_speed() if s.lag > 0.0 else clampf(s.bot + s.lead() * 14.0, 190.0, s.cap)) * bpm_k
	var accel: float = 2200.0 * bpm_k
	var gain: float = 9.0
	var goal: float = 146.0

	# No incoming ball: hold intentional position (behind her active osu! attack lane, or shadowing the player).
	if s.eye == null:
		var watch: PongBall = null
		for b in s.balls:
			if b.meta.has("mapper_path"):
				var mp: Dictionary = b.meta["mapper_path"]
				var atk_y: float = float(mp["P"][-1][1]) if mp.has("P") and not (mp["P"] as Array).is_empty() else b.y
				goal = clampf(lerpf(146.0, atk_y, 0.55), lo_pad + 10.0, hi_pad - 10.0)
				watch = b
				break
			if watch == null or b.x < watch.x:
				watch = b
		if watch != null and not watch.meta.has("mapper_path"):
			goal = clampf(lerpf(146.0, watch.y, 0.42), lo_pad + 10.0, hi_pad - 10.0)
		var idle_v: float = base_v * (0.72 if watch != null and watch.meta.has("mapper_path") else 0.65)
		var want_i: float = clampf((goal - s.them) * 5.5, -idle_v, idle_v)
		s.speed += clampf(want_i - s.speed, -1400.0 * bpm_k * dt, 1400.0 * bpm_k * dt)
		s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)
		return

	var b: PongBall = s.eye
	var top_v: float = base_v * PaddleBrain.legs(b)

	# During player combo (`mapper_rail`): follow the jump rhythm with natural beat-synced lag so she is
	# visibly chasing the previous jump rather than teleporting onto the final release point.
	if b.meta.has("mapper_rail"):
		var q: Dictionary = b.meta["mapper_rail"]
		var R: Array = q.get("R", [])
		var track_y: float = b.y
		if R.size() >= 2 and not osu.is_empty():
			var c: float = clock_time(s)
			var cur_k: int = R.size() - 1
			for k in range(R.size()):
				if c < float(R[k]["T"]):
					cur_k = k
					break
			if cur_k >= 1:
				track_y = lerpf(float(R[cur_k - 1]["y"]), b.y, 0.55)
		goal = clampf(track_y, lo_pad, hi_pad)
		var rail_v: float = top_v * 0.92
		var want_r: float = clampf((goal - s.them) * 8.5, -rail_v, rail_v)
		s.speed += clampf(want_r - s.speed, -accel * dt, accel * dt)
		s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)
		return

	var land: float = PaddleBrain.landing(b, top, bottom)
	var time_left: float = maxf(0.0, 382.0 - b.x) / maxf(1.0, b.vx)
	var miss_off: float = b.miss * clampf(pad_h / 18.0, 1.0, 1.4) * 0.9
	var mapped_shot: bool = bool(b.meta.get("mapper_sync", false))
	var outrun_fc: bool = mapped_shot and absf(b.miss) > 0.01 and absf(b.miss) < 2.0
	var intended_miss: bool = absf(miss_off) >= pad_h + 4.0

	if outrun_fc:
		# Beaten Full Combo: sprint 100% full speed straight at the ball — physically outrun in the corner.
		goal = clampf(land, lo_pad, hi_pad)
	elif intended_miss:
		# Rare fallback miss: lean wrong at first, then dive late once too late to touch (never freeze beside ball).
		var wrong_y: float = clampf(land + miss_off * 1.15, lo_pad, hi_pad)
		var dist_to_edge: float = maxf(0.0, absf(land - s.them) - (pad_h + 6.0))
		if dist_to_edge > maxf(top_v, absf(s.speed)) * time_left + 8.0:
			goal = clampf(land, lo_pad, hi_pad)
		else:
			goal = wrong_y
			top_v *= 0.80
			gain = 5.0
	else:
		# Catchable ball (saved FC, missed-combo return, or calm break): read wall bounces and clutch-dive to save.
		var raw_y: float = b.y + b.vy * time_left
		var will_bounce: bool = raw_y < top + 4.0 or raw_y > bottom - 4.0
		var cut_dir: float = -1.0 if s.me < land else 1.0
		var cut_safe: float = clampf(miss_off + cut_dir * 6.0, -(pad_h - 4.0), pad_h - 4.0)
		var strike_off: float = cut_safe if absf(miss_off) < pad_h - 2.0 else miss_off
		var true_goal: float = clampf(land + (strike_off if time_left < 0.2 else miss_off), lo_pad, hi_pad)
		var dist_need: float = absf(true_goal - s.them)
		var need_t: float = dist_need / maxf(120.0, top_v * 0.86) + 0.065

		if time_left <= need_t + 0.05:
			goal = true_goal
			if dist_need > 32.0 and time_left < need_t + 0.03:
				top_v *= 1.24
				accel = 3800.0 * bpm_k
				gain = 12.0
		elif will_bounce and b.x < 255.0:
			var wall_y: float = (top + 12.0) if raw_y < top + 4.0 else (bottom - 12.0)
			goal = clampf(lerpf(b.y, wall_y, 0.55), lo_pad, hi_pad)
			top_v *= 0.85
		else:
			goal = true_goal
			if dist_need < 24.0:
				top_v *= 0.80

	var want: float = clampf((goal - s.them) * gain, -top_v, top_v)
	s.speed += clampf(want - s.speed, -accel * dt, accel * dt)
	s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)

func _release(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	s.rally += 1
	turns += 1
	var is_clean: bool = bool(q["clean"])
	b.meta.erase("mapper_rail")
	b.vy = (1.0 if s.rng.next_int(2) != 0 else -1.0) * (40.0 + float(s.rng.next_int(150)))
	var soft: int = mini(int(q.get("soft", 0)), HUNDREDS.size())
	if is_clean and get_gear() < 2:
		osu["gear"] = get_gear() + 1
		var g_now: int = get_gear()
		s.emit_word("A FOND !" if g_now > 1 else "PLUS VITE !", "#ff7a3d" if g_now > 1 else ArcadeGfx.P["sun"], 3.0, 96.0)
	b.vx = rush(s) if is_clean else top_speed(s)
	if r.has("out"): # the way of the slider he just tapped
		b.vy = tan(float(r["out"])) * b.vx * PongArenaRenderer.WIDE
	var beaten: bool = s.rng.next() < (GIVES[heat] if soft == 0 else HUNDREDS[soft - 1])
	if not is_clean or beaten:
		b.meta.erase("legs")
	_away(s, b, soft, r.has("out"), beaten)
	b.meta["mapper_sync"] = true
	b.has_miss = true
	b.miss = 0.0
	if beaten:
		var at: float = PaddleBrain.landing(b, s.TOP, s.BOTTOM)
		if _short(s, b) >= s.half(1) + 8.0:
			# Intentional (owner, 2026-12-27): ANY beaten Full Combo (0..3 hundreds) genuinely outruns her into a far corner;
			# tiny 0.5 px miss marker preserves beaten checks while she sprints 100% full speed straight at the ball.
			b.miss = signf((s.them if absf(s.them - at) > 30.0 else 146.0) - at + 0.01) * 0.5
		else: # emergency fallback only if physically impossible to outrun (e.g. giant SUDO paddle)
			b.miss = signf((s.them if absf(s.them - at) > 30.0 else 146.0) - at + 0.01) * (s.half(1) + 14.0)
	elif not is_clean: # Intentional (owner, 2026-12-26): never on a perfect series, or his paddle sticks to a ball that was sent far from it
		b.meta["mapper_easy"] = true
	if is_clean:
		b.fire = 1

# Where the ball of a Full Combo (0 misses) goes:
# - When `beaten == true` (whether 0, 1, 2, or 3 hundreds): ALWAYS far from her paddle (opposite corner / steep wall bank)
#   and fast enough to physically outrun her BPM-scaled paddle at 100% sprint — never next to her!
# - When `beaten == false`: as far as she can genuinely save on a perfect (`soft == 0`), closer with each 100 (`AWAY`).
func _away(s: OverdriveFight, b: PongBall, soft: int, slid: bool, beaten: bool) -> void:
	var must: bool = soft == 0 and not beaten
	var way: float = signf(b.vy)
	var least: float = s.half(1) + 12.0
	if beaten:
		if slid and absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them) >= 95.0 and _short(s, b) >= s.half(1) + 8.0:
			return
		var base_vx: float = maxf(b.vx, rush(s) * 0.92)
		var min_short: float = s.half(1) + 8.0
		var max_short: float = s.half(1) + 38.0
		var best_fb_vx: float = base_vx
		var best_fb_vy: float = b.vy
		var best_fb_sc: float = -1e9
		# Scale up only as much as needed (e.g. at gear 0 or from far left x=110) so she is ALWAYS genuinely outrun.
		for mul in [1.0, 1.14, 1.30, 1.48, 1.68]:
			b.vx = minf(1060.0, base_vx * float(mul))
			var sweet: Array[Vector3] = [] # [d, vy, short]
			var outrun: Array[Vector3] = []
			for k in range(-28, 29):
				if k == 0:
					continue
				var vy: float = float(k) * 20.0
				b.vy = vy
				var d: float = absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them)
				if d < least:
					continue
				var sh: float = _short(s, b)
				if sh > best_fb_sc:
					best_fb_sc = sh
					best_fb_vx = b.vx
					best_fb_vy = vy
				if sh >= min_short:
					outrun.append(Vector3(d, vy, sh))
					if sh <= max_short and d >= 75.0:
						sweet.append(Vector3(d, vy, sh))
			var pool: Array[Vector3] = sweet if not sweet.is_empty() else outrun
			if not pool.is_empty():
				var max_d: float = pool.reduce(func(m: float, e: Vector3) -> float: return maxf(m, e.x), 0.0)
				var hard: Array[Vector3] = pool.filter(func(e: Vector3) -> bool: return e.x >= maxf(least, max_d * 0.85))
				b.vy = hard[s.rng.next_int(hard.size())].y
				return
		b.vx = best_fb_vx
		b.vy = best_fb_vy
		return
	if slid and absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them) >= (60.0 if soft == 0 else least) and (not must or _gets_there(s, b)):
		return
	var found: Array[Vector2] = [] # distance, vy
	var fair: Array[Vector2] = [] # the ones he can run to
	var max_k: int = 24 if soft == 0 else 10
	for wider in range(3): # the way of the slider; else the other way; else steeper: never straight to him, that comes first
		var lim: int = max_k if wider < 2 else maxi(16, max_k)
		for k in range(-lim, lim + 1):
			var vy: float = float(k) * 20.0
			if k == 0 or slid and wider == 0 and vy * way < 0.0:
				continue
			b.vy = vy
			var d: float = absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them)
			found.append(Vector2(d, vy))
			if must and d >= least and _gets_there(s, b):
				fair.append(found[-1])
		if found.any(func(e: Vector2) -> bool: return e.x >= least) and (not must or not fair.is_empty()):
			break
	var lost: bool = must and fair.is_empty() # too fast for him wherever it goes: then the closest that makes him move
	if not fair.is_empty():
		found = fair
	var most: float = found.reduce(func(m: float, e: Vector2) -> float: return maxf(m, e.x), 0.0)
	least = minf(least, most)
	var want: float = least if lost else (most if soft == 0 else maxf(least, minf(most, AWAY[soft - 1])))
	var good: Array[Vector2] = found.filter(func(e: Vector2) -> bool: return e.x >= maxf(least, want * 0.85) and e.x <= want * 1.15)
	if good.is_empty(): # nothing at that distance: the closest to it that still makes him move
		found = found.filter(func(e: Vector2) -> bool: return e.x >= least)
		found.sort_custom(func(e: Vector2, o: Vector2) -> bool: return absf(e.x - want) < absf(o.x - want))
		good = [found[0]]
	b.vy = good[s.rng.next_int(good.size())].y

# Her own BPM-scaled movement (`move_ai`), played ahead: is her paddle on the ball when it arrives?
func _gets_there(s: OverdriveFight, b: PongBall) -> bool:
	return _short(s, b) < s.half(1) - 3.0

func _short(s: OverdriveFight, b: PongBall) -> float:
	var land: float = PaddleBrain.landing(b, s.TOP, s.BOTTOM)
	var to: float = clampf(land, s.TOP + s.half(1), s.BOTTOM - s.half(1))
	var bpm_k: float = _bpm_scale()
	var top_v: float = (s.lag_speed() if s.lag > 0.0 else clampf(s.bot + s.lead() * 14.0, 190.0, s.cap)) * bpm_k * PaddleBrain.legs(b)
	var accel: float = 2200.0 * bpm_k
	var at: float = s.them
	var v: float = s.speed
	var dt: float = 1.0 / 240.0
	for i in range(ceili(maxf(0.0, 382.0 - b.x) / maxf(1.0, b.vx) / dt)):
		v += clampf(clampf((to - at) * 9.0, -top_v, top_v) - v, -accel * dt, accel * dt)
		at = clampf(at + v * dt, s.TOP + s.half(1), s.BOTTOM - s.half(1))
	return absf(land - at)

func _judge_head(s: OverdriveFight, p: Dictionary) -> void:
	var h: Dictionary = p["head"]
	var t: float = float(p["t"])
	h["t"] = t
	var hit: float = float(h["hit"])
	if (t > 0.0) if hit >= 0.0 else not ((bool(h["bad"]) and t <= 0.0) or t < -late(s)):
		return
	h["done"] = true
	turns += 1
	var mine: int = 2 if hit < 0.0 else (0 if hit < great(s) * HEAD_OD else 1)
	p["mine"] = mine
	p["told"] = clock_time(s)
	p["vx"] = float(p["vx"]) * MINE[mine]
	p["vy"] = float(p["vy"]) * MINE[mine]
	if mine == 2:
		_pop(float(h["x"]), float(h["y"]), "miss")
		if int(osu["combo"]) > 2:
			s.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
		s.emit_sfx("osu_break", 120)
		s.shake = maxf(s.shake, 0.3)
		osu["combo"] = 0
		return
	osu["combo"] = int(osu["combo"]) + 1
	if int(osu["combo"]) == 30:
		s.feat("m-mapper")
	if mine == 1:
		_pop(float(h["x"]), float(h["y"]) - 6.0, "100")

func _log_timing(s: OverdriveFight, kind: String, signed_s: float, win_s: float, grade: String) -> void:
	if not GameUpdater.own_build() or DisplayServer.get_name() == "headless" or OS.has_environment("PONG_TEST"):
		return
	var path: String = "user://mapper_timing.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() == 0:
		f.store_line("map\tkind\tsigned_ms\twin_ms\tgrade\trank\tlag_ms")
	else:
		f.seek_end()
	f.store_line("%s\t%s\t%+.2f\t%.1f\t%s\t%d\t%.1f" % [MapPack.current, kind, signed_s * 1000.0, win_s * 1000.0, grade, rank(s), s.song_lag * 1000.0])
	f.close()

func on_swing(s: OverdriveFight) -> bool:
	if osu.is_empty():
		return false
	if not rx.is_empty():
		return true
	var c: float = clock_time(s)
	var best: Variant = null
	var best_kind: String = "circle"
	var late_w: float = late(s)
	for b in s.balls:
		var q: Variant = b.meta.get("mapper_rail", null)
		var p: Variant = b.meta.get("mapper_path", null)
		var notes: Array = q["R"] if q is Dictionary else ([p["head"]] if p is Dictionary else [])
		for r in notes:
			if not bool(r["done"]):
				var rt: float = float(r["T"]) - c
				r["t"] = rt
				if not bool(r["bad"]) and float(r["hit"]) < 0.0 and rt < WILD and rt > -late_w:
					if best == null or float(r["T"]) < float(best["T"]):
						best = r
						best_kind = "rev_slider" if not (q is Dictionary) else ("own_slider" if r.has("slide") else "circle")
	if best == null:
		return false
	var bt: float = float(best["t"])
	var win: float = great(s) * (HEAD_OD if best_kind == "rev_slider" else 1.0)
	if bt > early(s):
		for b in s.balls:
			if b.vx < 0.0 and b.x < 100.0:
				return false
		best["bad"] = true
		_log_timing(s, best_kind, -bt, win, "early")
		s.emit_sfx("osu_hit", 50)
		return true
	best["hit"] = absf(bt)
	_log_timing(s, best_kind, -bt, win, "300" if absf(bt) < win else "100")
	s.emit_sfx("osu_hit", 110)
	_pop(float(best["x"]), float(best["y"]), "hit", str(best["c"]), int(best["n"]))
	return true

func mercy_keep(s: OverdriveFight, next_score: int) -> int:
	if next_score <= s.limit(0) - 15 or s.ai_id != "mapper" or s.song_name != "move" or not s.has_cursor or int(mods.get("n", 0)) > 0:
		return 0
	s.emit_word("PAS AVANT LE DROP !", "#ff66ab", 4.0, 96.0)
	return 15

# Intentional (owner, 2026-12-26): phase 2 IS the RELAX. He stops the match himself, then an osu! spinner: the player turns the disc, and the song and the map
# run back or forward under his hand to the drop. So the boss can no longer be beaten before it, and the player sees that something happens.
const TAPE_STOP: float = 1.0
const TAPE_LEAD: float = 0.7 # the song starts again just before the drop, under the CLEAR
# Intentional (owner, 2026-12-26): a spinner of osu! lasts a few seconds however fast the hand is, and each turn is felt
# and heard. It takes no HP (owner, same evening: "it does not have to do damage"). SPINS fill the face (CLEAR), the hand goes on until the drop. Behind it, only the arena, stopped, that breaks down with
# the hand: no map, no words. The song played backwards tells that the drop comes.
const SPINS: float = 8.0
const SPIN_FOR: float = 5.0
const SPIN_AT := Vector2(200.0, 140.0)

func _tape_start(s: OverdriveFight) -> void:
	mods["tape"] = {"t": 0.0, "clear": false, "turns": 0.0, "rot": 0.0, "hand": 0.0, "done": -1.0,
		"vel": 0.0, "hits": 0, "kick": 0.0, "bar": float(s.score[0]), "trail": [], "sparks": [], "waves": []}
	s._event("song_tape", {"stop": TAPE_STOP, "to": RX0 - TAPE_LEAD, "for": SPIN_FOR})
	s.talk = {}
	s.emit_sfx("crush")
	s.shake = maxf(s.shake, 0.6)
	s.emit_glitch(0.35)

func _spin(s: OverdriveFight, tp: Dictionary, dt: float) -> void:
	var arm: Vector2 = aim_at(s) - SPIN_AT
	var d: float = 0.0
	if arm.length() > 5.0:
		if tp.has("ang"):
			d = wrapf(arm.angle() - float(tp["ang"]), -PI, PI)
		tp["ang"] = arm.angle()
	tp["turns"] = float(tp["turns"]) + absf(d) / TAU
	tp["hand"] = lerpf(float(tp["hand"]), absf(d) / TAU / dt, 1.0 - exp(-dt / 0.15))
	# The disc is heavy: it follows the hand at once and goes on alone when the hand lets go.
	var v: float = d / dt
	var vel: float = float(tp["vel"])
	tp["vel"] = lerpf(vel, v, 1.0 - exp(-dt / (0.05 if absf(v) >= absf(vel) or v * vel < 0.0 else 0.4)))
	tp["rot"] = float(tp["rot"]) + float(tp["vel"]) * dt
	_spin_feel(s, tp, dt, v)
	while int(tp["hits"]) < floori(float(tp["turns"])):
		_spin_hit(s, tp)

# One turn: it is felt, it is heard, each one higher than the last, and the third one is stronger.
func _spin_hit(s: OverdriveFight, tp: Dictionary) -> void:
	tp["hits"] = int(tp["hits"]) + 1
	var n: int = tp["hits"]
	var strong: bool = n % 3 == 0
	tp["kick"] = 1.3 if strong else 0.8
	s.shake = maxf(s.shake, 0.24 if strong else 0.12)
	s.emit_sfx("osu_hit", 80)
	s.emit_sfx("note", (n - 1) % 12)
	tp["waves"].append(0.0)
	if strong:
		s.emit_sfx("hit", mini(14, 2 + n / 2))
		s.emit_glitch(0.22)
	if n == int(SPINS):
		tp["clear"] = true
		tp["cleared"] = tp["t"]
		tp["kick"] = 1.6
		s.shake = maxf(s.shake, 0.35)
		s.emit_sfx("crush")
		for i in range(40):
			var out: float = TAU * float(i) / 40.0
			_spark(tp, SPIN_AT + Vector2.from_angle(out) * 50.0, Vector2.from_angle(out) * randf_range(180.0, 420.0))
	for i in range(10):
		var way: float = randf() * TAU
		_spark(tp, SPIN_AT + Vector2.from_angle(way) * 46.0, Vector2.from_angle(way) * randf_range(120.0, 260.0))

func _spark(tp: Dictionary, at: Vector2, v: Vector2) -> void:
	var some: Array = tp["sparks"]
	if some.size() < 90:
		some.append({"at": at, "v": v, "a": 0.0, "for": randf_range(0.25, 0.5), "c": ["#ff66ab", "#ffffff", "#ffd23f"][randi() % 3]})

func _spin_feel(s: OverdriveFight, tp: Dictionary, dt: float, v: float) -> void:
	var at: Vector2 = aim_at(s)
	var trail: Array = tp["trail"]
	trail.push_front(at)
	if trail.size() > 60:
		trail.resize(60)
	var fast: float = clampf(absf(v) / TAU / 6.0, 0.0, 1.0)
	if randf() < fast * dt * 150.0: # they fly off the hand, the way it goes
		_spark(tp, at, (at - SPIN_AT).orthogonal().normalized() * -signf(v) * randf_range(90.0, 240.0) + (at - SPIN_AT).normalized() * randf_range(10.0, 90.0))
	if fast > 0.3:
		s.shake = maxf(s.shake, 0.08 * fast)
	tp["kick"] = float(tp["kick"]) * exp(-dt / 0.09)
	tp["bar"] = lerpf(float(tp["bar"]), float(s.score[0]), 1.0 - exp(-dt * 14.0))
	for sp in tp["sparks"]:
		sp["a"] = float(sp["a"]) + dt
		sp["v"] = (sp["v"] as Vector2) * exp(-dt * 3.0)
		sp["at"] = (sp["at"] as Vector2) + (sp["v"] as Vector2) * dt
	tp["sparks"] = (tp["sparks"] as Array).filter(func(q: Dictionary) -> bool: return float(q["a"]) < float(q["for"]))
	tp["waves"] = (tp["waves"] as Array).map(func(w: float) -> float: return w + dt / 0.45).filter(func(w: float) -> bool: return w < 1.0)
	if float(tp["t"]) >= float(tp.get("heard", 0.0)):
		tp["heard"] = float(tp["t"]) + 0.04
		s._event("spin", {"hand": tp["hand"], "u": _tape_u(tp)})
		if fast > 0.05: # the arena cannot stand it
			s.emit_glitch((0.03 + 0.1 * fast) * (0.5 + 0.8 * _tape_u(tp)))

func _tape_u(tp: Dictionary) -> float:
	return clampf((float(tp["t"]) - TAPE_STOP) / SPIN_FOR, 0.0, 1.0)

# True while he holds the match.
func _tape_step(s: OverdriveFight, dt: float) -> bool:
	var tp: Dictionary = mods["tape"]
	var was: float = float(tp["t"])
	var t: float = was + dt
	tp["t"] = t
	s.talk = {}
	s.freeze = maxf(s.freeze, 0.05)
	if t < TAPE_STOP:
		return true
	if was < TAPE_STOP:
		s.balls.clear()
		s.emit_sfx("whoosh")
	if float(tp["done"]) < 0.0:
		_spin(s, tp, dt)
		if _tape_u(tp) < 1.0:
			return true
		s.emit_sfx("osu_hit")
		s.emit_sfx("zap")
		s.shake = maxf(s.shake, 0.3)
	elif t < float(tp["done"]) + TAPE_LEAD + 1.5:
		osu["t"] = float(osu["t"]) + dt
		_spin(s, tp, dt) # Intentional (owner): it still turns until the drop
		var c: float = clock_time(s)
		if t > float(tp["done"]) + 0.15 and c >= RX0 and c < RX0 + 1.0: # before that the time read is still the one of the turned record
			mods.erase("tape")
			_rx_begin(s, RX0)
			rx["had"] = true # the cursor is already there
		return true
	# The record is put down (again, if the machine froze and the start was missed). With no sound to follow, the clock of the match goes there too.
	tp["done"] = t
	osu["t"] = RX0 - TAPE_LEAD - CUE
	osu["has_last"] = false
	s._event("song_tape_end", {"to": RX0 - TAPE_LEAD})
	return true

func _check_rx_event(s: OverdriveFight, dt: float) -> bool:
	if mods.is_empty():
		mods = {"n": 0, "t": 0.0, "luck": s.rng.next() < 0.45, "jump": false, "res": {}}
	var all_rx: bool = force is String and str(force) == "rx"
	mods["t"] = float(mods["t"]) + dt
	if s.ai_id != "mapper" or s.song_name != "move" or not s.has_cursor or s.over:
		return false
	if mods.has("tape"):
		return _tape_step(s, dt)
	if s.intro <= 0.0 and s.hold <= 0.0 and not bool(mods["jump"]) and (float(mods["t"]) > 2.0 if all_rx else s.rage and int(mods["n"]) == 0):
		mods["jump"] = true
		_tape_start(s)
		return true
	var at: float = clock_time(s)
	var u: float = fposmod(at - RX0, LEN)
	var m_n: int = int(mods["n"])
	var m_t: float = float(mods["t"])
	var ready: bool
	if all_rx:
		ready = m_n < 1 or m_t > 20.0
	else:
		ready = m_n == 1 and bool(mods["luck"]) and m_t > 20.0 # sometimes a second one, when the song comes to it
	if u > 0.4 or not ready:
		return false
	return _rx_begin(s, at - u)

func _rx_begin(s: OverdriveFight, c0: float) -> bool:
	_ensure_data()
	mods["n"] = int(mods["n"]) + 1
	s.balls.clear()
	s.talk = {}
	s.wait = 3.0
	s.emit_sfx("zap")
	s.emit_sfx("crush")
	s.emit_glitch(0.5)
	s.shake = 0.4
	var raw_rx: Array = _data.get("MOVE_RX", [])
	var raw_hs: Array = _data.get("MOVE_HS", [])
	var row_at: int = -1
	var nodes: Array = []
	var col_idx: int = 0
	for item in raw_rx:
		row_at += 1
		var ft: float = file_time(float(item[0]))
		if ft <= 1.2 or ft >= OUT - 0.4:
			continue
		var nx: float = OSU_X + float(item[1]) * OSU
		var ny: float = OSU_Y + float(item[2]) * OSU
		var num: int = (int(item[3]) % 9) + 1
		if num == 1:
			col_idx += 1
		var q: Dictionary = {"T": ft, "x": nx, "y": ny, "n": num, "got": -1, "head": -1, "follow": false, "grip": 0.0, "tail": false, "c": SKIN_COLS[col_idx % 4], "z": 0.0, "edge": 1,
			"hs": raw_hs[row_at] if row_at < raw_hs.size() else [[80, "drum-hitnormal!"]]}
		if item.size() >= 7:
			q["z"] = file_time(float(item[4]))
			q["times"] = int(item[5])
			var path_raw: Array = item[6]
			var P: Array = []
			var L_len: float = 0.0
			for i in range(0, path_raw.size(), 2):
				var px: float = OSU_X + float(path_raw[i]) * OSU
				var py: float = OSU_Y + float(path_raw[i + 1]) * OSU
				if not P.is_empty():
					var prev: Array = P[P.size() - 1]
					L_len += Vector2(px - float(prev[0]), py - float(prev[1])).length()
				P.append([px, py, L_len])
			q["P"] = P
			q["L"] = L_len
			# Exact osu! slider ticks (SliderEventGenerator): one per beat / tick_rate along each span, omitting within 10 ms of span ends.
			var span_dur: float = (float(q["z"]) - ft) / float(maxi(1, int(q["times"])))
			var tick_rate: float = maxf(0.5, float(_data.get("TICK_RATE", 1.0)))
			var map_beat: float = 60.0 / maxf(1.0, float(MapPack.info().get("bpm", 202.5)))
			if not _data.get("TEMPOS", []).is_empty():
				map_beat = _grid(float(item[0]) / 1000.0 + LAG).y
			var tick_step: float = map_beat / tick_rate
			var ticks: Array[float] = []
			if span_dur > tick_step + 0.02:
				for sp in range(int(q["times"])):
					var sp_start: float = ft + float(sp) * span_dur
					var sp_end: float = sp_start + span_dur
					var td: float = tick_step
					while td < span_dur - 0.01:
						var tt: float = (sp_start + td) if sp % 2 == 0 else (sp_end - td)
						ticks.append(tt)
						td += tick_step
			ticks.sort()
			q["ticks"] = ticks
			q["tick_i"] = 0
			q["rep_i"] = 1 # next repeat edge to judge (1..times-1)
			q["hits"] = 0
			q["total"] = 2 + ticks.size() + maxi(0, int(q["times"]) - 1)
		nodes.append(q)
	var pre_rx: float = 1.2 - 0.15 * (AR - 5.0)
	var stack_len: float = float(_data.get("STACK", 0.7))
	_osu_stack(nodes, pre_rx, stack_len, CS)
	s.cur_path.clear()
	rx = {"c0": c0, "t": 0.0, "c": 0.0, "i": 0, "combo": 0, "max": 0, "sum": 0, "pops": [], "trail": [], "N": nodes, "bar": float(s.score[0]), "hurt": 0.0, "up": 0.0, "prev_aim": aim_at(s)}
	return true

# Real osu! stacking (OsuBeatmapProcessor): only notes within 3 osu! px within StackLeniency * Preempt shift by StackHeight * Scale * (-6.4, -6.4).
# Intentional (owner, 2026-12-27): on StackLeniency=0 tech maps (e.g. Cyaegha), perfect stacks are spaced logically along incoming/outgoing flow
# (anchoring sliders) so every note stays readable and playable in RELAX without ruining the map's flow.
static func _osu_stack(nodes: Array, pre: float, stack_leniency: float, cs_val: float) -> void:
	if nodes.is_empty():
		return
	var stack_dist: float = 3.0 * OSU
	var start_pos := func(q: Dictionary) -> Vector2:
		return Vector2(float(q["x"]), float(q["y"]))
	var end_pos := func(q: Dictionary) -> Vector2:
		if q.has("P") and int(q["times"]) % 2 == 1:
			var ep: Array = q["P"][-1]
			return Vector2(float(ep[0]), float(ep[1]))
		return Vector2(float(q["x"]), float(q["y"]))
	if stack_leniency <= 0.01:
		var box_min := Vector2(OSU_X + BIG, OSU_Y + BIG)
		var box_max := Vector2(OSU_X + 512.0 * OSU - BIG, OSU_Y + 384.0 * OSU - BIG)
		var idx: int = 0
		while idx < nodes.size():
			var run_end: int = idx
			var base_p: Vector2 = start_pos.call(nodes[idx])
			while run_end + 1 < nodes.size():
				var dt: float = float(nodes[run_end + 1]["T"]) - float(nodes[run_end]["T"])
				if dt <= pre * 0.7 and start_pos.call(nodes[run_end + 1]).distance_to(base_p) < stack_dist:
					run_end += 1
				else:
					break
			var cnt: int = run_end - idx + 1
			if cnt >= 2:
				var v_in := Vector2.ZERO
				if idx > 0:
					var dv: Vector2 = base_p - end_pos.call(nodes[idx - 1])
					if dv.length() > 2.0:
						v_in = dv.normalized()
				var v_out := Vector2.ZERO
				var last_n: Dictionary = nodes[run_end]
				if last_n.has("P") and (last_n["P"] as Array).size() >= 2:
					var p0: Array = last_n["P"][0]
					var p1: Array = last_n["P"][1]
					var dv: Vector2 = Vector2(float(p1[0]) - float(p0[0]), float(p1[1]) - float(p0[1]))
					if dv.length() > 0.5:
						v_out = dv.normalized()
				elif run_end + 1 < nodes.size():
					var dv: Vector2 = start_pos.call(nodes[run_end + 1]) - base_p
					if dv.length() > 2.0:
						v_out = dv.normalized()
				var dir: Vector2 = (v_in + v_out).normalized() if (v_in != Vector2.ZERO and v_out != Vector2.ZERO and v_in.dot(v_out) > -0.5) else (v_in if v_in != Vector2.ZERO else (v_out if v_out != Vector2.ZERO else Vector2(-1.0, -1.0).normalized()))
				var is_burst: bool = (float(nodes[run_end]["T"]) - float(nodes[idx]["T"])) / float(cnt - 1) < B * 0.35
				var step_px: float = (14.0 if is_burst else 18.0) * OSU
				var anchor_last: bool = last_n.has("P") and not nodes[idx].has("P") # C->C->L: anchor slider, lead circles smoothly into its head
				for k in range(cnt):
					var shift_k: float = -float(cnt - 1 - k) if anchor_last else (float(k) - float(cnt - 1) * 0.5)
					if absf(shift_k) < 1e-4:
						continue
					var target_p: Vector2 = (base_p + dir * (shift_k * step_px)).clamp(box_min, box_max)
					var delta: Vector2 = target_p - base_p
					var q: Dictionary = nodes[idx + k]
					q["x"] = float(q["x"]) + delta.x
					q["y"] = float(q["y"]) + delta.y
					for pt in q.get("P", []):
						pt[0] = float(pt[0]) + delta.x
						pt[1] = float(pt[1]) + delta.y
			idx = run_end + 1
		return
	var stack_thresh: float = pre * stack_leniency
	var heights: Array[int] = []
	heights.resize(nodes.size())
	heights.fill(0)
	for i in range(nodes.size() - 1, 0, -1):
		if heights[i] != 0:
			continue
		var cur_i: int = i
		var n: int = i
		var is_slider_i: bool = nodes[cur_i].has("P")
		if not is_slider_i:
			while n > 0:
				n -= 1
				var end_n: float = maxf(float(nodes[n]["T"]), float(nodes[n]["z"]))
				if float(nodes[cur_i]["T"]) - end_n > stack_thresh:
					break
				if nodes[n].has("P") and end_pos.call(nodes[n]).distance_to(start_pos.call(nodes[cur_i])) < stack_dist:
					var off: int = heights[cur_i] - heights[n] + 1
					for j in range(n + 1, i + 1):
						if end_pos.call(nodes[n]).distance_to(start_pos.call(nodes[j])) < stack_dist:
							heights[j] -= off
					break
				if start_pos.call(nodes[n]).distance_to(start_pos.call(nodes[cur_i])) < stack_dist:
					heights[n] = heights[cur_i] + 1
					cur_i = n
		else:
			while n > 0:
				n -= 1
				if float(nodes[cur_i]["T"]) - float(nodes[n]["T"]) > stack_thresh:
					break
				if end_pos.call(nodes[n]).distance_to(start_pos.call(nodes[cur_i])) < stack_dist:
					heights[n] = heights[cur_i] + 1
					cur_i = n
	var scale: float = (1.0 - 0.7 * (cs_val - 5.0) / 5.0) / 2.0
	var step_v := Vector2(-6.4, -6.4) * scale * OSU
	for i in range(nodes.size()):
		if heights[i] == 0:
			continue
		var d: Vector2 = step_v * float(heights[i])
		nodes[i]["x"] = float(nodes[i]["x"]) + d.x
		nodes[i]["y"] = float(nodes[i]["y"]) + d.y
		for pt in nodes[i].get("P", []):
			pt[0] = float(pt[0]) + d.x
			pt[1] = float(pt[1]) + d.y

# Intentional (owner, 2026-12-26): a stack is two notes that are on the screen TOGETHER and almost at the same place. Those are pushed apart.
# A note that comes back to a place after the other one was played stays there, and so does everything else of the map.
# Each object is its points, the head first, as seen on the screen; from / to: when it is played; see: how long before it is shown.
static func _spread(objs: Array, from: Array, to: Array, see: float, near: float, gap: float, box: Rect2) -> Array[Vector2]:
	var moves: Array[Vector2] = []
	moves.resize(objs.size())
	moves.fill(Vector2.ZERO)
	var pairs: Array = []
	for i in range(1, objs.size()):
		for j in range(i - 1, maxi(-1, i - 6), -1):
			if float(from[i]) - see < float(to[j]) and objs[i][0].distance_to(objs[j][0]) < near:
				# a burst (quarters) stays a burst, in its own direction: only a little wider
				var burst: bool = float(from[i]) - float(from[j]) < B * 0.3 * float(i - j)
				pairs.append([i, j, minf(gap, near * 0.55 * float(i - j)) if burst else gap])
	for turn in range(16):
		var calm: bool = true
		for one in pairs:
			var a: Vector2 = objs[one[0]][0] + moves[one[0]]
			var z: Vector2 = objs[one[1]][0] + moves[one[1]]
			var d: float = a.distance_to(z)
			var want: float = one[2]
			if d < want - 0.5:
				calm = false
				var dir: Vector2
				if d > 0.5:
					dir = (a - z) / d
				else:
					# Logical flow direction for perfect stacks (01:09:635, C->L) instead of arbitrary angle.
					var i_idx: int = int(one[0])
					var j_idx: int = int(one[1])
					var flow := Vector2.ZERO
					if j_idx > 0:
						var dv: Vector2 = objs[j_idx][0] - objs[j_idx - 1][0]
						if dv.length() > 1.0:
							flow += dv.normalized()
					if i_idx + 1 < objs.size():
						var dv: Vector2 = objs[i_idx + 1][0] - objs[i_idx][0]
						if dv.length() > 1.0:
							flow += dv.normalized()
					if flow.length() < 0.2 and objs[i_idx].size() > 1:
						var dv: Vector2 = objs[i_idx][-1] - objs[i_idx][0]
						if dv.length() > 1.0:
							flow = dv.normalized()
					dir = flow.normalized() if flow.length() > 0.2 else Vector2.from_angle(float(i_idx) * 2.4)
				var push: Vector2 = dir * (want - d)
				moves[one[0]] += push * 0.6
				moves[one[1]] -= push * 0.4
		for i in range(objs.size()): # what was pushed stays in the field
			if moves[i] != Vector2.ZERO:
				var room: Rect2 = box
				for pt in objs[i]:
					room = room.expand(pt)
				for pt in objs[i]:
					var at: Vector2 = pt + moves[i]
					moves[i] += at.clamp(room.position, room.end) - at
		if calm:
			break
	return moves

# Where the ball of a RELAX slider is.
func _rx_ball(n: Dictionary, c: float) -> Vector2:
	var times: int = int(n["times"])
	var u: float = clampf((c - float(n["T"])) / maxf(1e-4, float(n["z"]) - float(n["T"])), 0.0, 1.0) * float(times)
	var turn: int = mini(times - 1, int(floor(u)))
	var frac: float = u - float(turn)
	return _at_path(n, float(n["L"]) * (1.0 - frac if turn % 2 == 1 else frac))

# The sound of one click of the map. Intentional (owner): it leaves early by the delay of the sound card, so it is heard on the beat.
func _rx_sound(s: OverdriveFight, n: Dictionary, edge: int) -> void:
	var hs: Array = n["hs"]
	if edge < hs.size():
		for k in range(1, hs[edge].size()):
			s.emit_sfx("map:" + str(hs[edge][k]), int(hs[edge][0]))

# What the boss has lost so far: a bit at each good click, and he takes some back at a miss. Intentional (owner, 2026-12-26): 5 PV at the very most, C B A S = 1, 2, 3, 5.
func _rx_pv() -> float:
	var done: int = 0
	for n in rx["N"]:
		done += int(int(n["got"]) >= 0)
	return _pv_of(float(rx["sum"]) / float(300 * maxi(1, done))) * float(done) / float(maxi(1, rx["N"].size()))

static func _pv_of(acc: float) -> float:
	var from := Vector2.ZERO
	for to in [Vector2(0.6, 1.0), Vector2(0.76, 2.0), Vector2(0.88, 3.0), Vector2(0.95, 5.0)]:
		if acc < to.x:
			return lerpf(from.y, to.y, (acc - from.x) / (to.x - from.x))
		from = to
	return 5.0

func _rx_break() -> void:
	rx["combo"] = 0

static func _seg_dist(pt: Vector2, segs: Array[Vector2]) -> float:
	if segs.size() <= 1:
		return pt.distance_to(segs[0])
	var best: float = INF
	for k in range(1, segs.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(pt, segs[k - 1], segs[k])
		best = minf(best, pt.distance_to(near))
	return best

func _rx_play(s: OverdriveFight, dt: float) -> void:
	radius = BIG
	s.talk = {}
	s.wait = 2.0
	rx["t"] = float(rx["t"]) + dt
	osu["t"] = float(osu["t"]) + dt
	var c: float = clock_time(s) - float(rx["c0"])
	rx["c"] = c
	var lead: float = clampf(s.song_lag + 0.005, 0.012, 0.08)
	# Exact osu! OD hit windows (OsuHitWindows.cs): 300 = floor(80 - 6*OD) - 0.5 ms, miss = floor(200 - 10*OD) - 0.5 ms.
	var w300: float = (floorf(80.0 - 6.0 * OD) - 0.5) / 1000.0
	var w50: float = (floorf(200.0 - 10.0 * OD) - 0.5) / 1000.0
	rx["hurt"] = maxf(0.0, float(rx["hurt"]) - dt * 6.0)
	rx["up"] = maxf(0.0, float(rx["up"]) - dt * 6.0)
	rx["bar"] = lerpf(float(rx["bar"]), minf(float(s.limit(0) - 1), float(s.score[0]) + _rx_pv()), 1.0 - exp(-dt * 14.0))
	var pops: Array = rx["pops"]
	var kept_pops: Array = []
	for p in pops:
		var before: float = float(p["a"])
		p["a"] = before + dt
		if str(p["t"]) == "hit" and before < FLY and float(p["a"]) >= FLY:
			rx["hurt"] = 1.0
		if float(p["a"]) < 0.6:
			kept_pops.append(p)
	rx["pops"] = kept_pops
	var cur_aim: Vector2 = aim_at(s)
	var trail: Array = rx["trail"]
	trail.push_front(cur_aim)
	if trail.size() > 40:
		trail.resize(40)
	# Build unaccumulated cursor polyline from previous tick through all raw OS mouse events to cur_aim.
	var prev_aim: Vector2 = rx.get("prev_aim", cur_aim)
	var segs: Array[Vector2] = [prev_aim]
	for raw_p in s.cur_path:
		var ap: Vector2 = raw_p if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(raw_p.x), raw_p.y)
		if ap.distance_squared_to(segs[-1]) > 0.01:
			segs.append(ap)
	s.cur_path.clear()
	if cur_aim.distance_squared_to(segs[-1]) > 0.01:
		segs.append(cur_aim)
	rx["prev_aim"] = cur_aim
	var N_arr: Array = rx["N"]
	var i_idx: int = int(rx["i"])
	for i in range(i_idx, N_arr.size()):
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
			if c >= nT - lead and _seg_dist(Vector2(nx, ny), segs) <= radius + 0.5:
				n["head"] = 300 if c <= nT + w300 else 100
				rx["combo"] = int(rx["combo"]) + 1
				rx["up"] = 1.0
				_rx_sound(s, n, 0)
				rx["pops"].append({"x": nx, "y": ny, "t": "hit", "c": str(n["c"]), "k": "s" if slide else "", "a": minf(0.0, c - nT)})
				if slide:
					n["hits"] = int(n["hits"]) + 1
					n["follow"] = true # immediate 2.4x follow area (also covers late-head catch-up like osu!lazer SliderInputManager)
					if c >= nT:
						n["grip"] = 1.0
				else:
					got = int(n["head"])
			elif c > nT + w50:
				n["head"] = 0
				if int(rx["combo"]) > 9:
					s.emit_sfx("osu_break", 100)
				_rx_break()
				if not slide:
					got = 0
		if slide and c >= nT: # real osu! slider tracking: 2.4x while tracking, 1.0x to catch/recatch, ticks, repeats, -36 ms tail leniency
			var at_b: Vector2 = _rx_ball(n, c)
			var track_r: float = radius * (2.4 if bool(n["follow"]) else 1.0) + 0.5
			n["follow"] = _seg_dist(at_b, segs) <= track_r
			n["grip"] = move_toward(float(n["grip"]), 1.0 if bool(n["follow"]) else 0.0, dt / 0.12)
			# Slider ticks
			var ticks: Array = n["ticks"]
			var ti: int = int(n["tick_i"])
			while ti < ticks.size() and c >= float(ticks[ti]):
				if bool(n["follow"]):
					n["hits"] = int(n["hits"]) + 1
					rx["combo"] = int(rx["combo"]) + 1
					rx["up"] = 1.0
				else:
					if int(rx["combo"]) > 9:
						s.emit_sfx("osu_break", 100)
					_rx_break()
				ti += 1
			n["tick_i"] = ti
			# Repeat edge hitsounds (early by lead) and judgement
			var times_n: int = int(n["times"])
			var edge: int = int(n["edge"])
			if edge <= times_n and c >= lerpf(nT, float(n["z"]), float(edge) / float(times_n)) - lead:
				n["edge"] = edge + 1
				if bool(n["follow"]):
					_rx_sound(s, n, edge)
			var rep_i: int = int(n["rep_i"])
			while rep_i < times_n and c >= lerpf(nT, float(n["z"]), float(rep_i) / float(times_n)):
				if bool(n["follow"]):
					n["hits"] = int(n["hits"]) + 1
					rx["combo"] = int(rx["combo"]) + 1
					rx["up"] = 1.0
				else:
					if int(rx["combo"]) > 9:
						s.emit_sfx("osu_break", 100)
					_rx_break()
				rep_i += 1
			n["rep_i"] = rep_i
			# Exact osu! LegacyLastTickOffset (-36 ms, clamped to half duration)
			var tail_t: float = maxf(nT + (float(n["z"]) - nT) * 0.5, float(n["z"]) - 0.036)
			if not bool(n["tail"]) and bool(n["follow"]) and c >= tail_t:
				n["tail"] = true
				n["hits"] = int(n["hits"]) + 1
			if c >= float(n["z"]) and int(n["head"]) >= 0:
				var h_cnt: int = int(n["hits"])
				var tot_cnt: int = maxi(2, int(n["total"]))
				got = 300 if h_cnt >= tot_cnt else (100 if h_cnt > 0 else 0)
				nx = at_b.x
				ny = at_b.y
				if bool(n["tail"]):
					rx["combo"] = int(rx["combo"]) + 1
					rx["up"] = 1.0
		rx["max"] = maxi(int(rx["max"]), int(rx["combo"]))
		if got < 0:
			continue
		n["got"] = got
		rx["sum"] = int(rx["sum"]) + got
		if got < 300:
			rx["pops"].append({"x": nx, "y": ny, "t": "100" if got == 100 else "miss", "a": 0.0})
	rx["i"] = i_idx
	if c < OUT and float(rx["t"]) < OUT + 4.0:
		return
	var total_n: int = maxi(1, N_arr.size())
	var acc: float = float(rx["sum"]) / float(300 * total_n)
	var k: int = 0 if acc >= 0.95 else (1 if acc >= 0.88 else (2 if acc >= 0.76 else (3 if acc >= 0.6 else 4)))
	var pv: int = mini(floori(_rx_pv() + 0.001), maxi(0, s.limit(0) - 1 - s.score[0]))
	var grades: String = "SABCD"
	var grade_cols: Array[String] = [ArcadeGfx.P["sun"], ArcadeGfx.P["ok"], "#7fb8ff", "#c38bff", "#ff3b4f"]
	var hits := [0, 0, 0]
	for note in N_arr:
		var got := int(note["got"])
		hits[0 if got == 300 else (1 if got == 100 else 2)] += 1
	var max_combo: int = int(rx["max"])
	rx.clear()
	osu["has_last"] = false
	mods["t"] = 0.0
	mods["back"] = 0.0
	s.emit_sfx("zap")
	mods["res"] = {"g": grades[k], "c": grade_cols[k], "acc": acc, "max": max_combo, "pv": pv, "hits": hits}
	if s.ai_id == "mapper":
		s._event("map_result", mods["res"])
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

func start(s: OverdriveFight) -> void:
	_ensure_data()
	s.active_cheats["mapper"] = 7.0
	osu = {"n": 0, "combo": 0, "t": 0.0, "pops": [], "last": 0.0, "has_last": false, "gear": 0, "since": 0, "kind": "", "shape": -1, "by": str(MapPack.info()["mapper"])}
	for b in s.balls:
		b.meta.erase("mapper_path")
		b.meta.erase("mapper_rail")
		b.meta["mapper_way"] = 0

# First map enters with the same block-by-block glitch reconstruction as the second map (owner, 2026-12-27).
func first_map(s: OverdriveFight) -> void:
	map_from = turns
	start(s)
	mods = {"n": 0, "t": 0.0, "luck": s.rng.next() < 0.45, "jump": false, "res": {}, "back": 0.0}
	s.hold = 0.0
	s.freeze = 0.1

# He keeps his level and his phase. The RELAX of the first map counts: he can be beaten now, and this one has its own only sometimes, like before.
func next_map(s: OverdriveFight) -> void:
	map_from = turns
	start(s)
	mods = {"n": 1, "t": 0.0, "luck": s.rng.next() < 0.45, "jump": true, "res": {}, "back": 0.0}
	s.freeze = 0.1

func step(s: OverdriveFight, dt: float) -> void:
	if osu.is_empty():
		return
	_heat_up(s)
	if s.ai_id == "mapper":
		s.active_cheats["mapper"] = maxf(float(s.active_cheats.get("mapper", 0.0)), 1.0)
	if not rx.is_empty():
		_rx_play(s, dt)
		return
	if mods.has("back"): # the match waits for the whole arena, then the ball goes
		var step_was: int = int(float(mods["back"]) / BACK_FOR * 6.0)
		mods["back"] = float(mods["back"]) + dt
		if float(mods["back"]) < BACK_FOR:
			s.freeze = maxf(s.freeze, dt * 2.0)
			if int(float(mods["back"]) / BACK_FOR * 6.0) > step_was: # one more piece of it holds
				s.emit_sfx("note", step_was * 2)
				s.emit_sfx("hit", step_was)
			return
		mods.erase("back")
		s.freeze = 0.0
		s.hold = BACK_HOLD
		s.emit_sfx("crush")
		s.shake = maxf(s.shake, 0.3)
		s.emit_glitch(0.3)
		return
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
				s.them += clampf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them, -420.0 * dt, 420.0 * dt)
		if b.vx < 0.0:
			b.meta.erase("legs")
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
					# Make a Move keeps its wave, now and then (owner)
					osu["wave_now"] = MapPack.current == "make-a-move" and osu.get("kind", "") != "wave" and not _calm(c + 0.25) and s.rng.next_int(WAVE_ONE_IN) == 0
					var cp: Variant = _phrase(s, b, c) if only.is_empty() and not bool(osu["wave_now"]) else null
					if cp == null:
						cp = _curve(s, b, c, false)
					if cp == null:
						cp = _burst(s, b, c)
					if cp == null and (TRUE_NOTES or not _calm(c + 0.25)):
						cp = _plain(s, b, c)
					if cp != null:
						b.meta["mapper_path"] = cp
						_lands(cp)
				else:
					osu["since"] = int(osu.get("since", 0)) + 1
					if (force is bool and force == true) or (force == null and int(osu["since"]) > REST - heat and s.rng.next() < REVERSE[heat]):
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
			if not bool(p["head"]["done"]):
				_judge_head(s, p)
			b.vy = 0.0
			if p.has("chain"):
				var here: Vector2 = _leg(p, c)
				b.x = here.x
				b.y = here.y
				p["on"] = pt <= 0.0
				for r in p["R"]:
					r["t"] = float(r["T"]) - c
					if not bool(r["done"]) and c >= float(r["T"]):
						r["done"] = true
						s.emit_sfx("osu_hit", 45)
						_pop(float(r["x"]), float(r["y"]), "hit", str(r["c"]), int(r["n"]))
					if bool(r["done"]) and r.has("slide") and int(r["slide"]["times"]) > 1:
						var times_n: int = int(r["slide"]["times"])
						var sdur: float = maxf(1e-4, float(r["slide"].get("shown", r["slide"]["for"])))
						var edge: int = int(r.get("edge", 1))
						while edge < times_n and c >= float(r["T"]) + sdur * float(edge) / float(times_n):
							r["edge"] = edge + 1
							s.emit_sfx("osu_hit", 50)
							edge += 1
				if c >= float(p["T1"]):
					b.vx = float(p["vx"])
					b.vy = float(p["vy"])
					b.x = float(p["P"][0][0]) + b.vx * (c - float(p["T1"]))
					b.y = float(p["P"][0][1]) + b.vy * (c - float(p["T1"]))
					b.meta["mapper_sync"] = true
					b.meta["mapper_told"] = float(p["age"]) if TELL <= 0.0 or grow(s) < 0.4 else minf(TELL, float(p["age"]))
					b.meta.erase("mapper_path")
					s.emit_sfx("whoosh")
			elif pt > 0.0:
				var span0: float = float(p["T0"]) - float(p["c0"])
				var u0: float = clampf((c - float(p["c0"])) / (span0 if absf(span0) > 1e-6 else 1.0), 0.0, 1.0)
				var p0: Array = p["P"][0]
				b.x = float(p["bx"]) + (float(p0[0]) - float(p["bx"])) * u0
				b.y = float(p["by"]) + (float(p0[1]) - float(p["by"])) * u0
			else:
				if not bool(p["on"]):
					p["on"] = true
					if not bool(p["rev"]): # on a reverse the click makes the sound: both together were a double click
						s.emit_sfx("osu_hit", 45)
				var span1: float = float(p["T1"]) - float(p["T0"])
				var u1: float = clampf((c - float(p["T0"])) / (span1 if absf(span1) > 1e-6 else 1.0), 0.0, 1.0)
				var lap: float = span1 * (0.5 if bool(p["rev"]) else 1.0)
				var out: float = Vector2(float(p["vx"]), float(p["vy"])).length() * lap / maxf(1.0, float(p["L"]))
				p["d"] = float(p["L"]) * ((2.0 * u1 if u1 < 0.5 else 1.0 - _flow(2.0 * u1 - 1.0, out)) if bool(p["rev"]) else _flow(u1, out))
				if bool(p["rev"]) and u1 >= 0.5 and not bool(p["half"]):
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
					b.meta["mapper_told"] = float(p["age"]) if TELL <= 0.0 or grow(s) < 0.4 else minf(TELL, float(p["age"]))
					b.x += b.vx * w_rem
					b.y += b.vy * w_rem
					b.meta.erase("mapper_path")
					if bool(p["rev"]):
						b.meta["mapper_way"] = -1
						var mine: int = int(p["mine"])
						b.meta["mapper_told"] = c - float(p.get("told", c)) # seconds since the arrow told him how it comes back
						b.fire = 1 if mine == 2 else 0
						b.clear_miss()
						b.trail.clear()
						if mine > 0:
							s.emit_word("GROSSE MINE !" if mine == 2 else "MINE !", MINE_COL[mine], 5.0 if mine == 2 else 3.0, 96.0)
							s.emit_sfx("smash")
							s.emit_bang(b.x, b.y, MINE_COL[mine], 2 + mine)
							s.shake = maxf(s.shake, 0.3 * float(mine))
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
	g.slider_body(pts, radius * 2.0, Color.from_string(SKIN_BORDER, Color.WHITE))
	g.global_alpha = 1.0

# The follow points of HIS skin (owner: never drawn by us), with the timing of osu!: one every 32 units of the map, on its way
# 0.8 s before the cursor passes there. His picture is empty for the first 0.4 s, then a thin line that fades behind.
func _follow_points(gfx: ArcadeGfx, g: Canvas2D, a: Vector2, z: Vector2, from_t: float, to_t: float) -> void:
	var tex: Texture2D = gfx.get_img("osu-point")
	if tex == null:
		return
	var one: float = radius / 36.48
	var way: Vector2 = z - a
	var dist: float = way.length()
	var w: float = 128.0 / 73.0 * 36.5 * one * 1.14
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	var d: float = 48.0 * one
	g.image_smoothing = true
	while d < dist - 32.0 * one:
		var left: float = lerpf(from_t, to_t, d / dist)
		if left < 0.4 and left > -0.2:
			var at: Vector2 = a + way * (d / dist)
			g.save()
			g.translateXY(at.x, at.y)
			g.rotateRad(way.angle())
			g.global_alpha = clampf(1.0 + left / 0.4, 0.0, 1.0)
			g.draw_image_tinted(tex, -w * 0.5, -h * 0.5, w, h, null)
			g.restore()
		d += 32.0 * one
	g.image_smoothing = false
	g.global_alpha = 1.0

func _draw_circle(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, num: int, col: String, alpha: float, z: float = 1.0, kind: String = "") -> void:
	var w: float = radius * 2.0 * z
	g.global_alpha = alpha
	# Intentional (owner): they shone too much. A dark disc under the skin, and a grey ring: white on white made a halo.
	var tint: Color = Color.from_string(col, Color.WHITE)
	g.disc(px(x), y, w * 0.49, "#" + tint.darkened(0.62).to_html(false))
	_skin_pic(gfx, g, kind + "circle", x, y, w, "#" + tint.darkened(0.3).to_html(false))
	_skin_pic(gfx, g, ("s" if not kind.is_empty() else "") + "over", x, y, w, SOFT)
	if num > 0:
		_skin_pic(gfx, g, "n%d" % num, x, y, w * 0.34)

# The objects of a run, the first one on top. "ring" draws the circle that closes: only on what the player clicks.
func _draw_run(gfx: ArcadeGfx, g: Canvas2D, R_arr: Array, c: float, pre: float, ring: Callable) -> void:
	for i in range(1, R_arr.size()):
		var ra: Dictionary = R_arr[i - 1]
		var rz: Dictionary = R_arr[i]
		var ax: float = float(ra["x"])
		var ay: float = float(ra["y"])
		var at_t: float = float(ra["T"])
		if ra.has("slide"):
			at_t += float(ra["slide"].get("shown", ra["slide"]["for"]))
			if int(ra["slide"]["times"]) % 2 == 1:
				var end_pt: Array = ra["slide"]["P"][-1]
				ax = float(end_pt[0])
				ay = float(end_pt[1])
		_follow_points(gfx, g, Vector2(px(ax), ay), Vector2(px(float(rz["x"])), float(rz["y"])), at_t - c, float(rz["T"]) - c)
	for i in range(R_arr.size() - 1, -1, -1):
		var rn: Dictionary = R_arr[i]
		var r_left: float = float(rn["T"]) - c
		if rn.has("slide") and r_left < pre and c < float(rn["T"]) + float(rn["slide"].get("shown", rn["slide"]["for"])): # a jump slider is a slider
			var sl: Dictionary = rn["slide"]
			var sl_a: float = clampf((pre - r_left) / 0.08, 0.0, 1.0)
			_draw_body(g, sl, float(sl["L"]), sl_a)
			var times_n: int = int(sl["times"])
			if times_n > 1:
				var sP: Array = sl["P"]
				var sdur: float = maxf(1e-4, float(sl.get("shown", sl["for"])))
				var span_cur: int = 0 if c < float(rn["T"]) else mini(times_n - 1, int(floor(clampf((c - float(rn["T"])) / sdur, 0.0, 0.9999) * float(times_n))))
				var rem_reps: int = times_n - 1 - span_cur
				var u_b: float = fposmod((c - G) / B, 1.0)
				var aw: float = radius * 1.5 * (1.3 - 0.3 * u_b)
				g.global_alpha = sl_a
				if rem_reps >= (1 if span_cur % 2 == 0 else 2):
					var pz: Array = sP[sP.size() - 1]
					var bi: int = maxi(0, sP.size() - 2)
					while bi > 0 and Vector2((float(sP[bi][0]) - float(pz[0])) * _wide, float(sP[bi][1]) - float(pz[1])).length() < 6.0:
						bi -= 1
					var pw: Array = sP[bi]
					_skin_pic(gfx, g, "arrow", float(pz[0]), float(pz[1]), aw, null, atan2(float(pw[1]) - float(pz[1]), (float(pw[0]) - float(pz[0])) * _wide))
				if times_n >= 3 and rem_reps >= (1 if span_cur % 2 == 1 else 2):
					var p0: Array = sP[0]
					var fi: int = mini(1, sP.size() - 1)
					while fi < sP.size() - 1 and Vector2((float(sP[fi][0]) - float(p0[0])) * _wide, float(sP[fi][1]) - float(p0[1])).length() < 6.0:
						fi += 1
					var p1: Array = sP[fi]
					_skin_pic(gfx, g, "arrow", float(p0[0]), float(p0[1]), aw, null, atan2(float(p1[1]) - float(p0[1]), (float(p1[0]) - float(p0[0])) * _wide))
				g.global_alpha = 1.0
		if bool(rn["done"]) or float(rn["hit"]) >= 0.0 or r_left > pre:
			continue
		var is_bad: bool = bool(rn["bad"])
		var ca: float = clampf((pre - r_left) / (pre * 0.35), 0.0, 0.5 if is_bad else 1.0)
		_draw_circle(gfx, g, float(rn["x"]), float(rn["y"]), int(rn["n"]), "#5a6070" if is_bad else str(rn["c"]), ca)
		if not is_bad and ring.is_valid():
			ring.call(float(rn["x"]), float(rn["y"]), r_left, str(rn["c"]))

func draw(s: OverdriveFight, r: PongArenaRenderer, _now: float) -> void:
	if osu.is_empty() or is_rx_active():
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
	var kiai: bool = tc > KIAI and tc < KIAI_END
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
	var br: Dictionary = _break_at(c)
	if not br.is_empty() and s.intro <= 0.0 and not s.over:
		var left_s: float = float(br["left"])
		var u_br: float = float(br["u"])
		var fade: float = minf(clampf((tc - float(br["from"])) / 0.35, 0.0, 1.0), clampf(left_s / 0.4, 0.0, 1.0))
		if fade > 0.01:
			_wide = 1.0
			g.global_alpha = 0.22 * fade
			var bar_w: float = 110.0 * (1.0 - u_br)
			gfx.rect(200.0 - bar_w * 0.5, 160.0, bar_w, 2.0, "#ffffff")
			g.global_alpha = 0.28 * fade
			gfx.mid("PAUSE", 200.0, 128.0, "#c8bbd4", 1.0)
			if left_s > 0.35:
				gfx.mid("%d" % ceili(left_s), 200.0, 141.0, "#ffffff", 2.0)
				g.set_stroke("#ffffff")
				g.line_width = 1.6
				for side in [-1.0, 1.0]:
					g.begin_path()
					g.move_to(200.0 + side * 24.0, 142.0)
					g.line_to(200.0 + side * 30.0, 147.0)
					g.line_to(200.0 + side * 24.0, 152.0)
					g.stroke()
				g.line_width = 1.0
			_wide = PongArenaRenderer.WIDE if spread else 1.0
			g.global_alpha = 1.0
	var draw_ring := func(rx_x: float, rx_y: float, rt: float, col: String) -> void:
		if rt <= 0.0:
			return
		g.global_alpha = clampf((pre - rt) / (pre * 0.4), 0.0, 0.75)
		_skin_pic(gfx, g, "ring", rx_x, rx_y, radius * 2.0 * (1.0 + 3.0 * clampf(rt / pre, 0.0, 1.0)), col)
	var has_rev: bool = false
	var has_rail: bool = false
	for b in s.balls:
		var p_val: Variant = b.meta.get("mapper_path", null)
		var q_val: Variant = b.meta.get("mapper_rail", null)
		if p_val is Dictionary:
			var p: Dictionary = p_val
			if bool(p["rev"]):
				has_rev = true
			var a: float = clampf(float(p["age"]) * 7.0, 0.0, 1.0)
			var grow: float = float(p["L"]) # Intentional (owner): the whole way is seen at once, to know where it goes
			var P: Array = p["P"]
			var end_pt: Array = P[P.size() - 1]
			var ex: float = float(end_pt[0])
			var ey: float = float(end_pt[1])
			if p.has("chain"): # he plays it: no ring to click
				_draw_run(gfx, g, p["R"], c, pre, Callable())
			else:
				_draw_body(g, p, grow, a)
			if bool(p["rev"]) and not bool(p["half"]) and grow >= float(p["L"]):
				var f_idx: int = maxi(0, P.size() - 6)
				var fx: float = float(P[f_idx][0])
				var fy: float = float(P[f_idx][1])
				var u_b: float = fposmod((c - G) / B, 1.0)
				g.global_alpha = a
				_skin_pic(gfx, g, "arrow", ex, ey, radius * 1.5 * (1.3 - 0.3 * u_b), null, atan2(fy - ey, (fx - ex) * _wide))
			if bool(p["on"]) if bool(p["rev"]) else _told(s, p, c): # his own slider shows the way out: it shoots hard
				var th: float = atan2(float(p["vy"]), float(p["vx"]) * _wide)
				var ax: float = float(P[0][0]) if bool(p["rev"]) else ex
				var ay: float = float(P[0][1]) if bool(p["rev"]) else ey
				g.save()
				g.translateXY(px(ax), ay)
				g.rotateRad(th)
				var mine: int = int(p["mine"])
				g.set_line_dash([3.0, 5.0])
				g.line_width = 1.4 + 0.9 * float(mine)
				g.set_stroke(MINE_COL[mine])
				g.global_alpha = 0.6 * a
				g.begin_path()
				g.move_to(radius + 3.0, 0.0)
				g.line_to(radius + 28.0, 0.0)
				g.stroke()
				g.set_line_dash([])
				g.line_width = 2.0 + 1.2 * float(mine)
				g.global_alpha = 0.85 * a
				g.begin_path()
				g.move_to(radius + 28.0, -4.0)
				g.line_to(radius + 33.0, 0.0)
				g.line_to(radius + 28.0, 4.0)
				g.stroke()
				g.restore()
			if p.has("chain"):
				pass
			elif not bool(p["on"]):
				var head: Dictionary = p["head"]
				if float(head["hit"]) < 0.0:
					var bad: bool = bool(head["bad"])
					_draw_circle(gfx, g, float(P[0][0]), float(P[0][1]), int(p["n"]), "#5a6070" if bad else str(p["c"]), a * (0.5 if bad else 1.0), 1.0, "s")
					if not bad:
						draw_ring.call(float(P[0][0]), float(P[0][1]), float(p["T0"]) - c, str(p["c"]))
			else:
				g.global_alpha = 1.0
				_skin_pic(gfx, g, "follow", b.x, b.y, radius * 3.3, SOFT)
				_skin_pic(gfx, g, "ball", b.x, b.y, radius * 4.0, SOFT)
		if q_val is Dictionary:
			has_rail = true
			_draw_run(gfx, g, q_val["R"], c, pre, draw_ring)
		if (p_val is Dictionary or q_val is Dictionary) and not draws_ball(s):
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
				_draw_circle(gfx, g, float(pop["x"]), float(pop["y"]), 0, str(pop["c"]), 0.6 * (1.0 - k_h), 1.0 + k_h * 0.45)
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
		r.tell("MAP GENEREE EN 4 S (COPIEE SUR %s)" % str(osu.get("by", MapPack.info()["mapper"])).to_upper(), "#ff66ab")
	elif has_rev:
		r.tell("ESPACE SUR LE CERCLE, SINON GROSSE MINE !", "#ff66ab")
	elif ot < 14.0 and has_rail:
		r.tell("ESPACE QUAND LE CERCLE SE FERME", "#ff66ab")

var pointer_seen: float = -1.0 # when the built pointer was last whole: it comes apart from there

func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	if not rx.is_empty():
		pointer_seen = now
		_draw_rx(s, gfx, g, r.skin_canvas(), r.game == null or r.game.save.fx_pulse)
		return
	if _tape_t() >= TAPE_STOP:
		pointer_seen = now
		_draw_tape(s, gfx, g, r.skin_canvas())
		return
	if now >= pointer_seen and now < pointer_seen + BuiltCursor.BREAK and pointer_seen >= 0.0:
		_draw_pointer(s, gfx, r.skin_canvas(), minf(0.99, 1.0 - (now - pointer_seen) / BuiltCursor.BREAK))
		g.global_alpha = 1.0
	if draws_ball(s) and s.pause_left <= 0.0:
		_wide = 1.0
		if s.hold <= 0.0 or fposmod(now * 8.0, 2.0) < 1.0:
			for b in s.balls:
				var pts: Array[Vector2] = [r.ball_draw_pos(b)]
				for q in b.trail:
					pts.append(r.at(q.x, q.y))
				_draw_cursor(gfx, r.skin_canvas(), pts, g if b.fire != 0 else null)
		for f in s.fakes.items: # a fake has to look the same
			var fp: Vector2 = r.fake_draw_pos(f)
			_draw_cursor(gfx, g, [fp, fp - Vector2(float(f["vx"]) * PongArenaRenderer.WIDE, float(f["vy"])) * 0.12], g if int(f["fire"]) != 0 else null)
	if _tape_t() >= 0.0:
		_draw_stop(gfx, g)
	if mods.has("back"):
		_draw_back(gfx, g, float(mods["back"]) / BACK_FOR, int(now * 14.0))

# He puts his hand on the match: everything is dimmed and the sign of a pause falls on the screen.
# Intentional (owner, 2026-12-26): after RELAX the arena builds itself again, broken at first, block by block from the middle to the edges, with no spinner.
const BACK_FOR: float = 1.5
const BACK_HOLD: float = 0.5 # and the ball goes
func _draw_back(gfx: ArcadeGfx, g: Canvas2D, u: float, tick: int) -> void:
	var cols: Array[String] = ["#ff66ab", "#66ccff", "#ffffff", "#8a5cff"]
	for i in range(19 * 16):
		var x: float = -28.0 + float(i % 19) * 24.0
		var y: float = float(i / 19) * 16.0
		var due: float = 0.12 + 0.6 * Vector2((x + 12.0 - 200.0) / 228.0, (y + 8.0 - 128.0) / 128.0).length() / 1.42 + 0.2 * BuildScene._hash(i, 1)
		var slips: bool = u < 0.85 and BuildScene._hash(i, tick) < 0.05 # it holds, then lets go once more
		if u >= due and not slips:
			var fresh: float = (u - due) / 0.09
			if fresh < 1.0: # it lands with a bright edge
				g.global_alpha = (1.0 - fresh) * 0.85
				gfx.rect(x, y, 24.0, 1.0, cols[i % 4])
				gfx.rect(x, y, 1.0, 16.0, cols[i % 4])
				g.global_alpha = 1.0
			continue
		gfx.rect(x, y, 24.0, 16.0, "#05040b")
		if due - u < 0.14 and BuildScene._hash(i, tick + 7) < 0.5: # garbage, just before
			gfx.rect(x + 8.0 * BuildScene._hash(i, tick + 2), y + 13.0 * BuildScene._hash(i, tick + 5), 4.0 + 12.0 * BuildScene._hash(i, tick + 3), 2.0, cols[(i + tick) % 4])
	for i in range(int(7.0 * (1.0 - u))):
		g.add_copy_strip(floorf(BuildScene._hash(i, tick) * 236.0), 3.0 + floorf(BuildScene._hash(i, tick + 1) * 14.0), roundf((BuildScene._hash(i, tick + 2) - 0.5) * 34.0 * (1.0 - u)))

func _draw_stop(gfx: ArcadeGfx, g: Canvas2D) -> void:
	var t: float = _tape_t()
	var on: float = clampf(t / 0.18, 0.0, 1.0)
	g.global_alpha = 0.72 * on
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
	g.global_alpha = on
	var z: float = 1.0 + 0.8 * pow(1.0 - on, 2.0)
	for side in [-1.0, 1.0]:
		gfx.rect(200.0 + side * 15.0 * z - 7.0 * z, 104.0 - 25.0 * z, 14.0 * z, 50.0 * z, "#ff66ab")
	gfx.mid("STOP !", 200.0, 140.0, "#ffffff", 4.0, "#000000")
	gfx.mid("ON REJOUE MON DROP, A MA FACON", 200.0, 176.0, "#ff66ab", 1.0, "#000000")
	g.global_alpha = 1.0

# The spinner of his skin. Intentional (owner): the face in the middle is the one of the AI, filled as it turns. Behind, the map runs with its own notes.
func _draw_tape(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, skin: Canvas2D) -> void:
	var tp: Dictionary = mods["tape"]
	var run: float = float(tp["t"]) - TAPE_STOP
	var near: float = _tape_u(tp) # how close the drop is
	var u: float = clampf(float(tp["turns"]) / SPINS, 0.0, 1.0)
	var done: bool = tp["clear"]
	var show: float = clampf(run / 0.15, 0.0, 1.0)
	var fast: float = clampf(absf(float(tp["vel"])) / TAU / 6.0, 0.0, 1.0)
	var kick: float = tp["kick"]
	_wide = 1.0
	radius = BIG
	g.global_alpha = 0.72 - 0.3 * show # the arena stays there, stopped
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
	var tick: int = int(run * 13.0)
	for i in range(int(26.0 * fast * (0.4 + 0.6 * near))): # pieces of it fall into a wrong place
		var bx: float = -28.0 + 19.0 * 24.0 * BuildScene._hash(i, tick)
		var by: float = 256.0 * BuildScene._hash(i, tick + 3)
		if Vector2(bx - SPIN_AT.x, by - SPIN_AT.y).length() < 96.0:
			continue
		g.global_alpha = 0.55
		gfx.rect(floorf(bx / 12.0) * 12.0, floorf(by / 8.0) * 8.0, 12.0 + 36.0 * BuildScene._hash(i, tick + 5), 2.0 + 6.0 * BuildScene._hash(i, tick + 6), ["#ff66ab", "#66ccff", "#05040b", "#8a5cff"][(i + tick) % 4])
	for i in range(int(8.0 * fast * near)): # torn at the sides, never under the hand
		var left_side: bool = i % 2 == 0
		g.add_copy_strip(floorf(BuildScene._hash(i, tick + 8) * 236.0), 4.0 + floorf(BuildScene._hash(i, tick + 9) * 18.0), roundf((BuildScene._hash(i, tick + 10) - 0.5) * 60.0 * fast), -28.0 if left_side else 310.0, 90.0 if left_side else 428.0)
	var pink := Color("#ff66ab")
	gfx.light(func() -> void: # the light in the disc grows with each turn, the rings open at each hit
		for i in range(3):
			g.global_alpha = show * (0.04 + 0.12 * near + 0.1 * minf(1.0, kick))
			g.disc(SPIN_AT.x, SPIN_AT.y, 48.0 + float(i) * (14.0 + 10.0 * fast), "#ff66ab")
		for w in tp["waves"]:
			g.global_alpha = show * 0.8 * pow(1.0 - float(w), 2.0)
			g.line_width = 1.0 + 5.0 * (1.0 - float(w))
			g.set_stroke("#ffffff")
			g.begin_path()
			g.arc(SPIN_AT.x, SPIN_AT.y, 50.0 + 120.0 * sqrt(float(w)), 0.0, TAU)
			g.stroke()
		for i in range(14): # the wind around the disc, only when it turns fast
			var turned: float = float(tp["rot"]) * (0.5 + 0.11 * float(i % 5)) + float(i) * 2.4
			g.global_alpha = show * 0.4 * fast * fast
			g.line_width = 1.0 + float(i % 3) * 0.6
			g.set_stroke("#ff9ac4" if i % 2 == 0 else "#ffffff")
			g.begin_path()
			g.arc(SPIN_AT.x, SPIN_AT.y, 92.0 + float((i * 37) % 70), turned, turned + 0.35 + 0.9 * fast)
			g.stroke())
	var disc: float = 200.0 * (1.0 + 0.06 * minf(1.3, kick))
	for i in range(2, 0, -1): # the disc leaves its own shadow behind it
		if fast > 0.12:
			g.global_alpha = show * 0.4 * fast / float(i)
			_skin_pic(gfx, g, "spin-circle", SPIN_AT.x, SPIN_AT.y, disc, null, float(tp["rot"]) - float(tp["vel"]) * 0.011 * float(i))
	g.global_alpha = show
	_skin_pic(gfx, g, "spin-circle", SPIN_AT.x, SPIN_AT.y, disc, null, float(tp["rot"]))
	g.line_width = 5.0
	for i in range(int(SPINS)): # one light for each turn
		var a0: float = -PI / 2.0 + TAU * float(i) / SPINS + 0.05
		var lap: float = float(tp["turns"]) - floorf(float(tp["turns"]) / SPINS) * SPINS
		var full: float = clampf(lap - float(i), 0.0, 1.0)
		g.global_alpha = show * (0.9 if done else 0.25)
		g.set_stroke("#ff66ab" if done else "#5a6984")
		g.begin_path()
		g.arc(SPIN_AT.x, SPIN_AT.y, 53.0, a0, a0 + TAU / SPINS - 0.1)
		g.stroke()
		if full > 0.01:
			g.global_alpha = show
			g.set_stroke("#" + (Color("#ffd23f") if done else pink.lerp(Color.WHITE, 0.6 * minf(1.0, kick))).to_html(false))
			g.begin_path()
			g.arc(SPIN_AT.x, SPIN_AT.y, 53.0, a0, a0 + (TAU / SPINS - 0.1) * full)
			g.stroke()
	g.line_width = 1.0
	var face: Texture2D = gfx.get_img(s.ai_id)
	if face != null: # he gets dizzy, and he jumps at each hit
		var fw: float = float(face.get_width())
		var fh: float = float(face.get_height())
		var z: float = 84.0 * (1.0 + 0.16 * minf(1.3, kick))
		g.save()
		g.translateXY(SPIN_AT.x + sin(run * 31.0) * 2.6 * fast, SPIN_AT.y + cos(run * 27.0) * 2.0 * fast)
		g.rotateRad(sin(run * 13.0) * 0.3 * fast + signf(float(tp["vel"])) * 0.14 * fast)
		g.global_alpha = show * 0.22
		g.draw_image(face, -z * 0.5, -z * 0.5, z, z)
		g.global_alpha = show
		if u > 0.01:
			g.draw_image_region(face, 0.0, fh * (1.0 - u), fw, fh * u, -z * 0.5, z * (0.5 - u), z, z * u)
		g.restore()
	for sp in tp["sparks"]:
		var left_u: float = 1.0 - float(sp["a"]) / float(sp["for"])
		var head: Vector2 = sp["at"]
		var back_to: Vector2 = head - (sp["v"] as Vector2) * 0.035
		g.global_alpha = left_u
		g.line_width = 1.0 + 1.4 * left_u
		g.set_stroke(str(sp["c"]))
		g.begin_path()
		g.move_to(back_to.x, back_to.y)
		g.line_to(head.x, head.y)
		g.stroke()
	g.line_width = 1.0
	if run < 2.5 and int(tp["hits"]) < 3:
		g.global_alpha = show
		gfx.mid("TOURNE !", 200.0, 14.0, "#ffffff", 3.0, "#000000")
	if done:
		var pop: float = clampf((float(tp["t"]) - float(tp["cleared"])) / 0.15, 0.0, 1.0)
		g.global_alpha = pop * clampf(4.0 - (float(tp["t"]) - float(tp["cleared"])) * 4.0, 0.0, 1.0)
		_skin_pic(gfx, g, "spin-clear", SPIN_AT.x, SPIN_AT.y - 14.0, 150.0 * (1.3 - 0.3 * pop))
	g.global_alpha = show
	var life: float = clampf(1.0 - float(tp["bar"]) / float(s.limit(0)), 0.0, 1.0) # the same bar as in RELAX, that comes next
	gfx.rect(FACE.x - 5.0, 72.0, 10.0, 132.0, "#5a4a2a")
	gfx.rect(FACE.x - 4.0, 73.0, 8.0, 130.0, "#12060a")
	gfx.rect(FACE.x - 4.0, 73.0 + 130.0 * (1.0 - life), 8.0, 130.0 * life, "#c21f3c")
	g.global_alpha = 1.0
	if run > 0.4 and (tp["trail"] as Array).size() > 1:
		_draw_cursor(gfx, skin, tp["trail"], null, 90.0 + 170.0 * fast, RX_CURSOR_W)
	_draw_pointer(s, gfx, skin, minf(1.0, run / 0.4))

# Intentional (owner): in this fight the ball is his osu! cursor and nothing else. The renderer then leaves out its own ball and ribbon.
func draws_ball(s: OverdriveFight) -> bool:
	return s.ai_id == "mapper" and not osu.is_empty() and rx.is_empty() and _tape_t() < TAPE_STOP and s.intro <= 0.0 and not s.over and not s.trio.active()

# Intentional (owner): the pictures of his skin as they are, never tinted. The fire of a mine burns behind them.
func _draw_cursor(gfx: ArcadeGfx, g: Canvas2D, pts: Array, fire: Canvas2D, long: float = 80.0, w: float = CURSOR_W) -> void:
	var most: float = 130.0 if fire != null else long
	var d: float = 0.0
	var dots: Array[Vector3] = []
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var z: Vector2 = pts[i]
		var leg: float = a.distance_to(z)
		var u: float = 0.0
		while u < leg and d < most:
			var at: Vector2 = a.lerp(z, u / leg)
			dots.append(Vector3(at.x, at.y, d))
			u += 4.0
			d += 4.0
	for i in range(dots.size() - 1, -1, -1):
		if fire != null:
			fire.global_alpha = 0.7 * (1.0 - dots[i].z / most)
			gfx.oval(px(dots[i].x), dots[i].y, 8.5 * (1.0 - 0.6 * dots[i].z / most), 8.5 * (1.0 - 0.6 * dots[i].z / most), 0.0, "#ff6a2a")
		if dots[i].z < long:
			g.global_alpha = 0.55 * (1.0 - dots[i].z / long)
			_skin_pic(gfx, g, "trail", dots[i].x, dots[i].y, w)
	if fire != null:
		fire.global_alpha = 1.0
	g.global_alpha = 1.0
	_skin_pic(gfx, g, "cursor", pts[0].x, pts[0].y, w)

const FLY: float = 0.2 # from a circle to the face of the boss
const FACE := Vector2(399.0, 48.0)

# A number in the font of his skin.
func _skin_text(gfx: ArcadeGfx, g: Canvas2D, text: String, x: float, y: float, h: float, to_left: bool = false) -> void:
	var keys: Array[String] = []
	var wide: float = 0.0
	for ch in text:
		keys.append("osu-s" + ({"%": "pct", ".": "dot"}.get(ch, ch) as String))
	for key in keys:
		var tex: Texture2D = gfx.get_img(key)
		wide += h * (float(tex.get_width()) / float(tex.get_height()) - 0.2) if tex != null else 0.0
	var at: float = x - wide if to_left else x
	g.image_smoothing = true
	for key in keys:
		var tex: Texture2D = gfx.get_img(key)
		if tex != null:
			var w: float = h * float(tex.get_width()) / float(tex.get_height())
			g.draw_image(tex, at, y, w, h)
			at += w - h * 0.2 # ComboOverlap of the skin
	g.image_smoothing = false

# RELAX is drawn on the screen, not on the widened field: there its circles were ovals and its texts too fat.
func wide() -> bool:
	return false

# Where the mouse really is on the screen: the circles of RELAX are aimed at there.
static func aim_at(s: OverdriveFight) -> Vector2:
	return s.cur_pos if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(s.cur_pos.x), s.cur_pos.y)

func _draw_pointer(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, k: float) -> void:
	BuiltCursor.draw(gfx, g, gfx.get_img("osu-cursor"), aim_at(s).x, s.cur_pos.y, RX_CURSOR_W, k)

func _draw_rx(s: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, skin: Canvas2D, beats: bool) -> void:
	var c: float = (clock_time(s) - float(rx["c0"])) if s.song_clock_live else float(rx.get("c", 0.0))
	_wide = 1.0
	radius = BIG
	var ar: float = AR # the one of the map, like its circles (CS 4): never ours
	var pre: float = 1.2 - 0.15 * (ar - 5.0)
	var fade_in: float = maxf(0.1, 0.8 - 0.1 * (ar - 5.0)) # exact osu! TimeFadeIn (AR >= 5)
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H)
	g.clip()
	var shown: float = 1.0 if rx.has("had") else clampf(float(rx["t"]) * 4.0, 0.0, 1.0)
	g.global_alpha = shown
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040b")
	# Intentional (owner, 2026-12-26): RELAX is osu!, nothing of the arena is left, not even the picture of the map, which is its floor.
	g.global_alpha = 1.0
	for p in rx["pops"]: # each good click flies to the boss, under the circles
		var fly: float = float(p["a"]) / FLY
		if str(p["t"]) == "hit" and fly >= 0.0 and fly < 1.0:
			var from := Vector2(float(p["x"]), float(p["y"]))
			for tail in range(5):
				var u_f: float = maxf(0.0, fly - float(tail) * 0.05)
				var at_f: Vector2 = from.lerp(FACE, u_f * u_f)
				g.global_alpha = 0.5 * (1.0 - float(tail) / 5.0)
				g.disc(at_f.x, at_f.y, 2.6 - float(tail) * 0.4, str(p["c"]))
	g.global_alpha = 1.0
	var N_arr: Array = rx["N"]
	var vis: Array = []
	for i in range(int(rx["i"]), N_arr.size()):
		if float(N_arr[i]["T"]) >= c + pre:
			break
		vis.append(N_arr[i])
	for i in range(maxi(1, int(rx["i"])), N_arr.size()):
		var to: Dictionary = N_arr[i]
		if float(to["T"]) >= c + 1.2:
			break
		if int(to["n"]) == 1: # a new combo
			continue
		var fr: Dictionary = N_arr[i - 1]
		var out := Vector2(float(fr["x"]), float(fr["y"]))
		if fr.has("P") and int(fr["times"]) % 2 == 1:
			out = Vector2(float(fr["P"][-1][0]), float(fr["P"][-1][1]))
		_follow_points(gfx, g, out, Vector2(float(to["x"]), float(to["y"])), maxf(float(fr["T"]), float(fr["z"])) - c, float(to["T"]) - c)
	for i in range(vis.size() - 1, -1, -1):
		var n: Dictionary = vis[i]
		var nT: float = float(n["T"])
		var a: float = clampf((pre - (nT - c)) / fade_in if (nT - c < pre) else 0.0, 0.0, 1.0)
		if n.has("P") and c < float(n["z"]) + 0.15:
			var gone: float = 1.0 - clampf((c - float(n["z"])) / 0.15, 0.0, 1.0)
			var way_in: float = clampf((pre - (nT - c)) / 0.08, 0.0, 1.0) # Intentional (owner): the whole way is there at once, before the circle is
			_draw_body(g, n, float(n["L"]), way_in * gone)
			# Draw remaining slider ticks along the body
			var ticks: Array = n.get("ticks", [])
			for ti_k in range(int(n.get("tick_i", 0)), ticks.size()):
				var t_dot: float = float(ticks[ti_k])
				if t_dot > c:
					var tp_dot: Vector2 = _rx_ball(n, t_dot)
					g.global_alpha = a * gone * 0.75
					g.disc(tp_dot.x, tp_dot.y, maxf(1.8, radius * 0.11), "#ffffff")
			var times_n: int = int(n["times"])
			if times_n > 1:
				var P: Array = n["P"]
				var span_cur: int = 0 if c < nT else mini(times_n - 1, int(floor(clampf((c - nT) / maxf(1e-4, float(n["z"]) - nT), 0.0, 0.9999) * float(times_n))))
				var rem_reps: int = times_n - 1 - span_cur
				if rem_reps >= (1 if span_cur % 2 == 0 else 2): # reverse arrow on tail, hidden as soon as the ball bounces off it
					var pz: Array = P[P.size() - 1]
					var pw: Array = P[P.size() - 2]
					g.global_alpha = a * gone
					_skin_pic(gfx, g, "arrow", float(pz[0]), float(pz[1]), radius * 1.5, null, atan2(float(pw[1]) - float(pz[1]), float(pw[0]) - float(pz[0])))
				if times_n >= 3 and rem_reps >= (1 if span_cur % 2 == 1 else 2): # reverse arrow on head for 3+ pass sliders
					var p0: Array = P[0]
					var p1: Array = P[1]
					g.global_alpha = a * gone
					_skin_pic(gfx, g, "arrow", float(p0[0]), float(p0[1]), radius * 1.5, null, atan2(float(p1[1]) - float(p0[1]), float(p1[0]) - float(p0[0])))
			if c >= nT:
				var bpos: Vector2 = _rx_ball(n, c)
				var grip: float = float(n["grip"])
				if grip > 0.0:
					g.global_alpha = grip * gone
					_skin_pic(gfx, g, "follow", bpos.x, bpos.y, radius * lerpf(2.8, 6.6, grip), SOFT)
				g.global_alpha = gone
				_skin_pic(gfx, g, "ball", bpos.x, bpos.y, radius * 4.2, SOFT)
		if int(n["head"]) == 0 or c >= nT and int(n["head"]) > 0:
			continue
		_draw_circle(gfx, g, float(n["x"]), float(n["y"]), int(n["n"]), str(n["c"]), a, 1.0, "s" if n.has("P") else "")
		var rt: float = nT - c
		if rt > 0.0:
			g.global_alpha = a * 0.75
			_skin_pic(gfx, g, "ring", float(n["x"]), float(n["y"]), radius * 2.0 * (1.0 + 3.0 * rt / pre), str(n["c"]))
	for p in rx["pops"]:
		var pa: float = float(p["a"])
		if pa < 0.0:
			continue
		var u_p: float = pa / 0.6
		var pk: String = str(p["t"])
		if pk == "hit":
			var k_h: float = clampf(pa / 0.24, 0.0, 1.0)
			if k_h < 1.0:
				_draw_circle(gfx, g, float(p["x"]), float(p["y"]), 0, str(p["c"]), 0.6 * (1.0 - k_h), 1.0 + k_h * 0.4, str(p.get("k", "")))
		else:
			g.global_alpha = 1.0 - u_p * u_p
			_skin_pic(gfx, g, pk, float(p["x"]), float(p["y"]) + (u_p * u_p * 14.0 if pk == "miss" else -u_p * 8.0), 44.0 if pk == "miss" else 32.0)
	var built: float = 1.0 if rx.has("had") else float(rx["t"]) / BuiltCursor.BUILD
	var trail: Array = rx["trail"] if built >= 1.0 else []
	if trail.size() > 1:
		_draw_cursor(gfx, skin, trail, null, 130.0, RX_CURSOR_W)
	g.global_alpha = 1.0
	_draw_pointer(s, gfx, skin, built)
	if built < 1.0:
		gfx.mid("SOURIS EN CONSTRUCTION", clampf(aim_at(s).x, 70.0, 330.0), s.cur_pos.y + (36.0 if s.cur_pos.y < 200.0 else -44.0), "#ff66ab", 1.0, "#000000")
	var done_cnt: int = 0
	for n in N_arr:
		if int(n["got"]) >= 0:
			done_cnt += 1
	var pct: float = 100.0 * float(rx["sum"]) / float(300 * done_cnt) if done_cnt > 0 else 100.0
	_skin_text(gfx, g, "%.1f%%" % pct, 424.0, 8.0, 15.0, true)
	if int(rx["combo"]) > 0:
		var tall: float = 26.0 * (1.0 + 0.16 * float(rx["up"]))
		_skin_text(gfx, g, "%dx" % int(rx["combo"]), -24.0, 246.0 - tall, tall)
	var hurt: float = float(rx["hurt"]) # the boss takes the clicks: his face jumps and his life goes down
	var kick: float = hurt * 3.0
	gfx.img(s.ai_id, FACE.x - 15.0 + kick, FACE.y - 15.0, 30.0 + kick)
	var life: float = clampf(1.0 - float(rx["bar"]) / float(s.limit(0)), 0.0, 1.0)
	gfx.rect(FACE.x - 5.0, 72.0, 10.0, 132.0, "#5a4a2a")
	gfx.rect(FACE.x - 4.0, 73.0, 8.0, 130.0, "#12060a")
	gfx.rect(FACE.x - 4.0, 73.0 + 130.0 * (1.0 - life), 8.0, 130.0 * life, "#" + Color("#c21f3c").lerp(Color("#ff66ab"), hurt * 0.6).to_html(false))
	gfx.mid("-%d" % maxi(0, floori(float(rx["bar"]) - float(s.score[0]) + 0.05)), FACE.x, 208.0, "#ffffff", 3.0, "#000000")
	gfx.mid("PV", FACE.x, 224.0, "#ff9ac4", 1.0, "#000000")
	gfx.rect(-ArcadeGfx.SIDE, 253.0, ArcadeGfx.WW * clampf(c / OUT, 0.0, 1.0), 3.0, "#ff66ab")
	if not N_arr.is_empty():
		var w_t: float = float(N_arr[0]["T"]) - 0.35 - c
		if w_t > 0.0:
			g.global_alpha = clampf(w_t * 4.0, 0.0, 1.0)
			gfx.mid("MONTRE-MOI TON AIM !", 200.0, 116.0, "#ff66ab", 3.0, "#000000")
			gfx.mid("RELAX : VISE A LA SOURIS, NE CLIQUE PAS", 200.0, 142.0, "#ffffff", 1.0, "#000000")
			gfx.mid("%s, AR %.1f" % [DIFF, ar], 200.0, 154.0, "#c38bff", 1.0, "#000000")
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
