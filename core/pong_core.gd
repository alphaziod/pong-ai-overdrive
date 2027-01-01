class_name PongCore
extends RefCounted

const Fork = preload("fight/fork.gd")
const Rally = preload("fight/rally.gd")
const WIDTH: float = 400.0
const TOP: float = 46.0
const BOTTOM: float = 246.0

# Overdrive rank 3: the last Pong level, with a faster serve.
var calm: float = 235.0
var bot: float = 382.0
var cap: float = 415.0
var spite: float = 0.38
var miss: float = -5.0
var step_gain: float = 26.0
var boss: bool = true
var auto: bool = false
var ai_id: String = "openai"
var rng: PongRNG

var me: float = 146.0
var them: float = 146.0
var score: Array[int] = [0, 0]
var balls: Array[PongBall] = []
var pot: Array[int] = []
var events: Array[Dictionary] = []
var eye: PongBall = null
var gift: Dictionary = {}
var intro: float = 3.0
var hold: float = 0.75
var hit: Array[float] = [0.0, 0.0]
var big: Array[float] = [0.0, 0.0]
var strike: float = 0.0
var cool: float = 0.0
var lag: float = 0.0
# ERREUR 429 (owner): it slows the AI down, and it freezes the player's paddle, enough to annoy him.
# He sees the ball and moves his mouse all along; he is let go when it is about to arrive, with just the time to slide there.
const STUN_FOR: float = 1.4
const STUN_FREE: float = 0.25 # seconds before the ball is there
const STUN_CATCH: float = 700.0 # px per second towards the mouse, once free
var stun: float = 0.0
var stunned: bool = false
var catching: float = 0.0
var aim: float = 146.0
var _stun_y: float = 146.0
var row: int = 0
var speed: float = 0.0
var rally: int = 0
var guard_pressure := 0.0
var chain: int = 0
var clock: float = 0.0
var wait: float = 4.0
var first: int = 1
var over: bool = false
var ticks: int = 0
# Per-PV history of causes for player HP lost in a boss fight (V1-A11), most recent last.
var death_causes: Array[String] = []

func _init(seed_value: int = 1, boss_fight: bool = true, autoplay: bool = false) -> void:
	boss = boss_fight
	auto = autoplay
	rng = PongRNG.new(seed_value)
	serve(1)

func make_ball(x: float, y: float, vx: float, vy: float) -> PongBall:
	return PongBall.new(x, y, vx, vy)

func serve(direction: int) -> void:
	guard_pressure = 0.0
	balls.clear()
	var ball := make_ball(200.0, 145.0, calm * direction, (rng.next() - 0.5) * 110.0)
	ball.fresh = true
	balls.append(ball)
	hold = 0.75
	eye = null
	end_stun()

func swing() -> void:
	if cool > 0.0 or stunned:
		return
	strike = 0.17
	cool = 0.42
	_event("swing")

func end_stun() -> void:
	stun = 0.0
	stunned = false
	catching = 0.0

func _stun_step(dt: float) -> void:
	var left: float = INF
	for b in balls:
		if b.vx < 0.0 and b.x > 20.0:
			left = minf(left, (b.x - 22.0) / -b.vx)
	if stun > 0.0 and left > STUN_FREE:
		if not stunned:
			stunned = true
			catching = 0.0
			_stun_y = me
		me = _stun_y
		stun -= dt
		if stun <= 0.0:
			stunned = false
			catching = 0.35
	elif stunned: # the ball is there: free. A stun that was too short starts again after the return
		stunned = false
		catching = 0.35
		if STUN_FOR - stun > 0.45:
			stun = 0.0
	if not stunned and catching > 0.0:
		me = move_toward(me, aim, STUN_CATCH * dt)
		catching = 0.0 if me == aim else catching - dt

func mouse(y: float) -> void:
	if not auto:
		aim = clampf(y, 64.0, 226.0)
		if not stunned and catching <= 0.0:
			me = aim

func key(key_name: String) -> void:
	if key_name == " " or key_name == "Enter":
		swing()

func pace() -> float:
	return minf(700.0 if boss or calm > 170.0 else 640.0, calm + rally * step_gain)

# How hard a ball of this speed is for the AI.
func felt(v: float) -> float:
	return v

func lead() -> float:
	if boss:
		return (float(score[0]) / limit(0) - float(score[1]) / limit(1)) * 5.0
	return float(score[0] - score[1])

func lag_speed() -> float:
	return 22.0

# A trick keeps a ball out of sight: it will come back, no new one is served meanwhile.
func ball_hidden() -> bool:
	return false

# Extra life points lost by the player on a goal.
func half(side: int) -> float:
	return 32.0 if big[side] > 0.0 else 18.0

func limit(side: int) -> int:
	if boss:
		return 35 if side == 1 else 200
	return 9

func stake() -> int:
	var total: int = 0
	for value in pot:
		total += value
	return total

func mercy(_value: int) -> int:
	return 0

func uses_guard() -> bool:
	return true

