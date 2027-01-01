class_name LegacyClaudeCheat
extends BossCheat
# Claude (owner, 2026-12-25). Two tricks, never together:
# - agents: his sub-agents guard the middle (port of overdrive.js:211, 247, 287).
# - refacto: he turns the arena by a quarter. Claude at the top, the player at the bottom, the mouse goes left and right.

# By level: sub-agents, and how fast they run.
const AGENTS: Array[int] = [1, 1, 2, 3, 3]
const AGENT_RUN: Array[float] = [92.0, 111.0, 133.0, 160.0, 185.0]
const AGENT_XS: Array[float] = [312.0, 276.0, 240.0]
const REFACTO: float = 8.0

var agents: Array[Dictionary] = []
var phase: String = "" # wait, in, play, out
var left: float = 0.0

func id() -> String:
	return "claude"

func attacks() -> Array[String]:
	return ["agents", "refacto"]

func hack() -> Array:
	return ["- AXE = Y", "+ AXE = X"] if attack == "refacto" else ["+ SOUS_AGENTS.LANCE()"]

func start(fight: OverdriveFight) -> void:
	if not phase.is_empty(): # half his life gone while the arena is turned: it goes on, no sub-agents in it
		return
	choose(fight)
	agents.clear()
	if attack == "refacto":
		phase = "wait"
	else:
		_hire(fight)

func _hire(fight: OverdriveFight) -> void:
	attack = "agents"
	var count: int = AGENTS[fight.level()]
	for i in range(count):
		agents.append({"x": AGENT_XS[i], "y": 146.0 + float(i - 1) * 30.0})

func stop(_fight: OverdriveFight) -> void:
	agents.clear()

func outplayed(_fight: OverdriveFight) -> bool:
	return phase == "play"

func clear(fight: OverdriveFight) -> void:
	agents.clear()
	attack = ""
	_last_attack = ""
	phase = ""
	fight.turned = 0.0
	fight.freeze = 0.0

# Intentional (owner, 2026-12-27): Claude turns the arena live (no pause/freeze) right on one of the player's own shots.
func _player_shot(fight: OverdriveFight) -> bool:
	if fight.hold > 0.0 or fight.hit[0] <= 0.0 or fight.balls.is_empty():
		return false
	var shot: bool = false
	for b in fight.balls:
		if b.vx < 0.0 and b.x < 180.0:
			return false
		if b.vx > 0.0 and b.x < 120.0:
			shot = true
	return shot

func always(fight: OverdriveFight, dt: float) -> void:
	if phase.is_empty():
		return
	hold_open(fight)
	match phase:
		"wait":
			if fight.active_cheat_ids().size() > 1 or not fight.fakes.items.is_empty(): # another boss helps him: no turn
				phase = ""
				_hire(fight)
			elif _player_shot(fight):
				phase = "in"
				fight.emit_sfx("quota")
		"in":
			fight.turned = minf(1.0, fight.turned + dt / lerpf(0.65, 0.45, hardness(fight)))
			_grab(fight)
			if fight.turned >= 1.0:
				phase = "play"
				left = REFACTO
				_grab(fight)
				fight.shake = 0.4
				fight.emit_sfx("crush")
				fight.emit_glitch(FxBudget.AXE_GLITCH) # V2-D08: 0.2 s glitch through the budget
				fight.emit_word(FxBudget.AXE_WORD, "#d97757", 3.0, 112.0)
		"play":
			left -= dt
			if left <= 0.0 and _player_shot(fight):
				phase = "out"
				fight.talk = {"t": "TU AS ABSOLUMENT RAISON, JE CORRIGE.", "left": 2.4}
				fight.emit_sfx("quota")
		"out":
			fight.turned = maxf(0.0, fight.turned - dt / 0.45)
			_grab(fight)
			if fight.turned <= 0.0:
				phase = ""
				_grab(fight)

# The paddle goes where the mouse already is.
func _grab(fight: OverdriveFight) -> void:
	if fight.has_cursor:
		fight.mouse(fight.cur_pos.y, fight.cur_pos.x)

func step(fight: OverdriveFight, dt: float) -> void:
	var v: float = AGENT_RUN[fight.level()]
	for a in agents:
		var ax: float = float(a["x"])
		var ay: float = float(a["y"])
		var target_b: PongBall = null
		for b in fight.balls:
			if b.vx > 0.0 and b.x < ax + 4.0:
				if target_b == null or b.x > target_b.x:
					target_b = b
		var goal_y: float = target_b.y if target_b != null else 146.0
		ay = clampf(ay + clampf(goal_y - ay, -v * dt, v * dt), 58.0, 234.0)
		a["y"] = ay
		if target_b != null and target_b.x > ax - 4.0 and absf(target_b.y - ay) < 15.0:
			target_b.vx = -minf(maxf(fight.pace(), target_b.vx), (ax - 29.0) / 0.36) # always time to go there
			target_b.vy = (target_b.y - ay) * 12.0
			target_b.x = ax - 5.0
			target_b.clear_miss()
			fight.rally += 1
			fight.pot.append(1)
			fight.emit_bang(target_b.x, target_b.y, "#d97757", 1)
			fight.emit_sfx("hit", fight.rally)

func draw(_fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	for a in agents:
		var ax: float = float(a["x"])
		var ay: float = float(a["y"])
		gfx.light(func() -> void:
			g.global_alpha = 0.12
			gfx.rect(ax - 4.0, ay - 17.0, 14.0, 34.0, "#d97757")
		)
		g.global_alpha = 1.0
		gfx.rect(ax, ay - 13.0, 6.0, 26.0, "#d97757")
		gfx.rect(ax + 2.0, ay - 11.0, 2.0, 22.0, ArcadeGfx.N["tube"])
		gfx.img("claude", ax + 10.0, ay - 7.0, 14.0)
