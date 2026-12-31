extends "res://scripts/cheats/maps/map_behavior.gd"

const Flight = preload("res://scripts/cheats/mapper/chart_flight.gd")
const INFO := {"key": "sys-404", "title": "SYS_404", "artist": "UNKNOWN", "mapper": "???", "diff": "ERR404_CORRUPT",
	"md5": "52a13a4d6e5137aa845aa05b8207575b", "gain": 0.352, "final_boss": true,
	"beat": 0.333333333, "g": 0.97, "lag": 0.005, "from": 0.0, "end": 339.5, "drop": 232.647, "entry": 0.0, "kiai": 232.647, "kiai_end": 296.647,
	"kiais": [[78.301, 97.55], [120.967, 131.634], [132.634, 140.975], [166.599, 170.235], [173.872, 175.69], [232.653, 241.987], [243.314, 251.314], [253.981, 263.814], [264.647, 275.314], [280.647, 296.647]],
	"rx": 0.0, "out": 339.0, "bpm": 180.0, "ar": 9.5, "cs": 4.5, "od": 9.0, "count": 1597, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = S20Brain.new(INFO, 1.0, 2200.0, 0.35)
	final_boss = true

# The final boss baits, then sprints. All motion goes through acceleration.
class S20Brain extends MapBrain:
	func track(_engine, s: OverdriveFight, b: PongBall, dt: float, lo_pad: float, hi_pad: float, top_v: float) -> void:
		var goal := clampf(lerpf(146.0, 292.0 - b.y, follow), lo_pad, hi_pad)
		var want := clampf((goal - s.them) * 5.0, -top_v * 0.62, top_v * 0.62)
		s.speed = move_toward(s.speed, want, acceleration * dt)
		s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)

	func defend(s: OverdriveFight, b: PongBall, dt: float, top: float, bottom: float, top_v: float) -> void:
		var lo_pad := top + s.half(1)
		var hi_pad := bottom - s.half(1)
		var land := PaddleBrain.landing(b, top, bottom)
		var time_left := maxf(0.001, (382.0 - b.x) / maxf(1.0, b.vx))
		var true_land: float = clampf(land, lo_pad, hi_pad)
		var dist_chacal: float = absf(true_land - s.them)
		if time_left > 0.16 and dist_chacal < 110.0 and b.x < 285.0:
			# Baiting/nonchalant drift before the last-instant snatch
			var bait_y: float = clampf(146.0 + signf(146.0 - true_land) * 44.0, lo_pad + 8.0, hi_pad - 8.0)
			var want_b: float = clampf((bait_y - s.them) * 3.8, -top_v * 0.55, top_v * 0.55)
			s.speed += clampf(want_b - s.speed, -acceleration * 0.6 * dt, acceleration * 0.6 * dt)
			s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)
			return
		# Last-instant blatant cheater rescue!
		if dist_chacal > 42.0 and time_left <= 0.14 and not bool(b.meta.get("s20_chacal", false)):
			b.meta["s20_chacal"] = true
			s.blink_y = s.them
			s.blink_left = 0.24
			s.emit_sfx("zap", 45)
			s.shake = maxf(s.shake, 0.18)
		var rush_v: float = maxf(top_v * 2.8, dist_chacal / maxf(0.016, time_left * 0.5))
		var want_c: float = clampf((true_land - s.them) * 42.0, -rush_v, rush_v)
		s.speed += clampf(want_c - s.speed, -32000.0 * dt, 32000.0 * dt)
		s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)

const S20Health = preload("res://scripts/cheats/s20_health.gd")
const S20Board = preload("res://scripts/cheats/s20_board.gd")
# All Stage 20 animation/section choreography is decrypted strictly into RAM from s20_anim.dat via VaultCrypto.
static var _anim_loaded: bool = false
static var S20_SPINS: float = 6.0
const FINAL_SPIN_EXTRA := 1.25
static var S20_SPIN_FOR: float = 3.5
static var S20_OUTRO_HITS: int = 4
static var S20_OUTRO_SLOW: float = 0.62
static var S20_OUTRO_AT: Vector2 = Vector2(200.0, 140.0)
static var S20_RX: Array[Vector2i] = []
static var S20_BG_SWITCH: Array[float] = []
static var S20_BG_FADE: float = 0.65
static var S20_STOP: float = 0.46
static var S20_BRAKE: float = 0.33
static var S20_BUILD: float = 0.44
static var S20_LEAD: float = 0.58
static var S20_RX_WARNING: float = 2.4
static var S20_PONG_WARNING: float = 1.0
static var S20_CS: float = 4.5
const S20_MAX_NOTES := 9
const S20_STREAM_GAP := 0.13
const S20_STREAM_MIN := 5

