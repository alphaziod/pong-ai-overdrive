extends RefCounted

# Same minimum readable approach as curated pack rails (AR 9.5 minus 100 ms).
const APPROACH_GRACE := 0.100

static func run(engine, s: OverdriveFight, lo: float, most: int, least: int, speed: float = 0.0) -> Dictionary:
	var predict_mode: bool = s != null and s.is_osu_predict()
	var L: Array[float] = (engine.Rhythm.player_series(engine, lo, most) if predict_mode else engine.Rhythm.raw_boss_series(engine, lo, most)) if speed > 0.0 else engine._series(lo, most)
	if L.size() < least:
		return {}
	# Always use the map's ACTUAL local shapes (_true_shape) on pack maps (both hors-drop AND Kiai) so iconic mapped jumps play as written!
	var use_true: bool = not engine.s20.is_empty() or engine.behavior.pack_rules
	var Q: Array = true_shape(engine, L) if use_true else shape(engine, s, L)
	if speed > 0.0: # the player: circles on Make a Move; on pack maps, native 1/4 jump sliders + 1/4 bursts as jump sliders
		var allow_js: bool = engine.behavior.pack_rules
		var min_js: float = 0.14 * engine.B
		for i in range(Q.size()):
			var q: Array = Q[i]
			if q.size() > 2 and (not allow_js or float(q[2]["for"]) < min_js or float(q[2]["for"]) > (0.55 if not predict_mode else 0.31) * engine.B or int(q[2]["times"]) != 1):
				q.resize(2)
			# Intentional (owner, 2026-12-27): on pack maps, 1/4 bursts on the player's turn become crisp 1/4 jump sliders.
			if engine.s20.is_empty() and engine.behavior.pack_rules and q.size() == 2 and not engine.notes_between(L[i] + engine.B * 0.2, L[i] + engine.B * 0.3).is_empty():
				var p0 := Vector2(float(q[0]), float(q[1]))
				var aim := Vector2.RIGHT
				if i + 1 < Q.size():
					var d1 := Vector2(float(Q[i + 1][0]) - p0.x, float(Q[i + 1][1]) - p0.y)
					if d1.length() > 1.0: aim = d1.normalized()
				elif i > 0:
					var d0 := Vector2(p0.x - float(Q[i - 1][0]), p0.y - float(Q[i - 1][1]))
					if d0.length() > 1.0: aim = d0.normalized()
				var tip := p0 + aim * 18.0
				q.append({"P": [[p0.x, p0.y, 0.0], [tip.x, tip.y, 18.0]], "L": 18.0, "for": engine.B * 0.25, "times": 1, "raw": 28.0})
		# Why: Mode Boss (raw) keeps authentic chart geometry whenever possible instead of flattening into Predict spacing;
		# Predict modes (Normal & Boss) use the fluid 1/2-beat spaced geometry.
		if (predict_mode or not engine.behavior.allow_true_rail) and (not engine.behavior.allow_true_rail or not fit_true_rail(engine, Q, L, engine.is_kiai_song(engine.turn_time(L[0]) - engine.LAG))):
			even(engine, Q, L, speed)
		elif not predict_mode and not fit_true_rail(engine, Q, L, engine.is_kiai_song(engine.turn_time(L[0]) - engine.LAG)):
			even(engine, Q, L, speed)
	apart(engine, s, L, Q)
	return {"L": L, "Q": Q, "slow_1_1": engine._last_series_slow}

