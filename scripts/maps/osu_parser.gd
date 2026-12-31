extends RefCounted

# Pure .osu chart parser, slider curve tessellator, and chart-data builder extracted from MapPack.
# Why: isolates osu! v14 format parsing, Douglas-Peucker simplification, and hitsound resolution from archive I/O and catalog state.
# Has zero back-reference to MapPack so the module graph stays strictly acyclic.

const SETS: Array[String] = ["normal", "soft", "drum"]
const STEP_MIN_SEC: float = 0.21
const STEP_MAX_SEC: float = 0.45
const BEZIER_FLATNESS_SQ: float = 0.0025
const BEZIER_MAX_DEPTH: int = 12
const ARC_STEP_TOLERANCE_PX: float = 0.1
const PATH_THIN_TOLERANCE_PX: float = 0.04
const SLIDER_SAMPLE_POINTS: int = 33
const MIN_OPEN_SLIDER_SPAN_PX: float = 20.0
const JUMP_SLIDER_MAX_BEATS: float = 0.3
const STREAM_TRIM_MAX_BEATS: float = 0.32
const STREAM_TRIM_MIN_STREAK: int = 3

# Normalizes beat duration into a boss-thinking step near ~0.3s by halving slow tempos and doubling fast tempos.
static func step_of(beat: float) -> float:
	while beat > STEP_MAX_SEC:
		beat *= 0.5
	while beat < STEP_MIN_SEC:
		beat *= 2.0
	return beat

static func value(text: String, key: String) -> String:
	for line in text.split("\n"):
		if line.begins_with(key + ":"):
			return line.substr(key.length() + 1).strip_edges()
	return ""

static func section(text: String, title: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var on: bool = false
	for raw in text.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("["):
			on = line == "[" + title + "]"
		elif on and not line.is_empty() and not line.begins_with("//"):
			out.append(line.split(","))
	return out

static func notes_md5(text: String) -> String:
	var all := PackedStringArray()
	for h in section(text, "HitObjects"):
		if h.size() < 5:
			return ""
		all.append("%d %d %d %d %s" % [roundi(float(h[2])), roundi(float(h[0])), roundi(float(h[1])), int(h[3]) & 15, h[5] + "x" + h[6] if int(h[3]) & 2 and h.size() > 6 else ""])
	return "\n".join(all).md5_text() if not all.is_empty() else ""

# Subdivides Bezier segments at t=0.5 until the control polygon approximates its chord (handles tight hairpins).
static func bezier(pts: Array[Vector2], line: Array[Vector2], depth: int = 0) -> void:
	var degree: int = pts.size() - 1
	var flat: bool = true
	for i in range(1, degree):
		if pts[i].distance_squared_to(pts[0].lerp(pts[-1], float(i) / degree)) > BEZIER_FLATNESS_SQ:
			flat = false
			break
	if flat or depth >= BEZIER_MAX_DEPTH:
		line.append(pts[-1])
		return
	var left: Array[Vector2] = [pts[0]]
	var right: Array[Vector2] = [pts[-1]]
	var q: Array[Vector2] = pts.duplicate()
	for k in range(degree, 0, -1):
		for j in k:
			q[j] = (q[j] + q[j + 1]) * 0.5
		left.append(q[0])
		right.append(q[k - 1])
	right.reverse()
	bezier(left, line, depth + 1)
	bezier(right, line, depth + 1)

static func curve(kind: String, pts: Array[Vector2], _length: float) -> Array[Vector2]:
	var line: Array[Vector2] = []
	if kind.begins_with("P") and pts.size() == 3 and absf((pts[1] - pts[0]).cross(pts[2] - pts[0])) > 0.01:
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var c: Vector2 = pts[2]
		var d: float = 2.0 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
		var mid := Vector2(
			(a.length_squared() * (b.y - c.y) + b.length_squared() * (c.y - a.y) + c.length_squared() * (a.y - b.y)) / d,
			(a.length_squared() * (c.x - b.x) + b.length_squared() * (a.x - c.x) + c.length_squared() * (b.x - a.x)) / d)
		var from: float = (a - mid).angle()
		var way: float = 1.0 if (b - a).cross(c - b) > 0.0 else -1.0
		var r: float = a.distance_to(mid)
		# The 3rd anchor terminates the circular arc; exact() applies any requested length extension afterwards.
		var turn := fposmod(way * (a - mid).angle_to(c - mid), TAU)
		var steps := maxi(1, ceili(turn / (2.0 * acos(clampf(1.0 - ARC_STEP_TOLERANCE_PX / r, -1.0, 1.0)))) - 1)
		line.append(a)
		for i in range(1, steps):
			line.append(mid + Vector2.from_angle(from + way * turn * float(i) / steps) * r)
		line.append(c)
	elif kind.begins_with("B") or kind.begins_with("P"):
		line.append(pts[0])
		var first: int = 0
		for i in pts.size():
			if i == pts.size() - 1 or pts[i] == pts[i + 1]:
				if i > first:
					bezier(pts.slice(first, i + 1), line)
				first = i + 1
	else:
		line = pts
	return line

# Matches osu!lazer SliderPath: trims or extends the final segment to hit the exact mapper pixel length.
static func exact(line: Array[Vector2], length: float) -> Array[Vector2]:
	var way: Array[Vector2] = []
	for q in line:
		if way.is_empty() or q.distance_to(way[-1]) > 0.01:
			way.append(q)
	if way.size() < 2:
		return [line[0], line[0]]
	var out: Array[Vector2] = [way[0]]
	var left: float = maxf(0.1, length)
	for i in range(1, way.size()):
		var leg: float = way[i - 1].distance_to(way[i])
		if leg >= left or i == way.size() - 1:
			out.append(way[i - 1] + (way[i] - way[i - 1]) / leg * left)
			break
		left -= leg
		out.append(way[i])
	return thin(out, PATH_THIN_TOLERANCE_PX)

# Douglas-Peucker polyline simplification while preserving sharp corners.
static func thin(pts: Array[Vector2], off: float) -> Array[Vector2]:
	if pts.size() < 3:
		return pts
	var far: int = 0
	var most: float = off
	for i in range(1, pts.size() - 1):
		var d: float = pts[i].distance_to(Geometry2D.get_closest_point_to_segment(pts[i], pts[0], pts[-1]))
		if d > most:
			most = d
			far = i
	if far == 0:
		return [pts[0], pts[-1]]
	var out: Array[Vector2] = thin(pts.slice(0, far + 1), off)
	out.pop_back()
	out.append_array(thin(pts.slice(far), off))
	return out

# Resamples a path to n equal-distance points while preserving sharp corners verbatim.
static func walk(line: Array[Vector2], length: float, n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var i: int = 1
	var done: float = 0.0
	for k in range(n):
		var want: float = length * float(k) / float(n - 1)
		while i < line.size() - 1 and done + line[i - 1].distance_to(line[i]) < want:
			done += line[i - 1].distance_to(line[i])
			if absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])) > 0.3 and line[i].distance_to(out[-1]) > 0.5:
				out.append(line[i])
			i += 1
		var leg: Vector2 = line[i] - line[i - 1]
		out.append(line[i - 1] + leg.normalized() * (want - done))
	return out

