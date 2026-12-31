extends RefCounted

const Geometry = preload("path_geometry.gd")

const HEAD_VOLUME_PERCENT: int = 85
const REPEAT_VOLUME_PERCENT: int = 90
const TELL_GROWTH_THRESHOLD: float = 0.4

static func advance(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float) -> void:
	# Snapshot both before judgement can release either path.
	var p_val: Variant = b.meta.get("mapper_path", null)
	var q_val: Variant = b.meta.get("mapper_rail", null)
	if p_val is Dictionary or q_val is Dictionary:
		s.active_cheats["mapper"] = maxf(float(s.active_cheats.get("mapper", 0.0)), 0.3)
	if p_val is Dictionary:
		_path(engine, s, b, c, dt, p_val)
	if q_val is Dictionary:
		_rail_motion(engine, s, b, c, dt, q_val)

static func _path(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, p: Dictionary) -> void:
	p["age"] = float(p["age"]) + dt
	var pt: float = float(p["T0"]) - c
	var smooth: bool = engine.force == null and engine.s20.is_empty() and (p.rev or p.has("trips"))
	p["t"] = pt
	if not bool(p["head"]["done"]):
		MapperCheat.Judgments.judge_head(engine, s, p)
		if p.head.done and p.rev and s.is_osu_predict():
			MapperCheat.PlayerReverses.resolve(engine, s, b, p)
	if engine.behavior.shot_limit < INF:
		var shot := Vector2(p.vx, p.vy).limit_length(engine.behavior.shot_limit)
		p.vx = shot.x
		p.vy = shot.y
	b.vy = 0.0
	if p.has("chain"):
		_chain(engine, s, b, c, p, pt)
	elif pt > 0.0:
		var span0: float = float(p["T0"]) - float(p["c0"])
		var u0: float = Geometry.progress(c - float(p["c0"]), span0)
		var p0: Array = p["P"][0]
		b.x = float(p["bx"]) + (float(p0[0]) - float(p["bx"])) * u0
		b.y = float(p["by"]) + (float(p0[1]) - float(p["by"])) * u0
	else:
		_slider(engine, s, b, c, dt, p, smooth)

static func _chart_sound(engine: MapperCheat, s: OverdriveFight, r: Dictionary, edge: int) -> void:
	if r.has("source"):
		MapperCheat.S20.s20_sound(engine, s, r, edge)
	else:
		engine.rx_sound(s, r, edge)

# A long frame can cross multiple repeats. Consume every edge exactly once.
static func _edges(engine: MapperCheat, s: OverdriveFight, r: Dictionary, c: float, boss: bool) -> void:
	var times_n: int = int(r["slide"]["times"])
	var sdur: float = maxf(1e-4, float(r["slide"].get("shown", r["slide"]["for"])))
	var edge: int = int(r.get("edge", 1))
	var max_edge: int = times_n if r.has("hs") else (times_n - 1)
	while edge <= max_edge and c >= float(r["T"]) + sdur * float(edge) / float(times_n):
		r["edge"] = edge + 1
		if r.has("hs"):
			if not boss or s.song_clock_live:
				_chart_sound(engine, s, r, edge)
		else:
			s.emit_sfx("osu_hit", REPEAT_VOLUME_PERCENT)
		edge += 1

static func _chain(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, p: Dictionary, pt: float) -> void:
	var here: Vector2 = Geometry.leg_position(p, c)
	b.x = here.x
	b.y = here.y
	p["on"] = pt <= 0.0
	for r in p["R"]:
		r["t"] = float(r["T"]) - c
		if not bool(r["done"]) and c >= float(r["T"]):
			r["done"] = true
			if r.has("hs"):
				if s.song_clock_live:
					_chart_sound(engine, s, r, 0)
			else:
				s.emit_sfx("osu_hit", HEAD_VOLUME_PERCENT)
			engine._pop(float(r["x"]), float(r["y"]), "hit", str(r["c"]), int(r["n"]))
		if bool(r["done"]) and r.has("slide"):
			_edges(engine, s, r, c, true)
	if c >= float(p["T1"]):
		b.vx = float(p["vx"])
		b.vy = float(p["vy"])
		b.x = float(p["P"][0][0]) + b.vx * (c - float(p["T1"]))
		b.y = float(p["P"][0][1]) + b.vy * (c - float(p["T1"]))
		_mark_exit(engine, s, b, p)
		b.meta.erase("mapper_path")
		s.emit_sfx("whoosh")

static func _mark_exit(engine: MapperCheat, s: OverdriveFight, b: PongBall, p: Dictionary) -> void:
	b.meta["mapper_sync"] = true
	b.meta["mapper_told"] = float(p["age"]) if MapperCheat.TELL <= 0.0 or engine.grow(s) < TELL_GROWTH_THRESHOLD else minf(MapperCheat.TELL, float(p["age"]))

