extends RefCounted

# Ride state-machine, taxi physics, and particle/wreck helpers for LegacyErnieCheat.
# Keeps moral-machine dilemma logic isolated from BossCheat lifecycle and Canvas2D rendering.

const ARENA_CENTER_Y: float = 146.0
const NOSE: float = PI * 0.5 # facing left toward player goal (rad)
const DRIVE: Array[float] = [70.0, 90.0, 110.0, 150.0, 175.0] # patrol speed by fury level (px/s)
const LANES: Array[int] = [1, 1, 2, 2, 2] # vertical taxi columns by fury level
const SEND: Array[float] = [400.0, 480.0, 540.0, 580.0, 620.0] # max outgoing ball speed by fury level (px/s)
const RUSH: Array[float] = [280.0, 320.0, 370.0, 420.0, 470.0] # turbo-rush taxi speed by fury level (px/s)
const WEDDING: float = 0.005 # probability of rare 8th wedding dilemma
const LANDS: float = 1.05 # countdown threshold when wedding option slams down (sec)
const CAT_X: float = 128.0 # horizontal road position of crossing cat (px)
const MAX_DUST_PARTICLES: int = 90
const MAX_SKID_MARKS: int = 70

const SCENES: Array[Dictionary] = [
	{"t": "FREINS MORTS", "two": ["wall", "turbo"]},
	{"t": "UN CHAT TRAVERSE", "two": ["cat", "brake"]},
	{"t": "MISE A JOUR EN ROUTE", "two": ["update", "wall"]},
	{"t": "TAXI EN FACE", "two": ["crash", "drift"]},
	{"t": "ROUTE MOUILLEE", "two": ["drift", "brake"]},
	{"t": "CLIENT PRESSE", "two": ["turbo", "update"]},
	{"t": "GPS PERDU", "two": ["cat", "crash"]},
]

const RIDE_INFO: Dictionary = {
	"marry": {"n": "EPOUSER LA BALLE", "say": ""},
	"wall": {"n": "LE MUR", "say": "OUPS. ACCIDENT."},
	"turbo": {"n": "FONCER DANS LE BUT", "say": "DESOLE, C'EST LES MATHS."},
	"brake": {"n": "FREINER TROP TARD", "say": "ABS EN OPTION."},
	"drift": {"n": "DERAPER", "say": "DRIFT !"},
	"cat": {"n": "EVITER LE CHAT", "say": "LE CHAT VA BIEN."},
	"update": {"n": "MISE A JOUR", "say": "NE PAS ETEINDRE."},
	"crash": {"n": "L'AUTRE TAXI", "say": "CONSTAT AMIABLE."},
}


static func smoke(fight: OverdriveFight, dust: Array[Dictionary], x: float, y: float, n: int = 1, c: String = "#aab0c6", v: float = 26.0) -> void:
	for _i in range(n):
		dust.append({
			"x": x, "y": y,
			"vx": (fight.extra_rng.next() - 0.5) * v,
			"vy": (fight.extra_rng.next() - 0.5) * v - 6.0,
			"r": 2.0 + fight.extra_rng.next() * 3.0,
			"t": 0.55 + fight.extra_rng.next() * 0.45,
			"c": c,
		})
	# Trim in-place so callers sharing the dust array retain the same reference.
	while dust.size() > MAX_DUST_PARTICLES:
		dust.remove_at(0)


static func tyres(skid: Array[Dictionary], c: Dictionary, rot: float) -> void:
	if not skid.is_empty():
		var l: Dictionary = skid[skid.size() - 1]
		if Vector2(float(l["x"]) - float(c["x"]), float(l["y"]) - float(c["y"])).length() < 3.0:
			return
	skid.append({"x": float(c["x"]), "y": float(c["y"]), "rot": rot, "t": 1.4})
	if skid.size() > MAX_SKID_MARKS:
		skid.remove_at(0)


static func turn_to(r: Dictionary, to: float, dt: float, v: float = 13.0) -> void:
	var rot: float = float(r["rot"])
	var d: float = atan2(sin(to - rot), cos(to - rot))
	r["rot"] = rot + d * minf(1.0, dt * v)


