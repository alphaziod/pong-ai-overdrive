class_name MistralCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:128-156 (mistral / LE CHAT).

# By level: cats, their speed, how long they keep the ball, how far from the player they throw, how fast, and how often they feint.
const CATS: Array[int] = [1, 1, 1, 2, 2]
const RUN: Array[float] = [220.0, 270.0, 310.0, 350.0, 390.0]
const KEEP: Array[float] = [0.85, 0.65, 0.55, 0.5, 0.42]
const AWAY: Array[float] = [48.0, 74.0, 90.0, 105.0, 114.0]
const THROW: Array[float] = [340.0, 420.0, 420.0, 450.0, 480.0]
const FEINT: Array[float] = [0.0, 0.0, 0.0, 0.5, 0.8]

const CAT_SPRITE: Array[String] = [
	"#...#......",
	"#####.....#",
	"#o#o#....#.",
	"#####....#.",
	".########..",
	".########..",
	".#.#..#.#..",
]
const CAT_BANDS: Array[String] = ["#ffd400", "#ffaf00", "#ff8205", "#fa500f"]

var cats: Array[Dictionary] = []

func id() -> String:
	return "mistral"

func start(fight: OverdriveFight) -> void:
	cats.clear()
	var xs: Array = [262.0, 206.0] if CATS[fight.level()] > 1 else [236.0]
	for i in range(xs.size()):
		cats.append({
			"x": float(xs[i]),
			"y": 100.0 + float(i * 80),
			"ko": 0.0,
			"paw": 0.0,
			"run": false,
			"left": true,
		})
	for b in fight.balls:
		b.meta.erase("ms_cat")
		b.meta.erase("ms_caught")
		b.meta.erase("ms_hx")
		b.meta.erase("ms_hy")

func stop(fight: OverdriveFight) -> void:
	for b in fight.balls:
		if b.meta.has("ms_cat"):
			var v: float = clampf(maxf(fight.pace(), absf(b.vx)), 200.0, 420.0)
			b.vx = -v
			b.meta.erase("ms_cat")
			b.meta.erase("ms_hx")
			b.meta.erase("ms_hy")

func clear(fight: OverdriveFight) -> void:
	cats.clear()
	for b in fight.balls:
		b.meta.erase("ms_cat")
		b.meta.erase("ms_caught")
		b.meta.erase("ms_hx")
		b.meta.erase("ms_hy")