static func _slider(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, p: Dictionary, smooth: bool) -> void:
	if not bool(p["on"]):
		p["on"] = true
		if not bool(p["rev"]): # on a reverse the click makes the sound: both together were a double click
			s.emit_sfx("osu_hit", HEAD_VOLUME_PERCENT)
	var span1: float = float(p["T1"]) - float(p["T0"])
	var u1: float = Geometry.progress(c - float(p["T0"]), span1)
	var trips: int = p.get("trips", 2 if p.rev else 1)
	var leg := mini(trips - 1, int(u1 * trips))
	p.d = Geometry.slider_distance(p, span1, trips, leg, u1)
	while int(p.get("leg", 0)) < leg:
		p.leg = int(p.get("leg", 0)) + 1
		s.emit_sfx("osu_hit", REPEAT_VOLUME_PERCENT)
		s.emit_sfx("whoosh")
	var pos: Vector2 = Geometry.at_path(p, float(p["d"]))
	b.x = pos.x
	b.y = pos.y
	if c >= float(p["T1"]):
		_exit_slider(engine, s, b, c, dt, p, smooth, trips, span1)

static func _exit_slider(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, p: Dictionary, smooth: bool, trips: int, span1: float) -> void:
	var w_rem: float = c - float(p["T1"])
	b.vx = float(p["vx"])
	b.vy = float(p["vy"])
	_mark_exit(engine, s, b, p)
	if trips == 3 and p.rev:
		MapperCheat.PlayerReverses.feed(engine, s, b, p.T1)
		s.rally += 1
	if smooth:
		var pace: float = p.L * trips / span1
		pace *= clampf(Vector2(p.vx, p.vy).length() / pace, Geometry.MIN_EXIT_SPEED_RATIO, 1.0)
		MapperCheat.Returns.launch(b, p, trips, pace, w_rem, dt)
	else:
		b.x += b.vx * w_rem
		b.y += b.vy * w_rem
	b.meta.erase("mapper_path")
	if trips == 2:
		b.meta["mapper_way"] = -1
		var mine: int = int(p["mine"])
		b.meta["mapper_told"] = c - float(p.get("told", c))
		b.fire = 1 if mine == 2 else 0
		b.clear_miss()
		b.trail.clear()
		if mine > 0:
			s.emit_word("MISS  !!" if mine == 2 else "100  !", MapperCheat.MINE_COL[mine], 5.0 if mine == 2 else 3.0, 96.0)
			s.emit_sfx("smash")
			s.emit_bang(b.x, b.y, MapperCheat.MINE_COL[mine], 2 + mine)
			s.shake = maxf(s.shake, 0.3 * float(mine))
		s.rally += 1
		s.pot.append(1)
	if not p.get("silent_tail", false):
		s.emit_sfx("osu_hit", HEAD_VOLUME_PERCENT)

static func _rail_motion(engine: MapperCheat, s: OverdriveFight, b: PongBall, c: float, dt: float, q: Dictionary) -> void:
	var lpos: Vector2 = Geometry.leg_position(q, c)
	b.x = lpos.x
	b.y = lpos.y
	b.vy = 0.0
	for r in q["R"]:
		var rt: float = float(r["T"]) - c
		r["t"] = rt
		if q.has("finisher") and is_same(r, q.R[-1]) and r.slide.times == 2 and r.hit >= 0 and not r.has("edge") and c >= r.T + r.slide["for"] * 0.5:
			r.edge = 1
			s.emit_sfx("osu_hit", REPEAT_VOLUME_PERCENT)
		if r.has("slide") and r.has("hs") and float(r["hit"]) >= 0.0 and not bool(r.get("short_hold", false)):
			_edges(engine, s, r, c, false)
		if not bool(r["done"]) and b.meta.has("mapper_rail"):
			var should_judge: bool = (rt <= 0.0) if float(r["hit"]) >= 0.0 else ((bool(r["bad"]) and rt <= 0.0) or rt < -engine.late(s))
			if r.has("hold_key"):
				should_judge = c >= r.T + r.slide["for"]
			if should_judge:
				engine._judge(s, b, r)
	if q.has("chart") and b.meta.has("mapper_rail") and q.R[-1].done and c >= q.T1:
		if q.has("finisher") and engine._sound_at(q.T1):
			s.emit_sfx("osu_hit", HEAD_VOLUME_PERCENT)
		MapperCheat.Judgments.punch(engine, s, b, q.R[-1])
		engine._release(s, b, q.R[-1])
		if q.has("finisher"):
			var slide: Dictionary = q.R[-1].slide
			MapperCheat.Returns.launch(b, slide, slide.times, slide.times * slide.L / slide["for"], c - q.T1, dt)
