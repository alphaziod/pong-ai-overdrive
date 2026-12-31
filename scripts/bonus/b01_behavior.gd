extends "res://scripts/cheats/maps/map_behavior.gd"

# B01 uses the normal Pong contacts, judgments and chart clock.
const S20 = preload("res://scripts/cheats/maps/s20_stage.gd")
const Flight = preload("res://scripts/cheats/mapper/chart_flight.gd")

const INFO := {
	"key": "extra-b01", "title": "L1L1TH.ERR", "artist": "UNKNOWN", "mapper": "???", "diff": "SR 12",
	"beat": 0.327868852459016, "g": 0.0, "lag": 0.0, "from": 0.0, "end": 180.0, "drop": 27.968,
	"kiai": 30.590, "kiai_end": 180.0, "kiais": [], "rx": 0.0, "out": 180.0,
	"bpm": 183.0, "ar": 10.0, "cs": 4.5, "od": 10.0, "count": 543, "air": [0.32, 0.25], "tell": 0.0,
}

# --- Configurable SR 12 Full-Pong balance & court framing parameters (single-variable tuning) ---
# Playable Pong court bounds (in display coordinates) clearing top Extra HUD (y<=34), bottom HUD (y>=230), and paddles.
# Expanded vertical room (38..228) preserves true 1:1 osu! jump spacing instead of crushing big 1/4 jumps into cramped clusters.
const COURT_X_MIN_PX: float = 38.0
const COURT_X_MAX_PX: float = 362.0
const COURT_Y_MIN_PX: float = 38.0
const COURT_Y_MAX_PX: float = 228.0
# Uniform 1:1 chart spacing target (matches Deity Mode — never stretches small phrases to 1.2x while squishing wide ones).
const TARGET_CHART_SCALE: float = 1.0
# OD 10 crisp 300 timing window (seconds) in Full Pong (late window = great + 50 ms = 82 ms).
const B01_GREAT_WINDOW_SEC: float = 0.032
# Opening serve origin X (center court, right out of the extended vortex — zero dead boss bounce beforehand).
const OPENING_SERVE_ORIGIN_X_PX: float = 200.0
# Opening serve aim tracking toward the player's paddle before vortex release so even stationary players catch it cleanly.
const OPENING_SERVE_TRACK_WEIGHT: float = 0.90
# Post-goal serve speed (px/s): deliberately calm (with 0.75s hold) so the player can reset & breathe after a goal.
const POST_GOAL_SERVE_SPEED: float = 340.0
# Volley lead times (seconds) from paddle bounce to first note of the upcoming chart phrase.
# Player lead (0.42s) matches AR 10 (0.45s) so Circle #1 always arrives with full readability instead of spawning half-closed.
# Boss lead (0.20s) gives a snappy right-side counter-attack without entry teleports.
const PLAYER_LEAD_SEC: float = 0.42
const BOSS_LEAD_SEC: float = 0.20
# Approach grace (seconds) before lead: gives clean beat-snapping right across the loop seam without compressing entries into TPs.
const APPROACH_GRACE_SEC: float = 0.085
const BOSS_APPROACH_GRACE_SEC: float = 0.035
# Maximum wait (seconds beyond lead) before letting a fast neutral Pong bounce bridge a real chart pause.
const MAX_VOLLEY_WAIT_SEC: float = 0.48
# Hard volley duration caps (seconds) preventing 3.5-5.7s slow monologues while keeping contiguous 1/4 jump bursts intact.
const PLAYER_MAX_VOLLEY_DUR_SEC: float = 1.90
const BOSS_MAX_VOLLEY_DUR_SEC: float = 1.65
# Player volley exit pocket (display X px) keeping final note clear of the boss paddle so exit shots never warp vertically.
const PLAYER_LAUNCH_X_MIN_PX: float = 115.0
const PLAYER_LAUNCH_X_MAX_PX: float = 248.0
# Boss volley exit anchor (display X px) pushed far right (~312 px) so longer cross-court travel yields 1000-1150 px/s
# lasers while preserving full 245-295 ms flight time (+ 320 ms telegraph = ~570 ms total read; zero goal TPs).
const BOSS_LAUNCH_X_PX: float = 312.0
# Player clean return horizontal speed (px/s) on standard vs 1/4-jump (~320+ BPM) phrases.
const RETURN_SPEED: float = 1020.0
const QUARTER_RETURN_SPEED: float = 1140.0
# Boss return speed & readable air-time envelope: blazing 960-1160 px/s cross-court lasers with >= 245 ms flight time.
const MIN_BOSS_RETURN_SPEED_PX: float = 960.0
const MAX_BOSS_RETURN_SPEED_PX: float = 1160.0
const MIN_BOSS_AIR_SEC: float = 0.245
const MAX_BOSS_AIR_SEC: float = 0.295
# Maximum notes kept in one continuous SR 12 chart volley (9 matches Deity Mode so wide 1/4 jumps fit near 1:1 spacing).
const MAX_VOLLEY_NOTES: int = 9
# Direct non-serve neutral flight speed bounds (px/s). Post-goal serves (`ball.fresh`) stay at POST_GOAL_SERVE_SPEED.
const MIN_NEUTRAL_SPEED_PX: float = 920.0
const MAX_NEUTRAL_SPEED_PX: float = 1120.0
# Boss paddle calibration matched to 1020-1140 px/s player returns (saves multi-exchange rallies, KO-able on clean FC pressure).
const BOSS_SPEED_SCALE: float = 1.18
const BOSS_ACCEL_PX: float = 3100.0
const BOSS_FOLLOW: float = 0.44

