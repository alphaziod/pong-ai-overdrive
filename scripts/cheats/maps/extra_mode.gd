extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "extra-mode", "title": "Extra Mode", "artist": "USAO", "mapper": "Asphyxia", "diff": "terminal.Accelerate",
	"md5": "7df499b972abc6d5a0abc126c93f330c", "gain": 0.344, "trim_streams": true,
	"beat": 0.307692308, "g": 0.02, "lag": 0.005, "from": 55.404, "end": 275.712, "drop": 61.558, "entry": 54.173, "kiai": 75.096, "kiai_end": 124.02,
	"kiais": [[75.096, 94.173], [94.789, 124.02], [124.327, 132.943], [134.173, 143.712], [163.712, 178.327], [212.943, 251.866], [252.635, 271.481], [272.327, 290.481]],
	"rx_ms": Vector2i(144020, 183250), "rx": 142.725, "out": 40.648, "bpm": 195.0, "ar": 9.5, "cs": 4.3, "od": 9.0, "count": 1580, "air": [0.44, 0.3], "tell": 0.0}

const SPIRALS: Array = [[144327, 148943], [149250, 153866]]

# --- Configurable twin-spiral handoff & freeze-frame parameters (single-variable tuning) ---
# Speed (px/s) of the guaranteed handoff pass from Spiral 1 to the opponent's paddle.
const SPIRAL_PASS_SPEED_PX: float = 540.0
# Speed (px/s) of the clean exit shot once Spiral 2 completes.
const SPIRAL_EXIT_SPEED_PX: float = 440.0
# Homing responsiveness (1/s) steering the handoff pass straight onto the receiving paddle so it never whiffs.
const SPIRAL_PASS_HOMING_RATE: float = 18.0
# Real-time duration (seconds) of the progressive slowdown entering the handoff freeze-frame (1.0 -> PASS_RATE).
const SPIRAL_FREEZE_IN_SEC: float = 0.14
# Playback rate floor during the ball handoff between Spiral 1 and Spiral 2 (subtle, solid slow-mo freeze).
# Valid range: [0.15 .. 0.65]. Must stay > 0.0 so SongClock never stalls.
const SPIRAL_FREEZE_PASS_RATE: float = 0.28
# Gentle playback rate held while Circle #1 of Spiral 2 approaches so the player has comfortable margin to press it.
const SPIRAL_FREEZE_WAIT_RATE: float = 0.42
# Real-time duration (seconds) to glide from PASS_RATE up to WAIT_RATE once Spiral 2 spawns.
const SPIRAL_FREEZE_GLIDE_SEC: float = 0.16
# Real-time ramp duration (seconds) only when aborting without entering Spiral 2.
# When Circle #1 of Spiral 2 is pressed/reached, playback snaps immediately to 1.0x so the spiral's BPM is NEVER warped!
const SPIRAL_FREEZE_ABORT_OUT_SEC: float = 0.22
# Song time (seconds) when the pre-spiral reserve window begins so the ball has one clean free exchange
# into Spiral 1 (`144.327s`) across all approach directions without stalling or stealing turns.
const SPIRAL_RESERVE_START_SEC: float = 142.84
# Maximum extra lead time (seconds) beyond `ar_pre()` when catching a curated pattern on Extra Mode.
# Tightened from 0.52s to 0.24s so curated rails do not add ~0.5s of dead glide wait after the paddle bounce.
const CURATED_MAX_EXTRA_LEAD_SEC: float = 0.24
# Hard real-time safety cap (seconds) ensuring the freeze-frame always releases back to 1.0x under any edge case.
const SPIRAL_FREEZE_MAX_SEC: float = 2.40

# [start_ms, end_ms, mode, ref_slider_ms]
const CURATED: Array = [
	[65558, 66327, "exact", 0],
	[68020, 68789, "exact", 0],
	[72635, 73789, "ring", 0],
	[74173, 74635, "exact", 0],
	[85558, 87096, "tri", 0],
	[88020, 89558, "tri", 0],
	[90481, 92020, "tri", 0],
	[95404, 96943, "tri", 0],
	[97866, 99404, "tri", 0],
	[100327, 101866, "tri", 0],
	[134481, 135250, "exact", 0],
	[135404, 136327, "double", 135250],
	[136943, 137712, "exact", 0], # 02:16:943 cut at 6 -> normal pass to boss
	[139404, 140174, "exact", 0], # 02:19:404 cut at 6 -> normal pass to boss
	[140327, 141250, "double", 140174],
	[141866, 142635, "exact", 0],
	[157558, 158481, "exact", 0],
]


