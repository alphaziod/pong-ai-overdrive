class_name LegacyKimiCheat
extends BossCheat
# Kimi compacts the arena (owner, 2026-12-25). He does not shrink the player's paddle any more: no fun (owner, 2026-12-26).
# - presse: a hydraulic press divides the height of the arena by 1.5, for 3 exchanges.
# - fantome: a clumsy ghost runs late after the ball. If it catches it, it flies back
#   and throws it hard, on a curve (owner, 2026-12-26: the soft ball was a gift).
#   It stays until it gets a smash in the face. Never together with the press.
# - orbite (owner, 2026-12-26): his moon catches his shot, spins it around, then flings it at the player.
#   It always leaves straight on, the way it was turning, and the ring is golden on the last lap: that is how to read it.
#   Intentional (owner): it turns like real gravity. Over the moon it falls around it from the top, under it from the bottom. It never turns back.
#   Intentional (owner): it must hurt. It speeds up on the last lap, and gravity still bends the shot after it leaves.

const BEND: Array[float] = [34.0, 48.0, 62.0, 58.0, 72.0] # the curve of its throws, by level. From level 3 it snakes.
const THROW_X: float = 270.0
const FACE: Array[int] = [2, 2, 3, 3, 4] # smashes in the face before the ghost leaves, by level (owner: one was too easy)
const SQUEEZE: float = 100.0 - 100.0 / 1.5
const STEEL: String = "#1746a8"

# The moon, by level: seconds for one lap, most laps before the last one, seconds of golden ring at least,
# seconds of flight to the player, and how much gravity bends the shot.
const MOON_X: float = 262.0
const ORBIT: float = 30.0
const LAP: Array[float] = [1.1, 0.8, 0.62, 0.5, 0.42]
const LAPS: Array[int] = [1, 2, 2, 3, 3]
const GOLD: Array[float] = [0.9, 0.55, 0.38, 0.3, 0.24]
const FLIGHT: Array[float] = [0.8, 0.62, 0.52, 0.46, 0.43]
const PULL: Array[float] = [0.0, 0.0, 26.0, 38.0, 50.0]
const SLING: float = 0.9 # how much faster at the end of the last lap

var moon: Dictionary = {}
var press: float = 0.0 # 0 open, 1 closed
var slam_age: float = -1.0 # V2-D08: seconds since the press shut, -1 when idle
var ghost: Dictionary = {}
var corpse: Dictionary = {} # flies away on the clock of the picture: the match may be waiting for a serve

func id() -> String:
	return "kimi"

func holds_ball() -> bool:
	return ghost.get("ball", null) != null or moon.get("ball", null) != null

func attacks() -> Array[String]:
	return ["presse", "fantome", "orbite"]

func hack() -> Array:
	return [{"presse": "+ TERRAIN / 1.5", "fantome": "+ FANTOME.LANCE()"}.get(attack, "+ LUNE.ATTRAPE(BALLE)")]

func start(fight: OverdriveFight) -> void:
	if not ghost.is_empty(): # still here: it gets angry
		attack = "fantome"
		ghost["mad"] = float(ghost["mad"]) + 0.25
		fight.emit_word("BOUH !", "#bfe0ff", 4.0, 112.0)
		return
	choose(fight)
	if attack == "fantome":
		ghost = {"x": 262.0, "y": 80.0 + fight.rng.next() * 130.0, "see": Vector2(262.0, 146.0), "t": 0.0, "dizzy": 0.0, "ball": null, "keep": 0.0, "mad": 0.0, "look": Vector2(-1.0, 0.0)}
		fight.emit_bang(262.0, float(ghost["y"]), "#bfe0ff", 2)
		fight.emit_word("BOUH !", "#bfe0ff", 4.0, 112.0)
	elif attack == "orbite" and moon.is_empty():
		moon = {"y": 146.0, "t": fight.rng.next() * 6.0, "k": 0.0, "prey": null, "ball": null, "a": 0.0, "dir": 1.0, "spin": 0.0, "laps": 0.0, "gold": false, "left": 0.0, "all": 1.0, "to": 0.0, "pull": 0.0}
		fight.emit_word("ORBITE", "#ffd34d", 3.0, 112.0)

