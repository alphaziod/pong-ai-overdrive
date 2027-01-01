class_name Barres
extends RefCounted

# Direct port of reference-2/maquette-arcade/barres.js (all 22 foe paddles + 25 player paddles).

const PLAYER_BARS: Array[Dictionary] = [
	{"id": "b-arcenciel", "barre": "arcenciel", "nom": "ARC-EN-CIEL", "rarete": "ultra"},
	{"id": "b-pingouin", "barre": "pingouin", "nom": "PINGOUIN", "rarete": "ultra"},
	{"id": "b-gpu", "barre": "gpu", "nom": "CARTE GRAPHIQUE", "rarete": "ultra"},
	{"id": "b-galaxie", "barre": "galaxie", "nom": "GALAXIE", "rarete": "ultra"},
	{"id": "b-bleu", "barre": "bleu", "nom": "ECRAN BLEU", "rarete": "ultra"},
	{"id": "b-baguette", "barre": "baguette", "nom": "BAGUETTE", "rarete": "rare"},
	{"id": "b-laser", "barre": "laser", "nom": "SABRE LASER", "rarete": "rare"},
	{"id": "b-lave", "barre": "lave", "nom": "LAVE", "rarete": "rare"},
	{"id": "b-glace", "barre": "glace", "nom": "GLACE", "rarete": "rare"},
	{"id": "b-matrix", "barre": "matrix", "nom": "PLUIE DE CODE", "rarete": "rare"},
	{"id": "b-clavier", "barre": "clavier", "nom": "CLAVIER RGB", "rarete": "rare"},
	{"id": "b-ram", "barre": "ram", "nom": "BARRETTE DE RAM", "rarete": "rare"},
	{"id": "b-texture", "barre": "texture", "nom": "TEXTURE MANQUANTE", "rarete": "rare"},
	{"id": "b-saucisse", "barre": "saucisse", "nom": "SAUCISSE", "rarete": "rare"},
	{"id": "b-vert", "barre": "vert", "nom": "NEON VERT", "rarete": "commune"},
	{"id": "b-rose", "barre": "rose", "nom": "NEON ROSE", "rarete": "commune"},
	{"id": "b-violet", "barre": "violet", "nom": "NEON VIOLET", "rarete": "commune"},
	{"id": "b-or", "barre": "or", "nom": "NEON OR", "rarete": "commune"},
	{"id": "b-rouge", "barre": "rouge", "nom": "NEON ROUGE", "rarete": "commune"},
	{"id": "b-orange", "barre": "orange", "nom": "NEON ORANGE", "rarete": "commune"},
	{"id": "b-blanc", "barre": "blanc", "nom": "NEON BLANC", "rarete": "commune"},
	{"id": "b-bonbon", "barre": "bonbon", "nom": "SUCRE D'ORGE", "rarete": "commune"},
	{"id": "b-zebre", "barre": "zebre", "nom": "ZEBRE", "rarete": "commune"},
	{"id": "b-chantier", "barre": "chantier", "nom": "CHANTIER", "rarete": "commune"},
	{"id": "b-concombre", "barre": "concombre", "nom": "CONCOMBRE", "rarete": "commune"},
]

var gfx: ArcadeGfx
var g: Canvas2D

func _init(arcade_gfx: ArcadeGfx) -> void:
	gfx = arcade_gfx
	g = arcade_gfx.g

# barres.js:4
func in_bar(x: float, y: float, h: float, f: Callable, r: float = 4.0) -> void:
	g.save()
	g.begin_path()
	g.round_rect(x, y, 8.0, h, r)
	g.clip()
	f.call()
	g.restore()

# barres.js:5
func tube(x: float, y: float, h: float, c: String) -> void:
	gfx.pill(x, y, 8.0, h, c)
	gfx.pill(x + 1.6, y + 1.6, 4.8, h - 3.2, ArcadeGfx.N["tube"])
	gfx.pill(x + 3.1, y + 4.0, 1.8, h - 8.0, ArcadeGfx.lighter(c, 1.35))

# barres.js:6-9
func box8(x: float, y: float, h: float, c: String) -> void:
	g.set_fill(c)
	g.fill_rect(x, y, 8.0, h)