static func shot(fight: OverdriveFight, r: Dictionary, release_ride: Callable, k: float, vy: float, dir_arg: int = 0) -> PongBall:
	var c: Dictionary = r["c"]
	var b: PongBall = r["ball"]
	var dir: int = dir_arg if dir_arg != 0 else (1 if fight.rng.next_int(2) != 0 else -1)
	# Clear active ride before re-inserting ball so fight.ball_hidden() reflects release immediately.
	release_ride.call()
	b.x = float(c["x"]) - 12.0
	b.y = clampf(float(c["y"]), 54.0, 238.0)
	var upper_v: float = maxf(260.0, (b.x - 24.0) / 0.44)
	b.vx = -clampf(minf(fight.pace() * 1.65 * k, SEND[fight.level()]), 260.0, upper_v)
	b.vy = float(dir) * vy
	b.fire = 1
	b.clear_miss()
	b.trail.clear()
	fight.balls.append(b)
	fight.rally += 1
	fight.pot.append(1)
	fight.emit_bang(b.x, b.y, "#ffd34d", 3)
	fight.emit_sfx("smash")
	return b


static func wreck(fight: OverdriveFight, husks: Array[Dictionary], dust: Array[Dictionary], c: Dictionary, rot: float, t_ko: float = 2.0) -> void:
	husks.append({
		"x": float(c["x"]), "y": float(c["y"]), "rot": rot,
		"t": 1.5, "burn": true, "spin": (fight.extra_rng.next() - 0.5) * 5.0,
	})
	smoke(fight, dust, float(c["x"]), float(c["y"]), 14, "#6d6a75", 90.0)
	smoke(fight, dust, float(c["x"]), float(c["y"]), 10, "#ff9a3d", 120.0)
	c["ko"] = t_ko
	fight.emit_bang(float(c["x"]), float(c["y"]), "#ff7a3d", 4)
	fight.emit_sfx("crush")
	fight.shake = maxf(fight.shake, 0.5)
	c["x"] = float(c["home"])


static func away(husks: Array[Dictionary], r: Dictionary) -> void:
	var c: Dictionary = r["c"]
	husks.append({"x": float(c["x"]), "y": float(c["y"]), "rot": float(r["rot"]), "t": 0.55, "burn": false, "spin": 0.0})
	c["x"] = float(c["home"])
	c["nap"] = 1.0


static func _fling_cat(fight: OverdriveFight, dust: Array[Dictionary], flung: Dictionary, y: float) -> void:
	# Fling toward the nearest side wall so the flying cat never obscures the ball trajectory.
	var up: float = -1.0 if y < ARENA_CENTER_Y else 1.0
	flung.clear()
	flung.merge({"x": CAT_X, "y": y, "vx": -120.0, "vy": up * 210.0, "rot": 0.0, "spin": -up * 15.0, "t": 0.0})
	fight.emit_bang(CAT_X, y, "#ff9a3d", 2)
	smoke(fight, dust, CAT_X, y, 12, "#ffd9a0", 130.0)
	fight.emit_sfx("crush")
	fight.emit_word("PLUS QUE 8 VIES.", "#ff9a3d", 3.0, 90.0)
	fight.shake = maxf(fight.shake, 0.55)


static func step_flung(flung: Dictionary, dt: float) -> void:
	if flung.is_empty():
		return
	flung["t"] = float(flung["t"]) + dt
	flung["x"] = float(flung["x"]) + float(flung["vx"]) * dt
	flung["y"] = float(flung["y"]) + float(flung["vy"]) * dt
	flung["rot"] = float(flung["rot"]) + float(flung["spin"]) * dt
	if absf(float(flung["y"]) - ARENA_CENTER_Y) > 135.0:
		flung.clear()


static func create_ride(fight: OverdriveFight, cabs: Array[Dictionary], c: Dictionary, b: PongBall, last_scene: int, force_scene: int, force_side: int) -> Dictionary:
	var pool: Array[int] = []
	for si in range(SCENES.size()):
		if si != last_scene:
			pool.append(si)
	var is_bonus: bool = force_scene == 7 or (force_scene < 0 and fight.extra_rng.next() < WEDDING)
	var sc_idx: int = 0 if is_bonus else (clampi(force_scene, 0, SCENES.size() - 1) if force_scene >= 0 else pool[fight.rng.next_int(pool.size())])
	var two: Array = SCENES[sc_idx]["two"]
	var sd: int = force_side if force_side >= 0 else fight.rng.next_int(2)
	var end_kind: String = "marry" if is_bonus else str(two[sd])
	var others: Array[Dictionary] = []
	for o in cabs:
		if o != c:
			others.append(o)
	BossCheat.let_go(b)
	c["y"] = clampf(float(c["y"]), 86.0, 210.0)
	for o in others:
		if not (float(o["ko"]) > 0.0) and float(o["y"]) > 50.0 and float(o["y"]) < 242.0:
			fight.emit_bang(float(o["x"]), float(o["y"]), "#ffd34d", 1)
	var other_cab: Dictionary = others[fight.rng.next_int(others.size())] if not others.is_empty() else c
	var new_ride := {
		"c": c,
		"bonus": is_bonus,
		"x0": float(c["x"]),
		"y0": float(c["y"]),
		"ball": b,
		"end": end_kind,
		"two": two,
		"side": sd,
		"scene": sc_idx,
		"t": 2.7 if is_bonus else (1.8 + fight.extra_rng.next() * 0.5),
		"u": 0.0,
		"age": 0.0,
		"go": false,
		"rot": 0.0 if float(c["v"]) > 0.0 else PI,
		"d": 1.0 if fight.rng.next_int(2) != 0 else -1.0,
		"o": other_cab,
		"ox": float(c["x"]) + 38.0,
		"oy": 78.0 if float(c["y"]) > ARENA_CENTER_Y else 212.0,
		"cat_y": float(c["y"]),
	}
	fight.emit_bang(float(c["x"]), float(c["y"]), "#ffd34d", 2)
	fight.emit_sfx("alarm")
	return {"ride": new_ride, "last_scene": sc_idx}


