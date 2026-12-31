extends RefCounted

const Playback = preload("path_playback.gd")

const POP_LIFETIME_SEC: float = 0.7
const CLOCK_JUMP_SEC: float = 0.5
const PACE_RESPONSE_PER_SEC: float = 3.2
const CHILL_RESPONSE_PER_SEC: float = 8.0
const FLIGHT_RESPONSE_PER_SEC: float = 12.0
const MAX_FLIGHT_PX_PER_SEC: float = 720.0
const EASY_TRACK_START_PX: float = 300.0
const EASY_TRACK_PX_PER_SEC: float = 420.0
const DROP_LOOKAHEAD_SEC: float = 0.25
const MIN_PACE_RATIO: float = 0.90
const MAX_PACE_RATIO: float = 1.20
const MIN_RETRY_BOUNCES: int = 2
const REVERSE_RETRY_CHANCE: float = 0.35

static func step(engine: MapperCheat, s: OverdriveFight, dt: float) -> void:
	engine.osu["t"] = float(engine.osu["t"]) + dt
	_age_pops(engine.osu["pops"], dt)
	var c: float = engine.clock_time(s)
	engine.behavior.tick(engine, s, c, dt)
	var chill_now: bool = MapperCheat.Rhythm.is_chill(engine, c)
	if not chill_now:
		engine.osu["chill_pot_hits"] = 0
	engine._dyn_pace = lerpf(engine._dyn_pace, engine._cached_pace_target(c), 1.0 - exp(-dt * PACE_RESPONSE_PER_SEC))
	_check_clock(engine, s, c)
	for b in s.balls:
		_step_ball(engine, s, b, c, dt, chill_now)

static func _age_pops(pops: Array, dt: float) -> void:
	var write_index: int = 0
	for p in pops:
		p["a"] = float(p["a"]) + dt
		if float(p["a"]) < POP_LIFETIME_SEC:
			pops[write_index] = p
			write_index += 1
	if write_index < pops.size():
		pops.resize(write_index)

# Restore launch velocities before discarding paths invalidated by a clock jump.
static func _check_clock(engine: MapperCheat, s: OverdriveFight, c: float) -> void:
	var jump: bool = bool(engine.osu["has_last"]) and absf(c - float(engine.osu["last"])) > CLOCK_JUMP_SEC
	engine.osu["last"] = c
	engine.osu["has_last"] = true
	if jump:
		for ball in s.balls:
			var path: Variant = ball.meta.get("mapper_path", null)
			if path is Dictionary:
				ball.vx = float(path["vx"])
				ball.vy = float(path["vy"])
			ball.meta.erase("mapper_path")
			ball.meta.erase("exit_flow")
			ball.meta.erase("mapper_rail")

static func _step_ball(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, chill_now: bool) -> void:
	if b.meta.has("exit_flow"):
		MapperCheat.Returns.advance(b, dt)
	if bool(b.meta.get("mapper_easy", false)):
		if b.vx < 0.0:
			b.meta["mapper_easy"] = false
		elif b.x > EASY_TRACK_START_PX:
			s.them += clampf(PaddleBrain.landing(b, s.TOP, s.BOTTOM) - s.them, -EASY_TRACK_PX_PER_SEC * dt, EASY_TRACK_PX_PER_SEC * dt)
	if b.vx < 0.0:
		b.meta.erase("legs")
	var way: int = 1 if b.vx > 0.0 else (-1 if b.vx < 0.0 else 0)
	var prev_way: int = int(b.meta.get("mapper_way", 0))
	if prev_way != way:
		b.meta["mapper_sync"] = false
	var has_path: bool = b.meta.has("mapper_path")
	var has_rail: bool = b.meta.has("mapper_rail")
	if not bool(b.meta.get("mapper_sync", false)) and not has_path and not has_rail and s.ai_id == "mapper":
		_steer(engine, s, b, c, dt, way, chill_now)
	if prev_way != way:
		b.meta.erase("mapper_rail")
		b.meta.erase("mapper_path")
		if b.paddle_side == (0 if way > 0 else 1):
			b.meta["mapper_way"] = way
			var special: Variant = engine.behavior.on_bounce(engine, s, b, c, way > 0)
			var reserved := engine.behavior.reserve_window(engine.turn_time(c) - MapperCheat.LAG, engine.turn_time(c) - MapperCheat.LAG)
			if special == null and reserved:
				engine.behavior.pace(engine, s, b, c, dt)
				return
			if way < 0:
				_boss_bounce(engine, s, b, c, special, chill_now)
			else:
				_player_bounce(engine, s, b, c, special, chill_now)
	Playback.advance(engine, s, b, c, dt)
	if not b.meta.has("mapper_rail") and not b.meta.has("mapper_path"):
		engine.behavior.pace(engine, s, b, c, dt)

