extends RefCounted

# Per-map calibration. Run speed follows the map tempo. Acceleration handles short
# gaps, and follow controls how far the paddle commits to each successive jump.
var speed_scale: float
var acceleration: float
var follow: float

func _init(info: Dictionary, speed: float, accel: float, tracking: float) -> void:
	var tempo := clampf(0.296237780191567 * float(info.get("pace", 1.0)) / float(info.beat), 0.88, 1.12)
	speed_scale = speed * tempo
	acceleration = accel * tempo
	follow = tracking

func run_speed(s: OverdriveFight) -> float:
	return (s.lag_speed() if s.lag > 0.0 else clampf(s.bot + s.lead() * 14.0, 190.0, s.cap)) * speed_scale

func move_ai(engine, s: OverdriveFight, dt: float, top: float, bottom: float) -> void:
	s.eye = PaddleBrain.pick(s, top, bottom, speed_scale)
	if s.eye != null and not s.eye.has_miss:
		if s.eye.meta.has("mapper_rail"):
			s.eye.miss = 0.0
			s.eye.has_miss = true
		else:
			PaddleBrain.aim(s, s.eye)
			s.eye.miss = clampf(s.eye.miss, -s.half(1) * 0.85, s.half(1) * 0.85)
	var pad_h: float = s.half(1)
	var lo_pad: float = top + pad_h
	var hi_pad: float = bottom - pad_h
	var base_v: float = run_speed(s)
	var accel: float = acceleration
	var goal: float = 146.0

	# No incoming ball: hold intentional position (behind her active osu! attack lane, or shadowing the player).
	if s.eye == null:
		var watch: PongBall = null
		for b in s.balls:
			if b.meta.has("mapper_path"):
				var mp: Dictionary = b.meta["mapper_path"]
				var atk_y: float = float(mp["P"][-1][1]) if mp.has("P") and not (mp["P"] as Array).is_empty() else b.y
				goal = clampf(lerpf(146.0, atk_y, 0.55), lo_pad + 10.0, hi_pad - 10.0)
				watch = b
				break
			if watch == null or b.x < watch.x:
				watch = b
		if watch != null and not watch.meta.has("mapper_path"):
			goal = clampf(lerpf(146.0, watch.y, 0.42), lo_pad + 10.0, hi_pad - 10.0)
		var idle_v: float = base_v * (0.76 if watch != null and watch.meta.has("mapper_path") else 0.70)
		var want_i: float = clampf((goal - s.them) * 5.8, -idle_v, idle_v)
		s.speed += clampf(want_i - s.speed, -accel * 0.75 * dt, accel * 0.75 * dt)
		s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)
		return

	var b: PongBall = s.eye
	var top_v: float = base_v * PaddleBrain.legs(b)

	if b.meta.has("mapper_rail"):
		track(engine, s, b, dt, lo_pad, hi_pad, top_v)
		return
	defend(s, b, dt, top, bottom, top_v)

func track(engine, s: OverdriveFight, b: PongBall, dt: float, lo_pad: float, hi_pad: float, top_v: float) -> void:
	var notes: Array = b.meta.mapper_rail.R
	var target := b.y
	if notes.size() >= 2 and not engine.osu.is_empty():
		var c: float = engine.clock_time(s)
		for k in range(1, notes.size()):
			if c < notes[k-1].T:
				break
			target = lerpf(float(notes[k-1].y), b.y, follow)
			if c < notes[k].T:
				break
	var want := clampf((clampf(target, lo_pad, hi_pad) - s.them) * 8.5, -top_v * 0.92, top_v * 0.92)
	s.speed = move_toward(s.speed, want, acceleration * dt)
	s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)

