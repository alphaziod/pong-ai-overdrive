extends RefCounted

const Cut = preload("cut.gd")

# Optional "entrance" in Salles.SPECS can supply a room script with the same draw()
# contract. The live room is already underneath. Start closed, end transparent.
static func draw(view: PongArenaRenderer, progress: float, accent: Color) -> void:
	var g := view.canvas
	var light: bool = view.game.light_mode
	Cut.shutters(g, smoothstep(0.0, 0.78, progress), accent, light)
	if light:
		return
	var sweep := smoothstep(0.22, 0.89, progress)
	if sweep <= 0.0 or sweep >= 1.0:
		return
	g.save()
	g.global_alpha = sin(PI * sweep)
	for side in [-1, 1]:
		var y := 46.0 if side == 1 else 246.0
		var x: float = 200.0 + side * (sweep - 0.5) * ArcadeGfx.WW
		g.set_fill(accent)
		g.fill_rect(x - 64 if side > 0 else x, y - 1, 64, 2)
		Cut.flare(g, Vector2(x, y), 19, Color.WHITE)
	g.restore()

# The first service of later rounds also has a hold. Follow the real ball until
# release, without a second sprite, countdown or independent simulation clock.
static func charging(f: OverdriveFight) -> bool:
	return (f.boss and not f.auto and f.uses_guard() and f.pause_left <= 0.0
		and f.score[0] == 0 and f.score[1] == 0 and f.balls.size() == 1
		and f.balls[0].fresh and (f.intro > 0.0 or f.hold > 0.0))

static func charge(view: PongArenaRenderer) -> void:
	var f := view.fight
	if view.game.light_mode or not charging(f):
		return
	var left := maxf(f.intro, 0.0) + maxf(f.hold, 0.0)
	var k := 1.0 - smoothstep(0.0, 0.82, left)
	if k <= 0.0 or k >= 1.0:
		return
	var g := view.canvas
	var at := view.ball_draw_pos(f.balls[0])
	g.save()
	g.global_alpha = sin(PI * k)
	var radius := 7.5 + 41.0 * (1.0 - k) * (1.0 - k)
	for i in 3:
		var angle := TAU * (float(i) / 3.0 + 0.52 * k)
		g.set_stroke(Color.WHITE if i == 0 else Color("#81faff"))
		g.line_width = 1.5
		g.begin_path()
		g.arc(at.x, at.y, radius, angle, angle + 1.45)
		g.stroke()
	g.restore()
