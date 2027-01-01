extends RefCounted

# --- Configurable fallback rhythm-pair & lead-tightness parameters (single-variable tuning) ---
# Immediate half-beat start offsets (`late` in 0..1, max ~+0.15s) preferred before any fallback.
const SERIES_IMMEDIATE_LATE_STEPS: int = 2
# Extended half-beat offsets (`late` in 2..5) used ONLY when no immediate notes exist after `lo`
# (e.g. landing just after a 2-beat slider head), catching the upcoming run instead of returning null (+3.5s loss).
const SERIES_EXTENDED_LATE_STEPS: int = 6
# Immediate lookahead (seconds from `lo = c + ar_pre`) for a real 2-note pair so nearby notes are played NOW
# instead of skipped for a later series. Valid range: [0.25 .. 0.50].
const FALLBACK_PAIR_IMMEDIATE_HORIZON_SEC: float = 0.42
# Maximum extended lookahead (seconds from `lo`) ONLY when Priorities 1-3 found nothing and no break is active
# (covers 2-beat sliders like amen 5.85s/9.28s/65.85s instead of returning null and losing the entire turn).
const FALLBACK_PAIR_MAX_HORIZON_SEC: float = 0.90
# Beat-scaled lookahead cap (in beats) paired with `FALLBACK_PAIR_MAX_HORIZON_SEC` via minf().
const FALLBACK_PAIR_MAX_HORIZON_BEATS: float = 3.10
# Minimum gap (in beats) between the 2 real notes so dense 1/4 stream bursts are skipped during Pong turns.
const FALLBACK_PAIR_MIN_GAP_BEATS: float = 0.42
# Maximum gap (in beats) allowed between the 2 real notes in a fallback pair.
# Set to 3.6 beats (was 2.15) so genuine 2.5B-3.5B syncopations and long-slider intros (e.g. say-goodbye,
# fuego, marshmallow, amen) remain playable instead of returning null and forcing an extra boss turn.
const FALLBACK_PAIR_MAX_GAP_BEATS: float = 3.60
# Hard ceiling in seconds on the gap between the 2 real notes so very slow BPMs never bridge real breaks.
const FALLBACK_PAIR_MAX_GAP_SEC: float = 1.20
# Maximum total span in seconds for a fallback real phrase.
const FALLBACK_PAIR_MAX_SPAN_SEC: float = 2.10

# Strict half-beat tolerance (seconds) enforced on ALL player Pong rails so the player ONLY ever taps 1/2 beats.
# Never 1/1, never 3/4, never 1.5B/2B, never 1/4 bursts. Valid range: [0.018 .. 0.030].
const PLAYER_HALF_BEAT_TOL_SEC: float = 0.025
# Penalty per skipped half-beat (`late`) when picking the start of a player rail in `series()`.
# Set to 2.60 (> 2.0 per extra note) so `series()` NEVER skips an earlier valid tap just to gain 1 extra note at the tail.
const SERIES_LATE_PENALTY_PER_STEP: float = 2.60

# Local map energy [0.0..1.0] over a 2.6 s musical window centered around turn_time(c),
# driven primarily by real osu! note-to-note spacing plus note density.
static func local_spacing(engine, c: float) -> float:
	engine._ensure_data()
	var rows: Array = engine._data.get("MOVE_RX", [])
	if rows.size() < 2:
		return 0.5
	var tc: float = engine.turn_time(c)
	var half_w: float = 1.3
	var pts: Array[Vector3] = [] # (t, x, y)
	for lap in ([-1, 0, 1] if engine.s20.is_empty() else [0]):
		var shift: float = float(lap) * engine.LEN
		var first := rows.bsearch_custom((tc - half_w - shift - engine.LAG) * 1000.0 - 0.001, engine._before_ms)
		for index in range(first, rows.size()):
			var row: Array = rows[index]
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (lap != 0 and s0 < engine.FROM - 0.02):
				continue
			var t: float = s0 + shift
			if t < tc - half_w:
				continue
			if t > tc + half_w:
				break
			pts.append(Vector3(t, float(row[1]), float(row[2])))
	if pts.size() < 2:
		return 0.0
	var d_sum: float = 0.0
	var d_cnt: int = 0
	for i in range(1, pts.size()):
		var dt_n: float = pts[i].x - pts[i - 1].x
		if dt_n > 0.03 and dt_n < 1.2:
			d_sum += Vector2(pts[i].y - pts[i - 1].y, pts[i].z - pts[i - 1].z).length()
			d_cnt += 1
	var avg_d: float = d_sum / float(d_cnt) if d_cnt > 0 else 60.0
	var rate: float = float(pts.size()) / (2.0 * half_w)
	var d_norm: float = clampf((avg_d - 60.0) / 145.0, 0.0, 1.0)
	var r_norm: float = clampf((rate - 1.6) / 3.2, 0.0, 1.0)
	return clampf(0.65 * d_norm + 0.35 * r_norm, 0.0, 1.0)

