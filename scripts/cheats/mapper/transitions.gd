extends RefCounted

static func tape_start(engine, s: OverdriveFight, start_ball: Vector2 = Vector2(200.0, 146.0), start_trail: Array = []) -> void:
	var is_s20: bool = not engine.s20.is_empty()
	var st_s: float = 0.0 if is_s20 else engine.TAPE_STOP
	var for_s: float = engine.S20_SPIN_FOR if is_s20 else engine.SPIN_FOR
	if is_s20 and engine.S20.finale(engine):
		for_s += engine.S20.FINAL_SPIN_EXTRA
	var sp_n: float = engine.S20_SPINS if is_s20 else engine.SPINS
	var to_s: float = float(engine.s20.time) if is_s20 else engine.RX0
	var b0: Vector2 = start_ball
	if start_trail.is_empty() and not s.balls.is_empty():
		b0 = Vector2(PongArenaRenderer.wide_x(s.balls[0].x), s.balls[0].y)
	var b_trail0: Array[Vector2] = []
	for pt_in in start_trail:
		if pt_in is Vector2:
			b_trail0.append(pt_in)
	if b_trail0.is_empty():
		b_trail0.append(b0)
	if b_trail0.size() <= 1 and not s.balls.is_empty():
		for pt_tr in s.balls[0].trail:
			if b_trail0.size() >= 14:
				break
			b_trail0.append(Vector2(PongArenaRenderer.wide_x(pt_tr.x), pt_tr.y))
	var n0_pos := Vector2(200.0, 128.0)
	var n0_col: String = "#ff66ab"
	if not is_s20:
		engine._ensure_data()
		for item in engine.Chart.relax_rows(engine):
			if engine.Chart.in_relax(engine, int(item[0])):
				var point: Vector2 = engine.behavior.rx_position(item)
				n0_pos = Vector2(engine.OSU_X, engine.OSU_Y) + point * engine.OSU
				n0_col = engine.SKIN_COLS[1 if int(item[3]) % 9 == 0 else 0]
				break
	engine.mods["tape"] = {"t": 0.0, "stop": st_s, "for": for_s, "spins": sp_n, "clear": false, "turns": 0.0, "rot": 0.0, "hand": 0.0, "done": -1.0, "to": to_s,
		"vel": 0.0, "hits": 0, "kick": 0.0, "bar": float(s.score[0]), "bonus_pts": 0, "bonus_pop": 0.0, "trail": [], "sparks": [], "waves": [],
		"ball0": b0, "ball_trail0": b_trail0, "me0": s.me, "them0": s.them, "n0_pos": n0_pos, "n0_col": n0_col}
	s._event("song_tape", {"stop": st_s, "to": to_s, "for": for_s})
	s.emit_sfx("mapwhistle:", 0)
	s.talk = {}
	s.emit_sfx("crush")
	if is_s20:
		s.emit_sfx("power")
	s.shake = maxf(s.shake, 0.6)
	s.emit_glitch(0.35)

static func spin(engine, s: OverdriveFight, tp: Dictionary, dt: float) -> void:
	var arm: Vector2 = engine.aim_at(s) - engine.SPIN_AT
	var d: float = 0.0
	if arm.length() > 5.0:
		if tp.has("ang"):
			d = wrapf(arm.angle() - float(tp["ang"]), -PI, PI)
		tp["ang"] = arm.angle()
	tp["turns"] = float(tp["turns"]) + absf(d) / TAU
	tp["hand"] = lerpf(float(tp["hand"]), absf(d) / TAU / dt, 1.0 - exp(-dt / 0.15))
	# The disc is heavy: it follows the hand at once and goes on alone when the hand lets go.
	var v: float = d / dt
	var vel: float = float(tp["vel"])
	tp["vel"] = lerpf(vel, v, 1.0 - exp(-dt / (0.05 if absf(v) >= absf(vel) or v * vel < 0.0 else 0.4)))
	tp["rot"] = float(tp["rot"]) + float(tp["vel"]) * dt
	spin_feel(engine, s, tp, dt, v)
	while int(tp["hits"]) < floori(float(tp["turns"])):
		spin_hit(engine, s, tp)

