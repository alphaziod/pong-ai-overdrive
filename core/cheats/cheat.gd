class_name BossCheat
extends RefCounted
# Intentional (owner): a trick is a cheat of the boss. It never gives the player a bonus: no extra damage, no free PV.

# Shared contract for special modes, legacy opponents and new combat rules.
# Cheats compose cleanly: each owns its own state and never erases another cheat.

func id() -> String:
	return ""

func display_name() -> String:
	return ""

func intro_line() -> String:
	return ""

func boss_title() -> String:
	return ""

func hack_line() -> String:
	return ""

func is_field_family() -> bool:
	return id() in ["claude", "gemini", "deepseek", "kimi", "minimax", "qwen", "internlm", "gemma", "longcat"]

# A boss with several attacks: one is picked for each trick. The debug menu can force one.
var forced_attack: String = ""
var attack: String = ""
var _last_attack: String = ""
func attacks() -> Array[String]:
	return []

# The first trick of a fight is always the first of the list, the simplest one. Then never the same twice in a row.
func choose(fight: OverdriveFight) -> void:
	var list: Array[String] = attacks()
	if not forced_attack.is_empty():
		attack = forced_attack
	elif _last_attack.is_empty():
		attack = list[0]
	else:
		list.erase(_last_attack)
		attack = list[fight.rng.next_int(list.size())]
	_last_attack = attack
	turn = 0

# The lines of code shown during the trick. Empty: the one of the registry.
func hack() -> Array:
	return []

# 0 at the beginning of the fury, 1 at the top. Decision (owner): easy to understand on the first exchanges, then vile.
const HARD: Array[float] = [0.0, 0.17, 0.5, 0.85, 1.0]
func hardness(fight: OverdriveFight) -> float:
	return HARD[fight.level()]

# Where to shoot. Easy: not far from the player. Hard: as far as the arena allows.
func aim(fight: OverdriveFight, near_a: float, near_b: float, far_a: float, far_b: float) -> float:
	var off: float = lerpf(lerpf(near_a, near_b, fight.rng.next()), lerpf(far_a, far_b, fight.rng.next()), hardness(fight))
	var side: float = -1.0 if fight.rng.next() < 0.5 else 1.0
	if fight.me + off * side < 60.0 or fight.me + off * side > 232.0:
		side = -side
	return clampf(fight.me + off * side, 60.0, 232.0)

# The trick goes on while its attack is not finished.
func hold_open(fight: OverdriveFight) -> void:
	if fight.active_cheats.has(id()):
		fight.active_cheats[id()] = maxf(float(fight.active_cheats[id()]), 0.1)
		fight.active = maxf(fight.active, 0.1)

# Intentional (owner, 2026-12-26): a smash does not cancel a trick every time. Rarely, and less and less as the boss gets angry.
const SMASH_WINS: Array[float] = [0.3, 0.25, 0.2, 0.15, 0.1]
var sure_smash: bool = false # tests only
func smash_wins(fight: OverdriveFight) -> bool:
	if sure_smash or fight.rng.next() < SMASH_WINS[fight.level()]:
		return true
	fight.emit_word("MEME PAS MAL !", "#ff7a3d", 3.0, 112.0)
	return false

# What a trick keeps on a ball it is holding. Another trick that takes the ball frees it first: two tricks pulled it both ways.
const GRIPS: Array[String] = ["glm_hang", "grok_stuck", "grok_off", "ms_cat", "ms_hx", "ms_hy", "yi_back", "km_bend", "km_moon", "rw_crow"]
static func let_go(b: PongBall) -> void:
	for key in GRIPS:
		b.meta.erase(key)
	if str(b.meta.get("grok_gag", "")) == "hips":
		b.meta["grok_gag"] = "done"

# Nothing is ever sent to the player in less time than this.
const SOON: float = 0.32

# Sends the ball to the player, straight to this height. The caller puts it back in fight.balls if it was taken out.
func shoot(fight: OverdriveFight, b: PongBall, x: float, y: float, speed: float, to_y: float) -> void:
	let_go(b)
	speed = minf(speed, maxf(120.0, (x - 24.0) / SOON))
	b.x = x
	b.y = y
	b.vx = -speed
	b.vy = (to_y - y) * speed / maxf(1.0, x - 24.0)
	b.fire = 1 if speed > fight.pace() * 1.15 else 0
	b.was = -1.0
	b.clear_miss()
	b.trail.clear()

# Owner's rule for a skill of 3 exchanges: it starts on the boss's hit. Balls 1 and 3 come to the player.
# Ball 2 goes back at normal speed and the boss never misses it: time to breathe.
var turn: int = 0 # 0 waits for the boss's hit, 1 and 3 coming, 2 going back, 4 finished
# Gives the ball that has just been hit, or null.
func follow(fight: OverdriveFight) -> PongBall:
	if turn > 0 and turn < 4 and fight.rally == 0: # a goal and a new serve end the skill
		turn = 4
	if turn >= 4:
		return null
	hold_open(fight)
	for b in fight.balls:
		var to_player: bool = b.was > 0.0 and b.vx < 0.0
		var to_boss: bool = b.was < 0.0 and b.vx > 0.0
		if (to_player and turn in [0, 2]) or (to_boss and turn in [1, 3]):
			turn += 1
			if turn == 2:
				b.vx = minf(b.vx, fight.pace())
				b.fire = 0
				b.miss = 0.0
				b.has_miss = true
			return b
	return null

func start(_fight: OverdriveFight) -> void:
	pass

func step(_fight: OverdriveFight, _dt: float) -> void:
	pass

func always(_fight: OverdriveFight, _dt: float) -> void:
	pass

func draw(_fight: OverdriveFight, _renderer: PongArenaRenderer, _now: float) -> void:
	pass

func draw_always(_fight: OverdriveFight, _renderer: PongArenaRenderer, _now: float) -> void:
	pass

# True while the trick keeps a ball out of the field, to give it back later.
func holds_ball() -> bool:
	return false

# False: draw_post_always draws on the screen, not on the field.
func wide() -> bool:
	return true

func draw_post_field(_fight: OverdriveFight, _renderer: PongArenaRenderer, _now: float) -> void:
	pass

func draw_post_always(_fight: OverdriveFight, _renderer: PongArenaRenderer, _now: float) -> void:
	pass

func stop(_fight: OverdriveFight) -> void:
	pass

# The player scores while this trick is on: does it earn its trophy, "m-<id>"?
func outplayed(_fight: OverdriveFight) -> bool:
	return false

func clear(_fight: OverdriveFight) -> void:
	pass

func paddle_half_override(_fight: OverdriveFight, _side: int) -> float:
	return -1.0

func spite_override(_fight: OverdriveFight) -> float:
	return -1.0

func on_swing(_fight: OverdriveFight) -> bool:
	return false

func mercy_keep(_fight: OverdriveFight, _next_score: int) -> int:
	return 0
