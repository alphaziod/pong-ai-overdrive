extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "love-of-the-game", "title": "For The Love Of The Game (Nightcore & Cut Ver.)", "artist": "Take Us To Vegas", "mapper": "browiec", "diff": "Extreme",
	"md5": "43054bb3f0bd7a718782c91f57c98ad9", "gain": 0.43,
	"beat": 0.289785076068582, "g": 6.721, "lag": 0.005, "from": 11.358000, "end": 79.457355, "drop": 50.768, "entry": 10.012, "kiai": 50.763, "kiai_end": 79.307,
	"kiais": [[11.352, 29.464], [50.763, 59.746], [60.326, 79.307]],
	"rx_ms": Vector2i(50183, 79307), "rx": 48.888, "out": 30.534, "bpm": 207.05, "ar": 9.4, "cs": 3.8, "od": 9.5, "count": 344, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.010, 2155.0, 0.562)
