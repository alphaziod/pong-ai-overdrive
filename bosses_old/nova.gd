class_name LegacyNovaCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:624-639 (nova / BONNETEAU).

# By level: how many swaps, how long one takes, and how fast the parcel is delivered.
const SWAPS: Array[int] = [2, 2, 3, 4, 6]
const SPAN: Array[float] = [0.42, 0.36, 0.27, 0.22, 0.18]
const FAST: Array[float] = [320.0, 390.0, 390.0, 420.0, 440.0]

# Intentional (owner, 2026-12-27): 3 vertical conveyor belts (left UP, middle DOWN, right UP) that deflect every ball crossing them.
const BELTS: Array = [[78.0, 134.0, -1.0], [172.0, 228.0, 1.0], [266.0, 322.0, -1.0]]
const BELT_PUSH: Array[float] = [260.0, 340.0, 420.0, 500.0, 580.0]

const ROWS: Array[float] = [84.0, 146.0, 208.0]

var crate: Dictionary = {}
var done: bool = false

func id() -> String:
	return "nova"

func attacks() -> Array[String]:
	return ["bonneteau", "tapis"]

func hack() -> Array:
	return ["+ TAPIS_ROULANTS(3)"] if attack == "tapis" else ["+ COLIS.MELANGE()"]

func holds_ball() -> bool:
	return not crate.is_empty()

func start(fight: OverdriveFight) -> void:
	free_crate(fight)
	choose(fight)
	done = false

func stop(fight: OverdriveFight) -> void:
	free_crate(fight)

func clear(fight: OverdriveFight) -> void:
	crate.clear()
	done = false
	attack = ""
	_last_attack = ""
	turn = 0
	for b in fight.balls:
		b.meta.erase("nova_boxed")

func free_crate(fight: OverdriveFight) -> void:
	if crate.is_empty():
		return
	var c: Dictionary = crate
	crate = {}
	var v: float = clampf(fight.pace(), 220.0, FAST[fight.level()])
	var b: PongBall = c["ball"]
	var slot: Array = c["slot"]
	b.x = 196.0
	b.y = ROWS[int(slot[0])]
	b.vx = -v
	b.vy = (1.0 if fight.rng.next_int(2) != 0 else -1.0) * (20.0 + float(fight.rng.next_int(70)))
	b.trail.clear()
	b.meta["nova_boxed"] = true
	b.meta["feat"] = "m-nova"
	b.fire = 0
	b.clear_miss()
	fight.balls.append(b)
	fight.emit_sfx("smash")
	fight.emit_word("LIVRE !", "#ff9a3d", 4.0, 90.0)
	fight.emit_bang(196.0, b.y, "#ff9a3d", 3)