# Target musical spacing multiplier for player jump-circle rails:
# - Hors-drop (intro/verse): genuinely compact intro/verse spacing (0.50x..0.76x) matching calm map patterns!
# - Kiai (drop): full huge arena drop jumps (1.06x..1.18x) — true osu! mapping emphasis, zero color gimmicks!
static func rail_space_k(engine, c: float) -> float:
	var tc: float = engine.turn_time(c)
	var sp: float = local_spacing(engine, c)
	if engine.is_kiai_song(tc - engine.LAG):
		return lerpf(1.06, 1.18, sp)
	return lerpf(0.50, 0.76, sp)

# Target musical ball-speed multiplier:
# - Hors-drop (outside Kiai): crisp & brisk (0.92x .. 0.98x) so verses never feel sleepy or weirdly easy.
# - Kiai active (Drop): full intense drop emphasis (1.08x .. 1.20x).
static func pace_target(engine, c: float) -> float:
	var tc: float = engine.turn_time(c)
	var sp: float = local_spacing(engine, c)
	if engine.is_kiai_song(tc - engine.LAG):
		return lerpf(1.08, 1.20, sp)
	return lerpf(0.92, 0.98, sp)

# True ONLY during genuine breaks / real note-free pauses (never during active pre-drop build-ups!).
static func is_chill(engine, c: float) -> bool:
	if not break_at(engine, c).is_empty():
		return true
	if not engine.s20.is_empty():
		var heads: Array = engine.s20.heads
		var index := heads.bsearch(c - 0.85)
		return index == heads.size() or heads[index] > c + 0.85
	return notes_between(engine, c - 0.85, c + 0.85).is_empty()

static func mean(engine, s: OverdriveFight) -> bool:
	var g_val: int = engine.get_gear()
	var p: float = (0.35 + 0.15 * float(g_val) + 0.04 * float(mini(6, engine.rank(s))) + (0.1 if s.rage else 0.0)) if g_val > 0 else 0.1
	return s.rng.next() < p + 0.25

static func notes_between(engine, a: float, z: float, easy: bool = false) -> Array[float]:
	engine._ensure_data()
	var out: Array[float] = []
	var move_n: Array = engine._data.get("MOVE", {}).get("n", [])
	var k: int = maxi(0, int(floor((a - engine.FROM) / engine.LEN)))
	for q in [k, k + 1]:
		var first := move_n.bsearch((a - float(q) * engine.LEN - engine.LAG) * 1000.0 - 0.001)
		for index in range(first, move_n.size()):
			var base_t: float = float(move_n[index]) / 1000.0 + engine.LAG
			if base_t + float(q) * engine.LEN > z:
				break
			if base_t > engine.FROM + engine.LEN - 0.02 or (q > 0 and base_t < engine.FROM - 0.02): # the loop wraps [FROM, FROM+LEN) cleanly
				continue
			var t: float = base_t + float(q) * engine.LEN
			if t < a or t > z:
				continue
			if easy:
				var grid: Vector2 = engine.beat_grid(base_t)
				var f: float = (base_t - grid.x) / grid.y
				if absf(f - roundf(f)) >= 0.05:
					continue
			out.append(t)
	return out

