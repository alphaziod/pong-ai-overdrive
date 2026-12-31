extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "angry-birds", "title": "Angry Birds Epic (Remix)", "artist": "Thaehan", "mapper": "Icekalt", "diff": "RRRRR!!!!",
	"md5": "334e79ae78c4e98473183cd2a58280df", "gain": 0.56, "pace": 1.04,
	"beat": 0.307692307692308, "g": 0.343, "lag": 0.005, "from": 6.496000, "end": 71.880846, "drop": 50.805, "entry": 5.266, "kiai": 53.261, "kiai_end": 71.722,
	"kiais": [[13.876, 14.107], [23.722, 33.414], [53.261, 56.799], [58.184, 61.722], [63.107, 66.645], [68.030, 71.722]],
	"rx_ms": Vector2i(52645, 71722), "rx": 51.35, "out": 20.495, "bpm": 195.0, "ar": 9.2, "cs": 3.6, "od": 9.5, "count": 345, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.995, 2245.0, 0.531)
