extends RefCounted

const ENTRY_FREEZE_SEC: float = 0.1
const EXTRA_RELAX_CHANCE: float = 0.65
const RELAX_CHANCE: float = 0.45
const REBUILD_STEPS: int = 6
const REBUILD_SHAKE: float = 0.3
const REBUILD_GLITCH_AMOUNT: float = 0.3
const WIN_SHAKE: float = 0.9

# Only Extra Rush carries a combo across maps. Every entry consumes one luck roll.
static func enter(engine: MapperCheat, s: OverdriveFight, first: bool) -> void:
	var kept_combo: int = int(engine.osu.get("combo", 0)) if not first and s.extra_rush else 0
	engine.map_from = engine.turns
	engine.start(s)
	if not first and s.extra_rush:
		engine.osu["combo"] = kept_combo
	var jump: bool = not first and not s.extra_rush
	engine.mods = {
		"n": 1 if jump else 0, "t": 0.0,
		"luck": s.rng.next() < (EXTRA_RELAX_CHANCE if s.extra_rush else RELAX_CHANCE),
		"jump": jump, "res": {}, "back": 0.0
	}
	if first:
		s.hold = 0.0
	s.freeze = ENTRY_FREEZE_SEC
	engine._pong_book_start(s)

# The serve must wait for the whole arena, including the last rebuild tick.
static func rebuild(engine: MapperCheat, s: OverdriveFight, dt: float) -> void:
	var duration: float = MapperCheat.BACK_FOR if engine.s20.is_empty() else MapperCheat.S20_BUILD
	var step_was: int = int(float(engine.mods["back"]) / duration * REBUILD_STEPS)
	engine.mods["back"] = float(engine.mods["back"]) + dt
	if float(engine.mods["back"]) < duration:
		s.freeze = maxf(s.freeze, dt * 2.0)
		if engine.s20.is_empty() and int(float(engine.mods["back"]) / duration * REBUILD_STEPS) > step_was:
			s.emit_sfx("note", step_was * 2)
			s.emit_sfx("hit", step_was)
		return
	engine.mods.erase("back")
	s.freeze = 0.0
	if not engine.s20.is_empty():
		MapperCheat.S20.s20_serve(engine, s)
	else:
		s.hold = MapperCheat.BACK_HOLD
	s.emit_sfx("crush")
	s.shake = maxf(s.shake, REBUILD_SHAKE)
	s.emit_glitch(REBUILD_GLITCH_AMOUNT)

# Stage 20 keeps the stopped ball visible through the victory frame.
static func final_win(engine: MapperCheat, s: OverdriveFight) -> void:
	engine.rx.clear()
	engine.osu["has_last"] = false
	if engine.s20.is_empty():
		s.balls.clear()
	s.emit_sfx("win")
	s.emit_bang(374.0, s.them, ArcadeGfx.P["sun"], 5)
	s.shake = WIN_SHAKE
	s.score[0] = s.limit(0)
	s.over = true