# Intentional (owner, 2026-12-26): the map is adapted to the game. The raw notes of a map, with their holes and long sliders, could not be played
# in a match. A series starts on a strong beat, all its gaps are half beats, and it never waits. Pack maps never overmap:
# the series stops where the map has no note.
# Intentional (owner): where the map goes quiet (the slow part of Make a Move), nothing is added: no note of the map within a beat, before or after.
static func break_at(engine, c: float) -> Dictionary:
	engine._ensure_data()
	var tc: float = engine.turn_time(c)
	var breaks: Array = engine._data.get("BREAKS", [])
	if breaks.is_empty() and not engine._data.has("gaps_checked"): # bundled map without parsed Events: detect real gaps >= 1.8 s
		var ns: Array = engine._data.get("MOVE", {}).get("n", [])
		for i in range(1, ns.size()):
			if float(ns[i]) - float(ns[i - 1]) >= 1800.0:
				breaks.append([float(ns[i - 1]) + 200.0, float(ns[i]) - 200.0])
		engine._data["BREAKS"] = breaks
		engine._data["gaps_checked"] = true
	for br in breaks:
		var a: float = float(br[0]) / 1000.0 + engine.LAG
		var z: float = float(br[1]) / 1000.0 + engine.LAG
		if tc >= a and tc <= z and z - a >= 1.2:
			return {"from": a, "to": z, "left": z - tc, "u": (tc - a) / (z - a)}
	return {}

# --- Loop seam model (single source of truth for the note-free hole across the loop seam) ---
# The chart may end before the loop cut (from + LEN), leaving a real note-free stretch between the
# last chart note/slider end of a lap and the first chart note of the next lap (0.29 s to 6.9 s on
# the 19 pack maps). That hole belongs to the map as written: no rail may invent a note inside it.
# Returns {"length": hole seconds (0 when none), "from_rel": lap offset from FROM where the hole
# starts (last note/slider end), "to_rel": lap offset where it ends (next lap first note)}.
# Cached per MOVE_RX array so the 206..1580 rows are scanned once per map.
static func seam_hole(engine) -> Dictionary:
	engine._ensure_data()
	var rows: Array = engine._data.get("MOVE_RX", [])
	var cached: Variant = engine._data.get("seam_hole")
	if cached is Dictionary and is_same(engine._data.get("seam_hole_rows"), rows):
		return cached
	var first_rel: float = engine.LEN
	var last_rel: float = 0.0
	var found: bool = false
	for row in rows:
		var s_rel: float = float(row[0]) / 1000.0 + engine.LAG - engine.FROM
		if s_rel < -0.02 or s_rel > engine.LEN + 0.02:
			continue
		var e_rel: float = (float(row[4]) / 1000.0 + engine.LAG - engine.FROM) if row.size() >= 7 else s_rel
		first_rel = minf(first_rel, s_rel)
		last_rel = maxf(last_rel, e_rel)
		found = true
	var hole: Dictionary = {"length": 0.0, "from_rel": 0.0, "to_rel": 0.0}
	if found:
		var hole_len: float = clampf(first_rel + engine.LEN - last_rel, 0.0, engine.LEN)
		if hole_len > 0.0:
			hole = {"length": hole_len, "from_rel": clampf(last_rel, 0.0, engine.LEN), "to_rel": clampf(first_rel, 0.0, engine.LEN)}
	engine._data["seam_hole"] = hole
	engine._data["seam_hole_rows"] = rows
	return hole

# True when clock time t falls inside the note-free loop seam hole (the hole wraps across the seam).
static func in_seam_hole(engine, t: float) -> bool:
	var hole: Dictionary = seam_hole(engine)
	var length: float = float(hole["length"])
	if length <= 0.0:
		return false
	var lap: float = fposmod(t - engine.FROM, engine.LEN)
	var rel: float = fposmod(lap - float(hole["from_rel"]), engine.LEN)
	return rel < length

# Seconds from clock time t to the end of the loop seam hole; 0.0 when t is not inside the hole.
static func seam_hole_left(engine, t: float) -> float:
	var hole: Dictionary = seam_hole(engine)
	var length: float = float(hole["length"])
	if length <= 0.0:
		return 0.0
	var lap: float = fposmod(t - engine.FROM, engine.LEN)
	var rel: float = fposmod(lap - float(hole["from_rel"]), engine.LEN)
	return 0.0 if rel >= length else length - rel

static func nearby_rows(engine, t: float, shift: float, win: float) -> Array:
	var rows: Array = engine._data.get("MOVE_RX", [])
	if rows.is_empty():
		return []
	if not is_same(engine._data.get("indexed_rows"), rows):
		var longest := 0.0
		for row in rows:
			if row.size() >= 7:
				longest = maxf(longest, float(row[4]) - float(row[0]))
		engine._data.indexed_rows = rows
		engine._data.longest_ms = longest
	var ms: float = (t - shift - engine.LAG) * 1000.0
	var radius_ms := win * 1000.0 + 0.001
	var first := rows.bsearch_custom(ms - radius_ms - float(engine._data.longest_ms), engine._before_ms)
	var last := rows.bsearch_custom(ms + radius_ms, engine._before_ms)
	return rows.slice(first, last)