var nodes: Array = []
var heads: Array[float] = []
var kiai_ranges: Array = []
var loop_length_sec := 0.0
var _plan_cursor: int = 0

# Strict opening chain telemetry: service < recovery < first_circle.
var opening_stage: String = "service"
var t_serve: float = -1.0
var t_recovery: float = -1.0
var t_first_circle: float = -1.0
var min_boss_air_seen: float = INF
var _serve_handoff_sec: float = -1.0
var _serve_contact_sec: float = -1.0
var _serve_target_y: float = 145.0

func _init() -> void:
	brain = MapBrain.new(INFO, BOSS_SPEED_SCALE, BOSS_ACCEL_PX, BOSS_FOLLOW)
	pack_rules = true
	allow_true_rail = true
	use_chart_cs = true
	disable_relax = true
	use_linear_clock = true
	custom_great = B01_GREAT_WINDOW_SEC

func configure_from_partition(data) -> void:
	nodes = data.notes.slice(0, -1)
	heads.clear()
	for n in nodes:
		heads.append(float(n["T"]))
	kiai_ranges = data.kiai_ranges
	loop_length_sec = data.end_sec - data.loop_start
	_plan_cursor = 0
	opening_stage = "service"
	t_serve = -1.0
	t_recovery = -1.0
	t_first_circle = -1.0
	min_boss_air_seen = INF
	_serve_handoff_sec = -1.0
	_serve_contact_sec = -1.0
	_serve_target_y = 145.0

# Why: launches the opening serve directly from center court (200, 145) right as the extended vortex finishes,
# giving a calm, 100% readable ~0.55s flight straight to the player paddle so the VERY FIRST paddle contact on the
# court immediately opens Circle #1 (30.590s) at exact AR 10 (0.450s) with zero wasted boss bounce beforehand.
func prepare_animated_serve(fight: OverdriveFight, handoff_time: float, strike_time: float, contact_time: float = -1.0) -> void:
	t_serve = strike_time
	_serve_handoff_sec = handoff_time
	_serve_contact_sec = contact_time if contact_time > handoff_time else (handoff_time + 0.54)
	opening_stage = "service"
	fight.song_heard_time = strike_time
	fight.song_time = strike_time
	fight.song_clock_live = true
	if fight.balls.is_empty():
		fight.balls.append(PongBall.new(OPENING_SERVE_ORIGIN_X_PX, 145.0, -POST_GOAL_SERVE_SPEED, 0.0))
	var b: PongBall = fight.balls[0]
	b.fresh = false
	b.fire = 0
	b.has_miss = true
	b.miss = 0.0
	b.meta.clear()
	b.meta["mapper_way"] = -1
	b.meta["mapper_sync"] = true
	fight.them = 145.0
	fight.rally = 1
	fight.pot = [2]
	sync_handoff_target(fight)
	fight.song_heard_time = handoff_time
	fight.song_time = handoff_time