func step(fight: OverdriveFight, dt: float) -> void:
	if attack == "tapis":
		var push: float = BELT_PUSH[fight.level()]
		for b in fight.balls:
			for belt in BELTS:
				if b.x >= float(belt[0]) and b.x <= float(belt[1]):
					b.vy = clampf(b.vy + float(belt[2]) * push * dt, -460.0, 460.0)
					b.clear_miss()
					break
		return
	for b in fight.balls:
		if not fight.coming(b):
			b.meta["nova_boxed"] = false
	if crate.is_empty():
		if done:
			return
		# Intentional (owner): the boxes only take the last ball in play. With FORK(), balls came out of a box while others were flying.
		if fight.balls.size() != 1:
			return
		var found: int = -1
		for i in range(fight.balls.size()):
			var b: PongBall = fight.balls[i]
			if fight.coming(b) and not bool(b.meta.get("nova_boxed", false)) and b.x < 246.0 and b.x > 170.0:
				found = i
				break
		if found < 0:
			return
		var b: PongBall = fight.balls[found]
		fight.balls.remove_at(found)
		let_go(b)
		var best_a: int = 0
		var best_d: float = absf(ROWS[0] - b.y)
		for idx in range(1, 3):
			var d: float = absf(ROWS[idx] - b.y)
			if d < best_d:
				best_d = d
				best_a = idx
		var slot: Array[int] = [best_a]
		for q in range(3):
			if q != best_a:
				slot.append(q)
		crate = {
			"ball": b,
			"slot": slot,
			"t": 0.4,
			"left": SWAPS[fight.level()],
			"swap": [],
			"span": 0.27,
			"x0": b.x,
			"y0": b.y,
		}
		fight.emit_sfx("hit", 1)
		return

	fight.active_cheats["nova"] = maxf(float(fight.active_cheats.get("nova", 0.0)), 0.15)
	fight.active = maxf(fight.active, 0.15)
	crate["t"] = float(crate["t"]) - dt
	if float(crate["t"]) > 0.0:
		return
	var left_swaps: int = int(crate["left"])
	crate["left"] = left_swaps - 1
	if left_swaps > 0:
		var p: int = fight.rng.next_int(3)
		var q: int = (p + 1 + fight.rng.next_int(2)) % 3
		var slot: Array = crate["slot"]
		var tmp: int = int(slot[p])
		slot[p] = int(slot[q])
		slot[q] = tmp
		var span: float = SPAN[fight.level()]
		crate["span"] = span
		crate["t"] = span + 0.05
		crate["swap"] = [p, q]
		fight.emit_sfx("move")
	else:
		done = true
		free_crate(fight)
		if fight.active_cheats.has("nova"):
			fight.active_cheats["nova"] = minf(float(fight.active_cheats["nova"]), 0.05)

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if attack == "tapis":
		var top_y: float = fight.top_y
		var low_y: float = fight.low_y
		var h: float = low_y - top_y
		for belt in BELTS:
			var x0: float = float(belt[0])
			var w: float = float(belt[1]) - x0
			var dir: float = float(belt[2])
			var cx: float = x0 + w * 0.5
			g.global_alpha = 0.22
			gfx.rect(x0, top_y, w, h, "#ff9a3d")
			g.global_alpha = 0.55
			gfx.rect(x0, top_y, 2.0, h, "#ffcf8a")
			gfx.rect(x0 + w - 2.0, top_y, 2.0, h, "#ffcf8a")
			# Animated scrolling chevrons showing belt direction (UP / DOWN / UP)
			var step_y: float = 22.0
			var off: float = fposmod(now * 75.0 * dir, step_y)
			g.set_stroke("#ffcf8a")
			g.line_width = 2.0
			g.global_alpha = 0.65
			var y: float = top_y + off
			while y < low_y - 4.0:
				if y > top_y + 6.0:
					g.begin_path()
					g.move_to(cx - 12.0, y - dir * 5.0)
					g.line_to(cx, y + dir * 4.0)
					g.line_to(cx + 12.0, y - dir * 5.0)
					g.stroke()
				y += step_y
			g.line_width = 1.0
		g.global_alpha = 1.0
		renderer.tell("TAPIS ROULANTS : HAUT / BAS / HAUT", "#ff9a3d")
		return
	if crate.is_empty():
		return
	var swap: Array = crate["swap"]
	var t_rem: float = float(crate["t"])
	var span: float = float(crate["span"])
	var slot: Array = crate["slot"]
	var u: float = clampf((t_rem - 0.05) / maxf(0.01, span), 0.0, 1.0) if not swap.is_empty() else 0.0
	var is_open: bool = swap.is_empty()
	if is_open:
		var k: float = clampf(1.0 - t_rem / 0.25, 0.0, 1.0)
		var mix_k: float = minf(1.0, k * 2.0 + 0.3)
		var sx: float = float(crate["x0"]) + (200.0 - float(crate["x0"])) * mix_k
		var sy: float = float(crate["y0"]) + (ROWS[int(slot[0])] - float(crate["y0"])) * mix_k
		gfx.stamp(sx, sy, 4.0, "#ffffff")
	for i in range(3):
		var x: float = 200.0
		var y: float = ROWS[int(slot[i])]
		var m: int = swap.find(i)
		if m >= 0:
			var from_y: float = ROWS[int(slot[int(swap[1 - m])])]
			y += (from_y - y) * u * u * (3.0 - 2.0 * u)
			x += sin(u * 3.1416) * (22.0 if m != 0 else -22.0)
		if is_open and i == 0:
			y += sin(now * 40.0)
		gfx.rect(x - 15.0, y - 14.0, 30.0, 28.0, "#4a2c12")
		gfx.rect(x - 14.0, y - 13.0, 28.0, 26.0, "#c08a4e")
		gfx.rect(x - 14.0, y - 13.0, 28.0, 5.0, "#dcae74")
		gfx.rect(x - 3.0, y - 13.0, 6.0, 26.0, "#ffcf8a")
		gfx.rect(x + 5.0, y + 5.0, 7.0, 3.0, "#5a3718")
		gfx.mid("?", x - 8.0, y - 3.0, "#5a3718", 1.4)
		if is_open and i == 0 and t_rem > 0.16:
			gfx.rect(x - 14.0, y - 13.0, 28.0, 9.0, "#1a0d06")
			gfx.rect(x - 19.0, y - 17.0, 10.0, 4.0, "#dcae74")
			gfx.rect(x + 9.0, y - 17.0, 10.0, 4.0, "#dcae74")
