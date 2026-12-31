extends RefCounted

const Arena = preload("res://scripts/cheats/mapper/arena.gd")

# --- Configurable cursor & river-to-sea trajectory parameters ---
const PHOSPHOR_MAIN := "#b4c6cc" # Cold CRT phosphor tint for the player's fading cursor
const PHOSPHOR_DIM := "#52636b" # Dissociated afterimage tint showing betrayed mouse intent
const LOCK_CRIMSON := "#c92445" # Clinical rangefinder / lock reticle tint
# Matches Arena.draw_cursor default length (80.0 px) and PongCore trail cadence (0.008 s) so zero trail clipping occurs on handoff.
const TRAIL_LEN_PX: float = 80.0
const TRAIL_STEP_SEC: float = 0.008
const TRAIL_SAMPLES: int = 26
# Number of pre-sampled 0.008s court-space trail nodes transferred onto the live ball at SERVE handoff
# so screen-space arc length stays >= TRAIL_LEN_PX (80 px) with zero clipping.
const HANDOFF_TRAIL_COUNT: int = 18

# --- Opening vortex & direct-to-player serve constants (single-variable tuning) ---
# Extended vortex end offset (beats after CLICK = 32.0): rides the spinner build-up to 29.590s (1.62s vortex)
# so the ball emerges leftward straight from center court toward the player paddle with zero dead boss bounce.
const OPENING_VORTEX_END_BEAT: float = 12.95
# Handoff offset (beats after CLICK) right after center exit (~29.600s), giving ~0.54s readable serve to player paddle.
const OPENING_SERVE_HANDOFF_BEAT: float = 12.98
# Integer turn count (5.0 -> -10*PI) guarantees cos(theta(1)) == +1 and sin(theta(1)) == 0 at SERVE_CENTER,
# so dr/du(1) < 0 yields a pure leftward C^1 slingshot straight toward the player paddle (x = 24).
const OPENING_SPIRAL_REVOLUTIONS: float = 5.0

# --- Spiral-vortex suction & animated serve keyframes loaded dynamically from encrypted vault anim.json ---
static var BREACH_END_BEAT: float = 8.0
static var SPIRAL_END_BEAT: float = OPENING_VORTEX_END_BEAT
static var SERVE_STRIKE_BEAT: float = OPENING_VORTEX_END_BEAT
static var SERVE_HANDOFF_BEAT: float = OPENING_SERVE_HANDOFF_BEAT
static var RESTART_OPEN_BEAT: float = 6.0
static var SPIRAL_REVOLUTIONS: float = OPENING_SPIRAL_REVOLUTIONS
static var SPIRAL_RADIUS_X_PX: float = 118.0
static var SPIRAL_RADIUS_Y_PX: float = 76.0
static var SERVE_CENTER := Vector2(200.0, 145.0)

static func configure(anim: Dictionary) -> void:
	BREACH_END_BEAT = float(anim.get("breach_end_offset", 8.0))
	# Why: extend the vortex across the song's spinner so the very first paddle contact on the court
	# is the player's reception right at AR 10 before Circle #1 (no dead boss bounce beforehand).
	SPIRAL_END_BEAT = OPENING_VORTEX_END_BEAT
	SERVE_STRIKE_BEAT = OPENING_VORTEX_END_BEAT
	SERVE_HANDOFF_BEAT = OPENING_SERVE_HANDOFF_BEAT
	var click_b: float = float(anim.get("click_beat", 32.0))
	var restart_b: float = float(anim.get("restart_start_beat", 38.0))
	RESTART_OPEN_BEAT = restart_b - click_b
	SPIRAL_REVOLUTIONS = OPENING_SPIRAL_REVOLUTIONS
	SPIRAL_RADIUS_X_PX = float(anim.get("spiral_radius_x", 118.0))
	SPIRAL_RADIUS_Y_PX = float(anim.get("spiral_radius_y", 76.0))
	var sc: Array = anim.get("serve_center", [200.0, 145.0])
	if sc.size() == 2:
		SERVE_CENTER = Vector2(float(sc[0]), float(sc[1]))

