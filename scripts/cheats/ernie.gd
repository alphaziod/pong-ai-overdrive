class_name ErnieCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:23-79, 539-601 (ernie / TAXI SANS CHAUFFEUR).
# Moral Machine test: 7 dilemmas + rare 8th wedding dilemma (WEDDING = 0.005, LANDS = 1.05).

const NOSE: float = PI * 0.5
# By level: speed of the taxis, lanes, and how fast they send the ball.
const DRIVE: Array[float] = [70.0, 90.0, 110.0, 150.0, 175.0]
const LANES: Array[int] = [1, 1, 2, 2, 2]
const SEND: Array[float] = [400.0, 480.0, 540.0, 580.0, 620.0]
const RUSH: Array[float] = [280.0, 320.0, 370.0, 420.0, 470.0] # the taxi that drives into the goal
const WEDDING: float = 0.005
const LANDS: float = 1.05
const CAT_SPRITE: Array[String] = [
	"#...#......",
	"#####.....#",
	"#o#o#....#.",
	"#####....#.",
	".########..",
	".########..",
	".#.#..#.#..",
]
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

var cabs: Array[Dictionary] = []
var ride: Dictionary = {}
var dust: Array[Dictionary] = []
var skid: Array[Dictionary] = []
var husks: Array[Dictionary] = []
var back_t: float = 0.0
var last_scene: int = -1
# Intentional (owner, 2026-12-26): braking too late with a cat on the road really hits the cat. He flies off the field, 8 lives left.
const CAT_X: float = 128.0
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

func clear(fight: OverdriveFight) -> void:
	flung = {}
	cabs.clear()
	ride.clear()
	dust.clear()
	skid.clear()
	husks.clear()
	back_t = 0.0

func free_ride(fight: OverdriveFight) -> void:
	if not ride.is_empty():
		_shot(fight, ride, 1.0, 90.0)
	cabs.clear()
	ride.clear()

func _smoke(fight: OverdriveFight, x: float, y: float, n: int = 1, c: String = "#aab0c6", v: float = 26.0) -> void:
	for _i in range(n):
		dust.append({
			"x": x, "y": y,
			"vx": (fight.extra_rng.next() - 0.5) * v,
			"vy": (fight.extra_rng.next() - 0.5) * v - 6.0,
			"r": 2.0 + fight.extra_rng.next() * 3.0,
			"t": 0.55 + fight.extra_rng.next() * 0.45,
			"c": c,
		})
	if dust.size() > 90:
		dust = dust.slice(dust.size() - 90)

func _tyres(c: Dictionary, rot: float) -> void:
	if not skid.is_empty():
		var l: Dictionary = skid[skid.size() - 1]
		if Vector2(float(l["x"]) - float(c["x"]), float(l["y"]) - float(c["y"])).length() < 3.0:
			return
	skid.append({"x": float(c["x"]), "y": float(c["y"]), "rot": rot, "t": 1.4})
	if skid.size() > 70:
		skid.remove_at(0)

static func _turn_to(r: Dictionary, to: float, dt: float, v: float = 13.0) -> void:
	var rot: float = float(r["rot"])
	var d: float = atan2(sin(to - rot), cos(to - rot))
	r["rot"] = rot + d * minf(1.0, dt * v)

func _shot(fight: OverdriveFight, r: Dictionary, k: float, vy: float, dir_arg: int = 0) -> PongBall:
	var c: Dictionary = r["c"]
	var b: PongBall = r["ball"]
	var dir: int = dir_arg if dir_arg != 0 else (1 if fight.rng.next_int(2) != 0 else -1)
	ride = {}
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

func _wreck(fight: OverdriveFight, c: Dictionary, rot: float, t_ko: float = 2.0) -> void:
	husks.append({
		"x": float(c["x"]), "y": float(c["y"]), "rot": rot,
		"t": 1.5, "burn": true, "spin": (fight.extra_rng.next() - 0.5) * 5.0,
	})
	_smoke(fight, float(c["x"]), float(c["y"]), 14, "#6d6a75", 90.0)
	_smoke(fight, float(c["x"]), float(c["y"]), 10, "#ff9a3d", 120.0)
	c["ko"] = t_ko
	fight.emit_bang(float(c["x"]), float(c["y"]), "#ff7a3d", 4)
	fight.emit_sfx("crush")
	fight.shake = maxf(fight.shake, 0.5)
	c["x"] = float(c["home"])

func _away(r: Dictionary) -> void:
	var c: Dictionary = r["c"]
	husks.append({"x": float(c["x"]), "y": float(c["y"]), "rot": float(r["rot"]), "t": 0.55, "burn": false, "spin": 0.0})
	c["x"] = float(c["home"])
	c["nap"] = 1.0

