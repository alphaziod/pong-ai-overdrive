class_name Salles
extends RefCounted

# Direct port of ALL 22 boss rooms from reference-2/maquette-arcade/salles.js & modeles.js:670-755.

const SPECS: Dictionary = {
	"claude": {"a": "#1c0f0a", "b": "#3a1a10", "l": "#d97757", "g": ["#f0c9a8", "#d97757", "#7a2f1c"], "cli": ["BIENVENUE DANS CLAUDE CODE", "> BATS {N}. NE CASSE RIEN."]},
	"openai": {"a": "#0b0c0d", "b": "#1d2022", "l": "#8d9499", "g": ["#ffffff", "#9aa3a8", "#3c4347"], "cli": [">_ OPENAI CODEX", "EFFORT : TRICHE   ETAPE 1 / 12"]},
	"gemini": {"a": "#0b1030", "b": "#2a1440", "l": "#6f9bff", "g": ["#4796e4", "#847ace", "#c3677f"], "big": "GEMINI", "cli": ["2 MILLIONS DE TOKENS", "> RESULTAT : {N}, SPONSORISE"]},
	"kimi": {"a": "#050a1e", "b": "#0d2a5c", "l": "#3f8cff", "g": ["#bfe0ff", "#3f8cff", "#1746a8"], "cli": ["WELCOME TO KIMI CODE!", "DIRECTORY : /HOME/{N}"]},
	"deepseek": {"a": "#0b2a6b", "b": "#020617", "l": "#5b78ff", "g": ["#a8c4ff", "#4d6bfe", "#0f1f66"], "cli": ["DEEPSEEK, 4000 M DE FOND", "HMM. ATTENDS. JE REPRENDS TOUT."]},
	"minimax": {"a": "#1a0510", "b": "#4a0d18", "l": "#ff4f7b", "g": ["#ffb35c", "#ff4f5e", "#c41e6a"], "cli": ["MCODE   EFFORT : MAX", "QUOTA : 99 %   HEBDO : 100 %"]},
	"grok": {"a": "#020203", "b": "#14171c", "l": "#8a94a3", "g": ["#ffffff", "#aeb9c9", "#4a5361"], "cli": ["GROK BUILD   FILTRE : AUCUN", "> {N} : SKILL ISSUE"]},
	"mistral": {"a": "#1c0a02", "b": "#4a1004", "l": "#ff8205", "g": ["#ffd800", "#ff8205", "#e10500"], "cli": ["MISTRAL VIBE   LANGUE : FR", "> {N}, UN CAFE ?"]},
	"qwen": {"a": "#0a0824", "b": "#221a5c", "l": "#7f7bff", "g": ["#c9c6ff", "#615ced", "#2b1fb5"], "cli": ["QWEN CODE   VERSION : OUI", "> {N}, MISE A JOUR DISPONIBLE"]},
	"llama": {"a": "#0a1a3c", "b": "#2c1450", "l": "#6fa8ff", "g": ["#0082fb", "#7a5cff", "#e05cff"], "cli": ["LLAMA, POIDS PRESQUE OUVERTS", "> {N}, J'AI SOIF"]},
	"glm": {"a": "#05070f", "b": "#101a34", "l": "#5f8dff", "g": ["#ffffff", "#5f8dff", "#1d3a8f"], "cli": ["ZCODE   FORFAIT : LITE", "> {N}, 40 000 E DANS LA FILE"]},
	"internlm": {"a": "#0a1712", "b": "#17362b", "l": "#8fb8a4", "g": ["#ffffff", "#b9bfd6", "#5a6a7c"], "cli": ["POSTE DU STAGIAIRE", "> {N}, C'EST QUOI CE BOUTON ?"]},
	"yi": {"a": "#0a0f0c", "b": "#1c2a22", "l": "#6f8f7c", "g": ["#e9f4ec", "#00c71c", "#2f4a38"], "cli": ["YI   FICELLE : TENDUE", "> RESPIRE, {N}"]},
	"gemma": {"a": "#04102c", "b": "#0a2a63", "l": "#6fb1ff", "g": ["#c4e0ff", "#4f8dff", "#1f4fb8"], "cli": ["GEMMA   BATTERIE : 1 %", "> {N}, T'AS UN CHARGEUR ?"]},
	"longcat": {"a": "#04140a", "b": "#0c3a1c", "l": "#29e154", "g": ["#d5ffd9", "#29e154", "#0d6a2a"], "cli": ["LONGCAT   LONGUEUR : OUI", "> {N}, JE M'ETIRE"]},
	"ernie": {"a": "#060a20", "b": "#141f52", "l": "#4e8cff", "g": ["#5fe0ff", "#2b6bff", "#7a3cff"], "cli": ["ROBOTAXI   PASSAGER : {N}", "> CHAUFFEUR : AUCUN"]},
	"doubao": {"a": "#08061a", "b": "#1b0f3e", "l": "#8a6bff", "g": ["#36e2c0", "#4a5cff", "#b06bff"], "cli": ["POUR TOI   VIDEO 4 812", "> {N}, ENCORE UNE"]},
	"hunyuan": {"a": "#04142e", "b": "#0a3570", "l": "#4aa3ff", "g": ["#ffd34d", "#3a9bff", "#0b56c4"], "cli": ["BOUTIQUE   GEMMES : 0", "> {N}, PREMIER TIRAGE OFFERT"]},
	"nova": {"a": "#0c0816", "b": "#2e1a3e", "l": "#c77dff", "g": ["#ff9a3d", "#e0489a", "#7b3cff"], "cli": ["ENTREPOT 7   DRONES : 212", "> {N}, SIGNEZ ICI"]},
	"mapper": {"a": "#12040e", "b": "#3a0c2c", "l": "#ff66ab", "g": ["#ffd1e6", "#ff66ab", "#7a1f5a"], "cli": ["MAPPERATORINATOR   5.2 ETOILES", "> {N}, MAP GENEREE EN 4 S"]},
	"suno": {"a": "#0b0906", "b": "#3a1a08", "l": "#ff8a3d", "g": ["#ffe0c2", "#ff8a3d", "#8a3410"], "cli": ["SUNO   PISTE 12 SUR 12", "> {N}, TON TUBE EST PRET"]},
	"rwkv": {"a": "#070416", "b": "#241448", "l": "#6a5acd", "g": ["#c9beff", "#6d54ff", "#2a1a78"], "cli": ["RWKV   MEMOIRE : EN BOUCLE", "> CROA, {N}"]},
}

var gfx: ArcadeGfx
var g: Canvas2D

func _init(arcade_gfx: ArcadeGfx) -> void:
	gfx = arcade_gfx
	g = arcade_gfx.g

static func spec_for(ai_id: String) -> Dictionary:
	return SPECS.get(ai_id, SPECS["openai"])