static func ensure_anim_loaded() -> void:
	if _anim_loaded and not S20_RX.is_empty():
		return
	var spec: Dictionary = MapPack.s20_anim_spec()
	if spec.is_empty():
		return
	S20_SPINS = float(spec.get("spins", 6.0))
	S20_SPIN_FOR = float(spec.get("spin_for", 3.5))
	S20_OUTRO_HITS = int(spec.get("outro_hits", 4))
	S20_OUTRO_SLOW = float(spec.get("outro_slow", 0.62))
	var oa: Array = spec.get("outro_at", [200.0, 140.0])
	if oa.size() == 2:
		S20_OUTRO_AT = Vector2(float(oa[0]), float(oa[1]))
	S20_RX.clear()
	for pair in spec.get("rx_spans", []):
		S20_RX.append(Vector2i(int(pair[0]), int(pair[1])))
	S20_BG_SWITCH.clear()
	for ts in spec.get("bg_switch", []):
		S20_BG_SWITCH.append(float(ts))
	S20_BG_FADE = float(spec.get("bg_fade", 0.65))
	S20_STOP = float(spec.get("stop", 0.46))
	S20_BRAKE = float(spec.get("brake", 0.33))
	S20_BUILD = float(spec.get("build", 0.44))
	S20_LEAD = float(spec.get("lead", 0.58))
	S20_RX_WARNING = float(spec.get("rx_warning", 2.4))
	S20_PONG_WARNING = float(spec.get("pong_warning", 1.0))
	S20_CS = float(spec.get("cs", 4.5))
	_anim_loaded = true
# Maximum fraction of an ongoing stream that may have already elapsed while still catching its remainder
# at full approach time (`heads[i] >= lo`), instead of skipping the entire stream and returning null.
# Value 0.30 = catch only when <= 30% of the stream has passed. Valid range: [0.0 .. 0.5].
const S20_STREAM_MAX_PASSED_FRAC: float = 0.30
# Minimum remaining notes required in an already-started stream so the player has real margin/flow
# rather than catching a tiny 1-2 note stub. Valid range: int >= 2.
const S20_STREAM_MIN_REMAINING_NOTES: int = 4

static func chart_series(s20: Dictionary, lo: float, most: int, cutoff: float) -> Array[float]:
	# A stream is one indivisible group outside the ordinary note budget.
	var actual: Array[float] = []
	var heads: Array = s20.heads
	var nodes: Array = s20.nodes
	var i := heads.bsearch(lo)
	while i < heads.size() and heads[i] < cutoff:
		var max_gap: float = 0.85 if actual.is_empty() else 0.55
		if heads[i] - (lo if actual.is_empty() else actual[-1]) > max_gap:
			break
		var stop := i + 1
		while stop < heads.size() and heads[stop] - heads[stop - 1] < S20_STREAM_GAP:
			stop += 1
		var caught_partial_stream := false
		if actual.is_empty():
			# Allow 60 ms less approach for a fresh stream. If already started, still catch its remainder
			# starting at `i` (preserving full approach >= lo) when <= 30% elapsed and enough notes remain.
			var start := i
			while start > 0 and heads[start] - heads[start - 1] < S20_STREAM_GAP:
				start -= 1
			var stream_len: int = stop - start
			if stream_len >= S20_STREAM_MIN:
				if heads[start] >= lo - 0.06:
					i = start
				else:
					var passed_frac: float = float(i - start) / float(stream_len)
					var remaining: int = stop - i
					if passed_frac <= S20_STREAM_MAX_PASSED_FRAC and remaining >= S20_STREAM_MIN_REMAINING_NOTES:
						caught_partial_stream = true
					else:
						i = stop
						continue
		var end: float = heads[stop - 1]
		if stop <= nodes.size():
			end = maxf(end, nodes[stop - 1].z)
		if end >= cutoff:
			break
		var stream := caught_partial_stream or (stop - i >= S20_STREAM_MIN)
		if not stream and not actual.is_empty():
			if actual.size() + stop - i > mini(most, S20_MAX_NOTES) or roundi((end - actual[0]) * 1000.0) > 1500:
				break
			if actual.size() >= 3 and i < nodes.size() and nodes[i].new_combo:
				break
		actual.append_array(heads.slice(i, stop))
		if stream:
			break
		i = stop
	return actual

static func prepare(nodes: Array, spins: Array, rx: Dictionary, lag: float) -> Dictionary:
	ensure_anim_loaded()
	var sections := []
	for span in S20_RX:
		sections.append({"notes": [], "spins": [], "end": span.y / 1000.0 + lag})
	var sounds := []
	var k := 0
	for n in nodes:
		var ms: float = roundi((n.T - lag) * 1000.0)
		while k < S20_RX.size() and ms > S20_RX[k].y:
			k += 1
		if k < S20_RX.size() and ms >= S20_RX[k].x:
			sections[k].notes.append(n)
			sections[k].end = maxf(sections[k].end, maxf(float(n.T), float(n.z)) + 0.005)
		else:
			for edge in range(n.hs.size()):
				var t: float = n.T if edge == 0 else lerpf(n.T, n.z, float(edge) / n.times)
				sounds.append([t, n, edge])
	for sp in spins:
		for i in range(S20_RX.size()):
			var span: Vector2i = S20_RX[i]
			var ms: float = roundi((sp.t0 - lag) * 1000.0)
			if ms >= span.x and (ms <= span.y or i == 2 and ms == 275356):
				sections[i].spins.append(sp)
				sections[i].end = maxf(sections[i].end, sp.t1)
	sounds.sort_custom(func(a, b): return a[0] < b[0])
	return {"sb": S20Board.new(), "nodes": nodes, "heads": nodes.map(func(n): return n.T), "sections": sections, "next": 0, "time": 0.0, "sounds": sounds, "hs": 0,
		"manual": rx, "stop": 0.0, "drained": 0.0}