func goal_series(side: int) -> int:
	return maxi(chain, row) if side == 0 else 0

func goal_damage(side: int, fire_val: int, critical := false) -> int:
	if not boss:
		return 2 if critical else 1
	return (2 if fire_val != 0 else 1) if side == 1 else maxi(1, stake())

func nearest(side: int) -> PongBall:
	var found: PongBall = null
	for ball in balls:
		if (side == 1 and ball.vx <= 0.0) or (side == 0 and ball.vx >= 0.0):
			continue
		if found == null or (side == 1 and ball.x > found.x) or (side == 0 and ball.x < found.x):
			found = ball
	return found

func think(dt: float, top: float, bottom: float) -> void:
	# Route Classic Pong and base PongCore through PaddleBrain.move() so the AI exhibits
	# human shadowing, reaction delay, bounce reading, and late miss dives instead of robotic snapping.
	eye = PaddleBrain.pick(self, top, bottom)
	if eye != null and not eye.has_miss:
		PaddleBrain.aim(self, eye)
	PaddleBrain.move(self, dt, top, bottom)

func _event(kind: String, data: Dictionary = {}) -> void:
	events.append({"kind": kind, "data": data})

func take_events() -> Array[Dictionary]:
	var result: Array[Dictionary] = events.duplicate()
	events.clear()
	return result

# V1-A11: Death cause history accessors and per-PV recording helpers.
func last_death_cause() -> String:
	return death_causes[death_causes.size() - 1] if not death_causes.is_empty() else ""

func death_cause_history() -> Array[String]:
	return death_causes.duplicate()

func death_cause_counts() -> Dictionary:
	var counts: Dictionary = {}
	for cause in death_causes:
		counts[cause] = int(counts.get(cause, 0)) + 1
	return counts

func _goal_cause(meta_cause: String, fire: bool) -> String:
	return DeathCause.resolve(meta_cause, [], fire)

func _record_pv_lost(cause: String, pv: int) -> void:
	for _i in range(maxi(0, pv)):
		death_causes.append(cause)

func bonus(pickup: Dictionary, side: int, ball: PongBall) -> bool:
	var kind: String = pickup["kind"]
	if kind == "fork":
		if not Fork.split(self, ball):
			return false
	elif kind == "sudo":
		big[side] = 9.0
	elif kind == "over":
		ball.fire = 1
		ball.vx = clampf(ball.vx * 1.35, -760.0, 760.0)
		ball.clear_miss()
	else:
		lag = 0.0 if side == 1 else 2.6
		if side == 1 and not auto:
			stun = STUN_FOR
			aim = me
	_event("bonus", {"kind": kind, "side": side, "x": ball.x, "y": ball.y})
	return true

func can_take(_ball: PongBall) -> bool:
	return true

func spawn_gift() -> void:
	if boss and ai_id == "mapper":
		gift = {}
		wait = 99.0
		return
	var kinds: Array[String] = ["fork", "sudo", "over", "lag"]
	if balls.size() != 1 or ball_hidden():
		kinds.erase("fork")
	gift = {
		"kind": kinds[rng.next_int(kinds.size())],
		"x": 150 + rng.next_int(100),
		"y": 70 + rng.next_int(150),
		"t": 9.0,
	}
	wait = 5.0 + rng.next() * 4.0