func bit(x: float, y: float, w: float, h: float, c: String) -> void:
	g.set_fill(c)
	g.fill_rect(x, y, w, h)

func bands(x: float, y: float, h: float, colors: Array, s: float = -1.0, o: float = 0.0) -> void:
	var step: float = h / float(colors.size()) if s <= 0.0 else s
	var n: float = float(colors.size()) * step
	var q: float = -fposmod(o, n)
	var i: int = 0
	while q < h:
		box8(x, y + q, step + 0.3, str(colors[i % colors.size()]))
		q += step
		i += 1

func poly(c: String, pts: Array) -> void:
	g.set_fill(c)
	g.begin_path()
	for i in range(pts.size()):
		var pt: Array = pts[i]
		if i == 0:
			g.move_to(float(pt[0]), float(pt[1]))
		else:
			g.line_to(float(pt[0]), float(pt[1]))
	g.fill()

func slant(x: float, y: float, h: float, a: String, b: String, t: float = 0.0) -> void:
	box8(x, y, h, a)
	var q: float = -10.0 + fposmod(t * 8.0, 10.0)
	while q < h + 10.0:
		poly(b, [[x, y + q + 5.0], [x + 8.0, y + q - 3.0], [x + 8.0, y + q + 2.0], [x, y + q + 10.0]])
		q += 10.0

# barres.js:11
func eyes(x: float, y: float, c: String, t: float, a: float = 1.6, b: float = 2.6) -> void:
	var s: float = 0.6 if fposmod(t, 3.2) < 0.12 else b
	bit(x + 1.2, y + (b - s) * 0.5, a, s, c)
	bit(x + 6.8 - a, y + (b - s) * 0.5, a, s, c)

# barres.js:68 - Barre.draw
func draw_paddle(id: String, x: float, y: float, m: float, t: float, flash: float = 0.0, is_foe: bool = false) -> void:
	if g.squeeze != 1.0:
		g.save()
		g.unwiden(x + 4.0, y)
		draw_paddle(id, x, y, m, t, flash, is_foe)
		g.restore()
		return
	var top_y: float = y - m - 1.0
	var h: float = m * 2.0 + 2.0
	if is_foe:
		draw_foe(id, x, top_y, h, t)
	else:
		draw_player(id, x, top_y, h, t)
	if flash > 0.0:
		g.global_alpha = flash
		gfx.pill(x, top_y, 8.0, h, "#ffffff")
		g.global_alpha = 1.0