# One turn: it is felt, it is heard, each one higher than the last, and the third one is stronger.
static func spin_hit(engine, s: OverdriveFight, tp: Dictionary) -> void:
	tp["hits"] = int(tp["hits"]) + 1
	var n: int = tp["hits"]
	var req_n: int = maxi(1, int(float(tp.get("spins", engine.SPINS))))
	var strong: bool = n % 3 == 0
	tp["kick"] = 1.3 if strong else 0.8
	s.shake = maxf(s.shake, 0.24 if strong else 0.12)
	s.emit_sfx("osu_hit", 80)
	s.emit_sfx("note", (n - 1) % 12)
	tp["waves"].append(0.0)
	# Award live osu!-style spinner + bonus points on all playable Extra/S20 transition spinners (never on non-playable B01 animations).
	if s.extra_rush and not s.b01_mode:
		var res: Dictionary = s.extra_score.on_spinner_turn(n, req_n)
		if bool(res.get("bonus", false)):
			tp["bonus_pts"] = int(tp.get("bonus_pts", 0)) + int(res["pts"])
			tp["bonus_pop"] = 1.0
			s.emit_sfx("hit", mini(14, 6 + (n - req_n) / 2))
	if strong:
		s.emit_sfx("hit", mini(14, 2 + n / 2))
		s.emit_glitch(0.22)
	if n == req_n:
		tp["clear"] = true
		tp["cleared"] = tp["t"]
		tp["kick"] = 1.6
		s.shake = maxf(s.shake, 0.35)
		s.emit_sfx("crush")
		for i in range(40):
			var out: float = TAU * float(i) / 40.0
			spark(engine, tp, engine.SPIN_AT + Vector2.from_angle(out) * 50.0, Vector2.from_angle(out) * randf_range(180.0, 420.0))
	for i in range(10):
		var way: float = randf() * TAU
		spark(engine, tp, engine.SPIN_AT + Vector2.from_angle(way) * 46.0, Vector2.from_angle(way) * randf_range(120.0, 260.0))

static func spark(_engine, tp: Dictionary, at: Vector2, v: Vector2) -> void:
	var some: Array = tp["sparks"]
	if some.size() < 90:
		some.append({"at": at, "v": v, "a": 0.0, "for": randf_range(0.25, 0.5), "c": ["#ff66ab", "#ffffff", "#ffd23f"][randi() % 3]})

static func spin_feel(engine, s: OverdriveFight, tp: Dictionary, dt: float, v: float) -> void:
	var at: Vector2 = engine.aim_at(s)
	var trail: Array = tp["trail"]
	trail.push_front(at)
	if trail.size() > 60:
		trail.resize(60)
	var fast: float = clampf(absf(v) / TAU / 6.0, 0.0, 1.0)
	if randf() < fast * dt * 150.0: # they fly off the hand, the way it goes
		spark(engine, tp, at, (at - engine.SPIN_AT).orthogonal().normalized() * -signf(v) * randf_range(90.0, 240.0) + (at - engine.SPIN_AT).normalized() * randf_range(10.0, 90.0))
	if fast > 0.3:
		s.shake = maxf(s.shake, 0.08 * fast)
	tp["kick"] = float(tp["kick"]) * exp(-dt / 0.09)
	tp["bonus_pop"] = float(tp.get("bonus_pop", 0.0)) * exp(-dt / 0.14)
	tp["bar"] = lerpf(float(tp["bar"]), float(s.score[0]), 1.0 - exp(-dt * 14.0))
	for sp in tp["sparks"]:
		sp["a"] = float(sp["a"]) + dt
		sp["v"] = (sp["v"] as Vector2) * exp(-dt * 3.0)
		sp["at"] = (sp["at"] as Vector2) + (sp["v"] as Vector2) * dt
	tp["sparks"] = (tp["sparks"] as Array).filter(func(q: Dictionary) -> bool: return float(q["a"]) < float(q["for"]))
	tp["waves"] = (tp["waves"] as Array).map(func(w: float) -> float: return w + dt / 0.45).filter(func(w: float) -> bool: return w < 1.0)
	if float(tp["t"]) >= float(tp.get("heard", 0.0)):
		tp["heard"] = float(tp["t"]) + 0.04
		s._event("spin", {"hand": tp["hand"], "u": tape_u(engine, tp)})
		if fast > 0.05: # the arena cannot stand it
			s.emit_glitch((0.03 + 0.1 * fast) * (0.5 + 0.8 * tape_u(engine, tp)))

static func tape_u(engine, tp: Dictionary) -> float:
	var st_s: float = float(tp.get("stop", engine.TAPE_STOP))
	var for_s: float = float(tp.get("for", engine.SPIN_FOR))
	return clampf((float(tp["t"]) - st_s) / maxf(0.1, for_s), 0.0, 1.0)