# Preserves a pack map's authentic rigid osu! geometry while rejecting consecutive stacks (min_hop < 32 px)
# or extreme crawl-then-teleport ratios (> 3.6x) so stacked/clumped passages fall back to _even().
static func fit_true_rail(engine, Q: Array, L: Array[float], in_kiai: bool) -> bool:
	if Q.size() < 2:
		return false
	var wide: float = PongArenaRenderer.WIDE
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var max_hop: float = 0.0
	var min_hop: float = INF
	var prev_p := Vector2(float(Q[0][0]) * wide, float(Q[0][1]))
	for i in range(Q.size()):
		var q: Array = Q[i]
		var p := Vector2(float(q[0]) * wide, float(q[1]))
		if i > 0:
			var d: float = p.distance_to(prev_p)
			max_hop = maxf(max_hop, d)
			min_hop = minf(min_hop, d)
		prev_p = p
		lo = lo.min(p)
		hi = hi.max(p)
		if q.size() > 2:
			for pt in q[2]["P"]:
				var sp := Vector2(float(pt[0]) * wide, float(pt[1]))
				lo = lo.min(sp)
				hi = hi.max(sp)
	var sz: Vector2 = hi - lo
	if max_hop < 34.0 or sz.length() < 48.0:
		return false # pure stack or tiny cluster: let _even() give it readable spacing
	# Fill the arena naturally in Kiai, keep verses/intros compact hors-drop — strictly uniform rigid scale.
	var fill: float = 1.0 if in_kiai else 0.85
	var room := Vector2(218.0 * wide * fill, 138.0 * fill)
	var k_max: float = 1.38 if in_kiai else 1.15
	var k: float = minf(k_max, minf(room.x / maxf(1.0, sz.x), room.y / maxf(1.0, sz.y)))
	if min_hop * k < 32.0 or (max_hop / maxf(1.0, min_hop)) > 3.6:
		return false
	var mid: Vector2 = (lo + hi) * 0.5
	for i in range(Q.size()):
		var q: Array = Q[i]
		var np := Vector2(214.0 + (float(q[0]) * wide - mid.x) * k / wide, 136.0 + (float(q[1]) - mid.y) * k)
		q[0] = np.x
		q[1] = np.y
		if q.size() > 2:
			# Scale each 1/4 jump slider rigidly around its head to keep exact osu! proportion relative to R_NORMAL.
			var sl: Dictionary = q[2]
			var raw_len: float = float(sl.get("raw", 0.0))
			var pts: Array = sl["P"]
			var cur_len: float = 0.0
			var rel: Array[Vector2] = []
			var h0 := Vector2(float(pts[0][0]) * wide, float(pts[0][1]))
			for pt in pts:
				rel.append(Vector2(float(pt[0]) * wide, float(pt[1])) - h0)
			for j in range(1, rel.size()):
				cur_len += rel[j].distance_to(rel[j - 1])
			var want_len: float = raw_len * engine.R_NORMAL * engine.OSU / engine.BIG if raw_len > 1e-3 else cur_len * k
			var sk: float = want_len / maxf(1e-4, cur_len)
			var acc: float = 0.0
			for j in range(pts.size()):
				var wp: Vector2 = rel[j] * sk
				pts[j][0] = np.x + wp.x / wide
				pts[j][1] = np.y + wp.y
				if j > 0:
					acc += wp.distance_to(rel[j - 1] * sk)
				pts[j][2] = acc
			sl["L"] = acc
	return true

# The notes that would lie on another one while both are seen are moved aside, as little as possible.
static func apart(engine, s: OverdriveFight, L: Array[float], Q: Array) -> void:
	var see: float = engine.pre_time(s)
	var wide: float = PongArenaRenderer.WIDE
	var objs: Array = Q.map(func(o: Array) -> Array: return o[2]["P"].map(func(q: Array) -> Vector2: return Vector2(float(q[0]) * wide, float(q[1]))) if o.size() > 2 else [Vector2(float(o[0]) * wide, float(o[1]))])
	var ends: Array = range(L.size()).map(func(k: int) -> float: return L[k] + (float(Q[k][2]["for"]) if Q[k].size() > 2 else 0.0))
	var moves: Array[Vector2] = engine._spread(objs, L, ends, see, engine.R_NORMAL, engine.R_NORMAL * 1.5, Rect2(104.0 * wide, 66.0, 222.0 * wide, 142.0))
	engine.spread_last = moves.any(func(v: Vector2) -> bool: return v.length() > 0.01)
	for k in range(Q.size()):
		Q[k][0] = float(Q[k][0]) + moves[k].x / wide
		Q[k][1] = float(Q[k][1]) + moves[k].y
		if Q[k].size() > 2:
			for pt in Q[k][2]["P"]:
				pt[0] = float(pt[0]) + moves[k].x / wide
				pt[1] = float(pt[1]) + moves[k].y

