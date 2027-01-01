class_name LegacyMistralCheat
extends BossCheat

# Two different tricks, never together (owner, 2026-12-26), and both must hurt:
# - chat: ONE cat on the field, he hunts a ball and throws it back (port of modeles.js:128-156).
# - passe: two cats for one shot. Mistral shoots, a cat jumps out, catches and passes to another one who jumps out and shoots. Then no cat is left.
# Intentional (owner): once a cat is done with the ball he leaves by himself, by the nearest side, without delay. He does not care, he is a cat.
const RUN: Array[float] = [220.0, 270.0, 310.0, 350.0, 390.0]
const KEEP: Array[float] = [0.85, 0.55, 0.4, 0.3, 0.22] # seconds he keeps the ball
const LITTER: Array[int] = [1, 1, 2, 2, 2] # hunters in one trick, one after the other (owner, 2026-12-27: 1..2 max)
const THROW: Array[float] = [340.0, 440.0, 480.0, 520.0, 560.0]
const FEINT: Array[float] = [0.0, 0.2, 0.45, 0.7, 0.9]
# Intentional (owner): the way of the ball is shown at the very beginning only, to understand. After that the player reads the throw.
const SHOWN: int = 0
const TIME: float = 0.44 # seconds left to the player, at least
# The pass, by level: where the two cats jump out, how long each step lasts, and the time left to the player after the shot.
const GRAB_X: Array[float] = [300.0, 305.0, 310.0, 316.0, 320.0]
const SHOOT_X: Array[float] = [210.0, 226.0, 246.0, 268.0, 288.0]
const HOLD: Array[float] = [0.5, 0.36, 0.26, 0.18, 0.12]
const AIR: Array[float] = [0.42, 0.34, 0.28, 0.23, 0.19]
const DIRECT: Array[float] = [0.45, 0.28, 0.18, 0.12, 0.08]
const LEFT: Array[float] = [0.72, 0.58, 0.5, 0.45, 0.42]
const WAITS: float = 0.3 # Intentional (owner): 3 times out of 10 the second cat waits one second before he shoots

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

var cats: Array[Dictionary] = [] # the hunter
var duo: Dictionary = {} # the shot being passed
var gone: Array[Dictionary] = [] # the cats who walk out
var next_in: float = 0.0
var to_come: int = 0

func id() -> String:
	return "mistral"

func attacks() -> Array[String]:
	return ["chat", "passe"]

func hack() -> Array:
	return ["+ CHAT_1.PASSE(CHAT_2)", "+ CHAT_2.TIRE()"] if attack == "passe" else []

func start(fight: OverdriveFight) -> void:
	if not duo.is_empty(): # still at it
		return
	choose(fight)
	cats.clear()
	if attack == "passe":
		return
	to_come = LITTER[fight.level()] - 1
	next_in = 0.0
	cats.append(_pop(fight, 262.0, 146.0))
	for b in fight.balls:
		b.meta.erase("ms_cat")
		b.meta.erase("ms_caught")
		b.meta.erase("ms_hx")
		b.meta.erase("ms_hy")

func stop(fight: OverdriveFight) -> void:
	if not duo.is_empty(): # the shot goes to its end, see always()
		return
	for b in fight.balls:
		if b.meta.has("ms_cat"):
			var v: float = clampf(maxf(fight.pace(), absf(b.vx)), 200.0, 420.0)
			b.vx = -v
			b.meta.erase("ms_cat")
			b.meta.erase("ms_hx")
			b.meta.erase("ms_hy")

