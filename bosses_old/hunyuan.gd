class_name LegacyHunyuanCheat
extends BossCheat

# Hunyuan, the chaos before the world. Two tricks, never at the same time:
# - tirage: direct port of reference-2/maquette-arcade/modeles.js:614-623.
# - faille (owner, 2026-12-26): he shoots into a hole, the ball comes out on the player's side, on the opposite height, and tries to score.
#   Hard, never unfair: the way out opens before the ball gets there, and it is always the opposite of the way in.

# By level: chances of a common, an epic, a legendary draw, and how strong the legendary one is.
const ODDS: Array[Array] = [[0.6, 0.3], [0.34, 0.33], [0.25, 0.35], [0.12, 0.38], [0.0, 0.45]]
const LEGEND: Array[float] = [1.15, 1.25, 1.5, 1.5, 1.6]
const WAVE: Array[float] = [170.0, 220.0, 250.0, 290.0, 320.0]

const COLORS: Array[String] = ["#9fb0c8", "#b06bff", "#ffd34d"]
const LABELS: Array[String] = ["COMMUN", "EPIQUE", "LEGENDAIRE !"]

# The rift, by level: seconds inside, seconds of flight from the way out to the player, and how many more holes in a row.
const INSIDE: Array[float] = [0.6, 0.42, 0.32, 0.24, 0.18]
const FLIGHT: Array[float] = [0.85, 0.7, 0.6, 0.52, 0.46]
const MORE: Array[int] = [0, 0, 0, 1, 2]
const IN_X: float = 306.0
const OUT_X: float = 172.0
const HOLE: float = 21.0

var forced_k: int = -1
var done_count: int = 0
var rift: Dictionary = {} # the ball on its way through, one at a time
var scars: Array[Dictionary] = [] # holes that are closing

func id() -> String:
	return "hunyuan"

func attacks() -> Array[String]:
	return ["tirage", "faille"]

func hack() -> Array:
	return ["+ FAILLE : HAUT = BAS"] if attack == "faille" else ["+ BALLE = TIRAGE()"]

func holds_ball() -> bool:
	return bool(rift.get("inside", false))

func start(fight: OverdriveFight) -> void:
	choose(fight)
	done_count = 0
	stop(fight)

func stop(fight: OverdriveFight) -> void:
	for b in fight.balls:
		b.meta.erase("hy_luck")
		b.meta.erase("hy_wave")

func clear(fight: OverdriveFight) -> void:
	stop(fight)
	done_count = 0
	attack = ""
	_last_attack = ""
	rift.clear()
	scars.clear()

# The way out is always the opposite of the way in: this is the whole rule of the trick.
static func opposite(y: float) -> float:
	return 292.0 - y

func _hole_on(fight: OverdriveFight, y: float) -> float: # on the same side as the ball, well away from the middle
	var side: float = signf(y - 146.0) if absf(y - 146.0) > 4.0 else (-1.0 if fight.rng.next() < 0.5 else 1.0)
	return clampf(146.0 + side * (44.0 + 36.0 * fight.rng.next()), fight.top_y + 16.0, fight.low_y - 16.0) # Kimi can bring the walls closer

func _open(fight: OverdriveFight, b: PongBall, x: float, more: int) -> void:
	let_go(b)
	b.clear_miss()
	var y: float = _hole_on(fight, b.y)
	var last: bool = more == 0
	rift = {"ball": b, "inside": false, "x": x, "y": y, "more": more, "open": 0.0,
		"out_x": OUT_X if last else x + 26.0, "out_y": opposite(y), "t": INSIDE[fight.level()] if last else 0.12, "out": 0.0}

func _close(x: float, y: float, col: String) -> void:
	scars.append({"x": x, "y": y, "c": col, "t": 1.0})

func _scar_all() -> void:
	_close(float(rift["x"]), float(rift["y"]), "#b06bff")
	_close(float(rift["out_x"]), float(rift["out_y"]), "#ffd34d")
	rift.clear()