static func calm(engine, t: float) -> bool:
	if not break_at(engine, t).is_empty():
		return true
	var bpm: float = float(MapPack.info().get("bpm", 202.5))
	var near_seam: bool = engine.turn_time(t) >= engine.FROM + engine.LEN - 1.05
	var win: float = maxf(engine.B, 60.0 / maxf(1.0, bpm)) * (3.2 if near_seam else 1.05)
	var k: int = maxi(0, int(floor((t - win - engine.FROM) / engine.LEN)))
	var has_before: bool = false
	var has_after: bool = false
	for q in [k, k + 1]:
		var shift: float = float(q) * engine.LEN
		for row in nearby_rows(engine, t, shift, win):
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (q > 0 and s0 < engine.FROM - 0.02):
				continue
			var a: float = s0 + shift
			if a > t + win:
				break
			var z: float = (float(row[4]) / 1000.0 + engine.LAG + shift) if row.size() >= 7 else a
			if z >= t - win and a <= t:
				has_before = true
			if a <= t + win and z >= t:
				has_after = true
			if has_before and has_after:
				return false
	return true

static func sound_at(engine, t: float) -> bool:
	engine._ensure_data()
	var tol: float = 0.022
	var k: int = maxi(0, int(floor((t - tol - engine.FROM) / engine.LEN)))
	for q in [k, k + 1]:
		var shift: float = float(q) * engine.LEN
		for row in nearby_rows(engine, t, shift, tol):
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (q > 0 and s0 < engine.FROM - 0.02):
				continue
			var a: float = s0 + shift
			if a > t + tol:
				break
			if absf(a - t) <= tol:
				return true
			if row.size() >= 7:
				var z: float = float(row[4]) / 1000.0 + engine.LAG + shift
				if z < t - tol:
					continue
				var times: int = maxi(1, int(row[5]))
				for e in range(1, times + 1):
					if absf(lerpf(a, z, float(e) / float(times)) - t) <= tol:
						return true
	return false

# Intentional (owner, 2026-12-27): real rhythmic taps ONLY (circle heads, slider heads, and reverse bounces 1..times-1).
# Never counts a slider release tail (e == times), so slow 1/1-beat slider verses/intros are never overmapped into 1/2-beat jumps.
static func tap_at(engine, t: float) -> bool:
	engine._ensure_data()
	var tol: float = 0.022
	var k: int = maxi(0, int(floor((t - tol - engine.FROM) / engine.LEN)))
	for q in [k, k + 1]:
		var shift: float = float(q) * engine.LEN
		for row in nearby_rows(engine, t, shift, tol):
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (q > 0 and s0 < engine.FROM - 0.02):
				continue
			var a: float = s0 + shift
			if a > t + tol:
				break
			if absf(a - t) <= tol:
				return true
			if row.size() >= 7:
				var times: int = maxi(1, int(row[5]))
				if times > 1:
					var z: float = float(row[4]) / 1000.0 + engine.LAG + shift
					if z < t - tol:
						continue
					for e in range(1, times):
						if absf(lerpf(a, z, float(e) / float(times)) - t) <= tol:
							return true
	return false

