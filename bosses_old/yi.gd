class_name LegacyYiCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:199-208 (yi / YO-YO).

# By level: how often the string pulls the ball back, how fast it comes again, and how far from the player it aims.
const PULLS: Array[int] = [1, 1, 1, 2, 3]
const BACK: Array[float] = [400.0, 480.0, 560.0, 600.0, 640.0]
const AWAY: Array[float] = [46.0, 62.0, 80.0, 100.0, 124.0]

var cut: float = 0.0 # kept for backward compatibility; smash no longer cuts the string (owner, 2026-12-27)
var done_balls: int = 0

func id() -> String:
	return "yi"

func start(fight: OverdriveFight) -> void:
	cut = 0.0
	done_balls = 0
	for b in fight.balls:
		b.meta.erase("yi_back")
		b.meta.erase("yi_gone")

func stop(fight: OverdriveFight) -> void:
	for b in fight.balls:
		b.meta.erase("yi_back")
		b.meta.erase("yi_gone")

func clear(fight: OverdriveFight) -> void:
	cut = 0.0
	done_balls = 0
	stop(fight)

func step(fight: OverdriveFight, dt: float) -> void:
	cut = 0.0
	var lv: int = fight.level()
	var max_balls: int = 1 if lv < 3 else 2
	var any_pull: bool = false
	for b in fight.balls:
		if not fight.coming(b):
			b.meta["yi_back"] = 0.0
			b.meta["yi_gone"] = 0
			continue
		var gone: int = int(b.meta.get("yi_gone", 0))
		var back: float = float(b.meta.get("yi_back", 0.0))
		var max_pulls: int = PULLS[lv]
		var can_start: bool = gone == 0 and done_balls < max_balls
		if (can_start or (gone > 0 and gone < max_pulls)) and not (back > 0.0) and b.x < 200.0 and fight.ball_left(b) > 0.3:
			if gone == 0:
				done_balls += 1
			b.meta["yi_gone"] = gone + 1
			b.meta["yi_back"] = 0.32
			back = 0.32
			fight.emit_sfx("whoosh")
			fight.emit_word("YO !", "#00ff25", 3.0, 90.0)
		if back > 0.0:
			any_pull = true
			back -= dt
			b.meta["yi_back"] = back
			b.x = minf(345.0, b.x - 2.0 * b.vx * dt)
			if back <= 0.0:
				let_go(b)
				b.vx = -minf(BACK[lv], minf(-b.vx * 1.25, (b.x - 24.0) / 0.42))
				var aim_dir: float = -1.0 if fight.me > 146.0 else 1.0
				var target_y: float = clampf(fight.me + aim_dir * AWAY[lv], 58.0, 234.0)
				b.vy = (target_y - b.y) / fight.ball_left(b)
				b.trail.clear()
				b.meta["feat"] = "m-yi"
				fight.emit_sfx("smash")
				fight.emit_bang(b.x, b.y, "#00ff25", 1)
	if done_balls >= max_balls and not any_pull and fight.active_cheats.has("yi"):
		var still_mid: bool = fight.balls.any(func(b: PongBall) -> bool: return fight.coming(b) and int(b.meta.get("yi_gone", 0)) > 0 and int(b.meta.get("yi_gone", 0)) < PULLS[lv])
		if not still_mid:
			fight.active_cheats["yi"] = minf(float(fight.active_cheats["yi"]), 0.05)

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var them_y: float = renderer.boss_draw_y()
	if not (cut > 0.0):
		for b in fight.balls:
			var pos: Vector2 = renderer.ball_draw_pos(b)
			var back: float = float(b.meta.get("yi_back", 0.0))
			var n: int = maxi(4, roundi((372.0 - pos.x) / 4.0))
			for i in range(n):
				var u: float = float(i) / float(n)
				var sx: float = pos.x + (374.0 - pos.x) * u
				var sy: float = pos.y + (them_y - pos.y) * u + sin(u * 3.14) * (2.0 if back > 0.0 else 9.0) + sin(u * 20.0 + now * 20.0) * (1.0 if back > 0.0 else 0.0)
				gfx.rect(sx, sy, 2.0, 1.0, "#e9f4ec" if i % 2 != 0 else "#8fae98")
	for b in fight.balls:
		if float(b.meta.get("yi_back", 0.0)) > 0.0:
			var pos: Vector2 = renderer.ball_draw_pos(b)
			gfx.light(func() -> void:
				for i in range(12):
					var a: float = now * 16.0 + float(i) * 0.4
					g.global_alpha = float(i) / 16.0
					gfx.rect(pos.x + cos(a) * 11.0, pos.y + sin(a) * 11.0, 2.0, 2.0, "#00ff25")
			)
	g.global_alpha = 1.0
