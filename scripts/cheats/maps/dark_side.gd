extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "dark-side", "title": "Dark Side", "artist": "Blind Channel", "mapper": "Delette & piroshki", "diff": "Put Your Middle Fingers Up! (feat. piroshki)",
	"md5": "d87fd18629de2ab2d089946a54b744ce", "gain": 0.4,
	"beat": 0.306122449, "g": 2.626, "lag": 0.005, "from": 5.079000, "end": 171.457061, "drop": 51.605, "entry": 3.8, "kiai": 51.605, "kiai_end": 71.197,
	"kiais": [[12.421, 22.217], [51.605, 61.401], [62.013, 71.197], [93.238, 103.034], [103.646, 111.605], [147.115, 161.503], [161.809, 170.381]],
	"rx_ms": Vector2i(144054, 171299), "rx": 142.759, "out": 28.663, "bpm": 196.0, "ar": 9.5, "cs": 4.5, "od": 9.0, "count": 687, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.985, 2155.0, 0.507)