# One rigid transform per volley (optional X/Y mirror + rotation + shift): the chart keeps exact shape, distances and CS 4.5.
const S20_LEFT := 0.0
const S20_RIGHT := 400.0
const S20_TOP := 0.0
const S20_BOTTOM := 256.0
const S20_FLIPS: Array[Vector2] = [Vector2(1.0, 1.0), Vector2(-1.0, 1.0), Vector2(1.0, -1.0), Vector2(-1.0, -1.0)]

static func display_point(point: Vector2, pose: Dictionary) -> Vector2:
	var flip: Vector2 = pose.get("flip", Vector2.ONE)
	return ((point - pose.pivot) * flip).rotated(pose.angle) + pose.pivot + pose.shift

static func chart_point(point: Vector2, pose: Dictionary) -> Vector2:
	var p := display_point(point, pose)
	return Vector2(200.0 + (p.x - 200.0) / PongArenaRenderer.WIDE, p.y)

static func _s20_pose(engine, first: int, count: int, player: bool) -> Dictionary:
	var s20: Dictionary = engine.s20
	var radius: float = engine.BIG
	var points: Array[Vector2] = []
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in range(first, first + count):
		var n: Dictionary = s20.nodes[i]
		var source_points: Array = [Vector2(n.x, n.y)]
		source_points.append_array(n.get("P", []).map(func(p): return Vector2(p[0], p[1])))
		for point in source_points:
			points.append(point)
			lo = lo.min(point)
			hi = hi.max(point)
	var pivot := (lo + hi) * 0.5
	var last: Dictionary = s20.nodes[first + count - 1]
	var tip := Vector2(last.x, last.y)
	var before := tip
	var aimed := true
	if last.has("P"):
		tip = engine.rx_point(last, last.z)
		before = engine.rx_point(last, maxf(last.T, last.z - 0.03))
	elif count > 1:
		var previous: Dictionary = s20.nodes[first + count - 2]
		before = engine.rx_point(previous, previous.z) if previous.has("P") else Vector2(previous.x, previous.y)
	else:
		aimed = false
	var tangent := tip - before
	if tangent.length() < 0.001:
		tangent = Vector2.RIGHT
		aimed = false
	var way := 1.0 if player else -1.0
	# Launch pocket in screen coordinates so the exit shot never starts jammed against either paddle.
	# Boss shots launch further right (220..325) so the player always has readable cross-arena flight time.
	var pocket_lo: float = 95.0 if player else 220.0
	var pocket_hi: float = 255.0 if player else 325.0
	var best := {}
	var best_score := INF
	var fallback := {}
	var fallback_score := INF
	# Prefer faithful orientation or clean mirror + small rotations over upside-down 180-deg rotations.
	var flip_costs: Array[float] = [0.0, 14.0, 22.0, 32.0]
	for fi in range(S20_FLIPS.size()):
		var flip: Vector2 = S20_FLIPS[fi]
		var ftan: Vector2 = tangent * flip
		for deg_idx in range(72): # 5-deg steps (with exact 0 deg first) keeps 4 flips super fast while covering -180..+175
			var degrees: float = float(((deg_idx + 1) / 2) * (5 if deg_idx % 2 == 1 else -5))
			if deg_idx == 71:
				degrees = 180.0
			var angle := deg_to_rad(degrees)
			var alignment := 1.0
			if aimed:
				alignment = ftan.rotated(angle).x * way / ftan.length()
			if alignment <= 0.05:
				continue # strictly acute exit toward opponent — never obtuse!
			var rlo := Vector2(INF, INF)
			var rhi := Vector2(-INF, -INF)
			for point in points:
				var p := ((point - pivot) * flip).rotated(angle) + pivot
				rlo = rlo.min(p)
				rhi = rhi.max(p)
			var left: float = S20_LEFT + radius - rlo.x
			var right := S20_RIGHT - radius - rhi.x
			var top := S20_TOP + radius - rlo.y
			var bottom := S20_BOTTOM - radius - rhi.y
			var overflow := maxf(0.0, left - right) + maxf(0.0, top - bottom)
			if overflow > 0.001:
				continue
			var rtip := ((tip - pivot) * flip).rotated(angle) + pivot
			var wanted_x := clampf(0.0, pocket_lo - rtip.x, pocket_hi - rtip.x)
			var clear_top := 46.0 + radius - rlo.y
			var clear_bottom := 226.0 - radius - rhi.y
			var wanted_y := clampf(0.0, clear_top, clear_bottom) if clear_top <= clear_bottom else (clear_top + clear_bottom) * 0.5
			var shift := Vector2(clampf(wanted_x, left, right), clampf(wanted_y, top, bottom))
			var final_tip_x := rtip.x + shift.x
			var pocket_miss := maxf(0.0, pocket_lo - final_tip_x) + maxf(0.0, final_tip_x - pocket_hi)
			var covered := maxf(0.0, 46.0 - (rlo.y + shift.y - radius)) + maxf(0.0, rhi.y + shift.y + radius - 226.0)
			var natural := absf(degrees) * 1.1 + flip_costs[fi] + (1.0 - alignment) * 28.0 + pocket_miss * 0.45 + shift.length() * 0.05
			var score := covered * 100.0 + natural
			var pose := {"angle": angle, "flip": flip, "pivot": pivot, "shift": shift, "alignment": alignment, "overflow": overflow, "covered": covered}
			var alternative := (1.0 - alignment) * 1000000.0 + score
			if alternative < fallback_score:
				fallback_score = alternative
				fallback = pose
			if alignment >= (0.55 if player else 0.72) and score < best_score:
				best_score = score
				best = pose
	return best if not best.is_empty() else fallback