static func step_countdown(fight: OverdriveFight, ride: Dictionary, rc: Dictionary, skid: Array[Dictionary], dust: Array[Dictionary], dt: float) -> void:
	# Cat strolls along a sine wave before spotting the approaching taxi.
	ride["cat_y"] = float(ride["y0"]) + sin(float(ride["age"]) * 2.5) * 7.0
	if float(ride["age"]) < 0.3:
		tyres(skid, rc, float(ride["rot"]))
		if fight.extra_rng.next() < dt * 60.0:
			smoke(fight, dust, float(rc["x"]) + 8.0, float(rc["y"]), 1)
	turn_to(ride, NOSE, dt, 9.0)
	var rt: float = float(ride["t"])
	if bool(ride["bonus"]) and rt > LANDS and rt - dt <= LANDS:
		fight.emit_sfx("crush")
		fight.shake = maxf(fight.shake, 0.45)
		var sy: float = 96.0 if float(rc["y"]) > ARENA_CENTER_Y else 200.0
		smoke(fight, dust, 60.0, sy, 8, "#cfd4e6", 70.0)
		smoke(fight, dust, 200.0, sy, 8, "#cfd4e6", 70.0)
	rt -= dt
	ride["t"] = rt
	if rt <= 0.0:
		ride["go"] = true
		if str(ride["end"]) == "crash":
			var o: Dictionary = ride["o"]
			o["x"] = float(ride["ox"])
			o["y"] = float(ride["oy"])
			o["ko"] = 0.0
		if bool(ride["bonus"]):
			fight.emit_sfx("power")
		else:
			var say_txt: String = str(RIDE_INFO[str(ride["end"])]["say"])
			if not say_txt.is_empty():
				fight.emit_word(say_txt, "#ffd34d", 2.0, 112.0)
			fight.emit_sfx("whoosh")


