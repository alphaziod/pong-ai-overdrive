extends RefCounted

static func build_slider(engine, q: Dictionary, item: Array, ft: float) -> void:
	var path_raw: Array = item[6]
	var P: Array = []
	var L_len: float = 0.0
	for i in range(0, path_raw.size(), 2):
		var px: float = engine.OSU_X + float(path_raw[i]) * engine.OSU
		var py: float = engine.OSU_Y + float(path_raw[i + 1]) * engine.OSU
		if not P.is_empty():
			var prev: Array = P[P.size() - 1]
			L_len += Vector2(px - float(prev[0]), py - float(prev[1])).length()
		P.append([px, py, L_len])
	q["P"] = P
	q["L"] = L_len
	# Exact osu! slider ticks (SliderEventGenerator): one per beat / tick_rate along each span, omitting within 10 ms of span ends.
	var span_dur: float = (float(q["z"]) - ft) / float(maxi(1, int(q["times"])))
	var tick_rate: float = maxf(0.5, float(engine._data.get("TICK_RATE", 1.0)))
	var map_beat: float = engine.B
	if not engine._data.get("TEMPOS", []).is_empty():
		map_beat = engine.beat_grid(float(item[0]) / 1000.0 + engine.LAG).y
	var tick_step: float = map_beat / tick_rate
	var ticks: Array[float] = []
	if tick_step > 0.0 and span_dur > tick_step + 0.01:
		for sp in range(int(q["times"])):
			var sp_start: float = ft + float(sp) * span_dur
			var sp_end: float = sp_start + span_dur
			var td: float = tick_step
			while td < span_dur - 0.01:
				var tt: float = (sp_start + td) if sp % 2 == 0 else (sp_end - td)
				ticks.append(tt)
				td += tick_step
	ticks.sort()
	q["ticks"] = ticks
	q["tick_i"] = 0
	q["rep_i"] = 1 # next repeat edge to judge (1..times-1)
	q["hits"] = 0
	q["total"] = 2 + ticks.size() + maxi(0, int(q["times"]) - 1)

# File milliseconds select the objects. The audio pre-roll and result padding never select notes.
static func relax_rows(engine) -> Array:
	return engine._data.get("RELAX_ROWS", engine._data.get("MOVE_RX", []))

static func in_relax(engine, ms: int) -> bool:
	var bounds: Vector2i = MapPack.info().get("rx_ms", Vector2i.ZERO)
	if bounds.y > 0:
		return ms >= bounds.x and ms <= bounds.y
	var ft: float = engine.file_time(ms)
	return ft > engine.ar_pre() and ft < engine.OUT - 0.04

static func rx_begin(engine, s: OverdriveFight, c0: float) -> bool:
	engine._ensure_data()
	engine.mods["n"] = int(engine.mods["n"]) + 1
	s.balls.clear()
	s.talk = {}
	s.wait = 3.0
	s.emit_sfx("zap")
	s.emit_sfx("crush")
	s.emit_glitch(0.5)
	s.shake = 0.4
	var pre_rx: float = 1.2 - 0.15 * (engine.AR - 5.0)
	var raw_rx: Array = relax_rows(engine)
	var raw_hs: Array = engine._data.get("RELAX_HS", engine._data.get("MOVE_HS", []))
	var row_at: int = -1
	var nodes: Array = []
	var col_idx: int = 0
	var last_tail: float = engine.OUT
	for item in raw_rx:
		row_at += 1
		var ft: float = engine.file_time(float(item[0]))
		if not in_relax(engine, int(item[0])):
			continue
		var point: Vector2 = engine.behavior.rx_position(item)
		var nx: float = engine.OSU_X + point.x * engine.OSU
		var ny: float = engine.OSU_Y + point.y * engine.OSU
		var num: int = (int(item[3]) % 9) + 1
		if num == 1:
			col_idx += 1
		var q: Dictionary = {"T": ft, "x": nx, "y": ny, "n": num, "got": -1, "head": -1, "follow": false, "grip": 0.0, "tail": false, "c": engine.SKIN_COLS[col_idx % 4], "z": 0.0, "edge": 1,
			"hs": raw_hs[row_at] if row_at < raw_hs.size() else [[80, "drum-hitnormal!"]]}
		if item.size() >= 7:
			q["z"] = engine.file_time(float(item[4]))
			last_tail = maxf(last_tail, q.z) # A slider begun in RX must finish before the grade.
			q["times"] = int(item[5])
			build_slider(engine, q, item, ft)
		nodes.append(q)
	var stack_len: float = float(engine._data.get("STACK", 0.7))
	engine._osu_stack(nodes, pre_rx, stack_len, engine.CS)
	s.cur_path.clear()
	engine.rx = {"out_end": last_tail, "c0": c0, "t": 0.0, "c": 0.0, "i": 0, "combo": 0, "max": 0, "sum": 0, "pops": [], "trail": [], "N": nodes, "bar": float(s.score[0]), "hurt": 0.0, "up": 0.0, "prev_aim": engine.aim_at(s)}
	if s.extra_rush:
		s.extra_score.begin_rx(nodes.size())
	return true