# Parses an osu! v14 file into Pong combat + Relax/osu! chart structures.
# jump_sliders: keeps short sliders in jump chains while still rendering them as sliders.
# trim_streams: thins consecutive 1/4 streams (>=4 notes) into readable 1/2 jumps for Pong combat only.
static func read(text: String, jump_sliders: bool = false, trim_streams: bool = false, is_s20: bool = false) -> Dictionary:
	var speed: float = float(value(text, "SliderMultiplier"))
	var hp_raw: String = value(text, "HPDrainRate")
	var hp_drain: float = float(hp_raw) if not hp_raw.is_empty() else 5.0
	var stack_raw: String = value(text, "StackLeniency")
	var stack_len: float = float(stack_raw) if not stack_raw.is_empty() else 0.7
	var tick_raw: String = value(text, "SliderTickRate")
	var tick_rate: float = maxf(0.5, float(tick_raw)) if not tick_raw.is_empty() else 1.0
	var timing: Array[PackedStringArray] = section(text, "TimingPoints")
	var beat: float = 0.0
	var start: float = 0.0
	for t in timing:
		if t.size() > 6 and int(t[6]) == 1:
			start = float(t[0])
			beat = float(t[1])
			break
	if beat <= 0.0 or speed <= 0.0:
		return {}
	var step: float = step_of(beat / 1000.0) * 1000.0
	var n: Array = []
	var shapes: Array = []
	var at: Array = []
	var rx: Array = []
	var full_rows: Array = []
	var full_hs: Array = []
	var full_combo: int = 0
	var hs: Array = []
	var sw: Array = []
	var spins: Array = []
	var base: int = maxi(1, ["None", "Normal", "Soft", "Drum"].find(value(text, "SampleSet")))
	var jumps: Array = []
	var breaks: Array = []
	for e in section(text, "Events"):
		if e.size() >= 3 and e[0] == "2":
			breaks.append([float(e[1]), float(e[2])])
	var timing_at: int = 0
	var rate: float = 1.0
	var tempos: Array[Vector2] = []
	var run: Array = []
	var circle_before: bool = false
	var combo: int = 0
	var q_streak: int = 0
	var prev_raw_ms: float = -99999.0
	for h in section(text, "HitObjects"):
		var kind: int = int(h[3])
		if kind & 8: # Spinner saved for playable final boss charts.
			if h.size() >= 6:
				spins.append([roundf(float(h[2])), roundf(float(h[5]))])
			q_streak = 0
			continue
		var ms: float = roundf(float(h[2]))
		while timing_at < timing.size() and float(timing[timing_at][0]) <= ms + 0.5:
			var point := timing[timing_at]
			timing_at += 1
			if point.size() < 7:
				continue
			if int(point[6]) == 1:
				if not run.is_empty():
					keep_run(jumps, run, start, step)
					run = []
					circle_before = false
				start = float(point[0])
				beat = float(point[1])
				step = step_of(beat / 1000.0) * 1000.0
				tempos.append(Vector2(start / 1000.0, beat / 1000.0))
				rate = 1.0
			else:
				rate = clampf(-100.0 / float(point[1]), 0.1, 10.0)
		var omit_pong: bool = false
		if trim_streams:
			full_combo = 0 if kind & 4 or full_rows.is_empty() else full_combo + 1
			var dt_raw: float = ms - prev_raw_ms
			prev_raw_ms = ms
			if dt_raw > 1.0 and dt_raw <= step * STREAM_TRIM_MAX_BEATS and (kind & 1) == 1:
				q_streak += 1
				if q_streak >= STREAM_TRIM_MIN_STREAK and (q_streak % 2) == 1:
					omit_pong = true
			else:
				q_streak = 0
		var p := Vector2(roundf(float(h[0])), roundf(float(h[1])))
		if omit_pong:
			var circle := [ms, p.x, p.y, full_combo]
			full_rows.append(circle)
			full_hs.append(hitsounds(h, circle, timing, base))
			continue
		combo = 0 if kind & 4 or n.is_empty() else combo + 1
		if circle_before and not run.is_empty() and absf((ms - float(n[-1])) / step - 0.5) < 0.04:
			run.append([ms, p.x, p.y, []])
		else:
			keep_run(jumps, run, start, step)
			run = [[ms, p.x, p.y, []]]
		circle_before = (kind & 1) == 1
		n.append(ms)
		at.append(p.x)
		at.append(p.y)
		var row: Array = [ms, p.x, p.y, combo]
		if kind & 2:
			var bits: PackedStringArray = h[5].split("|")
			var pts: Array[Vector2] = [p]
			for k in range(1, bits.size()):
				var xy: PackedStringArray = bits[k].split(":")
				if xy.size() == 2:
					pts.append(Vector2(float(xy[0]), float(xy[1])))
			var length: float = float(h[7])
			var line := exact(curve(bits[0], pts, length), length)
			var times: int = int(h[6])
			row.append(ms + length / (speed * 100.0 * rate) * beat * float(times))
			row.append(times)
			var flat: Array = []
			for q in line:
				flat.append(q.x)
				flat.append(q.y)
			row.append(flat)
			if jump_sliders and (float(row[4]) - ms) < step * JUMP_SLIDER_MAX_BEATS:
				circle_before = true
				run[-1][3] = [float(row[4]) - ms, times, flat]
			var form: Array[Vector2] = walk(line, length, SLIDER_SAMPLE_POINTS)
			var way: Vector2 = form[-1] - form[0]
			if way.length() > MIN_OPEN_SLIDER_SPAN_PX: # Only open paths normalize cleanly for Pong shots.
				var norm: Array = []
				for q in form:
					norm.append((q - form[0]).dot(way) / way.length_squared())
					norm.append(way.cross(q - form[0]) / way.length_squared())
				shapes.append([ms, norm, way.length(), length / (speed * 100.0 * rate) * beat, times])
		rx.append(row)
		var row_hs: Array = hitsounds(h, row, timing, base)
		hs.append(row_hs)
		if trim_streams:
			var original := row.duplicate()
			original[3] = full_combo
			full_rows.append(original)
			full_hs.append(row_hs)
		var whistle: Array = []
		if kind & 2 and is_s20:
			var point: PackedStringArray = timing[0]
			for t in timing:
				if float(t[0]) <= ms + 2.0 and t.size() > 5:
					point = t
			var index := int(point[4])
			var sample_set := int(point[3])
			if index >= 30 and index <= 52 and sample_set in [1, 2, 3]:
				whistle = [row_hs[0][0], SETS[sample_set - 1] + "-sliderwhistle" + str(index)]
		sw.append(whistle)
	keep_run(jumps, run, start, step)
	# Timing points can continue inside a closing spinner after the last circle.
	if not spins.is_empty():
		for i in range(timing_at, timing.size()):
			var point := timing[i]
			if float(point[0]) > float(spins[-1][1]):
				break
			if point.size() >= 7 and int(point[6]) == 1:
				tempos.append(Vector2(float(point[0]) / 1000.0, float(point[1]) / 1000.0))
	return {
		"RELAX_ROWS": full_rows if trim_streams else rx,
		"RELAX_HS": full_hs if trim_streams else hs,
		"MOVE": {"n": n, "s": shapes},
		"MOVE_AT": at,
		"MOVE_RX": rx,
		"MOVE_HS": hs,
		"MOVE_SW": sw,
		"MOVE_SPIN": spins,
		"JUMPS": jumps,
		"BREAKS": breaks,
		"STACK": stack_len,
		"HP": hp_drain,
		"TICK_RATE": tick_rate,
		"TEMPOS": tempos if tempos.size() > 1 else [],
	}