func clear(fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	turn = 0
	cats.clear()
	duo.clear()
	gone.clear()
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

# Where a ball will be, with the walls.
static func _fold(y: float) -> float:
	var wave: float = fposmod(y - 50.0, 384.0)
	return 50.0 + minf(wave, 384.0 - wave)

func _pop(fight: OverdriveFight, x: float, y: float) -> Dictionary:
	fight.emit_bang(x, y, "#ff8205", 2)
	return {"x": x, "y": y, "ko": 0.0, "paw": 0.0, "run": false, "left": true, "t": 0.0}

func _leave(_fight: OverdriveFight) -> void:
	for key in ["one", "two"]:
		if duo.has(key) and not duo[key].has("out"):
			_walk_out(duo[key])
	duo.clear()

func _walk_out(c: Dictionary) -> void:
	c["ko"] = 0.0
	c["still"] = 0.22 # the glasses fall on his nose, and he goes
	c["out"] = 0.0
	c["way"] = -1.0 if float(c["y"]) < 146.0 else 1.0
	gone.append(c)

# One shot of Mistral: caught, passed, shot. It goes on even if the trick has just ended.
func _relay(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	var b: PongBall = duo["ball"]
	var held: bool = str(duo["at"]) != "fly"
	if not fight.balls.has(b) or b.vx > 0.0 or (held and not b.meta.has("ms_cat")): # gone, or another trick took it
		_leave(fight)
		return
	hold_open(fight)
	var one: Dictionary = duo["one"]
	if not held:
		if b.x > float(one["x"]) + 4.0:
			one["y"] = _fold(b.y + b.vy * (b.x - float(one["x"])) / maxf(1.0, absf(b.vx)))
			return
		let_go(b)
		b.meta["ms_cat"] = {"c": one}
		duo["at"] = "one"
		duo["t"] = HOLD[lv]
		fight.emit_sfx("power")
	duo["t"] = float(duo["t"]) - dt
	var t: float = float(duo["t"])
	match str(duo["at"]):
		"one":
			b.x = float(one["x"]) - 15.0
			b.y = float(one["y"]) + 3.0
			if t <= 0.0: # the other one jumps out on the other half, so the ball changes side
				var y: float = (176.0 if float(one["y"]) < 146.0 else 66.0) + fight.rng.next() * 50.0
				duo["two"] = _pop(fight, SHOOT_X[lv], y)
				b.meta["ms_cat"] = {"c": duo["two"]}
				one["paw"] = 0.3
				_walk_out(one) # his job is done
				duo["from"] = Vector2(b.x, b.y)
				duo["at"] = "air"
				duo["t"] = AIR[lv]
				fight.emit_sfx("whoosh")
				fight.emit_word("PASSE !", "#ffd400", 3.0, 90.0)
		"air":
			var two: Dictionary = duo["two"]
			var k: float = clampf(1.0 - t / AIR[lv], 0.0, 1.0)
			var at: Vector2 = (duo["from"] as Vector2).lerp(Vector2(float(two["x"]) - 15.0, float(two["y"]) + 3.0), k)
			b.x = at.x
			b.y = clampf(at.y - sin(k * PI) * 16.0, 50.0, 242.0)
			if t <= 0.0:
				var waits: bool = fight.rng.next() < WAITS
				duo["at"] = "two"
				duo["t"] = 1.0 if waits else DIRECT[lv]
				duo["feint"] = waits and fight.rng.next() < FEINT[lv]
				fight.emit_sfx("power")
		"two":
			var two: Dictionary = duo["two"]
			b.x = float(two["x"]) - 15.0
			b.y = float(two["y"]) + 3.0
			if bool(duo["feint"]) and t < 0.5: # the paw goes for nothing
				duo["feint"] = false
				two["paw"] = 0.25
				fight.emit_sfx("whoosh")
			if t <= 0.0:
				shoot(fight, b, b.x, b.y, (b.x - 24.0) / LEFT[lv], aim(fight, 40.0, 60.0, 105.0, 150.0))
				b.fire = 0 # not a smash: a goal costs one PV
				two["paw"] = 0.3
				fight.shake = 0.35
				fight.emit_sfx("smash")
				fight.emit_word("MIAOU !", "#ff8205", 4.0, 90.0)
				fight.emit_bang(b.x, b.y, "#ff8205", 3)
				_leave(fight)
				if fight.active_cheats.has(id()):
					fight.active_cheats[id()] = minf(float(fight.active_cheats[id()]), 0.05)
				return
	b.trail.clear()
	b.fire = 0
	b.clear_miss()

func always(fight: OverdriveFight, dt: float) -> void:
	for i in range(gone.size() - 1, -1, -1):
		var c: Dictionary = gone[i]
		c["t"] = float(c["t"]) + dt
		c["paw"] = float(c["paw"]) - dt
		c["still"] = float(c["still"]) - dt
		c["out"] = float(c["out"]) + dt
		if float(c["still"]) <= 0.0:
			c["y"] = float(c["y"]) + float(c["way"]) * 170.0 * dt
		if absf(float(c["y"]) - 146.0) > 116.0:
			gone.remove_at(i)
	for c in cats:
		c["t"] = float(c["t"]) + dt
	if duo.is_empty():
		return
	for key in ["one", "two"]:
		if duo.has(key) and not duo[key].has("out"):
			duo[key]["t"] = float(duo[key]["t"]) + dt
			duo[key]["paw"] = float(duo[key]["paw"]) - dt
	_relay(fight, dt)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	if attack == "passe":
		var shot: PongBall = follow(fight)
		if shot != null and turn == 1 and duo.is_empty() and shot.x > GRAB_X[lv] + 20.0: # one pass per activation (owner, 2026-12-27)
			var x: float = GRAB_X[lv]
			duo = {"ball": shot, "at": "fly", "t": 0.0, "feint": false,
				"one": _pop(fight, x, _fold(shot.y + shot.vy * (shot.x - x) / maxf(1.0, absf(shot.vx))))}
		return
	if cats.is_empty():
		if to_come <= 0:
			fight.active_cheats[id()] = minf(float(fight.active_cheats.get(id(), 0.0)), 0.05) # nobody left: the trick is over
			return
		next_in -= dt
		if next_in > 0.0 or not gone.is_empty(): # Intentional (owner): never two cats on the field
			return
		to_come -= 1
		cats.append(_pop(fight, 236.0 + fight.rng.next() * 50.0, 90.0 + fight.rng.next() * 110.0))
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
			if not fight.coming(b) or b.x <= cx - 6.0 or bool(b.meta.get("ms_caught", false)):
				dx += 1000.0 # with several balls, the one he has to catch comes first
			if dx < best_dx:
				best_dx = dx
				best_b = b
		if best_b == null:
			continue
		var b: PongBall = best_b
		var hunt: bool = fight.coming(b) and not bool(b.meta.get("ms_caught", false)) and b.x > cx - 6.0
		var y_tgt: float = b.y + b.vy * (b.x - cx) / maxf(1.0, absf(b.vx)) if hunt else b.y
		var wave: float = fposmod(y_tgt - 50.0, 384.0)
		y_tgt = 50.0 + minf(wave, 384.0 - wave)
		var cy: float = float(c["y"])
		# Intentional (owner): the cat never misses a ball. He runs as fast as he must.
		var v: float = maxf(RUN[lv], absf(y_tgt - cy) * absf(b.vx) / maxf(6.0, b.x - cx - 14.0)) if hunt else 90.0
		cy = clampf(cy + clampf(y_tgt - cy, -v * dt, v * dt), 60.0, 232.0)
		c["y"] = cy
		c["run"] = absf(y_tgt - cy) > 2.0
		c["left"] = b.x < cx
		var smashed: bool = b.vx > 0.0 and b.fire != 0 and absf(b.x - cx) < 12.0 and absf(b.y - cy) < 18.0 and not b.meta.has("ms_tried")
		if smashed:
			b.meta["ms_tried"] = true # one smash, one chance
		if smashed and smash_wins(fight):
			c["ko"] = 3.0
			fight.emit_bang(cx, cy, "#ffd400", 3)
			fight.emit_sfx("crush")
			fight.emit_word("CHAT VIRE !", ArcadeGfx.P["ok"], 4.0, 90.0)
			fight.feat("m-mistral")
		elif hunt and b.x - cx < 10.0 and absf(b.y - cy) < 20.0:
			let_go(b)
			b.meta["ms_caught"] = true
			b.meta["ms_cat"] = {
				"c": c,
				"t": KEEP[lv],
				"y": aim(fight, 40.0, 60.0, 95.0, 140.0),
				"feint": fight.rng.next() < FEINT[lv],
			}
			c["left"] = true
			fight.emit_sfx("power")
			fight.emit_word("ATTRAPE !", "#ffaf00", 3.0, 90.0)
			fight.emit_bang(cx, cy, "#ff8205", 2)

	for b in fight.balls:
		if not fight.coming(b):
			b.meta["ms_caught"] = false
		else:
			b.meta.erase("ms_tried")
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
		hold_open(fight) # he throws before he leaves
		var ht: float = float(h["t"]) - dt
		h["t"] = ht
		if ht > 0.0:
			if bool(h["feint"]) and ht < 0.2: # the paw goes for nothing
				h["feint"] = false
				h["y"] = clampf(292.0 - float(h["y"]), 58.0, 234.0)
				b.meta["ms_hx"] = hx - 16.0
				c["paw"] = 0.25
				fight.emit_sfx("whoosh")
			continue
		if lv > SHOWN: # nobody waits where the ball will go
			h["y"] = aim(fight, 40.0, 60.0, 95.0, 140.0)
		var v: float = minf(clampf(maxf(maxf(fight.pace(), absf(b.vx)), THROW[lv] * 0.8), 200.0, THROW[lv]), (b.x - 24.0) / TIME)
		b.vx = -v
		b.vy = (float(h["y"]) - b.y) / maxf(0.05, (b.x - 24.0) / v)
		b.meta.erase("ms_cat")
		b.meta.erase("ms_hx")
		b.meta.erase("ms_hy")
		c["paw"] = 0.35
		fight.emit_sfx("smash")
		fight.emit_word("MIAOU !", "#ff8205", 4.0, 90.0)
		fight.emit_bang(b.x, b.y, "#ff8205", 2)
		cats.erase(c)
		_walk_out(c)
		next_in = 0.35

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if attack == "passe":
		renderer.tell("C'EST LE 2E CHAT QUI TIRE", "#ffaf00")
		return
	renderer.tell("UN SMASH VIRE LE CHAT... RAREMENT", "#ffaf00")
	for b in fight.balls:
		var h_var: Variant = b.meta.get("ms_cat", null)
		if not (h_var is Dictionary) or fight.level() > SHOWN:
			continue
		var h: Dictionary = h_var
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
		_draw_cat(renderer, c, _has_ball(fight, c), 1.0, now)
	g.global_alpha = 1.0

func draw_always(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	for key in ["one", "two"]:
		if duo.has(key) and not duo[key].has("out"):
			var c: Dictionary = duo[key]
			var up: float = clampf(float(c["t"]) / 0.12, 0.0, 1.0)
			_draw_cat(renderer, c, str(duo["at"]) == key, up * (1.0 + 0.35 * sin(up * PI)), now)
	if gone.is_empty():
		return
	var g: Canvas2D = renderer.canvas
	g.save() # they go under the edge of the field
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	for c in gone:
		_draw_cat(renderer, c, false, 1.0, now)
		_draw_glasses(renderer, c)
	g.restore()
	renderer.canvas.global_alpha = 1.0

func _draw_cat(renderer: PongArenaRenderer, c: Dictionary, has_b: bool, grow: float, now: float) -> void:
	if grow <= 0.05:
		return
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var out: bool = float(c["ko"]) > 0.0
	var z: float = 3.0 * grow
	var cx: float = float(c["x"])
	var cy: float = float(c["y"])
	var bx: float = cx - 16.0 * grow + (sin(now * 38.0) * 1.5 if has_b else 0.0)
	var by: float = cy - 11.0 * grow
	gfx.light(func() -> void:
		g.global_alpha = 0.05 if has_b else 0.025
		for ring in range(6):
			gfx.stamp(cx, cy, (12.0 + float(ring) * 4.0) * grow, "#ff8205")
	)
	g.global_alpha = 0.6 if out else 1.0
	var face_left: bool = bool(c.get("left", true))
	var is_run: bool = bool(c.get("run", false)) or (c.has("out") and float(c["still"]) <= 0.0)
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
				var leg_off: float = roundf(sin(now * (11.0 if c.has("out") else 22.0) + float(i)) * 1.5) if (j > 5 and is_run and not out) else 0.0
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

# They fall on his nose, then he turns round and walks away.
func _draw_glasses(renderer: PongArenaRenderer, c: Dictionary) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var down: float = clampf(float(c["out"]) / 0.16, 0.0, 1.0)
	var left: bool = bool(c["left"])
	var x: float = float(c["x"]) - 16.0 + (0.0 if left else 18.0)
	var y: float = float(c["y"]) - 5.0 - (1.0 - down) * (1.0 - down) * 26.0
	renderer.canvas.global_alpha = down
	gfx.rect(x - 1.0, y - 1.0, 17.0, 2.0, "#0a0a12")
	for lens in [0.0, 8.0]:
		gfx.rect(x + lens, y, 6.0, 4.0, "#0a0a12")
		gfx.rect(x + lens + 1.0, y + 1.0, 2.0, 1.0, "#ffffff")
	renderer.canvas.global_alpha = 1.0
