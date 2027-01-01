class_name LegacyQwenCheat
extends BossCheat

# Three tricks, never together (owner, 2026-12-26):
# - grand: port of modeles.js:157-161, each new version changes the size of his paddle.
# - maj: the forced update. He freezes with the ball while his bar loads, then the bar flies to the player and the ball follows.
#   The bar must be caught before the ball comes, no smash needed. Missed: the player's paddle freezes and the ball is lost.
#   The ball is a pain to reach, but never too far from the bar.
# - undo: CTRL+Z cancels the player's shot, the ball goes backwards and must be hit again. A smash cannot be cancelled.
#   Never close to the player: it starts far in his half, never comes back nearer than the middle, and there is always time left.

const HAND_X: float = 370.0
const LOAD: Array[float] = [1.5, 1.3, 1.1, 0.95, 0.8] # seconds he is frozen, by level
const FLIGHT: Array[float] = [1.15, 1.0, 0.85, 0.72, 0.6] # of the bar
const GAP: Array[float] = [0.65, 0.54, 0.46, 0.39, 0.33] # between the bar and the ball
const PACE: Array[float] = [280.0, 340.0, 430.0, 540.0, 660.0]
const AWAY: Array[float] = [45.0, 55.0, 65.0, 78.0, 90.0] # from the bar to the ball, plus up to 25

const UNDO_X: Array[float] = [300.0, 310.0, 325.0, 345.0, 360.0] # where he cancels: later and later
const UNDO_BACK: Array[float] = [260.0, 320.0, 400.0, 520.0, 640.0] # speed of the rewind
const UNDO_TIME: Array[float] = [0.8, 0.66, 0.56, 0.48, 0.42] # seconds the player has after it
const UNDO_COUNT: Array[int] = [1, 1, 1, 2, 3] # times per exchange
const UNDO_NEAR: float = 200.0

var undo: Dictionary = {} # the shot being cancelled
var undo_left: int = 0
var keys_y: float = 76.0 # on the side where the ball will not pass
var load: Dictionary = {} # he holds the ball
var bar: Dictionary = {} # the update on its way
var stuck: Dictionary = {} # the player missed it
var done: bool = false

var ver_n: float = 2.5
var ver_t: float = 0.0
var ver_h: float = 18.0

func id() -> String:
	return "qwen"

func _ver_str() -> String:
	if is_equal_approx(ver_n, roundf(ver_n)):
		return str(int(roundf(ver_n)))
	return "%.1f" % ver_n

func attacks() -> Array[String]:
	return ["grand", "maj", "undo"]

func hack() -> Array:
	return {"maj": ["+ MISE_A_JOUR.FORCER()"], "undo": ["- TON_COUP", "+ CTRL + Z"]}.get(attack, [])

func start(fight: OverdriveFight) -> void:
	if not (load.is_empty() and bar.is_empty() and stuck.is_empty() and undo.is_empty()):
		return # the one that is running ends first
	choose(fight)
	done = false
	undo_left = UNDO_COUNT[fight.level()]
	ver_n = 2.5
	ver_t = 0.0
	ver_h = 18.0