func _dots(R: ArcadeGfx.LayerPainter, n: int, c: String, o: float = 0.3) -> void:
	for _i in range(n):
		R.put(float(R.r(int(ArcadeGfx.W))), 48.0 + float(R.r(194)), 1.0, 1.0, c, o * (0.4 + float(R.r(6)) / 10.0))

func _drift(now: float, n: int, cols: Array, v: float = 14.0, o: float = 0.35) -> void:
	for i in range(n):
		g.global_alpha = o
		var sz: float = float(1 + i % 2)
		var x: float = fposmod(float(i * 61) + sin(now + float(i)) * 9.0, ArcadeGfx.W)
		var y: float = 246.0 - fposmod(now * (v + float((i % 4) * 5)) + float(i * 37), 200.0)
		gfx.rect(x, y, sz, sz, str(cols[i % cols.size()]))

func _line_p(R: ArcadeGfx.LayerPainter, x: float, y: float, u: float, v: float, c: String, o: float) -> void:
	var n: int = maxi(1, int(ceilf(maxf(absf(u - x), absf(v - y)))))
	for i in range(n + 1):
		var frac: float = float(i) / float(n)
		var yy: float = y + (v - y) * frac
		if yy > 46.0 and yy < 246.0:
			R.put(x + (u - x) * frac, yy, 1.0, 1.0, c, o)

func _tree_p(R: ArcadeGfx.LayerPainter, x: float, y: float, a: float, l: float, w: float) -> void:
	var steps: int = int(ceilf(l))
	for i in range(steps):
		R.put(x + cos(a) * float(i), y + sin(a) * float(i), maxf(1.0, w), 2.0, "#06030f", 1.0)
	if l > 9.0:
		for m in [-0.5, 0.42]:
			_tree_p(R, x + cos(a) * l, y + sin(a) * l, a + m + float(R.r(5) - 2) / 12.0, l * 0.72, w - 1.0)

