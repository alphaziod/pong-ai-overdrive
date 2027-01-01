extends RefCounted

# A forecast reads chart events only. A real paddle contact still owns the next turn.
const WINDOW := 10
const NEAR := 5
const EASE := 0.92
# Tight micro-pacing speed multipliers tested by Astra's buffed prediction to phase-lock arrival onto the cleanest phrase.
# Kept strictly within [0.94 .. 1.06] so returns never become slow floaters or unreadable teleports.
const MICRO_PACE_MULTS: Array[float] = [1.0, 0.94, 1.06]
# Score penalty when a predicted arrival falls inside a map's note-free loop seam hole.
const SEAM_HOLE_PENALTY: float = 1.4

static func forecast(m, start: float) -> Dictionary:
	var events: Array[float] = []
	var beat: float = m.beat_grid(start).y
	var origin: float = start - m.turn_time(start)
	var stop: float = start + 6.0 * beat
	var score := -SEAM_HOLE_PENALTY if m.in_seam_hole(start) else 0.0
	var tight := false
	# Why: wrap across lap 0 -> lap 1 so Astra's prediction never goes blind right before the song loop seam.
	for lap in [0, 1]:
		if events.size() == WINDOW:
			break
		var shift: float = origin + float(lap) * m.LEN
		var rows: Array = m.Rhythm.nearby_rows(m, start + 3.0 * beat, shift, 3.5 * beat)
		for row in rows:
			var s0: float = float(row[0]) * 0.001 + m.LAG
			if s0 > m.FROM + m.LEN - 0.02 or (lap > 0 and s0 < m.FROM - 0.02):
				continue
			var head: float = s0 + shift
			if head > stop or events.size() == WINDOW:
				break
			var count: int = int(row[5]) if row.size() >= 7 else 1
			var span: float = (row[4] - row[0]) * 0.001 / count if count > 1 else 0.0
			for i in count:
				var t := head + span * i
				if t < start - 0.001 or t > stop:
					continue
				if not m._break_at(t).is_empty() or not m._break_at((t + (start if events.is_empty() else events[-1])) * 0.5).is_empty():
					return {"events": events, "score": score, "tight": tight or events.size() < NEAR}
				var local: float = m.beat_grid(t).y
				var gap: float = (t - (start if events.is_empty() else events[-1])) / local
				# Distant hits help choose the phrase. Only the next five can slow the ball.
				var weight := 1.0 if events.size() < NEAR else 0.03
				if events.is_empty():
					score += 1.0 - minf(gap, 2.0)
				elif gap < 0.40:
					score -= 0.8 * weight
					tight = tight or events.size() < NEAR
				elif gap <= 1.08:
					score += weight * (1.35 if i > 0 else (1.2 if gap < 0.65 else 0.8))
				else:
					score -= 0.5 * weight
				events.append(t)
				if events.size() == WINDOW:
					break
	return {"events": events, "score": score, "tight": tight}

static func valid(m, s, b, head: float, span: float, trips: int) -> bool:
	var end := head + trips * span
	if m.turn_time(end) < m.turn_time(head) or not m.window_free(s, b, head, end):
		return false
	for i in range(trips + 1):
		var t := head + span * i
		var beat: float = m.beat_grid(t).y
		if minf(absf(beat - span), absf(beat * 0.5 - span)) > 0.003 or not m._break_at(t).is_empty():
			return false
		if not m._sound_at(t) and (i < trips or m.in_seam_hole(t) or m.calm(t)):
			return false
	return true

static func flight(m, s, x: float) -> float:
	return maxf(0.35, (376.0 - x) / m.spit(s))

static func via_boss(m, s, end: float, x: float) -> Vector2:
	var contact := end + flight(m, s, x)
	var boss := forecast(m, contact + 0.14)
	# Estimate the return from a short boss combo without running its RNG or moving its paddle.
	var last: float = contact + 0.25
	if not boss.events.is_empty() and boss.events[0] <= contact + m.Attacks.BOSS_PHRASE_START_MAX_SEC:
		last = boss.events[mini(2, boss.events.size() - 1)]
	var player := forecast(m, last + m.room_time(s) + m.ar_pre() - m.Rails.APPROACH_GRACE)
	return Vector2(player.score, boss.score)