static func _steer(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, way: int, chill_now: bool) -> void:
	if chill_now:
		var soft_v: float = engine._steer_drop(b, c, way, MapperCheat.SLOW * MapperCheat.CHILL_SPEED_MULT, true)
		b.vx = lerpf(b.vx, float(way) * soft_v, 1.0 - exp(-dt * CHILL_RESPONSE_PER_SEC))
		b.fire = 0
	else:
		var base_v: float = engine.tempo(s, absf(b.vx), 1 if (way > 0 and b.fire != 0) else 0) * clampf(engine._dyn_pace, MIN_PACE_RATIO, MAX_PACE_RATIO)
		var steered_v: float = engine._steer_drop(b, c, way, base_v, false)
		var speed := clampf(steered_v, MapperCheat.SLOW * MapperCheat.NEUTRAL_FLIGHT_MIN_MULT, MAX_FLIGHT_PX_PER_SEC)
		b.vx = lerpf(b.vx, float(way) * speed, 1.0 - exp(-dt * FLIGHT_RESPONSE_PER_SEC))

# Preserve chart priority and the order of random draws across fallbacks.
static func _boss_bounce(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, special: Variant, chill_now: bool) -> void:
	engine.osu["wave_now"] = (engine.behavior.wave_enabled and engine.osu.get("kind", "") != "wave"
			and not engine.calm(c + DROP_LOOKAHEAD_SEC) and s.rng.next_int(MapperCheat.WAVE_ONE_IN) == 0)
	var path: Variant = special
	if not s.b01_mode:
		if path == null and engine.only.is_empty() and not bool(engine.osu["wave_now"]):
			path = engine._phrase(s, b, c)
		if engine.s20.is_empty():
			if path == null:
				path = engine._curve(s, b, c, false)
			if path == null:
				path = engine._burst(s, b, c)
			if path == null and not MapperCheat.Rhythm.is_chill(engine, c + DROP_LOOKAHEAD_SEC):
				path = engine._plain(s, b, c)
	if path != null:
		if special == null and engine.behavior.pack_rules and engine.s20.is_empty() and engine.force == null and engine.only.is_empty() and s.is_osu_predict():
			path = MapperCheat.Attacks.vary_pair(engine, s, b, c, path)
		b.meta["mapper_path"] = path
		MapperCheat.Attacks.lands(engine, path)
		engine.osu["chill_pot_hits"] = 0
	elif chill_now:
		b.fire = 0
		b.vx = -MapperCheat.SLOW * MapperCheat.CHILL_SPEED_MULT
		b.vy = clampf((146.0 - b.y) * 0.7 + clampf(b.vy, -80.0, 80.0) * 0.4, -MapperCheat.CHILL_BOSS_MAX_VY_PX, MapperCheat.CHILL_BOSS_MAX_VY_PX)
		engine._throttle_chill_pot(s)

static func _choose_reverse(engine: MapperCheat, s: OverdriveFight) -> bool:
	if engine.force != null:
		return engine.force is bool and engine.force == true
	var rev_prob: float = MapperCheat.EXTRA_REVERSE_PROB if (s.extra_rush and engine.s20.is_empty() and not s.b01_mode) else MapperCheat.REVERSE[engine.heat]
	return (int(engine.osu["since"]) > MapperCheat.REST - engine.heat
			and s.rng.next() < rev_prob)

static func _player_bounce(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, special: Variant, chill_now: bool) -> void:
	engine.osu["since"] = int(engine.osu.get("since", 0)) + 1
	var direct := b.meta.erase("direct_rail")
	if special != null:
		b.meta["mapper_rail"] = special
	if (not b.meta.has("mapper_rail") and engine.s20.is_empty() and not s.b01_mode
			and not direct and _choose_reverse(engine, s)):
		var reverse_path: Variant = engine._curve(s, b, c, true)
		if reverse_path != null:
			b.meta["mapper_path"] = reverse_path
			engine.osu["since"] = 0
	if b.meta.has("mapper_path") or b.meta.has("mapper_rail") or s.b01_mode:
		engine.osu["chill_pot_hits"] = 0
		return
	var rail: Variant = engine._rail(s, b, c)
	if rail != null and engine.force == null and engine.s20.is_empty() and engine.behavior.pack_rules and not chill_now and s.is_osu_predict():
		var replacement = MapperCheat.PlayerReverses.plan(engine, s, b, rail)
		if replacement != null:
			b.meta.erase("legs")
			b.meta["mapper_path"] = replacement
			engine.osu["since"] = 0
			engine.osu["chill_pot_hits"] = 0
	if engine.s20.is_empty() and engine.force == null and int(engine.osu["since"]) >= MIN_RETRY_BOUNCES and not chill_now and rail == null:
		if s.rng.next() < REVERSE_RETRY_CHANCE:
			var fallback: Variant = engine._curve(s, b, c, true)
			if fallback != null:
				b.meta["mapper_path"] = fallback
				engine.osu["since"] = 0
	if rail != null and not b.meta.has("mapper_path"):
		b.meta["mapper_rail"] = rail
		engine.osu["chill_pot_hits"] = 0
	elif not b.meta.has("mapper_path") and chill_now:
		b.fire = 0
		b.vx = MapperCheat.SLOW * MapperCheat.CHILL_SPEED_MULT
		b.vy = clampf(b.vy, -MapperCheat.CHILL_PLAYER_MAX_VY_PX, MapperCheat.CHILL_PLAYER_MAX_VY_PX)
		b.meta["mapper_easy"] = true
		engine._throttle_chill_pot(s)
