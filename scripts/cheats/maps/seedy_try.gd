extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "seedy-try", "title": "seedy try", "artist": "t+pazolite", "mapper": "-kevincela-", "diff": "-kevincela-'s Xtra",
	"md5": "80a0ced1f8e14c0e4364cf9cb92cc893", "gain": 0.47,
	"beat": 0.285714285714286, "g": 0.035, "lag": 0.005, "from": 9.177000, "end": 184.748857, "drop": 155.463, "entry": 7.82, "kiai": 155.458, "kiai_end": 172.601,
	"kiais": [[27.458, 41.030], [41.744, 43.315], [46.887, 59.315], [60.030, 62.887], [64.030, 81.172], [118.887, 132.458], [133.172, 134.744], [138.315, 150.744], [151.458, 154.315], [155.458, 172.601]],
	"rx_ms": Vector2i(118601, 173672), "rx": 117.306, "out": 56.489, "bpm": 210.0, "ar": 9.3, "cs": 4.0, "od": 9.5, "count": 1032, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.985, 2215.0, 0.518)
