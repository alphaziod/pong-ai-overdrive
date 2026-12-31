extends RefCounted

# Both native charts store heads and slider edges sorted by song time in
# column zero. Read only the next window, without advancing the sound queue.
static func pressure(events:Array, after:float, beat:float, cutoff:float=INF) -> float:
	var i := events.bsearch_custom(after,func(e,t):return e[0]<=t)
	var last := after
	var near := 0
	var far := 0
	for j in range(i,mini(i+10,events.size())):
		var t:float = events[j][0]
		if t>=cutoff or t-last>beat*2.0:
			break
		if t-last < beat*0.40:
			if j-i<5:
				near += 1
			else:
				far += 1
		last = t
	if near==2:
		return 0.5 if far<3 else 1.0
	return 1.0 if near>2 else 0.0

# Vertical margin (px) inside top/bottom court bounds to keep shots direct and avoid messy wall bounces.
const DIRECT_MARGIN_BASE_PX: float = 10.0

# Keep exact chart speed and clean direct court trajectories: never slow down ball air time
# or force wall-bounce detours out of excessive mercy/respect, preserving true musical timing.
static func shot(tip: Vector2, velocity: Vector2, risk: float, top: float, bottom: float, max_air: float = INF) -> Vector2:
	var dx: float = (376.0 if velocity.x > 0.0 else 24.0) - tip.x
	var air: float = dx / velocity.x
	if air <= 0.0:
		return velocity
	var lo: float = top + 4.0
	var hi: float = bottom - 4.0
	var margin: float = DIRECT_MARGIN_BASE_PX + 4.0 * clampf(risk, 0.0, 1.0)
	var span: float = absf(dx) * lerpf(1.08, 0.90, clampf(risk, 0.0, 1.0))
	var y: float = tip.y + clampf(velocity.y * air, -span, span)
	var direct: float = clampf(y, lo + margin, hi - margin)
	var seconds: float = minf(air, max_air)
	return Vector2(dx, direct - tip.y) / maxf(0.05, seconds)
