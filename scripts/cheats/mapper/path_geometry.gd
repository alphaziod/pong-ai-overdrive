extends RefCounted

const MIN_EXIT_SPEED_RATIO: float = 0.75
const REPEAT_VISIBLE_RATIO: float = 0.92

# Rendering samples the same path between physics ticks to avoid visible corner cutting.
static func ball_court_at(b: PongBall, c: float) -> Vector2:
	var q_val: Variant = b.meta.get("mapper_rail", null)
	if q_val is Dictionary:
		return leg_position(q_val, c)
	var p_val: Variant = b.meta.get("mapper_path", null)
	if p_val is Dictionary:
		var p: Dictionary = p_val
		if p.has("chain"):
			return leg_position(p, c)
		var pt: float = float(p["T0"]) - c
		if pt > 0.0:
			var span0: float = float(p["T0"]) - float(p["c0"])
			var u0: float = progress(c - float(p["c0"]), span0)
			var p0: Array = p["P"][0]
			return Vector2(float(p["bx"]) + (float(p0[0]) - float(p["bx"])) * u0, float(p["by"]) + (float(p0[1]) - float(p["by"])) * u0)
		var span1: float = float(p["T1"]) - float(p["T0"])
		var u1: float = progress(c - float(p["T0"]), span1)
		var trips: int = int(p.get("trips", 2 if bool(p["rev"]) else 1))
		var leg: int = mini(trips - 1, int(u1 * float(trips)))
		return at_path(p, slider_distance(p, span1, trips, leg, u1))
	return Vector2(b.x, b.y)

# Physics and rendering need the same position at repeat boundaries.
static func slider_distance(p: Dictionary, span: float, trips: int, leg: int, u: float) -> float:
	var phase: float = u * trips - leg
	if leg == trips - 1:
		var exit_ratio := Vector2(p.vx, p.vy).length() * span / trips / maxf(1.0, p.L)
		phase = flow(phase, exit_ratio)
	return float(p.L) * (phase if leg % 2 == 0 else 1.0 - phase)

static func progress(elapsed: float, span: float) -> float:
	return clampf(elapsed / (span if absf(span) > 1e-6 else 1.0), 0.0, 1.0)

static func at_path(p: Dictionary, d: float) -> Vector2:
	var P: Array = p["P"]
	var i: int = 1
	while i < P.size() - 1 and float(P[i][2]) < d:
		i += 1
	var a: Array = P[i - 1]
	var b: Array = P[i]
	var span: float = float(b[2]) - float(a[2])
	var u: float = clampf((d - float(a[2])) / (span if absf(span) > 1e-6 else 1.0), 0.0, 1.0)
	return Vector2(float(a[0]) + (float(b[0]) - float(a[0])) * u, float(a[1]) + (float(b[1]) - float(a[1])) * u)

# Preserve uniform speed across the slide and the jump unless the chart sets the duration.
static func leg_position(q: Dictionary, c: float) -> Vector2:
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
			var from: Vector2 = on_slide(before["slide"], body) if body > 0.0 else Vector2(float(before["x"]), float(before["y"]))
			if before.has("slide") and (q.has("chart") or int(before["slide"]["times"]) > 1):
				var dur: float = maxf(1e-4, float(before["slide"].get("shown", before["slide"]["for"])))
				if c < at + dur:
					return on_slide(before["slide"], body * clampf((c - at) / dur, 0.0, 1.0))
				return from.lerp(head, clampf((c - at - dur) / maxf(1e-4, float(r["T"]) - at - dur), 0.0, 1.0))
			var hop: float = Vector2((head.x - from.x) * wide, head.y - from.y).length()
			var done: float = u * (body + hop)
			return on_slide(before["slide"], done) if done < body else from.lerp(head, (done - body) / maxf(1e-4, hop))
		at = float(r["T"])
		before = r
	if not before.has("slide") or not (q.has("chain") or q.has("chart")):
		return Vector2(float(before["x"]), float(before["y"]))
	var long: float = float(before["slide"]["for"])
	var all: float = float(before["slide"]["L"]) * float(before["slide"]["times"])
	var part: float = clampf((c - at) / maxf(1e-4, long), 0.0, 1.0)
	if not q.has("chart"):
		part = flow(part, Vector2(float(q["vx"]) * wide, float(q["vy"])).length() * long / maxf(1e-4, all))
	return on_slide(before["slide"], all * part)

# Ease into slower exits without accelerating through a fast shot.
static func flow(u: float, out: float) -> float:
	var z: float = clampf(out, MIN_EXIT_SPEED_RATIO, 1.0)
	return (2.0 - z) * u + (z - 1.0) * u * u

# A slider stays drawn as long as the ball is in it.
static func show_slides(R: Array) -> void:
	for i in range(R.size() - 1):
		if R[i].has("slide"):
			if int(R[i]["slide"]["times"]) > 1:
				R[i]["slide"]["shown"] = minf(float(R[i]["slide"]["for"]), (float(R[i + 1]["T"]) - float(R[i]["T"])) * REPEAT_VISIBLE_RATIO)
				continue
			var body: float = float(R[i]["slide"]["L"]) * float(R[i]["slide"]["times"])
			var from: Vector2 = on_slide(R[i]["slide"], body)
			var hop: float = Vector2((float(R[i + 1]["x"]) - from.x) * PongArenaRenderer.WIDE, float(R[i + 1]["y"]) - from.y).length()
			R[i]["slide"]["shown"] = (float(R[i + 1]["T"]) - float(R[i]["T"])) * body / maxf(1e-4, body + hop)

# After d pixels of the ball along a slider, there and back as many times as the map says.
static func on_slide(sl: Dictionary, d: float) -> Vector2:
	var one: float = maxf(1e-4, float(sl["L"]))
	var lap: int = clampi(int(floor(d / one)), 0, int(sl["times"]) - 1)
	var here: float = clampf(d - one * float(lap), 0.0, one)
	return at_path(sl, one - here if lap % 2 == 1 else here)

static func rx_point(n: Dictionary, c: float) -> Vector2:
	var times: int = int(n["times"])
	var u: float = clampf((c - float(n["T"])) / maxf(1e-4, float(n["z"]) - float(n["T"])), 0.0, 1.0) * float(times)
	var turn: int = mini(times - 1, int(floor(u)))
	var frac: float = u - float(turn)
	return at_path(n, float(n["L"]) * (1.0 - frac if turn % 2 == 1 else frac))

# Interpolate crossing time, not the timestamp of the frame displaying the hit.
static func contact_time(center: Vector2, segs: Array[Vector2], times: Array, reach: float, start: float, end: float) -> float:
	for i in range(1, segs.size()):
		if times[i] < start or times[i-1] > end:
			continue
		var d := segs[i] - segs[i-1]
		var along := clampf((center - segs[i-1]).dot(d) / maxf(0.000001, d.length_squared()), 0.0, 1.0)
		var stamp := lerpf(times[i-1], times[i], along)
		var at := clampf(stamp, start, end)
		if at != stamp and times[i] > times[i-1]:
			along = (at - float(times[i-1])) / (float(times[i]) - float(times[i-1]))
		if center.distance_squared_to(segs[i-1] + d * along) <= reach * reach:
			return at
	return INF

static func segment_distance(pt: Vector2, segs: Array[Vector2]) -> float:
	if segs.size() <= 1:
		return pt.distance_to(segs[0])
	var best: float = INF
	for k in range(1, segs.size()):
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(pt, segs[k - 1], segs[k])
		best = minf(best, pt.distance_to(near))
	return best
