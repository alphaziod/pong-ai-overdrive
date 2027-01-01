class_name LegacyGLMCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:181-196 (glm / SERVEUR SATURE).

# By level: how many times one ball lags, how long, how far it jumps, and how fast it comes back.
const LAGS: Array[int] = [1, 1, 1, 2, 3]
const HANG: Array[float] = [0.6, 0.5, 0.42, 0.34, 0.28]
const JUMP: Array[int] = [20, 30, 65, 80, 90]
const RUSH: Array[float] = [1.0, 1.0, 1.0, 1.12, 1.25]

var jumps: Array[Dictionary] = []
var forced_rand_dx: int = -1
var forced_dur: float = -1.0
var done_balls: int = 0

func id() -> String:
	return "glm"

func start(fight: OverdriveFight) -> void:
	jumps.clear()
	done_balls = 0
	for b in fight.balls:
		b.meta.erase("glm_hangs")
		b.meta.erase("glm_hang")

func stop(fight: OverdriveFight) -> void:
	for b in fight.balls:
		b.meta.erase("glm_hang")

func outplayed(_fight: OverdriveFight) -> bool:
	return true

func clear(fight: OverdriveFight) -> void:
	start(fight)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	var max_balls: int = 1 if lv < 3 else 2
	var any_hang: bool = false
	for b in fight.balls:
		if not fight.coming(b):
			b.meta["glm_hangs"] = 0
			b.meta.erase("glm_hang")
			continue
		var hangs: int = int(b.meta.get("glm_hangs", 0))
		var hang: Dictionary = b.meta.get("glm_hang", {})
		var can_start: bool = hangs == 0 and b.x > 300.0 and done_balls < max_balls
		if hang.is_empty() and (can_start or (hangs > 0 and hangs < LAGS[lv] and b.x < (240.0 if hangs == 1 else 185.0) and fight.ball_left(b) > 0.45)):
			if hangs == 0:
				done_balls += 1
			var v: float = maxf(1.0, absf(b.vx))
			var rush: float = minf(RUSH[lv], maxf(1.0, 780.0 / v)) if hangs == 0 else 1.0
			var r_dx: float = float(forced_rand_dx) if forced_rand_dx >= 0 else float(fight.rng.next_int(JUMP[lv]))
			var tx: float = maxf(b.x - 95.0 - r_dx, 24.0 + v * rush * 0.4)
			var t_fly: float = maxf(0.0, (b.x - tx) / v)
			var h: float = 192.0
			var u: float = fposmod(b.y + b.vy * t_fly - 50.0, 2.0 * h)
			var dur: float = forced_dur if forced_dur > 0.0 else (HANG[lv] + fight.rng.next() * 0.3)
			b.meta["glm_hangs"] = hangs + 1
			hang = {
				"x": b.x,
				"y": b.y,
				"X": minf(tx, b.x),
				"Y": 50.0 + (2.0 * h - u if u > h else u),
				"vy": (-b.vy if u > h else b.vy) * rush,
				"vx": b.vx * rush,
				"t": dur,
			}
			b.meta["glm_hang"] = hang
			fight.emit_sfx("alarm")
			fight.emit_word("503", "#5f8dff", 4.0, 90.0)
		if hang.is_empty():
			continue
		any_hang = true
		var q_t: float = float(hang["t"])
		var k: float = clampf(1.15 - q_t / 0.5, 0.3, 1.0)
		b.x = float(hang["x"]) + (fight.extra_rng.next() - 0.5) * 9.0 * k
		b.y = float(hang["y"]) + (fight.extra_rng.next() - 0.5) * 4.0 * k
		b.trail.clear()
		if fight.extra_rng.next() < dt * 14.0:
			fight.emit_sfx("move")
		q_t -= dt
		hang["t"] = q_t
		if q_t > 0.0:
			continue
		jumps.append({"x": float(hang["x"]), "y": float(hang["y"]), "X": float(hang["X"]), "Y": float(hang["Y"]), "t": 0.3})
		b.x = float(hang["X"])
		b.y = float(hang["Y"])
		b.vy = float(hang["vy"])
		b.vx = float(hang["vx"])
		b.trail.clear()
		b.meta.erase("glm_hang")
		fight.emit_bang(b.x, b.y, "#ffffff", 2)
		fight.emit_glitch(0.12)
		fight.emit_sfx("zap")
	if done_balls >= max_balls and not any_hang and fight.active_cheats.has("glm"):
		var still_mid: bool = fight.balls.any(func(o: PongBall) -> bool: return fight.coming(o) and int(o.meta.get("glm_hangs", 0)) > 0 and int(o.meta.get("glm_hangs", 0)) < LAGS[lv])
		if not still_mid:
			fight.active_cheats["glm"] = minf(float(fight.active_cheats["glm"]), 0.05)

	var kept: Array[Dictionary] = []
	for j in jumps:
		j["t"] = float(j["t"]) - dt
		if float(j["t"]) > 0.0:
			kept.append(j)
	jumps = kept

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	for j in jumps:
		var k: float = float(j["t"]) / 0.3
		var jx: float = float(j["x"])
		var jy: float = float(j["y"])
		var jX: float = float(j["X"])
		var jY: float = float(j["Y"])
		for i in range(9):
			var u: float = float(i) / 8.0
			if u < 1.0 - k:
				continue
			var x: float = jx + (jX - jx) * u
			var y: float = jy + (jY - jy) * u
			g.global_alpha = 0.75 * k
			var o: float = sin(float(i * 7) + floor(now * 22.0) * 3.0) * 7.0
			gfx.rect(x - 6.0 + o, y - 3.0, 12.0, 2.0, "#22e6ff")
			gfx.rect(x - 5.0 - o, y, 12.0, 2.0, "#ffffff")
			gfx.rect(x - 6.0 + o * 0.5, y + 3.0, 10.0, 2.0, "#ff3d9a")
		g.global_alpha = 1.0
		gfx.tear(jX, jY, 64.0, 34.0, k, now)
	for b in fight.balls:
		var q: Dictionary = b.meta.get("glm_hang", {})
		if q.is_empty():
			continue
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qX: float = float(q["X"])
		var qY: float = float(q["Y"])
		var qt: float = float(q["t"])
		var k: float = clampf(1.15 - qt / 0.5, 0.3, 1.0)
		gfx.tear(qx, qy, 56.0 + 60.0 * k, 30.0 + 34.0 * k, k, now)
		if qt < 0.24:
			gfx.tear(qX, qY, 34.0, 18.0, 0.45, now + 3.0)
		gfx.mid("SERVEUR SATURE", clampf(qx, 60.0, 330.0), qy - 21.0 if qy > 70.0 else qy + 17.0, "#9db8ff")
		if qt < 0.24:
			for corner in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
				var m: float = corner[0]
				var n: float = corner[1]
				gfx.rect(qX + m * 8.0 - (4.0 if m > 0.0 else 0.0), qY + n * 8.0, 4.0, 1.4, "#9db8ff")
				gfx.rect(qX + m * 8.0 - (1.4 if m > 0.0 else 0.0), qY + n * 8.0 - (3.0 if n > 0.0 else 0.0), 1.4, 4.0, "#9db8ff")
	g.global_alpha = 1.0
