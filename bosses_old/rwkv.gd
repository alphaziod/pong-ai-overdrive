class_name LegacyRWKVCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:640-656 (rwkv / DEJA VU).

# By level: how many old balls come back after the last one, and how fast the memories play.
const OLDER: Array[int] = [0, 0, 0, 1, 2]
const PLAY: Array[float] = [0.65, 0.8, 0.8, 0.9, 1.0]

const MOST: Array[int] = [1, 1, 2, 3, 3] # crows in the air
const SLACK: float = 0.14
const HAND: float = 600.0 # how fast the player goes from one catch to the next

# Intentional (owner): a crow can also catch the boss's shot in the air and carry it elsewhere, to score. Never the player's shot.
# A goal costs 2, like a smash. By level: how often, how fast it carries the ball, and how much it swerves.
const RAID: Array[float] = [0.3, 0.4, 0.5, 0.6, 0.7]
const CARRY: Array[float] = [330.0, 370.0, 410.0, 440.0, 460.0]
const SWERVE: Array[float] = [26.0, 36.0, 46.0, 54.0, 62.0]
const CATCH_X: float = 238.0
const TIME: float = 0.46 # seconds left to the player, at least

var raid: Dictionary = {} # the crow that dives on the ball: ball, from
var gone: Dictionary = {} # the crow that flies away: x, y, t
var echo: Array[Dictionary] = []
var past: Array = [] # the older ones, the last one first
var caught: Array[Vector2] = [] # what the player has just caught: seconds (below zero), height

func id() -> String:
	return "rwkv"

func start(fight: OverdriveFight) -> void:
	echo.clear()
	past.clear()
	caught.clear()
	raid.clear()
	for b in fight.balls:
		b.meta.erase("rwkv_tape")
		b.meta.erase("rwkv_age")

func stop(fight: OverdriveFight) -> void:
	start(fight)

func clear(fight: OverdriveFight) -> void:
	start(fight)
	gone.clear()
	for b in fight.balls:
		b.meta.erase("rw_crow")

static func _lands(e: Dictionary) -> Vector2:
	var end: Vector3 = e["T"][-1]
	return Vector2((end.z - float(e["t"])) / float(e["k"]), end.y)

# It goes on even if the trick has just ended.
func always(_fight: OverdriveFight, dt: float) -> void:
	if not gone.is_empty():
		gone["t"] = float(gone["t"]) + dt
		if float(gone["t"]) > 0.7:
			gone.clear()
	for b in _fight.balls:
		if not b.meta.has("rw_crow"):
			continue
		if b.vx > 0.0:
			gone = {"x": b.x, "y": b.y, "t": 0.0}
			b.meta.erase("rw_crow")
			_fight.emit_word("LACHE CA !", ArcadeGfx.P["ok"], 3.0, 90.0)
			continue
		LegacyKimiCheat.on_curve(b, b.meta["rw_crow"])

