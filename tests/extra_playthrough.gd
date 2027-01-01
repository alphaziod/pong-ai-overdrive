extends SceneTree

const DT := 1.0 / 120.0
const STARTS := [140.5, 140.8, 141.1, 141.5, 141.8, 142.0]
func _init() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() or not MapPack._on_disk("extra-mode"):
		quit(1)
		return
	MapPack.select("extra-mode")
	var replay := Replay.new()
	replay.run(60.0, 165.0, 1, false, -1, true)
	replay.run(112.0, 165.0, 1)
	for start in STARTS:
		for direction in [-1, 1]:
			replay.run(start, 155.0, direction)
	# Approach from either side on six free flights. Miss every showcase tap on alternate runs.
	for i in 6:
		for direction in [-1, 1]:
			replay.run(142.86 + 0.07 * i, 155.0, direction, i % 2 == 0, 0 if direction < 0 else 1)
	print("EXTRA PLAYTHROUGH errors=", replay.bad)
	quit(1 if replay.bad else 0)

class Replay:
	var bad := 0

	func check(ok: bool, message: String) -> void:
		if not ok:
			bad += 1
			if bad <= 12:
				printerr("EXTRA FAILED ", message)

	func run(start: float, end: float, direction: int, skip_taps := false, expected_side := -1, expect_spinner := false) -> void:
		var f := OverdriveFight.new(77, true)
		f.setup_extra(null)
		f.intro = 0.0
		f.hold = 0.0
		f.freeze = 0.0
		f.building = false
		f.opening = false
		f.await_song = false
		f.dropped = true
		f.song_clock_live = true
		f.song_name = "move"
		var m: MapperCheat = f.cheats.mapper
		m.start(f)
		var b := PongBall.new(200, 146, 320 * direction, 20)
		b.meta.mapper_way = direction
		f.balls.assign([b])
		var sides := []
		var cues := []
		var peak := 0.0
		var won_peak := 0.0
		var flights := 0
		var contacts := 0
		var starts := 0
		var misses := 0
		var stolen := 0
		var teleports := 0
		var hp_loss := 0.0
		var pass_speed := 0.0
		var exit_speed := 0.0
		for tick in roundi((end - start) / DT):
			var t := start + tick * DT
			f.song_heard_time = t + m.LAG
			f.song_time = f.song_heard_time
			f.events.clear()
			if expect_spinner and f.balls.is_empty() and m.mods.has("tape"):
				check(not f.over and f.score[0] == f.extra_stage_cap() and contacts > 0, "stage clear at spinner")
				check(stolen == 0 and teleports == 0 and peak <= 650.01, "flight before spinner")
				print("EXTRA stage clear at ", t, " score=", f.score[0], " contacts=", contacts)
				return
			if f.over or f.balls.is_empty():
				check(false, "stopped %.3f" % t)
				break
			b = f.balls[0]
			f.mouse(b.y, b.x)
			var prev: Dictionary = b.meta.get("mapper_rail", b.meta.get("mapper_path", {}))
			var pos := Vector2(b.x, b.y)
			var speed := Vector2(b.vx, b.vy)
			var held := f.hold > 0.0 or f.freeze > 0.0
			var hp := f.extra_hp
			var boss_hp := f.score[0]
			if b.meta.has("mapper_rail") or prev.get("rev", false):
				var targets: Array = prev.R if b.meta.has("mapper_rail") else [prev.head]
				for r in targets:
					if skip_taps and prev.has("spiral_idx"):
						break
					if not r.done and r.hit < 0 and absf(r.T - f.song_heard_time) <= DT * 0.51:
						f.swing()
						break
			elif not prev.is_empty():
				check(prev.head.done and not m.on_swing(f), "boss input %.3f" % t)
			f.step(DT)
			var side := -1
			for e in f.events:
				if e.kind == "paddle":
					side = e.data.side
					contacts += 1
				if e.kind == "goal":
					misses += 1
			if f.balls.is_empty() or f.balls[0] != b:
				continue
			var q: Dictionary = b.meta.get("mapper_rail", b.meta.get("mapper_path", {}))
			if not q.is_empty() and not is_same(q, prev):
				starts += 1
				var player: bool = b.meta.has("mapper_rail") or q.get("rev", false)
				if side != (0 if player else 1) or b.x != (24.0 if player else 376.0):
					stolen += 1
				if q.has("spiral_idx"):
					if sides.is_empty():
						check(absf(q.T0 - m.LAG - 144.327) < 0.001, "first spiral timing")
						if expected_side >= 0:
							check(side == expected_side, "unexpected opening side")
					check(q.spiral_idx == sides.size() and q.R.size() == 31, "spiral order/count")
					check(q.T0 - q.c0 >= (m.ar_pre() if player else 0.30) - 0.001, "approach")
					sides.append(side)
					cues.append("%.3f->%.3f" % [t, q.T0 - m.LAG])
			if prev.has("chart") and q.is_empty():
				var tip := m.leg_position(prev, f.song_heard_time)
				check(tip.distance_to(Vector2(b.x,b.y)) < 650.01 * DT + 0.02, "release position")
			if prev.is_empty():
				flights += 1
				var expected := pos + speed * DT
				expected.y = clampf(expected.y, f.TOP + 4, f.BOTTOM - 4)
				if side != -1:
					var face := 18.0 if side == 0 else 382.0
					check(absf(expected.x - face) < 6.01, "collision outside paddle")
					expected.x = 24.0 if side == 0 else 376.0
				var actual := Vector2(b.x, b.y)
				if actual.distance_to(expected) > 0.01 and not (held and pos == actual):
					if teleports < 2:
						print("displacement ",t, " ",pos, " expected ",expected," actual ",actual)
					teleports += 1
			elif q.has("R"):
				check(m.leg_position(q, f.song_heard_time).distance_to(Vector2(b.x,b.y)) < 0.01, "rail motion")
			if sides.size() == 1 or prev.has("spiral_idx"):
				hp_loss += maxf(0, hp - f.extra_hp)
				check(f.score[0] == boss_hp, "boss damage")
			if q.is_empty():
				var v := Vector2(b.vx, b.vy).length()
				if b.miss != 0 and b.vx > 0 and not (141.6 <= t and t < 144.327):
					won_peak = maxf(won_peak, v)
				else:
					peak = maxf(peak, v)
				if prev.get("spiral_idx", -1) == 0:
					pass_speed = v
				if prev.get("spiral_idx", -1) == 1:
					exit_speed = v
		print("%.2f..%.1f dir=%d contacts=%d starts=%d flights=%d stolen=%d tp=%d peak=%.1f beaten=%.1f goals=%d sides=%s cues=%s pass=%.1f exit=%.1f loss=%.1f" % [start,end,direction,contacts,starts,flights,stolen,teleports,peak,won_peak,misses,sides,cues,pass_speed,exit_speed,hp_loss])
		check(stolen == 0 and teleports == 0 and peak <= 650.01, "flight")
		check(not expect_spinner, "missing stage transition")
		check(sides.size() == 2 and sides[0] != sides[1] and hp_loss == 0.0, "spirals")
		check(absf(pass_speed - 540.0) < 0.01 and absf(exit_speed - 440.0) < 0.01, "pass")