# Builds hitsound descriptors [volume, "soft-hitnormal2", ...] for a circle or slider (head, turns, tail).
static func hitsounds(h: PackedStringArray, row: Array, timing: Array[PackedStringArray], base: int) -> Array:
	var slide: bool = row.size() >= 7
	var turns: int = int(row[5]) if slide else 0
	var extra: PackedStringArray = (h[10] if slide and h.size() > 10 else (h[5] if not slide and h.size() > 5 else "")).split(":")
	var bits: PackedStringArray = h[8].split("|") if slide and h.size() > 8 else PackedStringArray()
	var sets: PackedStringArray = h[9].split("|") if slide and h.size() > 9 else PackedStringArray()
	var out: Array = []
	for e in range(turns + 1):
		var ms: float = float(row[0]) if not slide else lerpf(float(row[0]), float(row[4]), float(e) / float(turns))
		var point: PackedStringArray = timing[0]
		for t in timing:
			if float(t[0]) <= ms + 2.0 and t.size() > 5:
				point = t
		var of: PackedStringArray = sets[e].split(":") if e < sets.size() else extra
		var mine: int = int(of[0]) if of.size() > 1 else 0
		var more: int = int(of[1]) if of.size() > 1 else 0
		if mine < 1 or mine > 3:
			mine = int(point[3]) if int(point[3]) in [1, 2, 3] else base
		if more < 1 or more > 3:
			more = mine
		var idx: int = int(extra[2]) if extra.size() > 2 and int(extra[2]) > 0 else int(point[4])
		var loud: int = int(extra[3]) if extra.size() > 3 and int(extra[3]) > 0 else int(point[5])
		var end: String = "!" if idx <= 0 else ("" if idx == 1 else str(idx))
		var what: int = int(bits[e]) if e < bits.size() else int(h[4])
		var one: Array = [clampi(loud, 1, 100), SETS[mine - 1] + "-hitnormal" + end]
		for k in [[2, "whistle"], [4, "finish"], [8, "clap"]]:
			if what & int(k[0]):
				one.append(SETS[more - 1] + "-hit" + str(k[1]) + end)
		out.append(one)
	return out