# Strict 1/2-beat player series (used by BOTH Mode Boss and Predict Mode on regular maps).
# Why (owner invariant): in Pong, the player's rhythm is ALWAYS strictly 1/2 beat — never 1/1, never 3/4,
# never multi-beat gaps. Boss lethality comes from sharp boss shots, never from forcing off-rhythm 1/1 player rails.
static func _strict_player_half_series(engine, lo: float, most: int) -> Array[float]:
	engine._last_series_slow = false
	if not engine.s20.is_empty():
		return engine.S20.chart_series(engine.s20, lo, most, engine.next_section() - engine.S20_LEAD - 0.06)
	var custom: Variant = engine.behavior.series(engine, lo, most)
	if custom != null:
		return custom
	if not break_at(engine, lo).is_empty():
		return []
	var h0: float = engine.next_beat(lo)
	var on_grid: Array[float] = _best_half_beat_series(engine, h0, most, 0, SERIES_IMMEDIATE_LATE_STEPS)
	var real_imm: Array[float] = _strict_real_half_series(engine, lo + 0.005, most, FALLBACK_PAIR_IMMEDIATE_HORIZON_SEC)
	if on_grid.size() >= 3 and real_imm.size() >= 2:
		var advance: float = on_grid[0] - real_imm[0]
		# Keep the fuller immediate on-grid 1/2 stream unless an earlier real 1/2 phrase starts cleanly ahead.
		if advance < -0.022 or (advance <= 0.022 and on_grid.size() >= real_imm.size()):
			return on_grid
		if real_imm.size() == 2 and on_grid.size() >= 4 and advance < engine.B * 0.75:
			return on_grid
		return real_imm
	if on_grid.size() >= 3:
		return on_grid
	if real_imm.size() >= 2:
		var ext_same: Array[float] = _best_half_beat_series(engine, h0, most, SERIES_IMMEDIATE_LATE_STEPS, SERIES_EXTENDED_LATE_STEPS)
		if ext_same.size() >= 3 and absf(ext_same[0] - real_imm[0]) <= 0.025:
			return ext_same
		return real_imm
	# Extended lookahead (still strictly 1/2 beat only) when landing right after a long slider tail.
	var ext_grid: Array[float] = _best_half_beat_series(engine, h0, most, SERIES_IMMEDIATE_LATE_STEPS, SERIES_EXTENDED_LATE_STEPS)
	if ext_grid.size() >= 3:
		return ext_grid
	return _strict_real_half_series(engine, lo + 0.005, most, FALLBACK_PAIR_MAX_HORIZON_SEC)

# Mode Boss player series: strictly 1/2 beat on regular maps (never 1/1 or multi-beat fallback).
static func raw_boss_series(engine, lo: float, most: int) -> Array[float]:
	return _strict_player_half_series(engine, lo, most)

# Predict Mode player series: strictly 1/2 beat on regular maps (never 1/1 or multi-beat fallback).
static func player_series(engine, lo: float, most: int) -> Array[float]:
	return _strict_player_half_series(engine, lo, most)

# Extracts a real chart phrase from MOVE_RX where EVERY consecutive gap is strictly 1/2 beat (±PLAYER_HALF_BEAT_TOL_SEC).
# Why: guarantees even off-grid or syncopated pickups never slip 1/1, 3/4, or 2-beat gaps into the player's Pong rail.
static func _strict_real_half_series(engine, lo: float, most: int, horizon_cap_sec: float) -> Array[float]:
	engine._ensure_data()
	var rows: Array = engine._data.get("MOVE_RX", [])
	if rows.is_empty():
		return []
	var turn: float = lo - engine.turn_time(lo)
	var out: Array[float] = []
	for lap in [0, 1]:
		var shift: float = turn + float(lap) * engine.LEN
		var first_idx := rows.bsearch_custom((lo - shift - engine.LAG) * 1000.0 - 10.0, engine._before_ms)
		for idx in range(first_idx, rows.size()):
			var row: Array = rows[idx]
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (lap > 0 and s0 < engine.FROM - 0.02):
				continue
			var t: float = s0 + shift
			if t < lo - 0.005:
				continue
			var lb: float = engine.beat_grid(t).y
			var start_horizon: float = minf(horizon_cap_sec, lb * FALLBACK_PAIR_MAX_HORIZON_BEATS)
			if out.is_empty():
				if t > lo + start_horizon or not break_at(engine, t).is_empty():
					return []
				out.append(t)
				continue
			var half_b: float = engine.beat_grid(out[-1]).y * 0.5
			var gap: float = t - out[-1]
			if gap < half_b - PLAYER_HALF_BEAT_TOL_SEC:
				continue # skip 1/4 stream notes inside a 1/2 beat
			if absf(gap - half_b) <= PLAYER_HALF_BEAT_TOL_SEC and break_at(engine, t).is_empty() and t - out[0] <= FALLBACK_PAIR_MAX_SPAN_SEC:
				out.append(t)
				if out.size() >= most:
					return out
			else:
				if out.size() >= 2:
					return out
				if t <= lo + start_horizon and break_at(engine, t).is_empty():
					out[0] = t
					continue
				return []
	return out if out.size() >= 2 else []

