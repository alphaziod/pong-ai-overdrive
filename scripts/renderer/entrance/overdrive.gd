extends RefCounted

const Cut = preload("cut.gd")
const RED := Color("#ff284b")
const WORD := "OVERDRIVE"
const CLOSE_SEC := 0.31

# The existing growl drives the lettering. The last hit closes the same cut
# that will open onto the portrait at the actual audio drop.
static func draw(view: PongArenaRenderer, t: float, left: float, power: float) -> void:
	var g := view.canvas
	var gfx := view.gfx
	var light: bool = view.game.light_mode
	var push := smoothstep(0.0, 1.0, t / maxf(0.01, t + left))
	g.save()
	g.translateXY(200, 128)
	g.rotateRad(Cut.ANGLE)
	g.set_fill("#130616")
	g.fill_rect(-270, -195, 540, 390)
	for side in [-1, 1]:
		g.save()
		g.scaleXY(side, side)
		g.set_fill("#440723")
		g.fill_rect(-270, 0, 540, 63)
		g.set_fill(RED)
		g.fill_rect(-270, 60, 540, 3)
		g.fill_rect(-270, 68, 540, 1)
		if not light:
			for i in 35:
				var x := fposmod(float(i * 113) + (t * 150 + push * 240) * (1 + i % 4), 710.0) - 360
				g.global_alpha = 0.23 + 0.12 * (i % 5)
				g.fill_rect(x, 5 + (i * 41) % 147, 16 + (i * 37) % 92, 0.5 + (i % 3))
			g.global_alpha = 1
		g.restore()
	var zoom := 1.0 if light else 0.86 + push * 0.14 + 0.018 * power
	g.scaleXY(zoom, zoom)
	var z := 385.0 / gfx.raw_text_width(WORD)
	var x := -192.5
	for i in WORD.length():
		var w := gfx.raw_text_width(WORD[i], z)
		var pulse := 0.0 if light else CrashScene.level(t, i)
		g.save()
		g.translateXY(x + w * 0.5, 0)
		g.scaleXY(1.0, 1.02 + 0.42 * pulse)
		gfx.draw_raw_text(WORD[i], -w * 0.5 + 4, -2.5 * z + 6, "#100418", z)
		gfx.draw_raw_text(WORD[i], -w * 0.5 + 2, -2.5 * z + 3, RED, z)
		gfx.draw_raw_text(WORD[i], -w * 0.5, -2.5 * z, "#fff3cf", z)
		g.restore()
		x += w + z
	g.restore()
