extends RefCounted

# --- Configurable kill-condition, slow-guard, and clean-read parameters (single-variable tuning) ---
# Minimum note count for a plain circle rail (no finishing slider) to be eligible for a boss kill.
# Blocks unearned goals on short 2-3 note bursts. Valid range: int >= 3.
const MIN_KILL_NOTES_NO_SLIDER: int = 4
# Minimum note count when finishing with a real/finisher slider (existing slider improves the kill condition).
const MIN_KILL_NOTES_WITH_SLIDER: int = 3
# --- Mode Extra Hybrid Pressure + PRD goal-breakthrough curve (single-variable tuning) ---
# Pressure meter range: [0.0 .. 100.0]. Resets cleanly to 0.0 after every goal or miss.
# Why: replaces old high-base RNG (46-96% on volley #1) with a Sekiro/PRD hybrid:
# fresh boss guard blocks instant 1-shot goals, clean FCs build real pressure by volley quality,
# sloppy 100s/misses let the boss recover, and reaching 100 pressure guarantees a breakthrough.
const EXTRA_MIN_KILL_NOTES_NO_SLIDER: int = 3
const EXTRA_PRESSURE_CALM_FC: float = 24.0      # Pressure added on a clean 300 FC outside Kiai.
const EXTRA_PRESSURE_KIAI_FC: float = 32.0      # Pressure added on a clean 300 FC during Kiai.
const EXTRA_PRESSURE_SLIDER_BONUS: float = 10.0 # Bonus pressure when cleanly finishing on a slider.
const EXTRA_PRESSURE_LONG_BONUS: float = 8.0    # Bonus pressure on long clean volleys (>= EXTRA_LONG_VOLLEY_NOTES).
const EXTRA_LONG_VOLLEY_NOTES: int = 6          # Note threshold for long-volley pressure bonus.
const EXTRA_PRESSURE_SOFT1_GAIN: float = 8.0    # Small pressure gain on a 1-hundred volley (cannot solo-break fresh guard).
const EXTRA_PRESSURE_SOFT2_DECAY: float = 35.0  # Pressure lost on a sloppy 2+ hundreds volley.
const EXTRA_PRESSURE_MIN_FOR_GOAL: float = 35.0 # Below this pressure, goal probability is strictly 0% (forces a real rally).
const EXTRA_PRESSURE_GUARANTEED: float = 100.0  # At or above this pressure, a clean FC is guaranteed to break the guard.
const EXTRA_PRESSURE_CURVE_EXP: float = 1.45    # PRD exponent (>1 keeps early rolls restrained and ramps crisply near 100).
const EXTRA_PRESSURE_FLOOR_PROB: float = 0.14   # Minimum breakthrough probability once pressure crosses MIN_FOR_GOAL.
const EXTRA_SOFT1_GOAL_MULT: float = 0.45       # Probability multiplier on a 1-hundred volley once above MIN_FOR_GOAL.
const EXTRA_SOFT2_GOAL_PROB: float = 0.05       # Tiny breakthrough cap on a sloppy 2+ hundreds volley.
# Extra pot stake added on completed (0-miss) osu! volleys on regular Mode Extra maps (still capped by fight.max_stake() = 10 or 15)
# so scoring ~10 earned Pong goals cleanly clears the 100-PV stage instead of stalling at 2-4 PV early-rally goals.
const EXTRA_CLEAN_VOLLEY_POT_BONUS: int = 5
const EXTRA_SOFT1_VOLLEY_POT_BONUS: int = 3
const EXTRA_SOFT_VOLLEY_POT_BONUS: int = 2
# Average inter-note spacing threshold (in beats) at or above which a rail is classified as "slow"
# and blocked from scoring unearned free goals or farming FC streak pity. Valid range: [0.65 .. 0.90].
const SLOW_KILL_BLOCK_BEAT_FRAC: float = 0.78
# Additional kill probability granted when the player cleanly finishes a rail on an existing/finisher slider (all 300s).
const SLIDER_KILL_BONUS_PROB: float = 0.28
# Minimum shot speed multiplier on a clean slider-finisher kill so the direct corner shot cleanly outruns the boss.
const SLIDER_KILL_SPEED_MULT: float = 1.12
# Vertical margin (px) inside top/bottom walls enforced on direct shots so the ball avoids wall ricochets and keeps the read clean.
const DIRECT_WALL_MARGIN_PX: float = 10.0
# B01 (SR 12) shot speed ceilings & rally-pacing curve:
# Lets fast back-and-forth rallies build stakes over 2-4 exchanges instead of chopping Kiai into 1-shot 2-PV goals.
const B01_SLIDER_KILL_CAP_PX: float = 1180.0
const B01_AWAY_SPEED_CAP_PX: float = 1200.0
const B01_MAX_VY_SLOPE: float = 0.72
const B01_MIN_RALLY_FOR_KILL: int = 3
const B01_GIVE_BASE: float = 0.16
const B01_GIVE_STEP: float = 0.26
const B01_SLIDER_KILL_BONUS: float = 0.18

