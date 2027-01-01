class_name LegacyInternLMCheat
extends BossCheat
# InternLM, the intern. Two tricks, never at the same time (owner, 2026-12-26):
# - pixels: broken resolution. - portails: 3 exchanges through portals, on a clean picture.
# The arena is cut in 3 bands. The ball goes as fast as it can and jumps from band to band, at random.
# Being in the right band is enough to return it: the last band lights up before the ball gets there.
# Field pixelation runs in EclatPipeline via internlm_pixel.gdshader; what must stay readable is drawn after it.

const BAND: float = 200.0 / 3.0
const FAST: float = 780.0
# By level: size of the pixels, jumps, wait in the last portal, then flight to the player (0.42 s in all, at the least).
const BLOCK: Array[float] = [7.0, 9.0, 11.0, 14.0, 17.0]
const HOPS: Array[int] = [2, 2, 3, 4, 5]
const LAST_WAIT: Array[float] = [0.4, 0.28, 0.15, 0.08, 0.08]
const LAST_FLIGHT: Array[float] = [0.4, 0.4, 0.4, 0.38, 0.34]

var hops: int = 0 # portals left on this way
var gate: float = 0.0 # where the ball goes in
var waiting: Dictionary = {} # the ball is between two portals
var lit: int = -1 # the band where it will arrive
var exit_x: float = 0.0
var exit_age: float = 9.0
var exit_band: int = 1
var sure: PongBall = null # nothing moves the last ball out of the band that is lit

func id() -> String:
	return "internlm"

func holds_ball() -> bool:
	return not waiting.is_empty()

func attacks() -> Array[String]:
	return ["pixels", "portails"]

func hack() -> Array:
	return ["+ PORTAILS = HASARD()"] if attack == "portails" else ["- RESOLUTION"]

static func block_size(fight: OverdriveFight) -> float:
	return BLOCK[fight.level()]

static func middle(band: int) -> float:
	return 46.0 + BAND * (float(band) + 0.5)

static func band_of(y: float) -> int:
	return clampi(int((y - 46.0) / BAND), 0, 2)

static func _quant(v: float, origin: float, k: float) -> float:
	return floor((v - origin) / k) * k + origin

func start(fight: OverdriveFight) -> void:
	choose(fight)
	lit = -1
	hops = 0

func clear(_fight: OverdriveFight) -> void:
	attack = ""
	_last_attack = ""
	turn = 0
	hops = 0
	waiting.clear()
	sure = null
	lit = -1

func wired() -> bool:
	return attack == "portails" and turn > 0 and turn < 4

func paddle_half_override(_fight: OverdriveFight, side: int) -> float:
	return BAND * 0.5 if side == 0 and wired() else -1.0

# The ball between two portals comes back even if the trick has just ended.
func always(fight: OverdriveFight, dt: float) -> void:
	exit_age += dt
	if not waiting.is_empty():
		hold_open(fight)
		waiting["t"] = float(waiting["t"]) - dt
		if float(waiting["t"]) <= 0.0:
			var ball: PongBall = waiting["ball"]
			var band: int = waiting["band"]
			waiting.clear()
			shoot(fight, ball, exit_x, middle(band), FAST, middle(band))
			if hops == 0:
				ball.meta["feat"] = "m-internlm"
			fight.balls.append(ball)
			sure = ball if hops == 0 else null
			exit_age = 0.0
			fight.emit_bang(exit_x, ball.y, "#35e0ff", 1)
			fight.emit_sfx("zap")
	if sure != null:
		if not fight.balls.has(sure) or sure.vx > 0.0:
			sure = null
		else:
			sure.y = middle(exit_band)
			sure.vy = 0.0

