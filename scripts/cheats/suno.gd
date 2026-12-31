class_name SunoCheat
extends BossCheat

# Direct port of MORE.suno (JE GENERE, TU RENVOIES) from reference-2/maquette-arcade/modeles.js:431-533.
# 150 PV rhythm boss: 8 shot kinds (mel, gli, bat, syn, acc, gam, reb, squ), heat versions 0..4,
# double/triple balls, 2 PV max per shot, 6 clean shots stun, mid-fight song swap across 10 TUBES.
# Facade module owning BossCheat contract, real-time note/ball judging, and tube cache;
# pattern generation and Canvas2D rendering live under scripts/cheats/suno/.

const Patterns = preload("res://scripts/cheats/suno/suno_patterns.gd")
const Renderer = preload("res://scripts/cheats/suno/suno_renderer.gd")

const KINDS: Dictionary = Patterns.KINDS
const KIND_KEYS: Array[String] = Patterns.KIND_KEYS

static var _tubes: Dictionary = {}

var daw: Dictionary = {}
var mix: Array[String] = []
var force: String = "" # optional forced shot kind for tests
var allow_swap: bool = true


static func _ensure_tubes() -> void:
	if not _tubes.is_empty():
		return
	for path in ["res://assets/data/suno_tubes.json", "res://assets/data/suno_songs.json"]: # public build only ships the second file
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			_tubes.merge(parsed)


static func get_tubes() -> Dictionary:
	_ensure_tubes()
	return _tubes


func id() -> String:
	return "suno"


func display_name() -> String:
	return "JE GENERE, TU RENVOIES"


func intro_line() -> String:
	return "DONNE-MOI UN PROMPT. J'EN FAIS UN TUBE."


func boss_title() -> String:
	return "COMPOSITEUR SANS OREILLES"


func hack_line() -> String:
	return "+ PISTE12.GENERE()"


func has_daw() -> bool:
	return not daw.is_empty()


static func row_y(r: int) -> float:
	return Patterns.row_y(r)


static func y_row(y: float) -> int:
	return Patterns.y_row(y)


static func fold_y(y: float, vy: float, t: float) -> float:
	return Patterns.fold_y(y, vy, t)


func heat() -> int:
	return int(daw.get("heat", 0))


func tol(s: OverdriveFight) -> float:
	return Patterns.tol(s, heat())


func pace(s: OverdriveFight) -> float:
	return Patterns.pace(s, heat())


func clock_time(s: OverdriveFight) -> float:
	return s.song_clock(daw, str(daw.get("key", "")), float(daw.get("G", 0.0)) + float(daw.get("from", 0.0)))


func _back(s: OverdriveFight, d: Dictionary, b: PongBall) -> void:
	for n in d["L"]:
		if n["got"] == null:
			_judge(s, d, n, false)
	var total: int = int(d["good"]) + int(d["bad"])
	if total <= 0:
		return
	if int(d["bad"]) > 0:
		d["clean"] = 0
		# Intentional (Saya): a miss never lowers difficulty; nobody wins by losing on purpose.
		d["mad"] = true
		b.vx = clampf(s.pace() * 0.75, 200.0, 360.0)
		b.fire = 0
		b.miss = 0.0
		b.has_miss = true
		s.emit_word("FRAPPE NULLE !", "#ff3b4f", 3.0, 96.0)
	else:
		d["clean"] = int(d["clean"]) + 1
		if int(d["heat"]) < 4:
			d["heat"] = int(d["heat"]) + 1
			s.emit_word("VERSION %d GENEREE" % (int(d["heat"]) + 1), "#ff8a3d", 3.0, 132.0)
			s.emit_sfx("zap")
		b.vx = minf(780.0, maxf(b.vx, s.pace()) * 1.2)
		b.fire = 1
		s.emit_sfx("whoosh")
		if int(d["clean"]) % 6 == 0:
			s.lag = 0.95
			b.miss = 0.0
			b.has_miss = true
			s.emit_word("IL EST SONNE !", ArcadeGfx.P["sun"], 4.0, 96.0)
			s.emit_sfx("crush")
		else:
			b.miss = 8.0
			b.has_miss = true
			s.emit_word("FRAPPE PARFAITE !", ArcadeGfx.P["ok"], 3.0, 96.0)
			s.feat("m-suno")
	d["good"] = 0
	d["bad"] = 0