static func start_final_boss_song(engine, s: OverdriveFight) -> bool:
	engine._ensure_data()
	if engine.behavior.final_boss:
		engine.CS = engine.S20_CS
		engine.BIG = (54.4 - 4.48 * engine.CS) * engine.OSU
		engine.radius = engine.BIG
	engine.osu = {"n": 0, "combo": int(engine.osu.get("combo", 0)), "fc_streak": 0, "t": 0.0, "pops": [], "last": 0.0, "has_last": false, "gear": 2, "since": 0, "kind": "final", "shape": -1, "by": str(MapPack.info()["mapper"])}
	engine.mods = {"n": 1, "t": 0.0, "luck": false, "jump": true, "res": {}}
	s.soon = 0.0
	s.soon_ids.clear()
	s.active_cheats["mapper"] = 999.0
	s.balls.clear()
	s.talk = {}
	s.wait = 999.0
	s.intro = 0.0
	s.hold = 0.0
	s.freeze = 0.0
	var raw_rx: Array = engine._data.get("MOVE_RX", [])
	var raw_hs: Array = engine._data.get("MOVE_HS", [])
	var raw_sw: Array = engine._data.get("MOVE_SW", [])
	var raw_spins: Array = engine._data.get("MOVE_SPIN", [])
	var nodes: Array = []
	var col_idx: int = 0
	var row_at: int = -1
	for item in raw_rx:
		row_at += 1
		var ft: float = float(item[0]) / 1000.0 + engine.LAG
		if ft < 0.0 or ft >= engine.OUT - 0.1:
			continue
		var point: Vector2 = engine.behavior.rx_position(item)
		var nx: float = engine.OSU_X + point.x * engine.OSU
		var ny: float = engine.OSU_Y + point.y * engine.OSU
		var num: int = (int(item[3]) % 9) + 1
		if num == 1:
			col_idx += 1
		var q: Dictionary = {"T": ft, "x": nx, "y": ny, "n": num, "got": -1, "head": -1, "follow": false, "grip": 0.0, "tail": false, "c": engine.SKIN_COLS[col_idx % 4], "z": 0.0, "edge": 1,
			"hs": raw_hs[row_at] if row_at < raw_hs.size() else [[80, "drum-hitnormal!"]]}
		# Display numbers wrap at nine, actual combo boundaries do not.
		q["new_combo"] = int(item[3]) == 0
		if not nodes.is_empty():
			nodes[-1]["last_combo"] = q["new_combo"]
		if item.size() >= 7:
			q["z"] = float(item[4]) / 1000.0 + engine.LAG
			q["times"] = int(item[5])
			if row_at < raw_sw.size():
				q["whistle"] = raw_sw[row_at]
			build_slider(engine, q, item, ft)
		nodes.append(q)
	var pre_rx: float = 1.2 - 0.15 * (engine.AR - 5.0)
	var stack_len: float = float(engine._data.get("STACK", 0.3))
	engine._osu_stack(nodes, pre_rx, stack_len, engine.CS)
	var spins: Array = []
	for sp_raw in raw_spins:
		var t0: float = float(sp_raw[0]) / 1000.0 + engine.LAG
		var t1: float = float(sp_raw[1]) / 1000.0 + engine.LAG
		var dur_sp: float = maxf(0.4, t1 - t0)
		var max_turns := floori(dur_sp * lerpf(380.0, 430.0, (engine.OD - 5.0) / 5.0) / 60.0 + 0.0001)
		spins.append({"t0": t0, "t1": t1, "rot": 0.0, "turns": 0.0, "need": maxf(2.0, dur_sp * 1.6), "max_turns": max_turns, "done": false, "judged": false, "has_ang": false, "prev_ang": 0.0, "bonus_pts": 0, "bonus_pop": 0.0})
	if not nodes.is_empty():
		nodes[-1]["last_combo"] = true
	engine.health = engine.S20Health.new(engine.S20Health.base_hp(float(engine._data.get("HP", 5.0)), engine.behavior.final_boss), nodes, spins, engine._data.get("BREAKS", []), engine.LAG)
	s.cur_path.clear()
	engine.rx = {
		"manual": true, "had": true, "c0": 0.0, "t": 0.0, "c": 0.0, "i": 0,
		"combo": int(engine.osu.get("combo", 0)), "max": int(engine.osu.get("combo", 0)), "sum": 0,
		"pops": [], "trail": [], "N": nodes, "spins": spins,
		"bar": float(s.score[0]), "hurt": 0.0, "up": 0.0, "prev_aim": engine.aim_at(s),
		"key_held": [false, false, false], "key_edges": [], "key_count": [0, 0], "key_flash": [0.0, 0.0],
		"k1_lbl": SaveData.key_label(s.save_data.osu_key_1) if s.save_data != null else "W",
		"k2_lbl": SaveData.key_label(s.save_data.osu_key_2) if s.save_data != null else "X",
		"out_end": maxf(engine.OUT, float(MapPack.info().get("out", 339.0))),
		"lazer_hp": 100.0, "hp_eff": engine.health.difficulty,
	}
	if engine.behavior.final_boss:
		engine._s20_prepare(s, nodes, spins)
		if s.extra_rush:
			var s20_manual_n: int = spins.size()
			for sec in engine.s20.get("sections", []):
				if str(sec.get("kind", "")) == "rx":
					s20_manual_n += (sec.get("nodes", []) as Array).size()
			# Preserve deaths when retrying Stage 20 so death penalties persist on the stage.
			s.extra_score.begin_map("s20", s20_manual_n + 255, s.extra_score.map_kind == "s20")
	return true