# Why: cubic Hermite interpolation guarantees exact C^1 position + velocity continuity at every segment join.
static func _hermite(p0: Vector2, m0: Vector2, p1: Vector2, m1: Vector2, u: float) -> Vector2:
	var t: float = clampf(u, 0.0, 1.0)
	var t2: float = t * t
	var t3: float = t2 * t
	var h00: float = 2.0 * t3 - 3.0 * t2 + 1.0
	var h10: float = t3 - 2.0 * t2 + t
	var h01: float = -2.0 * t3 + 3.0 * t2
	var h11: float = t3 - t2
	return p0 * h00 + m0 * h10 + p1 * h01 + m1 * h11

# Integer turn count (-10*PI for 5.0 turns) ensures cos(theta(1)) == +1 and sin(theta(1)) == 0 at SERVE_CENTER,
# so dr/du(1) = -1.35 gives an exact leftward horizontal slingshot straight toward the player paddle (x = 24).
static func _spiral_total_angle() -> float:
	var whole_turns: float = maxf(1.0, roundf(SPIRAL_REVOLUTIONS))
	return -TAU * whole_turns

static func _spiral_entry_velocity() -> Vector2:
	var span: float = maxf(0.1, SPIRAL_END_BEAT - BREACH_END_BEAT)
	var dr_du0: float = -0.65
	var dtheta_du0: float = 0.045 * _spiral_total_angle()
	return Vector2(dr_du0 * SPIRAL_RADIUS_X_PX, dtheta_du0 * SPIRAL_RADIUS_Y_PX) / span

static func _spiral_exit_velocity() -> Vector2:
	var span: float = maxf(0.1, SPIRAL_END_BEAT - BREACH_END_BEAT)
	# At u=1: r(1)=0, dr/du(1)=-1.35, cos(-10*PI)=+1 -> dP/dt = (-1.35 * R_x / span, 0).
	return Vector2(-1.35 * SPIRAL_RADIUS_X_PX / span, 0.0)

# Why: cold, deliberate, C^1-continuous autonomous boss cursor takeover (zero cartoon jitter, zero stop-and-snap kinks).
# Emerges from upper-left shadow, circles closer around the player's paralyzed cursor, sweeps across the target card,
# and settles heavily onto PLAY right on beat 24.0 (CLICK = 32.0) to click PLAY in the player's place.
static func hunt(t: float, prey: Vector2, _quiet: bool) -> Vector2:
	var origin := Vector2(36.0, 28.0)
	var card_pt := Vector2(284.0, 122.0)
	var play_pt: Vector2 = MapSelect.PLAY.get_center()
	var clamped_t: float = clampf(t, 0.0, 24.0)
	var angle: float = -2.15 + clamped_t * 0.44 + 0.055 * pow(maxf(0.0, clamped_t - 5.0), 1.65)
	var rad: float = lerpf(66.0, 7.0, smoothstep(5.0, 16.0, clamped_t))
	var stalk_pt: Vector2 = origin.lerp(prey + Vector2(cos(angle), 0.68 * sin(angle)) * rad, smoothstep(0.25, 4.2, clamped_t))
	if clamped_t <= 15.5:
		return stalk_pt.clamp(Vector2(12.0, 14.0), Vector2(414.0, 246.0))
	# Continuous two-stage Hermite selection arc: sweeps across slot 5 card at t=19.5 with pass-through tangent v_card,
	# then glides down onto PLAY button center at t=24.0 with zero terminal velocity for a clean click press.
	var v_card := Vector2(20.0, 26.0)
	var select_pt: Vector2
	if clamped_t < 19.5:
		var u1: float = (clamped_t - 15.5) / 4.0
		select_pt = _hermite(stalk_pt, Vector2(28.0, -12.0), card_pt, v_card * 4.0, u1)
	else:
		var u2: float = (clamped_t - 19.5) / 4.5
		select_pt = _hermite(card_pt, v_card * 4.5, play_pt, Vector2.ZERO, u2)
	var blend: float = smoothstep(15.5, 18.0, clamped_t)
	return stalk_pt.lerp(select_pt, blend).clamp(Vector2(12.0, 14.0), Vector2(414.0, 246.0))

