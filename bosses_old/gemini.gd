class_name LegacyGeminiCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/overdrive.js:107, 211, 250, 293
# and modeles.js:723-743 (gemini / PUB: captcha, stadia, video, ad).

const ADS: Array = [
	["GEMINI ULTRA", "249 E / MOIS"],
	["TA RAM EST PLEINE", "TELECHARGEZ-EN"],
	["PONG PREMIUM", "SANS PUB (OU PRESQUE)"],
	["STADIA REVIENT", "NON, C'EST FAUX"],
	["RAQUETTE A VENDRE", "TRES PEU SERVI"],
]
const VIDEOS: Array[String] = [
	"10 ASTUCES POUR PERDRE",
	"IL BAT GEMINI (CA TOURNE MAL)",
	"PUB 1 SUR 47",
	"ABONNE-TOI, {N}",
	"PONG EN 10 HEURES",
]
const KINDS: Array[String] = ["captcha", "stadia", "video", "ad"]
const TRAIN: Array[String] = [
	"..####....",
	"..#ww#.##.",
	"##########",
	"#ww#ww#ww#",
	"##########",
	".o.o..o.o.",
]

# By level: how many ads, how far apart in time, and how much they slide up and down.
const COUNT: Array[int] = [1, 1, 3, 3, 3]
const EVERY: Array[float] = [0.7, 0.7, 0.7, 0.5, 0.25]
const SLIDE: Array[float] = [0.0, 0.0, 0.0, 16.0, 30.0]

var ads: Array[Dictionary] = []
var kind_cursor: int = -1

func id() -> String:
	return "gemini"

func start(fight: OverdriveFight) -> void:
	ads.clear()
	var lv: int = fight.level()
	var count: int = COUNT[lv]
	if kind_cursor < 0:
		kind_cursor = fight.rng.next_int(4)
	var pname: String = fight.save_data.player_name if fight.save_data != null else "SAYA"
	var xs: Array[float] = [70.0, 150.0, 205.0]
	var ys: Array[float] = [56.0, 104.0, 150.0]
	for i in range(count):
		kind_cursor = (kind_cursor + 1) % 4
		var t0: Array[bool] = []
		for q in range(10):
			t0.append(q % 3 == 1 or fight.rng.next_int(3) == 0)
		var px: float = float(96 + fight.rng.next_int(70)) if count < 2 else (xs[i] + float(fight.rng.next_int(20)))
		var py: float = ys[fight.rng.next_int(3) if count < 2 else i] + float(fight.rng.next_int(12))
		var v_txt: String = VIDEOS[fight.rng.next_int(VIDEOS.size())].replace("{N}", pname)
		ads.append({
			"a": ADS[fight.rng.next_int(ADS.size())],
			"k": KINDS[kind_cursor],
			"v": v_txt,
			"t0": t0,
			"x": px,
			"y": py,
			"y0": py,
			"slide": SLIDE[lv] * (1.0 if i % 2 == 0 else -1.0),
			"t": float(i) * EVERY[lv],
		})

func stop(_fight: OverdriveFight) -> void:
	ads.clear()

func outplayed(_fight: OverdriveFight) -> bool:
	return true

func clear(_fight: OverdriveFight) -> void:
	ads.clear()

func step(_fight: OverdriveFight, dt: float) -> void:
	for w in ads:
		w["t"] = float(w["t"]) - dt
		if float(w["t"]) < 0.0 and float(w["slide"]) != 0.0:
			w["y"] = clampf(float(w["y0"]) + sin(float(w["t"]) * -2.2) * float(w["slide"]), 52.0, 170.0)

