class_name LegacyDoubaoCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:602-613 (doubao / SWIPE).

# By level: how far the ball is swiped, how often, and the time that is always left after it.
const SWIPE: Array[float] = [40.0, 56.0, 78.0, 78.0, 96.0]
const EVERY: Array[float] = [1.5, 1.25, 1.0, 0.8, 0.55]
const LEFT: Array[float] = [0.6, 0.5, 0.46, 0.44, 0.42] # Intentional (owner): never less than 0.42 s
const MAX_SWIPES: Array[int] = [1, 2, 2, 3, 3] # owner, 2026-12-27: 1..2 early, 3 max

var swipe_t: float = 0.0
var swipe_d: int = 1
var swipe_slide: float = 0.0
var swipe_last: int = 1
var forced_dir: int = 0
var swipes_done: int = 0

func id() -> String:
	return "doubao"

func _pick_dir(fight: OverdriveFight) -> int:
	if forced_dir != 0:
		return 1 if forced_dir > 0 else -1
	return 1 if fight.rng.next_int(2) != 0 else -1

func start(fight: OverdriveFight) -> void:
	swipe_t = 0.7
	swipe_d = _pick_dir(fight)
	swipe_slide = 0.0
	swipe_last = swipe_d
	swipes_done = 0

func stop(_fight: OverdriveFight) -> void:
	swipe_slide = 0.0

func outplayed(_fight: OverdriveFight) -> bool:
	return true

func clear(_fight: OverdriveFight) -> void:
	swipe_t = 0.0
	swipe_slide = 0.0

func step(fight: OverdriveFight, dt: float) -> void:
	swipe_slide -= dt
	swipe_t -= dt
	if swipe_t > 0.0:
		return
	var lv: int = fight.level()
	var delta_y: float = float(swipe_d) * SWIPE[lv]
	var hit: bool = false
	for b in fight.balls:
		if fight.coming(b) and b.x < 350.0 and fight.ball_left(b) > LEFT[lv]:
			var y: float = b.y + delta_y
			if y > 242.0:
				y -= 192.0
			if y < 50.0:
				y += 192.0
			let_go(b)
			b.y = y
			b.trail.clear()
			b.clear_miss()
			hit = true
			fight.emit_bang(b.x, b.y, "#36e2c0", 1)
	if hit:
		fight.emit_sfx("whoosh")
		swipe_slide = 0.22
		swipe_last = swipe_d
		swipes_done += 1
		fight.emit_word("SWIPE", "#36e2c0", 3.0, 90.0)
		if swipes_done >= MAX_SWIPES[lv] and fight.active_cheats.has("doubao"):
			fight.active_cheats["doubao"] = minf(float(fight.active_cheats["doubao"]), 0.25)
	swipe_t = EVERY[lv]
	swipe_d = _pick_dir(fight)

func draw(_fight: OverdriveFight, renderer: PongArenaRenderer, _now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if swipe_slide > 0.0:
		gfx.light(func() -> void:
			for i in range(40):
				g.global_alpha = swipe_slide * 1.4
				var sx: float = float((i * 61) % int(ArcadeGfx.W))
				var sy: float = 46.0 + fposmod(float(i * 47) + float(swipe_last) * (0.22 - swipe_slide) * 700.0, 176.0)
				gfx.rect(sx, sy, 2.0, 24.0, "#36e2c0" if i % 2 != 0 else "#a86bff")
		)
	g.global_alpha = 1.0
	if swipe_t < 0.4 and swipe_t > 0.0:
		for x in [70.0, 200.0, 330.0]:
			for k in range(3):
				var y: float = 146.0 + float(swipe_d) * (float(k * 11 - 11) + (0.4 - swipe_t) * 40.0)
				g.global_alpha = 0.35 + float(k) * 0.2
				for q in range(9):
					var dy: float = float(swipe_d) * float(q) * 0.7
					gfx.rect(x - 9.0 + float(q), y + dy, 2.0, 3.0, "#ffffff")
					gfx.rect(x + 8.0 - float(q), y + dy, 2.0, 3.0, "#ffffff")
	g.global_alpha = 1.0