func _paint_boss(ai_id: String, R: ArcadeGfx.LayerPainter) -> void:
	match ai_id:
		"claude":
			for i in range(12):
				var a: float = float(i) / 12.0 * 6.283 + 0.13
				for d in range(34, 330, 3):
					var sz: float = 2.0 + float(d) / 26.0
					R.put(200.0 + cos(a) * float(d), 146.0 + sin(a) * float(d), sz, sz, "#d97757", 0.035)
			for x in [26.0, 74.0, 304.0, 352.0]:
				R.put(x, 46.0, 22.0, 200.0, "#5a2a1a", 0.55)
				R.put(x + 2.0, 46.0, 3.0, 200.0, "#d97757", 0.3)
				R.put(x + 17.0, 46.0, 3.0, 200.0, "#1c0f0a", 0.6)
				R.put(x - 4.0, 46.0, 30.0, 7.0, "#7a3a24", 0.8)
				R.put(x - 4.0, 238.0, 30.0, 8.0, "#7a3a24", 0.8)
				for y in range(66, 236, 24):
					R.put(x, float(y), 22.0, 1.0, "#1c0f0a", 0.7)
		"openai":
			for j in range(9):
				for i in range(13):
					var cx: float = float(i * 34 + (j % 2) * 17)
					var cy: float = float(48 + j * 29)
					var o: float = 0.05 + float(R.r(4)) * 0.03
					for q in range(6):
						var a: float = float(q) / 6.0 * 6.283 + 0.5236
						var b: float = a + 1.0472
						for k in range(17):
							var u: float = float(k) / 17.0
							var py: float = cy + (sin(a) * (1.0 - u) + sin(b) * u) * 18.0
							if py > 45.0 and py < 247.0:
								R.put(cx + (cos(a) * (1.0 - u) + cos(b) * u) * 18.0, py, 1.0, 1.0, "#ffffff", o)
			for x_edge in [0.0, 392.0]:
				R.put(x_edge, 46.0, 8.0, 200.0, "#e8e8e8", 0.1)
		"gemini":
			for x in range(0, int(ArcadeGfx.W), 2):
				var col: String = gfx.ramp(["#4796e4", "#847ace", "#c3677f"], float(x) / ArcadeGfx.W)
				for y in range(46, 246, 2):
					var v: float = sin((float(x) + float(y) * 1.3) * 0.018)
					if v > 0.55:
						R.put(float(x), float(y), 2.0, 2.0, col, (v - 0.55) * 0.3)
			for _i in range(60):
				R.put(float(R.r(int(ArcadeGfx.W))), 48.0 + float(R.r(194)), 1.0, 1.0, "#dfe8ff", 0.2 + float(R.r(5)) / 10.0)
		"kimi":
			for _i in range(80):
				R.put(float(R.r(int(ArcadeGfx.W))), 48.0 + float(R.r(150)), 1.0, 1.0, "#ffffff", 0.2 + float(R.r(6)) / 10.0)
			for rad in [62, 54, 46]:
				for a in range(-rad, rad + 1):
					var h: float = sqrt(float(rad * rad - a * a))
					R.put(200.0 + float(a), 146.0 - h, 1.0, h * 2.0, "#7db6ff" if rad == 46 else "#3f8cff", 0.16 if rad == 46 else 0.05)
			for cr in [[182, 128, 9], [218, 158, 12], [196, 172, 6], [222, 122, 5]]:
				var r_c: int = cr[2]
				for a in range(-r_c, r_c + 1):
					var h: float = sqrt(float(r_c * r_c - a * a))
					R.put(float(cr[0] + a), float(cr[1]) - h, 1.0, h * 2.0, "#0d2a5c", 0.35)
			for x in range(int(ArcadeGfx.W)):
				var h: float = 14.0 + sin(float(x) * 0.021) * 8.0 + sin(float(x) * 0.07) * 3.0
				R.put(float(x), 246.0 - h, 1.0, h, "#1746a8", 0.45)
		"deepseek":
			for i in range(7):
				var x: float = float(20 + i * 58)
				var w: float = float(10 + R.r(16))
				for y in range(46, 190):
					var dy: float = float(y - 46)
					R.put(x + dy * 0.35, float(y), w + dy * 0.12, 1.0, "#a8c4ff", 0.07 * (1.0 - dy / 144.0))
			for i in range(11):
				var x: float = float(6 + i * 38 + R.r(16))
				var h: int = 18 + R.r(46)
				for y in range(h):
					R.put(x + sin(float(y) * 0.18 + float(i)) * 4.0, 246.0 - float(y), 3.0, 1.0, "#123a8f", 0.7)
			for x in range(int(ArcadeGfx.W)):
				R.put(float(x), 240.0 - sin(float(x) * 0.04) * 3.0, 1.0, 10.0, "#081236", 1.0)
		"minimax":
			for i in range(40):
				var h: float = 14.0 + absf(sin(float(i) * 0.55) * cos(float(i) * 0.21)) * 74.0
				R.put(float(i * 10 + 2), 146.0 - h, 5.0, h * 2.0, gfx.ramp(["#ff7a3d", "#ff4f5e", "#c41e6a"], float(i) / 39.0), 0.1)
			for x in range(0, int(ArcadeGfx.W), 40):
				R.put(float(x), 236.0, 38.0, 10.0, "#5e1420", 0.9)
				R.put(float(x + 20), 226.0, 38.0, 9.0, "#4a0d18", 0.9)
		"grok":
			for _i in range(110):
				R.put(float(R.r(int(ArcadeGfx.W))), 48.0 + float(R.r(194)), 1.0, 1.0, "#ffffff", 0.1 + float(R.r(5)) / 10.0)
			for a in range(0, 1440, 2):
				var u: float = float(a) * PI / 720.0
				var k: float = 0.5 + 0.5 * cos(u + 0.8)
				for d in range(0, 16, 2):
					R.put(200.0 + cos(u) * float(66 + d), 146.0 + sin(u) * float(66 + d), 1.0, 1.0, "#dfe7f2", 0.075 * k * (1.0 - float(d) / 16.0))
			for q in range(-120, 120):
				R.put(200.0 + float(q), 146.0 - float(q) * 0.8, 3.0, 1.0, "#dfe7f2", 0.16 * (1.0 - absf(float(q)) / 120.0))
		"mistral":
			var cols: Array[String] = ["#ffd800", "#ffaf00", "#ff8205", "#fa500f", "#e10500"]
			for i in range(cols.size()):
				for x in range(0, int(ArcadeGfx.W), 16):
					var off: float = float(((x / 16) + i) % 2) * 8.0
					var op: float = 0.05 + float((((x / 16) * 7 + i * 3) % 5)) * 0.022
					R.put(float(x), 66.0 + float(i * 34) + off, 15.0, 26.0, cols[i], op)
			for x in range(int(ArcadeGfx.W)):
				var h: float = 16.0 + floor((sin(float(x) * 0.05) + sin(float(x) * 0.017)) * 7.0)
				R.put(float(x), 246.0 - h, 1.0, h, "#1c0a02", 0.75)
			for y in range(74):
				var w: float = 1.0 + pow(float(y) / 74.0, 2.0) * 16.0
				R.put(332.0 - w, 170.0 + float(y), 2.0, 1.0, "#2a0d04", 1.0)
				R.put(332.0 + w, 170.0 + float(y), 2.0, 1.0, "#2a0d04", 1.0)
				if y % 9 < 2:
					R.put(332.0 - w, 170.0 + float(y), w * 2.0, 1.0, "#2a0d04", 1.0)
		"qwen":
			for k in range(7):
				var s: int = 20 + k * 22
				for q in range(6):
					var a: float = float(q) * 1.0472
					var b: float = a + 1.0472
					for i in range(s):
						var u: float = float(i) / float(s)
						var x: float = 200.0 + (cos(a) * (1.0 - u) + cos(b) * u) * float(s) * 1.5
						var y: float = 146.0 + (sin(a) * (1.0 - u) + sin(b) * u) * float(s)
						if y > 46.0 and y < 246.0:
							R.put(x, y, 2.0, 1.0, "#8f8bff", 0.24 - float(k) * 0.025)
			_dots(R, 60, "#c9c6ff")
		"llama":
			_dots(R, 70, "#ffffff", 0.6)
			for spec in [[0.013, 92.0, "#1c2a66", true], [0.021, 62.0, "#241c58", false], [0.034, 34.0, "#160f3a", false]]:
				var freq: float = spec[0]
				var mh: float = spec[1]
				var mc: String = spec[2]
				var sn: bool = spec[3]
				for x in range(int(ArcadeGfx.W)):
					var yy: float = mh * (0.55 + 0.45 * absf(sin(float(x) * freq + mh))) + sin(float(x) * 0.3) * 2.0
					R.put(float(x), 246.0 - yy, 1.0, yy, mc, 0.9)
					if sn and yy > mh * 0.82:
						R.put(float(x), 246.0 - yy, 1.0, (yy - mh * 0.8) * 0.8, "#cfe0ff", 0.55)
		"glm":
			for x in range(6, int(ArcadeGfx.W), 44):
				R.put(float(x), 50.0, 36.0, 196.0, "#0a1022", 0.9)
				R.put(float(x), 50.0, 36.0, 1.0, "#5f8dff", 0.4)
				for y in range(56, 240, 11):
					R.put(float(x + 3), float(y), 30.0, 8.0, "#16213f", 0.9)
					R.put(float(x + 3), float(y), 30.0, 1.0, "#2c417c", 0.7)
					for i in range(5):
						R.put(float(x + 17 + i * 3), float(y + 3), 1.0, 3.0, "#2c417c", 0.8)
		"internlm":
			R.put(14.0, 52.0, 372.0, 188.0, "#5b3d22", 1.0)
			R.put(18.0, 56.0, 364.0, 180.0, "#12352a", 1.0)
			for _i in range(260):
				R.put(18.0 + float(R.r(350)), 58.0 + float(R.r(174)), 6.0 + float(R.r(16)), 1.0, "#cfe6da", 0.04)
			for j in range(9):
				var x: int = 30 + R.r(20)
				while x < 360:
					var w: int = 3 + R.r(16)
					if R.r(4) != 0:
						R.put(float(x), float(68 + j * 18), float(w), 1.0, "#e9f4ec", 0.26)
						if R.r(2) != 0:
							R.put(float(x), float(65 + j * 18), 1.0, 7.0, "#e9f4ec", 0.26)
					x += w + 5
			for a in range(90):
				R.put(306.0 + cos(float(a) * 0.07) * 26.0, 106.0 + sin(float(a) * 0.07) * 26.0, 1.0, 1.0, "#ffe9a8", 0.6)
			for i in range(40):
				R.put(68.0 + float(i), 206.0 - float(i), 1.0, 1.0, "#ffc2d1", 0.6)
				R.put(68.0 + float(i), 206.0, 1.0, 1.0, "#ffc2d1", 0.6)
				R.put(108.0, 206.0 - float(i), 1.0, 1.0, "#ffc2d1", 0.6)
			R.put(30.0, 236.0, 26.0, 3.0, "#ffffff", 0.7)
			R.put(64.0, 236.0, 12.0, 3.0, "#ffb3c6", 0.7)
		"yi":
			for a in range(-26, 27):
				var h: float = sqrt(float(26 * 26 - a * a))
				R.put(292.0 + float(a), 92.0 - h, 1.0, h * 2.0, "#00ff25", 0.16)
			for hill in [[0.011, 120.0, 0.1], [0.018, 84.0, 0.16], [0.027, 48.0, 0.3]]:
				for x in range(int(ArcadeGfx.W)):
					var y: float = float(hill[1]) * pow(0.5 + 0.5 * sin(float(x) * float(hill[0]) + float(hill[1])), 1.6) + 8.0
					var q: float = 0.0
					while q < y:
						R.put(float(x), 246.0 - y + q, 1.0, 3.0, "#dfeee4", float(hill[2]) * (1.0 - q / y))
						q += 3.0
			for bam in [[22, 6], [40, 4], [368, 6], [386, 5]]:
				var bx: float = float(bam[0])
				var bw: float = float(bam[1])
				for y in range(46, 246, 34):
					R.put(bx, float(y), bw, 32.0, "#35503f", 0.9)
					R.put(bx, float(y), 1.0, 32.0, "#7fa38c", 0.6)
					R.put(bx - 1.0, float(y + 32), bw + 2.0, 2.0, "#1a2a20", 1.0)
					for q in range(13):
						R.put(bx + (bw + float(q) if bx < 200.0 else -float(q)), float(y + 6) + float(q) * 0.5, 2.0, 2.0, "#35503f", 0.7)
		"gemma":
			for q in [40.0, 66.0, 92.0]:
				_line_p(R, 0.0, 146.0 - q, ArcadeGfx.W, 146.0 - q, "#8fc0ff", 0.2)
				_line_p(R, 0.0, 146.0 + q, ArcadeGfx.W, 146.0 + q, "#8fc0ff", 0.2)
				_line_p(R, 200.0 - q, 46.0, 200.0 - q, 246.0, "#8fc0ff", 0.2)
				_line_p(R, 200.0 + q, 46.0, 200.0 + q, 246.0, "#8fc0ff", 0.2)
			for rad in [60.0, 90.0]:
				for a in range(0, 720, 2):
					R.put(200.0 + cos(float(a)) * rad, 146.0 + sin(float(a)) * rad, 1.0, 1.0, "#8fc0ff", 0.3)
			for gem in [[62.0, 110.0, 26.0], [338.0, 184.0, 30.0], [330.0, 88.0, 14.0], [80.0, 208.0, 13.0]]:
				var X: float = gem[0]
				var Y: float = gem[1]
				var z: float = gem[2]
				_line_p(R, X - z, Y - z * 0.3, X - z * 0.5, Y - z * 0.75, "#dff0ff", 0.6)
				_line_p(R, X - z * 0.5, Y - z * 0.75, X + z * 0.5, Y - z * 0.75, "#dff0ff", 0.6)
				_line_p(R, X + z * 0.5, Y - z * 0.75, X + z, Y - z * 0.3, "#dff0ff", 0.6)
				_line_p(R, X - z, Y - z * 0.3, X + z, Y - z * 0.3, "#dff0ff", 0.6)
				_line_p(R, X - z, Y - z * 0.3, X, Y + z, "#dff0ff", 0.6)
				_line_p(R, X + z, Y - z * 0.3, X, Y + z, "#dff0ff", 0.6)
				_line_p(R, X - z * 0.35, Y - z * 0.3, X, Y + z, "#8fc0ff", 0.5)
				_line_p(R, X + z * 0.35, Y - z * 0.3, X, Y + z, "#8fc0ff", 0.5)
		"longcat":
			R.put(8.0, 60.0, 384.0, 18.0, "#d5ffd9", 0.16)
			R.put(374.0, 78.0, 18.0, 150.0, "#d5ffd9", 0.16)
			R.put(26.0, 210.0, 348.0, 18.0, "#d5ffd9", 0.16)
			R.put(8.0, 96.0, 18.0, 132.0, "#d5ffd9", 0.16)
			for x in range(14, 384, 16):
				R.put(float(x), 60.0, 5.0, 18.0, "#0d6a2a", 0.5)
				if x > 26 and x < 366:
					R.put(float(x), 210.0, 5.0, 18.0, "#0d6a2a", 0.5)
			for y in range(86, 226, 16):
				R.put(374.0, float(y), 18.0, 5.0, "#0d6a2a", 0.5)
				if y > 104:
					R.put(8.0, float(y), 18.0, 5.0, "#0d6a2a", 0.5)
			R.put(4.0, 88.0, 26.0, 22.0, "#d5ffd9", 0.4)
			R.put(4.0, 82.0, 7.0, 7.0, "#d5ffd9", 0.4)
			R.put(23.0, 82.0, 7.0, 7.0, "#d5ffd9", 0.4)
			R.put(10.0, 95.0, 3.0, 7.0, "#04140a", 1.0)
			R.put(21.0, 95.0, 3.0, 7.0, "#04140a", 1.0)
			_dots(R, 40, "#d5ffd9")
		"ernie":
			for i in range(24):
				var x: int = i * 17
				var h: int = 40 + R.r(100)
				R.put(float(x), float(246 - h), 15.0, float(h), "#0a1034" if i % 2 != 0 else "#0d1645", 0.95)
				for y in range(246 - h + 5, 226, 7):
					for k in range(2, 13, 4):
						if R.r(3) != 0:
							R.put(float(x + k), float(y), 2.0, 3.0, ["#5fe0ff", "#ffd34d", "#7a3cff"][R.r(3)], 0.4)
			R.put(0.0, 226.0, ArcadeGfx.W, 20.0, "#04060f", 1.0)
			for x in range(0, int(ArcadeGfx.W), 26):
				R.put(float(x), 235.0, 14.0, 2.0, "#ffd34d", 0.5)
		"doubao":
			for i in range(6):
				var x: float = float(10 + i * 66)
				var c: String = ["#36e2c0", "#b06bff", "#4a5cff"][i % 3]
				var oy: float = 52.0 + float((i % 2) * 12)
				R.put(x, oy, 52.0, 176.0, "#0c0a24", 0.8)
				R.put(x, oy, 52.0, 1.0, c, 0.6)
				for k in range(3):
					var y: float = oy + 8.0 + float(k * 55)
					R.put(x + 4.0, y, 44.0, 40.0, c, 0.12 + float(k) * 0.04)
					for q in range(9):
						R.put(x + 22.0 + float(q), y + 13.0 + float(q) * 0.5, 1.0, 14.0 - float(q), c, 0.4)
					R.put(x + 4.0, y + 43.0, 28.0, 2.0, "#ffffff", 0.25)
					R.put(x + 4.0, y + 47.0, 18.0, 2.0, "#ffffff", 0.15)
		"hunyuan":
			for X in [56.0, 344.0]:
				R.put(X - 30.0, 60.0, 60.0, 178.0, "#071c42", 0.9)
				R.put(X - 30.0, 60.0, 60.0, 2.0, "#ffd34d", 0.7)
				R.put(X - 25.0, 68.0, 50.0, 92.0, "#0e3a7c", 0.8)
				for _i in range(26):
					var gx: float = X - 20.0 + float(R.r(40))
					var gy: float = 92.0 + float(R.r(62))
					var gc: String = ["#ffd34d", "#b06bff", "#3a9bff", "#ff4f9a"][R.r(4)]
					R.put(gx - 3.0, gy - 2.0, 7.0, 5.0, gc, 0.6)
					R.put(gx - 2.0, gy - 3.0, 5.0, 7.0, gc, 0.6)
					R.put(gx - 1.0, gy - 2.0, 2.0, 1.0, "#ffffff", 0.7)
				R.put(X - 10.0, 172.0, 20.0, 20.0, "#0b56c4", 1.0)
				R.put(X - 2.0, 176.0, 4.0, 12.0, "#ffd34d", 1.0)
				R.put(X - 14.0, 204.0, 28.0, 18.0, "#020a1c", 1.0)
			for a in range(24):
				for d in range(40, 120, 3):
					R.put(200.0 + cos(float(a) * 0.2618) * float(d), 146.0 + sin(float(a) * 0.2618) * float(d) * 0.8, 2.0, 2.0, "#ffd34d", 0.09)
		"nova":
			for j in range(4):
				var y: float = float(84 + j * 50)
				R.put(0.0, y, ArcadeGfx.W, 3.0, "#5a3a78", 0.8)
				var x: int = 4
				while x < int(ArcadeGfx.W) - 14:
					var w: int = 12 + R.r(16)
					var h: int = 12 + R.r(20)
					if R.r(5) != 0:
						R.put(float(x), y - float(h), float(w), float(h), ["#8a5f34", "#a57544", "#6d4826"][R.r(3)], 0.6)
						R.put(float(x), y - float(h), float(w), 1.0, "#dcae74", 0.5)
						R.put(float(x) + float(w) * 0.5 - 1.0, y - float(h), 2.0, float(h), "#dcae74", 0.35)
					x += w + 3
			for x in range(0, int(ArcadeGfx.W), 66):
				R.put(float(x), 46.0, 3.0, 200.0, "#4a2e66", 0.9)
		"mapper":
			for mx in range(24, int(ArcadeGfx.W), 22):
				R.put(float(mx), 58.0, 1.0, 160.0, "#ff66ab", 0.1)
			for my in range(58, 220, 20):
				R.put(24.0, float(my), 352.0, 1.0, "#ff66ab", 0.1)
			R.put(24.0, 222.0, 352.0, 1.0, "#ffd1e6", 0.5)
			for i in range(89):
				var major: bool = i % 4 == 0
				R.put(24.0 + float(i * 4), 222.0 - (6.0 if major else 2.0), 1.0, 6.0 if major else 2.0, "#ffffff" if major else "#4fc3ff", 0.45)
			_dots(R, 30, "#ffd1e6")
		"suno":
			for r_i in range(12):
				var py: float = roundf(64.0 + 14.7 * (11.0 - float(r_i)) - 7.35)
				var is_black: bool = r_i in [1, 4, 6, 9, 11]
				R.put(0.0, py, ArcadeGfx.W, 14.0, "#0b080d" if is_black else "#1c1219", 0.75)
		"rwkv":
			_dots(R, 70, "#ffffff", 0.6)
			for a in range(-34, 35):
				var h: float = sqrt(float(34 * 34 - a * a))
				R.put(306.0 + float(a), 96.0 - h, 1.0, h * 2.0, "#e6dcff", 0.26)
			for cr in [[296, 88, 7], [318, 104, 9], [308, 78, 4]]:
				var r_c: int = cr[2]
				for a in range(-r_c, r_c + 1):
					var h: float = sqrt(float(r_c * r_c - a * a))
					R.put(float(cr[0] + a), float(cr[1]) - h, 1.0, h * 2.0, "#241448", 0.3)
			_tree_p(R, 48.0, 246.0, -1.5, 46.0, 6.0)
			_tree_p(R, 372.0, 246.0, -1.66, 38.0, 5.0)
			R.put(0.0, 240.0, ArcadeGfx.W, 6.0, "#06030f", 1.0)
			for y in [70.0, 80.0]:
				for x in range(int(ArcadeGfx.W)):
					R.put(float(x), y + sin(float(x) / ArcadeGfx.W * 3.14) * 12.0, 1.0, 1.0, "#06030f", 0.8)
			for x in [118.0, 128.0, 164.0, 240.0]:
				var y: float = 65.0 + sin(x / ArcadeGfx.W * 3.14) * 12.0
				R.put(x, y, 6.0, 5.0, "#06030f", 1.0)
				R.put(x - 2.0, y - 2.0, 4.0, 4.0, "#06030f", 1.0)
				R.put(x + 5.0, y + 2.0, 5.0, 2.0, "#06030f", 1.0)

