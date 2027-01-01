class_name LegacyLlamaCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:162-177 (llama / CRACHAT).

# By level: seconds between two spits, their speed, and how many at once (there is always room between them).
const EVERY: Array[float] = [1.9, 1.5, 1.2, 0.95, 0.75]
const SPEED: Array[float] = [165.0, 189.0, 217.0, 245.0, 259.0]
const COUNT: Array[int] = [1, 1, 1, 2, 3]
const MAX_VOLLEYS: Array[int] = [2, 2, 2, 3, 3] # owner, 2026-12-27: 2 volleys early, 3 max

var spit: Array[Dictionary] = []
var reload: float = 0.0
var clean: float = 0.0 # one volley costs 1 life point, not one per spit
var mess: Array[Dictionary] = []
var volleys: int = 0

func id() -> String:
	return "llama"

func start(_fight: OverdriveFight) -> void:
	spit.clear()
	reload = 0.25
	volleys = 0
	mess.clear()

func stop(_fight: OverdriveFight) -> void:
	spit.clear()
	mess.clear()

func clear(_fight: OverdriveFight) -> void:
	spit.clear()
	reload = 0.0
	clean = 0.0
	mess.clear()

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
	reload -= dt
	clean -= dt
	if reload <= 0.0 and not fight.stuck and volleys < MAX_VOLLEYS[lv]:
		volleys += 1
		reload = EVERY[lv]
		var v: float = SPEED[lv]
		var t: float = 346.0 / v
		var offsets: Array = ([0.0, -1.6 if fight.me > 146.0 else 1.6] if COUNT[lv] == 2 else [-1.6, 0.0, 1.6]) if COUNT[lv] > 1 else [0.0]
		for m in offsets:
			var target_y: float = clampf(fight.me + m * 34.0, 56.0, 236.0)
			spit.append({
				"x": 370.0,
				"y": fight.them,
				"vx": -v,
				"vy": (target_y - fight.them) / t,
				"r": 6.0,
				"back": false,
			})
		fight.emit_sfx("whoosh")
		fight.emit_word("PTOU !", "#b9d66a", 3.0, 90.0)

	for q in spit:
		q["x"] = float(q["x"]) + float(q["vx"]) * dt
		q["y"] = float(q["y"]) + float(q["vy"]) * dt
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qvx: float = float(q["vx"])
		if qvx < 0.0 and qx < 30.0 and qx > 10.0 and absf(qy - fight.me) < fight.half(0) + 5.0:
			if fight.strike > 0.0:
				q["vx"] = 520.0
				q["vy"] = (fight.them - qy) / 0.67
				q["back"] = true
				fight.emit_bang(qx, qy, "#b9d66a", 3)
				fight.emit_sfx("smash")
				fight.emit_word("RENVOYE !", ArcadeGfx.P["ok"], 4.0, 90.0)
				fight.feat("spit")
			else:
				q["x"] = -99.0
				mess.append({"y": qy - fight.me, "t": 1.6})
				fight.feat("beurk")
				fight.emit_bang(24.0, qy, "#b9d66a", 3)
				fight.emit_sfx("crush")
				if clean <= 0.0:
					clean = 0.4
					fight.sting("BEURK  -1 PV")
		elif bool(q["back"]) and qx > 374.0:
			q["x"] = 999.0
			if absf(qy - fight.them) < fight.half(1) + 14.0:
				fight.emit_bang(380.0, fight.them, "#b9d66a", 4)
				fight.emit_sfx("boom")

	var kept_spit: Array[Dictionary] = []
	for q in spit:
		var qx: float = float(q["x"])
		if qx > -10.0 and qx < 420.0:
			kept_spit.append(q)
	spit = kept_spit
	if volleys >= MAX_VOLLEYS[lv] and spit.is_empty() and fight.active_cheats.has("llama"):
		fight.active_cheats["llama"] = minf(float(fight.active_cheats["llama"]), 0.05)

	var kept_mess: Array[Dictionary] = []
	for m in mess:
		m["t"] = float(m["t"]) - dt
		if float(m["t"]) > 0.0:
			kept_mess.append(m)
	mess = kept_mess

func draw(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	renderer.tell("ESQUIVE, OU SMASH LE CRACHAT", "#b9d66a")
	for q in spit:
		var qx: float = float(q["x"])
		var qy: float = float(q["y"])
		var qvx: float = float(q["vx"])
		var qvy: float = float(q["vy"])
		var d: float = signf(qvx)
		var abs_vx: float = maxf(1.0, absf(qvx))
		var w: float = sin(now * 18.0 + qx * 0.1)
		for i in range(6, 0, -1):
			var tx: float = qx - d * float(i * 5)
			var ty: float = qy - qvy * d * float(i * 5) / abs_vx + sin(now * 14.0 + float(i)) * 1.5
			gfx.stamp(tx, ty, float(maxi(1, 5 - (i >> 1))), "#5f7a2c" if i > 3 else "#8fae4a")
		gfx.light(func() -> void:
			g.global_alpha = 0.16
			gfx.stamp(qx, qy, 13.0, "#b9ff4a")
		)
		g.global_alpha = 1.0
		gfx.stamp(qx, qy, 7.0, "#5f7a2c")
		gfx.stamp(qx, qy + (1.0 if w > 0.0 else 0.0), 6.0, "#a9cc55")
		gfx.stamp(qx - 2.0, qy - 2.0, 2.0, "#f4ffd0")
	var me_y: float = renderer.player_draw_y()
	for m in mess:
		var my: float = float(m["y"])
		var mt: float = float(m["t"])
		for i in range(-1, 2):
			gfx.stamp(22.0 + float(i * 2), me_y + my + float(i * 5), 4.0, "#8fae4a")
			gfx.rect(20.0 + float(i * 3), me_y + my + float(i * 5), 2.0, (1.6 - mt) * 14.0, "#b9d66a")
