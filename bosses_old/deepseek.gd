class_name LegacyDeepSeekCheat
extends BossCheat
# DeepSeek, 4000 m down (owner, 2026-12-25). Two skills of 3 exchanges, never together:
# - lanterne: the lure of a deep-sea fish lights the middle, everything else is dark. The ball keeps a faint glow and bubbles.
# - tentacules: two tentacles in his half help him like pinball flippers. They coil before they hit, and the way out is shown.
#   They also catch the player's ball and send it back themselves (owner, 2026-12-26).
# In the dark the paddles and the ball are almost hidden (owner, 2026-12-26).

const ANCHOR_X: float = 292.0
const GLOW: String = "#5b78ff"

var dark: float = 0.0 # 0 normal, 1 night
var swing_t: float = 0.0
var out: float = 0.0 # how far the tentacles came out
const REPLY: Array[float] = [0.5, 0.6, 0.75, 0.9, 1.0] # how often they send the ball back in his place, by level
const RELAY: float = 470.0 # speed from arm to arm, then to the player: 0.45 s

var plan: Dictionary = {} # the hit that is coming
var whip: Dictionary = {} # the hit that has just happened

func id() -> String:
	return "deepseek"

func attacks() -> Array[String]:
	return ["lanterne", "tentacules"]

func hack() -> Array:
	return ["+ TENTACULES = 2"] if attack == "tentacules" else ["- LUMIERE", "+ LANTERNE = 1"]

func start(fight: OverdriveFight) -> void:
	choose(fight)
	plan.clear()
	fight.emit_sfx("alarm" if attack == "lanterne" else "crush")
	if attack == "lanterne":
		fight.emit_sfx(FxBudget.HEARTBEAT_SFX) # V2-D08: low heartbeat when the night falls, no shake

func outplayed(_fight: OverdriveFight) -> bool:
	return attack == "lanterne" and dark > 0.5