func defend(s: OverdriveFight, b: PongBall, dt: float, top: float, bottom: float, top_v: float) -> void:
	var pad_h := s.half(1)
	var lo_pad := top + pad_h
	var hi_pad := bottom - pad_h
	var land := PaddleBrain.landing(b, top, bottom)
	var time_left := maxf(0.001, (382.0 - b.x) / maxf(1.0, b.vx))
	var goal: float
	var gain := 9.0
	var accel := acceleration
	var miss_off: float = b.miss * clampf(pad_h / 18.0, 1.0, 1.4) * 0.9
	var mapped_shot: bool = bool(b.meta.get("mapper_sync", false))
	var outrun_fc: bool = mapped_shot and absf(b.miss) > 0.01 and absf(b.miss) < 2.0
	var intended_miss: bool = absf(miss_off) >= pad_h + 4.0

	if outrun_fc:
		# Beaten Full Combo: sprint 100% full speed straight at the ball — physically outrun in the corner.
		goal = clampf(land, lo_pad, hi_pad)
	elif intended_miss:
		# Rare fallback miss: lean wrong at first, then dive late once too late to touch (never freeze beside ball).
		var wrong_y: float = clampf(land + miss_off * 1.15, lo_pad, hi_pad)
		var dist_to_edge: float = maxf(0.0, absf(land - s.them) - (pad_h + 6.0))
		if dist_to_edge > maxf(top_v, absf(s.speed)) * time_left + 8.0:
			goal = clampf(land, lo_pad, hi_pad)
		else:
			goal = wrong_y
			top_v *= 0.80
			gain = 5.0
	else:
		# Catchable ball (saved FC, missed-combo return, or calm break): read wall bounces and clutch-dive to save.
		var raw_y: float = b.y + b.vy * time_left
		var will_bounce: bool = raw_y < top + 4.0 or raw_y > bottom - 4.0
		var cut_dir: float = -1.0 if s.me < land else 1.0
		var cut_safe: float = clampf(miss_off + cut_dir * 6.0, -(pad_h - 4.0), pad_h - 4.0)
		var strike_off: float = cut_safe if absf(miss_off) < pad_h - 2.0 else miss_off
		var true_goal: float = clampf(land + (strike_off if time_left < 0.2 else miss_off), lo_pad, hi_pad)
		var dist_need: float = absf(true_goal - s.them)
		var need_t: float = dist_need / maxf(120.0, top_v * 0.86) + 0.065

		if time_left <= need_t + 0.05:
			goal = true_goal
			if dist_need > 32.0 and time_left < need_t + 0.03:
				top_v *= 1.24
				accel = acceleration * (3800.0 / 2200.0)
				gain = 12.0
		elif will_bounce and b.x < 255.0:
			var wall_y: float = (top + 12.0) if raw_y < top + 4.0 else (bottom - 12.0)
			goal = clampf(lerpf(b.y, wall_y, 0.55), lo_pad, hi_pad)
			top_v *= 0.85
		else:
			goal = true_goal
			if dist_need < 24.0:
				top_v *= 0.80

	var want: float = clampf((goal - s.them) * gain, -top_v, top_v)
	s.speed += clampf(want - s.speed, -accel * dt, accel * dt)
	s.them = clampf(s.them + s.speed * dt, lo_pad, hi_pad)

func short(s: OverdriveFight, b: PongBall) -> float:
	var land: float = PaddleBrain.landing(b, s.TOP, s.BOTTOM)
	var pad := s.half(1)
	var to: float = clampf(land, s.TOP + pad, s.BOTTOM - pad)
	var top_v: float = run_speed(s) * PaddleBrain.legs(b)
	var accel: float = acceleration
	var at: float = s.them
	var v: float = s.speed
	var dt := FixedSteps.STEP
	for i in range(ceili(maxf(0.0, 382.0 - b.x) / maxf(1.0, b.vx) / dt)):
		v += clampf(clampf((to - at) * 9.0, -top_v, top_v) - v, -accel * dt, accel * dt)
		at = clampf(at + v * dt, s.TOP + pad, s.BOTTOM - pad)
	return absf(land - at)
