extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "ghost-rule", "title": "Ghost Rule", "artist": "DECO*27", "mapper": "CRN", "diff": "CRN's Extra",
	"md5": "c0a67504ca6f9ccc108b27269dbec350", "gain": 0.377,
	"beat": 0.285714286, "g": 0.148, "lag": 0.005, "from": 18.724000, "end": 205.295857, "drop": 48.148, "entry": 17.2, "kiai": 48.148, "kiai_end": 66.433,
	"kiais": [[48.148, 66.433], [105.29, 123.576], [160.148, 187.005], [187.576, 196.148]],
	"rx_ms": Vector2i(103005, 123576), "rx": 101.710, "out": 21.991, "bpm": 210.0, "ar": 9.5, "cs": 4.0, "od": 9.3, "count": 783, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.012, 2155.0, 0.569)
