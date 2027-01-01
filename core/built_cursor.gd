class_name BuiltCursor
extends RefCounted
# Intentional (owner): the pointer is hidden during Pong. A trick that needs aiming builds its own, piece by
# piece, where the mouse already is, and takes it apart at the end.

const BUILD: float = 0.9 # seconds
const BREAK: float = 0.4
const N: int = 8 # pieces per side
const CORE: float = 0.36 # the part of the picture that is not just a halo
const BIG: float = 5.0 # built large, then it shrinks to its real size

# k: 0 = in pieces, 1 = whole. w = width of the whole pointer.
static func draw(gfx: ArcadeGfx, g: Canvas2D, tex: Texture2D, x: float, y: float, w: float, k: float) -> void:
	if tex == null or k <= 0.0:
		return
	g.image_smoothing = true
	if k >= 1.0:
		g.draw_image(tex, x - w * 0.5, y - w * 0.5, w, w)
		g.image_smoothing = false
		return
	var big: float = lerpf(BIG, 1.0, smoothstep(0.72, 1.0, k))
	var side: float = w * CORE * big
	var part: float = side / float(N)
	var from: float = float(tex.get_width()) * (1.0 - CORE) * 0.5
	var cut: float = float(tex.get_width()) * CORE / float(N)
	for i in range(N * N):
		var cx: float = float(i % N)
		var cy: float = float(i / N)
		var late: float = fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0) # each piece has its own moment
		var u: float = clampf((k - late * 0.45) / 0.25, 0.0, 1.0)
		if u <= 0.0:
			continue
		var far: float = (1.0 - u) * (1.0 - u) * side * 1.1
		var way := Vector2.from_angle(late * 40.0 + float(i))
		g.global_alpha = u
		g.draw_image_region(tex, from + cx * cut, from + cy * cut, cut, cut, x - side * 0.5 + cx * part + way.x * far, y - side * 0.5 + cy * part + way.y * far, part, part)
	g.image_smoothing = false
	g.global_alpha = 0.8
	var r: float = side * 0.5 + 3.0
	for sx in [-1.0, 1.0]: # the four corners of a selection frame
		for sy in [-1.0, 1.0]:
			gfx.rect(x + sx * r - (4.0 if sx > 0.0 else 0.0), y + sy * r, 5.0, 1.0, "#ff66ab")
			gfx.rect(x + sx * r, y + sy * r - (4.0 if sy > 0.0 else 0.0), 1.0, 5.0, "#ff66ab")
	g.global_alpha = 1.0
