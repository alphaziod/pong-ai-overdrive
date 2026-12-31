extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "say-goodbye", "title": "Say Goodbye (Nightcore & Cut Ver.)", "artist": "Krewella", "mapper": "A r M i N", "diff": "Broken Promises",
	"md5": "16605dc7ef2048145b07946ac8064ac2", "gain": 0.42,
	"beat": 0.3, "g": 0.097, "lag": 0.005, "from": 4.897000, "end": 69.847000, "drop": 48.097, "entry": 3.55, "kiai": 48.092, "kiai_end": 69.692,
	"kiais": [[38.492, 46.892], [48.092, 52.892], [55.292, 57.692], [60.092, 69.692]],
	"rx_ms": Vector2i(38492, 69692), "rx": 37.197, "out": 32.615, "bpm": 200.0, "ar": 9.4, "cs": 4.0, "od": 9.5, "count": 261, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.014, 2095.0, 0.566)