func _has_ball(fight: OverdriveFight, c: Dictionary) -> bool:
	for b in fight.balls:
		var h: Variant = b.meta.get("ms_cat", null)
		if h is Dictionary and h["c"] == c:
			return true
	return false

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	for c in cats:
		c["ko"] = float(c["ko"]) - dt
		c["paw"] = float(c["paw"]) - dt
		if float(c["ko"]) > 0.0:
			c["y"] = minf(234.0, float(c["y"]) + 160.0 * dt)
			continue
		if _has_ball(fight, c):
			continue
		var best_b: PongBall = null
		var best_dx: float = 1e9
		var cx: float = float(c["x"])
		for b in fight.balls:
			if b.meta.has("ms_cat"):
				continue
			var dx: float = absf(b.x - cx)
			if dx < best_dx:
				best_dx = dx
				best_b = b
		if best_b == null:
			continue
		var b: PongBall = best_b
		var hunt: bool = fight.coming(b) and not bool(b.meta.get("ms_caught", false)) and b.x > cx
		var y_tgt: float = b.y + b.vy * (b.x - cx) / maxf(1.0, absf(b.vx)) if hunt else b.y
		if y_tgt < 50.0:
			y_tgt = 100.0 - y_tgt
		if y_tgt > 242.0:
			y_tgt = 484.0 - y_tgt
		var v: float = RUN[lv] if hunt else 90.0
		var cy: float = float(c["y"])
		cy = clampf(cy + clampf(y_tgt - cy, -v * dt, v * dt), 60.0, 232.0)
		c["y"] = cy
		c["run"] = absf(y_tgt - cy) > 2.0
		c["left"] = b.x < cx
		if hunt and b.x - cx < 10.0 and absf(b.y - cy) < 20.0:
			var side_dir: float = -1.0 if fight.me > 146.0 else 1.0
			b.meta["ms_caught"] = true
			var pass_cat: Variant = cats[1] if (cats.size() > 1 and c == cats[0]) else null
			b.meta["ms_cat"] = {
				"c": c,
				"t": KEEP[lv],
				"y": clampf(fight.me + side_dir * AWAY[lv], 58.0, 234.0),
				"feint": fight.rng.next() < FEINT[lv],
				"pass": pass_cat,
			}
			c["left"] = true
			fight.emit_sfx("power")
			fight.emit_word("ATTRAPE !", "#ffaf00", 3.0, 90.0)
			fight.emit_bang(cx, cy, "#ff8205", 2)
		elif b.vx > 0.0 and b.fire != 0 and absf(b.x - cx) < 12.0 and absf(b.y - cy) < 18.0:
			c["ko"] = 3.0
			fight.emit_bang(cx, cy, "#ffd400", 3)
			fight.emit_sfx("crush")
			fight.emit_word("CHAT VIRE !", ArcadeGfx.P["ok"], 4.0, 90.0)

	for b in fight.balls:
		if not fight.coming(b):
			b.meta["ms_caught"] = false
		var h_var: Variant = b.meta.get("ms_cat", null)
		if not (h_var is Dictionary):
			continue
		var h: Dictionary = h_var
		var c: Dictionary = h["c"]
		var k: float = minf(1.0, dt * 16.0)
		var hx: float = float(b.meta.get("ms_hx", b.x))
		var hy: float = float(b.meta.get("ms_hy", b.y))
		hx += (float(c["x"]) - 15.0 - hx) * k
		hy += (float(c["y"]) + 3.0 - hy) * k
		b.meta["ms_hx"] = hx
		b.meta["ms_hy"] = hy
		b.x = hx
		b.y = hy
		b.trail.clear()
		b.fire = 0
		b.clear_miss()
		var ht: float = float(h["t"]) - dt
		h["t"] = ht
		if ht > 0.0:
			if bool(h["feint"]) and ht < 0.3:
				h["feint"] = false
				h["y"] = clampf(292.0 - float(h["y"]), 58.0, 234.0)
				fight.emit_sfx("whoosh")
			continue
		var pass_c: Variant = h.get("pass", null)
		if pass_c is Dictionary and not (float(pass_c["ko"]) > 0.0):
			b.meta["ms_cat"] = {
				"c": pass_c,
				"t": 0.5,
				"y": float(h["y"]),
				"feint": bool(h["feint"]),
				"pass": null,
			}
			c["paw"] = 0.3
			fight.emit_sfx("whoosh")
			fight.emit_word("PASSE !", "#ffd400", 3.0, 90.0)
			continue
		var v: float = clampf(maxf(fight.pace(), absf(b.vx)), 200.0, THROW[lv])
		b.vx = -v
		b.vy = (float(h["y"]) - b.y) / maxf(0.05, (b.x - 24.0) / v)
		b.meta.erase("ms_cat")
		b.meta.erase("ms_hx")
		b.meta.erase("ms_hy")
		c["paw"] = 0.35
		fight.emit_sfx("smash")
		fight.emit_word("MIAOU !", "#ff8205", 4.0, 90.0)
		fight.emit_bang(b.x, b.y, "#ff8205", 2)

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	renderer.tell("SMASH DANS LE CHAT POUR LE VIRER", "#ffaf00")
	for b in fight.balls:
		var h_var: Variant = b.meta.get("ms_cat", null)
		if not (h_var is Dictionary):
			continue
		var h: Dictionary = h_var
		var pass_c: Variant = h.get("pass", null)
		if pass_c is Dictionary and not (float(pass_c["ko"]) > 0.0):
			continue
		var ty: float = float(h["y"])
		var k: float = fposmod(now * 6.0, 1.0)
		for i in range(16):
			var u: float = (float(i) + k) / 16.0
			g.global_alpha = 0.85 - u * 0.35
			gfx.rect(b.x + (28.0 - b.x) * u, b.y + (ty - b.y) * u, 5.0, 1.6, "#ffd400")
		g.global_alpha = 1.0
		for d in [-1.0, 1.0]:
			gfx.rect(26.0, ty + d * 15.0, 9.0, 1.6, "#ff4152")
			gfx.rect(26.0, ty + d * 15.0 - (6.0 if d > 0.0 else 0.0), 1.6, 7.0, "#ff4152")
	for c in cats:
		var has_b: bool = _has_ball(fight, c)
		var out: bool = float(c["ko"]) > 0.0
		var z: float = 3.0
		var cx: float = float(c["x"])
		var cy: float = float(c["y"])
		var bx: float = cx - 16.0 + (sin(now * 38.0) * 1.5 if has_b else 0.0)
		var by: float = cy - 11.0
		gfx.light(func() -> void:
			g.global_alpha = 0.25 if has_b else 0.12
			gfx.stamp(cx, cy, 24.0 if has_b else 19.0, "#ff8205")
		)
		g.global_alpha = 0.6 if out else 1.0
		var face_left: bool = bool(c.get("left", true))
		var is_run: bool = bool(c.get("run", false))
		for pass_spec in [[1.2, "#12060a"], [0.0, ""]]:
			var d: float = pass_spec[0]
			var flat_col: String = pass_spec[1]
			for j in range(CAT_SPRITE.size()):
				var row_str: String = CAT_SPRITE[j]
				for i in range(row_str.length()):
					var ch: String = row_str[i]
					if ch == ".":
						continue
					var ci: int = i if face_left else 10 - i
					var cj: int = 6 - j if out else j
					var leg_off: float = roundf(sin(now * 22.0 + float(i)) * 1.5) if (j > 5 and is_run and not out) else 0.0
					var col: String = flat_col if not flat_col.is_empty() else (("#12060a" if out else ("#ff2f4f" if has_b else "#3dffb0")) if ch == "o" else CAT_BANDS[j >> 1])
					gfx.rect(bx + float(ci) * z + d, by + float(cj) * z + d + leg_off, z, z, col)
		if has_b:
			gfx.rect(bx - 8.0, cy - 3.0, 9.0, 4.0, "#ffd400")
			gfx.rect(bx - 8.0, cy + 7.0, 9.0, 4.0, "#ffaf00")
		elif float(c["paw"]) > 0.0:
			gfx.rect(bx - 12.0, cy, 13.0, 4.0, "#ffd400")
		if out:
			for i in range(3):
				var a: float = now * 5.0 + float(i) * 2.1
				gfx.rect(cx + cos(a) * 15.0, cy - 15.0 + sin(a) * 4.0, 3.0, 3.0, "#ffe45c")
	g.global_alpha = 1.0