# Keeps genuine half-beat jump chains anchored to a strong beat.
static func keep_run(jumps: Array, run: Array, start: float, beat: float) -> void:
	if run.is_empty():
		return
	var from: int = posmod(roundi((float(run[0][0]) - start) / beat * 2.0), 2)
	if run.size() - from < 3:
		return
	var flat: Array = []
	var slides: Dictionary = {}
	for i in range(from, run.size()):
		flat.append(run[i][1])
		flat.append(run[i][2])
		if not run[i][3].is_empty():
			slides[i - from] = run[i][3]
	jumps.append([run[from][0], flat] if slides.is_empty() else [run[from][0], flat, slides])

# Clamps parsed chart events to the audio loop window so notes/sliders past loop end never leak into the next lap.
static func trim_to_loop(d: Dictionary, info_dict: Dictionary) -> Dictionary:
	var last_ms: float = (float(info_dict["end"]) - float(info_dict["lag"])) * 1000.0 + 1.0
	d["MOVE"]["n"] = d["MOVE"]["n"].filter(func(ms: float) -> bool: return ms < last_ms)
	if not bool(info_dict.get("final_boss", false)):
		for row in d.MOVE_RX:
			if row.size() >= 7 and row[0] < last_ms and row[4] > last_ms:
				row.resize(4) # Keep the head of a cut slider without holding past the loop wrap.
	d["MOVE"]["s"] = d["MOVE"]["s"].filter(func(shape: Array) -> bool: return float(shape[0]) + float(shape[3]) * int(shape[4]) <= last_ms)
	d["JUMPS"] = d["JUMPS"].filter(func(run: Array) -> bool: return float(run[0]) < last_ms)
	return d