static func feed(m, s, b, end: float) -> void:
	var base_air := flight(m, s, b.x)
	var best_air := base_air
	var best_sc := -INF
	# Why: micro-pace arrival within a tight ±6% band so the boss return phase-locks onto the smoothest upcoming phrase.
	for mult in MICRO_PACE_MULTS:
		var cand_air: float = base_air / mult
		var fc := forecast(m, end + cand_air + 0.14)
		var sc: float = float(fc.score) - (0.45 if fc.tight else 0.0) + (0.08 if is_equal_approx(mult, 1.0) else 0.0)
		if sc > best_sc:
			best_sc = sc
			best_air = cand_air
	if forecast(m, end + best_air + 0.14).tight:
		best_air /= EASE
	# Meet the paddle where it can brake cleanly (direct, zero wall bounce).
	var brake: float = s.speed * absf(s.speed) / (2.0 * m.behavior.brain.acceleration)
	var target := clampf(s.them + brake, s.top_y + s.half(1), s.low_y - s.half(1))
	b.vx = (376.0 - b.x) / best_air
	b.vy = (target - b.y) / best_air
	b.meta.mapper_sync = true
	b.meta.mapper_way = 1
	b.meta.erase("legs")
	b.fire = 0
	b.has_miss = true
	b.miss = 0.0

static func resolve(m, s, b, p: Dictionary) -> void:
	if p.mine != 0 or m.force != null or not m.s20.is_empty():
		return
	var span: float = (p.T1 - p.T0) * 0.5
	var base_air: float = (p.P[0][0] - 24.0) / absf(p.vx)
	var lead_off: float = m.ar_pre() - m.Rails.APPROACH_GRACE
	var ready: float = p.T1 + base_air + lead_off
	var direct := forecast(m, ready)
	if s.balls.size() == 1 and m.Returns.tangent(p, 3).x > 0.25 and valid(m, s, b, p.T0, span, 3):
		var longer := via_boss(m, s, p.T1 + span, p.P[-1][0])
		if longer.x > direct.score + 0.6 and longer.x >= 2.0:
			p.silent_tail = not m._sound_at(p.T1 + span)
			p.trips = 3
			p.T1 += span
			return
	# Micro-pacing buff: pick the cleanest speed multiplier in [0.92, 0.94, 1.0, 1.06] so the return locks onto the phrase.
	var best_mult := 1.0
	var best_sc: float = float(direct.score) - (0.5 if direct.tight else 0.0)
	for mult in [EASE, 0.94, 1.06]:
		var cand := forecast(m, p.T1 + base_air / mult + lead_off)
		var sc: float = float(cand.score) - (0.5 if cand.tight else 0.0)
		if (direct.tight and is_equal_approx(mult, EASE)) or sc > best_sc + 0.35:
			best_sc = sc
			best_mult = mult
	if not is_equal_approx(best_mult, 1.0):
		p.vx *= best_mult
		p.vy *= best_mult
	b.meta.direct_rail = true

# Anchor on the original final head. Aim the last traversal at the boss.
static func finish_shape(m, r: Dictionary, trips: int) -> Dictionary:
	var own: Array = m.Attacks.own_slider(m, r.T, true)
	if own.is_empty():
		return {}
	var points: Array = own[1]
	var origin := Vector2(points[0], points[1])
	var first := Vector2(points[2], points[3]) - origin
	var anchor := Vector2(r.x, r.y)
	for lean in [0.0, 0.35, -0.35, 0.7, -0.7]:
		for mirror in [1.0, -1.0]:
			var angle: float = (PI if trips == 2 else 0.0) + lean - first.angle() * mirror
			var path := []
			var length := 0.0
			var prev := anchor
			for i in range(0, points.size(), 2):
				var v := Vector2(points[i], points[i+1]) - origin
				v.y *= mirror
				v = v.rotated(angle) * (own[2] * m.TRUE_K)
				var pos := anchor + Vector2(v.x / PongArenaRenderer.WIDE, v.y)
				if pos.x <= 42 or pos.x >= 358 or pos.y <= 63 or pos.y >= 210:
					break
				length += pos.distance_to(prev)
				path.append([pos.x, pos.y, length])
				prev = pos
			if path.size() * 2 == points.size() and length > 0:
				var sl := {"P": path, "L": length, "times": trips}
				if trips == 2 or (prev.x <= 330 and m.Returns.tangent(sl, 1).x > 0.45):
					return sl
	return {}

