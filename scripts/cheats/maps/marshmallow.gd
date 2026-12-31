extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "marshmallow", "title": "Marshmallow feat. Hatsune Miku", "artist": "DECO*27", "mapper": "Moka21", "diff": "X",
	"md5": "affc9c2380877d330ecd1d20023ae400", "gain": 0.475,
	# Blend the fading last beat with the matching pickup to keep the last hit audible.
	"crossfade": 0.3, "beat": 0.3, "g": 0.28, "lag": 0.005, "from": 2.685000, "end": 170.235000, "drop": 129.88, "entry": 1.4, "kiai": 129.88, "kiai_end": 168.28,
	"kiais": [[5.08, 14.83], [33.88, 43.48], [62.68, 72.13], [101.08, 110.68], [129.88, 168.28]],
	"rx_ms": Vector2i(129880, 170080), "rx": 128.585, "out": 41.615, "bpm": 200.0, "ar": 9.8, "cs": 4.4, "od": 9.6, "count": 838, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.991, 2195.0, 0.527)