func _judge(s: OverdriveFight, d: Dictionary, n: Dictionary, ok: bool) -> void:
	n["got"] = ok
	var ny: float = Patterns.glide_y(n, float(n["T1"])) if n.has("ticks") else float(n["y"])
	if ok:
		d["good"] = int(d["good"]) + 1
		s.hit[0] = 0.1
		var note_row: int = int(n["row"]) if n.has("row") else y_row(ny)
		s.emit_sfx("note", note_row)
		d["pops"].append({"y": ny, "t": 0.0, "ok": true})
		if bool(n.get("drum", false)):
			s.emit_sfx("hit", 4)
			s.emit_bang(24.0, ny, ArcadeGfx.P["sun"], 2)
		if int(n.get("pv", 1)) != 0 and (n.has("T1") or int(d["good"]) < 3):
			d["shots"].append({"x": 26.0, "y": ny, "pv": 2 if n.has("T1") else 1})
	else:
		d["bad"] = int(d["bad"]) + 1
		s.emit_sfx("couac")
		d["pops"].append({"y": ny, "t": 0.0, "ok": false})
		if int(d["bad"]) == 1 and s.score[0] > 0:
			var pv: int = mini(s.score[0], 1)
			s.score[0] -= pv
			s.emit_word("+%d PV" % pv, "#ff3b4f", 2.0, 66.0)


func start(s: OverdriveFight) -> void:
	_ensure_tubes()
	s.active_cheats["suno"] = 7.0


func step(s: OverdriveFight, _dt: float) -> void:
	if not daw.is_empty():
		return
	_ensure_tubes()
	var key: String = s.song_name if (_tubes.has(s.song_name) and MusicBank.LOOPS.has(s.song_name)) else MusicBank.SUNO_TUBES[s.rng.next_int(MusicBank.SUNO_TUBES.size())]
	daw = Patterns.open_daw(s, _tubes, key, 0.0)
	s.emit_sfx("zap")