static func series(engine, lo: float, most: int) -> Array[float]:
	engine._last_series_slow = false
	if not engine.s20.is_empty():
		return engine.S20.chart_series(engine.s20, lo, most, engine.next_section() - engine.S20_LEAD - 0.06)
	var custom: Variant = engine.behavior.series(engine, lo, most)
	if custom != null:
		return custom
	var best: Array[float] = []
	# Intentional (owner, 2026-12-29): pack maps (Maps 1-19, never Stage 20) play true uniform 1/2-beat rhythm
	# without jarring 1/1 cuts inside 1/2 patterns. Allow light rhythmic bridging (max 1-2 half-beat notes,
	# preferring real slider tails, never 2 in a row, always starting & ending on real taps, never during breaks).
	var h0: float = engine.next_beat(lo)
	best = _best_half_beat_series(engine, h0, most, 0, SERIES_IMMEDIATE_LATE_STEPS)
	# Candidate 2: pure uniform 1/1-beat taps on genuinely calm 1/1-only passages (never mixed with 1/2).
	if best.size() < 3:
		var slow_best: Array[float] = _best_whole_beat_series(engine, h0, mini(most, 4), 0, SERIES_IMMEDIATE_LATE_STEPS)
		if slow_best.size() >= 3:
			best = slow_best
			engine._last_series_slow = true
	# Candidate 3 (immediate): 2-note real pair right at `lo` (within FALLBACK_PAIR_IMMEDIATE_HORIZON_SEC) so we
	# play nearby drop/transition notes NOW instead of skipping them to wait for a later series.
	# If an extended half-beat series starts on that EXACT same first note (<= 25ms), upgrade to the full run at zero extra delay!
	if best.size() < 3 and break_at(engine, lo).is_empty():
		var imm_pair: Array[float] = mixed_real_series(engine, lo, 2, FALLBACK_PAIR_IMMEDIATE_HORIZON_SEC)
		if imm_pair.size() >= 2:
			var same_start_half: Array[float] = _best_half_beat_series(engine, h0, most, SERIES_IMMEDIATE_LATE_STEPS, SERIES_EXTENDED_LATE_STEPS)
			if same_start_half.size() >= 3 and absf(same_start_half[0] - imm_pair[0]) <= 0.025:
				best = same_start_half
			else:
				best = imm_pair
				engine._last_series_slow = (imm_pair[1] - imm_pair[0]) >= engine.B * 0.85
	# Candidate 4 (extended): ONLY when no immediate notes exist (e.g. mid-slider tail), look slightly further
	# (late 2..3 or extended pair up to FALLBACK_PAIR_MAX_HORIZON_SEC) rather than returning null and losing the turn.
	if best.size() < 2 and break_at(engine, lo).is_empty():
		var ext_half: Array[float] = _best_half_beat_series(engine, h0, most, SERIES_IMMEDIATE_LATE_STEPS, SERIES_EXTENDED_LATE_STEPS)
		if ext_half.size() >= 3:
			best = ext_half
		else:
			var ext_slow: Array[float] = _best_whole_beat_series(engine, h0, mini(most, 4), SERIES_IMMEDIATE_LATE_STEPS, SERIES_EXTENDED_LATE_STEPS)
			if ext_slow.size() >= 3:
				best = ext_slow
				engine._last_series_slow = true
			else:
				var ext_pair: Array[float] = mixed_real_series(engine, lo, 2, FALLBACK_PAIR_MAX_HORIZON_SEC)
				if ext_pair.size() >= 2:
					best = ext_pair
					engine._last_series_slow = (ext_pair[1] - ext_pair[0]) >= engine.B * 0.85
	return best