# Why: analytical C^1 "river-to-sea" choreography after CLICK (beat 32.0):
# 1) [0.0 .. BREACH_END_BEAT (8.0)]: Hermite glide from PLAY click (V=0) matching exact outer vortex position & tangent at 8.0.
# 2) [BREACH_END_BEAT (8.0) .. SPIRAL_END_BEAT (12.0)]: monotonic radial suction + angular momentum buildup into SERVE_CENTER (200, 145).
# 3) [SPIRAL_END_BEAT (12.0) .. SERVE_STRIKE_BEAT (13.0)]: C^1 tangential slingshot out of (200, 145) accelerating into boss paddle (376).
# 4) [SERVE_STRIKE_BEAT (13.0) .. SERVE_HANDOFF_BEAT (14.98)]: crisp constant-speed serve straight onto player paddle for Beat 47.0 contact.
static func release(t: float, serve: Vector2) -> Vector2:
	var start: Vector2 = MapSelect.PLAY.get_center()
	var rim_entry: Vector2 = SERVE_CENTER + Vector2(SPIRAL_RADIUS_X_PX, 0.0)
	var clamped_t: float = clampf(t, 0.0, SERVE_HANDOFF_BEAT)
	if clamped_t <= BREACH_END_BEAT:
		var span_b: float = maxf(0.1, BREACH_END_BEAT)
		var u_b: float = clamped_t / span_b
		return _hermite(start, Vector2.ZERO, rim_entry, _spiral_entry_velocity() * span_b, u_b)
	if clamped_t <= SPIRAL_END_BEAT:
		var span_s: float = maxf(0.01, SPIRAL_END_BEAT - BREACH_END_BEAT)
		var u_s: float = clampf((clamped_t - BREACH_END_BEAT) / span_s, 0.0, 1.0)
		var r_frac: float = 1.0 - 0.65 * u_s - 0.35 * u_s * u_s
		var theta: float = _spiral_total_angle() * (0.045 * u_s + 0.955 * pow(u_s, 1.85))
		return SERVE_CENTER + Vector2(cos(theta) * SPIRAL_RADIUS_X_PX, sin(theta) * SPIRAL_RADIUS_Y_PX) * r_frac
	# Direct leftward release from SERVE_CENTER straight to the live handoff ball heading for the player paddle.
	var u_ret: float = clampf((clamped_t - SPIRAL_END_BEAT) / maxf(0.01, SERVE_HANDOFF_BEAT - SPIRAL_END_BEAT), 0.0, 1.0)
	return SERVE_CENTER.lerp(serve, u_ret)

# Why: dedicated fast-restart entry curve on [RESTART_OPEN_BEAT (6.0) .. BREACH_END_BEAT (8.0)] that joins the exact
# outer vortex position and velocity vector at 8.0, sharing 100% of the downstream river-to-sea vortex and serve.
static func release_restart(t: float, serve: Vector2) -> Vector2:
	if t >= BREACH_END_BEAT:
		return release(t, serve)
	var t0: float = minf(RESTART_OPEN_BEAT, BREACH_END_BEAT - 0.5)
	var span_r: float = maxf(0.1, BREACH_END_BEAT - t0)
	var u_r: float = clampf((t - t0) / span_r, 0.0, 1.0)
	var rim_entry: Vector2 = SERVE_CENTER + Vector2(SPIRAL_RADIUS_X_PX, 0.0)
	return _hermite(Vector2(288.0, 198.0), Vector2(18.0, -42.0), rim_entry, _spiral_entry_velocity() * span_r, u_r)

# Pre-builds court-space trail sampled at PongCore's exact 0.008s interval so live play resumes with zero trail clipping.
static func handoff_trail(serve_screen: Vector2, count: int = HANDOFF_TRAIL_COUNT, beat_sec: float = 0.32786885) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var step_beats: float = TRAIL_STEP_SEC / maxf(0.1, beat_sec)
	for i in range(1, count + 1):
		var pt: Vector2 = release(SERVE_HANDOFF_BEAT - float(i) * step_beats, serve_screen)
		out.append(Vector2(200.0 + (pt.x - 200.0) / PongArenaRenderer.WIDE, pt.y))
	return out

