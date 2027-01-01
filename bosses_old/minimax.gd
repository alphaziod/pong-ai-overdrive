class_name LegacyMiniMaxCheat
extends BossCheat
# MiniMax, the butcher (owner, 2026-12-25). One attack per trick:
# - boule: he catches the ball, keeps it 1, 2 or 3 s, then fires it at full speed. It swells and pulses just before.
# - coupe: his chainsaw cuts the ball in two. The halves arrive one after the other, then only one is left.
# - mur: a wall of blood in the middle of his half. The ball goes in, and comes out somewhere else on the wall.
# Never two balls and a blood ball together. He still has the giant paddle of the web version.

const WALL_X: float = 291.0
const HAND_X: float = 367.0
const FAST: Array[float] = [580.0, 690.0, 780.0, 780.0, 780.0] # the blood ball, by level
const BLOOD: String = "#ff2438"
const WORDS: Dictionary = {"boule": "BOULE DE SANG", "coupe": "DECOUPE", "mur": "MUR DE SANG"}

var done: bool = false
var held: Dictionary = {} # the ball in his hand
var wall: float = 0.0 # seconds left
var wall_age: float = 0.0
var inside: Array[Dictionary] = [] # balls crossing the wall
var saw: Dictionary = {} # the cut, for the drawing

func id() -> String:
	return "minimax"

func holds_ball() -> bool:
	return not held.is_empty() or not inside.is_empty()

func attacks() -> Array[String]:
	return ["boule", "coupe", "mur"]

func hack() -> Array:
	return [{"boule": "+ BALLE = SANG", "coupe": "+ TRONCONNEUSE(BALLE)", "mur": "+ MUR(SANG)"}.get(attack, "+ TRONCONNEUSE(BALLE)")]

func _pick(fight: OverdriveFight) -> String:
	if not forced_attack.is_empty():
		return forced_attack
	var p: int = fight.power()
	var roll: float = fight.rng.next()
	if p < 1:
		return "boule" # the first one must be easy to understand
	if p < 3:
		return "boule" if roll < 0.65 else "mur"
	return "boule" if roll < 0.55 else ("coupe" if roll < 0.8 else "mur")

func start(fight: OverdriveFight) -> void:
	var dur: float = float(fight.active_cheats.get("minimax", fight.active))
	fight.big[1] = maxf(fight.big[1], dur)
	attack = _pick(fight)
	done = false
	if attack == "mur":
		wall = dur
		wall_age = 0.0
	fight.emit_word(WORDS[attack], BLOOD, 3.0, 112.0)

func stop(fight: OverdriveFight) -> void:
	fight.big[1] = 0.0

func clear(fight: OverdriveFight) -> void:
	fight.big[1] = 0.0
	attack = ""
	held.clear()
	inside.clear()
	saw.clear()
	wall = 0.0

func spite_override(_fight: OverdriveFight) -> float:
	return 0.75

func paddle_half_override(fight: OverdriveFight, side: int) -> float:
	if side == 1 and fight.power() > 1:
		return 36.0
	return -1.0

func step(fight: OverdriveFight, _dt: float) -> void:
	if attack in ["boule", "coupe"]:
		if not done:
			hold_open(fight)
		if held.is_empty() and fight.balls.size() == 1 and inside.is_empty() and not fight.ball_hidden(): # another AI has one in hand: no third ball
			var b: PongBall = fight.balls[0]
			if b.was > 0.0 and b.vx < 0.0 and b.x > 340.0 and not b.meta.has("half"):
				if attack == "boule":
					_catch(fight, b)
				elif not done:
					_cut(fight, b)
				done = true

# These go on even if the trick has just ended: a ball is never lost in his hand.
func always(fight: OverdriveFight, dt: float) -> void:
	if not saw.is_empty():
		saw["t"] = float(saw["t"]) + dt
		if float(saw["t"]) > 0.5:
			saw.clear()
	if not held.is_empty():
		hold_open(fight)
		_hold(fight, dt)
	_wall(fight, dt)
	_halves(fight)
	for b in fight.balls:
		if b.vx > 0.0 and b.meta.has("tint") and not b.meta.has("half"):
			b.meta.erase("tint")