func clear(_fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	turn = 0
	dark = 0.0
	out = 0.0
	plan.clear()
	whip.clear()

func step(fight: OverdriveFight, _dt: float) -> void:
	var b: PongBall = follow(fight)
	if turn >= 4:
		plan.clear()
	if attack != "tentacules":
		return
	if b != null and turn in [1, 3]:
		var v: float = absf(b.vx)
		var coil: float = lerpf(0.42, 0.24, hardness(fight))
		var relay: bool = fight.level() > (3 if turn == 1 else 2) # level 3: one ball out of two, level 4: all of them
		if relay:
			coil = 0.13
		var x: float = clampf(b.x - v * coil, 215.0, 345.0)
		var y: float = b.y + b.vy * (b.x - x) / maxf(1.0, v)
		plan = {"ball": b, "from": b.x, "x": x, "arm": 0 if y < 146.0 else 1, "to": aim(fight, 25.0, 60.0, 80.0, 150.0), "relay": relay}
	elif b != null and turn == 2 and fight.rng.next() < REPLY[fight.level()]:
		var bx: float = 250.0 + fight.rng.next() * 40.0
		var wave: float = fposmod(b.y + b.vy * (bx - b.x) / maxf(1.0, b.vx) - 50.0, 384.0)
		var by: float = 50.0 + minf(wave, 384.0 - wave)
		plan = {"ball": b, "from": b.x, "x": bx, "y": by, "arm": 0 if by < 146.0 else 1, "to": aim(fight, 25.0, 60.0, 80.0, 150.0), "back": true}
	if plan.is_empty():
		return
	var ball: PongBall = plan["ball"]
	if plan.has("back"):
		_send_back(fight, ball)
	elif not fight.balls.has(ball) or ball.vx > 0.0 or ball.x < 190.0: # too close to the player: too late
		plan.clear()
	elif ball.x <= float(plan["x"]):
		whip = {"arm": plan["arm"], "at": Vector2(ball.x, ball.y), "t": 0.0}
		if bool(plan.get("relay", false)) and ball.x > 268.0: # to the other arm, which shoots at the player
			var arm: int = 1 - int(plan["arm"])
			var meet := Vector2(minf(238.0, ball.x - 60.0), 100.0 if arm == 0 else 192.0)
			ball.vx = -RELAY
			ball.vy = (meet.y - ball.y) * RELAY / maxf(1.0, ball.x - meet.x)
			ball.fire = 0
			ball.was = -1.0
			ball.clear_miss()
			plan = {"ball": ball, "from": ball.x, "x": meet.x, "arm": arm, "to": aim(fight, 25.0, 60.0, 80.0, 140.0), "last": true}
			ball.meta["tint"] = GLOW
			fight.emit_bang(ball.x, ball.y, GLOW, 1)
			fight.emit_sfx("whoosh")
			return
		shoot(fight, ball, ball.x, ball.y, RELAY if plan.has("last") else clampf(absf(ball.vx) * 1.25, 330.0, lerpf(380.0, 600.0, hardness(fight))), float(plan["to"]))
		ball.meta["tint"] = GLOW
		plan.clear()
		fight.shake = 0.35
		fight.emit_bang(ball.x, ball.y, GLOW, 2)
		fight.emit_sfx("smash")

# The player's ball never reaches the boss: this hit is the boss's one, so the exchange goes on.
func _send_back(fight: OverdriveFight, ball: PongBall) -> void:
	if not fight.balls.has(ball) or ball.vx <= 0.0:
		plan.clear()
	elif ball.x >= float(plan["x"]):
		whip = {"arm": plan["arm"], "at": Vector2(ball.x, ball.y), "t": 0.0}
		shoot(fight, ball, ball.x, ball.y, minf(clampf(fight.pace(), 330.0, lerpf(380.0, 600.0, hardness(fight))), (ball.x - 24.0) / 0.42), float(plan["to"]))
		ball.meta["tint"] = GLOW
		plan.clear()
		turn = 3
		fight.rally += 1
		fight.pot.append(1)
		fight.shake = 0.35
		fight.emit_bang(ball.x, ball.y, GLOW, 2)
		fight.emit_sfx("smash")

func always(fight: OverdriveFight, dt: float) -> void:
	var on: bool = fight.is_cheat_active("deepseek") and turn < 4
	swing_t += dt
	dark = move_toward(dark, 1.0 if on and attack == "lanterne" else 0.0, dt * 2.2)
	out = move_toward(out, 1.0 if on and attack == "tentacules" else 0.0, dt * 2.5)
	if not whip.is_empty():
		whip["t"] = float(whip["t"]) + dt
		if float(whip["t"]) > 0.22:
			whip.clear()
	for b in fight.balls:
		if b.vx > 0.0 and b.meta.get("tint", "") == GLOW:
			b.meta.erase("tint")

func lamp() -> Vector2:
	return Vector2(200.0 + sin(swing_t * 0.9) * 36.0, 134.0 + cos(swing_t * 1.8) * 5.0)

func lamp_reach(fight: OverdriveFight) -> float:
	return lerpf(98.0, 66.0, hardness(fight))

func night(fight: OverdriveFight) -> float:
	return dark * lerpf(0.94, 0.985, hardness(fight))

# How much of the ball is left in the dark, out of the light of the lure.
func ball_seen(fight: OverdriveFight) -> float:
	return lerpf(0.36, 0.2, hardness(fight))

# ---------- drawing ----------
func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if out <= 0.0:
		return
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if not plan.is_empty(): # the way out: all of it at the beginning, only the direction later
		var ball: PongBall = plan["ball"]
		var from := Vector2(float(plan["x"]), float(plan.get("y", ball.y + ball.vy * (ball.x - float(plan["x"])) / maxf(1.0, absf(ball.vx)))))
		from.y = clampf(from.y, 50.0, 242.0)
		var end := Vector2(24.0, float(plan["to"]))
		g.global_alpha = 0.6
		for i in range(1, 30):
			if float(i) / 30.0 < lerpf(1.0, 0.4, hardness(fight)):
				var p: Vector2 = from.lerp(end, float(i) / 30.0)
				gfx.rect(p.x, p.y, 3.0, 1.0, "#a8c4ff")
		g.global_alpha = 1.0
	for arm in range(2):
		_draw_arm(gfx, g, arm, now)

func _draw_arm(gfx: ArcadeGfx, g: Canvas2D, arm: int, now: float) -> void:
	var side: float = 1.0 if arm == 0 else -1.0 # which way is the arena
	var base := Vector2(ANCHOR_X, 44.0 if arm == 0 else 248.0)
	var toward := base + Vector2(-26.0 + sin(now * 1.3 + float(arm) * 2.0) * 14.0, side * 66.0)
	var length: float = 76.0
	var coil: float = 0.0
	var stiff: float = 0.0
	if not whip.is_empty() and int(whip["arm"]) == arm:
		stiff = 1.0 - float(whip["t"]) / 0.22
		toward = toward.lerp(whip["at"], stiff)
		length = lerpf(length, base.distance_to(whip["at"]), stiff)
	elif not plan.is_empty() and int(plan["arm"]) == arm:
		var ball: PongBall = plan["ball"]
		coil = clampf(absf(float(plan["from"]) - ball.x) / maxf(1.0, absf(float(plan["from"]) - float(plan["x"]))), 0.0, 1.0)
		if plan.has("back"): # it waits, then coils when the ball is near
			coil = clampf(coil * 2.0 - 1.0, 0.0, 1.0)
		toward = toward.lerp(Vector2(ball.x, ball.y), 0.6)
		length = 96.0
	length *= out
	var dir: float = (toward - base).angle()
	var n: int = 20
	var pts: Array[Vector2] = [base]
	for i in range(1, n + 1):
		var u: float = float(i) / float(n)
		var a: float = dir + sin(now * 2.4 + u * 4.0 + float(arm) * 2.0) * 0.5 * u * (1.0 - stiff) - side * coil * u * u * 5.2
		pts.append(pts[-1] + Vector2(cos(a), sin(a)) * length / float(n))
	for ring in [[1.6, "#050b2b"], [0.0, "#2b47c0"], [-2.4, "#5b78ff"]]:
		for i in range(n + 1):
			var r: float = lerpf(9.0, 2.4, float(i) / float(n)) + float(ring[0])
			if r > 0.6:
				gfx.oval(pts[i].x, pts[i].y, r, r, 0.0, ring[1])
	for i in range(3, n, 2): # suckers
		var across: Vector2 = (pts[i] - pts[i - 1]).normalized().orthogonal() * side * lerpf(6.0, 1.5, float(i) / float(n))
		gfx.rect(pts[i].x + across.x - 1.0, pts[i].y + across.y - 1.0, 2.0, 2.0, "#c9d6ff")
	if coil > 0.0: # it is about to hit
		g.global_alpha = coil
		gfx.oval(pts[-1].x, pts[-1].y, 3.4, 3.4, 0.0, "#ffffff")
		g.global_alpha = 1.0

# Above the dark layer: the lure, thin outlines for the paddles, bubbles behind the ball.
func draw_post_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if dark <= 0.0:
		return
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var at: Vector2 = lamp()
	g.global_alpha = dark
	var top := Vector2(208.0, 46.0)
	for i in range(41): # the stalk of the fish
		var u: float = float(i) / 40.0
		var p: Vector2 = top.lerp(at, u) + Vector2(sin(u * PI) * 16.0, 0.0)
		gfx.rect(p.x, p.y, 2.0, 2.0, "#3b6f8a")
	gfx.oval(at.x, at.y, 6.5, 6.5, 0.0, "#6fe0c0")
	gfx.oval(at.x, at.y, 4.6, 4.6, 0.0, "#f2fff9")
	for spec in [[14.0, renderer.player_draw_y(), fight.half(0), ArcadeGfx.P["ok"]], [378.0, renderer.boss_draw_y(), fight.half(1), GLOW]]:
		var x: float = spec[0]
		var y: float = float(spec[1]) - float(spec[2])
		var h: float = float(spec[2]) * 2.0
		g.global_alpha = lerpf(0.3, 0.14, hardness(fight)) * dark
		gfx.rect(x, y, 8.0, 1.0, spec[3])
		gfx.rect(x, y + h, 8.0, 1.0, spec[3])
		gfx.rect(x, y, 1.0, h, spec[3])
		gfx.rect(x + 7.0, y, 1.0, h, spec[3])
	for b in fight.balls:
		for i in range(2, b.trail.size(), 3):
			var p: Vector2 = b.trail[i]
			g.global_alpha = 0.22 * dark * (1.0 - float(i) / 24.0)
			gfx.rect(p.x + sin(now * 6.0 + float(i)) * 3.0, p.y - float(i) * 0.9, 2.0, 2.0, "#bfe8ff")
	g.global_alpha = 1.0
