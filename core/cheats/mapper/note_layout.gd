extends RefCounted

const STACK_DISTANCE_OSU_PX: float = 3.0
const STACK_OFFSET_OSU_PX: float = -6.4
const FLOW_LENIENCY_LIMIT: float = 0.01
const FLOW_WINDOW_RATIO: float = 0.7
const FLOW_BURST_BEATS: float = 0.35
const BURST_STEP_OSU_PX: float = 14.0
const FLOW_STEP_OSU_PX: float = 18.0
const SPREAD_LOOKBACK_NOTES: int = 5
const SPREAD_PASSES: int = 16
const SPREAD_TOLERANCE_PX: float = 0.5
const SPREAD_BURST_BEATS: float = 0.3
const BURST_GAP_RATIO: float = 0.55
const FALLBACK_ANGLE_RAD: float = 2.4

const MAX_PATTERN_SCALE: float = 0.85
const PATTERN_WIDTH_PX: float = 210.0
const PATTERN_HEIGHT_PX: float = 134.0
const PATTERN_CENTER_PX: Vector2 = Vector2(214.0, 136.0)
const SLIDER_GRACE_SEC: float = 0.03
const SLIDER_HEAD_GAP_RADII: float = 1.4
const CLUTTER_GAP_RADII: float = 0.9
const OVERLAP_SAMPLES: int = 18
const MIN_ARC_WIDTHS: float = 1.5
const MAX_CHORD_WIDTHS: float = 0.95

static func _start(q: Dictionary) -> Vector2:
	return Vector2(float(q["x"]), float(q["y"]))

static func _end(q: Dictionary) -> Vector2:
	# Even repeats bring the cursor back to the head.
	if q.has("P") and int(q["times"]) % 2 == 1:
		var ep: Array = q["P"][-1]
		return Vector2(float(ep[0]), float(ep[1]))
	return _start(q)

static func _translate(q: Dictionary, delta: Vector2) -> void:
	q["x"] = float(q["x"]) + delta.x
	q["y"] = float(q["y"]) + delta.y
	for pt in q.get("P", []):
		pt[0] = float(pt[0]) + delta.x
		pt[1] = float(pt[1]) + delta.y

static func stack(nodes: Array, pre: float, stack_leniency: float, cs_val: float) -> void:
	if nodes.is_empty():
		return
	var stack_dist: float = STACK_DISTANCE_OSU_PX * MapperCheat.OSU
	if stack_leniency <= FLOW_LENIENCY_LIMIT:
		_space_along_flow(nodes, pre, stack_dist)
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
				if nodes[n].has("P") and _end(nodes[n]).distance_to(_start(nodes[cur_i])) < stack_dist:
					var off: int = heights[cur_i] - heights[n] + 1
					for j in range(n + 1, i + 1):
						if _end(nodes[n]).distance_to(_start(nodes[j])) < stack_dist:
							heights[j] -= off
					break
				if _start(nodes[n]).distance_to(_start(nodes[cur_i])) < stack_dist:
					heights[n] = heights[cur_i] + 1
					cur_i = n
		else:
			while n > 0:
				n -= 1
				if float(nodes[cur_i]["T"]) - float(nodes[n]["T"]) > stack_thresh:
					break
				if _end(nodes[n]).distance_to(_start(nodes[cur_i])) < stack_dist:
					heights[n] = heights[cur_i] + 1
					cur_i = n
	var scale: float = (1.0 - 0.7 * (cs_val - 5.0) / 5.0) / 2.0
	var step_v := Vector2(STACK_OFFSET_OSU_PX, STACK_OFFSET_OSU_PX) * scale * MapperCheat.OSU
	for i in range(nodes.size()):
		if heights[i] == 0:
			continue
		_translate(nodes[i], step_v * float(heights[i]))