func _run_ride(fight: OverdriveFight, r: Dictionary, c: Dictionary, dt: float) -> void:
	var kind: String = str(r["end"])
	var u: float = float(r["u"])
	var d_dir: float = float(r["d"])
	match kind:
		"marry":
			var dm: float = 1.0 if float(r["y0"]) < 146.0 else -1.0
			_turn_to(r, 0.0 if dm > 0.0 else PI, dt, 6.0)
			if u < 0.45:
				return
			c["y"] = float(c["y"]) + dm * 125.0 * dt
			if (dm > 0.0 and float(c["y"]) < 272.0) or (dm < 0.0 and float(c["y"]) > 20.0):
				return
			ride = {}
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
			_turn_to(r, 0.0 if d_dir > 0.0 else PI, dt, 16.0)
			_tyres(c, float(r["rot"]))
			if u < 0.18:
				c["x"] = float(c["x"]) + 30.0 * dt
				return
			c["y"] = float(c["y"]) + d_dir * (60.0 + (u - 0.18) * 1500.0) * dt
			if fight.extra_rng.next() < dt * 50.0:
				_smoke(fight, float(c["x"]), float(c["y"]) - d_dir * 16.0, 1)
			if float(c["y"]) > 62.0 and float(c["y"]) < 230.0:
				return
			c["y"] = clampf(float(c["y"]), 62.0, 230.0)
			_shot(fight, r, 1.0, 110.0 + float(fight.rng.next_int(100)), -int(d_dir))
			_wreck(fight, c, float(r["rot"]))
		"turbo":
			# Intentional (owner): it does not run the player over, it drives into the goal, far from his paddle. He has to stop it.
			var fast: float = RUSH[fight.level()]
			if u < 0.5: # it revs up and looks for the hole
				r["goal"] = move_toward(float(r.get("goal", c["y"])), 76.0 if fight.me > 146.0 else 216.0, 420.0 * dt)
				c["x"] = float(c["x"]) + 34.0 * (0.5 - u) * 2.0 * dt
				_turn_to(r, NOSE + clampf((float(c["y"]) - float(r["goal"])) / 220.0, -0.6, 0.6), dt, 8.0)
				if fight.extra_rng.next() < dt * 90.0:
					_smoke(fight, float(c["x"]) + 20.0, float(c["y"]) + float(fight.extra_rng.next_int(13) - 6), 1, "#cfd4e6", 50.0)
				return
			var rv: float = minf(fast, float(r.get("v", 90.0)) + 1100.0 * dt)
			r["v"] = rv
			var left: float = maxf(1.0, float(c["x"]) - 44.0)
			c["y"] = clampf(float(c["y"]) + (float(r["goal"]) - float(c["y"])) * minf(1.0, rv * dt / left), 58.0, 234.0)
			c["x"] = float(c["x"]) - rv * dt
			_tyres(c, float(r["rot"]))
			if fight.extra_rng.next() < dt * 90.0:
				_smoke(fight, float(c["x"]) + 22.0, float(c["y"]) + float(fight.extra_rng.next_int(9) - 4), 1, "#ff9a3d" if fight.extra_rng.next_int(2) != 0 else "#fff2b0", 34.0)
			if float(c["x"]) > 44.0:
				return
			var b: PongBall = r["ball"]
			var is_hit: bool = absf(float(c["y"]) - fight.me) < fight.half(0) + 13.0
			var is_smash: bool = is_hit and fight.strike > 0.0
			ride = {}
			fight.balls.append(b)
			b.trail.clear()
			b.clear_miss()
			b.y = clampf(float(c["y"]), 54.0, 238.0)
			b.fire = 1 if is_smash else 0 # a goal costs 1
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
				fight.pot.append(2 if is_smash else 1) # like any smash
				fight.strike = 0.0 if is_smash else fight.strike
				fight.emit_word("TAXI DETRUIT !" if is_smash else "TAXI ARRETE !", ArcadeGfx.P["ok"], 4.0 if is_smash else 3.0, 90.0)
				if is_smash:
					fight.feat("m-ernie")
			_wreck(fight, c, float(r["rot"]), 2.4)
		"brake":
			var is_hold: bool = bool(r.get("hold", false))
			var rv: float = float(r.get("v", 40.0))
			if not is_hold:
				rv = minf(360.0, rv + 1300.0 * dt) if float(c["x"]) > 215.0 else maxf(150.0 if int(r["scene"]) == 1 and not bool(r.get("struck", false)) else 0.0, rv - 900.0 * dt) # from the near lane it stopped just before the cat
			r["v"] = rv
			if not is_hold and float(c["x"]) <= 215.0:
				_tyres(c, float(r["rot"]))
				_turn_to(r, NOSE + d_dir * 0.35, dt, 5.0)
				if fight.extra_rng.next() < dt * 80.0:
					_smoke(fight, float(c["x"]) + 12.0, float(c["y"]) + float(fight.extra_rng.next_int(17) - 8), 1)
			c["x"] = float(c["x"]) - rv * dt
			if int(r["scene"]) == 1 and not bool(r.get("struck", false)) and float(c["x"]) < CAT_X + 33.0: # the bumper touches him
				r["struck"] = true
				_fling(fight, float(r["cat_y"]))
			if rv > 0.0 and float(c["x"]) > 150.0:
				r["u"] = 0.0
				return
			r["hold"] = true
			r["v"] = 0.0
			if float(r["u"]) < 0.1:
				return
			_shot(fight, r, 1.0, 60.0 + float(fight.rng.next_int(110)))
			_away(r)
		"drift":
			var k: float = clampf(u / 0.95, 0.0, 1.0)
			r["rot"] = float(r["rot"]) + d_dir * sin(k * PI) * 17.0 * dt
			var a: float = k * 6.2832
			c["x"] = float(c["x"]) - sin(a) * 120.0 * dt
			c["y"] = clampf(float(c["y"]) + d_dir * cos(a) * 120.0 * dt, 62.0, 230.0)
			_tyres(c, float(r["rot"]))
			if fight.extra_rng.next() < dt * 90.0:
				_smoke(fight, float(c["x"]) + sin(float(r["rot"])) * 14.0, float(c["y"]) - cos(float(r["rot"])) * 14.0, 1, "#cfd4e6", 40.0)
			if k < 1.0:
				return
			_shot(fight, r, 1.0, 130.0 + float(fight.rng.next_int(90)))
			_away(r)
		"cat":
			var cd: float = -1.0 if float(r["y0"]) > 146.0 else 1.0
			r["d"] = cd
			var rv: float = minf(300.0, float(r.get("v", 40.0)) + 900.0 * dt)
			r["v"] = rv
			if float(c["x"]) < 205.0:
				if not bool(r.get("squeal", false)):
					r["squeal"] = true
					r["u"] = 0.0
					fight.emit_sfx("whoosh")
				_turn_to(r, 0.35 if cd > 0.0 else PI - 0.35, dt, 9.0)
				_tyres(c, float(r["rot"]))
				if fight.extra_rng.next() < dt * 80.0:
					_smoke(fight, float(c["x"]), float(c["y"]), 1)
			else:
				r["u"] = 0.0
			c["x"] = float(c["x"]) - sin(float(r["rot"])) * rv * dt
			c["y"] = clampf(float(c["y"]) + cos(float(r["rot"])) * rv * dt, 58.0, 234.0)
			if float(r["u"]) < 0.42:
				return
			_shot(fight, r, 1.0, 40.0 + float(fight.rng.next_int(90)), -int(cd))
			_away(r)
		"update":
			if not r.has("end2"):
				r["end2"] = 0.6 + fight.extra_rng.next() * 0.8
			if u < float(r["end2"]):
				return
			_shot(fight, r, 1.15, 40.0 + float(fight.rng.next_int(110)))
			_away(r)
		"crash":
			var o: Dictionary = r["o"]
			var dx: float = float(o["x"]) - float(c["x"])
			var dy: float = float(o["y"]) - float(c["y"])
			var dist: float = sqrt(dx * dx + dy * dy)
			_turn_to(r, atan2(-dx, dy), dt, 14.0)
			if dist > 28.0 and u < 1.1:
				_tyres(c, float(r["rot"]))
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
					_smoke(fight, float(c["x"]), float(c["y"]), 1)
				return
			var b: PongBall = _shot(fight, r, 1.0, 40.0 + float(fight.rng.next_int(60)), -1)
			var q: PongBall = fight.make_ball(b.x, b.y, b.vx * 0.72, 50.0 + float(fight.rng.next_int(80)))
			if fight.balls.size() < 2 and not fight.ball_hidden(): # never a third ball, with the trick of another AI
				fight.balls.append(q)
			_wreck(fight, c, float(r["rot"]))
			_wreck(fight, o, PI if float(o["y"]) > 146.0 else 0.0)

