extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "pika-girl", "title": "Pika Girl (Nightcore & Cut Ver.)", "artist": "S3RL", "mapper": "Sotarks", "diff": "PIKACHU!!! USE THUNDERBOLT!!!!!",
	"md5": "350b18814148d5469fecbd6e97e9ccda", "gain": 0.33,
	"beat": 0.298136645962733, "g": 5.996, "lag": 0.0, "from": 7.188000, "end": 93.051068, "drop": 73.971, "entry": 5.996, "kiai": 75.163, "kiai_end": 89.325,
	"kiais": [[26.269, 43.114], [54.890, 55.710], [56.082, 73.822], [75.163, 89.325]],
	"rx_ms": Vector2i(54890, 92902), "rx": 53.59, "out": 39.426, "bpm": 201.25, "ar": 9.4, "cs": 4.2, "od": 9.5, "count": 364, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.013, 2095.0, 0.565)