static func tangent(slide: Dictionary, trips: int) -> Vector2:
	var points: Array = slide.P
	var tip: Array = points[-1] if trips % 2 else points[0]
	var prev: Array = points[-2] if trips % 2 else points[1]
	return Vector2(tip[0] - prev[0], tip[1] - prev[1]).normalized()

# The offset starts tangent to the slider and fades to zero displacement and
# velocity before contact. PongCore integrates the next step after this one.
static func offset(t: float, flow: Dictionary) -> float:
	var u := minf(1.0, t / flow.duration)
	return t * pow(1.0 - u, 3) * (1.0 + flow.slope * u)

static func launch(b: PongBall, slide: Dictionary, trips: int, speed: float, remainder: float, dt: float) -> void:
	var goal := Vector2(b.vx, b.vy)
	var air: float = ((376.0 if goal.x > 0 else 24.0) - b.x) / goal.x
	var initial := tangent(slide, trips) * speed
	b.x += goal.x * remainder
	b.y += goal.y * remainder
	if initial.x * goal.x <= 0 or air <= 2.0 * dt:
		return
	# Bound the correction so even a short feed keeps moving towards the paddle.
	initial.x = signf(goal.x) * minf(absf(initial.x), 4.0 * absf(goal.x))
	var duration := minf(0.14, air * 0.75)
	var delta := initial - goal
	# Ease acceleration at both ends unless braking hard on a short return.
	var slope := 3.0 if absf(initial.x) <= 2.5 * absf(goal.x) else 0.0
	b.meta.exit_flow = {"goal": goal, "delta": delta, "time": remainder, "duration": duration, "slope": slope}
	var shift := delta * offset(remainder, b.meta.exit_flow)
	b.x += shift.x
	b.y += shift.y
	advance(b, dt)

static func advance(b: PongBall, dt: float) -> void:
	var flow: Dictionary = b.meta.exit_flow
	var t: float = flow.time
	if b.paddle_side != -1 or b.vx * flow.goal.x <= 0:
		b.meta.erase("exit_flow")
		return
	var diff := offset(t + dt, flow) - offset(t, flow)
	var v: Vector2 = flow.goal + flow.delta * (diff / dt)
	b.vx = v.x
	b.vy = v.y
	flow.time += dt
	if t >= flow.duration:
		b.meta.erase("exit_flow")

static func extra_goal_prob(pressure: float, soft: int) -> float:
	if soft >= 2:
		return EXTRA_SOFT2_GOAL_PROB if pressure >= EXTRA_PRESSURE_MIN_FOR_GOAL else 0.0
	if pressure < EXTRA_PRESSURE_MIN_FOR_GOAL:
		return 0.0
	if pressure >= EXTRA_PRESSURE_GUARANTEED:
		return 1.0 if soft == 0 else minf(0.55, EXTRA_SOFT1_GOAL_MULT)
	var span: float = maxf(1.0, EXTRA_PRESSURE_GUARANTEED - EXTRA_PRESSURE_MIN_FOR_GOAL)
	var u: float = clampf((pressure - EXTRA_PRESSURE_MIN_FOR_GOAL) / span, 0.0, 1.0)
	var p: float = EXTRA_PRESSURE_FLOOR_PROB + (1.0 - EXTRA_PRESSURE_FLOOR_PROB) * pow(u, EXTRA_PRESSURE_CURVE_EXP)
	return p if soft == 0 else (p * EXTRA_SOFT1_GOAL_MULT)