# Intentional (owner, 2026-12-26): his map is respected. What the player taps is the notes of this very moment at their very place, never a jump
# taken from somewhere else. A slider that is over before the next note is drawn as a slider, a longer one keeps its head only.
static func true_shape(engine, L: Array[float]) -> Array:
	var flat: Array = []
	var slides: Dictionary = {}
	for i in range(L.size()):
		var ms: float = (engine.turn_time(L[i]) - engine.LAG) * 1000.0
		var near: Array = []
		if not engine.s20.is_empty():
			# _series uses the same sorted heads as MOVE_RX, including on long streams.
			near = engine._data["MOVE_RX"][engine.s20.heads.bsearch(L[i])]
		else:
			for row in engine._data["MOVE_RX"]:
				if near.is_empty() or absf(float(row[0]) - ms) < absf(float(near[0]) - ms):
					near = row
		var on_note: bool = absf(float(near[0]) - ms) <= 40.0
		if not on_note and near.size() >= 7 and ms > float(near[0]):
			flat.append(near[6][-2])
			flat.append(near[6][-1])
		elif not on_note and engine.s20.is_empty():
			# Bridged 1/2-beat note between two real objects: place smoothly at the midpoint (with small perpendicular arc if stacked)
			var rows_all: Array = engine._data["MOVE_RX"]
			var prev_r: Array = near
			var next_r: Array = near
			for row in rows_all:
				if float(row[0]) <= ms:
					prev_r = row
				else:
					next_r = row
					break
			var p0 := Vector2(float(prev_r[6][-2]), float(prev_r[6][-1])) if prev_r.size() >= 7 else Vector2(float(prev_r[1]), float(prev_r[2]))
			var p1 := Vector2(float(next_r[1]), float(next_r[2]))
			var pm: Vector2 = (p0 + p1) * 0.5
			if p0.distance_to(p1) < 28.0:
				var off_ang: float = float(i) * 1.15
				pm += Vector2(cos(off_ang), sin(off_ang)) * 34.0
			flat.append(clampf(pm.x, 32.0, 480.0))
			flat.append(clampf(pm.y, 32.0, 352.0))
		else:
			flat.append(near[1])
			flat.append(near[2])
		if on_note and near.size() >= 7 and float(near[4]) - float(near[0]) < engine.B * 500.0:
			slides[i] = [float(near[4]) - float(near[0]), int(near[5]), near[6]]
	return engine._place(flat, 0, L.size(), slides)

# Intentional (owner): the jumps are the ones of the map (Endless Fear by Sotarks), never a pattern of ours: only moved and
# brought to the size of the field, all in one piece. At their moment of the song they are the very same ones.
static func shape(engine, s: OverdriveFight, times: Array[float]) -> Array:
	engine._ensure_data()
	var n: int = times.size()
	var here: float = (engine.turn_time(times[0]) - engine.LAG) * 1000.0
	var half: bool = n > 1 and times[1] - times[0] < engine.B * 0.75
	var all: Array = []
	for run in engine._data.get("JUMPS", []):
		var count: int = run[1].size() / 2
		for k in range(0, count - n + 1, 2):
			var own: bool = half and absf(float(run[0]) + float(k) * engine.B * 500.0 - here) < 15.0
			var out: Array = engine._place(run[1], k, n, run[2] if run.size() > 2 else {})
			if own:
				return out
			if not out.is_empty():
				all.append(out)
	if all.is_empty(): # a map with few jumps: notes that follow each other in it, still never ours
		var at: Array = engine._data.get("MOVE_AT", [])
		for k in range(0, at.size() / 2 - n + 1, 5):
			all.append(engine._place(at, k, n))
	var pick: int = s.rng.next_int(all.size())
	if pick == int(engine.osu.get("jump", -1)): # not twice the same in a row
		pick = (pick + 1) % all.size()
	engine.osu["jump"] = pick
	return all[pick]

static func more(engine, s: OverdriveFight) -> int:
	return int(engine.grow(s) >= 1.0)

