extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "no-title", "title": "No title", "artist": "Reol", "mapper": "jieusieu", "diff": "jieusieu's Lemur", "art": "Insanae.jpg",
	"md5": "00c7f9e9faa4d845baabbdb85fa107c1", "gain": 0.48,
	"beat": 0.3, "g": 2.407, "lag": 0.01, "from": 12.007000, "end": 69.757000, "drop": 50.407, "entry": 10.21, "kiai": 50.397, "kiai_end": 69.597,
	"kiais": [[50.397, 69.597]],
	"rx_ms": Vector2i(50097, 69597), "rx": 48.807, "out": 20.915, "bpm": 200.0, "ar": 9.6, "cs": 4.0, "od": 9.5, "count": 298, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.014, 2190.0, 0.578)

func rx_position(row: Array) -> Vector2:
	match roundi(row[0]):
		50097: return Vector2(458, 301)
		50247: return Vector2(422, 204)
	return super.rx_position(row)
