class_name LegacyGrokCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/overdrive.js:211, 217-229, 297-300 (grok / MODE TROLL).
# Ball stops in mid-air ("LOL"), turns sharply ("NOPE"), zigzags drunk ("HIPS !"), or shows fake death once in Phase 2.

# By level: gags he knows, and how many he plays on one ball.
const KNOWN: Array[int] = [1, 2, 3, 3, 3]
const CHAIN: Array[int] = [1, 1, 1, 2, 3]
const TURN: Array[int] = [50, 90, 130, 170, 190]
# Intentional (owner): the last gag always leaves this long to react, however fast the ball is.
const LEAST: float = 0.42
const FAR: float = 350.0 # his first gag, when he plays several
const GAP: float = 17.0 # two gags on one ball need this much room, else he plays fewer

var lied: bool = false
var lie: float = 0.0
var forced_gag: String = ""
var done_balls: int = 0

func id() -> String:
	return "grok"

func start(fight: OverdriveFight) -> void:
	done_balls = 0
	if fight.rage and not lied:
		lied = true
		lie = 1.5
		for b in fight.balls:
			b.meta["grok_stuck"] = 1.5

func clear(fight: OverdriveFight) -> void:
	lied = false
	lie = 0.0
	done_balls = 0
	for b in fight.balls:
		b.meta.erase("grok_stuck")
		b.meta.erase("grok_gag")
		b.meta.erase("grok_n")
		b.meta.erase("grok_drunk")
		b.meta.erase("grok_off")

func _hips(b: PongBall, dt: float) -> void:
	var end_x: float = 24.0 + absf(b.vx) * 0.45
	var was: float = float(b.meta.get("grok_off", 0.0))
	var base: float = b.y - was
	if base < 54.0 or base > 238.0:
		b.vy = absf(b.vy) * (1.0 if base < 54.0 else -1.0)
		base = clampf(base, 54.0, 238.0)
	var drunk: float = float(b.meta.get("grok_drunk", 0.0)) + dt
	b.meta["grok_drunk"] = drunk
	var k: float = clampf((b.x - end_x) / 60.0, 0.0, 1.0) * clampf(drunk * 5.0, 0.0, 1.0)
	b.y = clampf(base + sin(drunk * 15.0) * 34.0 * k, 54.0, 238.0)
	b.meta["grok_off"] = b.y - base
	if b.x <= end_x:
		b.y = base
		b.meta["grok_off"] = 0.0
		b.meta["grok_gag"] = "done"

