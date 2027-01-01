extends RefCounted

const FULL_HP: float = 100.0
const RECOVERY_THRESHOLD_HP: float = 99.95
const DEFAULT_HP_DIFFICULTY: float = 5.0
const GOAL_DELTA_HP: int = -50

static func start_pong(engine: MapperCheat, s: OverdriveFight) -> void:
	engine.pong_book = {}
	if not MapperCheat.LAZER_HP_ALL_MAPS or not s.extra_rush or not engine.s20.is_empty():
		return
	var notes: Array = []
	var difficulty := float(engine._data.get("HP", DEFAULT_HP_DIFFICULTY))
	for nv in engine._data.get("MOVE", {}).get("n", []):
		notes.append({"T": float(nv) / 1000.0 + MapperCheat.LAG})
	engine.health = MapperCheat.S20Health.new(difficulty, notes, [], engine._data.get("BREAKS", []), MapperCheat.LAG)
	engine.pong_book = {"lazer_hp": FULL_HP}

# Stage 20 shares fractional HP across both phases. The HUD only mirrors it.
static func add(engine: MapperCheat, s: OverdriveFight, delta_hp: float, judge: bool) -> bool:
	var book: Dictionary = engine.rx if engine.is_manual_song() else (engine.pong_book if engine.s20.is_empty() else engine.s20.manual)
	if book.is_empty() or s.over:
		return false
	if delta_hp < 0.0 and s.god_mode and not s.auto:
		return false
	var cur_hp: float = clampf(float(book.get("lazer_hp", FULL_HP)) + delta_hp, 0.0, FULL_HP)
	book["lazer_hp"] = cur_hp
	if (not engine.s20.is_empty() and bool(engine.s20.get("death_soft", false))
			and cur_hp >= RECOVERY_THRESHOLD_HP
			and float(engine.s20.get("time", 0.0)) > MapperCheat.S20Health.S20_SOFT_PONG_END):
		engine.s20["death_soft"] = false
	if s.extra_rush:
		# Below the limit until a real failure: Pong ends the match as soon as score[1] reaches it.
		s.score[1] = clampi(roundi(FULL_HP - cur_hp), 0, s.limit(1) - 1)
		s.extra_hp_vis = cur_hp / FULL_HP
	# Passive drain can reach zero. Only a judgement can end the fight.
	if judge and cur_hp <= 0.0:
		if s.extra_rush:
			s.score[1] = s.limit(1)
			s.extra_hp_vis = 0.0
		s.over = true
		s.balls.clear()
		s._event("over", {"side": 1})
		if not engine.rx.is_empty():
			_fail_manual(engine, s)
		return true
	return false

static func _fail_manual(engine: MapperCheat, s: OverdriveFight) -> void:
	var notes: Array = engine.rx["N"]
	var hits := [0, 0, 0]
	var judged: int = 0
	for note in notes:
		var grade := int(note["got"])
		if grade >= 0:
			judged += 1
			hits[0 if grade == 300 else (1 if grade == 100 else 2)] += 1
	var accuracy: float = float(engine.rx["sum"]) / float(300 * maxi(1, judged))
	var max_combo: int = int(engine.rx["max"])
	engine.rx.clear()
	engine.osu["has_last"] = false
	engine.mods["res"] = {"g": "F", "c": "#ff2f4f", "acc": accuracy, "max": max_combo, "pv": 0, "hits": hits, "failed": true}
	if s.ai_id == "mapper":
		s._event("map_result", engine.mods["res"])
	s.emit_sfx("osu_break", 120)
	s.shake = 0.6

# Exclude boss turns and empty flights from passive drain.
static func has_playable_notes(engine: MapperCheat, s: OverdriveFight) -> bool:
	if not engine.rx.is_empty():
		return true
	for b in s.balls:
		if b.meta.has("mapper_rail"):
			return true
		var mp: Variant = b.meta.get("mapper_path", null)
		if mp is Dictionary and bool(mp.get("rev", false)) and not bool(mp.get("head", {}).get("done", true)):
			return true
	return false

static func pong_hp(engine: MapperCheat, s: OverdriveFight, grade: int, extra_delta: int, can_kill: bool) -> bool:
	if not engine.lazer_pong():
		return s.extra_hp_delta(float(extra_delta), can_kill)
	if not engine.s20.is_empty():
		return MapperCheat.S20.pong_hp(engine, s, grade, extra_delta)
	return engine.lazer_hp_add(s, engine.health.judgement(grade, false))

static func goal(engine: MapperCheat, s: OverdriveFight) -> bool:
	if not engine.s20.is_empty():
		return MapperCheat.S20.pong_goal_hp(engine, s)
	return engine.pong_hp(s, 0, GOAL_DELTA_HP, true)

static func smash(engine: MapperCheat, s: OverdriveFight) -> void:
	if not engine.s20.is_empty():
		engine.lazer_hp_add(s, float(MapperCheat.S20Health.s20_preset()["pong_smash"]), false)