static func volley(engine, s, b: PongBall, c: float, player: bool) -> Variant:
	var s20: Dictionary = engine.s20
	var lead: float = engine.ar_pre() if player else 0.16
	var times := chart_series(s20, c + lead, S20_MAX_NOTES, engine.next_section() - S20_LEAD - 0.06)
	if times.is_empty():
		return null
	var first: int = s20.heads.bsearch(times[0])
	var last: Dictionary = s20.nodes[first + times.size() - 1]
	var end := maxf(last.T, last.z)
	if not engine.window_free(s, b, times[0], end):
		return null
	b.meta.s20_chart = true
	var pose := _s20_pose(engine, first, times.size(), player)
	if pose.is_empty():
		return null
	var notes := []
	for i in range(first, first + times.size()):
		var n: Dictionary = s20.nodes[i]
		var pos := chart_point(Vector2(n.x, n.y), pose)
		var r := {"T": n.T, "x": pos.x, "y": pos.y, "t": n.T - c, "hit": -1.0, "bad": false, "done": false, "c": n.c, "n": n.n, "hs": n.hs, "source": n}
		if n.has("P"):
			var path := []
			for pt in n.P:
				var p := chart_point(Vector2(pt[0], pt[1]), pose)
				path.append([p.x, p.y, pt[2]])
			r.slide = {"P": path, "L": n.L, "times": n.times, "for": n.z - n.T}
			r.whistle = n.get("whistle", [])
			# Chart times are rounded to milliseconds. Quarter-beat kicks need only a timed tap.
			if player and n.z - n.T > engine.beat_grid(n.T).y * 0.25 + 0.001:
				r.hold_until = maxf(n.T + (n.z - n.T) * 0.5, n.z - 0.036)
		notes.append(r)
	var q := {"chart": true, "pose": pose, "c0": c, "x": b.x, "y": b.y, "R": notes, "T0": times[0], "T1": end}
	var risk := Flight.pressure(s20.sounds,end,engine.beat_grid(end).y,engine.next_section()-S20_LEAD-0.06)
	if player:
		q.clean = true
		q.risk = risk
		var r: Dictionary = notes[-1]
		var tip: Vector2 = engine.leg_position(q, end)
		if r.has("slide") or notes.size() >= 2:
			var prev:Vector2 = engine.leg_position(q,maxf(times[0],end-0.03))
			q.slope = (tip.y-prev.y)/maxf(1.0,absf(tip.x-prev.x))
		else:
			var target_p:float = 212.0 if s.them < 146.0 else 80.0
			q.slope = (target_p-tip.y)/(376.0-tip.x)
		b.meta.legs = engine.rush(s) / engine.top_speed(s)
		return q
	# Boss S20 volley: HARD, intense, relentless final-boss pressure, yet 100% readable & catchable!
	# Tight flight band: 0.285..0.34s in Kiai, 0.325..0.385s outside Kiai (ZERO 0.12s teleports AND ZERO slow floaters!).
	# Sharp cross-court angles + crisp readable 1-bounce wall banks with 0.28s directional telegraph.
	var tip: Vector2 = engine.leg_position(q, end)
	var prev: Vector2 = engine.leg_position(q, maxf(times[0], end - 0.03))
	var dist_x: float = maxf(70.0, tip.x - 24.0)
	var in_kiai_boss: bool = engine.is_kiai_song(end - engine.LAG)
	var min_air: float = 0.285 if in_kiai_boss else 0.325
	var max_air: float = 0.34 if in_kiai_boss else 0.385
	var goal_air: float = 0.31 if in_kiai_boss else 0.355
	var pat_step := Vector2((tip.x - prev.x) * PongArenaRenderer.WIDE, tip.y - prev.y).length()
	var pat_v: float = (pat_step / 0.03) if (end - times[0] >= 0.03 and pat_step > 1.0) else 600.0
	var lo_vx: float = dist_x / max_air
	var hi_vx: float = minf(830.0 if in_kiai_boss else 730.0, dist_x / min_air)
	var base_vx: float = dist_x / goal_air
	var vx_mag: float = clampf(lerpf(base_vx, pat_v * 0.74, 0.36), minf(lo_vx, hi_vx), hi_vx)
	var air: float = dist_x / maxf(1.0, vx_mag)
	var vx := -vx_mag
	var vy: float
	var direct_lo: float = (s.top_y + 10.0 - tip.y) / air
	var direct_hi: float = (s.low_y - 10.0 - tip.y) / air
	if notes.size() == 1 and not notes[0].has("slide"):
		var away: float = 108.0 if s.me < 146.0 else -108.0
		var target_y: float = clampf(s.me + away, s.top_y + 14.0, s.low_y - 14.0)
		vy = clampf((target_y - tip.y) / air, direct_lo, direct_hi)
	else:
		var raw_vy: float = vx_mag * (tip.y - prev.y) / maxf(14.0, absf(tip.x - prev.x))
		# Never send lazy flat straight-at-paddle floaters: push flat shots crisply away from s.me!
		if absf(raw_vy) < 150.0:
			var evade_y: float = clampf(s.me + (102.0 if s.me < 146.0 else -102.0), s.top_y + 16.0, s.low_y - 16.0)
			raw_vy = lerpf(raw_vy, (evade_y - tip.y) / air, 0.82)
		var max_vy: float = minf(vx_mag * (0.98 if in_kiai_boss else 0.86), 550.0 if in_kiai_boss else 460.0)
		# Why: avoid wall-bounce detours and mercy slowdowns so rhythm, sound, and shot reads stay razor-sharp.
		vy = clampf(raw_vy, maxf(direct_lo, -max_vy), minf(direct_hi, max_vy))
	var v := Flight.shot(tip,Vector2(vx,vy),risk,s.top_y,s.low_y,max_air)
	q.merge({"chain": true, "P": [[tip.x, tip.y, 0.0]], "L": 0.0, "rev": false, "mine": 0,
		"head": {"done": true}, "vx": v.x, "vy": v.y, "age": 0.0, "on": false})
	return q