func _init() -> void:
	brain = MapBrain.new(INFO, 0.980, 2300.0, 0.486)
	allow_true_rail = false
	shot_limit = 650.0

# Leave a brief free Pong exchange right before the first spiral without starving earlier build-up notes.
func reserve_window(start: float, end: float) -> bool:
	return end >= SPIRAL_RESERVE_START_SEC and start < 144.327

func pace(engine, fight, ball, clock: float, dt: float) -> void:
	var t: float = engine.turn_time(clock) - engine.LAG
	if t < 141.6 or t > 155.0:
		engine.osu.erase("spiral_side")
		ball.meta.erase("spiral_pass")
	if ball.meta.has("spiral_pass"):
		var target: float = fight.me if ball.vx < 0 else fight.them
		var distance: float = ball.x - 24.0 if ball.vx < 0 else 376.0 - ball.x
		var aim := Vector2(maxf(1.0, distance) * signf(ball.vx), target - ball.y)
		var heading := Vector2(ball.vx, ball.vy).normalized().slerp(aim.normalized(), 1.0 - exp(-dt * SPIRAL_PASS_HOMING_RATE))
		ball.vx = SPIRAL_PASS_SPEED_PX * heading.x
		ball.vy = SPIRAL_PASS_SPEED_PX * heading.y
	elif t >= 141.6 and t < 143.8 and not engine.osu.has("spiral_side"):
		var distance: float = ball.x - 24.0 if ball.vx < 0 else 376.0 - ball.x
		var need := distance / maxf(0.01, 143.75 - t)
		var speed := clampf(need, engine.SLOW * 0.79, engine.SLOW * 1.24)
		ball.vx = lerpf(ball.vx, signf(ball.vx) * speed, 1.0 - exp(-dt * 8.0))
	# Outside the approach window normal winning shots retain their speed.
	if ball.miss == 0.0 or (t >= 141.6 and t <= 144.327):
		var v := Vector2(ball.vx, ball.vy).limit_length(shot_limit)
		ball.vx = v.x
		ball.vy = v.y