func _catch(fight: OverdriveFight, b: PongBall) -> void:
	fight.balls.erase(b)
	held = {"ball": b, "t": 0.0, "end": float(1 + fight.rng.next_int(3)), "tell": lerpf(0.8, 0.38, hardness(fight)), "y": fight.them, "to": 0.0, "aimed": false, "line": fight.power() < 3}
	fight.emit_bang(HAND_X, fight.them, BLOOD, 2)
	fight.emit_sfx("whoosh")

func _hold(fight: OverdriveFight, dt: float) -> void:
	held["t"] = float(held["t"]) + dt
	var t: float = float(held["t"])
	var left: float = float(held["end"]) - t
	var reach: float = 100.0 - fight.half(1)
	if left > float(held["tell"]):
		held["y"] = move_toward(float(held["y"]), 146.0 + sin(t * 2.7) * minf(52.0, reach), 300.0 * dt)
	elif not bool(held["aimed"]):
		held["aimed"] = true
		held["to"] = aim(fight, 30.0, 70.0, 95.0, 155.0)
		fight.emit_sfx("quota")
	fight.them = clampf(float(held["y"]), 146.0 - reach, 146.0 + reach)
	fight.speed = 0.0
	fight.eye = null
	fight.lag = 0.0
	if left > 0.0:
		return
	var b: PongBall = held["ball"]
	var aimed: float = float(held["to"])
	held.clear()
	shoot(fight, b, HAND_X, fight.them, FAST[fight.level()], aimed)
	b.meta["tint"] = BLOOD
	fight.balls.append(b)
	fight.hit[1] = 0.15
	fight.rally += 1
	fight.shake = 0.4
	fight.emit_bang(HAND_X, b.y, BLOOD, 3)
	fight.emit_sfx("smash")

func _cut(fight: OverdriveFight, b: PongBall) -> void:
	var v: float = clampf(absf(b.vx), 300.0, lerpf(420.0, 600.0, hardness(fight)))
	var gap: float = lerpf(0.55, 0.32, hardness(fight)) # always time to take the second half after the first one
	var up: float = 62.0 + fight.rng.next() * 60.0
	var down: float = 170.0 + fight.rng.next() * 60.0
	if fight.rng.next() < 0.5:
		var swap: float = up
		up = down
		down = swap
	var x: float = minf(b.x, HAND_X)
	var twin := fight.make_ball(x, b.y, -v, 0.0)
	saw = {"t": 0.0, "x": x, "y": b.y} # V2-D08: x kept for the light slit
	shoot(fight, b, x, b.y, v, up)
	shoot(fight, twin, x, saw["y"], 344.0 / (344.0 / v + gap), down)
	for half in [b, twin]:
		half.meta["half"] = true
		half.meta["tint"] = BLOOD
		half.meta["size"] = 0.8
	fight.balls.append(twin)
	fight.shake = 0.4
	fight.emit_bang(x, saw["y"], BLOOD, 3)
	fight.emit_word(FxBudget.COUPE_WORD, BLOOD, 3.0, 112.0) # V2-D08: DECOUPE at the cut
	fight.emit_sfx("smash")

# One half comes back to his side while the other is still there: he eats it. So one ball is left in the end.
func _halves(fight: OverdriveFight) -> void:
	var halves: Array[PongBall] = []
	for b in fight.balls:
		if b.meta.has("half"):
			halves.append(b)
	if halves.is_empty():
		return
	hold_open(fight)
	if halves.size() == 1:
		for key in ["half", "tint", "size"]:
			halves[0].meta.erase(key)
		return
	for b in halves:
		if b.vx > 0.0 and b.x > WALL_X:
			fight.balls.erase(b)
			fight.emit_bang(b.x, b.y, BLOOD, 2)
			for other in halves:
				if other != b:
					other.meta["feat"] = "m-minimax" # one is back: only the second one is missing
			return