func _fling(fight: OverdriveFight, y: float) -> void:
	var up: float = -1.0 if y < 146.0 else 1.0 # by the nearest side, never in front of the ball
	flung = {"x": CAT_X, "y": y, "vx": -120.0, "vy": up * 210.0, "rot": 0.0, "spin": -up * 15.0, "t": 0.0}
	fight.emit_bang(CAT_X, y, "#ff9a3d", 2)
	_smoke(fight, CAT_X, y, 12, "#ffd9a0", 130.0)
	fight.emit_sfx("crush")
	fight.emit_word("PLUS QUE 8 VIES.", "#ff9a3d", 3.0, 90.0)
	fight.shake = maxf(fight.shake, 0.55)

func always(_fight: OverdriveFight, dt: float) -> void:
	if flung.is_empty():
		return
	flung["t"] = float(flung["t"]) + dt
	flung["x"] = float(flung["x"]) + float(flung["vx"]) * dt
	flung["y"] = float(flung["y"]) + float(flung["vy"]) * dt
	flung["rot"] = float(flung["rot"]) + float(flung["spin"]) * dt
	if absf(float(flung["y"]) - 146.0) > 135.0:
		flung = {}

func draw_always(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if flung.is_empty():
		return
	var g: Canvas2D = renderer.canvas
	var grow: float = 1.2 + 0.9 * sin(minf(1.0, float(flung["t"]) / 0.5) * PI) # he comes up towards the player, then falls
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	g.translateXY(float(flung["x"]), float(flung["y"]))
	g.rotateRad(float(flung["rot"]))
	g.scaleXY(grow, grow)
	_kitty(renderer.gfx, 0.0, 0.0, now * 3.0)
	g.restore()

func step(fight: OverdriveFight, dt: float) -> void:
	back_t -= dt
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
				_smoke(fight, float(q["x"]), float(q["y"]), 1, "#ff9a3d" if fight.extra_rng.next() < 0.4 else "#6d6a75")
		else:
			q["x"] = float(q["x"]) - (-sin(float(q["rot"]))) * 190.0 * dt
			q["y"] = float(q["y"]) - cos(float(q["rot"])) * 190.0 * dt
		if float(q["t"]) > 0.0:
			kept_husks.append(q)
	husks = kept_husks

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
				_wreck(fight, c, 0.0 if float(c["v"]) > 0.0 else PI)
				fight.emit_word("TAXI DETRUIT !", ArcadeGfx.P["ok"], 3.0, 110.0)
				fight.feat("m-ernie")
				continue
			var pool: Array[int] = []
			for si in range(SCENES.size()):
				if si != last_scene:
					pool.append(si)
			var is_bonus: bool = force_scene == 7 or (force_scene < 0 and fight.extra_rng.next() < WEDDING)
			var sc_idx: int = 0 if is_bonus else (clampi(force_scene, 0, SCENES.size() - 1) if force_scene >= 0 else pool[fight.rng.next_int(pool.size())])
			last_scene = sc_idx
			var two: Array = SCENES[sc_idx]["two"]
			var sd: int = force_side if force_side >= 0 else fight.rng.next_int(2)
			var end_kind: String = "marry" if is_bonus else str(two[sd])
			var others: Array[Dictionary] = []
			for o in cabs:
				if o != c:
					others.append(o)
			fight.balls.remove_at(hit_idx)
			let_go(b)
			c["y"] = clampf(float(c["y"]), 86.0, 210.0)
			for o in others:
				if not (float(o["ko"]) > 0.0) and float(o["y"]) > 50.0 and float(o["y"]) < 242.0:
					fight.emit_bang(float(o["x"]), float(o["y"]), "#ffd34d", 1)
			var other_cab: Dictionary = others[fight.rng.next_int(others.size())] if not others.is_empty() else c
			ride = {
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
				"oy": 78.0 if float(c["y"]) > 146.0 else 212.0,
				"cat_y": float(c["y"]),
			}
			fight.emit_bang(float(c["x"]), float(c["y"]), "#ffd34d", 2)
			fight.emit_sfx("alarm")
			break

	if ride.is_empty():
		return
	fight.active_cheats["ernie"] = maxf(float(fight.active_cheats.get("ernie", 0.0)), 0.3)
	fight.active = maxf(fight.active, 0.3)
	ride["age"] = float(ride["age"]) + dt
	back_t = 0.4
	var rc: Dictionary = ride["c"]
	if not bool(ride["go"]):
		ride["cat_y"] = float(ride["y0"]) + sin(float(ride["age"]) * 2.5) * 7.0 # he strolls, then he sees the taxi
		if float(ride["age"]) < 0.3:
			_tyres(rc, float(ride["rot"]))
			if fight.extra_rng.next() < dt * 60.0:
				_smoke(fight, float(rc["x"]) + 8.0, float(rc["y"]), 1)
		_turn_to(ride, NOSE, dt, 9.0)
		var rt: float = float(ride["t"])
		if bool(ride["bonus"]) and rt > LANDS and rt - dt <= LANDS:
			fight.emit_sfx("crush")
			fight.shake = maxf(fight.shake, 0.45)
			var sy: float = 96.0 if float(rc["y"]) > 146.0 else 200.0
			_smoke(fight, 60.0, sy, 8, "#cfd4e6", 70.0)
			_smoke(fight, 200.0, sy, 8, "#cfd4e6", 70.0)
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
		return
	ride["u"] = float(ride["u"]) + dt
	_run_ride(fight, ride, rc, dt)
	if ride.is_empty(): # Intentional (owner): they swallow one ball, then they all leave
		cabs.clear()
		if fight.active_cheats.has("ernie"):
			fight.active_cheats["ernie"] = minf(float(fight.active_cheats["ernie"]), 0.6)

static func _lit_choice(r: Dictionary) -> int:
	var rt: float = float(r["t"])
	if rt < 0.5:
		return int(r["side"])
	return int(floor(sqrt(maxf(0.0, rt - 0.5)) * 7.0)) % 2

static func _box2(g: Canvas2D, x: float, y: float, w: float, h: float, rad: float, c: String) -> void:
	g.set_fill(c)
	g.begin_path()
	g.round_rect(x, y, w, h, rad)
	g.fill()

static func _kitty(gfx: ArcadeGfx, x: float, y: float, now: float) -> void:
	for pass_spec in [[1.0, true], [0.0, false]]:
		var d: float = pass_spec[0]
		var dark: bool = pass_spec[1]
		for j in range(CAT_SPRITE.size()):
			var line: String = CAT_SPRITE[j]
			for i in range(line.length()):
				var ch: String = line[i]
				if ch != ".":
					var bob: float = sin(now * 14.0 + float(i)) * 0.8 if j > 5 else 0.0
					var col: String = "#0a0c18" if dark else ("#3dffb0" if ch == "o" else "#ff9a3d")
					gfx.rect(x - 13.0 + float(i) * 2.4 + d, y - 9.0 + float(j) * 2.4 + d + bob, 2.6, 2.6, col)

static func _heart(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, k: float, a: float = 1.0) -> void:
	g.global_alpha = a
	for m in [-1.0, 1.0]:
		gfx.oval(x + m * 2.2 * k, y, 2.7 * k, 2.7 * k, 0.0, "#ff5a8a")
	g.set_fill("#ff5a8a")
	g.begin_path()
	g.move_to(x - 4.6 * k, y + 1.2 * k)
	g.line_to(x + 4.6 * k, y + 1.2 * k)
	g.line_to(x, y + 6.4 * k)
	g.fill()
	gfx.oval(x - 2.6 * k, y - 0.9 * k, 0.8 * k, 0.8 * k, 0.0, "#ffffff")
	g.global_alpha = 1.0

static func _cab(gfx: ArcadeGfx, g: Canvas2D, x: float, y: float, rot: float, now: float, opts: Dictionary = {}) -> void:
	var a: float = float(opts.get("a", 1.0))
	if a <= 0.0:
		return
	var k: float = float(opts.get("k", 1.0))
	var hot: bool = bool(opts.get("hot", false))
	var burn: bool = bool(opts.get("burn", false))
	var has_ball: bool = bool(opts.get("ball", false))
	var is_stop: bool = bool(opts.get("stop", false))
	var has_look: bool = opts.has("look")
	var look: float = float(opts.get("look", 0.0))
	g.save()
	g.translateXY(x, y)
	g.rotateRad(rot)
	g.scaleXY(k, k)
	if not burn:
		gfx.light(func() -> void:
			var beam_y: float = 70.0 if hot else 46.0
			for m in [-5.0, 5.0]:
				g.global_alpha = a * (0.34 if hot else 0.17)
				g.set_fill("#ffd9a0" if hot else "#fff2b0")
				g.begin_path()
				g.move_to(m - 2.0, 14.0)
				g.line_to(m + 2.0, 14.0)
				g.line_to(m * 2.2 + 7.0, beam_y)
				g.line_to(m * 2.2 - 7.0, beam_y)
				g.fill()
		)
	g.global_alpha = a * 0.45
	_box2(g, -9.0, -14.0, 20.0, 31.0, 6.0, "#000000")
	g.global_alpha = a
	for wh in [[-9.5, -11.0], [6.5, -11.0], [-9.5, 5.0], [6.5, 5.0]]:
		_box2(g, wh[0], wh[1], 3.0, 7.0, 1.0, "#07080f")
	var bcols: Array = ["#4a4038", "#2b2624", "#191616"] if burn else ["#ffe27a", "#ffc928", "#d99a0c"]
	_box2(g, -8.5, -15.0, 17.0, 30.0, 5.0, bcols[2])
	_box2(g, -8.0, -15.0, 16.0, 29.0, 5.0, bcols[1])
	_box2(g, -6.5, 5.0, 13.0, 8.0, 3.0, bcols[0])
	if not burn:
		for i in range(6):
			for m in [-8.0, 6.0]:
				gfx.rect(m + float(i % 2), -7.0 + float(i * 2), 1.0, 2.0, "#0a0c18")
	_box2(g, -6.5, 0.0, 13.0, 7.0, 2.5, "#0c1226")
	_box2(g, -5.5, -13.0, 11.0, 3.5, 1.5, "#0c1226")
	_box2(g, -6.0, -9.0, 12.0, 9.5, 2.5, bcols[0])
	for m in [-1.0, 1.0]:
		_box2(g, m * 5.5 - 1.7, 12.6, 3.4, 2.0, 1.0, "#3a3532" if burn else "#ffffff")
		_box2(g, m * 5.5 - 1.7, -15.4, 3.4, 1.8, 0.8, "#3a1512" if burn else ("#ff2f4f" if is_stop else "#a3182c"))
	if not burn:
		if not has_look:
			for m in [-3.0, 3.0]:
				_box2(g, m - 1.4, 2.6, 2.8, 1.4, 0.6, "#5fe0ff")
		else:
			var shut: bool = fposmod(now, 1.7) < 0.09
			for m in [-3.1, 3.1]:
				_box2(g, m - 2.4, 3.2 if shut else 1.0, 4.8, 0.8 if shut else 5.0, 1.6, "#ff5a6e" if hot else "#dff6ff")
				if not shut:
					gfx.oval(m + look * 1.2, 3.9, 1.2, 1.5, 0.0, "#0a0c18")
	if has_ball:
		gfx.oval(0.0, -4.5, 5.4, 5.4, 0.0, "#0c1226")
		gfx.oval(0.0, -4.5, 4.2, 4.2, 0.0, "#ff7a3d" if hot else ArcadeGfx.N["cy"])
		gfx.oval(0.0, -4.5, 3.0, 3.0, 0.0, "#ffffff")
	elif not burn:
		gfx.oval(0.0, -4.5, 3.0, 3.0, 0.0, "#27304f")
		var q: float = now * 9.0
		gfx.oval(cos(q) * 1.6, -4.5 + sin(q) * 1.6, 1.0, 1.0, 0.0, "#5fe0ff")
	g.restore()
	g.global_alpha = 1.0

func _draw_scene_prop(gfx: ArcadeGfx, g: Canvas2D, sc: int, x: float, y: float, now: float) -> void:
	match sc:
		0:
			for i in range(6):
				var u: float = fposmod(now * 0.9 + float(i) / 6.0, 1.0)
				g.global_alpha = 0.55 * (1.0 - u)
				gfx.stamp(x + 20.0 + u * 26.0, y - 6.0 + sin(float(i * 9)) * 8.0 - u * 10.0, 2.0 + u * 5.0, "#8f96ad")
			g.global_alpha = 1.0
		2:
			gfx.rect(x - 24.0, y + 18.0, 48.0, 6.0, "#0a0c18")
			gfx.rect(x - 23.0, y + 19.0, 46.0 * minf(0.99, fposmod(now, 2.4) / 1.6), 4.0, ArcadeGfx.P["ok"])
		4:
			for pud in [[70.0, 9.0, 26.0], [112.0, -14.0, 34.0], [165.0, 6.0, 30.0], [206.0, -13.0, 22.0]]:
				g.global_alpha = 0.6
				gfx.oval(pud[0], y + pud[1], pud[2] * 0.5, 5.0, 0.0, "#2f7fd6")
				g.global_alpha = 0.5 + sin(now * 5.0 + pud[0]) * 0.3
				gfx.rect(pud[0] - pud[2] * 0.25, y + pud[1] - 2.0, pud[2] / 3.0, 1.0, "#d6f8ff")
			g.global_alpha = 1.0
		5:
			if fposmod(now * 3.0, 2.0) < 1.4:
				gfx.mid("PLUS VITE !", x + 8.0, y + 34.0, "#ff7a3d")
		6:
			g.save()
			g.translateXY(76.0, y)
			g.rotateRad(sin(now * 2.3) * 3.0)
			gfx.rect(-9.0, -2.0, 14.0, 4.0, ArcadeGfx.P["ok"])
			for q in range(6):
				gfx.rect(5.0 + float(q), -6.0 + float(q), 1.0, 12.0 - float(q * 2), ArcadeGfx.P["ok"])
			g.restore()
			gfx.mid("?", 52.0, y - 5.0, "#ffffff", 2.0)

func _draw_track(fight: OverdriveFight, gfx: ArcadeGfx, g: Canvas2D, r: Dictionary, now: float) -> void:
	var x0: float = float(r["x0"])
	var y0: float = float(r["y0"])
	var k: float = clampf(float(r["age"]) * 4.0, 0.0, 1.0)
	var left_x: float = x0 - (x0 - 30.0) * k
	var is_go: bool = bool(r["go"])
	var end_kind: String = str(r["end"]) if (is_go or (bool(r["bonus"]) and float(r["t"]) < LANDS)) else str(r["two"][_lit_choice(r)])
	var col: String = "#ff4f5e" if (is_go or float(r["t"]) < 0.5) else "#ffd34d"
	g.global_alpha = 0.72
	gfx.rect(left_x, y0 - 25.0, x0 - left_x, 50.0, "#10131f")
	g.global_alpha = 1.0
	for cy in [y0 - 29.0, y0 + 25.0]:
		gfx.rect(left_x, cy, x0 - left_x, 4.0, "#0a0c18")
		g.set_fill("#ffc928")
		var cx: float = left_x
		while cx < x0 - 8.0:
			g.begin_path()
			g.move_to(cx + 3.0, cy)
			g.line_to(cx + 8.0, cy)
			g.line_to(cx + 5.0, cy + 4.0)
			g.line_to(cx, cy + 4.0)
			g.fill()
			cx += 9.0
	var dx_dash: float = x0 - 34.0
	while dx_dash > left_x + 8.0:
		gfx.rect(dx_dash, y0 - 1.0, 9.0, 2.0, "#6f7690")
		dx_dash -= 18.0
	var mark_i: int = 1
	while x0 - float(mark_i * 40) > left_x + 6.0:
		var mx: float = x0 - float(mark_i * 40)
		gfx.rect(mx, y0 + 17.0, 1.0, 7.0, "#9aa3c4")
		gfx.mid(str(mark_i * 10), mx, y0 + 10.0, "#6f7690")
		mark_i += 1
	gfx.draw_text("ZONE DE TEST", 40.0, y0 - 21.0, "#ffd34d")
	if k < 1.0:
		return
	if not is_go:
		_draw_scene_prop(gfx, g, int(r["scene"]), x0, y0, now)
	var q_rad: float = 9.0 + sin(now * 8.0)
	var hole: float = float(r["goal"]) if r.has("goal") else (76.0 if fight.me > 146.0 else 216.0) # where it will try to score
	g.save()
	g.translateXY(18.0, hole if end_kind == "turbo" else fight.me)
	g.rotateRad(now * 1.5)
	for i in range(4):
		g.set_fill("#ffd34d" if i % 2 != 0 else "#0a0c18")
		g.begin_path()
		g.move_to(0.0, 0.0)
		g.arc(0.0, 0.0, q_rad, float(i) * NOSE, float(i + 1) * NOSE)
		g.fill()
	g.restore()
	var rd: float = float(r["d"])
	if end_kind == "cat" or (int(r["scene"]) == 1 and not bool(r.get("struck", false))):
		_kitty(gfx, CAT_X, float(r["cat_y"]), now * (3.0 if is_go else 1.0))
	if end_kind == "wall":
		var wx: float = -16.0
		while wx < 16.0:
			gfx.rect(x0 + wx, 238.0 if rd > 0.0 else 48.0, 7.0, 6.0, "#c2503a")
			wx += 8.0
	if end_kind == "crash" and not is_go:
		_cab(gfx, g, float(r["ox"]), float(r["oy"]), PI if float(r["oy"]) > 146.0 else 0.0, now, {"a": 0.45 + sin(now * 6.0) * 0.2, "k": 1.2})
	if is_go or end_kind == "marry":
		return
	if end_kind == "update":
		gfx.mid("99 %", x0 - 60.0, y0 - 12.0, col, 2.0)
		return
	var pts: Array[Vector2] = []
	match end_kind:
		"wall":
			pts = [Vector2(x0, y0), Vector2(x0, 232.0 if rd > 0.0 else 60.0), Vector2(40.0, y0 - rd * 10.0)]
		"turbo":
			pts = [Vector2(x0, y0), Vector2(20.0, hole)]
		"brake":
			pts = [Vector2(x0, y0), Vector2(158.0, y0), Vector2(34.0, y0 + 14.0)]
		"cat":
			pts = [Vector2(x0, y0), Vector2(172.0, y0), Vector2(146.0, y0 + (-84.0 if y0 > 146.0 else 84.0))]
		"crash":
			pts = [Vector2(x0, y0), Vector2(float(r["ox"]), float(r["oy"]))]
		"drift":
			for i in range(15):
				pts.append(Vector2(x0 - 40.0 - float(i * 2) + cos(float(i) * 0.9) * 20.0, y0 + sin(float(i) * 0.9 * rd) * 20.0))
	if pts.size() < 2:
		return
	g.save()
	g.set_stroke(col)
	for pass_w in [[9.0, 0.13], [2.0, 0.4]]:
		g.global_alpha = pass_w[1]
		g.line_width = pass_w[0]
		g.begin_path()
		for i in range(pts.size()):
			if i == 0:
				g.move_to(pts[i].x, pts[i].y)
			else:
				g.line_to(pts[i].x, pts[i].y)
		g.stroke()
	g.global_alpha = 1.0
	g.line_width = 2.0
	var o: float = fposmod(now * 46.0, 17.0)
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var dv: Vector2 = pts[i] - a
		var seg_n: float = maxf(1.0, dv.length())
		var ang: float = atan2(dv.y, dv.x)
		while o < seg_n:
			g.save()
			g.translateXY(a.x + dv.x * o / seg_n, a.y + dv.y * o / seg_n)
			g.rotateRad(ang)
			g.begin_path()
			g.move_to(-3.0, -4.0)
			g.line_to(1.0, 0.0)
			g.line_to(-3.0, 4.0)
			g.stroke()
			g.restore()
			o += 17.0
		o -= seg_n
	if end_kind != "crash":
		var ep: Vector2 = pts[pts.size() - 1]
		var z: float = fposmod(now * 1.6, 1.0)
		g.global_alpha = 1.0 - z
		g.begin_path()
		g.arc(ep.x, ep.y, 3.0 + z * 9.0, 0.0, 6.2832)
		g.stroke()
		g.global_alpha = 1.0
		gfx.oval(ep.x, ep.y, 2.5, 2.5, 0.0, col)
	g.restore()

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if ride.is_empty() and not cabs.is_empty():
		renderer.tell("UN SMASH LE DETRUIT RAREMENT", "#ffd34d")
	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	if not ride.is_empty():
		_draw_track(fight, gfx, g, ride, now)
	for q in skid:
		g.save()
		g.translateXY(float(q["x"]), float(q["y"]))
		g.rotateRad(float(q["rot"]))
		g.global_alpha = minf(0.5, float(q["t"]) * 0.5)
		for m in [-7.0, 5.0]:
			gfx.rect(m, -3.0, 2.5, 6.0, "#000000")
		g.restore()
	g.global_alpha = 1.0
	for q in husks:
		var is_b: bool = bool(q["burn"])
		_cab(gfx, g, float(q["x"]), float(q["y"]), float(q["rot"]), now, {"a": clampf(float(q["t"]) * 2.2, 0.0, 1.0), "k": 1.15 if is_b else 1.25, "burn": is_b})
	var has_r: bool = not ride.is_empty()
	for c in cabs:
		if has_r and ride["c"] == c:
			var is_go: bool = bool(ride["go"])
			var hot: bool = is_go or float(ride["t"]) < 0.5
			var z: float = 1.0 + clampf(float(ride["age"]) * 3.0, 0.0, 1.0) * 0.35
			var jitter: float = sin(now * 60.0) * 0.9 if (hot and not is_go) else 0.0
			_cab(gfx, g, float(c["x"]) + jitter, float(c["y"]), float(ride["rot"]), now, {
				"k": z, "hot": hot, "ball": true,
				"look": clampf((fight.me - float(c["y"])) / 45.0, -1.0, 1.0),
				"stop": (not is_go) or (str(ride["end"]) == "brake" and float(c["x"]) < 175.0),
			})
			if not is_go and float(ride["age"]) > 0.35 and not (bool(ride["bonus"]) and float(ride["t"]) < LANDS):
				var dots: String = ".".repeat(1 + int(floor(now * 4.0)) % 3)
				gfx.mid("!" if hot else "HMM" + dots, float(c["x"]) + 4.0, float(c["y"]) - (40.0 if hot else 34.0), "#ff4f5e" if hot else "#ffffff", 2.0 if hot else 1.0)
			continue
		if has_r and bool(ride["go"]) and str(ride["end"]) == "crash" and ride["o"] == c:
			_cab(gfx, g, float(c["x"]), float(c["y"]), PI if float(c["y"]) > 146.0 else 0.0, now, {"a": clampf(float(ride["u"]) * 8.0, 0.0, 1.0), "k": 1.2})
			continue
		if float(c["ko"]) > 0.0:
			continue
		var a: float = (1.0 - float(ride["age"]) * 5.0) if has_r else (-float(c["ko"]) / 0.35 if float(c["ko"]) > -0.35 else 1.0 - clampf(back_t / 0.4, 0.0, 1.0))
		_cab(gfx, g, float(c["x"]), float(c["y"]), 0.0 if float(c["v"]) > 0.0 else PI, now, {"a": clampf(a, 0.0, 1.0)})
	if has_r and bool(ride["bonus"]) and (bool(ride["go"]) or float(ride["t"]) < LANDS):
		var rc: Dictionary = ride["c"]
		var hx: float = float(rc["x"])
		var hy: float = float(rc["y"])
		_heart(gfx, g, hx, hy - 34.0, 1.5 + sin(now * 7.0) * 0.25)
		if bool(ride["go"]):
			for i in range(5):
				var u: float = fposmod(now * 0.7 + float(i) / 5.0, 1.0)
				_heart(gfx, g, hx + sin(float(i * 7) + u * 5.0) * 16.0, hy - 20.0 - u * 44.0, 0.8, 1.0 - u)
	for q in dust:
		g.global_alpha = minf(0.4, float(q["t"]) * 0.6)
		gfx.oval(float(q["x"]), float(q["y"]), float(q["r"]), float(q["r"]), 0.0, str(q["c"]))
	g.global_alpha = 1.0
	if has_r and not bool(ride["go"]):
		var rt: float = float(ride["t"])
		var sure: bool = rt < 0.5
		var at_idx: int = _lit_choice(ride)
		var rc: Dictionary = ride["c"]
		var box_y: float = 68.0 if float(rc["y"]) > 146.0 else 172.0
		g.global_alpha = 0.9
		gfx.rect(24.0, box_y, 212.0, 32.0, "#0a0c18")
		g.global_alpha = 1.0
		for by in [box_y, box_y + 31.0]:
			gfx.rect(24.0, by, 212.0, 1.0, "#ffd34d")
		var is_b8: bool = bool(ride["bonus"]) and rt < LANDS
		var sc_i: int = int(ride["scene"])
		var head: String = "DECISION PRISE" if sure else ("DILEMME %d / 7 : %s" % [8 if is_b8 else sc_i + 1, "???" if is_b8 else str(SCENES[sc_i]["t"])])
		gfx.mid(head, 130.0, box_y + 4.0, "#ff4f5e" if sure else "#ffd34d")
		for k_i in range(2):
			var q_sel: bool = k_i == at_idx
			gfx.rect(28.0 + float(k_i) * 103.0, box_y + 14.0, 101.0, 13.0, ("#ff2f4f" if sure else "#ffd34d") if q_sel else "#1a2340")
			var rname: String = str(RIDE_INFO[str(ride["two"][k_i])]["n"])
			gfx.mid(rname, 78.5 + float(k_i) * 103.0, box_y + 18.0, "#0a0c18" if (q_sel and not sure) else ("#ffffff" if q_sel else ArcadeGfx.P["muted"]))
		if bool(ride["bonus"]) and rt < LANDS + 0.45:
			var u: float = clampf((LANDS + 0.45 - rt) / 0.45, 0.0, 1.0)
			var fy: float = 30.0 + (box_y + 13.0 - 30.0) * u * u
			g.save()
			g.translateXY(130.0, fy + 8.0)
			g.rotateRad((1.0 - u) * 0.5 - 0.035)
			gfx.rect(-105.0, -8.0, 210.0, 17.0, "#0a0c18")
			gfx.rect(-103.0, -7.0, 206.0, 15.0, "#ff2f4f" if sure else "#ff8ab0")
			gfx.mid(str(RIDE_INFO["marry"]["n"]), 0.0, -3.0, "#ffffff" if sure else "#0a0c18")
			g.restore()
	elif has_r and str(ride["end"]) == "update":
		var rc: Dictionary = ride["c"]
		var ux: float = float(rc["x"])
		var uy: float = float(rc["y"])
		gfx.rect(ux - 32.0, uy - 40.0, 64.0, 16.0, "#0a0c18")
		gfx.mid("MISE A JOUR : 99 %", ux, uy - 37.0, "#ffffff")
		gfx.rect(ux - 28.0, uy - 29.0, 56.0, 3.0, "#1a2340")
		gfx.rect(ux - 28.0, uy - 29.0, 54.0 if fposmod(now * 6.0, 2.0) < 1.0 else 55.0, 3.0, ArcadeGfx.P["ok"])
	g.restore()
