extends RefCounted

# --- Configurable boss pre-attack wait caps (single-variable tuning) ---
# Maximum wait (seconds) after the boss paddle bounce before its first note in `_phrase()` starts.
# Tightened from 0.50s to 0.34s so boss turns start crisply without stalling gameplay flow.
const BOSS_PHRASE_START_MAX_SEC: float = 0.34
# Maximum wait (seconds) after the boss paddle bounce before its first note in `_plain()` starts.
# Tightened from 1.10s to 0.65s to avoid long idle waits before sparse boss counter-attacks.
const BOSS_PLAIN_START_MAX_SEC: float = 0.65
# --- Configurable player-side kill condition on boss existing sliders (single-variable tuning) ---
# Speed multiplier applied when the boss fires out of an existing slider (`burst` with slider tail or `curve` attack)
# so direct slider shots genuinely threaten to score on the player instead of being 100% trivially caught.
# Valid range: [1.05 .. 1.25].
const BOSS_SLIDER_KILL_SPEED_MULT: float = 1.16
# Minimum readable flight air time (seconds) for direct boss slider shots (prevents untankable blind teleports).
const BOSS_SLIDER_MIN_AIR_KIAI_SEC: float = 0.245
const BOSS_SLIDER_MIN_AIR_CALM_SEC: float = 0.275
# Maximum direct horizontal exit speed (px/s) on boss slider finishers.
const BOSS_SLIDER_MAX_VX_PX: float = 940.0
# Scoring weight favoring natural slider orientations that aim into the open lane away from the player's paddle.
const BOSS_SLIDER_OPEN_LANE_WEIGHT: float = 2.6
# --- Configurable Mode Extra regular-map direct slider pressure & punitive counter-attack parameters ---
# Random corner inset (px) on Mode Extra circle-ending boss bursts.
const EXTRA_CIRCLE_CORNER_ROOM_MAX_PX: float = 16.0
# Open-lane aiming weights on Mode Extra (favors direct slider trajectories into open corners away from s.me).
const EXTRA_CIRCLE_OPEN_LANE_WEIGHT: float = 1.6
const EXTRA_SLIDER_OPEN_LANE_WEIGHT: float = 2.8
# Speed boost, horizontal cap, and minimum readable air time (seconds) on punitive Mode Extra counter-attacks.
const EXTRA_PUNISH_SPEED_MULT: float = 1.12
const EXTRA_PUNISH_MIN_AIR_SEC: float = 0.200
const EXTRA_PUNISH_MAX_VX_PX: float = 1100.0
const EXTRA_PUNISH_OPEN_LANE_WEIGHT: float = 3.2
# Preferred launch X window (px) on Mode Extra bursts for crisp athletic cross-court pace.
const EXTRA_LAUNCH_X_BASE_PX: float = 236.0
const EXTRA_LAUNCH_X_SPAN_PX: int = 44
# Slider feint arrow reveal (seconds before release) on Mode Extra boss sliders >= 1.25 beats.
const EXTRA_SLIDER_FEINT_SEC: float = 0.230
# Crisp return air time (seconds) on Mode Extra reverse sliders ("MINE") even when hit with a 300 (100/MISS scale by MINE[]).
const EXTRA_REVERSE_BASE_AIR_SEC: float = 0.255

static func leave(engine, s: OverdriveFight, pts: Array, rev: bool, out_v: float) -> Array:
	var g_val: int = engine.get_gear()
	var top_vy: float = minf(400.0, 230.0 + 45.0 * float(g_val) + 12.0 * float(mini(6, engine.rank(s))) if g_val > 0 else 230.0)
	var wide: float = PongArenaRenderer.WIDE
	var L: Array = pts if rev else pts.duplicate()
	if not rev:
		L.reverse()
	var e0 := Vector2(float(L[0][0]) * wide, float(L[0][1]))
	var i: int = 1
	while i < L.size() - 1 and e0.distance_to(Vector2(float(L[i][0]) * wide, float(L[i][1]))) < 16.0:
		i += 1
	var t_idx: int = 1
	while t_idx < L.size() - 1 and e0.distance_to(Vector2(float(L[t_idx][0]) * wide, float(L[t_idx][1]))) < 3.5:
		t_idx += 1
	var tan_long: Vector2 = e0 - Vector2(float(L[i][0]) * wide, float(L[i][1]))
	var tan_tip: Vector2 = e0 - Vector2(float(L[t_idx][0]) * wide, float(L[t_idx][1]))
	var vy: float = clampf(tan_long.y / maxf(1.0, absf(tan_long.x)) * (out_v * wide), -top_vy, top_vy)
	# Hard reject any boss slider whose visual exit or final tip curls right toward the boss!
	if tan_long.x >= -2.0 or (tan_tip.length() > 2.0 and tan_tip.x >= -0.5):
		return [vy, PI]
	var vel_ang: float = atan2(vy, -out_v * wide)
	var a_long: float = absf(wrapf(tan_long.angle() - vel_ang, -PI, PI))
	var a_tip: float = absf(wrapf(tan_tip.angle() - vel_ang, -PI, PI)) if tan_tip.length() > 3.0 else a_long
	return [vy, maxf(a_long, a_tip * 0.65)]