# Why: locks the serve endpoint smoothly before vortex exit (`t_serve`), then freezes `_serve_target_y` once released
# so the vortex exit and live Pong serve follow one straight, un-warped physical trajectory onto the player paddle.
func sync_handoff_target(fight: OverdriveFight) -> void:
	if fight == null or fight.balls.is_empty() or _serve_handoff_sec <= t_serve:
		return
	if fight.song_heard_time <= t_serve + 0.001:
		_serve_target_y = lerpf(145.0, fight.me, OPENING_SERVE_TRACK_WEIGHT)
	var total_span: float = maxf(0.10, _serve_contact_sec - t_serve)
	var u_handoff: float = clampf((_serve_handoff_sec - t_serve) / total_span, 0.0, 0.992)
	var b: PongBall = fight.balls[0]
	b.x = lerpf(OPENING_SERVE_ORIGIN_X_PX, 24.0, u_handoff)
	b.y = lerpf(145.0, _serve_target_y, u_handoff)
	b.vx = (24.0 - OPENING_SERVE_ORIGIN_X_PX) / total_span
	b.vy = (_serve_target_y - 145.0) / total_span
	fight.them = 145.0

func mark_first_circle_hit(at: float) -> void:
	if t_first_circle < 0.0:
		t_first_circle = at
		opening_stage = "live"

# Only unplanned flights need acceleration. Scaling both axes keeps the landing line.
func pace(_engine, _fight, ball: PongBall, _clock: float, dt: float) -> void:
	if ball.fresh:
		# A serve from centre court gets half a second before either paddle.
		ball.vx = signf(ball.vx) * POST_GOAL_SERVE_SPEED
		return
	if ball.miss != 0.0 or ball.meta.get("mapper_sync", false) or ball.meta.has("exit_flow"):
		return
	var v := Vector2(ball.vx, ball.vy)
	if absf(v.x) > 1.0 and absf(v.x) < MIN_NEUTRAL_SPEED_PX:
		v *= lerpf(1.0, MIN_NEUTRAL_SPEED_PX / absf(v.x), 1.0 - exp(-dt * 32.0))
	v = v.limit_length(MAX_NEUTRAL_SPEED_PX)
	ball.vx = v.x
	ball.vy = v.y

func on_bounce(engine, fight: OverdriveFight, ball: PongBall, clock: float, player: bool) -> Variant:
	if nodes.is_empty():
		return null
	# Strict opening chain: player's very first recovery of the animated serve launches Circle #1 (30.590s) immediately!
	var is_opening: bool = player and opening_stage == "service" and clock < heads[0] - 0.10
	var volley: Variant = _build_chart_volley(engine, fight, ball, clock, player, is_opening)
	if is_opening and volley != null:
		t_recovery = clock
		opening_stage = "first_circle"
		volley.R[0]["show_on_contact"] = true
	return volley

# Absolute indices allow one volley to straddle the seam without resetting Pong.
func _lap_offset(i: int) -> float:
	return floori(float(i) / heads.size()) * loop_length_sec

func _head(i: int) -> float:
	return heads[i % heads.size()] + _lap_offset(i)

