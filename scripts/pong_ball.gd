class_name PongBall
extends RefCounted

var x: float
var y: float
var vx: float
var vy: float
var fire: int = 0
var smashed := false
var guard_break := false
var fork_follower: PongBall
var paddle_side := -1 # Contact on this physics tick only.
var fresh: bool = false
var tick: float = 0.0
var trail: Array[Vector2] = []
var miss: float = 0.0
var has_miss: bool = false
var was: float = 0.0
var meta: Dictionary = {}

func _init(start_x: float = 0.0, start_y: float = 0.0, speed_x: float = 0.0, speed_y: float = 0.0) -> void:
	x = start_x
	y = start_y
	vx = speed_x
	vy = speed_y

func clear_miss() -> void:
	miss = 0.0
	has_miss = false

func to_dict() -> Dictionary:
	return {
		"x": x, "y": y, "vx": vx, "vy": vy,
		"fire": fire, "fresh": fresh, "tick": tick,
		"miss": miss if has_miss else null, "was": was,
	}