func clear(fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	turn = 0
	ghost.clear()
	corpse.clear()
	moon.clear()
	slam_age = -1.0
	_set_press(fight, 0.0)

func step(fight: OverdriveFight, _dt: float) -> void:
	if attack == "orbite" and not moon.is_empty() and moon["prey"] == null and moon["ball"] == null and float(moon["k"]) >= 1.0:
		for b in fight.balls:
			if b.was > 0.0 and b.vx < 0.0 and b.x > MOON_X + 50.0: # he has just hit it
				_attract(fight, b)
				break
	if attack != "presse":
		return
	var b: PongBall = follow(fight)
	if b != null and turn in [1, 3]: # under pressure the ball goes faster
		b.vx = maxf(-780.0, b.vx * (1.0 + 0.25 * hardness(fight)))

func always(fight: OverdriveFight, dt: float) -> void:
	var on: bool = attack == "presse" and fight.is_cheat_active("kimi") and turn < 4
	if slam_age >= 0.0:
		slam_age += dt
		if slam_age >= FxBudget.PRESS_KICK_TIME:
			slam_age = -1.0
	if on or press > 0.0:
		var goal: float = 0.0 if not on else (0.12 if turn == 0 else 1.0) # it trembles first, then shuts on Kimi's hit
		var pace: float = 9.0 if goal < press else lerpf(2.0, 4.0, hardness(fight))
		var before: float = press
		_set_press(fight, move_toward(press, goal, pace * dt))
		if press >= 1.0 and before < 1.0:
			fight.shake = 0.6
			fight.emit_sfx("crush")
			fight.emit_sfx(FxBudget.PRESS_SFX) # V2-D08: metal grind
			slam_age = 0.0
			fight.emit_bang(200.0, fight.top_y, "#3f8cff", 2)
			fight.emit_bang(200.0, fight.low_y, "#3f8cff", 2)
		elif not on and before >= 1.0:
			fight.emit_sfx("whoosh")
		for b in fight.balls: # the press pushes the ball
			if b.y < fight.top_y + 4.0 or b.y > fight.low_y - 4.0:
				var up: bool = b.y > 146.0
				if (b.vy > 0.0) == up:
					fight._event("wall", {"x": b.x, "y": b.y})
				b.vy = -absf(b.vy) if up else absf(b.vy)
				b.y = fight.low_y - 4.0 if up else fight.top_y + 4.0
		fight.me = clampf(fight.me, fight.top_y + fight.half(0), fight.low_y - fight.half(0))
		if not fight.gift.is_empty():
			fight.gift["y"] = clampf(float(fight.gift["y"]), fight.top_y + 12.0, fight.low_y - 12.0)
	if not ghost.is_empty():
		_haunt(fight, dt)
	if not moon.is_empty():
		_orbit(fight, dt)
	for b in fight.balls:
		_bend(b)
		if b.vx < 0.0:
			b.meta.erase("km_hit")

func _set_press(fight: OverdriveFight, k: float) -> void:
	press = k
	fight.top_y = PongCore.TOP + SQUEEZE * k
	fight.low_y = PongCore.BOTTOM - SQUEEZE * k

# A straight line touches the ring at two angles: where a ball from "from" comes in, and where one going there leaves.
static func ring_angle(center: Vector2, point: Vector2, dir: float, leaving: bool) -> float:
	var to: Vector2 = point - center
	return to.angle() + acos(clampf(ORBIT / maxf(ORBIT, to.length()), 0.0, 1.0)) * dir * (-1.0 if leaving else 1.0)

func moon_at() -> Vector2:
	return Vector2(MOON_X, float(moon["y"]))

func _on_ring(a: float) -> Vector2:
	return moon_at() + Vector2.from_angle(a) * ORBIT

# Where the ball seems to go when it leaves: gravity bends it to "to" on the way.
func _way_out() -> Vector2:
	return Vector2(24.0, float(moon["to"]) + float(moon["pull"]) * PI)

func _attract(fight: OverdriveFight, b: PongBall) -> void:
	let_go(b)
	b.clear_miss()
	b.meta["km_moon"] = true
	var y: float = b.y + b.vy * (b.x - MOON_X) / absf(b.vx) # where it would pass, walls included
	if y < fight.top_y + 4.0:
		y = 2.0 * (fight.top_y + 4.0) - y
	elif y > fight.low_y - 4.0:
		y = 2.0 * (fight.low_y - 4.0) - y
	var dir: float = -1.0 if y < float(moon["y"]) else 1.0
	moon["prey"] = b
	moon["dir"] = dir
	moon["a"] = ring_angle(moon_at(), Vector2(b.x, b.y), dir, false)

func _orbit(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	var busy: bool = moon["prey"] != null or moon["ball"] != null
	var on: bool = busy or (attack == "orbite" and fight.is_cheat_active("kimi"))
	moon["k"] = move_toward(float(moon["k"]), 1.0 if on else 0.0, dt * 3.0)
	if not on and float(moon["k"]) <= 0.0:
		moon.clear()
		return
	if not busy: # it drifts while it waits
		moon["t"] = float(moon["t"]) + dt
		moon["y"] = move_toward(float(moon["y"]), 146.0 + sin(float(moon["t"]) * 1.1) * 40.0, 90.0 * dt)
		return
	hold_open(fight)
	if moon["ball"] == null:
		var b: PongBall = moon["prey"]
		if not fight.balls.has(b) or b.vx >= 0.0 or not b.meta.has("km_moon"): # another trick took it
			b.meta.erase("km_moon")
			moon["prey"] = null
			return
		var gate: Vector2 = _on_ring(float(moon["a"]))
		var left: float = b.x - gate.x
		if left > absf(b.vx) * dt:
			b.vy = clampf((gate.y - b.y) * absf(b.vx) / left, -900.0, 900.0)
			return
		b.meta.erase("km_moon")
		fight.balls.erase(b)
		moon["prey"] = null
		moon["ball"] = b
		moon["gold"] = false
		moon["spin"] = float(moon["dir"]) * minf(TAU / LAP[lv] * 1.6, absf(b.vx) / ORBIT) # it comes in fast, then settles
		moon["laps"] = TAU * float(1 + fight.rng.next_int(LAPS[lv]))
		fight.emit_sfx("power", 1)
		return
	var dir: float = moon["dir"]
	var pace: float = TAU / LAP[lv]
	var fling: float = 1.0 + SLING * (1.0 - float(moon["left"]) / float(moon["all"])) if bool(moon["gold"]) else 1.0
	moon["spin"] = move_toward(float(moon["spin"]), dir * pace * fling, pace * 7.0 * dt)
	var turned: float = float(moon["spin"]) * dt
	moon["a"] = float(moon["a"]) + turned
	if not bool(moon["gold"]):
		moon["laps"] = float(moon["laps"]) - turned * dir
		if float(moon["laps"]) > 0.0:
			return
		moon["gold"] = true
		moon["to"] = aim(fight, 10.0, 40.0, 80.0, 150.0)
		moon["pull"] = 0.0
		var top: float = _on_ring(ring_angle(moon_at(), _way_out(), dir, true)).y
		var to: float = moon["to"]
		var room: float = minf(top, to) - 54.0 if dir < 0.0 else 238.0 - maxf(top, to)
		moon["pull"] = dir * clampf(minf(room + 12.0, (1.7 * 220.0 - absf(to - top)) / PI), 0.0, PULL[lv])
		var exit: float = ring_angle(moon_at(), _way_out(), dir, true)
		moon["left"] = fposmod((exit - float(moon["a"])) * dir, TAU)
		if float(moon["left"]) < pace * GOLD[lv] * (1.0 + SLING * 0.5):
			moon["left"] = float(moon["left"]) + TAU
		moon["all"] = moon["left"]
		fight.emit_sfx("quota")
		return
	moon["left"] = float(moon["left"]) - turned * dir
	if float(moon["left"]) > 0.0:
		return
	var b: PongBall = moon["ball"]
	var out: Vector2 = _on_ring(ring_angle(moon_at(), _way_out(), dir, true))
	moon["ball"] = null
	moon["gold"] = false
	shoot(fight, b, out.x, out.y, (out.x - 24.0) / FLIGHT[lv], float(moon["to"]))
	b.fire = 0 # a goal costs 1
	b.meta["tint"] = "#ffd34d"
	if float(moon["pull"]) != 0.0:
		b.meta["km_bend"] = {"x": out.x, "y": out.y, "to": moon["to"], "k": moon["pull"], "waves": 1.0}
	fight.balls.append(b)
	fight.shake = 0.3
	fight.emit_bang(out.x, out.y, "#ffd34d", 3)
	fight.emit_sfx("smash")

func _haunt(fight: OverdriveFight, dt: float) -> void:
	var h: float = minf(1.0, hardness(fight) + float(ghost["mad"]))
	ghost["t"] = float(ghost["t"]) + dt
	var at := Vector2(float(ghost["x"]), float(ghost["y"]))
	for b in fight.balls:
		if b.fire != 0 and b.vx > 0.0 and at.distance_to(Vector2(b.x, b.y)) < 17.0 and not b.meta.has("km_hit"): # the only way to get rid of it
			b.meta["km_hit"] = true
			ghost["hits"] = int(ghost.get("hits", 0)) + 1
			if int(ghost["hits"]) < FACE[fight.level()]:
				ghost["dizzy"] = 0.5
				fight.emit_bang(at.x, at.y, "#bfe0ff", 2)
				fight.emit_word("MEME PAS MAL !", "#bfe0ff", 3.0, 112.0)
				fight.emit_sfx("couac")
				return
			if ghost["ball"] != null:
				_throw(fight, at)
			corpse = ghost.duplicate()
			corpse["from"] = -1.0
			ghost.clear()
			fight.shake = 0.5
			fight.emit_bang(at.x, at.y, "#bfe0ff", 4)
			fight.emit_word("DANS LA FIGURE !", "#bfe0ff", 3.0, 112.0)
			fight.feat("m-kimi")
			fight.emit_sfx("boom")
			return
	if ghost["ball"] != null:
		ghost["keep"] = float(ghost["keep"]) - dt
		at = at.move_toward(Vector2(THROW_X, clampf(at.y, 80.0, 212.0)), 420.0 * dt) # it goes far away to throw
		ghost["x"] = at.x
		ghost["y"] = at.y
		if float(ghost["keep"]) <= 0.0:
			_throw(fight, at)
		return
	var prey: PongBall = null
	for b in fight.balls:
		if prey == null or at.distance_to(Vector2(b.x, b.y)) < at.distance_to(Vector2(prey.x, prey.y)):
			prey = b
	if prey == null:
		return
	var there := Vector2(prey.x, prey.y)
	ghost["look"] = (there - at).normalized()
	ghost["see"] = (ghost["see"] as Vector2).lerp(there, 1.0 - exp(-lerpf(1.8, 4.5, h) * dt)) # it runs where the ball was
	if float(ghost["dizzy"]) > 0.0:
		ghost["dizzy"] = float(ghost["dizzy"]) - dt
		return
	var goal: Vector2 = ghost["see"]
	goal = Vector2(clampf(goal.x, 105.0, 290.0), clampf(goal.y + sin(float(ghost["t"]) * 5.0) * 14.0, 62.0, 230.0))
	at = at.move_toward(goal, lerpf(80.0, 165.0, h) * dt)
	ghost["x"] = at.x
	ghost["y"] = at.y
	if at.distance_to(there) < 13.0 and prey.fire == 0:
		if fight.rng.next() < lerpf(0.4, 0.75, h):
			ghost["ball"] = prey
			ghost["keep"] = 0.3 + maxf(0.0, THROW_X - at.x) / 420.0
			let_go(prey)
			fight.balls.erase(prey)
			fight.emit_sfx("laugh")
		else: # missed: it falls over
			ghost["dizzy"] = 0.9
			fight.emit_sfx("couac")

func _throw(fight: OverdriveFight, at: Vector2) -> void:
	var b: PongBall = ghost["ball"]
	ghost["ball"] = null
	ghost["dizzy"] = 1.0
	var lv: int = fight.level()
	var h: float = minf(1.0, hardness(fight) + float(ghost["mad"]))
	var to: float = aim(fight, 25.0, 60.0, 85.0, 140.0)
	shoot(fight, b, at.x, at.y, minf(lerpf(400.0, 580.0, h), (at.x - 24.0) / 0.42), to)
	b.fire = 0 # a goal costs 1
	var room: float = minf(minf(at.y, to) - 54.0, 238.0 - maxf(at.y, to)) if lv > 2 else (238.0 - maxf(at.y, to) if to < at.y else minf(at.y, to) - 54.0)
	var waves: float = 2.0 if lv > 2 else 1.0
	# never steeper than 1.7 up for 1 across: above, nobody can follow it
	var bend: float = clampf(minf(room + 20.0, (1.7 * (at.x - 24.0) - absf(to - at.y)) / (PI * waves)), 20.0, BEND[lv])
	b.meta["km_bend"] = {"x": at.x, "y": at.y, "to": to, "k": bend * (1.0 if to < at.y else -1.0), "waves": waves}
	b.meta["tint"] = "#bfe0ff"
	fight.balls.append(b)
	fight.shake = 0.3
	fight.emit_bang(at.x, at.y, "#bfe0ff", 3)
	fight.emit_sfx("smash")

# The ball leaves the wrong way, then comes back to where it was aimed.
static func _bend(b: PongBall) -> void:
	if b.vx > 0.0 and str(b.meta.get("tint", "")) in ["#bfe0ff", "#ffd34d"]:
		b.meta.erase("tint")
	if not b.meta.has("km_bend"):
		return
	if b.vx > 0.0:
		b.meta.erase("km_bend")
		return
	on_curve(b, b.meta["km_bend"])

static func on_curve(b: PongBall, c: Dictionary) -> void:
	var all: float = maxf(1.0, float(c["x"]) - 24.0)
	var u: float = clampf((float(c["x"]) - b.x) / all, 0.0, 1.0)
	b.y = clampf(bend_y(c, u), 50.0, 242.0)
	b.vy = (bend_y(c, minf(1.0, u + 0.01)) - bend_y(c, u)) * 100.0 * absf(b.vx) / all

static func bend_y(c: Dictionary, u: float) -> float:
	return lerpf(float(c["y"]), float(c["to"]), u) + float(c["k"]) * sin(u * PI * float(c["waves"]))

# ---------- drawing ----------
func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if press > 0.0:
		_draw_press(fight, renderer.gfx, renderer.canvas, now)
	if fight.level() < 2: # at the beginning the curve is shown
		for b in fight.balls:
			if b.meta.has("km_bend"):
				var c: Dictionary = b.meta["km_bend"]
				renderer.canvas.global_alpha = 0.6
				for i in range(1, 32):
					var u: float = float(i) / 32.0
					var x: float = lerpf(float(c["x"]), 24.0, u)
					if x < b.x - 8.0:
						renderer.gfx.rect(x, clampf(bend_y(c, u), 50.0, 242.0), 3.0, 1.5, "#bfe0ff")
				renderer.canvas.global_alpha = 1.0
	if not moon.is_empty():
		_draw_moon(fight, renderer.gfx, renderer.canvas, now)
	if not ghost.is_empty():
		_draw_ghost(ghost, 0.0, fight.power() < 3, renderer.gfx, renderer.canvas, now)
	if not corpse.is_empty():
		if float(corpse["from"]) < 0.0:
			corpse["from"] = now
		var dead: float = (now - float(corpse["from"])) / 0.7
		if dead >= 1.0:
			corpse.clear()
		else:
			_draw_ghost(corpse, dead, false, renderer.gfx, renderer.canvas, now)

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	if attack == "orbite" and fight.power() < 3:
		renderer.tell("ANNEAU DORE : DERNIER TOUR", "#ffd34d")

func _draw_moon(fight: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	var k: float = smoothstep(0.0, 1.0, float(moon["k"]))
	var at: Vector2 = moon_at()
	var gold: bool = moon["gold"]
	var ring: String = "#ffd34d" if gold else "#3f8cff"
	gfx.light(func() -> void: # the ring
		for i in range(48):
			var a: float = float(i) * TAU / 48.0 + now * 0.4
			var p: Vector2 = at + Vector2.from_angle(a) * ORBIT * k
			g.global_alpha = k * (0.9 if gold else 0.45)
			gfx.rect(p.x - 0.8, p.y - 0.8, 1.6, 1.6, ring)
	)
	g.save()
	g.unwiden(at.x, at.y) # round, even on the wide field
	var r: float = 14.0 * k
	g.global_alpha = 0.22 * k
	gfx.oval(at.x, at.y, r + 5.0 + sin(now * 5.0), r + 5.0 + sin(now * 5.0), 0.0, ring)
	g.global_alpha = k
	gfx.oval(at.x, at.y, r, r, 0.0, "#4a68ad")
	gfx.oval(at.x - 1.6 * k, at.y - 1.2 * k, r * 0.88, r * 0.88, 0.0, "#e0b85a" if gold else "#a9bdea")
	for c in [[-5.0, -4.0, 3.0], [3.5, -6.0, 1.8], [2.0, 3.0, 3.6], [-6.0, 5.0, 2.0], [7.0, 0.5, 1.6]]: # the craters
		gfx.oval(at.x + float(c[0]) * k, at.y + float(c[1]) * k, float(c[2]) * k, float(c[2]) * k, 0.0, "#a87a24" if gold else "#6d87c6")
	g.restore()
	if moon["ball"] == null:
		g.global_alpha = 1.0
		return
	var a: float = moon["a"]
	if gold and fight.level() < 1: # at the beginning it shows where it goes
		var goal := Vector2(24.0, float(moon["to"]))
		var from: Vector2 = _on_ring(ring_angle(at, goal, float(moon["dir"]), true))
		g.global_alpha = 0.6
		for i in range(1, 32):
			var p: Vector2 = from.lerp(goal, float(i) / 32.0)
			gfx.rect(p.x, p.y, 3.0, 1.5, "#ffd34d")
	for i in range(10, -1, -1): # the ball and its trail
		var p: Vector2 = _on_ring(a - float(moon["spin"]) * 0.013 * float(i))
		var s: float = 5.0 - 0.32 * float(i)
		g.save()
		g.unwiden(p.x, p.y)
		g.global_alpha = 1.0 if i == 0 else 0.4 * (1.0 - float(i) / 11.0)
		gfx.oval(p.x, p.y, s, s, 0.0, ring if gold else "#35e0ff")
		if i == 0:
			gfx.oval(p.x, p.y, 3.7, 3.7, 0.0, "#ffffff")
		g.restore()
	g.global_alpha = 1.0

func _draw_press(fight: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	var tremble: float = sin(now * 60.0) * 0.8 if press < 1.0 else 0.0
	var kick: float = FxBudget.press_kick(slam_age) # V2-D08: 5 px vertical slam
	var rows: int = int(FxBudget.PRESS_SHADOW_PX / 2.0)
	for m in [-1.0, 1.0]:
		var edge: float = (fight.top_y if m < 0.0 else fight.low_y) + tremble - m * kick
		var h: float = absf(edge - (46.0 if m < 0.0 else 246.0))
		var y: float = 46.0 if m < 0.0 else edge
		gfx.rect(-ArcadeGfx.SIDE, y, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, h, "#0b1a38")
		for i in range(9): # the pistons
			gfx.rect(-10.0 + float(i) * 50.0, y, 14.0, h, "#1c3a6e")
			gfx.rect(-6.0 + float(i) * 50.0, y, 3.0, h, "#5f9bff")
		var lip: float = edge - 7.0 if m < 0.0 else edge
		gfx.rect(-ArcadeGfx.SIDE, lip, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, 7.0, "#dfeaff")
		for i in range(30):
			gfx.rect(-24.0 + float(i) * 16.0, lip + 1.0, 8.0, 5.0, STEEL)
		var shade: float = FxBudget.press_shadow(press) # V2-D08: shadow descending from the edges
		for i in range(rows):
			var a: float = shade * (1.0 - float(i) / float(rows))
			if a <= 0.0:
				continue
			var sy: float = edge + float(i) * 2.0 if m < 0.0 else edge - float(i + 1) * 2.0
			g.global_alpha = a
			gfx.rect(-ArcadeGfx.SIDE, sy, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, 2.0, FxBudget.PRESS_SHADOW_COL)
		g.global_alpha = 1.0

func _draw_ghost(who: Dictionary, dead: float, hint: bool, gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	var x: float = float(who["x"])
	var dizzy: bool = float(who["dizzy"]) > 0.0
	var y: float = float(who["y"]) + sin(now * 4.0) * 2.0
	g.global_alpha = 0.88
	if dead > 0.0: # it flies away
		g.global_alpha = 0.88 * (1.0 - dead)
		y -= dead * 42.0
	var c: String = "#dfeaff"
	gfx.oval(x, y - 3.0, 11.0, 11.0, 0.0, "#3f8cff")
	gfx.rect(x - 11.0, y - 3.0, 22.0, 13.0, "#3f8cff")
	gfx.oval(x, y - 3.0, 9.5, 9.5, 0.0, c)
	gfx.rect(x - 9.5, y - 3.0, 19.0, 12.0, c)
	for i in range(4): # the hem
		gfx.rect(x - 9.5 + float(i) * 5.0, y + 9.0, 4.0, 2.5 + sin(now * 9.0 + float(i) * 1.7) * 2.0, c)
	var holds: bool = who["ball"] != null
	var arms: float = -9.0 if holds else sin(now * 13.0) * 3.0
	gfx.rect(x - 15.0, y + arms, 5.0, 3.0, c)
	gfx.rect(x + 10.0, y - arms * (1.0 if not holds else -1.0), 5.0, 3.0, c)
	var look: Vector2 = who["look"]
	for m in [-4.0, 4.0]:
		if dizzy or dead > 0.0:
			for q in range(-2, 3):
				gfx.rect(x + m + float(q), y - 4.0 + float(q), 1.0, 1.0, "#0b1a38")
				gfx.rect(x + m + float(q), y - 4.0 - float(q), 1.0, 1.0, "#0b1a38")
		else:
			gfx.rect(x + m - 1.5 + look.x * 1.5, y - 6.0 + look.y * 1.5, 3.0, 5.0, "#0b1a38")
	gfx.rect(x - 2.0, y + 2.0, 4.0, 4.0 if holds or dizzy else 1.0, "#0b1a38")
	g.global_alpha = 1.0
	if holds:
		gfx.oval(x, y - 16.0, 5.0, 5.0, 0.0, "#35e0ff")
		gfx.oval(x, y - 16.0, 3.7, 3.7, 0.0, "#ffffff")
	elif hint and fposmod(now * 3.0, 2.0) < 1.4: # only at the beginning
		gfx.mid("SMASH !", x, y - 24.0, "#ffd34d")