# Why: queries directly from the live song clock (like s20_stage.gd) without a sticky _plan_cursor lockout,
# and caps volley duration (PLAYER_MAX_VOLLEY_DUR_SEC / BOSS_MAX_VOLLEY_DUR_SEC) so neither side ever hogs the
# ball for 3-5 seconds while contiguous 1/4 jump bursts stay unbroken.
func _pick_slice(clock: float, lead: float, is_opening: bool, player: bool, grace: float = APPROACH_GRACE_SEC) -> Vector2i:
	var first := 0
	if not is_opening:
		var lo := clock + lead - grace
		var lap := maxi(0, floori((lo - heads[0]) / loop_length_sec))
		first = lap * heads.size() + heads.bsearch(lo - lap * loop_length_sec)
		if _head(first) > clock + lead + MAX_VOLLEY_WAIT_SEC:
			return Vector2i(-1, 0)
	var first_t: float = _head(first)
	var max_dur: float = PLAYER_MAX_VOLLEY_DUR_SEC if player else BOSS_MAX_VOLLEY_DUR_SEC
	var stop := first + 1
	while stop - first < MAX_VOLLEY_NOTES:
		var prev_end: float = nodes[(stop - 1) % nodes.size()].z + _lap_offset(stop - 1)
		var next_t: float = _head(stop)
		var gap := next_t - prev_end
		if gap > 0.36:
			break
		# Keep tight 1/4 streams/jumps intact, but cap slower phrases so Pong rallies keep brisk back-and-forth pacing.
		var next_end: float = nodes[stop % nodes.size()].z + _lap_offset(stop)
		if stop - first >= 4 and gap >= 0.11 and (next_end - first_t) > max_dur:
			break
		# Break cleanly on a new combo once a meaningful volley (>= 6 notes) is formed.
		if stop - first >= 6 and bool(nodes[stop % nodes.size()]["new_combo"]) and gap >= 0.14:
			break
		stop += 1
	return Vector2i(first, stop - first)

# Rotate the entire phrase around its real exit. Fit after rotation, including all slider points.
# Also weighs entry distance from the hitting paddle so R[0] never forces a cross-court teleport.
func _pose_for_nodes(engine, first: int, count: int, player: bool, paddle_pos: Vector2) -> Dictionary:
	var first_src: Dictionary = nodes[first % nodes.size()]
	var head0 := Vector2(float(first_src["x"]), float(first_src["y"]))
	var paddle_disp := Vector2(PongArenaRenderer.wide_x(paddle_pos.x), paddle_pos.y)
	var last: Dictionary = nodes[(first + count - 1) % nodes.size()]
	var tip := Vector2(last.x, last.y)
	var before := tip
	if last.has("P"):
		tip = engine.rx_point(last, last.z)
		before = engine.rx_point(last, maxf(last.T, last.z - FixedSteps.STEP))
	elif count > 1:
		var prev: Dictionary = nodes[(first + count - 2) % nodes.size()]
		before = engine.rx_point(prev, prev.z) if prev.has("P") else Vector2(prev.x, prev.y)
	var tangent := tip - before
	var way := 1.0 if player else -1.0
	var launch_x := 196.0 if player else BOSS_LAUNCH_X_PX
	var launch := Vector2(launch_x, clampf(tip.y, 100.0, 178.0))
	var best := {}
	var best_cost := INF
	var slopes: Array = [-0.36, 0.36, -0.20, 0.20, -0.08, 0.08]
	for flip in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1)]:
		for slope in slopes:
			var angle := (tangent * Vector2(flip)).angle_to(Vector2(way, slope)) if tangent.length_squared() > 0.001 else 0.0
			var pose := _frame(engine, first, count, {"pivot": tip, "flip": flip, "angle": angle, "shift": launch - tip, "is_player": player})
			var exit := _framed_chart_point(tip, pose)
			var exit_disp_x: float = PongArenaRenderer.wide_x(exit.x)
			var entry_pt := _framed_chart_point(head0, pose)
			var entry_dist: float = Vector2(PongArenaRenderer.wide_x(entry_pt.x), entry_pt.y).distance_to(paddle_disp)
			var landing: float = exit.y + slope * absf(exit.x - (376.0 if player else 24.0)) * PongArenaRenderer.WIDE
			var edge := absf(landing - clampf(landing, 74.0, 214.0))
			var pocket_pen: float = 0.0
			if player:
				pocket_pen = maxf(0.0, PLAYER_LAUNCH_X_MIN_PX - exit_disp_x) * 2.5 + maxf(0.0, exit_disp_x - PLAYER_LAUNCH_X_MAX_PX) * 8.0
			else:
				pocket_pen = maxf(0.0, 275.0 - exit_disp_x) * 10.0
			var entry_w: float = 0.22 if player else 0.40
			var cost: float = edge * 5.0 + pocket_pen + absf(exit_disp_x - launch_x) * 0.45 + entry_dist * entry_w + (1.0 - pose.fit_scale) * 85.0 + absf(angle) * 3.0
			if cost < best_cost:
				best_cost = cost
				best = pose
	return best