func always(s: OverdriveFight, dt: float) -> void:
	if daw.is_empty():
		return
	var d: Dictionary = daw
	d["t"] = float(d["t"]) + dt
	d["told"] = float(d.get("told", 9.0)) + dt
	var c: float = clock_time(s)
	var has_last: bool = bool(d["has_last"])
	var last_c: float = float(d["last"])
	var cut: bool = has_last and not bool(d["fresh"]) and (c < last_c - 0.3 or c > last_c + 0.3)
	s.active_cheats["suno"] = maxf(float(s.active_cheats.get("suno", 0.0)), 0.3)
	s.gift = {}
	s.wait = 2.0
	if not has_last or bool(d["fresh"]) or c < last_c - 0.3 or c > last_c + 5.0:
		d["bg"] = []
		d["to"] = maxf(0.0, (c - float(d["G"])) / float(d["B"]))
	if cut:
		d["L"] = []
		d["bump"] = []
		d["end"] = {}
		d["good"] = 0
		d["bad"] = 0
		for b in s.balls:
			b.meta.erase("suno_song")
	d["fresh"] = false
	d["last"] = c
	d["has_last"] = true
	Patterns.write_bg(d, c)
	for q in d["bump"]:
		q["t"] = float(q["t"]) + dt
		if float(q["hit"]) > 0.0:
			q["hit"] = maxf(0.01, float(q["hit"]) - dt * 3.0)
	var kept_pops: Array = []
	for p in d["pops"]:
		p["t"] = float(p["t"]) + dt
		if float(p["t"]) < 0.4:
			kept_pops.append(p)
	d["pops"] = kept_pops
	var bg: Array = d["bg"]
	while not bg.is_empty() and float(bg[0]["T"]) < c - 2.6:
		bg.pop_front()
	var at_tol: float = tol(s)
	for n in d["L"]:
		if n["got"] != null:
			continue
		if n.has("ticks"):
			var hit_cnt: int = 0
			for h in n["ticks"]:
				if h["got"] == null and c >= float(h["T"]):
					var ok_h: bool = absf(s.me - Patterns.glide_y(n, float(h["T"]))) <= s.half(0) + 3.0
					h["got"] = ok_h
					if ok_h:
						s.hit[0] = 0.05
						s.emit_sfx("note", y_row(Patterns.glide_y(n, float(h["T"]))))
				if h["got"] == true:
					hit_cnt += 1
			if c >= float(n["T1"]):
				_judge(s, d, n, hit_cnt >= 6)
			continue
		var nT: float = float(n["T"])
		var on_pad: bool = absf(s.me - float(n["y"])) <= at_tol
		if bool(n.get("drum", false)):
			if absf(nT - c) < 0.25:
				s.cool = minf(s.cool, 0.08)
			if c >= nT - 0.02 and s.strike > 0.0 and on_pad:
				s.strike = 0.0
				s.cool = 0.0
				_judge(s, d, n, true)
			elif c > nT + 0.1:
				_judge(s, d, n, false)
		elif c >= nT - 0.03 and on_pad:
			_judge(s, d, n, true)
		elif c > nT + 0.06:
			_judge(s, d, n, false)
	var kept_shots: Array = []
	for q in d["shots"]:
		q["x"] = float(q["x"]) + dt * 700.0
		if float(q["x"]) >= 372.0:
			var pv: int = int(q["pv"])
			s.score[0] = mini(s.limit(0) - 1, s.score[0] + pv)
			s.emit_word("-%d PV" % pv, ArcadeGfx.P["ok"], 2.0, 66.0)
			s.emit_bang(374.0, float(q["y"]), ArcadeGfx.P["sun"], 1)
			s.hit[1] = 0.12
			s.emit_sfx("point_lose")
		else:
			kept_shots.append(q)
	d["shots"] = kept_shots
	var kept_L: Array = []
	for n in d["L"]:
		var end_t: float = float(n["T1"]) if n.has("T1") else float(n["T"])
		if end_t > c - 0.3:
			kept_L.append(n)
	d["L"] = kept_L
	var dead_balls: Array[PongBall] = []
	for b in s.balls.duplicate():
		if b.vx > 0.0 and bool(b.meta.get("suno_twin", false)):
			b.meta["suno_twin"] = false
			var other_alive: bool = false
			for o in s.balls:
				if o != b and not dead_balls.has(o):
					other_alive = true
					break
			if other_alive:
				dead_balls.append(b)
				s.emit_bang(b.x, b.y, "#ff8a3d", 2)
				continue
		if b.vx > 0.0:
			b.meta.erase("suno_song")
			d["bump"] = []
			d["end"] = {}
			if int(b.meta.get("suno_side", 0)) == -1 and b.x < 60.0:
				_back(s, d, b)
				if allow_swap and float(d["left"]) <= 0.0 and bool(d["ready"]) and _tubes.has(s.song_name):
					b.meta["suno_side"] = 1
					daw = Patterns.swap_song(s, daw, _tubes)
					return
			b.meta["suno_side"] = 1
			continue
		if int(b.meta.get("suno_side", 0)) != -1:
			b.meta["suno_side"] = -1
			if b.x > 335.0 and not b.fresh:
				Patterns.aim_shot(s, d, b, c, mix, force)
		var p_val: Variant = b.meta.get("suno_song", null)
		if not (p_val is Dictionary):
			continue
		var p: Dictionary = p_val
		# If the song jumped or looped far past the shot anchor, let the ball fly freely.
		if c < float(p["c0"]) - 0.05 or float(p["c0"]) < c - 12.0:
			b.meta.erase("suno_song")
			continue
		var u: float = minf(c, float(p["T"])) - float(p["c0"])
		b.x = float(p["x"]) - float(p["v"]) * u
		b.y = fold_y(float(p["y"]), float(p["vy"]), u)
		b.vx = -200.0 if p.has("at") else -float(p["v"])
		var dy_probe: float = fold_y(float(p["y"]), float(p["vy"]), u + 0.004) - b.y
		var sign_y: float = 1.0 if dy_probe >= 0.0 else -1.0
		b.vy = sign_y * minf(330.0, absf(float(p["vy"])))
		if c >= float(p["T"]):
			if p.has("at"):
				Patterns.hop_bounce(s, d, b, heat())
			else:
				b.meta.erase("suno_song")
	for db in dead_balls:
		s.balls.erase(db)
	d["left"] = float(d["left"]) - dt


func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	if daw.is_empty():
		return
	Renderer.draw_post_always(s, r, daw, clock_time(s), now)


func stop(_s: OverdriveFight) -> void:
	pass


func clear(s: OverdriveFight) -> void:
	daw.clear()
	mix.clear()
	for b in s.balls:
		b.meta.erase("suno_song")
		b.meta.erase("suno_side")
		b.meta.erase("suno_twin")