static func release(b:PongBall, q:Dictionary, s:OverdriveFight) -> void:
	var v := Flight.shot(Vector2(b.x,b.y),Vector2(b.vx,b.vx*q.slope),q.risk,s.top_y,s.low_y)
	b.vx = v.x
	b.vy = v.y
	b.meta.mapper_way = 1

static func s20_enter(engine, s: OverdriveFight) -> void:
	engine.CS = S20_CS
	engine.BIG = (54.4 - 4.48 * engine.CS) * engine.OSU
	engine.radius = engine.BIG
	var part: Dictionary = engine.s20.sections[engine.s20.next]
	engine.rx = engine.s20.manual
	engine.rx.N = part.notes
	if not engine.rx.N.is_empty():
		engine.rx.N[0]["river_born"] = true
	engine.rx.spins = part.spins
	engine.rx.i = 0
	engine.rx.done = 0
	engine.rx.done_ref = part.notes
	engine.rx.sum = 0
	engine.rx.c = engine.s20.time
	engine.rx.t = 0.0
	engine.rx.combo = engine.osu.combo
	engine.rx.max = maxi(engine.rx.max, engine.rx.combo)
	engine.rx.times = []
	engine.rx.key_held = [false, false, false]
	engine.rx.key_edges = []
	engine.rx.key_flash = [0.0, 0.0]
	engine.rx.prev_aim = engine.aim_at(s)
	engine.rx.had = true # Boss intro and spinner already land pixel-exact on 2-Key BG/HUD (zero 0.25s dark fade-in)
	engine.rx.pops.clear()
	engine.rx.trail.clear()
	engine.health.combo_bonus = 7.0
	engine.osu.pops.clear()
	engine.mods.erase("back")
	engine.s20.stop = 0.0
	s.cur_path.clear()
	s.balls.clear()
	s.gift.clear()
	s.hold = 0.0
	s.freeze = 0.0
	s.end_stun()
	s.emit_sfx("whoosh")

static func finale(engine) -> bool:
	return not engine.s20.is_empty() and (engine.s20.has("finish") or (not S20_RX.is_empty() and engine.s20.next >= S20_RX.size()))

static func s20_back(engine, s: OverdriveFight) -> void:
	engine.osu.combo = engine.rx.combo
	engine.osu.has_last = false
	engine.s20.next += 1
	engine.rx = {}
	engine.CS = engine.s20_pong_cs
	engine.BIG = (54.4 - 4.48 * engine.CS) * engine.OSU
	engine.radius = engine.BIG
	s.cur_path.clear()
	engine.pointer_seen = -1.0
	s.rally = 0
	s.chain = 0
	s.pot.clear()
	engine.s20.stop = S20_STOP
	s.emit_sfx("whoosh")

static func s20_serve(engine, s: OverdriveFight) -> void:
	s.first = 1
	s.serve(1)
	s.hold = 0.0
	var ball: PongBall = s.balls[0]
	# Aim along the next mapped head, within the AI's reach. Tight true-beat flight, no sluggish floaters or wall banks.
	var target := s.them
	var flight := clampf(engine.beat_grid(engine.s20.time).y, 0.26, 0.36)
	for i in range(engine.s20.hs, engine.s20.sounds.size()):
		var event: Array = engine.s20.sounds[i]
		var ahead: float = event[0] - engine.s20.time
		if ahead > 0.42:
			break
		if event[2] == 0 and ahead >= 0.24:
			flight = ahead
			target = clampf(event[1].y, s.them - 42.0, s.them + 42.0)
			break
	target = clampf(target, s.top_y + s.half(1), s.low_y - s.half(1))
	ball.vx = (382.0 - ball.x) / flight
	ball.vy = (target - ball.y) / flight
	ball.meta.mapper_way = 1
	ball.meta.mapper_sync = true
	ball.has_miss = true
	ball.miss = 0.0

# Locked 1.0x playback/chart rate: never warp audio or slow circles down out of excessive respect/mercy;
# keep true musical timing at all times even when transitions or dense streams punish.
static func s20_rate(_engine) -> float:
	return 1.0