func _frame(engine, first: int, count: int, pose: Dictionary) -> Dictionary:
	var rad: float = engine.BIG
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for i in range(first, first + count):
		var src: Dictionary = nodes[i % nodes.size()]
		var p: Vector2 = S20.display_point(Vector2(float(src["x"]), float(src["y"])), pose)
		lo = lo.min(p)
		hi = hi.max(p)
		for pt in src.get("P", []):
			var sp: Vector2 = S20.display_point(Vector2(float(pt[0]), float(pt[1])), pose)
			lo = lo.min(sp)
			hi = hi.max(sp)
	var box_min := Vector2(COURT_X_MIN_PX + rad, COURT_Y_MIN_PX + rad)
	var box_max := Vector2(COURT_X_MAX_PX - rad, COURT_Y_MAX_PX - rad)
	var avail: Vector2 = (box_max - box_min).max(Vector2(1.0, 1.0))
	var span: Vector2 = hi - lo
	var k_fit := TARGET_CHART_SCALE
	if span.x * k_fit > avail.x:
		k_fit = minf(k_fit, avail.x / span.x)
	if span.y * k_fit > avail.y:
		k_fit = minf(k_fit, avail.y / span.y)
	var mid: Vector2 = (lo + hi) * 0.5
	var scaled_lo: Vector2 = mid + (lo - mid) * k_fit
	var scaled_hi: Vector2 = mid + (hi - mid) * k_fit
	var fix := Vector2.ZERO
	if scaled_lo.x < box_min.x:
		fix.x = box_min.x - scaled_lo.x
	elif scaled_hi.x > box_max.x:
		fix.x = box_max.x - scaled_hi.x
	if scaled_lo.y < box_min.y:
		fix.y = box_min.y - scaled_lo.y
	elif scaled_hi.y > box_max.y:
		fix.y = box_max.y - scaled_hi.y
	# When spare horizontal room exists on boss volleys, slide the rigid phrase right toward BOSS_LAUNCH_X_PX
	# without altering spacing so cross-court boss lasers keep consistent 960-1150 px/s velocity.
	if not bool(pose.get("is_player", true)):
		var spare_r: float = maxf(0.0, box_max.x - (scaled_hi.x + fix.x))
		if spare_r > 1.0:
			var tip_disp: Vector2 = S20.display_point(pose.pivot, pose)
			var cur_tip_x: float = mid.x + (tip_disp.x - mid.x) * k_fit + fix.x
			if cur_tip_x < BOSS_LAUNCH_X_PX:
				fix.x += minf(spare_r, BOSS_LAUNCH_X_PX - cur_tip_x)
	pose["fit_scale"] = k_fit
	pose["fit_mid"] = mid
	pose["fit_fix"] = fix
	return pose

static func _framed_chart_point(raw_pt: Vector2, pose: Dictionary) -> Vector2:
	var disp: Vector2 = S20.display_point(raw_pt, pose)
	var k_fit: float = float(pose.get("fit_scale", 1.0))
	var mid: Vector2 = pose.get("fit_mid", disp)
	var fix: Vector2 = pose.get("fit_fix", Vector2.ZERO)
	var framed: Vector2 = mid + (disp - mid) * k_fit + fix
	return Vector2(200.0 + (framed.x - 200.0) / PongArenaRenderer.WIDE, framed.y)