func _hunt(fight: OverdriveFight) -> void:
	if raid.is_empty():
		for b in fight.balls:
			if b.was > 0.0 and b.vx < 0.0 and b.x > 340.0 and b.meta.is_empty() == false and not b.meta.has("rw_seen"):
				b.meta["rw_seen"] = true
				if fight.rng.next() < RAID[fight.level()]:
					raid = {"ball": b, "from": b.x, "up": -1.0 if b.y > 146.0 else 1.0}
					fight.emit_sfx("whoosh")
					return
			elif b.vx > 0.0:
				b.meta.erase("rw_seen")
		return
	var b: PongBall = raid["ball"]
	if not fight.balls.has(b) or b.vx > 0.0 or GRIPS.any(func(k: String) -> bool: return b.meta.has(k) and k in ["ms_cat", "km_bend", "km_moon", "yi_back", "glm_hang", "grok_stuck"]):
		raid.clear() # another trick has it
		return
	if b.x > CATCH_X:
		return
	raid.clear()
	if b.x < 150.0:
		return
	var lv: int = fight.level()
	let_go(b)
	b.vx = -minf(maxf(-b.vx, CARRY[lv]), (b.x - 24.0) / TIME)
	var to: float = aim(fight, 40.0, 70.0, 85.0, 140.0)
	var bend: float = clampf(minf(SWERVE[lv], (1.7 * (b.x - 24.0) - absf(to - b.y)) / PI), 16.0, SWERVE[lv])
	b.meta["rw_crow"] = {"x": b.x, "y": b.y, "to": to, "k": bend * (1.0 if to < b.y else -1.0), "waves": 1.0}
	b.fire = 1 # a goal counts like a smash
	b.was = -1.0
	b.clear_miss()
	fight.shake = maxf(fight.shake, 0.25)
	fight.emit_bang(b.x, b.y, "#8f7bff", 2)
	fight.emit_sfx("laugh")
	fight.emit_word("LE CORBEAU L'A !", "#8f7bff", 3.0, 112.0)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	_hunt(fight)
	for i in range(caught.size() - 1, -1, -1):
		caught[i].x -= dt
		if caught[i].x < -0.6:
			caught.remove_at(i)
	for b in fight.balls:
		if fight.coming(b):
			var age: float = float(b.meta.get("rwkv_age", 0.0)) + dt
			b.meta["rwkv_age"] = age
			var tape: Array = b.meta.get("rwkv_tape", [])
			tape.append(Vector3(b.x, b.y, age))
			b.meta["rwkv_tape"] = tape
			continue
		var t_arr: Array = b.meta.get("rwkv_tape", [])
		b.meta.erase("rwkv_tape")
		b.meta["rwkv_age"] = 0.0
		if not t_arr.is_empty() and t_arr[-1].x <= 60.0:
			caught.append(Vector2(0.0, t_arr[-1].y))
		if t_arr.size() < 8:
			continue
		var first_p: Vector3 = t_arr[0]
		var last_p: Vector3 = t_arr[t_arr.size() - 1]
		if first_p.x < 150.0 or last_p.x > 60.0 or echo.size() >= MOST[lv]:
			continue
		echo.append({
			"T": t_arr,
			"t": 0.0,
			"k": maxf(PLAY[lv], last_p.z / 1.15),
			"x": first_p.x,
			"y": first_p.y,
			"dead": false,
		})
		for i in range(mini(mini(OLDER[lv], past.size()), MOST[lv] - echo.size())):
			var old: Array = past[i]
			var p_first: Vector3 = old[0]
			var p_last: Vector3 = old[old.size() - 1]
			echo.append({
				"T": old,
				"t": -0.55 * float(i + 1),
				"k": maxf(PLAY[lv], p_last.z / 1.15),
				"x": p_first.x,
				"y": p_first.y,
				"dead": false,
			})
		past.push_front(t_arr)
		if past.size() > 2:
			past.resize(2)
		fight.emit_sfx("whoosh")
		fight.emit_word("DEJA VU", "#8f7bff", 3.0, 90.0)

	# Intentional (owner): the crow AND the ball can always be caught. A crow that would come at the wrong moment waits in the air.
	# What he has just caught counts too: his paddle is still over there (1 crow out of 900 came too soon after the ball).
	var busy: Array[Vector2] = caught.duplicate() # what comes to the player: seconds, height
	for b in fight.balls:
		if fight.coming(b):
			var wave: float = fposmod(b.y + b.vy * fight.ball_left(b) - 50.0, 384.0)
			var at_y: float = 50.0 + minf(wave, 384.0 - wave)
			for key in ["rw_crow", "km_bend"]: # on a curve
				if b.meta.has(key):
					at_y = float(b.meta[key]["to"])
			busy.append(Vector2(fight.ball_left(b), at_y))
	echo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _lands(a).x < _lands(b).x)
	var kept: Array[Dictionary] = []
	for e in echo:
		var land: Vector2 = _lands(e)
		var wait: bool = land.x > 0.06 and busy.any(func(o: Vector2) -> bool: return absf(land.x - o.x) < SLACK + maxf(0.0, absf(land.y - o.y) - fight.half(0)) / HAND)
		busy.append(land)
		if not wait:
			e["t"] = float(e["t"]) + dt * float(e["k"])
		var et: float = float(e["t"])
		if et < 0.0:
			kept.append(e)
			continue
		var t_arr: Array = e["T"]
		var chosen_idx: int = t_arr.size() - 1
		for idx in range(t_arr.size()):
			var p: Vector3 = t_arr[idx]
			if p.z >= et:
				chosen_idx = idx
				break
		var q: Vector3 = t_arr[chosen_idx]
		e["x"] = q.x
		e["y"] = q.y
		if chosen_idx < t_arr.size() - 1:
			kept.append(e)
			continue
		caught.append(Vector2(0.0, q.y))
		if absf(q.y - fight.me) < fight.half(0) + 6.0:
			fight.emit_bang(26.0, q.y, "#8f7bff", 3)
			fight.emit_sfx("combo", 2)
			fight.emit_word("BONNE MEMOIRE", ArcadeGfx.P["ok"], 3.0, 90.0)
			fight.feat("m-rwkv")
		else:
			fight.emit_bang(22.0, q.y, ArcadeGfx.P["red"], 3)
			fight.emit_sfx("crush")
			fight.sting("OUBLIE !  -1 PV")
	echo = kept

