extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "trigger", "title": "Trigger (Zekk Remix)", "artist": "Dustvoxx", "mapper": "WhiteFo", "diff": "Trigger",
	"md5": "36ce37f3b8ee5647981b802142989476", "gain": 0.307, "trim_streams": true,
	"beat": 0.3, "g": 0.038, "lag": 0.005, "from": 9.643000, "end": 249.793000, "drop": 170.438, "entry": 8.4, "kiai": 175.238, "kiai_end": 210.038,
	"kiais": [[77.438, 81.338], [82.238, 85.163], [87.038, 90.938], [91.838, 94.763], [96.638, 104.438], [105.938, 114.038], [175.238, 177.038], [178.238, 181.163], [183.038, 186.563], [187.838, 190.763], [192.638, 200.438], [201.938, 210.038]],
	"rx_ms": Vector2i(175238, 210038), "rx": 173.943, "out": 36.218, "bpm": 200.0, "ar": 9.5, "cs": 4.1, "od": 8.5, "count": 1312, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.962, 2240.0, 0.465)