# Anchor a trailing slider so the preceding circles lead into its head.
static func _space_along_flow(nodes: Array, pre: float, stack_dist: float) -> void:
	var box_min := Vector2(MapperCheat.OSU_X + MapperCheat.BIG, MapperCheat.OSU_Y + MapperCheat.BIG)
	var box_max := Vector2(MapperCheat.OSU_X + 512.0 * MapperCheat.OSU - MapperCheat.BIG, MapperCheat.OSU_Y + 384.0 * MapperCheat.OSU - MapperCheat.BIG)
	var idx: int = 0
	while idx < nodes.size():
		var run_end: int = idx
		var base_p: Vector2 = _start(nodes[idx])
		while run_end + 1 < nodes.size():
			var dt: float = float(nodes[run_end + 1]["T"]) - float(nodes[run_end]["T"])
			if dt <= pre * FLOW_WINDOW_RATIO and _start(nodes[run_end + 1]).distance_to(base_p) < stack_dist:
				run_end += 1
			else:
				break
		var cnt: int = run_end - idx + 1
		if cnt >= 2:
			var v_in := Vector2.ZERO
			if idx > 0:
				var dv: Vector2 = base_p - _end(nodes[idx - 1])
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
				var dv: Vector2 = _start(nodes[run_end + 1]) - base_p
				if dv.length() > 2.0:
					v_out = dv.normalized()
			var dir := v_in if v_in != Vector2.ZERO else v_out
			if dir == Vector2.ZERO:
				dir = Vector2(-1.0, -1.0).normalized()
			elif v_in != Vector2.ZERO and v_out != Vector2.ZERO and v_in.dot(v_out) > -0.5:
				dir = (v_in + v_out).normalized()
			var is_burst: bool = (float(nodes[run_end]["T"]) - float(nodes[idx]["T"])) / float(cnt - 1) < MapperCheat.B * FLOW_BURST_BEATS
			var step_px: float = (BURST_STEP_OSU_PX if is_burst else FLOW_STEP_OSU_PX) * MapperCheat.OSU
			var anchor_last: bool = last_n.has("P") and not nodes[idx].has("P")
			for k in range(cnt):
				var shift_k: float = -float(cnt - 1 - k) if anchor_last else (float(k) - float(cnt - 1) * 0.5)
				if absf(shift_k) < 1e-4:
					continue
				var target_p: Vector2 = (base_p + dir * (shift_k * step_px)).clamp(box_min, box_max)
				_translate(nodes[idx + k], target_p - base_p)
		idx = run_end + 1

# Only separate heads visible together. Reusing the same spot later is intentional.
static func spread(objs: Array, from: Array, to: Array, see: float, near: float, gap: float, box: Rect2) -> Array[Vector2]:
	var moves: Array[Vector2] = []
	moves.resize(objs.size())
	moves.fill(Vector2.ZERO)
	var pairs: Array = []
	for i in range(1, objs.size()):
		for j in range(i - 1, maxi(-1, i - SPREAD_LOOKBACK_NOTES - 1), -1):
			if float(from[i]) - see < float(to[j]) and objs[i][0].distance_to(objs[j][0]) < near:
				# a burst (quarters) stays a burst, in its own direction: only a little wider
				var burst: bool = float(from[i]) - float(from[j]) < MapperCheat.B * SPREAD_BURST_BEATS * float(i - j)
				pairs.append([i, j, minf(gap, near * BURST_GAP_RATIO * float(i - j)) if burst else gap])
	for turn in range(SPREAD_PASSES):
		var calm: bool = true
		for one in pairs:
			var a: Vector2 = objs[one[0]][0] + moves[one[0]]
			var z: Vector2 = objs[one[1]][0] + moves[one[1]]
			var d: float = a.distance_to(z)
			var want: float = one[2]
			if d < want - SPREAD_TOLERANCE_PX:
				calm = false
				var dir: Vector2
				if d > SPREAD_TOLERANCE_PX:
					dir = (a - z) / d
				else:
					dir = _flow_direction(objs, int(one[0]), int(one[1]))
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

static func _flow_direction(objs: Array, i_idx: int, j_idx: int) -> Vector2:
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
	return flow.normalized() if flow.length() > 0.2 else Vector2.from_angle(float(i_idx) * FALLBACK_ANGLE_RAD)

static func place(at: Array, from: int, n: int, slides: Dictionary, fastest: float) -> Array:
	var box := Rect2(float(at[from * 2]), float(at[from * 2 + 1]), 0.0, 0.0)
	for i in range(from, from + n):
		box = box.expand(Vector2(float(at[i * 2]), float(at[i * 2 + 1])))
		if slides.has(i): # the whole slider stays on the field, not only its head
			for j in range(0, slides[i][2].size(), 2):
				box = box.expand(Vector2(float(slides[i][2][j]), float(slides[i][2][j + 1])))
	var k: float = minf(MAX_PATTERN_SCALE, minf(PATTERN_WIDTH_PX / maxf(1.0, box.size.x), PATTERN_HEIGHT_PX / maxf(1.0, box.size.y)))
	for i in slides: # a ball that crosses the field in a blink cannot be read: the run is made smaller, all in one piece
		if i >= from and i < from + n:
			var way: float = 0.0
			for j in range(2, slides[i][2].size(), 2):
				way += Vector2(float(slides[i][2][j]) - float(slides[i][2][j - 2]), float(slides[i][2][j + 1]) - float(slides[i][2][j - 1])).length()
			k = minf(k, fastest * float(slides[i][0]) / 1000.0 / maxf(1.0, way * float(slides[i][1])))
	var mid: Vector2 = box.get_center()
	var out: Array = []
	for i in range(from, from + n):
		out.append([PATTERN_CENTER_PX.x + (float(at[i * 2]) - mid.x) * k / PongArenaRenderer.WIDE, PATTERN_CENTER_PX.y + (float(at[i * 2 + 1]) - mid.y) * k])
		if slides.has(i): # a jump slider: its own shape, at the scale of the run
			var P: Array = []
			var length: float = 0.0
			var flat: Array = slides[i][2]
			for j in range(0, flat.size(), 2):
				var q := Vector2(PATTERN_CENTER_PX.x + (float(flat[j]) - mid.x) * k / PongArenaRenderer.WIDE, PATTERN_CENTER_PX.y + (float(flat[j + 1]) - mid.y) * k)
				if not P.is_empty():
					length += Vector2((q.x - float(P[-1][0])) * PongArenaRenderer.WIDE, q.y - float(P[-1][1])).length()
				P.append([q.x, q.y, length])
			out[-1].append({"P": P, "L": length, "raw": length / maxf(1e-6, k), "for": float(slides[i][0]) / 1000.0, "times": int(slides[i][1])})
	return out