# True while he holds the match.
static func tape_step(engine, s: OverdriveFight, dt: float) -> bool:
	var tp: Dictionary = engine.mods["tape"]
	var st_s: float = float(tp.get("stop", engine.TAPE_STOP))
	var is_s20: bool = not engine.s20.is_empty()
	var was: float = float(tp["t"])
	var t: float = was + dt
	tp["t"] = t
	s.talk = {}
	s.freeze = maxf(s.freeze, 0.05)
	if t < st_s:
		return true
	if was < st_s:
		s.balls.clear()
		s.emit_sfx("whoosh")
	spin(engine, s, tp, dt)
	if is_s20 and engine.S20.finale(engine):
		# The last two keycaps dock at mid-height before the automatic rally.
		s.me = lerpf(s.me, 146.0, 1.0 - exp(-dt * 5.0))
		s.them = lerpf(s.them, 146.0, 1.0 - exp(-dt * 5.0))
	if tape_u(engine, tp) < 1.0:
		return true
	s.emit_sfx("osu_hit")
	s.emit_sfx("zap")
	if is_s20:
		s.emit_sfx("power")
		engine.s20["shift_fx"] = 0.48
		engine.s20["shift_to_rx"] = engine.is_manual_song()
	s.shake = maxf(s.shake, 0.42 if is_s20 else 0.3)
	# Immediately sync fight clocks before main.gd processes song_tape_end so remaining physics sub-steps
	# in this frame NEVER read a stale pre-seek song_heard_time and skip/insta-finish RELAX!
	var target_to: float = float(tp["to"])
	tp["done"] = t
	s.song_heard_time = target_to
	s.song_time = target_to
	engine.osu["has_last"] = false
	if is_s20:
		# Sync drain cursor across the spinner transition so returning to play never dumps hidden drain!
		engine.s20["drained"] = maxf(float(engine.s20.get("drained", 0.0)), maxf(float(engine.s20.get("time", 0.0)), target_to))
	if is_s20 and engine.is_manual_song() and not engine.rx.is_empty():
		var tr_carry: Array = (tp["trail"] as Array).duplicate()
		if tr_carry.size() > 40:
			tr_carry.resize(40)
		engine.rx["trail"] = tr_carry
		engine.rx["prev_aim"] = engine.aim_at(s)
	elif is_s20 and not engine.is_manual_song():
		# Cursor detached smoothly into the Pong serve ball at (200, 146) — never trigger a ghost BuiltCursor.BREAK!
		engine.pointer_seen = -1.0
	s._event("song_tape_end", {"to": target_to})
	engine.mods.erase("tape")
	if not is_s20:
		var tr_carry_rx: Array = (tp["trail"] as Array).duplicate()
		if tr_carry_rx.size() > 40:
			tr_carry_rx.resize(40)
		engine.osu["t"] = engine.RX0 - engine.CUE
		engine._rx_begin(s, engine.RX0)
		engine.rx["had"] = true # the cursor is already there
		engine.rx["seek_guard"] = true
		engine.rx["trail"] = tr_carry_rx
		engine.rx["prev_aim"] = engine.aim_at(s)
	return true

static func check_rx_event(engine, s: OverdriveFight, dt: float) -> bool:
	if engine.mods.is_empty():
		engine.mods = {"n": 0, "t": 0.0, "luck": s.rng.next() < 0.45, "jump": false, "res": {}}
	var all_rx: bool = engine.force is String and str(engine.force) == "rx"
	engine.mods["t"] = float(engine.mods["t"]) + dt
	if s.ai_id != "mapper" or s.song_name != "move" or s.over:
		return false
	if not s.extra_rush and not s.has_cursor:
		return false
	if engine.mods.has("tape"):
		return tape_step(engine, s, dt)
	if s.extra_rush:
		# Mode Extra: strictly locked per 75-PV phase (Maps 1..N-1).
		# Once score[0] reaches the 75-PV floor, the five-second Spinner leads into RELAX, map_result and the next map.
		var cap_hp: int = s.extra_stage_cap()
		if s.intro <= 0.0 and s.hold <= 0.0 and not bool(engine.mods["jump"]) and int(engine.mods["n"]) == 0 and cap_hp < s.limit(0) and s.score[0] >= cap_hp:
			engine.mods["jump"] = true
			tape_start(engine, s)
			return true
		return false
	if s.intro <= 0.0 and s.hold <= 0.0 and not bool(engine.mods["jump"]) and (float(engine.mods["t"]) > 2.0 if all_rx else s.rage and int(engine.mods["n"]) == 0):
		engine.mods["jump"] = true
		tape_start(engine, s)
		return true
	var at: float = engine.clock_time(s)
	var u: float = fposmod(at - engine.RX0, engine.LEN)
	var m_n: int = int(engine.mods["n"])
	var m_t: float = float(engine.mods["t"])
	var ready: bool
	if all_rx:
		ready = m_n < 1 or m_t > 20.0
	else:
		ready = m_n == 1 and bool(engine.mods["luck"]) and m_t > 20.0 # sometimes a second one, when the song comes to it
	if u > 0.4 or not ready:
		return false
	return engine._rx_begin(s, at - u)