func step(dt: float = 1.0 / 260.0) -> void:
	ticks += 1
	for side in range(2):
		hit[side] = maxf(0.0, hit[side] - dt)
		big[side] = maxf(0.0, big[side] - dt)
	strike -= dt
	cool -= dt
	lag -= dt
	if auto:
		var ball: PongBall = nearest(0)
		var target: float = ball.y + sin(ball.x / 40.0) * 9.0 if ball != null else 146.0
		me += clampf(target - me, -230.0 * dt, 230.0 * dt)
		if ball != null and ball.x < 40.0 and rng.next() < 0.02:
			swing()
	if stun > 0.0 or catching > 0.0:
		_stun_step(dt)
	me = clampf(me, TOP + half(0), BOTTOM - half(0))
	if over:
		return
	if intro > 0.0:
		intro -= dt
		return
	if hold > 0.0:
		hold -= dt
		think(dt, TOP, BOTTOM)
		return
	think(dt, TOP, BOTTOM)
	clock += dt
	if clock > 25.0:
		clock = 0.0
		_event("talk", {"when": "long"})
	if gift.is_empty():
		wait -= dt
		if wait <= 0.0:
			spawn_gift()
	elif float(gift["t"]) - dt <= 0.0:
		gift = {}
	else:
		gift["t"] = float(gift["t"]) - dt

	var current: Array[PongBall] = balls.duplicate()
	for ball in current:
		ball.paddle_side = -1
		ball.tick += dt
		if ball.tick > 0.008:
			ball.tick = 0.0
			ball.trail.push_front(Vector2(ball.x, ball.y))
			var length: int = 24 if ball.fire != 0 else 14
			if ball.trail.size() > length:
				ball.trail.resize(length)
		ball.x += ball.vx * dt
		ball.y += ball.vy * dt
		# High S20 objects sit above the Pong ceiling. Let the shot re-enter the court.
		var above: bool = ball.y < TOP + 4.0
		if (above and (ball.vy < 0.0 or not ball.meta.has("s20_chart"))) or ball.y > BOTTOM - 4.0:
			ball.vy = -ball.vy
			ball.y = clampf(ball.y, TOP + 4.0, BOTTOM - 4.0)
			_event("wall", {"x": ball.x, "y": ball.y})
		if not gift.is_empty() and not ball.fresh and absf(ball.vx) > 60.0 and can_take(ball): # a ball held by a trick takes nothing: FORK() left two balls that never moved
			var dx: float = ball.x - float(gift["x"])
			var dy: float = ball.y - float(gift["y"])
			if sqrt(dx * dx + dy * dy) < 15.0 and bonus(gift, 0 if ball.vx > 0.0 else 1, ball):
				gift = {}

		for side in range(2):
			var bx: float = 18.0 if side == 0 else 382.0
			var by: float = me if side == 0 else them
			var approaching: bool = ball.vx > 0.0 if side == 1 else ball.vx < 0.0
			if not approaching or absf(ball.x - bx) >= 6.0 or absf(ball.y - by) >= half(side) + 4.0:
				continue
			var smash: bool = (rally > 2 and lag <= 0.0 and rng.next() < spite + lead() * 0.09) if side == 1 else strike > 0.0
			var point_pace: float = pace()
			var now: float = maxf(point_pace, absf(ball.vx))
			var velocity: float = minf(780.0, now * 1.45) if smash else (now if side == 1 else point_pace)
			if side == 0:
				chain = chain + 1 if smash else 0
			ball.vx = -velocity if side == 1 else velocity
			ball.vy = (ball.y - by) / half(side) * clampf(velocity * 0.8, 130.0, 330.0)
			ball.x = bx + (-6.0 if side == 1 else 6.0)
			ball.clear_miss()
			ball.paddle_side = side
			if ball.fork_follower != null:
				Fork.on_return(self, ball, dt)
			ball.fresh = false
			ball.fire = 1 if smash or velocity > point_pace * 1.15 else 0
			hit[side] = 0.15
			rally += 1
			ball.smashed = smash
			ball.guard_break = side == 0 and uses_guard() and Rally.press(self, ball)
			if boss:
				pot.append(2 if smash else 1) # Intentional (owner): 1 and 2 against every boss, Mapper too
			_event("paddle", {"side": side, "smash": smash, "break": ball.guard_break, "x": ball.x, "y": ball.y, "chain": chain, "rally": rally, "boss": boss})
			if smash and side == 0:
				strike = 0.0
			if rally % 10 == 0:
				_event("talk", {"when": "long"})
			elif side == 1 and rng.next() < 0.35:
				_event("talk", {"when": "hit"})

		if ball.x < -8.0 or ball.x > WIDTH + 8.0:
			var side: int = 1 if ball.x < 0.0 else 0
			balls.erase(ball)
			var critical := side == 0 and uses_guard() and Rally.critical(self, ball)
			var damage: int = goal_damage(side, ball.fire, critical)
			var reserve: int = mercy(score[0] + damage) if boss and side == 0 else 0
			var previous: int = score[side]
			score[side] = mini(limit(side) - reserve, score[side] + damage)
			if boss and side == 1:
				var lost: int = score[1] - previous
				if lost > 0:
					_record_pv_lost(_goal_cause(str(ball.meta.get("cause", "")), ball.fire != 0), lost)
			if boss:
				pot.clear()
			row = 0 if side == 1 else row + 1
			if critical:
				damage = score[side] - previous
			var heat := Rally.intensity(self, ball, side, critical)
			_event("goal", {"side": side, "damage": damage, "fire": ball.fire, "x": ball.x, "y": ball.y,
				"critical": critical, "intensity": heat})
			guard_pressure = 0.0
			for other in balls:
				other.guard_break = false
			if score[side] >= limit(side):
				over = true
				balls.clear()
				_event("over", {"side": side})
				return
			if balls.is_empty() and not ball_hidden():
				rally = 0
				chain = 0
				first = -first
				serve(first)

func to_dict() -> Dictionary:
	var ball_data: Array[Dictionary] = []
	for ball in balls:
		ball_data.append(ball.to_dict())
	return {
		"balls": ball_data, "score": score.duplicate(), "me": me, "them": them,
		"speed": speed, "rally": rally, "chain": chain, "strike": strike,
		"cool": cool, "lag": lag, "row": row, "hit": hit.duplicate(),
		"big": big.duplicate(), "intro": intro, "hold": hold, "wait": wait,
		"gift": gift.duplicate(), "pot": pot.duplicate(), "first": first,
		"over": over, "clock": clock, "eye": balls.find(eye), "ticks": ticks,
		"rng": rng.state, "calm": calm, "bot": bot, "cap": cap,
		"spite": spite, "miss": miss, "step_gain": step_gain,
	}
