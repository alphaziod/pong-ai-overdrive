extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "amen", "title": "AmEN! feat. Lil Uzi Vert & Daryl Palumbo", "artist": "Bring Me The Horizon", "mapper": "Eterdesp", "diff": "AbSoLuTiON!",
	"md5": "86d22472a1ab579907a708054869c4d4", "gain": 0.336,
	"beat": 0.285714286, "g": 1.565, "lag": 0.005, "from": 3.855000, "end": 184.284000, "drop": 15.279, "entry": 2.6, "kiai": 15.279, "kiai_end": 42.707,
	"kiais": [[15.279, 42.707], [73.565, 100.993], [143.85, 169.565]],
	"rx_ms": Vector2i(143850, 169565), "rx": 142.555, "out": 27.133, "bpm": 210.0, "ar": 9.5, "cs": 4.0, "od": 8.8, "count": 793, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.987, 2180.0, 0.507)