static func s20_whistle(engine, s: OverdriveFight, c: float) -> void:
	var active: Array = []
	if s.song_clock_live and c < engine.OUT and engine.s20.stop <= 0.0:
		if not engine.rx.is_empty():
			var rx_notes: Array = engine.rx.get("N", [])
			for i_w in range(int(engine.rx.get("i", 0)), rx_notes.size()):
				var n: Dictionary = rx_notes[i_w]
				if float(n.T) > c:
					break
				if n.has("P") and bool(n.get("follow", false)) and c < float(n.z):
					active = n.get("whistle", [])
					break
		else:
			for b in s.balls:
				var player: bool = b.meta.has("mapper_rail")
				var q: Dictionary = b.meta.get("mapper_rail" if player else "mapper_path", {})
				for r in q.get("R", []):
					if not r.has("slide") or c < float(r.T) or c >= float(r.T) + float(r.slide["for"]):
						continue
					if not player or float(r.get("hit", -1.0)) >= 0.0 and not bool(r.get("short_hold", false)):
						active = r.get("whistle", [])
						break
				if not active.is_empty():
					break
	s.emit_sfx("mapwhistle:" + (str(active[1]) if active.size() > 1 else ""), int(active[0]) if active.size() > 1 else 0)

static func s20_tick(engine, s: OverdriveFight, dt: float) -> bool:
	if float(engine.s20.get("shift_fx", 0.0)) > 0.0:
		engine.s20["shift_fx"] = maxf(0.0, float(engine.s20["shift_fx"]) - dt)
	if engine.mods.has("tape"):
		return engine.Transitions.tape_step(engine, s, dt)
	if s.song_clock_live:
		var heard_now: float = s.song_heard_time
		if heard_now > engine.s20.time:
			engine.s20.time = heard_now
		elif engine.s20.next >= S20_RX.size() and engine.s20.time >= engine.OUT - 1.0:
			engine.s20.time += dt # Song finished naturally (no loop): keep outro timer advancing cleanly
	else:
		engine.s20.time += dt * s20_rate(engine)
	var c: float = engine.s20.time
	s20_whistle(engine, s, c)
	if engine.rx.is_empty():
		if c >= S20Health.S20_SOFT_PONG_START and c <= S20Health.S20_SOFT_PONG_END:
			engine.s20["death_soft"] = true
		elif bool(engine.s20.get("death_soft", false)) and c > S20Health.S20_SOFT_PONG_END:
			if float(engine.s20.manual.get("lazer_hp", 100.0)) >= 99.95:
				engine.s20["death_soft"] = false
	var in_finale_outro: bool = c >= engine.OUT or engine.s20.has("finish") or (engine.s20.next >= S20_RX.size() and engine.rx.is_empty() and engine.s20.stop <= 0.0 and not engine.mods.has("back") and not s.balls.is_empty())
	if in_finale_outro:
		s20_outro(engine, s, dt)
		return true
	# One drain cursor for Pong and RX: each active song second drains once (non-lethal emotional elevator).
	# Never drain during serve pauses (s.hold > 0), post-transition stops (s20.stop > 0), or Pong dead time (boss turn / ball flight).
	var elapsed: float = engine.health.active_seconds(engine.s20.drained, c)
	engine.s20.drained = maxf(engine.s20.drained, c)
	if elapsed > 0.0 and s.hold <= 0.0 and engine.s20.stop <= 0.0 and engine.player_has_playable_notes(s):
		engine.lazer_hp_add(s, -s20_drain_rate(engine, c) * elapsed, false)
	# Advance the shared chart cursor for aiming; only real player or bot hits emit hitsounds.
	while engine.s20.hs < engine.s20.sounds.size():
		var event: Array = engine.s20.sounds[engine.s20.hs]
		if event[0] > c + clampf(s.song_lag, 0.0, 0.08):
			break
		engine.s20.hs += 1
	if engine.rx.is_empty() and c >= engine.next_section() - S20_LEAD:
		var cap_ball := Vector2(PongArenaRenderer.wide_x(s.balls[0].x), s.balls[0].y) if not s.balls.is_empty() else Vector2(200.0, 146.0)
		var cap_trail: Array[Vector2] = [cap_ball]
		if not s.balls.is_empty():
			for pt_tr in s.balls[0].trail:
				if cap_trail.size() >= 14:
					break
				cap_trail.append(Vector2(PongArenaRenderer.wide_x(pt_tr.x), pt_tr.y))
		s20_enter(engine, s)
		engine.Transitions.tape_start(engine, s, cap_ball, cap_trail)
		return true
	if engine.is_manual_song():
		engine.play_rx(s, dt)
		if not engine.rx.is_empty() and c >= engine.s20.sections[engine.s20.next].end:
			s20_back(engine, s)
			engine.Transitions.tape_start(engine, s, engine.aim_at(s))
		return true
	if engine.s20.stop > 0.0:
		engine.s20.stop = maxf(0.0, engine.s20.stop - dt)
		if engine.s20.stop == 0.0:
			engine.mods.back = 0.0
		return true
	return s.hold > 0.0