# Freeze-frame across the Spiral 1 -> Spiral 2 handoff:
# 1) "pass": smoothly brakes audio/chart time to SPIRAL_FREEZE_PASS_RATE as the pass homes onto the opponent's paddle.
# 2) "wait_first": holds gentle SPIRAL_FREEZE_WAIT_RATE while Circle #1 of Spiral 2 approaches so it cannot be missed.
# 3) On Circle #1 press (or boss arrival): snaps IMMEDIATELY to 1.0x locked BPM so Spiral 2's rhythm is never warped.
func tick(engine, fight, clock: float, dt: float) -> void:
	var t_song: float = engine.turn_time(clock) - engine.LAG
	var active_ball: PongBall = fight.balls[0] if not fight.balls.is_empty() else null
	var pass_in_flight: bool = active_ball != null and active_ball.meta.has("spiral_pass") and not active_ball.meta.has("mapper_path") and not active_ball.meta.has("mapper_rail")
	var spiral2_q: Dictionary = {}
	if active_ball != null:
		var q_cand: Variant = active_ball.meta.get("mapper_rail", active_ball.meta.get("mapper_path", null))
		if q_cand is Dictionary and int(q_cand.get("spiral_idx", -1)) == 1:
			spiral2_q = q_cand

	if not engine.osu.has("spiral_freeze"):
		if pass_in_flight and t_song >= 148.5 and t_song <= 151.5:
			engine.osu["spiral_freeze"] = {"phase": "pass", "t": 0.0, "age": 0.0, "from_rate": 1.0, "rate": 1.0}
		return

	var fz: Dictionary = engine.osu["spiral_freeze"]
	if fight.over or t_song < 141.6 or t_song > 156.5:
		engine.osu.erase("spiral_freeze")
		return

	fz["t"] = float(fz["t"]) + dt
	fz["age"] = float(fz["age"]) + dt
	var phase: String = str(fz["phase"])

	if phase == "pass":
		var u_in: float = smoothstep(0.0, SPIRAL_FREEZE_IN_SEC, float(fz["t"]))
		fz["rate"] = lerpf(1.0, SPIRAL_FREEZE_PASS_RATE, u_in)
		if not spiral2_q.is_empty():
			fz["phase"] = "wait_first"
			fz["t"] = 0.0
			fz["from_rate"] = float(fz["rate"])
		elif not pass_in_flight or float(fz["age"]) >= SPIRAL_FREEZE_MAX_SEC:
			fz["phase"] = "abort"
			fz["t"] = 0.0
			fz["from_rate"] = float(fz["rate"])
	elif phase == "wait_first":
		var u_glide: float = smoothstep(0.0, SPIRAL_FREEZE_GLIDE_SEC, float(fz["t"]))
		fz["rate"] = lerpf(float(fz["from_rate"]), SPIRAL_FREEZE_WAIT_RATE, u_glide)
		var first_triggered: bool = spiral2_q.is_empty() or float(fz["age"]) >= SPIRAL_FREEZE_MAX_SEC
		if not first_triggered:
			var notes: Array = spiral2_q.get("R", [])
			if notes.is_empty():
				first_triggered = true
			else:
				var r0: Dictionary = notes[0]
				# Snap immediately to 1.0x locked tempo the instant Circle #1 is pressed (hit >= 0) or reached (done),
				# so the 31-note spiral never suffers tempo drift while tapping!
				first_triggered = float(r0.get("hit", -1.0)) >= 0.0 or bool(r0.get("done", false))
		if first_triggered:
			engine.osu.erase("spiral_freeze")
	else:
		var u_out: float = smoothstep(0.0, SPIRAL_FREEZE_ABORT_OUT_SEC, float(fz["t"]))
		fz["rate"] = lerpf(float(fz["from_rate"]), 1.0, u_out)
		if float(fz["t"]) >= SPIRAL_FREEZE_ABORT_OUT_SEC:
			engine.osu.erase("spiral_freeze")

func time_rate(engine) -> float:
	if not engine.osu.has("spiral_freeze"):
		return 1.0
	return clampf(float(engine.osu["spiral_freeze"].get("rate", 1.0)), SPIRAL_FREEZE_PASS_RATE, 1.0)

func on_bounce(engine, fight, ball, clock: float, player: bool) -> Variant:
	var t: float = engine.turn_time(clock) - engine.LAG
	var origin := clock - t
	if ball.meta.has("spiral_pass"):
		ball.meta.erase("spiral_pass")
		if engine.osu.get("spiral_side") != player and t >= 148.943 and t < 150.5:
			return _spiral(engine, fight, ball, clock, player, 1, origin)
	if t >= 143.04 and t < 144.52 and not engine.osu.has("spiral_side"):
		return _spiral(engine, fight, ball, clock, player, 0, origin)
	if player:
		var lead: float = engine.ar_pre()
		for cfg in CURATED:
			var ahead: float = cfg[0] * 0.001 - t
			if ahead >= lead - 0.10 and ahead <= lead + CURATED_MAX_EXTRA_LEAD_SEC:
				var notes := _notes(engine, cfg, origin, clock)
				if not notes.is_empty():
					var rail := _rail(engine, fight, ball, clock, notes)
					rail.curated = true
					return rail
	return null

func _rail(engine, fight, ball, clock: float, notes: Array) -> Dictionary:
	ball.meta.legs = engine.rush(fight) / engine.top_speed(fight)
	var last: Dictionary = notes[-1]
	return {"chart": true, "c0": clock, "x": ball.x, "y": ball.y, "R": notes, "clean": true,
		"T0": notes[0].T, "T1": last.T + last.get("slide", {}).get("for", 0.0)}