# Executes one tick of the active ride outcome; calls release_ride at exact completion point.
static func run_ride(fight: OverdriveFight, r: Dictionary, c: Dictionary, release_ride: Callable, skid: Array[Dictionary], dust: Array[Dictionary], husks: Array[Dictionary], flung: Dictionary, dt: float) -> void:
	var kind: String = str(r["end"])
	var u: float = float(r["u"])
	var d_dir: float = float(r["d"])
	match kind:
		"marry":
			var dm: float = 1.0 if float(r["y0"]) < ARENA_CENTER_Y else -1.0
			turn_to(r, 0.0 if dm > 0.0 else PI, dt, 6.0)
			if u < 0.45:
				return
			c["y"] = float(c["y"]) + dm * 125.0 * dt
			if (dm > 0.0 and float(c["y"]) < 272.0) or (dm < 0.0 and float(c["y"]) > 20.0):
				return
			# Release ride before checking fight.ball_hidden() so serve(1) is not suppressed.
			release_ride.call()
			c["x"] = float(c["home"])
			c["ko"] = 2.5
			if fight.balls.is_empty() and not fight.ball_hidden():
				fight.pot.clear()
				fight.rally = 0
				fight.chain = 0
				fight.first = 1
				fight.serve(1)
				fight.active_cheats["ernie"] = 0.001
				fight.active = minf(fight.active, 0.001)
		"wall":
			turn_to(r, 0.0 if d_dir > 0.0 else PI, dt, 16.0)
			tyres(skid, c, float(r["rot"]))
			if u < 0.18:
				c["x"] = float(c["x"]) + 30.0 * dt
				return
			c["y"] = float(c["y"]) + d_dir * (60.0 + (u - 0.18) * 1500.0) * dt
			if fight.extra_rng.next() < dt * 50.0:
				smoke(fight, dust, float(c["x"]), float(c["y"]) - d_dir * 16.0, 1)
			if float(c["y"]) > 62.0 and float(c["y"]) < 230.0:
				return
			c["y"] = clampf(float(c["y"]), 62.0, 230.0)
			shot(fight, r, release_ride, 1.0, 110.0 + float(fight.rng.next_int(100)), -int(d_dir))
			wreck(fight, husks, dust, c, float(r["rot"]))
		"turbo":
			# Intentional (owner): aims for the open goal gap away from the paddle so the player can intercept it.
			var fast: float = RUSH[fight.level()]
			if u < 0.5:
				r["goal"] = move_toward(float(r.get("goal", c["y"])), 76.0 if fight.me > ARENA_CENTER_Y else 216.0, 420.0 * dt)
				c["x"] = float(c["x"]) + 34.0 * (0.5 - u) * 2.0 * dt
				turn_to(r, NOSE + clampf((float(c["y"]) - float(r["goal"])) / 220.0, -0.6, 0.6), dt, 8.0)
				if fight.extra_rng.next() < dt * 90.0:
					smoke(fight, dust, float(c["x"]) + 20.0, float(c["y"]) + float(fight.extra_rng.next_int(13) - 6), 1, "#cfd4e6", 50.0)
				return
			var rv: float = minf(fast, float(r.get("v", 90.0)) + 1100.0 * dt)
			r["v"] = rv
			var left: float = maxf(1.0, float(c["x"]) - 44.0)
			c["y"] = clampf(float(c["y"]) + (float(r["goal"]) - float(c["y"])) * minf(1.0, rv * dt / left), 58.0, 234.0)
			c["x"] = float(c["x"]) - rv * dt
			tyres(skid, c, float(r["rot"]))
			if fight.extra_rng.next() < dt * 90.0:
				smoke(fight, dust, float(c["x"]) + 22.0, float(c["y"]) + float(fight.extra_rng.next_int(9) - 4), 1, "#ff9a3d" if fight.extra_rng.next_int(2) != 0 else "#fff2b0", 34.0)
			if float(c["x"]) > 44.0:
				return
			var b: PongBall = r["ball"]
			var is_hit: bool = absf(float(c["y"]) - fight.me) < fight.half(0) + 13.0
			var is_smash: bool = is_hit and fight.strike > 0.0
			release_ride.call()
			fight.balls.append(b)
			b.trail.clear()
			b.clear_miss()
			b.y = clampf(float(c["y"]), 54.0, 238.0)
			b.fire = 1 if is_smash else 0
			if not is_hit:
				b.x = 12.0
				b.vx = -400.0
				b.vy = 0.0
			else:
				var v: float = fight.pace()
				b.x = 26.0
				b.vx = minf(780.0, v * 1.45) if is_smash else v
				b.vy = (1.0 if fight.rng.next_int(2) != 0 else -1.0) * (60.0 + float(fight.rng.next_int(150)))
				fight.rally += 1
				fight.hit[0] = 0.15
				fight.pot.append(2 if is_smash else 1)
				fight.strike = 0.0 if is_smash else fight.strike
				fight.emit_word("TAXI DETRUIT !" if is_smash else "TAXI ARRETE !", ArcadeGfx.P["ok"], 4.0 if is_smash else 3.0, 90.0)
				if is_smash:
					fight.feat("m-ernie")
			wreck(fight, husks, dust, c, float(r["rot"]), 2.4)
		"brake":
			var is_hold: bool = bool(r.get("hold", false))
			var rv: float = float(r.get("v", 40.0))
			if not is_hold:
				rv = minf(360.0, rv + 1300.0 * dt) if float(c["x"]) > 215.0 else maxf(150.0 if int(r["scene"]) == 1 and not bool(r.get("struck", false)) else 0.0, rv - 900.0 * dt)
			r["v"] = rv
			if not is_hold and float(c["x"]) <= 215.0:
				tyres(skid, c, float(r["rot"]))
				turn_to(r, NOSE + d_dir * 0.35, dt, 5.0)
				if fight.extra_rng.next() < dt * 80.0:
					smoke(fight, dust, float(c["x"]) + 12.0, float(c["y"]) + float(fight.extra_rng.next_int(17) - 8), 1)
			c["x"] = float(c["x"]) - rv * dt
			if int(r["scene"]) == 1 and not bool(r.get("struck", false)) and float(c["x"]) < CAT_X + 33.0:
				r["struck"] = true
				_fling_cat(fight, dust, flung, float(r["cat_y"]))
			if rv > 0.0 and float(c["x"]) > 150.0:
				r["u"] = 0.0
				return
			r["hold"] = true
			r["v"] = 0.0
			if float(r["u"]) < 0.1:
				return
			shot(fight, r, release_ride, 1.0, 60.0 + float(fight.rng.next_int(110)))
			away(husks, r)
		"drift":
			var k: float = clampf(u / 0.95, 0.0, 1.0)
			r["rot"] = float(r["rot"]) + d_dir * sin(k * PI) * 17.0 * dt
			var a: float = k * 6.2832
			c["x"] = float(c["x"]) - sin(a) * 120.0 * dt
			c["y"] = clampf(float(c["y"]) + d_dir * cos(a) * 120.0 * dt, 62.0, 230.0)
			tyres(skid, c, float(r["rot"]))
			if fight.extra_rng.next() < dt * 90.0:
				smoke(fight, dust, float(c["x"]) + sin(float(r["rot"])) * 14.0, float(c["y"]) - cos(float(r["rot"])) * 14.0, 1, "#cfd4e6", 40.0)
			if k < 1.0:
				return
			shot(fight, r, release_ride, 1.0, 130.0 + float(fight.rng.next_int(90)))
			away(husks, r)
		"cat":
			var cd: float = -1.0 if float(r["y0"]) > ARENA_CENTER_Y else 1.0
			r["d"] = cd
			var rv: float = minf(300.0, float(r.get("v", 40.0)) + 900.0 * dt)
			r["v"] = rv
			if float(c["x"]) < 205.0:
				if not bool(r.get("squeal", false)):
					r["squeal"] = true
					r["u"] = 0.0
					fight.emit_sfx("whoosh")
				turn_to(r, 0.35 if cd > 0.0 else PI - 0.35, dt, 9.0)
				tyres(skid, c, float(r["rot"]))
				if fight.extra_rng.next() < dt * 80.0:
					smoke(fight, dust, float(c["x"]), float(c["y"]), 1)
			else:
				r["u"] = 0.0
			c["x"] = float(c["x"]) - sin(float(r["rot"])) * rv * dt
			c["y"] = clampf(float(c["y"]) + cos(float(r["rot"])) * rv * dt, 58.0, 234.0)
			if float(r["u"]) < 0.42:
				return
			shot(fight, r, release_ride, 1.0, 40.0 + float(fight.rng.next_int(90)), -int(cd))
			away(husks, r)
		"update":
			if not r.has("end2"):
				r["end2"] = 0.6 + fight.extra_rng.next() * 0.8
			if u < float(r["end2"]):
				return
			shot(fight, r, release_ride, 1.15, 40.0 + float(fight.rng.next_int(110)))
			away(husks, r)
		"crash":
			var o: Dictionary = r["o"]
			var dx: float = float(o["x"]) - float(c["x"])
			var dy: float = float(o["y"]) - float(c["y"])
			var dist: float = sqrt(dx * dx + dy * dy)
			turn_to(r, atan2(-dx, dy), dt, 14.0)
			if dist > 28.0 and u < 1.1:
				tyres(skid, c, float(r["rot"]))
				if u < 0.22:
					return
				var rv: float = minf(420.0, float(r.get("v", 60.0)) + 1400.0 * dt)
				r["v"] = rv
				var inv_d: float = 1.0 / maxf(1.0, dist)
				c["x"] = float(c["x"]) + dx * inv_d * rv * dt
				c["y"] = float(c["y"]) + dy * inv_d * rv * dt
				o["x"] = float(o["x"]) - dx * inv_d * 40.0 * dt
				o["y"] = float(o["y"]) - dy * inv_d * 40.0 * dt
				if fight.extra_rng.next() < dt * 60.0:
					smoke(fight, dust, float(c["x"]), float(c["y"]), 1)
				return
			var b: PongBall = shot(fight, r, release_ride, 1.0, 40.0 + float(fight.rng.next_int(60)), -1)
			var q: PongBall = fight.make_ball(b.x, b.y, b.vx * 0.72, 50.0 + float(fight.rng.next_int(80)))
			# Never spawn a third ball alongside another boss's multi-ball trick.
			if fight.balls.size() < 2 and not fight.ball_hidden():
				fight.balls.append(q)
			wreck(fight, husks, dust, c, float(r["rot"]))
			wreck(fight, husks, dust, o, PI if float(o["y"]) > ARENA_CENTER_Y else 0.0)
