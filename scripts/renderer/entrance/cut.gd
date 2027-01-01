extends RefCounted

# Both sides of a scene change end on the same line, even at different frame rates.
const INK := Color("#080818")
const ANGLE := -0.164
const CENTRE := Vector2(200, 145)
const GAP_PX := 192.0

static func shutters(g: Canvas2D, open: float, color: Color, light: bool) -> void:
	if open >= 1.0:
		return
	g.save()
	if light:
		g.global_alpha = 1.0 - open
		g.set_fill(INK)
		g.fill_rect(-28, 0, 456, 256)
		g.restore()
		return
	g.translateXY(CENTRE.x, CENTRE.y)
	g.rotateRad(ANGLE)
	var gap := GAP_PX * open
	color = Color("#d9edff").lerp(color, smoothstep(0, 0.12, open))
	for side in [-1, 1]:
		g.save()
		g.scaleXY(side, side)
		g.translateXY(0, gap)
		g.set_fill(INK)
		g.fill_rect(-270, -0.5, 540, 200)
		g.set_fill(color.darkened(0.82))
		g.fill_rect(-270, 1, 540, 16)
		g.set_fill(color)
		g.fill_rect(-270, 0, 540, 3)
		g.fill_rect(-270, 8, 540, 0.8)
		for i in 12:
			var x := fposmod(i * 53.0 + 170.0 * open, 636.0) - 318.0
			g.fill_rect(x, 5, 16 + i % 4 * 11, 1)
		g.set_fill(Color.WHITE)
		g.fill_rect(-270, 0, 540, 1.25)
		g.restore()
	flare(g, Vector2.ZERO, 44.0 * (1.0 - smoothstep(0, 0.14, open)), Color.WHITE)
	g.restore()

static func flare(g: Canvas2D, centre: Vector2, radius: float, color: Color) -> void:
	if radius < 0.5:
		return
	g.save()
	g.translateXY(centre.x, centre.y)
	g.rotateRad(ANGLE)
	g.set_fill(color)
	for i in 4:
		g.begin_path()
		g.move_to(-radius * 0.065, 0)
		g.line_to(0, radius * (0.54 if i % 2 == 0 else 1.0))
		g.line_to(radius * 0.065, 0)
		g.fill()
		g.rotateRad(PI * 0.5)
	g.restore()