static func draw(b, r: PongArenaRenderer, skin: MapperCheat) -> void:
	var g := r.skin_canvas()
	var is_rst: bool = b.phase == "restart"
	var t: float = b.beat - b.HUNT
	var p: Vector2 = b.cursor
	if not is_rst:
		var caught: float = smoothstep(13.0, 20.5, t)
		if caught < 1.0:
			var alive: float = 1.0 - caught
			# Dissociated double-vision ghost: shows where the player's real hand is pulling while the actual cursor refuses to follow.
			var intent: Vector2 = b.target - p
			if intent.length() > 4.0:
				var ghost: Vector2 = p + intent.limit_length(24.0)
				g.global_alpha = 0.16 * alive
				g.stroke_round_polyline([p, ghost], 0.6, PHOSPHOR_DIM)
				g.disc(ghost.x, ghost.y, 2.2, PHOSPHOR_DIM)
			# Dead clinical lock tick when the player clicks in vain.
			var click_age: float = (b.beat - b.resisted) * 2.4
			if click_age >= 0.0 and click_age < 1.0:
				var ca: float = (1.0 - click_age) * 0.55 * alive
				g.global_alpha = ca
				g.stroke_round_polyline([p + Vector2(-4.0, -4.0), p + Vector2(4.0, 4.0)], 0.9, LOCK_CRIMSON)
				g.stroke_round_polyline([p + Vector2(4.0, -4.0), p + Vector2(-4.0, 4.0)], 0.9, LOCK_CRIMSON)
			g.global_alpha = alive * 0.92
			g.disc(p.x, p.y, 4.6, "#05070a")
			g.disc(p.x, p.y, 3.5, PHOSPHOR_MAIN)
			g.disc(p.x, p.y, 2.2, "#05070a")
			g.disc(p.x, p.y, 1.1, "#e8f2f5")
			g.stroke_round_polyline([p + Vector2(0.0, -6.5), p + Vector2(0.0, -3.5)], 0.85, PHOSPHOR_MAIN)
			g.global_alpha = 1.0
	if not is_rst and t <= 0.0:
		return
	var opening: float = b.beat - b.CLICK
	var serve := SERVE_CENTER
	if opening >= 0.0 and b.fight != null and not b.fight.balls.is_empty():
		var ball: PongBall = b.fight.balls[0]
		serve = Vector2(r.wide_x(ball.x), ball.y)
	var step_beats: float = TRAIL_STEP_SEC / maxf(0.1, b.BEAT)
	var path: Array[Vector2] = []
	for i in range(TRAIL_SAMPLES):
		var ago: float = float(i) * step_beats
		if is_rst:
			path.append(release_restart(maxf(RESTART_OPEN_BEAT, opening - ago), serve))
		else:
			path.append(hunt(maxf(0.0, t - ago), p, b.quiet) if ago > opening else release(opening - ago, serve))
	var head: Vector2 = path[0]
	# Subtle clinical rangefinder lock reticle while the boss cursor captures the player's cursor (zero cartoon tentacles).
	if not is_rst and t > 6.5 and t < 18.0:
		var lock_a: float = 0.28 * sin(PI * clampf((t - 6.5) / 11.5, 0.0, 1.0))
		g.global_alpha = lock_a
		g.stroke_round_polyline([head.lerp(p, 0.18), head.lerp(p, 0.82)], 0.55, LOCK_CRIMSON)
		for corner in [Vector2(-5.0, -5.0), Vector2(5.0, -5.0), Vector2(-5.0, 5.0), Vector2(5.0, 5.0)]:
			var c_pt: Vector2 = p + corner
			g.stroke_round_polyline([c_pt, c_pt - Vector2(corner.x * 0.45, 0.0)], 0.7, LOCK_CRIMSON)
			g.stroke_round_polyline([c_pt, c_pt - Vector2(0.0, corner.y * 0.45)], 0.7, LOCK_CRIMSON)
		g.global_alpha = 1.0
	skin._wide = 1.0
	var squeeze: float = 1.0 if is_rst else (1.0 - 0.34 * maxf(0.0, 1.0 - absf(opening) * 3.6))
	var enter_w: float = smoothstep(RESTART_OPEN_BEAT, RESTART_OPEN_BEAT + 0.35, opening) if is_rst else smoothstep(0.0, 0.55, t)
	Arena.draw_cursor(skin, r.gfx, g, path, null, TRAIL_LEN_PX, skin.CURSOR_W * squeeze * enter_w)
	skin._wide = PongArenaRenderer.WIDE