func _build_chart_volley(engine, fight: OverdriveFight, ball: PongBall, clock: float, player: bool, is_opening: bool) -> Variant:
	var lead: float = PLAYER_LEAD_SEC if player else BOSS_LEAD_SEC
	var grace: float = APPROACH_GRACE_SEC if player else BOSS_APPROACH_GRACE_SEC
	var paddle_pos := Vector2(ball.x, ball.y)
	var sl: Vector2i = _pick_slice(clock, lead, is_opening, player, grace)
	if sl.x < 0 or sl.y <= 0:
		return null
	var first: int = sl.x
	var count: int = sl.y
	var pose: Dictionary = _pose_for_nodes(engine, first, count, player, paddle_pos)
	if pose.is_empty():
		return null
	_plan_cursor = first + count
	var volley_notes: Array = []
	for i in range(first, first + count):
		var src: Dictionary = nodes[i % nodes.size()]
		var pos: Vector2 = _framed_chart_point(Vector2(float(src["x"]), float(src["y"])), pose)
		var r := {
			"T": _head(i), "x": pos.x, "y": pos.y, "t": _head(i) - clock,
			"hit": -1.0, "bad": false, "done": false, "c": str(src["c"]), "n": int(src["n"]),
			"hs": src["hs"], "b01_idx": i % nodes.size(),
		}
		if src.has("P"):
			var path := []
			var acc_len: float = 0.0
			for pt in src["P"]:
				var p: Vector2 = _framed_chart_point(Vector2(float(pt[0]), float(pt[1])), pose)
				if not path.is_empty():
					var prev_p: Array = path[-1]
					acc_len += Vector2((p.x - float(prev_p[0])) * PongArenaRenderer.WIDE, p.y - float(prev_p[1])).length()
				path.append([p.x, p.y, acc_len])
			var dur: float = maxf(0.02, float(src["z"]) - float(src["T"]))
			r["slide"] = {"P": path, "L": maxf(1.0, acc_len), "times": int(src["times"]), "for": dur}
			if player and dur > engine.B * 0.25 + 0.001:
				r["hold_until"] = r.T + maxf(dur * 0.5, dur - 0.036)
		volley_notes.append(r)
	var last_src: Dictionary = nodes[(first + count - 1) % nodes.size()]
	var t_end: float = float(last_src.z) + _lap_offset(first + count - 1)
	var q := {
		"chart": true, "pose": pose, "c0": clock, "x": ball.x, "y": ball.y,
		"R": volley_notes, "T0": float(volley_notes[0]["T"]), "T1": t_end,
	}
	# Use the actual final intervals, not a global BPM multiplier.
	var fast := false
	for j in range(maxi(first + 1, first + count - 5), first + count):
		if absf(_head(j) - _head(j - 1) - engine.B * 0.25) <= 0.003:
			fast = true
			break
	if player:
		q["return_speed"] = QUARTER_RETURN_SPEED if fast else RETURN_SPEED
		q["clean"] = true
		q["slow_1_1"] = false
		# Why: do NOT set q["finisher"] = true because Returns.launch() overrides fast shots with low slider-tangent vx (~111 px/s)
		# causing midair braking/warping; Returns.release() already awards the full slider kill bonus via r.has("slide").
		ball.meta["legs"] = engine.rush(fight) / maxf(1.0, engine.top_speed(fight))
		return q
	# Follow the displayed tangent. Only the free flight changes speed, never the beatmap.
	var tip: Vector2 = engine.leg_position(q, t_end)
	var prev: Vector2 = engine.leg_position(q, t_end - FixedSteps.STEP)
	var dx := maxf(40.0, tip.x - 24.0)
	var kiai: bool = engine.is_kiai_song(engine.turn_time(t_end))
	# Target blazing yet 100% reactable cross-court boss lasers (960-1160 px/s from x~300+, 245-295 ms flight + 320 ms telegraph).
	var kiai_air: float = 0.248 if fast else 0.268
	var calm_air: float = 0.268 if fast else 0.292
	var target_air: float = clampf(kiai_air if kiai else calm_air, MIN_BOSS_AIR_SEC, MAX_BOSS_AIR_SEC)
	var air: float = clampf(minf(target_air, dx / MIN_BOSS_RETURN_SPEED_PX), MIN_BOSS_AIR_SEC, MAX_BOSS_AIR_SEC)
	var slope := clampf((tip.y - prev.y) / maxf(0.001, prev.x - tip.x), -0.58, 0.58)
	var v := Flight.shot(tip, Vector2(-dx, slope * dx) / air, 0.5, fight.top_y, fight.low_y, MAX_BOSS_AIR_SEC)
	v = v.limit_length(MAX_BOSS_RETURN_SPEED_PX)
	min_boss_air_seen = minf(min_boss_air_seen, dx / maxf(1.0, -v.x))
	q.merge({
		"chain": true, "P": [[tip.x, tip.y, 0.0]], "L": 0.0, "rev": false, "mine": 0,
		"head": {"done": true}, "vx": v.x, "vy": v.y, "age": 0.0, "on": false,
	})
	return q
