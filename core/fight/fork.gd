extends RefCounted

const LEFT := 24.0
const RIGHT := PongCore.WIDTH - LEFT
const SPAN := RIGHT - LEFT
const SLOPE_OFFSET := 0.22

static func split(f: PongCore, lead: PongBall, spread := SLOPE_OFFSET) -> bool:
	if f.balls.size() != 1 or f.balls[0] != lead or f.ball_hidden() or absf(lead.vx) <= 60.0:
		return false
	var dx := RIGHT - lead.x if lead.vx > 0 else lead.x - LEFT
	if dx <= 0.0 or dx > SPAN:
		return false
	# One crossing behind, with a different angle independent of both paddles.
	var ratio := dx / (dx + SPAN)
	var slope := lead.vy / absf(lead.vx)
	var offset := -spread if slope > 0.0 or (slope == 0.0 and lead.y > 146.0) else spread
	var vx := lead.vx * ratio
	var tail := f.make_ball(lead.x, lead.y, vx, absf(vx) * (slope + offset))
	tail.meta["tint"] = "#ff91e5"
	lead.fork_follower = tail
	f.balls.append(tail)
	return true

static func on_return(f: PongCore, lead: PongBall, dt: float) -> void:
	var tail := lead.fork_follower
	lead.fork_follower = null
	if not f.balls.has(tail) or tail.vx * lead.vx >= 0.0:
		return
	# The lead just bounced. The follower still has this tick to move.
	var eta := SPAN / absf(lead.vx) + dt
	var ratio := (lead.x - tail.x) / (tail.vx * eta)
	if ratio > 0.0:
		tail.vx *= ratio
		tail.vy *= ratio
		tail.clear_miss()