func _wall(fight: OverdriveFight, dt: float) -> void:
	if wall > 0.0:
		wall -= dt
		wall_age += dt
		for i in range(fight.balls.size() - 1, -1, -1):
			var b: PongBall = fight.balls[i]
			if wall_age > 0.3 and b.vx > 0.0 and b.x >= WALL_X and b.x - b.vx * dt * 2.0 < WALL_X:
				var out: float = 66.0 + fight.rng.next() * 160.0
				if absf(out - b.y) < 55.0:
					out = b.y + (70.0 if b.y < 146.0 else -70.0)
				var wait: float = lerpf(0.5, 0.26, hardness(fight))
				inside.append({"ball": b, "t": wait, "all": wait, "y": out, "v": clampf(absf(b.vx), fight.pace(), 700.0)})
				fight.balls.remove_at(i)
				fight.emit_bang(WALL_X, b.y, BLOOD, 1)
				fight.emit_sfx("hit", 1)
	for i in range(inside.size() - 1, -1, -1):
		hold_open(fight)
		var o: Dictionary = inside[i]
		o["t"] = float(o["t"]) - dt
		if float(o["t"]) <= 0.0:
			var b: PongBall = o["ball"]
			inside.remove_at(i)
			shoot(fight, b, WALL_X - 6.0, float(o["y"]), float(o["v"]), aim(fight, 20.0, 60.0, 60.0, 130.0))
			b.meta["tint"] = BLOOD
			fight.balls.append(b)
			fight.rally += 1
			fight.pot.append(1)
			fight.emit_bang(WALL_X, b.y, BLOOD, 2)
			fight.emit_sfx("whoosh")

# ---------- drawing ----------
func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var h: float = fight.half(1)
	var them_y: float = renderer.boss_draw_y()
	for i in range(26):
		var y: float = them_y - h + fposmod(float(i * 37), h * 2.0)
		var l: float = 4.0 + absf(sin(now * 9.0 + float(i * 2))) * 12.0
		g.global_alpha = 0.55
		gfx.rect(377.0 - l, y, l, 3.0, "#7a0614" if i % 2 != 0 else "#c4122a")
	g.global_alpha = 1.0
	if attack == "coupe" and not done: # the warning: the chainsaw is running
		_chainsaw(gfx, 340.0 + sin(now * 70.0), them_y - 3.0 + sin(now * 53.0), now)

func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if wall > 0.0 or not inside.is_empty():
		_draw_wall(gfx, g, now)
	if not saw.is_empty():
		var u: float = float(saw["t"]) / 0.5
		var slit: float = FxBudget.slit_alpha(float(saw["t"])) # V2-D08: light slit, 0.15 s, no flash
		if slit > 0.0:
			g.global_alpha = slit
			gfx.rect(float(saw["x"]) - FxBudget.SLIT_HALF_W, float(saw["y"]) - 1.0, FxBudget.SLIT_HALF_W * 2.0, 2.0, FxBudget.SLIT_COL)
			gfx.rect(float(saw["x"]) - FxBudget.SLIT_HALF_W * 0.5, float(saw["y"]) - 0.5, FxBudget.SLIT_HALF_W, 1.0, "#ffffff")
			g.global_alpha = 1.0
		_chainsaw(gfx, 332.0 + sin(now * 80.0), float(saw["y"]) - 34.0 + 68.0 * smoothstep(0.0, 0.55, u), now)
	if held.is_empty():
		return
	var y: float = renderer.boss_draw_y()
	var left: float = float(held["end"]) - float(held["t"])
	var tell: float = float(held["tell"])
	var near_shot: float = clampf(1.0 - left / tell, 0.0, 1.0) if left < tell else 0.0
	if near_shot > 0.0 and bool(held["line"]): # only at the beginning: it shows where it goes
		var to: float = float(held["to"])
		g.global_alpha = 0.5
		for i in range(4, 34):
			var u: float = float(i) / 34.0
			gfx.rect(HAND_X - u * 344.0, y + (to - y) * u, 3.0, 1.0, BLOOD)
	var r: float = 5.5 + minf(1.5, float(held["t"]) * 1.5) + near_shot * (4.0 + sin(now * 38.0) * 1.6)
	for i in range(6): # it drips
		var fall: float = fposmod(now * 1.3 + float(i) * 0.37, 1.0)
		g.global_alpha = 0.8 * (1.0 - fall)
		gfx.rect(HAND_X - 5.0 + float(i * 2), y + r * 0.6 + fall * 26.0, 1.0, 2.0 + fall * 2.0, "#c4122a")
	g.global_alpha = 1.0
	gfx.oval(HAND_X, y, r, r, 0.0, "#7a0614")
	gfx.oval(HAND_X, y, r - 1.4, r - 1.4, 0.0, BLOOD)
	gfx.oval(HAND_X - r * 0.3, y - r * 0.35, r * 0.28, r * 0.22, 0.0, "#ffd9dd")