static func s20_outro(engine, s: OverdriveFight, dt: float) -> void:
	# Take full deterministic control so PongCore's normal AI think(), pace() re-acceleration, and smashes NEVER fight the outro!
	s.freeze = maxf(s.freeze, dt * 2.0)
	s.gift.clear()
	s.hold = 0.0
	for side_i in range(2):
		s.hit[side_i] = maxf(0.0, s.hit[side_i] - dt)
		s.big[side_i] = maxf(0.0, s.big[side_i] - dt)
	if not engine.s20.has("finish"):
		if s.balls.is_empty():
			s.balls.append(PongBall.new(200.0, 146.0, 360.0, -24.0))
		var ball0: PongBall = s.balls[0]
		s.balls = [ball0]
		for key in ["mapper_path", "mapper_rail", "mapper_way", "mapper_sync", "s20_chart", "mapper_easy", "legs"]:
			ball0.meta.erase(key)
		ball0.fire = 0
		ball0.fresh = false
		ball0.x = clampf(ball0.x, 32.0, 368.0)
		ball0.y = clampf(ball0.y, 70.0, 222.0)
		ball0.vx = 360.0 if ball0.vx >= 0.0 else -360.0
		ball0.vy = clampf(ball0.vy, -36.0, 36.0)
		if absf(ball0.vy) < 12.0:
			ball0.vy = -24.0
		engine.s20["finish"] = {"phase": "rally", "hits": 0, "speed": absf(ball0.vx), "t": 0.0}
	var end: Dictionary = engine.s20["finish"]
	if s.balls.is_empty():
		return
	var ball: PongBall = s.balls[0]
	match str(end["phase"]):
		"rally":
			ball.fire = 0
			ball.tick += dt
			if ball.tick > 0.008:
				ball.tick = 0.0
				ball.trail.push_front(Vector2(ball.x, ball.y))
				if ball.trail.size() > 14:
					ball.trail.resize(14)
			ball.x += ball.vx * dt
			ball.y += ball.vy * dt
			if ball.y < s.TOP + 4.0:
				ball.y = s.TOP + 4.0
				ball.vy = absf(ball.vy)
			elif ball.y > s.BOTTOM - 4.0:
				ball.y = s.BOTTOM - 4.0
				ball.vy = -absf(ball.vy)
			# Both paddles glide serenely to meet the slowing ball — zero AI jitter!
			var ease_p: float = 1.0 - exp(-dt * 11.0)
			var target_y_me: float = clampf(ball.y, s.TOP + s.half(0), s.BOTTOM - s.half(0))
			var target_y_them: float = clampf(ball.y, s.top_y + s.half(1), s.low_y - s.half(1))
			s.me = lerpf(s.me, target_y_me, ease_p)
			s.them = lerpf(s.them, target_y_them, ease_p)
			var hit_side: int = -1
			if ball.vx > 0.0 and ball.x >= 376.0:
				hit_side = 1
				ball.x = 376.0
			elif ball.vx < 0.0 and ball.x <= 24.0:
				hit_side = 0
				ball.x = 24.0
			if hit_side >= 0:
				var last := int(end.hits) + 1 >= S20_OUTRO_HITS
				ball.vx = -ball.vx * (0.96 if last else S20_OUTRO_SLOW)
				ball.vy *= 0.55
				s.hit[hit_side] = 0.15
				end["speed"] = absf(ball.vx)
				end["hits"] = int(end["hits"]) + 1
				s.events.append({
					"kind": "paddle", "s20_outro": true,
					"data": {"side": hit_side, "smash": false, "x": ball.x, "y": ball.y, "chain": 0, "rally": int(end["hits"]), "boss": true},
				})
				if last:
					end["phase"] = "center"
					end["from"] = Vector2(ball.x, ball.y)
					# Integrate the actual rebound speed to zero over the remaining distance.
					end["duration"] = 2.0 * S20_OUTRO_AT.distance_to(end["from"]) / absf(ball.vx)
					end["t"] = 0.0
		"center":
			end["t"] = float(end["t"]) + dt
			var duration: float = end.duration
			var u := minf(1.0, end.t / duration)
			var travel: Vector2 = S20_OUTRO_AT - end["from"]
			var at := S20_OUTRO_AT - travel * (1.0 - u) * (1.0 - u)
			var velocity := travel * (2.0 * (1.0 - u) / duration)
			ball.x = at.x
			ball.y = at.y
			ball.vx = velocity.x
			ball.vy = velocity.y
			ball.tick += dt
			if ball.tick > 0.008:
				ball.tick = 0.0
				ball.trail.push_front(at)
				if ball.trail.size() > 14:
					ball.trail.pop_back()
			var ease_c: float = 1.0 - exp(-dt * 4.5)
			s.me = lerpf(s.me, 146.0, ease_c)
			s.them = lerpf(s.them, 146.0, ease_c)
			if u >= 1.0:
				end["phase"] = "hold"
				end["t"] = 0.0
				ball.trail.clear()
		"hold":
			ball.x = S20_OUTRO_AT.x
			ball.y = S20_OUTRO_AT.y
			ball.vx = 0.0
			ball.vy = 0.0
			end["t"] = float(end["t"]) + dt
			if float(end["t"]) >= 0.60:
				s.freeze = 0.0
				engine.final_win(s)

# Gentle mercy HP on the brutal 141-162s non-Kiai stream/jump storm in Pong #2; stays active until full HP (100%) after 162s.
static func s20_death_soft_zone(engine, c: float) -> bool:
	return not engine.s20.is_empty() and engine.rx.is_empty() and (bool(engine.s20.get("death_soft", false)) or (c >= S20Health.S20_SOFT_PONG_START and c <= S20Health.S20_SOFT_PONG_END))