func clear(fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	load.clear()
	bar.clear()
	undo.clear()
	undo_left = 0
	_thaw(fight)
	ver_n = 2.5
	ver_t = 0.0
	ver_h = 18.0

func paddle_half_override(_fight: OverdriveFight, side: int) -> float:
	if side == 1 and attack == "grand":
		return ver_h
	return -1.0

func step(fight: OverdriveFight, dt: float) -> void:
	if attack == "undo":
		for b in fight.balls:
			if b.vx > 0.0 and undo.is_empty() and b.x < 230.0:
				var at: float = fposmod(b.y + b.vy * (310.0 - b.x) / b.vx - 50.0, 384.0)
				keys_y = 210.0 if minf(at, 384.0 - at) < 96.0 else 76.0
			if b.was > 0.0 and b.vx < 0.0 and b.x > 340.0: # he really played it: his keyboard is ready again
				undo_left = UNDO_COUNT[fight.level()]
			elif undo.is_empty() and undo_left > 0 and b.vx > 0.0 and (b.fire == 0 or fight.level() > 1) and not b.fresh and b.x >= UNDO_X[fight.level()] and b.x < 374.0:
				undo_left -= 1
				b.fire = 0 # from level 2 a smash is cancelled too
				undo = {"ball": b, "t": 0.0, "vx": b.vx, "vy": b.vy, "to": aim(fight, 15.0, 45.0, 70.0, 130.0)}
				fight.emit_sfx("hit", 1)
				fight.emit_sfx("quota")
		return
	if attack == "maj":
		if not done:
			hold_open(fight)
		if load.is_empty() and bar.is_empty() and stuck.is_empty() and fight.balls.size() == 1:
			var b: PongBall = fight.balls[0]
			if b.was > 0.0 and b.vx < 0.0 and b.x > 340.0:
				done = true
				load = {"ball": b, "t": 0.0, "all": LOAD[fight.level()], "wait": 0.0, "to": 146.0, "sent": false}
				fight.emit_sfx("quota")
		return
	ver_t -= dt
	if ver_t > 0.0:
		return
	var rk: int = fight.power()
	ver_t = 1.2 if rk < 2 else 0.8
	ver_n += 0.5
	ver_h = float(19 + fight.rng.next_int(5)) if ver_h > 28.0 else float(32 + fight.rng.next_int(6 if rk < 2 else 12))
	fight.emit_sfx("power")
	fight.emit_word("QWEN " + _ver_str(), "#7f8bff", 3.0, 90.0)

# It goes on even if the trick has just ended: a ball never stays in his hand.
func always(fight: OverdriveFight, dt: float) -> void:
	if not undo.is_empty():
		_rewind(fight, dt)
	if not load.is_empty():
		_hold(fight, dt)
	if not bar.is_empty():
		_fly(fight, dt)
	if not stuck.is_empty():
		var b: PongBall = stuck["ball"]
		fight.me = float(stuck["y"])
		if not fight.balls.has(b) or b.vx > 0.0:
			_thaw(fight)

func _hold(fight: OverdriveFight, dt: float) -> void:
	var b: PongBall = load["ball"]
	if not fight.balls.has(b):
		load.clear()
		return
	hold_open(fight)
	var lv: int = fight.level()
	b.x = HAND_X
	b.y = fight.them
	b.vx = 0.0
	b.vy = 0.0
	b.fire = 0
	b.trail.clear()
	fight.speed = 0.0
	fight.eye = null
	fight.lag = 0.0
	load["t"] = float(load["t"]) + dt
	if not bool(load["sent"]):
		if float(load["t"]) < float(load["all"]):
			return
		load["sent"] = true
		bar = {"y0": fight.them, "to": aim(fight, 10.0, 40.0, 60.0, 110.0), "t": 0.0, "all": FLIGHT[lv], "ball": b}
		var off: float = AWAY[lv] + fight.rng.next() * 25.0
		var side: float = -1.0 if fight.rng.next() < 0.5 else 1.0
		if float(bar["to"]) + off * side < 58.0 or float(bar["to"]) + off * side > 234.0:
			side = -side
		load["to"] = clampf(float(bar["to"]) + off * side, 58.0, 234.0)
		load["t"] = 0.0
		load["wait"] = maxf(0.1, FLIGHT[lv] + GAP[lv] - (HAND_X - 24.0) / PACE[lv])
		fight.emit_sfx("power")
		fight.emit_bang(HAND_X, fight.them, "#7f7bff", 2)
		return
	if float(load["t"]) < float(load["wait"]):
		return
	shoot(fight, b, HAND_X, fight.them, PACE[lv], float(load["to"]))
	b.fire = 0 # a goal costs 1
	load.clear()
	fight.hit[1] = 0.15
	fight.rally += 1
	fight.emit_sfx("smash")

func _fly(fight: OverdriveFight, dt: float) -> void:
	bar["t"] = float(bar["t"]) + dt
	var to: float = float(bar["to"])
	if fight.auto:
		fight.me = move_toward(fight.me, to, 700.0 * dt)
	if float(bar["t"]) < float(bar["all"]):
		return
	var b: PongBall = bar["ball"]
	bar.clear()
	if absf(to - fight.me) < fight.half(0) + 9.0:
		fight.emit_bang(26.0, to, "#3dffb0", 3)
		fight.emit_sfx("combo", 2)
		fight.feat("m-qwen")
		return
	if not fight.balls.has(b):
		return
	stuck = {"y": fight.me, "ball": b}
	fight.stuck = true
	fight.emit_word("MISE A JOUR EN COURS", "#9fd8ff", 2.0, 112.0)
	fight.emit_sfx("crush")
	# No luck: the ball never lands on a frozen paddle.
	var lands: float = float(load["to"]) if not load.is_empty() else b.y + b.vy * fight.ball_left(b)
	if absf(lands - fight.me) < fight.half(0) + 14.0:
		var away: float = fight.me + (34.0 + fight.half(0)) * (1.0 if fight.me < 146.0 else -1.0)
		if not load.is_empty():
			load["to"] = away
		else:
			b.vy = (away - b.y) / maxf(0.05, fight.ball_left(b))

func _thaw(fight: OverdriveFight) -> void:
	stuck.clear()
	if fight.stuck:
		fight.stuck = false
		if fight.has_cursor: # the paddle goes where the mouse already is
			fight.mouse(fight.cur_pos.y, fight.cur_pos.x)

# The key goes down, the ball stops, then its shot is played backwards.
func _rewind(fight: OverdriveFight, dt: float) -> void:
	var b: PongBall = undo["ball"]
	if not fight.balls.has(b):
		undo.clear()
		return
	hold_open(fight)
	var lv: int = fight.level()
	undo["t"] = float(undo["t"]) + dt
	b.vx = 0.0
	b.vy = 0.0
	b.clear_miss()
	if float(undo["t"]) < 0.16:
		return
	b.x -= UNDO_BACK[lv] * dt
	b.y -= float(undo["vy"]) * UNDO_BACK[lv] / maxf(1.0, float(undo["vx"])) * dt
	if b.y < 50.0 or b.y > 242.0:
		b.y = clampf(b.y, 50.0, 242.0)
		undo["vy"] = -float(undo["vy"])
	if b.x > UNDO_NEAR + 6.0:
		return
	shoot(fight, b, maxf(b.x, UNDO_NEAR), b.y, (maxf(b.x, UNDO_NEAR) - 24.0) / UNDO_TIME[lv], float(undo["to"]))
	b.fire = 0
	undo.clear()
	fight.emit_bang(b.x, b.y, "#7f7bff", 2)
	fight.emit_sfx("whoosh")

func _key(gfx: ArcadeGfx, x: float, y: float, w: float, label: String, down: bool, on: bool) -> void:
	var dy: float = 2.0 if down else 0.0
	gfx.rect(x - w * 0.5, y - 8.0 + 3.0, w, 17.0, "#2b2a5c")
	gfx.rect(x - w * 0.5, y - 8.0 + dy, w, 16.0, "#ffd34d" if down else ("#8f8bff" if on else "#4a4788"))
	gfx.rect(x - w * 0.5 + 1.0, y - 7.0 + dy, w - 2.0, 13.0, "#7a5a00" if down else "#1c1a42")
	gfx.mid(label, x, y - 4.0 + dy, "#ffffff" if on or down else "#7f7bbf")

# It stops at 37, then at 99, like all of them.
func _percent() -> int:
	var k: float = float(load["t"]) / float(load["all"])
	if bool(load["sent"]):
		return 100
	if k < 0.45:
		return int(minf(37.0, k / 0.25 * 37.0))
	return int(minf(99.0, 37.0 + (k - 0.45) / 0.25 * 62.0))

func _window(gfx: ArcadeGfx, x: float, y: float, w: float, h: float, edge: String) -> void:
	gfx.rect(x - w * 0.5 - 1.0, y - h * 0.5 - 1.0, w + 2.0, h + 2.0, edge)
	gfx.rect(x - w * 0.5, y - h * 0.5, w, h, "#0e0b24")

func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if not load.is_empty():
		var them_y: float = renderer.boss_draw_y()
		var h: float = fight.half(1)
		g.global_alpha = 0.5
		gfx.rect(375.0, them_y - h, 13.0, h * 2.0, "#9fd8ff")
		g.global_alpha = 1.0
		if not bool(load["sent"]):
			var y: float = clampf(them_y, 66.0, 214.0)
			var n: int = _percent()
			_window(gfx, 306.0, y, 92.0, 28.0, "#7f7bff")
			gfx.mid("MISE A JOUR", 306.0, y - 10.0, "#ffffff")
			gfx.rect(266.0, y + 3.0, 52.0, 6.0, "#2b2a5c")
			gfx.rect(266.0, y + 3.0, 0.52 * float(n), 6.0, "#7f7bff")
			gfx.draw_text("%d%%" % n, 323.0, y + 2.0, "#b9b6ff")
	if attack == "undo" and (fight.is_cheat_active("qwen") or not undo.is_empty()):
		var down: bool = not undo.is_empty()
		for b in fight.balls: # the keys never hide the ball
			if renderer.ball_draw_pos(b).distance_to(Vector2(308.0, keys_y)) < 40.0:
				g.global_alpha = 0.3
		_key(gfx, 292.0, keys_y, 34.0, "CTRL", down, undo_left > 0)
		_key(gfx, 326.0, keys_y, 18.0, "Z", down, undo_left > 0)
		if not down and undo_left > 1:
			gfx.draw_text("X%d" % undo_left, 341.0, keys_y - 3.0, "#b9b6ff")
		g.global_alpha = 1.0
		if down:
			var at: Vector2 = renderer.ball_draw_pos(undo["ball"])
			gfx.light(func() -> void:
				for i in range(4): # arrows that run backwards
					var k: float = fposmod(now * 5.0 - float(i) * 0.25, 1.0)
					g.global_alpha = 0.7 * (1.0 - k)
					gfx.rect(at.x - 10.0 - k * 26.0, at.y - 4.0 + k * 3.0, 2.0, 8.0 - k * 6.0, "#ffd34d")
			)
			g.global_alpha = 1.0
	if not bar.is_empty():
		var u: float = clampf(float(bar["t"]) / float(bar["all"]), 0.0, 1.0)
		var at := Vector2(lerpf(330.0, 48.0, u), lerpf(float(bar["y0"]), float(bar["to"]), minf(1.0, u * 1.6)))
		gfx.light(func() -> void:
			g.global_alpha = 0.35
			for i in range(5):
				gfx.rect(at.x + 26.0 + float(i) * 7.0, at.y - 6.0 + float(i), 5.0, 12.0 - float(i) * 2.0, "#615ced")
		)
		g.global_alpha = 1.0
		_window(gfx, at.x, at.y, 50.0, 15.0, "#ffd34d")
		gfx.rect(at.x - 25.0, at.y - 7.5, 50.0, 15.0, "#5b56d6")
		gfx.rect(at.x - 25.0 + fposmod(now * 90.0, 46.0), at.y - 7.5, 4.0, 15.0, "#8f8bff")
		gfx.mid("MAJ 100%", at.x, at.y - 3.0, "#ffffff")
	if not stuck.is_empty():
		var h: float = fight.half(0)
		var y: float = float(stuck["y"])
		g.global_alpha = 0.7
		gfx.rect(11.0, y - h - 2.0, 14.0, h * 2.0 + 4.0, "#9fd8ff")
		g.global_alpha = 1.0
		gfx.draw_text("37%", 31.0, y - 3.0, "#9fd8ff")

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if attack != "grand":
		return
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var h: float = fight.half(1)
	var them_y: float = renderer.boss_draw_y()
	gfx.light(func() -> void:
		g.global_alpha = 0.25
		for i in range(4):
			var u: float = fposmod(now * 1.6 + float(i) / 4.0, 1.0)
			gfx.rect(374.0 - u * 16.0, them_y - h * (1.0 + u * 0.4), 1.0, h * 2.0 * (1.0 + u * 0.4), "#615ced")
	)
	g.global_alpha = 1.0
	gfx.draw_text("V" + _ver_str(), 352.0, them_y - 2.0, "#b9b6ff")
