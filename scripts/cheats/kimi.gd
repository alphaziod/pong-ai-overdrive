class_name KimiCheat
extends BossCheat
# Kimi compacts everything (owner, 2026-12-25). His tricks always shrink the player's paddle, plus one of these:
# - presse: a hydraulic press divides the height of the arena by 1.5, for 3 exchanges.
# - fantome: a clumsy ghost runs late after the ball. If it catches it, it throws it back softly and crooked.
#   It stays until it gets a smash in the face. Never together with the press.

const SMALL: Array[float] = [16.0, 15.0, 14.0, 13.5, 12.5] # the player's paddle, by level
const SQUEEZE: float = 100.0 - 100.0 / 1.5
const STEEL: String = "#1746a8"

var press: float = 0.0 # 0 open, 1 closed
var ghost: Dictionary = {}
var corpse: Dictionary = {} # flies away on the clock of the picture: the match may be waiting for a serve

func id() -> String:
	return "kimi"

func holds_ball() -> bool:
	return ghost.get("ball", null) != null

func attacks() -> Array[String]:
	return ["presse", "fantome"]

func hack() -> Array:
	return ["+ TERRAIN / 1.5"] if attack == "presse" else (["+ FANTOME.LANCE()"] if attack == "fantome" else ["+ RAQUETTE.COMPACTE()"])

func start(fight: OverdriveFight) -> void:
	if not ghost.is_empty():
		attack = "raquette"
		return
	choose(fight)
	if attack == "fantome":
		ghost = {"x": 262.0, "y": 80.0 + fight.rng.next() * 130.0, "see": Vector2(262.0, 146.0), "t": 0.0, "dizzy": 0.0, "ball": null, "keep": 0.0, "look": Vector2(-1.0, 0.0)}
		fight.emit_bang(262.0, float(ghost["y"]), "#bfe0ff", 2)
		fight.emit_word("BOUH !", "#bfe0ff", 4.0, 112.0)

func clear(fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	turn = 0
	ghost.clear()
	corpse.clear()
	_set_press(fight, 0.0)

func paddle_half_override(fight: OverdriveFight, side: int) -> float:
	if side == 0:
		return SMALL[fight.level()]
	return -1.0

func step(fight: OverdriveFight, _dt: float) -> void:
	if attack != "presse":
		return
	var b: PongBall = follow(fight)
	if b != null and turn in [1, 3]: # under pressure the ball goes faster
		b.vx = maxf(-780.0, b.vx * (1.0 + 0.25 * hardness(fight)))

func always(fight: OverdriveFight, dt: float) -> void:
	var on: bool = attack == "presse" and fight.is_cheat_active("kimi") and turn < 4
	if on or press > 0.0:
		var goal: float = 0.0 if not on else (0.12 if turn == 0 else 1.0) # it trembles first, then shuts on Kimi's hit
		var pace: float = 9.0 if goal < press else lerpf(2.0, 4.0, hardness(fight))
		var before: float = press
		_set_press(fight, move_toward(press, goal, pace * dt))
		if press >= 1.0 and before < 1.0:
			fight.shake = 0.6
			fight.emit_sfx("crush")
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

func _set_press(fight: OverdriveFight, k: float) -> void:
	press = k
	fight.top_y = PongCore.TOP + SQUEEZE * k
	fight.low_y = PongCore.BOTTOM - SQUEEZE * k

func _haunt(fight: OverdriveFight, dt: float) -> void:
	var h: float = hardness(fight)
	ghost["t"] = float(ghost["t"]) + dt
	var at := Vector2(float(ghost["x"]), float(ghost["y"]))
	for b in fight.balls:
		if b.fire != 0 and b.vx > 0.0 and at.distance_to(Vector2(b.x, b.y)) < 17.0: # the only way to get rid of it
			if ghost["ball"] != null:
				_throw(fight, at)
			corpse = ghost.duplicate()
			corpse["from"] = -1.0
			ghost.clear()
			fight.shake = 0.5
			fight.emit_bang(at.x, at.y, "#bfe0ff", 4)
			fight.emit_word("DANS LA FIGURE !", "#bfe0ff", 3.0, 112.0)
			fight.emit_sfx("boom")
			return
	if ghost["ball"] != null:
		ghost["keep"] = float(ghost["keep"]) - dt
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
			ghost["keep"] = 0.4
			fight.balls.erase(prey)
			fight.emit_sfx("laugh")
		else: # missed: it falls over
			ghost["dizzy"] = 0.9
			fight.emit_sfx("couac")

func _throw(fight: OverdriveFight, at: Vector2) -> void:
	var b: PongBall = ghost["ball"]
	ghost["ball"] = null
	ghost["dizzy"] = 1.0
	shoot(fight, b, at.x, at.y, clampf(fight.pace() * 0.7, 180.0, 330.0), 62.0 + fight.rng.next() * 168.0)
	b.fire = 0
	fight.balls.append(b)
	fight.emit_sfx("whoosh")

# ---------- drawing ----------
func draw(fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var h: float = fight.half(0) + 3.0
	var me_y: float = renderer.player_draw_y()
	for m in [-1.0, 1.0]:
		gfx.rect(8.0, me_y + m * h - (7.0 if m < 0.0 else 0.0), 20.0, 7.0, "#3f8cff")
		gfx.rect(10.0, me_y + m * h - (5.0 if m < 0.0 else -2.0), 16.0, 3.0, "#bfe0ff")
		var rod_y: float = fight.top_y if m < 0.0 else (me_y + h + 7.0)
		var rod_h: float = (me_y - h - 7.0 - fight.top_y) if m < 0.0 else (fight.low_y - me_y - h - 7.0)
		if rod_h > 0.0:
			gfx.rect(16.0, rod_y, 4.0, rod_h, STEEL)

func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if press > 0.0:
		_draw_press(fight, renderer.gfx, now)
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

func _draw_press(fight: OverdriveFight, gfx: ArcadeGfx, now: float) -> void:
	var tremble: float = sin(now * 60.0) * 0.8 if press < 1.0 else 0.0
	for m in [-1.0, 1.0]:
		var edge: float = (fight.top_y if m < 0.0 else fight.low_y) + tremble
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