# barres.js:38-63 - all 25 player paddles
func draw_player(id: String, x: float, y: float, h: float, t: float) -> void:
	match id:
		"vert":
			tube(x, y, h, ArcadeGfx.P["ok"])
		"rose":
			tube(x, y, h, "#ff3fa4")
		"violet":
			tube(x, y, h, "#a06bff")
		"or":
			tube(x, y, h, "#ffd23f")
		"rouge":
			tube(x, y, h, "#ff4152")
		"orange":
			tube(x, y, h, "#ff8a3d")
		"blanc":
			tube(x, y, h, "#e9f4ff")
		"arcenciel":
			in_bar(x, y, h, func() -> void:
				for q in range(int(ceilf(h))):
					box8(x, y + float(q), 1.3, "hsl(%d 100%% 62%%)" % int(fposmod(float(q) * 9.0 - t * 220.0, 360.0)))
				bit(x + 1.5, y, 1.5, h, "#ffffff80")
			)
		"pingouin":
			for m in [-1.0, 1.0]:
				gfx.oval(x + 4.0 + m * 3.6, y + h * 0.5, 1.8, h * 0.2, m * (0.25 + sin(t * 5.0) * 0.12), "#0c1224")
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#111a33")
				gfx.oval(x + 4.0, y + h * 0.62, 3.0, h * 0.33, 0.0, "#ffffff")
				bit(x, y, 1.0, h, "#35a7ff")
				bit(x + 7.0, y, 1.0, h, "#35a7ff")
			)
			eyes(x, y + 5.0, "#ffffff", t, 1.8, 2.6)
			poly(ArcadeGfx.N["beak"], [[x + 2.4, y + 9.0], [x + 5.6, y + 9.0], [x + 4.0, y + 12.5]])
			bit(x + 0.5, y + h - 2.0, 3.0, 2.0, ArcadeGfx.N["beak"])
			bit(x + 4.5, y + h - 2.0, 3.0, 2.0, ArcadeGfx.N["beak"])
		"gpu":
			gfx.pill(x, y, 8.0, h, "#2a3050")
			bit(x + 7.2, y + 3.0, 1.4, h - 6.0, "#ffd23f")
			for i in range(3):
				var Y: float = y + h * (float(i) + 0.5) / 3.0
				gfx.oval(x + 3.8, Y, 3.3, 3.3, 0.0, "#0a0f26")
				for a in range(5):
					var r: float = t * 14.0 + float(a) * 1.257
					poly("#8fa0d8", [[x + 3.8, Y], [x + 3.8 + cos(r) * 3.0, Y + sin(r) * 3.0], [x + 3.8 + cos(r + 0.6) * 3.0, Y + sin(r + 0.6) * 3.0]])
				gfx.oval(x + 3.8, Y, 0.9, 0.9, 0.0, "hsl(%d 100%% 65%%)" % int(fposmod(t * 120.0 + float(i * 60), 360.0)))
		"galaxie":
			in_bar(x, y, h, func() -> void:
				for q in range(int(ceilf(h))):
					box8(x, y + float(q), 1.3, gfx.ramp(["#1a0b4a", "#5b1fa8", "#e0409a", "#3a1a80", "#0a1a5a"], float(q) / h))
				for i in range(16):
					g.global_alpha = 0.5 + 0.5 * sin(t * 4.0 + float(i * 2))
					var q: float = fposmod(float(i * 17) + t * float(4 + i % 5), h)
					bit(x + fposmod(float(i) * 5.3, 7.4), y + q, 0.9, 0.9, "#ffffff")
			)
			g.global_alpha = 1.0
		"bleu":
			bit(x, y, 8.0, h, "#0a62d8")
			bit(x + 1.6, y + 4.0, 1.2, 1.2, "#ffffff")
			bit(x + 1.6, y + 7.0, 1.2, 1.2, "#ffffff")
			bit(x + 4.6, y + 3.4, 1.0, 5.4, "#ffffff")
			bit(x + 5.4, y + 2.6, 1.0, 1.0, "#ffffff")
			bit(x + 5.4, y + 8.6, 1.0, 1.0, "#ffffff")
			var q: float = 13.0
			while q < h - 7.0:
				bit(x + 1.4, y + q, 3.0 + fposmod(q * 7.0, 3.0), 0.9, "#bcd8ff")
				q += 2.6
			bit(x + 1.4, y + h - 4.0, 5.2 * fposmod(t * 0.2, 1.0), 1.6, "#ffffff")
		"baguette":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#d9923b")
				bit(x, y, 2.0, h, "#f2bd6b")
				bit(x + 6.4, y, 1.6, h, "#a5651f")
				var q: float = 4.0
				while q < h:
					poly("#ffe2ae", [[x + 1.2, y + q + 3.4], [x + 6.8, y + q - 0.6], [x + 6.8, y + q + 1.4], [x + 1.2, y + q + 5.0]])
					q += 7.0
			)
		"laser":
			g.global_alpha = 0.35 + sin(t * 30.0) * 0.08
			gfx.pill(x - 0.5, y - 1.0, 9.0, h - 8.0, "#ff2f4f")
			g.global_alpha = 1.0
			gfx.pill(x + 1.5, y, 5.0, h - 9.0, "#ff5a72")
			gfx.pill(x + 2.8, y + 1.0, 2.4, h - 11.0, "#ffffff")
			bit(x + 1.0, y + h - 10.0, 6.0, 10.0, "#aab4d0")
			var q: float = 8.0
			while q > 0.0:
				bit(x + 1.0, y + h - q, 6.0, 1.1, "#3a4468")
				q -= 2.5
		"lave":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#3a0d08")
				for i in range(6):
					var q: float = h - fposmod(t * float(7 + i * 2) + float(i * 13), h + 10.0) + 4.0
					var r: float = 1.6 + float(i % 3)
					gfx.oval(x + 2.0 + float((i * 3) % 5), y + q, r, r * 1.3, 0.0, "#ff7a1a" if i % 2 != 0 else "#ffd23f")
				bit(x, y, 1.1, h, "#ff4a1a")
				bit(x + 6.9, y, 1.1, h, "#ff4a1a")
			)
		"glace":
			for i in range(3):
				poly("#bfeaff", [[x + 1.0 + float(i) * 2.5, y + h - 3.0], [x + 2.6 + float(i) * 2.5, y + h - 3.0], [x + 1.8 + float(i) * 2.5, y + h + 2.0 + float((i % 2) * 2)]])
			in_bar(x, y, h - 1.0, func() -> void:
				box8(x, y, h, "#7fd4ff")
				bit(x, y, 2.4, h, "#e8faff")
				bit(x + 6.5, y, 1.5, h, "#3f9fe0")
				var q: float = 6.0
				while q < h:
					poly("#ffffffb0", [[x + 3.0, y + q], [x + 5.6, y + q + 3.0], [x + 3.6, y + q + 6.0]])
					q += 10.0
			, 2.0)
		"matrix":
			gfx.pill(x, y, 8.0, h, "#0f6b2f")
			in_bar(x, y, h, func() -> void:
				bit(x + 1.0, y + 1.0, 6.0, h - 2.0, "#020a05")
				for i in range(3):
					for k in range(7):
						var q: float = fposmod(t * float(18 + i * 7) + float(i * 11) - float(k) * 2.4 + 99.0 * h, h)
						g.global_alpha = 1.0 - float(k) / 7.0
						bit(x + 1.4 + float(i) * 1.9, y + q, 1.3, 1.6, "#28ff6a" if k > 0 else "#eafff0")
			)
			g.global_alpha = 1.0
		"clavier":
			bit(x, y, 8.0, h, "#171b30")
			var n: int = maxi(4, roundi(h / 5.0))
			var s: float = (h - 1.0) / float(n)
			for i in range(n):
				for k in range(2):
					bit(x + 0.9 + float(k) * 3.4, y + 1.0 + float(i) * s, 2.8, s - 1.0, "hsl(%d 95%% 62%%)" % int(fposmod(float(i * 34 + k * 20) - t * 160.0, 360.0)))
					bit(x + 1.5 + float(k) * 3.4, y + 1.5 + float(i) * s, 1.5, s - 2.3, "#ffffffa0")
		"ram":
			bit(x, y, 7.0, h, "#157a48")
			var q: float = 1.0
			while q < h - 1.0:
				if absf(q - h * 0.45) > 1.2:
					bit(x + 6.6, y + q, 1.4, 1.2, "#ffd23f")
				q += 2.0
			var s: float = h / 4.0
			for i in range(4):
				bit(x + 1.2, y + float(i) * s + 1.6, 4.0, s - 3.2, "#12151f")
				bit(x + 1.8, y + float(i) * s + 2.4, 0.7, s - 4.8, "#5a637f")
		"texture":
			var q: float = 0.0
			var i: int = 0
			while q < h:
				for k in range(2):
					bit(x + float(k * 4), y + q, 4.0, minf(4.0, h - q), "#ff00dc" if (i + k) % 2 != 0 else "#0a0a0a")
				q += 4.0
				i += 1
		"saucisse":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#e9b36a")
				bit(x + 1.6, y, 4.8, h, "#c2452d")
				bit(x + 2.2, y, 1.1, h, "#ef8a6a")
			)
			g.set_stroke("#ffd23f")
			g.line_width = 1.3
			g.begin_path()
			var first_p: bool = true
			var q: float = 3.0
			while q < h - 3.0:
				var sx: float = x + 4.0 + sin(q * 0.8) * 1.7
				if first_p:
					g.move_to(sx, y + q)
					first_p = false
				else:
					g.line_to(sx, y + q)
				q += 1.0
			g.stroke()
		"bonbon":
			in_bar(x, y, h, func() -> void: slant(x, y, h, "#ffffff", "#ff3b5c", t))
		"zebre":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#ffffff")
				var q: float = 2.0
				while q < h:
					poly("#15151c", [[x, y + q], [x + 5.0, y + q + 1.5], [x, y + q + 3.4]])
					poly("#15151c", [[x + 8.0, y + q + 3.0], [x + 3.0, y + q + 4.4], [x + 8.0, y + q + 6.0]])
					q += 6.0
			)
		"chantier":
			in_bar(x, y, h, func() -> void: slant(x, y, h, "#ffc21a", "#15151c", 0.0), 1.5)
		"concombre":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#2f8f3a")
				bit(x + 1.0, y, 1.4, h, "#6fd06a")
				bit(x + 4.4, y, 1.0, h, "#5ab955")
				bit(x + 6.8, y, 1.2, h, "#1d6428")
				var q: float = 4.0
				while q < h:
					bit(x + 2.9 + float(int(q) % 2) * 2.6, y + q, 0.9, 0.9, "#d9f5b8")
					q += 5.0
			)
		_:
			tube(x, y, h, ArcadeGfx.P["ok"])