static func wave(engine) -> Array:
	engine._ensure_data()
	return engine._data["FORMS"]["wave"]

# The slider the map has at this moment, long enough to be an attack by itself. For a reverse: one of its own long reverses.
static func own_slider(engine, T0: float, rev: bool) -> Array:
	engine._ensure_data()
	var at_ms: float = (engine.turn_time(T0) - engine.LAG) * 1000.0
	var best: Array = []
	var near: float = 1e12 if rev or engine.only == "map" else 25.0
	var has_rev: bool = rev and engine._data["MOVE"]["s"].any(func(h: Array) -> bool: return int(h[4]) > 1 and float(h[2]) >= engine.LONG_PX)
	for h in engine._data["MOVE"]["s"]: # a map without any long reverse: one of its long sliders, there and back (never tiny buzz sliders)
		if (int(h[4]) > 1) != has_rev or float(h[2]) < engine.LONG_PX:
			continue
		if absf(float(h[0]) - at_ms) < near:
			near = absf(float(h[0]) - at_ms)
			best = h
	return best

static func fastest(engine, s: OverdriveFight) -> float:
	return minf(engine.PHRASE_SPEED, 226.0 * PongArenaRenderer.WIDE * 1.15 / lerpf(engine.AIR[0], engine.AIR[1], engine.grow(s)))

static func phrase(engine, s: OverdriveFight, b: PongBall, c: float) -> Variant:
	if not engine.s20.is_empty():
		return engine.S20.volley(engine, s, b, c, false)
	var rows: Array = engine._data.get("MOVE_RX", [])
	var turn: float = c - engine.turn_time(c)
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
		var shift: float = turn + float(lap) * engine.LEN
		for i in range(rows.size()):
			var row: Array = rows[i]
			var base_t: float = float(row[0]) / 1000.0 + engine.LAG
			if base_t > engine.FROM + engine.LEN - 0.02 or (lap > 0 and base_t < engine.FROM - 0.02):
				continue
			var t: float = base_t + shift
			if t < free - 0.02:
				continue
			if L.size() >= engine.PHRASE_FAR * 2 or t > (c + BOSS_PHRASE_START_MAX_SEC if L.is_empty() else free + engine.B * 1.05) or t > c + engine.LATE + 1.9:
				stop_scan = true
				break
			free = t
			L.append(t)
			nums.append(int(row[3]) % 9 + 1)
			flat.append(row[1])
			flat.append(row[2])
			real.append(row.size() >= 7)
			if row.size() < 7:
				continue
			free = t + (float(row[4]) - float(row[0])) / 1000.0
			slides[L.size() - 1] = [float(row[4]) - float(row[0]), int(row[5]), row[6]]
			if int(row[5]) % 2 == 0: # Intentional (owner): one that comes back never shoots, it points at the boss while the ball goes the other way
				continue
			for m in range(1):
				var n: int = L.size() - m
				if L[m] > c + BOSS_PHRASE_START_MAX_SEC:
					break
				if n > engine.PHRASE_FAR or free - L[m] > 1.9 and n > 1 or real.slice(m).count(true) > engine.PHRASE_SLIDERS or (engine.behavior.pack_rules and free - c < 0.38):
					continue
				var good: float = float(mini(real.slice(m).count(true), 2)) * 2.0 + (1.0 if i + 1 >= rows.size() or int(rows[i + 1][3]) == 0 else 0.0) # the end of a combo
				var drop_at: float = engine._next_drop(c, 0.75)
				if drop_at > 0.0 and absf(L[m] - drop_at) <= 0.08:
					good += 35.0 # natural drop emphasis: strongly prefer phrases whose first circle pops right on the Kiai drop!
				if engine.behavior.pack_rules and float(row[4]) - float(row[0]) >= engine.B * 1450.0:
					good += 4.0 # Intentional (owner, 2026-12-27): prefer slow curved sliders (1.5+ beat) for feints on pack maps
				if n > engine.PHRASE or n == 1: # only when nothing shorter, or longer than one slider, works
					good -= 10.0
				ends.append([good + float(n) * 0.1, L.size(), m])
	ends.sort_custom(func(a: Array, z: Array) -> bool: return float(a[0]) > float(z[0]))
	for e in ends.slice(0, engine.PHRASE_TRIES): # all in one frame: never long enough to be felt
		var m: int = e[2]
		var n: int = int(e[1]) - m
		var some: Array[float] = L.slice(m, m + n)
		for aside in range(2): # as it is in the map, else with the notes that touch moved aside
			var Q: Array = engine._place(flat, m, n, slides, fastest(engine, s))
			if aside == 1:
				if n == 1:
					break
				engine.Rails.apart(engine, s, some, Q)
				if not engine.spread_last: # nothing touched: the very same try
					break
			var p: Variant = burst(engine, s, b, c, {"L": some, "Q": Q, "N": nums.slice(m), "keep": float(e[0]) >= 90.0})
			if p == null:
				continue
			if float(p["off"]) < engine.PHRASE_OFF and (float(e[0]) >= 90.0 or engine._clutter(p["R"], engine.pre_time(s)) < 0):
				return p
	return null

