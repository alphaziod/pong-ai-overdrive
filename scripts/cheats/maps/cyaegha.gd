extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "cyaegha", "title": "Cyaegha", "artist": "USAO", "mapper": "Drop", "diff": "Drop's Extra",
	"md5": "6374fa444327c1a184cef75147d66b65", "gain": 0.4,
	"beat": 0.3, "g": 2.435, "lag": 0.0, "from": 7.235000, "end": 136.985000, "drop": 117.635, "entry": 5.885, "kiai": 117.635, "kiai_end": 136.835,
	"kiais": [[21.635, 39.560], [41.435, 49.160], [50.735, 58.835], [98.435, 105.635], [108.335, 112.760], [113.435, 115.160], [117.635, 127.235], [127.535, 136.835]],
	"rx_ms": Vector2i(98135, 136835), "rx": 96.835, "out": 40.115, "bpm": 200.0, "ar": 9.6, "cs": 4.0, "od": 9.5, "count": 653, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 0.973, 2295.0, 0.462)