func _draw_wall(gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	var grown: float = clampf(wall_age / 0.3, 0.0, 1.0)
	var fade: float = clampf(wall / 0.25, 0.0, 1.0) if inside.is_empty() else 1.0
	g.global_alpha = fade
	var y: float = 46.0
	while y < 46.0 + 200.0 * grown:
		var off: float = sin(y * 0.13 + now * 3.0) * 2.2 + sin(y * 0.31 - now * 2.1) * 1.4
		gfx.rect(WALL_X - 6.0 + off, y, 12.0, 3.0, "#5c0410")
		gfx.rect(WALL_X - 4.0 + off, y, 7.0, 3.0, "#a80d22")
		gfx.rect(WALL_X - 2.0 + off, y, 2.0, 3.0, "#e8283f")
		y += 3.0
	for i in range(5):
		var fall: float = fposmod(now * 0.7 + float(i) * 0.21, 1.0)
		gfx.rect(WALL_X - 6.0 + float(i * 3), 46.0 + fall * 196.0, 1.0, 5.0, "#ff5a6b")
	for o in inside: # the way out swells before the ball comes
		var k: float = 1.0 - float(o["t"]) / float(o["all"])
		var oy: float = float(o["y"])
		g.global_alpha = 0.35 * fade
		gfx.oval(WALL_X - 3.0, oy, 11.0 + k * 8.0, 15.0 + k * 6.0, 0.0, BLOOD)
		g.global_alpha = 1.0
		gfx.oval(WALL_X - 3.0 - k * 5.0, oy, 5.0 + k * 6.0, 8.0 + k * 4.0, 0.0, BLOOD)
		gfx.oval(WALL_X - 5.0 - k * 6.0, oy, 2.0 + k * 3.0, 3.0 + k * 2.0, 0.0, "#ffd9dd")
	g.global_alpha = 1.0

func _chainsaw(gfx: ArcadeGfx, x: float, y: float, now: float) -> void:
	gfx.rect(x + 22.0, y - 6.0, 15.0, 13.0, "#2a0a08")
	gfx.rect(x + 23.0, y - 5.0, 13.0, 11.0, "#ff7a1f")
	gfx.rect(x + 26.0, y - 9.0, 8.0, 3.0, "#2b2f3a")
	gfx.rect(x + 33.0, y - 2.0, 6.0, 5.0, "#2b2f3a")
	gfx.rect(x, y - 3.0, 23.0, 7.0, "#59616f")
	gfx.rect(x + 1.0, y - 2.0, 21.0, 5.0, "#c9d2de")
	gfx.rect(x + 4.0, y, 14.0, 1.0, BLOOD)
	var run: float = fposmod(now * 60.0, 4.0)
	for i in range(6): # the teeth run along the bar
		gfx.rect(x + float(i * 4) + run - 2.0, y - 5.0, 2.0, 2.0, "#eef3f8")
		gfx.rect(x + float(i * 4) - run + 2.0, y + 4.0, 2.0, 2.0, "#eef3f8")