# Intentional (owner, 2026-12-26): a slider always shoots at the player's side, never at a wall: 4 out of 4. Circles shoot from anywhere.
static func direct(_engine, s: OverdriveFight, y: float, vy: float, air: float) -> bool:
	var land: float = y + vy * air
	return land > s.top_y + 6.0 and land < s.low_y - 6.0

# The last slider the player taps: turned toward the boss, away from the notes that are still there. The ball leaves the way it points.
static func to_boss(engine, R: Array) -> void:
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
			var v: Vector2 = engine._pivot(Vector2(float(e[0]), float(e[1])), head, a)
			if v.y < 66.0 or v.y > 208.0 or v.x > 338.0:
				sc -= 10.0
		var tip: Vector2 = engine._pivot(head + far, head, a)
		for k in range(R.size() - 1):
			var o := Vector2(float(R[k]["x"]) * PongArenaRenderer.WIDE, float(R[k]["y"]))
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(o, Vector2(head.x * PongArenaRenderer.WIDE, head.y), Vector2(tip.x * PongArenaRenderer.WIDE, tip.y))
			if near.distance_to(o) < engine.R_NORMAL * 2.0 and k >= R.size() - 3:
				sc -= 1.5
		if sc > best_score:
			best_score = sc
			best = a
	for e in P:
		var v: Vector2 = engine._pivot(Vector2(float(e[0]), float(e[1])), head, best)
		e[0] = v.x
		e[1] = v.y
	R[-1]["out"] = wrapf(is_at + best, -PI, PI)

# Intentional (owner, 2026-12-26: "he sends the ball too often in the same bottom corner"): the sliders of a map mostly go down, so 7 shots out of 10
# landed there. He remembers where the last ones went and prefers another place: the run is mirrored up and down, never bent more than before.
static func again(engine, y: float) -> float:
	var sum: float = 0.0
	var lands: Array = engine.osu.get("lands", [])
	for i in range(lands.size()):
		sum += [1.0, 0.6, 0.4, 0.25][i] * maxf(0.0, 1.0 - absf(y - float(lands[i])) / 60.0)
	return sum

static func lands(engine, p: Dictionary) -> void:
	var lands: Array = engine.osu.get("lands", [])
	var from: Array = p["P"][-1]
	lands.push_front(engine.fold_y(float(from[1]), float(p["vy"]), (float(from[0]) - 24.0) / maxf(1.0, absf(float(p["vx"])))))
	engine.osu["lands"] = lands.slice(0, 4)

# Intentional (owner, 2026-12-26): on his map he never sends an empty ball back. Nothing above works there: he plays the next notes as they are,
# as circles and at their own time, even far apart (the calm bars before the first drop), and the last one shoots.
static func plain(engine, s: OverdriveFight, b: PongBall, c: float) -> Variant:
	var turn: float = c - engine.turn_time(c)
	var L: Array[float] = []
	var flat: Array = []
	var nums: Array = []
	var slides: Dictionary = {}
	var free: float = c + 0.14
	var stop_scan: bool = false
	for lap in [0, 1]:
		if stop_scan:
			break
		var shift: float = turn + float(lap) * engine.LEN
		for row in engine._data.get("MOVE_RX", []):
			var base_t: float = float(row[0]) / 1000.0 + engine.LAG
			if base_t > engine.FROM + engine.LEN - 0.02 or (lap > 0 and base_t < engine.FROM - 0.02):
				continue
			var t: float = base_t + shift
			if t < free - 0.02:
				continue
			if L.size() >= 5 or t > (c + BOSS_PLAIN_START_MAX_SEC if L.is_empty() else L[-1] + engine.B * 2.1) or L.size() > 1 and t > c + 1.9:
				stop_scan = true
				break
			if engine.s20.is_empty() and not L.is_empty() and t - L[-1] < engine.B * 0.45: # a burst: one circle for it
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
			var Q: Array = engine._place(flat, 0, n, kept, fastest(engine, s))
			engine.Rails.apart(engine, s, some, Q)
			var p: Variant = burst(engine, s, b, c, {"L": some, "Q": Q, "N": nums})
			if p != null:
				return p
	return null

