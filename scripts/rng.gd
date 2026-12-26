class_name PongRNG
extends RefCounted

var state: int

func _init(seed_value: int = 1) -> void:
	state = seed_value & 0xffffffff

func next() -> float:
	state = (1664525 * state + 1013904223) & 0xffffffff
	return float(state) / 4294967296.0

func next_int(limit: int) -> int:
	return int(floor(next() * limit))