func step(fight: OverdriveFight, _dt: float) -> void:
	if attack != "portails":
		return
	var b: PongBall = follow(fight)
	if turn >= 4 or turn == 2:
		lit = -1
		hops = 0
	if b != null and turn in [1, 3]:
		hops = HOPS[fight.level()]
		gate = 170.0 + fight.rng.next() * 60.0
		shoot(fight, b, b.x, middle(band_of(b.y)), FAST, middle(band_of(b.y)))
	if hops > 0 and waiting.is_empty():
		for ball in fight.balls:
			if ball.vx < 0.0 and ball.x <= gate:
				_enter(fight, ball)
				break
	if wired():
		fight.me = middle(lit if fight.auto and lit >= 0 else band_of(fight.me)) # the paddle fills its band

func _enter(fight: OverdriveFight, ball: PongBall) -> void:
	hops -= 1
	var band: int = (band_of(ball.y) + 1 + fight.rng.next_int(2)) % 3
	var last: bool = hops == 0
	exit_x = 24.0 + FAST * LAST_FLIGHT[fight.level()] if last else 290.0 + fight.rng.next() * 60.0
	exit_band = band
	let_go(ball)
	waiting = {"ball": ball, "band": band, "t": LAST_WAIT[fight.level()] if last else 0.05}
	if last:
		lit = band
		fight.emit_sfx("quota")
	fight.balls.erase(ball)
	fight.emit_bang(gate, ball.y, "#ff9a3d", 1)
	gate = 120.0 + fight.rng.next() * 110.0

func draw_post_field(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if attack == "portails":
		if turn < 4:
			_draw_bands(gfx, g, now)
		return
	var k: float = block_size(fight)
	for b in fight.balls:
		var pos: Vector2 = renderer.ball_draw_pos(b)
		gfx.rect(_quant(pos.x, 0.0, k), _quant(pos.y, 46.0, k), k, k, ArcadeGfx.P["sun"] if b.fire != 0 else "#ffffff")
	var me_h: float = fight.half(0) - (2.0 if wired() else 0.0)
	var them_h: float = fight.half(1)
	gfx.rect(_quant(18.0, 0.0, k), renderer.player_draw_y() - me_h, 6.0, me_h * 2.0, ArcadeGfx.P["ok"])
	gfx.rect(380.0, renderer.boss_draw_y() - them_h, 6.0, them_h * 2.0, "#b9bfd6")
	gfx.draw_text("OUPS", 374.0, 50.0, "#ffffff")

func _draw_bands(gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	if lit >= 0: # go there
		var y: float = 46.0 + BAND * float(lit)
		g.global_alpha = 0.24
		gfx.rect(0.0, y, ArcadeGfx.W, BAND, "#4dff9a")
		g.global_alpha = 1.0
		gfx.rect(0.0, y, ArcadeGfx.W, 2.0, "#8dffb8")
		gfx.rect(0.0, y + BAND - 2.0, ArcadeGfx.W, 2.0, "#8dffb8")
		for i in range(3): # arrows to the player
			gfx.arrow(34.0 + float(i) * 12.0 - fposmod(now * 40.0, 12.0), y + BAND * 0.5, -1.0, 7.0, "#8dffb8")
	for i in range(1, 3): # live wires between the bands
		var y: float = 46.0 + BAND * float(i)
		for x in range(0, int(ArcadeGfx.W), 8):
			var hot: bool = (x / 8 + int(now * 14.0)) % 5 == 0
			gfx.rect(float(x), y - 1.0 + (sin(float(x) * 0.7 + now * 20.0) * 1.5 if wired() else 0.0), 6.0, 2.0, "#ffffff" if hot else ("#ff9a3d" if i == 1 else "#35e0ff"))
	if not waiting.is_empty() or exit_age < 0.15: # where it comes out
		_portal(gfx, exit_x, middle(exit_band), "#35e0ff", now)

func _portal(gfx: ArcadeGfx, x: float, y: float, c: String, now: float) -> void:
	var r: float = 25.0 + sin(now * 40.0) * 2.0
	gfx.oval(x, y, 9.0, r, 0.0, c)
	gfx.oval(x, y, 6.0, r - 4.0, 0.0, "#06121c")
	gfx.oval(x, y, 2.0, r - 12.0, 0.0, "#ffffff")