func _spiral(engine, fight, ball, clock: float, player: bool, index: int, origin: float) -> Variant:
	var span: Array = SPIRALS[index]
	# The chart gap is 307 ms. Wait whole chart steps if the physical return needs more approach.
	var step: float = engine.B * 0.5
	var lead: float = engine.ar_pre() if player else 0.30
	var delay := maxf(0.0, ceilf((clock + lead - origin - span[0] * 0.001) / step) * step)
	var notes := _notes(engine, [span[0], span[1], "spiral", 0], origin + delay, clock)
	if notes.is_empty():
		return null
	engine.osu.spiral_side = player
	var q: Dictionary
	if player:
		q = _rail(engine, fight, ball, clock, notes)
	else:
		var tip := Vector2(notes[-1].x, notes[-1].y)
		var target := Vector2(24, fight.me if index == 0 else 146.0)
		var shot := tip.direction_to(target) * (SPIRAL_PASS_SPEED_PX if index == 0 else SPIRAL_EXIT_SPEED_PX)
		q = {"chart": true, "chain": true, "c0": clock, "x": ball.x, "y": ball.y,
			"T0": notes[0].T, "T1": notes[-1].T, "R": notes, "P": [[tip.x, tip.y, 0.0]],
			"L": 0.0, "rev": false, "mine": 0, "head": {"done": true}, "age": 0.0,
			"on": false, "vx": shot.x, "vy": shot.y}
		if index == 0:
			ball.meta.spiral_pass = true
	q.showcase = true
	q.spiral_idx = index
	return q

func on_release(fight, ball, rail: Dictionary) -> bool:
	if not rail.has("spiral_idx"):
		return false
	var passing: bool = rail.spiral_idx == 0
	var target := Vector2(376, fight.them if passing else 146.0)
	var shot := Vector2(ball.x, ball.y).direction_to(target) * (SPIRAL_PASS_SPEED_PX if passing else SPIRAL_EXIT_SPEED_PX)
	ball.vx = shot.x
	ball.vy = shot.y
	ball.meta.mapper_sync = true
	ball.meta.mapper_easy = true
	ball.has_miss = true
	ball.miss = 0.0
	if passing:
		ball.meta.spiral_pass = true
	return true

static func _trim_raw_slider(pts_raw: Array, frac: float) -> Array:
	if pts_raw.size() < 4 or frac >= 0.99:
		return pts_raw.duplicate()
	var total: float = 0.0
	for j in range(2, pts_raw.size(), 2):
		total += Vector2(float(pts_raw[j]) - float(pts_raw[j - 2]), float(pts_raw[j + 1]) - float(pts_raw[j - 1])).length()
	var target: float = maxf(18.0, total * clampf(frac, 0.18, 1.0))
	var out: Array = [float(pts_raw[0]), float(pts_raw[1])]
	var acc: float = 0.0
	for j in range(2, pts_raw.size(), 2):
		var a := Vector2(float(pts_raw[j - 2]), float(pts_raw[j - 1]))
		var b := Vector2(float(pts_raw[j]), float(pts_raw[j + 1]))
		var seg: float = a.distance_to(b)
		if acc + seg >= target:
			var u: float = clampf((target - acc) / maxf(1e-5, seg), 0.0, 1.0)
			var tip: Vector2 = a.lerp(b, u)
			out.append(tip.x)
			out.append(tip.y)
			return out
		out.append(b.x)
		out.append(b.y)
		acc += seg
	return out

