extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "heart-attack", "title": "Heart Attack (Rock Ver.) (Nightcore & Cut Ver.)", "artist": "Demi Lovato", "mapper": "Smoke", "diff": "Broken Love",
	"md5": "d95852173f7c88ec5532d18321c81f9b", "gain": 0.36,
	"beat": 0.28735632183908, "g": 0.21, "lag": 0.005, "from": 9.405000, "end": 117.594678, "drop": 92.164, "entry": 8.05, "kiai": 99.055, "kiai_end": 117.446,
	"kiais": [[36.986, 51.929], [53.078, 82.963], [99.055, 117.446]],
	"rx_ms": Vector2i(92159, 117446), "rx": 90.864, "out": 26.696, "bpm": 208.8, "ar": 9.5, "cs": 3.8, "od": 9.5, "count": 467, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.018, 2140.0, 0.575)
