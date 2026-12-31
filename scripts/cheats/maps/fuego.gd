extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "fuego", "title": "fuego (sakuraburst remix)", "artist": "KOAN Sound & Asa", "mapper": "Shiirn", "diff": "Dreaming of Embers",
	"md5": "15f25c3bbf6fc9c5d4df33d816f6c9db", "gain": 0.39,
	"beat": 0.3, "g": 0.01, "lag": 0.005, "from": 38.410000, "end": 170.260000, "drop": 115.21, "entry": 37.06, "kiai": 96.305, "kiai_end": 133.055,
	"kiais": [[38.405, 38.855], [40.805, 41.255], [43.205, 43.655], [48.005, 48.455], [50.405, 50.855], [52.805, 53.255], [57.605, 58.055], [60.005, 60.455], [62.405, 62.855], [67.205, 67.655], [69.605, 70.055], [72.005, 72.455], [76.805, 77.255], [81.605, 82.055], [86.405, 86.855], [93.605, 94.205], [96.305, 133.055]],
	"rx_ms": Vector2i(95555, 134405), "rx": 94.26, "out": 40.268, "bpm": 200.0, "ar": 9.4, "cs": 4.4, "od": 9.5, "count": 604, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.986, 2155.0, 0.507)