static func _best_half_beat_series(engine, h0: float, most: int, late_from: int, late_to: int) -> Array[float]:
	var best: Array[float] = []
	var best_score: float = -1.0
	for late in range(late_from, late_to):
		var first: float = h0
		for _s in range(late):
			first = engine.next_beat(first + 0.002)
		if not tap_at(engine, first) or not break_at(engine, first).is_empty() or calm(engine, first):
			continue
		var out: Array[float] = [first]
		var real_n: int = 1
		var added: int = 0
		var tail_added: int = 0
		var empty_added: int = 0
		var prev_real: bool = true
		var has_real_half: bool = false
		for i in range(1, most):
			var t: float = engine.next_beat(out[-1] + 0.002)
			if not break_at(engine, t).is_empty() or calm(engine, t):
				break
			if tap_at(engine, t):
				if prev_real:
					has_real_half = true
				out.append(t)
				real_n += 1
				prev_real = true
			elif prev_real and added < 2 and not in_seam_hole(engine, t):
				# Never bridge an invented half-beat inside the loop seam hole: the chart is empty there.
				var t_next: float = engine.next_beat(t + 0.002)
				if tap_at(engine, t_next) and break_at(engine, t_next).is_empty() and not calm(engine, t_next):
					out.append(t)
					added += 1
					if sound_at(engine, t):
						tail_added += 1
						has_real_half = true # real 1/2 slider tail hitsound followed by real tap
					else:
						empty_added += 1
					prev_real = false
				else:
					break
			else:
				break
		while out.size() > 1 and not tap_at(engine, out[-1]):
			out.pop_back()
		if out.size() >= 3 and real_n >= 2 and has_real_half:
			var sc: float = float(out.size()) * 2.0 - float(empty_added) * 0.9 - float(tail_added) * 0.3 - float(late) * SERIES_LATE_PENALTY_PER_STEP
			if sc > best_score:
				best_score = sc
				best = out
	return best

static func _best_whole_beat_series(engine, h0: float, slow_most: int, late_from: int, late_to: int) -> Array[float]:
	var best: Array[float] = []
	for late in range(late_from, late_to):
		var first: float = h0
		for _s in range(late):
			first = engine.next_beat(first + 0.002)
		if not tap_at(engine, first) or not break_at(engine, first).is_empty():
			continue
		var out: Array[float] = [first]
		for i in range(1, slow_most):
			var t: float = engine.next_beat(out[-1] + 0.002, engine.B)
			# A timing-point reset can snap a full beat to half a beat.
			if t - out[-1] < engine.B * 0.80:
				break
			if not tap_at(engine, t) or not break_at(engine, t).is_empty():
				break
			out.append(t)
		if out.size() >= 3 and out.size() > best.size() + (1 if late > late_from + 1 else 0):
			best = out
	return best

# Extracts a real, un-invented rhythm phrase directly from MOVE_RX (supports mixed 1/1 + 1/2, sliders, and off-beat starts, never during breaks).
static func mixed_real_series(engine, lo: float, most: int, horizon_cap_sec: float = FALLBACK_PAIR_MAX_HORIZON_SEC) -> Array[float]:
	engine._ensure_data()
	var rows: Array = engine._data.get("MOVE_RX", [])
	if rows.is_empty():
		return []
	var turn: float = lo - engine.turn_time(lo)
	var out: Array[float] = []
	for lap in [0, 1]:
		var shift: float = turn + float(lap) * engine.LEN
		var first_idx := rows.bsearch_custom((lo - shift - engine.LAG) * 1000.0 - 10.0, engine._before_ms)
		for idx in range(first_idx, rows.size()):
			var row: Array = rows[idx]
			var s0: float = float(row[0]) / 1000.0 + engine.LAG
			if s0 > engine.FROM + engine.LEN - 0.02 or (lap > 0 and s0 < engine.FROM - 0.02):
				continue
			var t: float = s0 + shift
			if t < lo - 0.005:
				continue
			var lb: float = engine.beat_grid(t).y
			var start_horizon: float = minf(horizon_cap_sec, lb * FALLBACK_PAIR_MAX_HORIZON_BEATS)
			if out.is_empty():
				if t > lo + start_horizon or not break_at(engine, t).is_empty():
					return out
				out.append(t)
				continue
			var gap: float = t - out[-1]
			if gap < lb * FALLBACK_PAIR_MIN_GAP_BEATS:
				continue # skip dense 1/4 stream bursts in player Pong turn
			var max_gap: float = minf(FALLBACK_PAIR_MAX_GAP_SEC, lb * FALLBACK_PAIR_MAX_GAP_BEATS)
			if gap > max_gap or t - out[0] > FALLBACK_PAIR_MAX_SPAN_SEC or not break_at(engine, t).is_empty():
				# If we only found 1 isolated note (e.g. a long slider) and a real phrase starts right after within horizon, slide to it.
				if out.size() == 1 and t <= lo + start_horizon and break_at(engine, t).is_empty():
					out[0] = t
					continue
				return out
			out.append(t)
			if out.size() >= most:
				return out
	return out