# Hard Pong Kiai / heavy-jump passages in Stage 20 (gameplay untouched, softer emotional-elevator HP penalties).
static func s20_hard_pong_zone(engine, c: float) -> bool:
	return not engine.s20.is_empty() and engine.rx.is_empty() and (engine.is_kiai_song(c - engine.LAG) or (c >= 203.0 and c <= 230.0))

static func sync_s20_hp_tier(engine) -> void:
	if engine.s20.is_empty():
		return
	var eff_hp: float = S20Health.s20_hp_effective()
	if engine.health != null:
		engine.health.difficulty = eff_hp
	if engine.s20.has("manual"):
		engine.s20["manual"]["hp_eff"] = eff_hp
	if not engine.rx.is_empty():
		engine.rx["hp_eff"] = eff_hp

static func s20_drain_rate(engine, c: float) -> float:
	if engine.s20.is_empty():
		return engine.health.rate if engine.health != null else 0.0
	var dp: Dictionary = S20Health.s20_preset()
	if not engine.rx.is_empty():
		return float(dp["rx_drain"])
	if s20_death_soft_zone(engine, c):
		return S20Health.S20_SOFT_PONG_DRAIN
	return float(dp["hard_drain"]) if s20_hard_pong_zone(engine, c) else float(dp["pong_drain"])

# The sound of one click of the map. Intentional (owner): it leaves early by the delay of the sound card, so it is heard on the beat.
static func s20_sound(engine, s: OverdriveFight, n: Dictionary, edge: int) -> void:
	var source: Dictionary = n.get("source", n)
	if edge == 0:
		if bool(source.get("sounded", false)):
			return
		source["sounded"] = true
	engine.rx_sound(s, n, edge)

static func alt_background(t: float) -> bool:
	ensure_anim_loaded()
	if S20_BG_SWITCH.size() < 3:
		return false
	return (t >= S20_BG_SWITCH[0] and t < S20_BG_SWITCH[1]) or t >= S20_BG_SWITCH[2]

static func pong_hp(engine, s: OverdriveFight, grade: int, extra_delta: int) -> bool:
	var dp: Dictionary = S20Health.s20_preset()
	var ct: float = float(engine.s20.get("time", 0.0))
	var soft_z: bool = s20_death_soft_zone(engine, ct)
	var hard_z: bool = s20_hard_pong_zone(engine, ct)
	if grade == 0:
		var dm: float = S20Health.S20_SOFT_PONG_MISS if soft_z else float(dp["hard_miss"] if hard_z else dp["pong_miss"])
		return engine.lazer_hp_add(s, dm, true)
	elif grade == 100 or grade == 50:
		var d100: float = S20Health.S20_SOFT_PONG_100 if soft_z else (float(dp["hard_100"]) if hard_z else float(dp["pong_100_streak"] if extra_delta <= -20 else dp["pong_100"]))
		return engine.lazer_hp_add(s, d100, false)
	var d300: float = S20Health.S20_SOFT_PONG_300 if soft_z else float(dp["hard_300"] if hard_z else dp["pong_300"])
	return engine.lazer_hp_add(s, d300, false)

static func pong_goal_hp(engine, s: OverdriveFight) -> bool:
	var dp: Dictionary = S20Health.s20_preset()
	var ct: float = float(engine.s20.get("time", 0.0))
	var dg: float = S20Health.S20_SOFT_PONG_GOAL if s20_death_soft_zone(engine, ct) else float(dp["hard_goal"] if s20_hard_pong_zone(engine, ct) else dp["pong_goal"])
	return engine.lazer_hp_add(s, dg, true)

static func opening_row(rows: Array) -> Array:
	ensure_anim_loaded()
	var t0_ms: int = S20_RX[0].x if not S20_RX.is_empty() else 0
	for item in rows:
		if int(item[0]) >= t0_ms - 5:
			return item
	return rows[0] if not rows.is_empty() else []

static func opening_note(engine) -> Dictionary:
	if not engine.rx.get("N", []).is_empty():
		return engine.rx.N[0]
	var rows: Array = engine.chart_rows()
	var chosen := opening_row(rows)
	if chosen.is_empty():
		return {}
	if engine.osu.has("opening_note"):
		return engine.osu.opening_note
	var col_idx := 0
	for item in rows:
		if int(item[3]) % 9 == 0:
			col_idx += 1
		if is_same(item, chosen):
			break
	var ft: float = float(chosen[0]) / 1000.0 + engine.LAG
	var q := {"T": ft, "x": engine.OSU_X + float(chosen[1]) * engine.OSU, "y": engine.OSU_Y + float(chosen[2]) * engine.OSU,
		"n": (int(chosen[3]) % 9) + 1, "c": engine.SKIN_COLS[col_idx % 4], "z": 0.0, "times": 1, "tick_i": 0}
	if chosen.size() >= 7:
		q.z = float(chosen[4]) / 1000.0 + engine.LAG
		q.times = int(chosen[5])
		engine.Chart.build_slider(engine, q, chosen, ft)
	if not engine.osu.is_empty():
		engine.osu.opening_note = q
	return q