# The ball comes out even if the trick has just ended.
func always(fight: OverdriveFight, dt: float) -> void:
	for s in scars:
		s["t"] = float(s["t"]) - dt * 4.0
	scars = scars.filter(func(s: Dictionary) -> bool: return float(s["t"]) > 0.0)
	if rift.is_empty():
		return
	hold_open(fight)
	var b: PongBall = rift["ball"]
	var last: bool = int(rift["more"]) == 0
	rift["open"] = minf(1.0, float(rift["open"]) + dt * 7.0)
	rift["out"] = minf(1.0, float(rift["out"]) + dt * (4.0 if last else 9.0))
	if not bool(rift["inside"]):
		if not fight.balls.has(b) or b.vx >= 0.0 or ["ms_cat", "km_bend", "km_moon", "yi_back", "glm_hang", "rw_crow"].any(func(k: String) -> bool: return b.meta.has(k)): # another trick took it
			_scar_all()
			return
		var left: float = b.x - float(rift["x"])
		if left > absf(b.vx) * dt:
			b.vy = clampf((float(rift["y"]) - b.y) * absf(b.vx) / left, -700.0, 700.0)
			return
		fight.balls.erase(b)
		rift["inside"] = true
		fight.emit_sfx("whoosh")
		return
	rift["t"] = float(rift["t"]) - dt
	if float(rift["t"]) > 0.0:
		return
	var x: float = rift["out_x"]
	var y: float = rift["out_y"]
	var more: int = int(rift["more"]) - 1
	_scar_all()
	fight.balls.append(b)
	fight.emit_sfx("zap")
	if last: # it tries to score
		var speed: float = (x - 24.0) / FLIGHT[fight.level()]
		shoot(fight, b, x, y, speed, aim(fight, 0.0, 26.0, 80.0, 150.0))
		b.meta["feat"] = "m-hunyuan"
		b.fire = 0 # not a smash: a goal costs one PV
		fight.emit_bang(x, y, "#ffd34d", 1)
		if fight.active_cheats.has("hunyuan"):
			fight.active_cheats["hunyuan"] = minf(float(fight.active_cheats["hunyuan"]), 0.05)
	else: # out on the other side of his own half, and straight into the next hole
		shoot(fight, b, x, y, 420.0, y)
		b.fire = 0
		_open(fight, b, x - 62.0, more)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	if attack == "faille":
		if rift.is_empty() and done_count < 1:
			for b in fight.balls:
				if b.was > 0.0 and b.vx < 0.0 and b.x > IN_X + 30.0: # he has just hit it
					done_count += 1
					_open(fight, b, IN_X, fight.rng.next_int(MORE[lv] + 1))
					break
		return
	var active_drawn: bool = false
	for b in fight.balls:
		var luck: int = int(b.meta.get("hy_luck", 0))
		if not fight.coming(b):
			if luck == 3:
				fight.emit_bang(b.x, b.y, "#ffd34d", 3)
			b.meta["hy_luck"] = 0
			continue
		if (luck == 2 or (luck == 3 and lv > 3)) and fight.ball_left(b) > (0.26 if luck == 2 else 0.34): # at the top the legendary one waves too
			var wave: float = float(b.meta.get("hy_wave", 0.0)) + dt * 10.0
			b.meta["hy_wave"] = wave
			b.y = clampf(b.y + cos(wave) * WAVE[lv] * dt, 50.0, 242.0)
		if luck > 0:
			active_drawn = true
			continue
		if done_count >= 2 or b.x < 300.0:
			continue
		done_count += 1
		active_drawn = true
		var roll: float = fight.rng.next()
		var k: int = forced_k if forced_k >= 0 else (0 if roll < float(ODDS[lv][0]) else (1 if roll < float(ODDS[lv][0]) + float(ODDS[lv][1]) else 2))
		b.meta["hy_luck"] = k + 1
		b.meta["hy_wave"] = 0.0
		var mults: Array[float] = [0.55, 0.95, LEGEND[lv]]
		b.vx = -clampf(-b.vx * mults[k], 160.0, 720.0)
		if k == 2:
			b.fire = 1
		fight.emit_word(LABELS[k], COLORS[k], 3.0, 90.0)
		fight.emit_sfx("combo" if k > 1 else "power", 1)
	if done_count >= 2 and not active_drawn and fight.active_cheats.has("hunyuan"):
		fight.active_cheats["hunyuan"] = minf(float(fight.active_cheats["hunyuan"]), 0.05)

func _draw_hole(g: Canvas2D, x: float, y: float, open: float, col: String) -> void:
	g.save()
	g.unwiden(x, y) # round, even on the wide field
	g.rift(x, y, HOLE, open, col)
	g.restore()

func draw_always(_fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	var g: Canvas2D = renderer.canvas
	for s in scars:
		_draw_hole(g, float(s["x"]), float(s["y"]), smoothstep(0.0, 1.0, float(s["t"])), str(s["c"]))
	if rift.is_empty():
		return
	_draw_hole(g, float(rift["x"]), float(rift["y"]), float(rift["open"]), "#b06bff")
	_draw_hole(g, float(rift["out_x"]), float(rift["out_y"]), smoothstep(0.0, 1.0, float(rift["out"])), "#ffd34d")

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if attack == "faille":
		renderer.tell("LA BALLE RESSORT A L'OPPOSE", "#ffd34d")
		return
	for b in fight.balls:
		var luck: int = int(b.meta.get("hy_luck", 0))
		if luck > 0:
			var pos: Vector2 = renderer.ball_draw_pos(b)
			var c: String = COLORS[clampi(luck - 1, 0, 2)]
			var rays: int = luck * 3
			gfx.light(func() -> void:
				g.global_alpha = 0.35
				for i in range(rays):
					var a: float = now * 3.0 + float(i) * 6.283 / float(rays)
					for d in range(6, 13):
						gfx.rect(pos.x + cos(a) * float(d), pos.y + sin(a) * float(d), 1.0, 1.0, c)
			)
	g.global_alpha = 1.0