func _notes(engine, cfg: Array, origin: float, c: float) -> Array:
	var rows: Array = engine.chart_rows()
	var beat: float = engine.B
	var mode: String = cfg[2]
	var raw_rows: Array = []
	var start := rows.bsearch_custom(cfg[0], func(row, ms): return row[0] < ms)
	for i in range(start, rows.size()):
		if rows[i][0] > cfg[1]:
			break
		raw_rows.append(rows[i])
	if raw_rows.size() < 3 or (mode != "spiral" and mode != "ring" and raw_rows[-1].size() < 7):
		return []
	if mode == "ring" and (raw_rows.size() < 8 or raw_rows.slice(0, 4).any(func(row: Array): return row.size() < 7)):
		return []
	var items: Array = []
	var quarter := beat * 0.25
	var doublet := mode == "double"
	for i in raw_rows.size():
		var r: Array = raw_rows[i]
		var t := float(r[0]) / 1000.0 + origin
		var head := Vector2(r[1], r[2])
		var pts: Array = r[6] if r.size() >= 7 else []
		var dur := quarter if not pts.is_empty() else 0.0
		if mode == "ring" and pts.is_empty():
			if items.size() >= 8 or t - float(items[-1].t) < beat * 0.42:
				continue
			# One missing fifth arc, then the exact first three arcs again.
			if items.size() == 4:
				var arc: Array = raw_rows[3][6]
				pts = []
				for j in range(0, arc.size(), 2):
					var pt := head + Vector2(arc[j] - arc[0], arc[j + 1] - arc[1]).rotated(TAU / 5.0)
					pts.append_array([pt.x, pt.y])
			else:
				pts = raw_rows[items.size() - 5][6]
			dur = quarter
		if doublet and i == raw_rows.size() - 2:
			continue
		if doublet and i == raw_rows.size() - 3:
			# The sixth slider of the preceding combo starts at exactly this doublet.
			var ref := rows.bsearch_custom(cfg[3], func(row, ms): return row[0] < ms)
			if ref >= rows.size() or rows[ref][0] != cfg[3] or rows[ref].size() < 7:
				return []
			pts = rows[ref][6]
			dur = quarter
		if (doublet or mode == "tri") and i == raw_rows.size() - 1:
			dur = (float(r[4]) - float(r[0])) / 1000.0
			if dur <= 0.0:
				return []
			pts = _trim_raw_slider(pts, quarter / dur)
			dur = quarter
			if doublet:
				# The original eighth head sits on the doublet. Continue past the replacement tail.
				var prev: Array = items[-1].pts
				var offset := (Vector2(prev[-2], prev[-1]) - head) * 1.5
				head += offset
				for j in range(0, pts.size(), 2):
					pts[j] += offset.x
					pts[j + 1] += offset.y
		items.append({"t": t, "x": head.x, "y": head.y, "nc": int(r[3]) == 0, "pts": pts, "dur": dur, "n": int(r[3]) + 1})
	# Rigid uniform osu->arena fit (ZERO mirror flip, ZERO _apart distortion!)
	var wide: float = PongArenaRenderer.WIDE
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for it in items:
		lo = lo.min(Vector2(float(it["x"]), float(it["y"])))
		hi = hi.max(Vector2(float(it["x"]), float(it["y"])))
		var pts: Array = it["pts"]
		for j in range(0, pts.size(), 2):
			lo = lo.min(Vector2(float(pts[j]), float(pts[j + 1])))
			hi = hi.max(Vector2(float(pts[j]), float(pts[j + 1])))
	var sz: Vector2 = hi - lo
	var mid: Vector2 = (lo + hi) * 0.5
	var k: float = minf(1.05, minf(216.0 * wide / maxf(1.0, sz.x), 140.0 / maxf(1.0, sz.y)))
	var R_arr: Array = []
	var col: String = engine.next_combo()
	var cnum: int = int(items[0].n) - 1
	for idx in range(items.size()):
		var it: Dictionary = items[idx]
		if idx > 0 and bool(it["nc"]):
			col = engine.next_combo()
			cnum = 0
		cnum += 1
		var gx: float = 204.0 + (float(it["x"]) - mid.x) * k / wide
		var gy: float = 142.0 + (float(it["y"]) - mid.y) * k
		var entry: Dictionary = {"T": float(it["t"]), "x": gx, "y": gy, "t": float(it["t"]) - c, "hit": -1.0, "bad": false, "done": false, "c": col, "n": ((cnum - 1) % 9) + 1}
		var pts: Array = it["pts"]
		if pts.size() >= 4 and float(it["dur"]) > 0.0:
			var P: Array = []
			var acc: float = 0.0
			for j in range(0, pts.size(), 2):
				var sx: float = 204.0 + (float(pts[j]) - mid.x) * k / wide
				var sy: float = 142.0 + (float(pts[j + 1]) - mid.y) * k
				if not P.is_empty():
					acc += Vector2((sx - float(P[-1][0])) * wide, sy - float(P[-1][1])).length()
				P.append([sx, sy, acc])
			entry["slide"] = {"P": P, "L": acc, "for": float(it["dur"]), "times": 1}
		R_arr.append(entry)
	# Clean 180-deg rotation if final note sits too close to boss paddle (owner OK: keeps rigid congruence).
	if mode != "spiral" and float(R_arr[-1]["x"]) > 245.0:
		for r in R_arr:
			r["x"] = 408.0 - float(r["x"])
			r["y"] = 284.0 - float(r["y"])
			if r.has("slide"):
				for e in r["slide"]["P"]:
					e[0] = 408.0 - float(e[0])
					e[1] = 284.0 - float(e[1])
	return R_arr