static func even(engine, Q: Array, L: Array[float], leaves: float) -> void:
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
			var want_body: float = raw_len * engine.R_NORMAL * engine.OSU / engine.BIG if raw_len > 1e-3 else fars[i]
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
		# Intentional (owner, 2026-12-29): break raw .osu stacks and straight-line clumps on pack maps
		# (angry-birds, cthugha, amen, etc.) into crisp, readable Make-a-Move-style angled jumps — ZERO stacks!
		var is_pack: bool = engine.behavior.pack_rules
		var was_stack: bool = is_pack and hop_len < 34.0
		if is_pack and (was_stack or (prev_way != Vector2.ZERO and prev_way.dot(way * side) > 0.90)):
			var base_dir: Vector2 = (prev_way if prev_way != Vector2.ZERO else way) * side
			var ang: float = 1.55 if was_stack else 1.95
			way = base_dir.rotated(bend_sign * ang)
			bend_sign = -bend_sign
		var dt_leg: float = L[i] - L[i - 1]
		var span: float = minf(v * dt_leg, leaves * engine.B * 0.62) if dt_leg >= engine.B * 0.85 else v * dt_leg
		var min_hop_pack: float = 52.0 if is_pack else 20.0
		var want: float = maxf(min_hop_pack, span * 0.85) if was_stack else (maxf(min_hop_pack, span - fars[i - 1]) if fars[i - 1] > 0.0 else maxf(min_hop_pack, clampf(hop_len, span * engine.EVEN_LEAST, span * engine.EVEN_MOST)))
		# At this speed the pattern does not fit the field in one piece. It used to be made smaller, so slower: now what follows is mirrored, as a ball
		# that bounces back, and every jump keeps its length. A long jump that has no room that way leans until it has.
		var best_cost: float = INF
		var best_side: Vector2 = side
		var best_to: Vector2 = from
		for lean in engine.LEANS:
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
					var min_d: float = 56.0 if is_pack else 50.0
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
static func rail(engine, s: OverdriveFight, b: PongBall, c: float) -> Variant:
	if not engine.s20.is_empty():
		return engine.S20.volley(engine, s, b, c, true)
	var rail_lo: float = c + engine.ar_pre() - APPROACH_GRACE
	var in_kiai: bool = engine.is_kiai_song(engine.turn_time(rail_lo) - engine.LAG)
	var sp_r: float = engine.Rhythm.local_spacing(engine, rail_lo)
	var limits: Vector2i = engine.behavior.rail_limits(engine.CIRCLES[engine.heat], engine.CIRCLES[engine.heat] + more(engine, s), in_kiai, sp_r)
	var run: Dictionary = run(engine, s, rail_lo, limits.y, limits.x, engine.rush(s) * engine._rail_space_k(rail_lo) * PongArenaRenderer.WIDE)
	if run.is_empty():
		return null
	var L: Array[float] = run["L"]
	var Q: Array = run["Q"]
	var is_slow_1_1: bool = bool(run.get("slow_1_1", false))
	for i in range(L.size()):
		if not engine.window_free(s, b, L[i]):
			L.resize(i)
			break
	if L.is_empty():
		return null
	var R_arr: Array = []
	var combo_col: String = engine.next_combo()
	for i in range(L.size()):
		var T: float = L[i]
		R_arr.append({
			"T": T, "x": float(Q[i][0]), "y": float(Q[i][1]), "t": T - c,
			"hit": -1.0, "bad": false, "done": false,
			"c": combo_col, "n": i % 9 + 1,
		})
		if Q[i].size() > 2:
			R_arr[-1]["slide"] = Q[i][2]
	if R_arr[-1].has("slide") and int(R_arr[-1]["slide"]["times"]) % 2 == 0:
		R_arr[-1].erase("slide")
	# Keep the last note far enough from the boss paddle (x=382) so he always has time to react.
	if float(R_arr[-1]["x"]) > 235.0:
		for r in R_arr:
			r["x"] = 428.0 - float(r["x"])
			if r.has("slide"):
				for e in r["slide"]["P"]:
					e[0] = 428.0 - float(e[0])
	engine.Attacks.to_boss(engine, R_arr)
	engine._show(R_arr)
	b.meta["legs"] = engine.rush(s) / engine.top_speed(s)
	return {"c0": c, "x": b.x, "y": b.y, "v0": b.vx, "clean": true, "slow_1_1": is_slow_1_1, "R": R_arr}
