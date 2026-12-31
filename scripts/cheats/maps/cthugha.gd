extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "cthugha", "title": "Cthugha", "artist": "USAO", "mapper": "Mimiliaa", "diff": "Mimiliaa's Extreme Tempus",
	"md5": "521753eafbd2eeb2e138322e7b2f9976", "gain": 0.352, "trim_streams": true,
	"beat": 0.281690141, "g": 0.593, "lag": 0.005, "from": 5.105000, "end": 153.977845, "drop": 108.762, "entry": 4.0, "kiai": 108.762, "kiai_end": 126.79,
	"kiais": [[29.888, 43.269], [47.916, 55.804], [61.438, 79.466], [108.762, 126.79], [129.043, 144.818]],
	"rx_ms": Vector2i(102001, 144536), "rx": 100.706, "out": 43.953, "bpm": 213.0, "ar": 9.7, "cs": 4.0, "od": 9.0, "count": 814, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.988, 2250.0, 0.503)
