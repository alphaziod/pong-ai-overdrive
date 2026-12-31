extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "doku-ryuu", "title": "Doku Ryuu no Cobra", "artist": "Takanashi Yasuharu", "mapper": "Flask", "diff": "Flask's Extra Stage",
	"md5": "5b379f3fbf3eec661c100d6c1e71b097", "gain": 0.414,
	"beat": 0.3, "g": 0.553, "lag": 0.005, "from": 5.353, "end": 95.353, "drop": 38.953, "entry": 4.1, "kiai": 38.953, "kiai_end": 58.153,
	"kiais": [[5.353, 16.903], [38.953, 58.153], [74.953, 91.753]],
	"rx_ms": Vector2i(73753, 91753), "rx": 72.458, "out": 19.418, "bpm": 200.0, "ar": 9.6, "cs": 4.0, "od": 9.0, "count": 538, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.995, 2255.0, 0.545)