func _draw_popup(gfx: ArcadeGfx, g: Canvas2D, w: Dictionary, left_t: float, now: float) -> void:
	var x: float = float(w["x"])
	var y: float = float(w["y"])
	var k: String = str(w["k"])
	var a: Array = w["a"]
	gfx.rect(x + 3.0, y + 3.0, 128.0, 66.0, "#000000")
	if k == "video":
		gfx.rect(x, y, 128.0, 66.0, "#0f0f0f")
		gfx.rect(x + 3.0, y + 3.0, 11.0, 8.0, "#ff0033")
		for q in range(4):
			gfx.rect(x + 7.0 + float(q), y + 5.0 + float(q) * 0.5, 1.0, 5.0 - float(q), "#ffffff")
		gfx.draw_text("YOUTUBE", x + 17.0, y + 5.0, "#ffffff")
		gfx.rect(x + 104.0, y + 3.0, 20.0, 8.0, "#ff0033")
		gfx.draw_text("PUB", x + 108.0, y + 5.0, "#ffffff")
		gfx.rect(x + 3.0, y + 14.0, 122.0, 36.0, "#2a1030")
		var eq_cols: Array[String] = ["#ff0033", "#4796e4", "#ffb900"]
		for q in range(14):
			var bh: float = absf(sin(now * 5.0 + float(q))) * 26.0
			g.global_alpha = 0.5
			gfx.rect(x + 5.0 + float(q) * 8.5, y + 48.0 - bh, 6.0, bh, eq_cols[q % 3])
		g.global_alpha = 1.0
		gfx.rect(x + 52.0, y + 23.0, 24.0, 16.0, "#ff0033")
		for q in range(9):
			gfx.rect(x + 60.0 + float(q), y + 26.0 + float(q) * 0.5, 1.0, 10.0 - float(q), "#ffffff")
		gfx.rect(x + 3.0, y + 51.0, 122.0, 2.0, "#555555")
		gfx.rect(x + 3.0, y + 51.0, 122.0 * clampf(1.0 - left_t / 7.0, 0.05, 1.0), 2.0, "#ff0033")
		gfx.draw_text(str(w["v"]), x + 4.0, y + 57.0, "#ffffff")
	elif k == "stadia":
		var stops: Array = ["#ff4b1f", "#d4287a", "#5a1fb0"]
		for q in range(66):
			gfx.rect(x, y + float(q), 128.0, 1.0, gfx.ramp(stops, float(q) / 65.0))
		gfx.rect(x + 1.0, y + 1.0, 126.0, 11.0, "#1a0a24")
		gfx.draw_text("GOOGLE STORE", x + 4.0, y + 4.0, "#ffffff")
		gfx.rect(x + 116.0, y + 3.0, 8.0, 7.0, "#ff4f5e")
		gfx.mid("X", x + 120.0, y + 4.0, "#ffffff")
		var cx: float = x + 30.0
		var cy: float = y + 33.0 + sin(now * 3.0) * 1.5
		gfx.pill(cx - 22.0, cy - 8.0, 44.0, 15.0, "#ffffff")
		for m in [-1.0, 1.0]:
			gfx.oval(cx + m * 17.0, cy + 5.0, 6.0, 10.0, m * -0.35, "#ffffff")
			gfx.oval(cx + m * 7.0, cy + 3.0, 3.4, 3.4, 0.0, "#ff4b1f")
			gfx.oval(cx + m * 7.0, cy + 3.0, 2.0, 2.0, 0.0, "#1a0a24")
		gfx.rect(cx - 17.0, cy - 3.0, 6.0, 2.0, "#1a0a24")
		gfx.rect(cx - 15.0, cy - 5.0, 2.0, 6.0, "#1a0a24")
		for btn in [[14.0, -5.0], [14.0, 0.0], [11.5, -2.5], [16.5, -2.5]]:
			gfx.rect(cx + btn[0] - 1.0, cy + btn[1] - 1.0, 2.0, 2.0, "#1a0a24")
		gfx.mid("STADIA", x + 91.0, y + 16.0, "#ffffff", 2.0, "#1a0a24")
		gfx.mid("SERVEURS :", x + 91.0, y + 29.0, "#ffe1d6")
		gfx.mid("ETEINTS EN 2023", x + 91.0, y + 37.0, "#ffd34d")
		var blink: bool = fposmod(now * 3.0, 2.0) < 1.0
		gfx.rect(x + 5.0, y + 50.0, 74.0, 12.0, "#ffffff" if blink else "#ffd34d")
		gfx.mid("BUY STADIA", x + 42.0, y + 54.0, "#5a1fb0")
		gfx.mid("129,99 E", x + 104.0, y + 54.0, "#ffffff")
	elif k == "captcha":
		gfx.rect(x, y, 128.0, 66.0, "#f4f6fb")
		gfx.rect(x, y, 128.0, 12.0, "#2f6fea")
		gfx.mid("COCHE TOUS LES TRAINS", x + 64.0, y + 4.0, "#ffffff")
		var sky_cols: Array[String] = ["#bcd3e8", "#c8dcc0", "#d8d2c2"]
		var t0: Array = w["t0"]
		var wt: float = float(w["t"])
		for q in range(10):
			var tx: float = x + 5.0 + float((q % 5) * 24)
			var ty: float = y + 15.0 + float((q / 5) * 19)
			var is_train: bool = bool(t0[q])
			gfx.rect(tx, ty, 22.0, 17.0, sky_cols[q % 3])
			gfx.rect(tx, ty + 12.0, 22.0, 5.0, "#8d97a6")
			if is_train:
				for j in range(TRAIN.size()):
					var row_s: String = TRAIN[j]
					for i in range(row_s.length()):
						var ch: String = row_s[i]
						if ch != ".":
							var tc: String = ("#d43a2f" if q % 2 != 0 else "#2a6f4a") if ch == "#" else ("#eaf6ff" if ch == "w" else "#1a1a22")
							gfx.rect(tx + 1.0 + float(i * 2), ty + 3.0 + float(j * 2), 2.0, 2.0, tc)
			else:
				gfx.rect(tx + 9.0, ty + 2.0, 5.0, 11.0, "#23262f")
				gfx.rect(tx + 10.0, ty + 3.0, 3.0, 2.0, "#ff4f5e")
				gfx.rect(tx + 10.0, ty + 6.0, 3.0, 2.0, "#ffb900")
				gfx.rect(tx + 10.0, ty + 9.0, 3.0, 2.0, "#3ac06a")
			if is_train and -wt > 0.5 + float(q) * 0.3:
				gfx.stamp(tx + 18.0, ty + 3.0, 3.0, "#2f6fea")
				gfx.rect(tx + 17.0, ty + 3.0, 1.0, 1.0, "#ffffff")
				gfx.rect(tx + 18.0, ty + 2.0, 1.0, 1.0, "#ffffff")
		gfx.draw_text("TU ES UN ROBOT ?", x + 5.0, y + 57.0, "#5a6478")
		gfx.rect(x + 84.0, y + 54.0, 40.0, 10.0, "#2f6fea")
		gfx.mid("VALIDER", x + 104.0, y + 57.0, "#ffffff")
	else:
		gfx.rect(x, y, 128.0, 66.0, "#ffffff")
		gfx.rect(x + 1.0, y + 1.0, 126.0, 10.0, "#d6dcf0")
		gfx.draw_text("ANNONCE", x + 4.0, y + 4.0, "#5f6da0")
		gfx.rect(x + 1.0, y + 11.0, 126.0, 54.0, "#eef2ff")
		gfx.img("gemini", x + 6.0, y + 20.0, 24.0)
		gfx.mid(str(a[0]), x + 80.0, y + 20.0, "#1d2a6b")
		gfx.mid(str(a[1]), x + 80.0, y + 32.0, "#d4287a")
		gfx.rect(x + 62.0, y + 48.0, 62.0, 12.0, "#1d2a6b")
		gfx.mid("PASSER DANS %d" % maxi(1, ceili(left_t)), x + 93.0, y + 52.0, "#ffffff")

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var left_t: float = float(fight.active_cheats.get("gemini", fight.active))
	for w in ads:
		if float(w["t"]) <= 0.0:
			_draw_popup(renderer.gfx, renderer.canvas, w, left_t, now)
	renderer.canvas.global_alpha = 1.0