# barres.js:13-35 - FOES[id](x, y, h, t)
func draw_foe(id: String, x: float, y: float, h: float, t: float) -> void:
	match id:
		"claude":
			var q: float = 5.0
			while q < h - 5.0:
				bit(x + 7.0, y + q + sin(t * 9.0 + q) * 0.8, 4.0, 2.4, "#b85c3e")
				q += 7.0
			bit(x, y + 1.0, 8.0, h - 2.0, "#d97757")
			bit(x, y + 1.0, 2.0, h - 2.0, "#f0a184")
			bit(x + 2.0, y + h * 0.22, 3.0, 3.4, "#1a1430")
			bit(x + 2.0, y + h * 0.78 - 3.4, 3.0, 3.4, "#1a1430")
		"openai":
			for p in [0.0, 3.14]:
				var q: float = 1.0
				while q < h - 1.0:
					var s: float = sin(q * 0.42 + p + t * 2.0)
					g.global_alpha = 0.55 + 0.45 * cos(q * 0.42 + p + t * 2.0)
					bit(x + 2.6 + s * 2.6, y + q, 2.8, 1.2, "#ffffff")
					q += 0.8
			g.global_alpha = 1.0
			gfx.pill(x + 1.0, y, 6.0, 3.0, "#ffffff")
			gfx.pill(x + 1.0, y + h - 3.0, 6.0, 3.0, "#ffffff")
		"gemini":
			in_bar(x, y, h, func() -> void:
				for q in range(int(ceilf(h))):
					box8(x, y + q, 1.3, gfx.ramp(["#ff5546", "#4b8bff", "#4b8bff", "#22c55e", "#ffc53d"], float(q) / h))
			)
			var r: float = 5.5 + sin(t * 3.0) * 0.8
			var cx: float = x + 4.0
			var cy: float = y + h * 0.5
			poly("#ffffff", [[cx, cy - r], [cx + 1.4, cy - 1.4], [cx + r, cy], [cx + 1.4, cy + 1.4], [cx, cy + r], [cx - 1.4, cy + 1.4], [cx - r, cy], [cx - 1.4, cy - 1.4]])
		"kimi":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#3f97ff")
				bit(x, y, 2.4, h, "#9ccbff")
				box8(x, y + h * 0.66, h, "#06305e")
			)
			eyes(x, y + h * 0.3, "#ffffff", t, 2.0, 5.0)
			bit(x + 1.5, y + h * 0.8, 2.0, 1.4, "#ffffff")
			if fposmod(t * 2.0, 2.0) < 1.0:
				bit(x + 4.5, y + h * 0.8, 2.4, 1.4, "#3f97ff")
		"deepseek":
			var w: float = sin(t * 5.0) * 1.6
			poly("#4d6bfe", [[x + 4.0, y + h - 7.0], [x + 11.0 + w, y + h + 1.0], [x + 4.0, y + h - 2.0], [x - 3.0 + w, y + h + 1.0]])
			in_bar(x, y, h - 3.0, func() -> void:
				box8(x, y, h, "#4d6bfe")
				bit(x, y + 5.0, 2.6, h - 13.0, "#dfe6ff")
				var q: float = 8.0
				while q < h - 12.0:
					bit(x, y + q, 2.6, 0.8, "#9fb0ff")
					q += 3.0
			)
			gfx.oval(x + 4.6, y + h * 0.24, 1.2, 1.2, 0.0, "#ffffff")
			poly("#3a52d6", [[x + 5.0, y + h * 0.42], [x + 11.0, y + h * 0.52 + w], [x + 5.0, y + h * 0.56]])
		"minimax":
			var q: float = 0.0
			while q < h:
				var w: float = 3.0 + 5.0 * absf(sin(q * 0.5 + t * 7.0))
				gfx.pill(x + (8.0 - w) * 0.5, y + q + 0.4, w, 2.2, gfx.ramp(["#ff2f7d", "#ff4d5e", "#ff8a4a"], q / h))
				q += 3.0
		"grok":
			gfx.pill(x, y, 8.0, h, "#ffffff")
			gfx.pill(x + 1.2, y + 1.2, 5.6, h - 2.4, "#08080c")
			poly("#ffffff", [[x + 9.0, y + h * 0.18], [x + 5.4, y + h * 0.52], [x - 1.0, y + h * 0.82], [x + 2.6, y + h * 0.48]])
			if fposmod(t, 4.0) < 0.25:
				bit(x - 2.0, y + h * 0.4, 12.0, 1.5, "#ffffff")
		"mistral":
			bands(x, y, h, ["#ffd800", "#ffaf00", "#ff8205", "#fa500f", "#e10500"])
			bit(x, y + h * 0.4, 3.0, h * 0.2, ArcadeGfx.N["tube"])
			bit(x + 6.5, y, 1.5, h, "#00000040")
		"qwen":
			var cols: Array[String] = ["#5b7cff", "#7a63ff", "#a06bff"]
			for i in range(3):
				var a: float = y + float(i) * h / 3.0 + 0.5
				var b: float = h / 3.0 - 1.0
				poly(cols[i], [[x + 4.0, a], [x + 8.0, a + 3.0], [x + 8.0, a + b - 3.0], [x + 4.0, a + b], [x, a + b - 3.0], [x, a + 3.0]])
				bit(x + 1.4, a + 3.2, 1.5, b - 6.4, "#ffffff90")
		"llama":
			bit(x + 1.0, y - 4.0, 2.0, 5.0, "#fff1d6")
			bit(x + 5.0, y - 4.0, 2.0, 5.0, "#fff1d6")
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#fff1d6")
				bit(x + 6.0, y, 2.0, h, "#e2c79a")
				bands(x, y + h * 0.42, h * 0.2, ["#4a9bff", "#ffd23f", "#4a9bff"])
			, 3.0)
			eyes(x, y + 4.5, "#1a1430", t)
			bit(x - 2.0, y + 9.0, 5.0, 3.4, "#e2c79a")
			var q: float = h * 0.68
			while q < h - 3.0:
				bit(x + 2.0 + fposmod(q * 7.0, 3.0), y + q, 2.5, 1.0, "#e2c79a")
				q += 4.0
		"glm":
			gfx.oval(x + 7.0, y + 8.0, 4.5, 6.5, 0.0, "#3558d8")
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#5b7cff")
				bit(x + 6.0, y, 2.0, h, "#3f5fe0")
			)
			gfx.oval(x + 3.2, y + 6.0, 1.0, 1.0, 0.0, "#ffffff")
			g.set_stroke("#5b7cff")
			g.line_width = 3.0
			g.begin_path()
			g.move_to(x + 1.5, y + 10.0)
			g.quadratic_curve_to(x - 5.0, y + h * 0.55, x - 2.0 + sin(t * 3.0) * 1.5, y + h * 0.75)
			g.stroke()
			bit(x - 1.0, y + 11.0, 3.0, 1.4, "#ffffff")
		"internlm":
			bit(x + 1.0, y, 6.0, 4.0, "#ff8fb0")
			bit(x + 1.0, y + 4.0, 6.0, 2.0, "#c7cfe6")
			for pair in [[1.0, "#ffe27a"], [3.0, "#ffc61a"], [5.0, "#d99a00"]]:
				bit(x + float(pair[0]), y + 6.0, 2.0, h - 14.0, pair[1])
			poly("#f2d3a0", [[x + 1.0, y + h - 8.0], [x + 7.0, y + h - 8.0], [x + 4.0, y + h]])
			poly("#1a1430", [[x + 3.0, y + h - 3.0], [x + 5.0, y + h - 3.0], [x + 4.0, y + h]])
		"yi":
			var s: float = h * 0.25
			for i in range(4):
				gfx.pill(x + 0.8, y + i * s + 0.4, 6.4, s - 0.8, "#e9f4ec")
				bit(x + 2.0, y + i * s + 2.0, 1.2, s - 4.0, "#ffffff")
				bit(x, y + i * s + s - 1.0, 8.0, 1.4, "#00ff25" if i == 1 else "#8fae98")
			poly("#00c71c", [[x + 7.0, y + s], [x + 13.0, y + s - 4.0 + sin(t * 2.0)], [x + 8.0, y + s + 2.0]])
		"gemma":
			var a: Array = [x + 4.0, y]
			var b: Array = [x + 8.0, y + 6.0]
			var c_pt: Array = [x + 8.0, y + h - 6.0]
			var d_pt: Array = [x + 4.0, y + h]
			var e_pt: Array = [x, y + h - 6.0]
			var f_pt: Array = [x, y + 6.0]
			var m_pt: Array = [x + 3.4, y + h * 0.3]
			var n_pt: Array = [x + 3.4, y + h * 0.7]
			poly("#c4e0ff", [a, m_pt, f_pt])
			poly("#6fb1ff", [a, b, m_pt])
			poly("#e6f3ff", [f_pt, m_pt, n_pt, e_pt])
			poly("#3f86f0", [b, c_pt, n_pt, m_pt])
			poly("#8fc4ff", [e_pt, n_pt, d_pt])
			poly("#1f5fd0", [c_pt, d_pt, n_pt])
			var q: float = fposmod(t * 0.6, 1.0) * h
			g.global_alpha = 0.7 * sin(q / h * 3.14)
			bit(x, y + q, 8.0, 1.5, "#ffffff")
			g.global_alpha = 1.0
		"longcat":
			for q in [0.0, 5.5]:
				poly("#f4fff2", [[x + q, y + 2.0], [x + q + 1.2, y - 4.0], [x + q + 2.5, y + 2.0]])
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#f4fff2")
				bit(x + 6.0, y, 2.0, h, "#c9e6c8")
				var q: float = 14.0
				while q < h - 3.0:
					bit(x + 3.5, y + q, 5.0, 2.0, "#1fb546")
					q += 6.0
			, 3.0)
			eyes(x, y + 4.0, "#0b2a12", t)
			bit(x + 3.4, y + 7.6, 1.2, 1.0, "#ff7aa8")
			bit(x - 2.5, y + 13.0 + sin(t * 6.0), 4.0, 2.6, "#f4fff2")
		"ernie":
			bit(x + 2.5, y - 3.0, 3.0, 3.0, "#ffffff")
			for q in [0.2, 0.8]:
				for a in [-1.2, 7.0]:
					bit(x + a, y + h * q - 3.0, 2.2, 6.0, "#15151c")
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#ffd21f")
				box8(x, y + h * 0.2, h * 0.12, "#bfe6ff")
				box8(x, y + h * 0.72, h * 0.1, "#bfe6ff")
				for i in range(8):
					bit(x + float(i % 2) * 4.0, y + h * 0.42 + float(i / 2) * 2.4, 4.0, 2.4, "#15151c")
			, 2.5)
		"doubao":
			gfx.pill(x, y, 8.0, h, "#e9ecff")
			g.save()
			g.begin_path()
			g.round_rect(x + 1.0, y + 2.5, 6.0, h - 5.0, 1.5)
			g.clip()
			var phase: float = fposmod(t, 1.4)
			var step_off: float = (floor(t / 1.4) + (phase / 0.35 if phase < 0.35 else 1.0)) * h * 0.7
			bands(x, y, h, ["#a66bff", "#2f3cff", "#3de0b8"], h * 0.7, step_off)
			g.restore()
			poly("#ffffff", [[x + 2.4, y + h * 0.5 - 3.0], [x + 6.0, y + h * 0.5], [x + 2.4, y + h * 0.5 + 3.0]])
		"hunyuan":
			in_bar(x, y, h, func() -> void:
				box8(x, y, h, "#0a5cf5")
				var q: float = 0.0
				while q < h:
					bit(x, y + q, 4.0 + sin(q / h * 6.283 + t) * 3.2, 1.0, "#eaf6ff")
					q += 0.7
			)
			gfx.oval(x + 5.0, y + h * 0.25, 1.3, 1.3, 0.0, "#0a5cf5")
			gfx.oval(x + 3.0, y + h * 0.75, 1.3, 1.3, 0.0, "#eaf6ff")
		"nova":
			bit(x, y, 8.0, h, "#c98d4e")
			bit(x, y, 1.6, h, "#e3b07a")
			bit(x + 3.0, y, 2.2, h, "#f0d2a4")
			for q in [0.0, h / 3.0, h * 2.0 / 3.0, h - 1.0]:
				bit(x, y + q, 8.0, 1.0, "#8a5a28")
			var cx: float = x + 4.0
			var cy: float = y + h * 0.5
			for i in range(4):
				var a: float = float(i) * 0.785
				g.set_stroke("#e83bff")
				g.line_width = 1.2
				g.begin_path()
				g.move_to(cx - cos(a) * 3.4, cy - sin(a) * 3.4)
				g.line_to(cx + cos(a) * 3.4, cy + sin(a) * 3.4)
				g.stroke()
		"suno":
			gfx.pill(x, y, 8.0, h, "#ffffff")
			gfx.pill(x + 1.2, y + 1.2, 5.6, h - 2.4, "#2a1206")
			var n: int = int(floor((h - 8.0) / 4.0))
			for i in range(n):
				var v: float = absf(sin(t * 6.0 + float(i) * 1.3) * sin(t * 2.3 + float(i)))
				var w: float = 1.0 + v * 4.0
				gfx.rect(x + 4.0 - w * 0.5, y + 5.0 + float(i) * 4.0, w, 2.4, gfx.ramp(["#ffd23f", "#ff8a3d", "#ff4f6a"], float(i) / maxf(1.0, float(n))))
		"mapper":
			gfx.pill(x, y, 8.0, h, "#ffffff")
			gfx.pill(x + 1.2, y + 1.2, 5.6, h - 2.4, "#4a1034")
			# Cap centres stay one radius from the edges at every paddle height.
			var cx := x + 4.0
			var head := y + 4.0
			var tail := y + h - 4.0
			gfx.oval(cx, tail, 3.8, 3.8, 0.0, "#ffffff")
			gfx.oval(cx, tail, 2.6, 2.6, 0.0, "#ff66ab")
			var u := 1.0 - absf(fposmod(t * 0.7, 2.0) - 1.0)
			var my := lerpf(head, tail, u)
			gfx.oval(cx, my, 2.6, 2.6, 0.0, "#ffd34d")
			g.save()
			g.set_stroke("#ff66ab")
			g.line_width = 1.0
			g.global_alpha *= 0.8
			g.begin_path()
			g.arc(cx, my, 5.0 + sin(t * 8.0), 0.0, TAU)
			g.stroke()
			g.restore()
			gfx.oval(cx, head, 4.0, 4.0, 0.0, "#ffffff")
			gfx.oval(cx, head, 3.2, 3.2, 0.0, "#a51c60")
			gfx.img("osu-n1", cx - 2.5, head - 2.5, 5.0)
		"rwkv":
			var w: float = sin(t * 2.4) * 0.8
			var q: float = 1.0
			while q < h - 6.0:
				var k: float = sin(clampf(q / (h - 6.0), 0.0, 1.0) * 3.0 + 0.15) * 4.6
				var alt: bool = fposmod(q, 3.2) < 1.6
				poly("#4a35b8" if alt else "#7f6bff", [[x + 4.0, y + q + 3.0], [x + 4.0 - k + w, y + q], [x + 4.0, y + q + 1.0]])
				poly("#2a1a78" if alt else "#5a45d6", [[x + 4.0, y + q + 3.0], [x + 4.0 + k + w, y + q], [x + 4.0, y + q + 1.0]])
				q += 1.6
			bit(x + 3.5, y + 2.0, 1.0, h - 2.0, "#d9d2ff")
		_:
			tube(x, y, h, "#e8e8e8")
