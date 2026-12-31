extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "ischezayu", "title": "ischezayu (Lieless Frenchcore Bootleg)", "artist": "bilbordy", "mapper": "Alvearia", "diff": "Alvearia's Expert",
	"md5": "4c893af3d9818636c20a5f91558f6043", "gain": 0.33,
	"beat": 0.3, "g": 1.189, "lag": 0.005, "from": 10.789000, "end": 125.989000, "drop": 87.589, "entry": 9.439, "kiai": 87.584, "kiai_end": 123.884,
	"kiais": [[10.784, 29.834], [49.184, 77.534], [87.584, 123.884]],
	"rx_ms": Vector2i(87584, 125834), "rx": 86.289, "out": 39.665, "bpm": 200.0, "ar": 9.6, "cs": 3.4, "od": 9.5, "count": 693, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.986, 2250.0, 0.508)
