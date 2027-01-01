extends ReworkRule

const BURN := 0.4
const CENTER := 200.0
const EDGE := 12.0
var inside: Array[Dictionary] = []
var jet: PongBall
var charge := 0.0
var burn := 0.0
var target := 0.0
var reach := 0.0
var saw_at := Vector2.ZERO
var age := 0.0

func _init() -> void:
	tint = "#ff3551"

func id() -> String:
	return "minimax"

func attacks() -> Array[String]:
	return ["jet", "coupe", "mur"]

func hack() -> Array:
	return [{"jet": "+ POSTCOMBUSTION 400 MS", "coupe": "+ DOUBLE DECOUPE", "mur": "+ TRANSFERT INVERSE"}[attack]]

func holds_ball() -> bool:
	return jet != null or not inside.is_empty()

func start(f: OverdriveFight) -> void:
	choose(f)
	active = true
	age = 0.0
	f.big[1] = maxf(f.big[1], f.active)
	cue(f, {"jet":"pump", "coupe":"motor", "mur":"flood"}[attack], 376, f.them)

func stop(f: OverdriveFight) -> void:
	active = false
	reach = 0
	f.big[1] = 0

func clear(f: OverdriveFight) -> void:
	stop(f)
	jet = null
	inside.clear()
	pinned = false
	burn = 0

func reserves_gift(gift: Dictionary) -> bool:
	return active and attack == "coupe" and gift.get("kind") == "fork"

func step(f: OverdriveFight, dt: float) -> void:
	age += dt
	if holds_ball():
		hold_open(f)
	if attack == "mur":
		_wall(f, dt)
		return
	if reserves_gift(f.gift):
		reach = minf(1, reach + dt * 6.0)
		saw_at = Vector2(376, f.them).lerp(Vector2(f.gift.x, f.gift.y), smoothstep(0, 1, reach))
		if reach >= 1:
			cue(f, "slice", saw_at.x, saw_at.y, true)
			f.gift = {}
	else:
		reach = maxf(0, reach - dt * 6.0)
		saw_at = saw_at.lerp(Vector2(376, f.them), dt * 22)
	if turn != 0:
		return
	for b in f.balls:
		if b.paddle_side != 1:
			continue
		if attack == "coupe":
			if PongCore.Fork.split(f, b, 0.46):
				turn = 1
				cue(f, "slice", b.x, b.y, true)
		else:
			take(f, b)
			jet = b
			turn = 1
			pinned = true
			charge = 0.24 - 0.09 * hardness(f)
			cue(f, "pump", b.x, b.y)
		break

func _wall(f: OverdriveFight, dt: float) -> void:
	for i in range(f.balls.size() - 1, -1, -1):
		var b := f.balls[i]
		var depth := (b.x - CENTER) * signf(b.vx) + EDGE
		if depth < 0 or depth >= absf(b.vx) * dt + 0.0001:
			continue
		take(f, b)
		inside.append({"ball": b, "left": 0.104})
		cue(f, "sink", b.x, b.y)

# Finish in-flight transfers even when a phase change ends the attack.
func always(f: OverdriveFight, dt: float) -> void:
	for i in range(inside.size() - 1, -1, -1):
		var entry := inside[i]
		entry.left -= dt
		if entry.left > 0:
			continue
		var b: PongBall = entry.ball
		b.x = CENTER + signf(b.vx) * EDGE
		b.y = clampf(292.0 - b.y, 52, 240)
		b.vy = clampf(-b.vy * 0.8 + signf(146 - b.y) * absf(b.vx) * (0.13 + 0.08 * f.rng.next()), -345, 345)
		release(f, b)
		inside.remove_at(i)
		cue(f, "spray", b.x, b.y)
	if jet == null:
		return
	if charge > 0:
		charge -= dt
		if charge <= 0:
			target = aim(f, 24, 58, 68, 115)
			burn = BURN
			cue(f, "hiss", jet.x, jet.y)
		return
	burn = maxf(0, burn - dt)
	if burn <= 0.00001:
		shoot(f, jet, jet.x, jet.y, maxf(absf(jet.vx), 640 + 160 * hardness(f)), target)
		release(f, jet)
		cue(f, "blast", jet.x, jet.y, true)
		jet = null
		pinned = false
