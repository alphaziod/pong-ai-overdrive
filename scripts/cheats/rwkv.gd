class_name RWKVCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:640-656 (rwkv / DEJA VU).

# By level: how many old balls come back after the last one, and how fast the memories play.
const OLDER: Array[int] = [0, 0, 0, 1, 2]
const PLAY: Array[float] = [0.65, 0.8, 0.8, 0.9, 1.0]

var echo: Array[Dictionary] = []
var past: Array = [] # the older ones, the last one first

func id() -> String:
	return "rwkv"

func start(fight: OverdriveFight) -> void:
	echo.clear()
	past.clear()
	for b in fight.balls:
		b.meta.erase("rwkv_tape")
		b.meta.erase("rwkv_age")

func stop(fight: OverdriveFight) -> void:
	start(fight)

func clear(fight: OverdriveFight) -> void:
	start(fight)

func step(fight: OverdriveFight, dt: float) -> void:
	var lv: int = fight.level()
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
		if t_arr.size() < 8:
			continue
		var first_p: Vector3 = t_arr[0]
		var last_p: Vector3 = t_arr[t_arr.size() - 1]
		if first_p.x < 150.0 or last_p.x > 60.0:
			continue
		echo.append({
			"T": t_arr,
			"t": 0.0,
			"k": maxf(PLAY[lv], last_p.z / 1.15),
			"x": first_p.x,
			"y": first_p.y,
			"dead": false,
		})
		for i in range(mini(OLDER[lv], past.size())):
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

	var kept: Array[Dictionary] = []
	for e in echo:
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
		if absf(q.y - fight.me) < fight.half(0) + 6.0:
			fight.emit_bang(26.0, q.y, "#8f7bff", 3)
			fight.emit_sfx("combo", 2)
			fight.emit_word("BONNE MEMOIRE", ArcadeGfx.P["ok"], 3.0, 90.0)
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
		gfx.stamp(ex, ey, 4.0, violet)
		gfx.stamp(ex, ey, 2.0, "#ffffff")
	g.global_alpha = 1.0
