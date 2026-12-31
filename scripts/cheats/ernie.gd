class_name ErnieCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:23-79, 539-601 (ernie / TAXI SANS CHAUFFEUR).
# Moral Machine test: 7 dilemmas + rare 8th wedding dilemma (WEDDING = 0.005, LANDS = 1.05).
# Facade module owning public state and BossCheat lifecycle; ride simulation and rendering live under scripts/cheats/ernie/.

const Rides = preload("res://scripts/cheats/ernie/ernie_rides.gd")
const Renderer = preload("res://scripts/cheats/ernie/ernie_renderer.gd")

const NOSE: float = Rides.NOSE
const DRIVE: Array[float] = Rides.DRIVE
const LANES: Array[int] = Rides.LANES
const SEND: Array[float] = Rides.SEND
const RUSH: Array[float] = Rides.RUSH
const WEDDING: float = Rides.WEDDING
const LANDS: float = Rides.LANDS
const CAT_SPRITE: Array[String] = Renderer.CAT_SPRITE
const SCENES: Array[Dictionary] = Rides.SCENES
const RIDE_INFO: Dictionary = Rides.RIDE_INFO
const CAT_X: float = Rides.CAT_X

var cabs: Array[Dictionary] = []
var ride: Dictionary = {}
var dust: Array[Dictionary] = []
var skid: Array[Dictionary] = []
var husks: Array[Dictionary] = []
var back_t: float = 0.0
var last_scene: int = -1
# Intentional (owner, 2026-12-26): braking too late with a cat on the road really hits the cat; it flies off with 8 lives left.
var flung: Dictionary = {}

# Deterministic hooks for tests (matching modeles.js:542 force / side).
var force_scene: int = -1
var force_side: int = -1


func id() -> String:
	return "ernie"


func holds_ball() -> bool:
	return not ride.is_empty()


func start(fight: OverdriveFight) -> void:
	free_ride(fight)
	dust.clear()
	skid.clear()
	husks.clear()
	back_t = 0.0
	var v: float = DRIVE[fight.level()]
	var cols: Array = [275.0] if LANES[fight.level()] < 2 else [250.0, 300.0]
	cabs.clear()
	for i in range(cols.size()):
		var cx: float = cols[i]
		for y_off in [0.0, 76.0, 152.0]:
			cabs.append({
				"x": cx,
				"home": cx,
				"y": 46.0 + y_off + float(i) * 38.0,
				"v": -v if i != 0 else v,
				"ko": 0.0,
				"nap": 0.0,
			})


func stop(fight: OverdriveFight) -> void:
	free_ride(fight)


func clear(_fight: OverdriveFight) -> void:
	flung = {}
	cabs.clear()
	ride.clear()
	dust.clear()
	skid.clear()
	husks.clear()
	back_t = 0.0


func _release_ride() -> void:
	ride = {}


func free_ride(fight: OverdriveFight) -> void:
	if not ride.is_empty():
		Rides.shot(fight, ride, _release_ride, 1.0, 90.0)
	cabs.clear()
	ride.clear()


func always(_fight: OverdriveFight, dt: float) -> void:
	Rides.step_flung(flung, dt)


func draw_always(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	Renderer.draw_always(renderer, flung, now)


func _step_particles(fight: OverdriveFight, dt: float) -> void:
	var kept_dust: Array[Dictionary] = []
	for q in dust:
		q["t"] = float(q["t"]) - dt
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		q["r"] = float(q["r"]) + dt * 9.0
		if float(q["t"]) > 0.0:
			kept_dust.append(q)
	dust = kept_dust
	var kept_skid: Array[Dictionary] = []
	for q in skid:
		q["t"] = float(q["t"]) - dt
		if float(q["t"]) > 0.0:
			kept_skid.append(q)
	skid = kept_skid
	var kept_husks: Array[Dictionary] = []
	for q in husks:
		q["t"] = float(q["t"]) - dt
		if bool(q["burn"]):
			q["rot"] = float(q["rot"]) + float(q["spin"]) * dt
			q["spin"] = float(q["spin"]) * (1.0 - dt * 3.0)
			if fight.extra_rng.next() < dt * 24.0:
				Rides.smoke(fight, dust, float(q["x"]), float(q["y"]), 1, "#ff9a3d" if fight.extra_rng.next() < 0.4 else "#6d6a75")
		else:
			q["x"] = float(q["x"]) - (-sin(float(q["rot"]))) * 190.0 * dt
			q["y"] = float(q["y"]) - cos(float(q["rot"])) * 190.0 * dt
		if float(q["t"]) > 0.0:
			kept_husks.append(q)
	husks = kept_husks

func step(fight: OverdriveFight, dt: float) -> void:
	back_t -= dt
	_step_particles(fight, dt)

	if ride.is_empty():
		for c in cabs:
			c["nap"] = float(c["nap"]) - dt
			c["y"] = float(c["y"]) + float(c["v"]) * dt
			if float(c["y"]) > 262.0:
				c["y"] = 34.0
			if float(c["y"]) < 34.0:
				c["y"] = 262.0
			c["ko"] = float(c["ko"]) - dt
			if float(c["ko"]) > 0.0 or float(c["nap"]) > 0.0:
				continue
			var hit_idx: int = -1
			for bi in range(fight.balls.size()):
				var b: PongBall = fight.balls[bi]
				if not fight.coming(b) and absf(b.x - float(c["x"])) < 9.0 and absf(b.y - float(c["y"])) < 18.0:
					hit_idx = bi
					break
			if hit_idx < 0:
				continue
			var b: PongBall = fight.balls[hit_idx]
			if b.fire != 0 and smash_wins(fight):
				Rides.wreck(fight, husks, dust, c, 0.0 if float(c["v"]) > 0.0 else PI)
				fight.emit_word("TAXI DETRUIT !", ArcadeGfx.P["ok"], 3.0, 110.0)
				fight.feat("m-ernie")
				continue
			fight.balls.remove_at(hit_idx)
			var created: Dictionary = Rides.create_ride(fight, cabs, c, b, last_scene, force_scene, force_side)
			last_scene = int(created["last_scene"])
			ride = created["ride"]
			break

	if ride.is_empty():
		return
	fight.active_cheats["ernie"] = maxf(float(fight.active_cheats.get("ernie", 0.0)), 0.3)
	fight.active = maxf(fight.active, 0.3)
	ride["age"] = float(ride["age"]) + dt
	back_t = 0.4
	var rc: Dictionary = ride["c"]
	if not bool(ride["go"]):
		Rides.step_countdown(fight, ride, rc, skid, dust, dt)
		return
	ride["u"] = float(ride["u"]) + dt
	Rides.run_ride(fight, ride, rc, _release_ride, skid, dust, husks, flung, dt)
	if ride.is_empty():
		# Intentional (owner): cabs swallow one ball and then all depart together.
		cabs.clear()
		if fight.active_cheats.has("ernie"):
			fight.active_cheats["ernie"] = minf(float(fight.active_cheats["ernie"]), 0.6)


func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	Renderer.draw(fight, renderer, cabs, ride, dust, skid, husks, back_t, now)