func _live_boss(ai_id: String, now: float, beat: float, fight: OverdriveFight) -> void:
	match ai_id:
		"claude":
			for i in range(16):
				var y: float = 246.0 - fposmod(now * float(9 + (i % 5) * 4) + float(i * 41), 200.0)
				g.global_alpha = 0.35
				var sz: float = float(1 + i % 2)
				gfx.rect(fposmod(float(i * 53) + sin(now + float(i)) * 9.0, ArcadeGfx.W), y, sz, sz, "#f0c9a8")
		"openai":
			var y: float = 46.0 + fposmod(now * 34.0, 200.0)
			g.global_alpha = 0.07
			gfx.rect(0.0, y, ArcadeGfx.W, 8.0, "#ffffff")
			g.global_alpha = 0.16
			gfx.rect(0.0, y + 8.0, ArcadeGfx.W, 1.0, "#ffffff")
		"gemini":
			for i in range(9):
				var k: float = maxf(0.0, sin(now * 1.4 + float(i) * 2.1))
				var r: float = ArcadeGfx.px(k * 6.0)
				if r <= 0.0:
					continue
				var x: float = float(24 + (i * 83) % 370)
				var y: float = float(62 + (i * 57) % 160)
				g.global_alpha = k * 0.6
				var c: String = ["#4796e4", "#847ace", "#c3677f"][i % 3]
				gfx.rect(x - r, y, r * 2.0 + 1.0, 1.0, c)
				gfx.rect(x, y - r, 1.0, r * 2.0 + 1.0, c)
				gfx.rect(x - r / 3.0, y - r / 3.0, r / 1.5, r / 1.5, c)
		"kimi":
			var k: float = fposmod(now * 0.35, 1.0)
			g.global_alpha = 0.5 * (1.0 - k)
			for i in range(16):
				gfx.rect(330.0 - k * 260.0 + float(i * 3), 54.0 + k * 70.0 - float(i) * 0.8, 3.0, 1.0, "#bfe0ff")
		"deepseek":
			for i in range(18):
				var u: float = fposmod(now * float(10 + (i % 4) * 5) + float(i * 37), 200.0)
				var sz: float = float(1 + i % 3)
				g.global_alpha = 0.35
				gfx.rect(fposmod(float(i * 71) + sin(now * 1.5 + float(i)) * 5.0, ArcadeGfx.W), 246.0 - u, sz, sz, "#a8c4ff")
			g.global_alpha = 0.16
			var wx: float = ArcadeGfx.W + 60.0 - fposmod(now * 13.0, ArcadeGfx.W + 160.0)
			gfx.img("deepseek", wx, 74.0 + sin(now * 0.6) * 9.0, 64.0)
		"minimax":
			for x in range(0, int(ArcadeGfx.W), 6):
				var h: float = 9.0 + sin(now * 7.0 + float(x) * 0.21) * 5.0 + sin(now * 11.0 + float(x) * 0.5) * 4.0 + beat * 16.0
				g.global_alpha = 0.34
				gfx.rect(float(x), 246.0 - h, 6.0, h, "#c41e3a")
				gfx.rect(float(x + 1), 246.0 - h * 0.65, 4.0, h * 0.65, "#ff7a3d")
				gfx.rect(float(x + 2), 246.0 - h * 0.3, 2.0, h * 0.3, "#ffd36b")
			for i in range(14):
				g.global_alpha = 0.5
				gfx.rect(fposmod(float(i * 61) + sin(now * 2.0 + float(i)) * 8.0, ArcadeGfx.W), 240.0 - fposmod(now * float(22 + (i % 4) * 9) + float(i * 29), 185.0), 1.0, 1.0, "#ffb35c")
		"grok":
			for i in range(12):
				var u: float = now * (0.18 + float(i % 3) * 0.05) + float(i) * 0.52
				var r: float = float(86 + (i % 4) * 9)
				g.global_alpha = 0.3
				gfx.rect(200.0 + cos(u) * r * 1.6, 146.0 + sin(u) * r * 0.55, 2.0, 1.0, "#dfe7f2")
		"mistral":
			_drift(now, 14, ["#ffd800", "#ff8205"], 10.0)
		"qwen":
			for i in range(8):
				var u: float = fposmod(now * 0.25 + float(i) / 8.0, 1.0)
				g.global_alpha = 0.4 * (1.0 - u)
				gfx.draw_text("V%.1f" % (2.0 + float(i) * 0.5), float(20 + i * 47), 240.0 - u * 170.0, "#8f8bff")
		"llama":
			for i in range(4):
				var x: float = fposmod(now * float(5 + i * 2) + float(i * 113), ArcadeGfx.W + 60.0) - 40.0
				g.global_alpha = 0.1
				gfx.rect(x, float(66 + i * 19), 40.0, 5.0, "#ffffff")
				gfx.rect(x + 8.0, float(62 + i * 19), 22.0, 4.0, "#ffffff")
		"glm":
			for i in range(90):
				if sin(now * float(3 + i % 5) + float(i) * 1.7) > 0.1:
					g.global_alpha = 0.65
					gfx.rect(float(12 + (i % 9) * 44 + (i % 3) * 3), float(59 + (i / 9) * 22 + (i % 2) * 11), 2.0, 2.0, "#3dffb0" if i % 7 != 0 else "#ff4f5e")
		"internlm":
			_drift(now, 12, ["#ffffff"], 5.0, 0.16)
		"yi":
			for pair in [[92.0, 0.0], [330.0, 1.6]]:
				var x: float = pair[0]
				var y: float = 60.0 + (0.5 + 0.5 * sin(now * 2.2 + pair[1])) * 120.0
				g.global_alpha = 0.35
				gfx.rect(x, 46.0, 1.0, y - 46.0, "#e9f4ec")
				gfx.stamp(x, y, 7.0, "#e9f4ec")
				gfx.stamp(x, y, 4.0, "#00c71c")
		"gemma":
			var pts: Array = [[50.0, 98.0], [350.0, 170.0], [334.0, 80.0], [76.0, 202.0], [120.0, 66.0], [280.0, 226.0], [200.0, 60.0]]
			for i in range(pts.size()):
				var k: float = maxf(0.0, sin(now * 2.0 + float(i) * 1.7))
				var r: float = ArcadeGfx.px(k * 4.0)
				if r <= 0.0:
					continue
				g.global_alpha = k * 0.8
				gfx.rect(float(pts[i][0]) - r, float(pts[i][1]), r * 2.0 + 1.0, 1.0, "#ffffff")
				gfx.rect(float(pts[i][0]), float(pts[i][1]) - r, 1.0, r * 2.0 + 1.0, "#ffffff")
		"longcat":
			for i in range(6):
				var u: float = fposmod(now * 0.3 + float(i) / 6.0, 1.0)
				g.global_alpha = 0.5 * (1.0 - u)
				gfx.draw_text("Z", 26.0 + u * 40.0 + float(i * 4), 84.0 - u * 30.0, "#d5ffd9", float(1 + i % 2))
		"ernie":
			for i in range(7):
				var d: float = 1.0 if i % 2 != 0 else -1.0
				var x: float = fposmod(d * now * float(60 + i * 13) + float(i * 77), ArcadeGfx.W + 20.0) - 10.0
				g.global_alpha = 0.8
				gfx.rect(x, 240.0 if d > 0.0 else 229.0, 5.0, 2.0, "#ff4f5e" if d > 0.0 else "#fff2b0")
		"doubao":
			for i in range(9):
				var u: float = fposmod(now * 0.4 + float(i) / 9.0, 1.0)
				var x: float = 376.0 + sin(now * 3.0 + float(i * 2)) * 9.0 - float((i % 2) * 350)
				var y: float = 240.0 - u * 170.0
				g.global_alpha = 0.7 * (1.0 - u)
				gfx.rect(x, y, 2.0, 2.0, "#ff4f9a")
				gfx.rect(x + 3.0, y, 2.0, 2.0, "#ff4f9a")
				gfx.rect(x, y + 2.0, 5.0, 1.0, "#ff4f9a")
				gfx.rect(x + 1.0, y + 3.0, 3.0, 1.0, "#ff4f9a")
				gfx.rect(x + 2.0, y + 4.0, 1.0, 1.0, "#ff4f9a")
		"hunyuan":
			for X in [56.0, 344.0]:
				for i in range(15):
					g.global_alpha = 0.95 if (int(floor(now * 5.0)) % 3 == i % 3) else 0.2
					gfx.rect(X - 29.0 + float(i * 4), 62.0, 2.0, 2.0, "#ffd34d")
		"nova":
			for i in range(4):
				var x: float = fposmod(now * float(22 + i * 6) + float(i * 120), ArcadeGfx.W + 40.0) - 20.0
				var y: float = float(62 + i * 46) + sin(now * 2.0 + float(i)) * 4.0
				g.global_alpha = 0.5
				gfx.rect(x - 6.0, y, 13.0, 1.0, "#ffffff")
				gfx.rect(x - 2.0, y + 1.0, 5.0, 2.0, "#8ea0c8")
				gfx.rect(x - 3.0, y + 4.0, 7.0, 5.0, "#c08a4e")
				gfx.rect(x, y + 1.0, 1.0, 1.0, "#ff4f5e" if fposmod(now * 5.0, 2.0) < 1.0 else "#3dffb0")
		"mapper":
			var mc_k: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat if fight != null else null
			var k_lvl: float = mc_k.kiai_level(fight) if mc_k != null else 0.0
			var bg_tex: Texture2D = gfx.get_img("bg-mapper")
			if bg_tex != null and bg_tex.get_width() > 0:
				g.save()
				g.image_smoothing = true
				g.global_alpha = 0.62 + 0.07 * k_lvl
				g.draw_image_region(bg_tex, 0.0, float(bg_tex.get_height()) * 0.0614, float(bg_tex.get_width()), float(bg_tex.get_height()) * 0.8772, -ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
				g.restore()
				var div_col: String = ("#00eeff" if (fight != null and fight.extra_rush and k_lvl > 0.55) else "#ff66ab")
				g.global_alpha = 0.5 + 0.22 * k_lvl
				for my in range(50, 246, 12):
					gfx.rect(199.0, float(my), 2.0, 6.0, div_col)
					if k_lvl > 0.45:
						gfx.rect(199.5, float(my) + 1.0, 1.0, 4.0, "#ffffff")
			var sx: float = 24.0 + fposmod(now * 44.0, 352.0)
			if k_lvl > 0.05:
				g.global_alpha = 0.16 + 0.28 * k_lvl
				gfx.rect(24.0, 221.0, 352.0, 2.0, "#00eeff" if (fight != null and fight.extra_rush) else "#ff66ab")
			g.global_alpha = 0.7 + 0.2 * k_lvl
			gfx.rect(sx, 212.0, 1.0 + (1.0 if k_lvl > 0.4 else 0.0), 14.0, "#ffffff" if k_lvl > 0.65 else "#ffc53d")
		"suno":
			_live_suno(fight)
		"rwkv":
			for i in range(7):
				var u: float = fposmod(now * 0.12 + float(i) / 7.0, 1.0)
				var bx: float = fposmod(float(i * 71) + sin(u * 14.0 + float(i)) * 16.0 + 400.0, ArcadeGfx.W)
				var by: float = 50.0 + u * 190.0
				g.global_alpha = 0.6
				gfx.rect(bx, by, 4.0, 1.0, "#0b0620")
				gfx.rect(bx + 1.0, by + 1.0, 2.0, 1.0, "#4a3a9a")

# arcade.js:368-371 - normal Pong room
func draw_pong_room(lit: bool = false) -> void:
	g.global_alpha = 1.0
	if lit: # scripts/arenes/think_1 to think_5
		_draw_lines({"a": "#0a0f26", "l": "pong", "g": ArcadeGfx.RAINBOW})
		return
	var tex: Texture2D = gfx.layer("pong", func(painter: ArcadeGfx.LayerPainter) -> void:
		painter.put(0.0, 44.0, ArcadeGfx.W, 204.0, "#080c20", 0.8)
		for x in range(0, int(ArcadeGfx.W), 20):
			painter.put(float(x), 44.0, 1.0, 204.0, ArcadeGfx.N["ar"], 0.13)
		for y in range(46, 248, 20):
			painter.put(0.0, float(y), ArcadeGfx.W, 1.0, ArcadeGfx.N["ar"], 0.13)
		for i in range(9):
			var cx: int = 40 + painter.r(16) * 20
			var cy: int = 46 + painter.r(10) * 20
			var cc: String = ArcadeGfx.N["cy"] if i % 3 != 0 else ArcadeGfx.N["mg"]
			painter.put(float(cx - 1), float(cy - 1), 3.0, 3.0, cc, 0.55)
			for _k in range(3):
				var v: int = painter.r(2)
				var l: int = (1 + painter.r(2)) * 20
				if (cy + l < 246 if v != 0 else cx + l < 360):
					painter.put(float(cx), float(cy), 1.0 if v != 0 else float(l), float(l) if v != 0 else 1.0, cc, 0.3)
					if v != 0:
						cy += l
					else:
						cx += l
			painter.put(float(cx - 1), float(cy - 1), 3.0, 3.0, cc, 0.55)
		painter.put(0.0, 0.0, ArcadeGfx.W, 41.0, "#0a0f26", 0.85)
		for x in range(int(ArcadeGfx.W)):
			var c: String = gfx.ramp(ArcadeGfx.RAINBOW, float(x) / ArcadeGfx.W)
			for pair in [[42, 1.0], [43, 1.0], [41, 0.3], [44, 0.3], [45, 0.15], [40, 0.12], [248, 1.0], [249, 1.0], [247, 0.3], [250, 0.3], [246, 0.15]]:
				painter.put(float(x), float(pair[0]), 1.0, 1.0, c, float(pair[1]))
		for y in range(50, 246, 12):
			painter.put(198.0, float(y), 4.0, 6.0, ArcadeGfx.N["vi"], 0.2)
			painter.put(199.0, float(y), 2.0, 6.0, ArcadeGfx.N["vi"], 1.0)
		for a in range(360):
			painter.put(200.0 + cos(float(a)) * 25.0, 146.0 + sin(float(a)) * 25.0, 1.0, 1.0, ArcadeGfx.N["vi"], 0.8)
	)
	gfx.back(tex, false)

# salles.js:30-41 - room(ai, now, rage, playing)
func _draw_lines(q: Dictionary) -> void:
	var tex: Texture2D = gfx.layer("cadre-" + str(q["l"]) + str(q["a"]), func(painter: ArcadeGfx.LayerPainter) -> void:
		painter.img.fill_rect(Rect2i(0, 46, int(ArcadeGfx.W), 200), Color(0, 0, 0, 0)) # the lit floor shows here
		painter.put(0.0, 0.0, ArcadeGfx.W, 41.0, q["a"], 0.75)
		for x in range(int(ArcadeGfx.W)):
			var c: String = gfx.ramp(q["g"], float(x) / ArcadeGfx.W)
			for pair in [[42, 1.0], [43, 1.0], [41, 0.35], [44, 0.35], [45, 0.18], [40, 0.12], [248, 1.0], [249, 1.0], [247, 0.35], [250, 0.35], [246, 0.18]]:
				painter.put(float(x), float(pair[0]), 1.0, 1.0, c, float(pair[1]))
		for y in range(50, 246, 12):
			painter.put(199.0, float(y), 2.0, 6.0, q["g"][1], 0.55)
	)
	gfx.back(tex)

func draw_room(ai_id: String, now: float, rage: bool, playing: bool, beat: float = 0.0, player_name: String = "SAYA", fight: OverdriveFight = null, lit: bool = false) -> void:
	var q: Dictionary = spec_for(ai_id)
	g.global_alpha = 1.0
	if lit: # the floor is already there (scripts/arenes): only the frame and the lines
		_draw_lines(q)
		if ai_id == "suno":
			_live_suno(fight)
		g.global_alpha = 1.0
		return
	var tex: Texture2D = gfx.layer("salle-" + ai_id, func(painter: ArcadeGfx.LayerPainter) -> void:
		painter.put(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#05060f", 1.0)
		for y in range(46, 247):
			painter.put(0.0, float(y), ArcadeGfx.W, 1.0, gfx.ramp([q["a"], q["b"]], float(y - 46) / 200.0), 1.0)
		_paint_boss(ai_id, painter)
		for x in range(0, int(ArcadeGfx.W), 20):
			painter.put(float(x), 46.0, 1.0, 200.0, q["l"], 0.09)
		for y in range(46, 248, 20):
			painter.put(0.0, float(y), ArcadeGfx.W, 1.0, q["l"], 0.09)
		painter.put(0.0, 0.0, ArcadeGfx.W, 41.0, q["a"], 0.75)
		for x in range(int(ArcadeGfx.W)):
			var c: String = gfx.ramp(q["g"], float(x) / ArcadeGfx.W)
			for pair in [[42, 1.0], [43, 1.0], [41, 0.35], [44, 0.35], [45, 0.18], [40, 0.12], [248, 1.0], [249, 1.0], [247, 0.35], [250, 0.35], [246, 0.18]]:
				painter.put(float(x), float(pair[0]), 1.0, 1.0, c, float(pair[1]))
		for y in range(50, 246, 12):
			painter.put(198.0, float(y), 4.0, 6.0, q["g"][1], 0.22)
			painter.put(199.0, float(y), 2.0, 6.0, q["g"][1], 1.0)
		for a in range(360):
			painter.put(200.0 + cos(float(a)) * 25.0, 146.0 + sin(float(a)) * 25.0, 1.0, 1.0, q["g"][1], 0.8)
	)
	gfx.back(tex, ai_id == "longcat")
	g.global_alpha = 0.1 + beat * 0.12
	gfx.img(ai_id, 148.0, 94.0, 104.0)
	g.global_alpha = 1.0
	_live_boss(ai_id, now, beat, fight)
	g.global_alpha = 1.0
	if playing:
		var t0: String = gfx.tr_str(str(q["cli"][0])).replace("{N}", player_name)
		var t1: String = gfx.tr_str(str(q["cli"][1])).replace("{N}", player_name)
		var w: float = maxf(gfx.raw_text_width(t0), gfx.raw_text_width(t1)) + 12.0
		g.global_alpha = 0.5
		gfx.rect(8.0, 51.0, w, 22.0, q["g"][1])
		g.global_alpha = 0.85
		gfx.rect(9.0, 52.0, w - 2.0, 20.0, "#070810")
		g.global_alpha = 0.6
		gfx.draw_raw_text(t0, 14.0, 55.0, q["g"][0])
		gfx.draw_raw_text(t1, 14.0, 64.0, q["g"][1])
		if fposmod(now * 2.0, 2.0) < 1.0:
			gfx.rect(15.0 + gfx.raw_text_width(t1), 64.0, 3.0, 5.0, q["g"][0])
		g.global_alpha = 1.0
	if q.has("big"):
		var big_s: String = str(q["big"])
		var bx: float = 200.0 - gfx.raw_text_width(big_s, 8.0) * 0.5
		for i in range(big_s.length()):
			var ch: String = big_s[i]
			g.global_alpha = 0.2
			gfx.draw_raw_text(ch, bx, 178.0, gfx.ramp(q["g"], float(i) / 5.0), 8.0)
			bx += gfx.raw_text_width(ch, 8.0) + 8.0
		g.global_alpha = 1.0
	if rage:
		gfx.light(func() -> void:
			g.global_alpha = 0.07 + sin(now * 5.0) * 0.025
			gfx.rect(0.0, 46.0, ArcadeGfx.W, 200.0, "#ff2a1f")
		)
	g.global_alpha = 1.0

func _live_suno(fight: OverdriveFight) -> void:
	if fight == null or not fight.cheats.has("suno"):
		return
	var sc: SunoCheat = fight.cheats["suno"] as SunoCheat
	if sc == null or sc.daw.is_empty():
		return
	var d: Dictionary = sc.daw
	var c: float = sc.clock_time(fight)
	var v: float = 92.0
	var key_idx: int = maxi(0, MusicBank.SUNO_TUBES.find(str(d["key"])))
	var tint: String = gfx.ramp(ArcadeGfx.RAINBOW, fposmod(float(key_idx) / 10.0, 1.0))
	for r_i in range(12):
		g.global_alpha = 0.8
		var is_black: bool = r_i in [1, 4, 6, 9, 11]
		gfx.rect(0.0, SunoCheat.row_y(r_i) - 7.0, 8.0, 13.0, "#0a0b10" if is_black else "#aeb3c4")
	var G_val: float = float(d["G"])
	var B_val: float = float(d["B"])
	var k_beat: int = int(ceil((c - G_val) / B_val - 200.0 / v / B_val))
	while true:
		var bx: float = 200.0 + (G_val + float(k_beat) * B_val - c) * v
		if bx > ArcadeGfx.W:
			break
		g.global_alpha = 0.2 if k_beat % 4 == 0 else 0.07
		gfx.rect(bx, 46.0, 1.0, 200.0, tint)
		k_beat += 1
	var bg: Array = d["bg"]
	for i in range(bg.size()):
		var n: Dictionary = bg[i]
		var nT: float = float(n["T"])
		var nxt_T: float = float(bg[i + 1]["T"]) if (i + 1 < bg.size()) else (nT + 0.3)
		var nlen: float = minf(0.45, nxt_T - nT)
		var x: float = 200.0 + (nT - c) * v
		var w: float = maxf(4.0, nlen * v - 2.0)
		if x > ArcadeGfx.W or x + w < 9.0:
			continue
		var e: float = c - nT
		var y: float = SunoCheat.row_y(int(n["row"]))
		var fcol: String = gfx.ramp(ArcadeGfx.RAINBOW, float(int(n["row"])) / 12.0)
		var k_lit: float = 0.0 if e < 0.0 else clampf(1.0 - (e - nlen) / 0.5, 0.0, 1.0) * clampf(e / 0.04, 0.0, 1.0)
		g.global_alpha = (0.26 if e < 0.0 else 0.14) + 0.5 * k_lit
		g.set_fill(fcol)
		g.begin_path()
		g.round_rect(x, y - 5.0, w, 10.0, 2.0)
		g.fill()
		if k_lit > 0.0:
			gfx.light(func() -> void:
				g.global_alpha = 0.14 * k_lit
				g.set_fill(fcol)
				g.begin_path()
				g.round_rect(x - 4.0, y - 9.0, w + 8.0, 18.0, 5.0)
				g.fill()
			)
			g.global_alpha = 0.9 * k_lit
			gfx.rect(0.0, y - 7.0, 8.0, 13.0, fcol)
	g.global_alpha = 0.35
	gfx.rect(200.0, 46.0, 1.0, 200.0, "#ffffff")
	g.global_alpha = 1.0