# His attack on a true map: a run of the map, circles and little sliders, and the last one shoots.
static func burst(engine, s: OverdriveFight, b: PongBall, c: float, phrase: Dictionary = {}) -> Variant:
	var burst_lo: float = c + 0.16
	if phrase.is_empty():
		var k_b: float = engine._next_drop(c, 0.56)
		if engine.s20.is_empty() and k_b >= burst_lo and engine.notes_between(burst_lo, k_b - 0.022).is_empty():
			burst_lo = k_b - 0.02
	var run: Dictionary = phrase if not phrase.is_empty() else engine._run(s, burst_lo, maxi(3, engine.CHAIN[engine.heat] + engine.Rails.more(engine, s) - (s.rng.next_int(3) if engine.TELL > 0.0 and engine.heat > 1 else 0)), 2)
	if run.is_empty() or run["L"].size() < 2 and (phrase.is_empty() or run["Q"][-1].size() < 3):
		return null
	var L: Array[float] = run["L"]
	var Q: Array = run["Q"]
	var is_extra_reg: bool = s.extra_rush and engine.s20.is_empty() and not s.b01_mode
	var is_punish: bool = is_extra_reg and bool(engine.osu.get("punish", false))
	if Q[-1].size() > 2 and int(Q[-1][2]["times"]) % 2 == 0:
		Q[-1].resize(2) # only its circle: a slider that comes back never shoots
	for t in L:
		if not engine.window_free(s, b, t):
			return null
	var keep: bool = bool(phrase.get("keep", false)) # a passage the owner chose: as he validated it
	# Tighter corner margin on slider finishers and Mode Extra circle bursts so boss shots threaten open corners instead of midfield.
	var circle_room_span: float = EXTRA_CIRCLE_CORNER_ROOM_MAX_PX if is_extra_reg else 52.0
	var room: float = 10.0 if (keep or is_punish) else (10.0 + s.rng.next() * (24.0 if Q[-1].size() > 2 else circle_room_span))
	var best: Dictionary = {}
	var best_score: float = -1e9
	var built: Dictionary = {}
	for way in range(4 * engine.BENDS.size() if Q[-1].size() > 2 else 4): # moved, mirrored, never bent
		if way % 4 == 0 and best_score > 4.3 - float(way / 4) * 3.0: # the next ones cannot do better: 0.6 + 2 + 1.6 at the very most, less the turning
			break
		var whole: float = engine.BENDS[way / 4][0]
		var turned: float = engine.BENDS[way / 4][1]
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
						one[k] = engine._pivot(one[k], Vector2(214.0, 136.0), whole)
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
				last[k] = engine._pivot(last[k], last[0], turned)
		if last.size() > 1: # it ends away from the player: no angle can be good
			var back: int = last.size() - 2
			while back > 1 and last[-1].distance_to(last[back]) < 12.0:
				back -= 1
			if last[-1].x >= last[back].x or (last.size() >= 3 and last[-1].x > last[-2].x + 0.5):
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
						if Vector2((v.x - o.x) * PongArenaRenderer.WIDE, v.y - o.y).length() < engine.R_NORMAL * 1.4:
							falls = true
			if falls:
				continue
		var tail: Array = last.slice(1) if last.size() > 1 else [pts[-2][0], last[0]]
		if dy != 0.0:
			tail = tail.map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y + dy))
		var launch_x_target: float = (EXTRA_LAUNCH_X_BASE_PX + float(s.rng.next_int(EXTRA_LAUNCH_X_SPAN_PX))) if is_extra_reg else (220.0 + float(s.rng.next_int(56)))
		var dx: float = clampf(launch_x_target - tail[-1].x, 96.0 - lo_x, maxf(96.0 - lo_x, 340.0 - hi_x))
		var end_x: float = tail[-1].x + dx
		if end_x < 145.0 or end_x > 305.0:
			continue
		var ve: float = engine.exit_speed(s, end_x)
		var lv: Array = leave(engine, s, tail.map(func(v: Vector2) -> Array: return [v.x + dx, v.y]), false, ve)
		var sc: float = s.rng.next() * 0.6 - float(lv[1]) * (1.2 if phrase.is_empty() else 6.0) - float(way / 4) * 3.0 # the most faithful one that works, always
		var in_kiai_shot: bool = engine.is_kiai_song(engine.turn_time(L[-1]) - engine.LAG)
		if last.size() > 1 or not engine.s20.is_empty(): # any slider that shoots, a phrase or the end of a run
			var air: float = (end_x - 24.0) / ve
			var own_way: float = float(lv[0])
			var own_off: float = float(lv[1])
			# Why: always keep shots direct (avoid wall bounces) so the trajectory read stays clean.
			for m in [room, 10.0]:
				lv[0] = clampf(own_way, (s.top_y + m - tail[-1].y) / air, (s.low_y - m - tail[-1].y) / air)
				lv[1] = own_off + absf(atan2(float(lv[0]), ve) - atan2(own_way, ve))
				if float(lv[1]) <= engine.PHRASE_OFF:
					break
			if float(lv[1]) > engine.PHRASE_OFF:
				continue
			sc -= absf(atan2(float(lv[0]), ve) - atan2(own_way, ve)) * 6.0
			sc += [2.0, 1.2, 0.6, 0.0][way % 4] # the way it is in the map, else only left and right swapped: the player is on the left
		else:
			# Why (owner invariant): circle-ending bursts have no slider curve to read, so they ALWAYS follow the
			# natural direction of the last two circles — strictly direct (zero wall bounce), never an arbitrary corner snap.
			var air_c: float = (end_x - 24.0) / ve
			lv[0] = clampf(float(lv[0]), (s.top_y + 10.0 - tail[-1].y) / air_c, (s.low_y - 10.0 - tail[-1].y) / air_c)
		if engine.Rhythm.mean(engine, s):
			var lane_w: float = EXTRA_PUNISH_OPEN_LANE_WEIGHT if is_punish else ((EXTRA_SLIDER_OPEN_LANE_WEIGHT if is_extra_reg else BOSS_SLIDER_OPEN_LANE_WEIGHT) if last.size() > 1 else (EXTRA_CIRCLE_OPEN_LANE_WEIGHT if is_extra_reg else 1.0))
			sc += absf(engine.fold_y(tail[-1].y, float(lv[0]), (end_x - 24.0) / ve) - s.me) / 110.0 * lane_w
		if not keep:
			sc -= again(engine, engine.fold_y(tail[-1].y, float(lv[0]), (end_x - 24.0) / ve)) * 5.0 # stronger than one step of turning, or it never wins
		if sc > best_score:
			best_score = sc
			best = {"pts": pts, "last": last, "dy": dy, "tail": tail, "dx": dx, "ve": ve, "vy": float(lv[0]), "off": float(lv[1])}
	if best.is_empty():
		return null
	var col: String = engine.next_combo()
	var R_arr: Array = []
	for i in range(L.size()):
		var one: Array = best["last"] if i == L.size() - 1 else best["pts"][i]
		R_arr.append({"T": L[i], "x": one[0].x + float(best["dx"]), "y": one[0].y + float(best["dy"]), "t": L[i] - c, "hit": -1.0, "bad": false, "done": false, "c": col, "n": run["N"][i] if run.has("N") else i % 9 + 1})
		if one.size() > 1:
			var P: Array = []
			var far: float = 0.0 # as seen on the screen
			for j in range(1, one.size()):
				if j > 1:
					far += Vector2((one[j].x - one[j - 1].x) * PongArenaRenderer.WIDE, one[j].y - one[j - 1].y).length()
				P.append([one[j].x + float(best["dx"]), one[j].y + float(best["dy"]), far])
			R_arr[-1]["slide"] = {"P": P, "L": far, "for": Q[i][2]["for"], "times": Q[i][2]["times"]}
	engine._show(R_arr)
	var end: Vector2 = best["tail"][-1] + Vector2(float(best["dx"]), 0.0)
	var push: float = engine._power(s, end.x, float(best["ve"]))
	var dyn: float = clampf(engine._dyn_pace, 0.90, 1.20)
	var min_vx: float = 0.0
	var has_slider_tail: bool = R_arr[-1].has("slide")
	if has_slider_tail:
		var sl_end: Dictionary = R_arr[-1]["slide"]
		var sl_mean: float = float(sl_end["L"]) * float(sl_end["times"]) / maxf(0.05, float(sl_end["for"]))
		var slope_vis: float = Vector2(PongArenaRenderer.WIDE, float(best["vy"]) / maxf(1.0, float(best["ve"]))).length()
		min_vx = sl_mean * 0.85 / maxf(1.0, slope_vis) # zero handbrake at slider tail
	var slider_boost: float = BOSS_SLIDER_KILL_SPEED_MULT if has_slider_tail else 1.0
	var punish_boost: float = EXTRA_PUNISH_SPEED_MULT if is_punish else 1.0
	if is_punish:
		engine.osu["punish"] = false
	var in_kiai_out: bool = engine.is_kiai_song(engine.turn_time(L[-1]) - engine.LAG)
	# Why: Mode Extra uses its own crisp air-time floor (0.178s punish / 0.195s Kiai / 0.215s calm) instead of being
	# clamped back up to 0.275s, so boss lasers genuinely challenge osu! player reflexes without turning into teleports.
	var min_air_s: float
	var vx_cap_s: float
	if is_extra_reg:
		min_air_s = EXTRA_PUNISH_MIN_AIR_SEC if is_punish else (MapperCheat.EXTRA_BOSS_AIR_KIAI_SEC if in_kiai_out else MapperCheat.EXTRA_BOSS_AIR_CALM_SEC)
		vx_cap_s = EXTRA_PUNISH_MAX_VX_PX if is_punish else MapperCheat.EXTRA_BOSS_MAX_VX_PX
	else:
		min_air_s = BOSS_SLIDER_MIN_AIR_KIAI_SEC if in_kiai_out else BOSS_SLIDER_MIN_AIR_CALM_SEC
		vx_cap_s = BOSS_SLIDER_MAX_VX_PX
	var max_vx_s: float = minf(vx_cap_s, maxf(420.0, (end.x - 24.0) / min_air_s)) if (has_slider_tail or is_extra_reg) else 1020.0
	var vx_out: float = -minf(max_vx_s, maxf(min_vx, float(best["ve"]) * push * dyn * slider_boost * punish_boost))
	var vy_out: float = float(best["vy"]) * (absf(vx_out) / maxf(1.0, float(best["ve"])))
	var T1: float = L[-1] + (float(Q[-1][2]["for"]) if Q[-1].size() > 2 else 0.0)
	if not engine.s20.is_empty() and not engine.window_free(s, b, L[0], T1):
		return null
	var out: Dictionary = {
		"chain": true, "off": best["off"], "R": R_arr, "x": b.x, "y": b.y, "P": [[end.x, end.y, 0.0]], "L": 0.0, "T0": L[0], "T1": T1, "rev": false, "mine": 0,
		"head": {"T": L[0], "t": L[0] - c, "x": R_arr[0]["x"], "y": R_arr[0]["y"], "c": col, "n": 1, "hit": -1.0, "bad": false, "done": true},
		"half": false, "c0": c, "bx": b.x, "by": b.y, "d": 0.0, "kind": "chain",
		"vx": vx_out, "vy": vy_out, "age": 0.0, "on": false, "c": col, "n": 1, "t": 1.0,
	}
	if is_punish:
		out["punish"] = true
	if engine.behavior.pack_rules and Q[-1].size() > 2 and float(Q[-1][2]["for"]) >= engine.B * (1.25 if is_extra_reg else 1.45):
		out["feint"] = EXTRA_SLIDER_FEINT_SEC if is_extra_reg else 0.28 # slow/medium slider feint: forces reading the curve tangent
	return out