func always(fight: OverdriveFight, dt: float) -> void:
	if lie > 0.0 and lie <= dt: # once the joke is over, not before
		fight.feat("lie")
	lie -= dt
	var lv: int = fight.level()
	var max_balls: int = 1 if lv < 3 else 2
	var grok_on: bool = fight.is_cheat_active("grok")
	var any_active: bool = false
	for b in fight.balls:
		var stuck: float = float(b.meta.get("grok_stuck", 0.0))
		if stuck > 0.0:
			any_active = true
			b.x -= b.vx * dt
			b.y -= b.vy * dt
			stuck -= dt
			b.meta["grok_stuck"] = stuck
			if stuck <= 0.0 and (b.vx >= 0.0 or fight.ball_left(b) >= LEAST - 0.02): # the fake death can stop a ball right in front of the player
				var sign_y: float = -1.0 if fight.rng.next() < 0.5 else 1.0
				b.vy = sign_y * (70.0 + float(fight.rng.next_int(TURN[lv])))
				fight.emit_sfx("whoosh")
			continue
		var chain: int = CHAIN[lv]
		var at: float = maxf(clampf(24.0 - b.vx * 0.5, 140.0, 300.0), 24.0 - b.vx * LEAST) # where the last gag is played
		if chain > 1:
			at = maxf(120.0, 24.0 - b.vx * (LEAST + 0.01))
			chain = clampi(int((FAR - at) / GAP) + 1, 1, chain)
		if b.vx > 0.0:
			b.meta["grok_gag"] = ""
			b.meta["grok_off"] = 0.0
			b.meta["grok_n"] = 0
		elif grok_on and str(b.meta.get("grok_gag", "")).is_empty():
			var n: int = int(b.meta.get("grok_n", 0))
			if n == 0 and (b.x < 310.0 or done_balls >= max_balls):
				b.meta["grok_gag"] = "none"
			else:
				if n == 0:
					done_balls += 1
				var pool: Array = ["stop", "turn", "hips"]
				var pick: String = forced_gag if not forced_gag.is_empty() else str(pool[fight.rng.next_int(KNOWN[lv])])
				if forced_gag.is_empty() and CHAIN[lv] > 1: # never the same twice, and the drunk one comes last
					if n == 0:
						pick = str(pool[fight.rng.next_int(2)])
					elif pick == str(b.meta.get("grok_last", "")) or (pick == "hips" and n < chain - 1):
						pick = "turn" if str(b.meta.get("grok_last", "")) == "stop" else "stop"
				b.meta["grok_last"] = pick
				b.meta.erase("km_bend")
				b.meta["grok_gag"] = pick
				if pick == "hips":
					b.meta["grok_drunk"] = 0.0
					b.meta["grok_off"] = 0.0
					fight.emit_word("HIPS !", "#ffffff", 4.0, 90.0)
					fight.emit_sfx("laugh")
		var gag: String = str(b.meta.get("grok_gag", ""))
		if gag == "hips":
			any_active = true
			_hips(b, dt)
		elif gag == "stop" or gag == "turn":
			any_active = true
		if CHAIN[lv] > 1:
			at = lerpf(at, maxf(at, FAR), maxf(0.0, float(chain - 1 - int(b.meta.get("grok_n", 0)))) / float(chain))
		if (gag == "stop" or gag == "turn") and b.x < at:
			if gag == "stop":
				b.meta["grok_stuck"] = 0.45
				fight.emit_word("LOL", "#ffffff", 4.0, 90.0)
			else:
				var sy: float = signf(b.vy)
				if sy == 0.0:
					sy = 1.0
				b.vy = -sy * (90.0 + float(fight.rng.next_int(TURN[lv])))
				fight.emit_word("NOPE", "#ffffff", 4.0, 90.0)
			b.meta["grok_n"] = int(b.meta.get("grok_n", 0)) + 1
			b.meta["grok_gag"] = "" if grok_on and forced_gag.is_empty() and int(b.meta["grok_n"]) < chain else "done"
			fight.emit_sfx("laugh")
			fight.emit_bang(b.x, b.y, "#aeb9c9", 2)
	if grok_on and lie <= 0.0 and done_balls >= max_balls and not any_active and fight.active_cheats.has("grok"):
		fight.active_cheats["grok"] = minf(float(fight.active_cheats["grok"]), 0.05)

func draw_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var star_cols: Array = [ArcadeGfx.P["sun"], ArcadeGfx.N["mg"], ArcadeGfx.N["cy"]]
	for b in fight.balls:
		var pos: Vector2 = renderer.ball_draw_pos(b)
		if str(b.meta.get("grok_gag", "")) == "hips":
			gfx.light(func() -> void:
				g.global_alpha = 0.6
				for q in range(3):
					var u: float = now * 4.0 + float(q) * 2.1
					gfx.rect(pos.x + cos(u) * 10.0, pos.y - 8.0 + sin(u) * 3.0, 2.0, 2.0, star_cols[q])
			)
		if float(b.meta.get("grok_stuck", 0.0)) > 0.0 and lie <= 0.0:
			gfx.mid("LOL", pos.x, pos.y - 16.0, "#ffffff" if fposmod(now * 12.0, 2.0) < 1.0 else "#aeb9c9")
	g.global_alpha = 1.0

func draw_post_always(fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	if lie > 0.0 and not fight.over and fight.outcome.is_empty():
		if lie > 0.5:
			renderer._draw_verdict("TU ES MORT", "#c2182f", clampf((1.5 - lie) * 5.0, 0.0, 1.0))
		else:
			renderer._draw_verdict("JE DECONNE", "#ffffff", clampf(lie * 4.0, 0.0, 1.0))
			renderer.gfx.img("grok", 186.0, 146.0)