static func _screen_points(o: Dictionary) -> Array:
	var pts: Array = [Vector2(float(o["x"]) * PongArenaRenderer.WIDE, float(o["y"]))]
	if o.has("slide"):
		for e in o["slide"]["P"]:
			pts.append(Vector2(float(e[0]) * PongArenaRenderer.WIDE, float(e[1])))
	return pts

# Ignore bursts and shared endpoints. Only concurrent, unreadable overlaps count.
static func clutter(R: Array, see: float) -> int:
	for j in range(1, R.size()):
		var on: Array = _screen_points(R[j])
		for i in range(j):
			var free: float = float(R[i]["T"]) + (float(R[i]["slide"]["for"]) if R[i].has("slide") else 0.0)
			if float(R[j]["T"]) - see >= free or float(R[j]["T"]) - float(R[i]["T"]) < MapperCheat.B * SPREAD_BURST_BEATS * float(j - i):
				continue
			var under: Array = _screen_points(R[i])
			# Intentional (owner, 2026-12-27): consecutive sliders (Cyaegha 00:43:835 cut-backs, fuego 62.1s/71.7s stacked sliders after _apart)
			# stay playable when the previous slider has finished and heads are cleanly separated.
			if (j == i + 1 and R[i].has("slide") and R[j].has("slide")
					and float(R[j]["T"]) >= free - SLIDER_GRACE_SEC
					and on[0].distance_to(under[0]) >= MapperCheat.R_NORMAL * SLIDER_HEAD_GAP_RADII):
				continue
			for k in range(on.size()):
				var a: Vector2 = on[k]
				var z: Vector2 = on[mini(k + 1, on.size() - 1)]
				for m in range(under.size()):
					if j == i + 1 and k == 0 and m == under.size() - 1 and m > 0: # it starts where the one before ends, as in any map
						continue
					var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, z, under[m], under[mini(m + 1, under.size() - 1)])
					if near[0].distance_to(near[1]) < MapperCheat.R_NORMAL * CLUTTER_GAP_RADII:
						return j
	return -1

# Around a point, as it is seen: the field is drawn wider than it is
static func pivot(v: Vector2, head: Vector2, a: float) -> Vector2:
	var seen: Vector2 = Vector2((v.x - head.x) * PongArenaRenderer.WIDE, v.y - head.y).rotated(a)
	return Vector2(head.x + seen.x / PongArenaRenderer.WIDE, head.y + seen.y)

# Sample by index to bound the cost of checking hundreds of candidate sliders.
static func overlap_ratio(all: Array, width: float) -> float:
	var L: Array = []
	for i in range(OVERLAP_SAMPLES):
		L.append(all[roundi(float(i) * float(all.size() - 1) / float(OVERLAP_SAMPLES - 1))])
	var at: Array[float] = [0.0]
	for i in range(1, L.size()):
		at.append(at[i - 1] + Vector2(float(L[i][0]) - float(L[i - 1][0]), float(L[i][1]) - float(L[i - 1][1])).length())
	var pairs: int = 0
	var close: int = 0
	for i in range(L.size()):
		for j in range(i + 1, L.size()):
			if at[j] - at[i] < width * MIN_ARC_WIDTHS:
				continue
			pairs += 1
			if Vector2(float(L[j][0]) - float(L[i][0]), float(L[j][1]) - float(L[i][1])).length() < width * MAX_CHORD_WIDTHS:
				close += 1
	return float(close) / float(pairs) if pairs > 0 else 0.0