# Rails reduce short .osu sliders to taps. Check the source before deciding
# whether a half-beat kick can take a second half-beat on its way back.
static func half_kick(m, t: float, beat: float) -> bool:
	var shift: float = t - m.turn_time(t)
	for row in m.Rhythm.nearby_rows(m, t, shift, 0.022):
		if row.size() >= 7 and row[5] == 1 and absf(row[0]*0.001 + shift + m.LAG - t) <= 0.022:
			return absf((row[4]-row[0])*0.001 - beat*0.5) <= 0.003
	return false

static func plan(m, s, b, q: Dictionary) -> Variant:
	var notes: Array = q.R
	var n := notes.size()
	if n < 2:
		return null
	var r: Dictionary = notes[-1]
	var beat: float = m.beat_grid(r.T).y
	var kick := half_kick(m, r.T, beat)
	if n == 2 and not kick:
		if r.T - notes[0].T < beat * 0.82:
			return null
		q.block = true
		if notes.any(func(note): return note.has("slide")):
			return null
		var head: float = notes[0].T
		if not m._tap_at(head):
			return null
		var direct := via_boss(m, s, r.T, r.x)
		var best := -INF
		var pick := {}
		for step in [0.5, 1.0]:
			var span: float = step * m.beat_grid(head).y
			if not valid(m, s, b, head, span, 2):
				continue
			var end := head + span * 2.0
			var score: float = forecast(m, end + m.room_time(s) + m.ar_pre() - m.Rails.APPROACH_GRACE).score
			if not m._sound_at(end):
				score -= 0.4
			if score > best:
				best = score
				pick = {"T0": head, "span": span, "color": notes[0].c}
		if pick.is_empty():
			return null
		if direct.x > best + 0.35:
			q.direct = true
			return null
		return m.Attacks.curve(m, s, b, q.c0, true, pick)
	if not kick and (n > 5 or (n < 5 and r.T - notes[0].T > (n - 0.95)*beat)):
		return null
	if r.has("slide") or not m._tap_at(r.T):
		return null
	var base := via_boss(m, s, r.T, r.x)
	var best := -INF
	var chosen := {}
	for trips in ([1, 2] if n == 5 or kick else [2]):
		var slide := finish_shape(m, r, trips)
		if slide.is_empty():
			continue
		var x: float = r.x if trips == 2 else slide.P[-1][0]
		for step in ([0.5] if kick or (trips == 2 and n == 5) else [0.5, 1.0]):
			var span: float = step * beat
			if slide.L > span * m.PHRASE_SPEED or not valid(m, s, b, r.T, span, trips):
				continue
			var end: float = r.T + span * trips
			var route := via_boss(m, s, end, x)
			var score: float
			if route.x > base.x + 0.35:
				score = 10.0 + route.x
			elif route.x >= base.x - 0.35 and route.y >= 3.0 and route.y > base.y + 0.5:
				score = route.y
			else:
				continue
			if not m._sound_at(end):
				score -= 15.0
			if score > best:
				best = score
				chosen = slide
				chosen["for"] = trips * span
	if chosen.is_empty():
		return null
	r.slide = chosen
	q.finisher = true
	q.block = true
	q.chart = true
	q.T0 = notes[0].T
	q.T1 = r.T + chosen["for"]
	return null