static func curve(engine, s: OverdriveFight, b: PongBall, c: float, rev: bool = false, pick: Dictionary = {}) -> Variant:
	var v: float = absf(b.vx)
	var x0: float = minf(215.0, 24.0 + engine.spit(s) * engine.room_time(s)) if rev else 330.0
	var lo: float = c + (maxf(engine.pre_time(s), (x0 - b.x) / clampf(v, 200.0, 500.0)) if rev else 0.1)
	if rev and engine.force == null and engine.s20.is_empty():
		lo = c + maxf(engine.ar_pre() - engine.Rails.APPROACH_GRACE, (x0 - b.x) / 500.0)
	if pick.is_empty() and rev and engine.force == null and engine.calm(lo + 0.15):
		return null
	var cand_notes: Array[float] = engine.notes_between(lo, lo + 0.24, false)
	var T0: float = cand_notes[0] if not cand_notes.is_empty() else engine.next_beat(lo)
	if not pick.is_empty():
		T0 = pick.T0
	if not rev and pick.is_empty():
		var k_c: float = engine._next_drop(c, 0.54)
		if k_c >= lo and k_c <= lo + 0.42 and (cand_notes.is_empty() or k_c <= T0 + 0.022):
			T0 = k_c
	var wave: bool = engine.only == "wave" or engine.only.is_empty() and engine.behavior.wave_enabled and engine.osu.get("kind", "") != "wave" and not engine.calm(T0) and (bool(engine.osu.get("wave_now", false)) or s.rng.next_int(engine.WAVE_ONE_IN) == 0)
	engine.osu["kind"] = "wave" if wave else "map"
	var own: Array = [] if wave else own_slider(engine, T0, rev or not pick.is_empty())
	if not engine.s20.is_empty():
		if own.is_empty() or int(own[4]) != (2 if rev else 1):
			return null
		var mapped: float = float(own[0]) / 1000.0 + engine.LAG
		if mapped < lo or absf(mapped - T0) > 0.025:
			return null
		T0 = mapped
	if not wave and own.is_empty():
		return null
	var half_span: float = engine.B * 0.5 * clampf(roundf(maxf(float(own[3]) / 1000.0, 0.25) / (engine.B * 0.5)), 2.0, 3.0) if (rev and not wave) else engine.B
	if not pick.is_empty():
		half_span = pick.span
	elif rev and not engine.s20.is_empty():
		half_span = float(own[3]) / 1000.0
	elif rev:
		# Intentional (owner, 2026-12-27): boss reverse sliders must be mapped to real beats/sounds in gameplay (head, bounce and release on-grid).
		var best_t: float = -1.0
		var best_hs: float = half_span
		var best_t_sc: float = -1e9
		var spans: Array[float] = [half_span]
		if not is_equal_approx(half_span, engine.B):
			spans.append(engine.B)
		if engine.force == null and not wave:
			var beat: float = engine.beat_grid(T0).y
			spans = [beat, beat * 0.5]
		var probe: float = engine.next_beat(lo, engine.B * 0.5)
		# An optional reverse must not sit in front of an earlier playable circle.
		var until := lo + 0.65
		if engine.force == null:
			until = c + 0.75
			var taps: Array = engine.notes_between(c + engine.ar_pre() - engine.Rails.APPROACH_GRACE, until)
			if not taps.is_empty():
				until = minf(until, taps[0] + 0.022)
		while probe <= until:
			if engine._sound_at(probe) and (engine.force != null or engine._tap_at(probe)):
				var gr: Vector2 = engine.beat_grid(probe)
				var bf: float = (probe - gr.x) / maxf(1e-4, gr.y)
				var base_sc: float = (1.5 if absf(bf - roundf(bf)) < 0.05 else 0.0) - (probe - lo) * 0.5
				for hs_cand in spans:
					if engine.calm(probe + hs_cand):
						continue
					var mid_snd: bool = engine._sound_at(probe + hs_cand)
					if engine.force == null and not engine.PlayerReverses.valid(engine, s, b, probe, hs_cand, 2):
						continue
					var sc_t: float = base_sc + (3.0 if mid_snd else 0.0) + (2.0 if engine._sound_at(probe + 2.0 * hs_cand) else 0.0) + (0.2 if is_equal_approx(hs_cand, half_span) else 0.0)
					if sc_t > best_t_sc:
						best_t_sc = sc_t
						best_t = probe
						best_hs = hs_cand
			probe = engine.next_beat(probe + 0.002, engine.B * 0.5)
		if best_t >= 0.0:
			T0 = best_t
			half_span = best_hs
		elif engine.force == null:
			return null
	var y0: float = clampf(engine.fold_y(b.y, b.vy, T0 - c), 66.0, 206.0)
	var x1: float = (290.0 + float(s.rng.next_int(46))) if rev else minf(268.0, 24.0 + engine.spit(s) * engine.room_time(s))
	var best_P: Variant = null
	var best_score: float = -99.0
	var best_kind: String = "none"
	var best_vy: float = 0.0
	var best_v: float = 0.0
	var is_mean: bool = engine.Rhythm.mean(engine, s)
	var v1: float = engine.exit_speed(s, x0 if rev else x1)
	var most_x: float = x1
	var wide_f: float = PongArenaRenderer.WIDE
	var miss_ang: float = 9.0
	for _turn in range(4):
		if miss_ang <= 0.2:
			break
		var Q: Array = wave(engine)[s.rng.next_int(wave(engine).size())] if wave else own[1]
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
				var chord: float = float(own[2]) * engine.TRUE_K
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
			var ve: float = v1 if rev else engine.exit_speed(s, xe)
			var lv: Array = leave(engine, s, L, rev, ve)
			var w_vy: float = float(lv[0])
			var off: float = float(lv[1])
			var e_pt: Array = L[0] if rev else L[L.size() - 1]
			var in_kiai_curve: bool = not rev and engine.is_kiai_song(engine.turn_time(T0) - engine.LAG)
			if wave: # Intentional (owner, 2026-12-26): it keeps its shape, but no slider sends the ball into a wall or backwards
				var fly: float = (float(e_pt[0]) - 24.0) / ve
				var bent: float = clampf(w_vy, (s.top_y + 10.0 - float(e_pt[1])) / fly, (s.low_y - 10.0 - float(e_pt[1])) / fly)
				off += absf(atan2(bent, ve * wide_f) - atan2(w_vy, ve * wide_f))
				w_vy = bent
				if off > 0.45:
					continue
			if not wave:
				var fly_c: float = (float(e_pt[0]) - 24.0) / ve
				# Why: reject wall-banked slider releases to keep the trajectory read clean.
				if off > engine.PHRASE_OFF or not direct(engine, s, float(e_pt[1]), w_vy, fly_c):
					continue
			var plen: float = 0.0
			for j in range(1, L.size()):
				plen += Vector2((float(L[j][0]) - float(L[j - 1][0])) * wide_f, float(L[j][1]) - float(L[j - 1][1])).length()
			var sc: float = minf(1.0, plen / 260.0) * 1.6 + s.rng.next() * 0.25 - off * 4.0
			if is_mean:
				var lane_wc: float = 1.0 if rev else BOSS_SLIDER_OPEN_LANE_WEIGHT
				sc += absf(engine.fold_y(float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / ve) - s.me) / 110.0 * lane_wc
			if not rev:
				sc -= again(engine, engine.fold_y(float(e_pt[1]), w_vy, (float(e_pt[0]) - 24.0) / ve)) * 2.0
			if sc > best_score and engine._lump(L, engine.R_NORMAL * 1.85) <= engine.LUMP:
				best_score = sc
				best_P = L
				best_vy = w_vy
				best_v = ve
				miss_ang = off
				best_kind = engine.osu["kind"]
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
		T1 = T0 + 2.0 * engine.B * maxf(1.0, roundf(total_L / clampf(v * 1.1, 260.0, 480.0) / engine.B))
	else:
		T1 = engine.G + roundf((T0 + total_L / clampf(v * 1.1, 260.0, 520.0) - engine.G) / engine.B) * engine.B
	var min_span: float = total_L * (2.0 if rev else 1.0) / 560.0
	if not wave: # its own time, on the grid of the song (reverse bounce + release always on exact half-beat/beat grid)
		T1 = T0 + (2.0 * half_span if rev else maxf(0.08, float(own[3]) / 1000.0 * float(own[4])))
		min_span = 0.0
	if not rev and not pick.is_empty():
		T1 = T0 + pick.span * pick.trips
		if total_L > pick.span * engine.PHRASE_SPEED:
			return null
	while T1 - T0 < min_span:
		T1 += engine.B / (1.0 if rev else 2.0)
	if engine.s20.is_empty() and engine.force == null and (engine.in_seam_hole(T0) and not engine._sound_at(T0) or not engine._break_at(T0).is_empty() or not engine._break_at(T1).is_empty()):
		return null
	if not engine.window_free(s, b, T0, T1):
		return null
	var is_extra_any: bool = s.extra_rush and engine.s20.is_empty() and not s.b01_mode
	var is_extra_curve: bool = not rev and is_extra_any
	var is_punish_curve: bool = is_extra_curve and bool(engine.osu.get("punish", false))
	var push: float = 1.0 if rev else engine._power(s, float(P_arr[-1][0]), best_v)
	if rev and is_extra_any:
		# Why: even a 300 on a Mode Extra reverse slider should return briskly (not a 450 px/s floater),
		# while a 100 (1.26x) or MISS (1.62x) turns into a genuinely dangerous corner shot.
		var rev_x: float = float(P_arr[0][0])
		push = maxf(1.0, minf(820.0, (rev_x - 24.0) / EXTRA_REVERSE_BASE_AIR_SEC) / maxf(1.0, best_v))
	var dyn_c: float = clampf(engine._dyn_pace, 0.90, 1.12) if rev else clampf(engine._dyn_pace, 0.90, 1.20)
	var slider_boost_c: float = 1.0 if rev else BOSS_SLIDER_KILL_SPEED_MULT
	var punish_boost_c: float = EXTRA_PUNISH_SPEED_MULT if is_punish_curve else 1.0
	if is_punish_curve:
		engine.osu["punish"] = false
	var in_kiai_c: bool = engine.is_kiai_song(engine.turn_time(T1) - engine.LAG)
	var min_air_c: float
	var vx_cap_c: float
	if is_extra_curve:
		min_air_c = EXTRA_PUNISH_MIN_AIR_SEC if is_punish_curve else (MapperCheat.EXTRA_BOSS_AIR_KIAI_SEC if in_kiai_c else MapperCheat.EXTRA_BOSS_AIR_CALM_SEC)
		vx_cap_c = EXTRA_PUNISH_MAX_VX_PX if is_punish_curve else MapperCheat.EXTRA_BOSS_MAX_VX_PX
	else:
		min_air_c = BOSS_SLIDER_MIN_AIR_KIAI_SEC if in_kiai_c else BOSS_SLIDER_MIN_AIR_CALM_SEC
		vx_cap_c = BOSS_SLIDER_MAX_VX_PX
	var max_vx_c: float = 1020.0 if rev else minf(vx_cap_c, maxf(420.0, (float(P_arr[-1][0]) - 24.0) / min_air_c))
	var vx_c: float = -minf(max_vx_c, best_v * push * dyn_c * slider_boost_c * punish_boost_c)
	var vy_c: float = best_vy * (absf(vx_c) / maxf(1.0, best_v))
	var combo_col: String = engine.next_combo() if pick.is_empty() else pick.color
	var curve_out: Dictionary = {
		"P": P_arr, "L": total_L, "T0": T0, "T1": T1, "rev": rev, "mine": 0,
		"head": {"T": T0, "t": T0 - c, "x": float(P_arr[0][0]), "y": float(P_arr[0][1]), "c": combo_col, "n": 1, "hit": -1.0, "bad": false, "done": not rev},
		"silent_tail": (rev or not pick.is_empty()) and not engine._sound_at(T1), "c0": c, "bx": b.x, "by": b.y, "d": 0.0,
		"kind": best_kind, "vx": vx_c, "vy": vy_c, "age": 0.0, "on": false,
		"c": combo_col, "n": 1, "t": 1.0,
	}
	if is_punish_curve:
		curve_out["punish"] = true
	return curve_out