static func release(engine, s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	var q: Dictionary = b.meta["mapper_rail"]
	s.rally += 1
	engine.turns += 1
	var is_clean: bool = bool(q["clean"])
	var is_slow_1_1: bool = bool(q.get("slow_1_1", false))
	b.meta.erase("mapper_rail")
	if engine.behavior.on_release(s, b, q):
		return
	b.vy = (1.0 if s.rng.next_int(2) != 0 else -1.0) * (40.0 + float(s.rng.next_int(150)))
	var soft: int = mini(int(q.get("soft", 0)), engine.HUNDREDS.size())
	if is_clean and engine.get_gear() < 2:
		engine.osu["gear"] = engine.get_gear() + 1
		var g_now: int = engine.get_gear()
		s.emit_word("A FOND !" if g_now > 1 else "PLUS VITE !", "#ff7a3d" if g_now > 1 else ArcadeGfx.P["sun"], 3.0, 96.0)
	if s.extra_rush and is_clean:
		if not engine.s20.is_empty():
			engine.lazer_hp_add(s, float(engine.S20Health.s20_preset()["pong_fc"]), false) # S20 emotional elevator FC series bonus
		elif engine.s20.is_empty() and not s._lazer_pong():
			var fc_heal: float = float(B01Hp.preset()["hp_fc"]) if s.b01_mode else 10.0
			s.extra_hp_delta(fc_heal, false) # Mode Extra / b01 FC series bonus
	var has_slider: bool = r.has("slide") or r.has("out") or q.has("finisher")
	var note_count: int = q.R.size()
	var avg_gap: float = (float(q.R[-1]["T"]) - float(q.R[0]["T"])) / float(maxi(1, note_count - 1)) if note_count >= 2 else engine.B
	var is_slow_cadence: bool = is_slow_1_1 or avg_gap >= engine.B * SLOW_KILL_BLOCK_BEAT_FRAC
	var is_extra_reg: bool = s.extra_rush and engine.s20.is_empty() and not s.b01_mode
	if is_extra_reg:
		var v_pot: int = EXTRA_CLEAN_VOLLEY_POT_BONUS if is_clean else (EXTRA_SOFT1_VOLLEY_POT_BONUS if soft == 1 else EXTRA_SOFT_VOLLEY_POT_BONUS)
		s.pot.append(v_pot)
	var min_no_slider: int = EXTRA_MIN_KILL_NOTES_NO_SLIDER if is_extra_reg else MIN_KILL_NOTES_NO_SLIDER
	var min_notes_need: int = MIN_KILL_NOTES_WITH_SLIDER if has_slider else min_no_slider
	# Why: slow 1/1 patterns and tiny 2-3 note circle rails must NEVER score unearned free goals;
	# an existing/finisher slider upgrades the player's kill condition when hit cleanly on real pace.
	var eligible_kill: bool = engine.s20.is_empty() and not is_slow_cadence and note_count >= min_notes_need
	var is_finisher_slider: bool = bool(q.get("finisher", false))
	if q.get("block", false) and not (is_finisher_slider and is_clean and soft == 0 and eligible_kill):
		engine.PlayerReverses.feed(engine, s, b, q.get("T1", r.T))
		return
	var in_kiai_rel: bool = engine.is_kiai_song(engine.turn_time(engine.clock_time(s)) - engine.LAG)
	var rel_pace: float = clampf(engine._dyn_pace, 0.92, 1.20) if not in_kiai_rel else clampf(engine._dyn_pace, 1.05, 1.20)
	b.vx = (engine.rush(s) if is_clean else engine.top_speed(s)) * rel_pace
	# Set the pace before away() tests the defender's actual reach.
	if is_clean and q.has("return_speed"):
		b.vx = maxf(b.vx, q.return_speed)
	if has_slider and is_clean and soft == 0 and eligible_kill:
		var slider_cap: float = B01_SLIDER_KILL_CAP_PX if s.b01_mode else 980.0
		b.vx = minf(slider_cap, b.vx * SLIDER_KILL_SPEED_MULT)
	if r.has("out"): # the way of the slider he just tapped
		b.vy = tan(float(r["out"])) * b.vx * PongArenaRenderer.WIDE
	# Stage 20 final boss is untouchable in Pong (0% beaten).
	# Slow patterns and 2-3 note easy bursts never beat the boss and never farm FC streak pity.
	# Clean slider finishers meaningfully boost the player's kill condition.
	var is_pack_rel: bool = engine.s20.is_empty() and engine.behavior.pack_rules
	var beaten: bool = false
	var full_attack: bool = eligible_kill
	if engine.s20.is_empty():
		if not eligible_kill:
			beaten = false
		elif soft == 0:
			var streak: int = int(engine.osu.get("fc_streak", 0))
			if s.b01_mode:
				# Why: prevent constant 1-exchange 2-PV goals from interrupting Kiai drops; let high-speed rallies
				# build stakes over 2-4 exchanges so each breakthrough hits hard and Kiai keeps continuous flow.
				if s.rally < B01_MIN_RALLY_FOR_KILL and streak == 0:
					beaten = false
				else:
					var b01_p: float = minf(0.92, B01_GIVE_BASE + B01_GIVE_STEP * float(streak) + (B01_SLIDER_KILL_BONUS if has_slider else 0.0))
					beaten = s.rng.next() < b01_p
				engine.osu["fc_streak"] = 0 if beaten else (streak + 1)
			elif is_extra_reg:
				# Hybrid Pressure + PRD: build guard pressure from volley quality (calm/Kiai, slider, length),
				# roll PRD curve (0% below threshold, 100% guaranteed at 100), and reset hard to 0 after every goal.
				var pressure: float = float(engine.osu.get("goal_pressure", 0.0))
				var gain: float = EXTRA_PRESSURE_KIAI_FC if in_kiai_rel else EXTRA_PRESSURE_CALM_FC
				if has_slider:
					gain += EXTRA_PRESSURE_SLIDER_BONUS
				if note_count >= EXTRA_LONG_VOLLEY_NOTES:
					gain += EXTRA_PRESSURE_LONG_BONUS
				pressure = minf(EXTRA_PRESSURE_GUARANTEED, pressure + gain)
				var extra_p: float = extra_goal_prob(pressure, 0)
				beaten = extra_p >= 1.0 or (extra_p > 0.0 and s.rng.next() < extra_p)
				if beaten:
					engine.osu["goal_pressure"] = 0.0
					engine.osu["fc_streak"] = 0
				else:
					engine.osu["goal_pressure"] = pressure
					engine.osu["fc_streak"] = streak + 1
			else:
				var give_p: float
				if is_pack_rel:
					if in_kiai_rel:
						give_p = minf(0.92, 0.50 + 0.14 * float(streak))
					else:
						give_p = minf(0.86, 0.34 + 0.12 * float(streak))
				else:
					give_p = minf(0.85, engine.GIVE_KIAI_BASE + engine.GIVE_KIAI_STEP * float(streak)) if in_kiai_rel else minf(0.65, engine.GIVE_CALM_BASE + engine.GIVE_CALM_STEP * float(streak))
				if has_slider:
					give_p = minf(0.96, give_p + SLIDER_KILL_BONUS_PROB)
				beaten = s.rng.next() < give_p
				engine.osu["fc_streak"] = 0 if beaten else (streak + 1)
		else:
			if is_extra_reg:
				var pressure_s: float = float(engine.osu.get("goal_pressure", 0.0))
				if soft == 1:
					pressure_s = minf(EXTRA_PRESSURE_GUARANTEED, pressure_s + EXTRA_PRESSURE_SOFT1_GAIN)
				else:
					pressure_s = maxf(0.0, pressure_s - EXTRA_PRESSURE_SOFT2_DECAY)
				var h_prob: float = extra_goal_prob(pressure_s, soft)
				beaten = h_prob > 0.0 and s.rng.next() < h_prob
				if beaten:
					engine.osu["goal_pressure"] = 0.0
					engine.osu["fc_streak"] = 0
				else:
					engine.osu["goal_pressure"] = pressure_s
					if soft >= 2:
						engine.osu["fc_streak"] = 0
						engine.osu["punish"] = true
			else:
				engine.osu["fc_streak"] = 0
				beaten = s.rng.next() < engine.HUNDREDS[soft - 1]
	# If a Predict-mode finisher slider rolled a non-kill return, hand back cleanly through Predict feed.
	if q.get("block", false) and not beaten:
		engine.PlayerReverses.feed(engine, s, b, q.get("T1", r.T))
		return
	if not is_clean or (beaten and full_attack):
		b.meta.erase("legs")
	if engine.s20.is_empty():
		away(engine, s, b, soft, r.has("out") or has_slider, beaten, full_attack)
	else:
		engine.S20.release(b,q,s)
	b.meta["mapper_sync"] = true
	b.has_miss = true
	b.miss = 0.0
	if beaten:
		var at: float = PaddleBrain.landing(b, s.TOP, s.BOTTOM)
		if short(engine, s, b) >= s.half(1) + 8.0:
			# Intentional (owner, 2026-12-27): ANY beaten Full Combo (0..3 hundreds) genuinely outruns her into a far corner;
			# tiny 0.5 px miss marker preserves beaten checks while she sprints 100% full speed straight at the ball.
			b.miss = signf((s.them if absf(s.them - at) > 30.0 else 146.0) - at + 0.01) * 0.5
		elif full_attack: # Emergency fallback on a full attack against a giant paddle.
			b.miss = signf((s.them if absf(s.them - at) > 30.0 else 146.0) - at + 0.01) * (s.half(1) + 14.0)
	elif not is_clean: # Intentional (owner, 2026-12-26): never on a perfect series, or his paddle sticks to a ball that was sent far from it
		b.meta["mapper_easy"] = true
	if is_clean:
		b.fire = 1

# Where the ball of a Full Combo (0 misses) goes:
# - Always prefers DIRECT no-wall trajectories (staying strictly within [top_y + margin, low_y - margin])
#   so the read stays crystal clear with zero messy wall ricochets.
# - Winning roll: fires into the farthest open direct corner fast enough to genuinely outrun the boss paddle.
# - Non-winning roll: sends to a readable direct lane the boss can genuinely save.
static func _is_direct_shot(s: OverdriveFight, b: PongBall, vy: float) -> bool:
	var air: float = maxf(0.05, (376.0 - b.x) / maxf(1.0, b.vx))
	var land_y: float = b.y + vy * air
	return land_y >= s.top_y + DIRECT_WALL_MARGIN_PX and land_y <= s.low_y - DIRECT_WALL_MARGIN_PX

static func away(engine, s: OverdriveFight, b: PongBall, soft: int, slid: bool, beaten: bool, full_attack: bool) -> void:
	var must: bool = soft == 0 and not beaten
	var way: float = signf(b.vy)
	var least: float = s.half(1) + 12.0
	if beaten:
		if slid and _is_direct_shot(s, b, b.vy) and absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them) >= 95.0 and short(engine, s, b) >= s.half(1) + 8.0:
			return
		var base_vx: float = maxf(b.vx, engine.rush(s) * 0.94) if full_attack else b.vx
		var min_short: float = s.half(1) + 8.0
		var max_short: float = s.half(1) + 42.0
		var best_fb_vx: float = base_vx
		var best_fb_vy: float = b.vy
		var best_fb_sc: float = -1e9
		# Scale up only as much as needed so a direct corner shot ALWAYS genuinely outruns the boss without hitting walls.
		var away_cap: float = B01_AWAY_SPEED_CAP_PX if s.b01_mode else 1060.0
		for mul in ([1.0, 1.14, 1.30, 1.48, 1.68] if full_attack else [1.0]):
			b.vx = minf(away_cap, base_vx * float(mul))
			var air_m: float = maxf(0.05, (376.0 - b.x) / maxf(1.0, b.vx))
			var lo_vy: float = (s.top_y + DIRECT_WALL_MARGIN_PX - b.y) / air_m
			var hi_vy: float = (s.low_y - DIRECT_WALL_MARGIN_PX - b.y) / air_m
			if s.b01_mode:
				var max_vy: float = b.vx * B01_MAX_VY_SLOPE
				lo_vy = maxf(lo_vy, -max_vy)
				hi_vy = minf(hi_vy, max_vy)
			var sweet_direct: Array[Vector3] = [] # [d, vy, short] — strictly zero wall bounce
			var outrun_direct: Array[Vector3] = []
			for step_i in range(25):
				var vy: float = lerpf(lo_vy, hi_vy, float(step_i) / 24.0)
				if absf(vy) < 12.0:
					continue
				b.vy = vy
				var d: float = absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them)
				if d < least:
					continue
				var sh: float = short(engine, s, b)
				if sh > best_fb_sc:
					best_fb_sc = sh
					best_fb_vx = b.vx
					best_fb_vy = vy
				if sh >= min_short:
					outrun_direct.append(Vector3(d, vy, sh))
					if sh <= max_short and d >= 75.0:
						sweet_direct.append(Vector3(d, vy, sh))
			var pool: Array[Vector3] = sweet_direct if not sweet_direct.is_empty() else outrun_direct
			if not pool.is_empty():
				var max_d: float = pool.reduce(func(m: float, e: Vector3) -> float: return maxf(m, e.x), 0.0)
				var hard: Array[Vector3] = pool.filter(func(e: Vector3) -> bool: return e.x >= maxf(least, max_d * 0.85))
				b.vy = hard[s.rng.next_int(hard.size())].y
				return
		b.vx = best_fb_vx
		b.vy = best_fb_vy
		return
	if slid and _is_direct_shot(s, b, b.vy) and absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them) >= (60.0 if soft == 0 else least) and (not must or gets_there(engine, s, b)):
		return
	var found: Array[Vector2] = [] # distance, vy
	var fair: Array[Vector2] = [] # direct shots the boss can genuinely reach
	var air_r: float = maxf(0.05, (376.0 - b.x) / maxf(1.0, b.vx))
	var lo_r: float = (s.top_y + DIRECT_WALL_MARGIN_PX - b.y) / air_r
	var hi_r: float = (s.low_y - DIRECT_WALL_MARGIN_PX - b.y) / air_r
	for wider in range(2):
		for step_i in range(25):
			var vy: float = lerpf(lo_r, hi_r, float(step_i) / 24.0)
			if absf(vy) < 12.0 or (slid and wider == 0 and vy * way < 0.0):
				continue
			b.vy = vy
			var d: float = absf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them)
			found.append(Vector2(d, vy))
			if must and d >= least and gets_there(engine, s, b):
				fair.append(found[-1])
		if found.any(func(e: Vector2) -> bool: return e.x >= least) and (not must or not fair.is_empty()):
			break
	var lost: bool = must and fair.is_empty()
	if not fair.is_empty():
		found = fair
	var most: float = found.reduce(func(m: float, e: Vector2) -> float: return maxf(m, e.x), 0.0)
	least = minf(least, most)
	var want: float = least if lost else (most if soft == 0 else maxf(least, minf(most, engine.AWAY[soft - 1])))
	var good: Array[Vector2] = found.filter(func(e: Vector2) -> bool: return e.x >= maxf(least, want * 0.85) and e.x <= want * 1.15)
	if good.is_empty():
		var eligible: Array[Vector2] = found.filter(func(e: Vector2) -> bool: return e.x >= least)
		if eligible.is_empty():
			eligible = found
		eligible.sort_custom(func(e: Vector2, o: Vector2) -> bool: return absf(e.x - want) < absf(o.x - want))
		good = [eligible[0]]
	b.vy = good[s.rng.next_int(good.size())].y

# Her own BPM-scaled movement (`move_ai`), played ahead: is her paddle on the ball when it arrives?
static func gets_there(engine, s: OverdriveFight, b: PongBall) -> bool:
	return short(engine, s, b) < s.half(1) - 3.0

static func short(engine, s: OverdriveFight, b: PongBall) -> float:
	return engine.behavior.brain.short(s, b)
