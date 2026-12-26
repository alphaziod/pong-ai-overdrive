class_name HunyuanCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:614-623 (hunyuan / TIRAGE).

# By level: chances of a common, an epic, a legendary draw, and how strong the legendary one is.
const ODDS: Array[Array] = [[0.6, 0.3], [0.34, 0.33], [0.25, 0.35], [0.12, 0.38], [0.0, 0.45]]
const LEGEND: Array[float] = [1.15, 1.25, 1.5, 1.5, 1.6]
const WAVE: Array[float] = [170.0, 220.0, 250.0, 290.0, 320.0]

const COLORS: Array[String] = ["#9fb0c8", "#b06bff", "#ffd34d"]
const LABELS: Array[String] = ["COMMUN", "EPIQUE", "LEGENDAIRE !"]

var forced_k: int = -1

func id() -> String:
	return "hunyuan"

func start(fight: OverdriveFight) -> void:
	for b in fight.balls:
		b.meta.erase("hy_luck")
		b.meta.erase("hy_wave")

func stop(fight: OverdriveFight) -> void:
	start(fight)

func clear(fight: OverdriveFight) -> void:
	start(fight)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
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
		if luck != 0 or b.x < 300.0:
			continue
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

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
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