# Only replace short pairs after the boss actually returned the ball.
static func vary_pair(engine, s, b, c: float, pair: Dictionary) -> Dictionary:
	if not pair.has("chain") or pair.R.size() != 2 or pair.has("curated") or pair.R[0].has("slide"):
		return pair
	var t: float = pair.T0
	var beat: float = engine.beat_grid(t).y
	var second: float = pair.R[1].T
	var gap: float = second - t
	if minf(absf(gap - beat * 0.5), absf(gap - beat)) > 0.022 or pair.T1 - t > 3.0 * beat:
		return pair
	var lead: float = engine.room_time(s) + engine.ar_pre() - engine.Rails.APPROACH_GRACE
	var base: Dictionary = engine.PlayerReverses.forecast(engine, pair.T1 + lead)
	var trips := 1
	var span := gap
	var best: float = base.score
	for step in [0.5, 1.0]:
		var lap: float = beat * step
		if absf(lap - gap) > 0.022 and absf(2.0 * lap - gap) > 0.022:
			continue
		if not engine.PlayerReverses.valid(engine, s, b, t, lap, 3):
			continue
		var next: Dictionary = engine.PlayerReverses.forecast(engine, t + 3.0 * lap + lead)
		if next.score > best + 0.4 and next.score >= 2.0:
			trips = 3
			span = lap
			best = next.score
	if trips == 1 and (pair.R[1].has("slide") or base.tight or not engine.PlayerReverses.valid(engine, s, b, t, span, 1)):
		return pair
	var alt = curve(engine, s, b, c, false, {"T0": t, "span": span, "trips": trips, "color": pair.c})
	if alt == null:
		return pair
	alt.trips = trips
	return alt
