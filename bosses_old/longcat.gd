class_name LegacyLongCatCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:534-538 (longcat / TRES LONG CHAT).

# By level: how long he is, how fast he grows back, and the speed of the ball he returns (aimed from level 3).
const LONG: Array[float] = [2.4, 3.0, 4.0, 4.6, 4.7]
const REGROW: Array[float] = [0.0, 0.0, 0.0, 0.08, 0.15]
const BACK: Array[float] = [310.0, 380.0, 390.0, 430.0, 470.0]

var seg_n: float = 0.0
var h: float = 0.0
var squash: float = 0.0

func id() -> String:
	return "longcat"

func start(fight: OverdriveFight) -> void:
	seg_n = LONG[fight.level()]
	h = 0.0
	squash = 0.0
	if fight.active_cheats.has("longcat"):
		fight.active_cheats["longcat"] = minf(float(fight.active_cheats["longcat"]), 3.5)
	for b in fight.balls:
		b.meta.erase("lc_over")

func stop(fight: OverdriveFight) -> void:
	for b in fight.balls:
		b.meta.erase("lc_over")

func clear(fight: OverdriveFight) -> void:
	seg_n = 0.0
	h = 0.0
	squash = 0.0
	stop(fight)

func step(fight: OverdriveFight, dt: float) -> void:
	squash -= dt
	var lv: int = fight.level()
	seg_n = minf(LONG[lv], seg_n + REGROW[lv] * dt)
	h += clampf(seg_n * 40.0 - h, -220.0 * dt, 190.0 * dt)
	for b in fight.balls:
		var ov: float = float(b.meta.get("lc_over", 0.0))
		if not fight.coming(b) and h > 14.0 and absf(b.x - 318.0) < 8.0 and b.y > 246.0 - h - 4.0 and not (ov > 0.0):
			seg_n = maxf(0.6, seg_n - 1.0)
			squash = 0.25
			fight.emit_bang(318.0, b.y, "#29e154", 2)
			fight.emit_sfx("wall")
			if b.fire != 0 and smash_wins(fight):
				b.meta["lc_over"] = 0.2
				continue
			b.vx = -maxf(fight.pace(), minf(BACK[lv], b.vx))
			b.x = 309.0
			if lv > 2:
				shoot(fight, b, 309.0, b.y, clampf(-b.vx, 330.0, 680.0), aim(fight, 30.0, 60.0, 70.0, 130.0))
			b.clear_miss()
			fight.rally += 1
			fight.pot.append(1)
			fight.emit_word("BOING", "#29e154", 3.0, 90.0)
			fight.feat("boing")
		elif ov > 0.0:
			b.meta["lc_over"] = ov - dt

func draw(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var w: float = 10.0 if squash > 0.0 else 8.0
	var t: float = roundf(246.0 - h)
	var w1: String = "#f4fff2"
	var green: String = "#1fb546"
	gfx.rect(318.0 - w - 1.0, t, w * 2.0 + 2.0, 246.0 - t, "#0b2a12")
	gfx.rect(318.0 - w, t, w * 2.0, 246.0 - t, w1)
	gfx.rect(318.0 + w - 4.0, t, 4.0, 246.0 - t, "#c9e6c8")
	var sy: float = 240.0
	while sy > t + 22.0:
		gfx.rect(318.0 - w, sy, w - 2.0, 3.0, green)
		sy -= 13.0
	var blink_h: float = 1.0 if fposmod(now, 3.0) < 0.12 else 5.0
	for m in [-1.0, 1.0]:
		gfx.rect(318.0 + m * 7.0 - 2.0, t - 9.0, 5.0, 5.0, "#0b2a12")
		gfx.rect(318.0 + m * 7.0 - 1.0, t - 8.0, 3.0, 5.0, w1)
		gfx.rect(318.0 + m * 5.0 - 1.0, t + 2.0, 3.0, blink_h, "#0b2a12")
		gfx.rect(318.0 + m * 13.0 - 3.0, t + 8.0, 6.0, 1.0, "#c9e6c8")
		gfx.rect(318.0 + m * (w + 3.0) - 2.0, t + 15.0 + sin(now * 6.0 + m) * 2.0, 5.0, 6.0, w1)
	gfx.rect(308.0, t - 5.0, 21.0, 15.0, "#0b2a12")
	gfx.rect(309.0, t - 4.0, 19.0, 13.0, w1)
	for m in [-1.0, 1.0]:
		gfx.rect(318.0 + m * 5.0 - 1.0, t, 3.0, blink_h, "#0b2a12")
	gfx.rect(317.0, t + 5.0, 3.0, 1.0, "#ff7aa8")
	gfx.mid("UN SMASH PASSE RAREMENT A TRAVERS", 200.0, 197.0, "#9dffb0")
