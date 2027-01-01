class_name ReworkRule
extends BossCheat

var dark := 0.0
var pinned := false
var tint: String
var active := false

func reserves_gift(_gift: Dictionary) -> bool:
	return false

func cue(f: OverdriveFight, name: String, x: float, y: float, major := false) -> void:
	f._event("spell", {"cue": name, "x": x, "y": y, "major": major})

func take(f: OverdriveFight, b: PongBall) -> void:
	b.trail.clear()
	b.paddle_side = -1
	f.balls.erase(b)

func release(f: OverdriveFight, b: PongBall) -> void:
	b.was = b.vx
	b.clear_miss()
	f.balls.append(b)

func depth() -> float:
	return dark