func draw(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	renderer.tell("IL REJOUE TA BALLE : RETIENS OU ELLE ARRIVE", "#8f7bff")
	var dark: String = "#1a1440"
	var violet: String = "#8f7bff"
	for e in echo:
		var et: float = float(e["t"])
		if not (et > 0.0):
			continue
		var ex: float = float(e["x"])
		var ey: float = float(e["y"])
		var f: float = sin(now * 16.0 + float(e["k"]) * 9.0)
		var x: float = ex + 13.0
		var y: float = ey - 4.0
		var t_arr: Array = e["T"]
		gfx.light(func() -> void:
			for p in t_arr:
				var pt: float = (p as Vector3).z
				if pt < et and pt > et - 0.35:
					g.global_alpha = 0.5 * (1.0 - (et - pt) / 0.35)
					gfx.stamp((p as Vector3).x, (p as Vector3).y, 3.0, violet)
			g.global_alpha = 0.25
			gfx.stamp(ex, ey, 12.0, violet)
		)
		g.global_alpha = 1.0
		_crow(gfx, x, y, f)
		gfx.stamp(ex, ey, 4.0, violet)
		gfx.stamp(ex, ey, 2.0, "#ffffff")
	g.global_alpha = 1.0

static func _crow(gfx: ArcadeGfx, x: float, y: float, f: float) -> void:
	var dark: String = "#1a1440"
	var violet: String = "#8f7bff"
	for pass_spec in [[1.0, violet], [0.0, dark]]:
		var d: float = pass_spec[0]
		var col: String = pass_spec[1]
		for m in [-1.0, 1.0]:
			for i in range(17):
				var h: float = maxf(2.0, 9.0 - absf(float(i) - 5.0) * 0.7)
				var wy: float = y - f * float(i) * 0.75 * (1.0 if i < 9 else 0.8) - 3.0
				gfx.rect(x + m * float(4 + i) * 0.8 - d, wy - d, 1.0 + d * 2.0, h + d * 2.0, col)
		gfx.stamp(x, y, 6.0 + d, col)
		gfx.stamp(x - 7.0, y - 3.0, 4.0 + d, col)
		for i in range(8):
			gfx.rect(x + 5.0 + float(i) - d, y - 1.0 + float(i) * 0.3 - d, 1.0 + d * 2.0, 5.0 - float(i) * 0.2 + d * 2.0, col)
	gfx.rect(x - 9.0, y - 5.0, 2.0, 2.0, "#ff4f5e")

# The crow on the boss's shot: it dives, it carries, it flies away.
func draw_always(_fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	if not raid.is_empty():
		var b: PongBall = raid["ball"]
		var at: Vector2 = renderer.ball_draw_pos(b)
		var u: float = clampf((float(raid["from"]) - at.x) / maxf(1.0, float(raid["from"]) - CATCH_X), 0.0, 1.0)
		var far: float = (1.0 - u) * (1.0 - u)
		_crow(gfx, at.x + 13.0 + far * 26.0, clampf(at.y - 4.0 + float(raid["up"]) * far * 110.0, 54.0, 238.0), sin(now * 26.0))
	for b in _fight.balls:
		if not b.meta.has("rw_crow"):
			continue
		var c: Dictionary = b.meta["rw_crow"]
		g.global_alpha = 0.6
		for i in range(1, 32):
			var u: float = float(i) / 32.0
			var x: float = lerpf(float(c["x"]), 24.0, u)
			if x < b.x - 8.0:
				gfx.rect(x, clampf(LegacyKimiCheat.bend_y(c, u), 50.0, 242.0), 3.0, 1.5, "#8f7bff")
		g.global_alpha = 1.0
		var at: Vector2 = renderer.ball_draw_pos(b)
		_crow(gfx, at.x + 13.0, at.y - 4.0, sin(now * 26.0))
		gfx.stamp(at.x, at.y, 4.0, "#ffd34d")
		gfx.stamp(at.x, at.y, 2.5, "#ffffff")
	if not gone.is_empty():
		var t: float = float(gone["t"])
		g.global_alpha = clampf(1.4 - t * 2.0, 0.0, 1.0)
		_crow(gfx, float(gone["x"]) + 13.0 + t * 90.0, maxf(52.0, float(gone["y"]) - 4.0 - t * 130.0), sin(now * 26.0))
		g.global_alpha = 1.0
