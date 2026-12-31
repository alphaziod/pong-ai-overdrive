extends "res://scripts/cheats/maps/map_behavior.gd"

const INFO := {"key": "make-a-move", "title": "Make a Move (Speed Up Ver.)", "artist": "Icon For Hire", "mapper": "Sotarks", "diff": "Endless Fear",
	"md5": "45e1311c85e0a8a3d1a0223213b55dd7", "gain": 0.475,
	"beat": 0.296237780191567, "g": 3.422, "lag": 0.027, "from": 9.346000, "end": 48.894119, "drop": 30.675, "entry": 8.0, "kiai": 30.649, "kiai_end": 48.719,
	"kiais": [[30.649, 39.536], [40.128, 48.719]],
	"rx_ms": Vector2i(28278, 48719), "rx": 27.006, "out": 21.848, "bpm": 202.5, "ar": 9.5, "cs": 4.0, "od": 9.5, "count": 206, "air": [0.44, 0.3], "tell": 0.0}

func _init() -> void:
	brain = MapBrain.new(INFO, 1.000, 2200.0, 0.550)
	pack_rules = false
	allow_true_rail = false
	wave_enabled = true

func difficulty(_info: Dictionary) -> String:
	return "TOP DIFF"

func rail_limits(_base: int, maximum: int, _kiai: bool, _spacing: float) -> Vector2i:
	return Vector2i(3, maximum)

# Minimum notes a pre-seam series must collect before the loop seam hole to open the rail.
# Below it the series jumps over the hole and starts on the next lap's first real note instead
# (keeps the "player keeps series across loop seam" contract without inventing notes).
const SEAM_MIN_PRE_NOTES: int = 3

func series(engine, lo: float, most: int) -> Variant:
	# Snap to the nearest half-beat (like all other maps) instead of a full beat so Make a Move
	# never skips an available half-beat (+148ms dead wait) right after the paddle bounce.
	var first_m: float = engine.next_beat(lo)
	var out_m: Array[float] = _grid_series(engine, first_m, most)
	# Seam model (owner, 2026-12-30): the chart is empty across the loop seam hole (last real note
	# -> first real note of the next lap). Never invent grid notes inside it. When the hole leaves
	# too few real notes to open a rail, jump to the first grid point after the hole (the next lap's
	# first real note) and take the series there.
	if out_m.size() < SEAM_MIN_PRE_NOTES:
		var hole_at: float = first_m if out_m.is_empty() else engine.next_beat(out_m[-1] + 0.002)
		var left: float = engine.seam_hole_left(hole_at)
		if left > 0.0 and engine.notes_between(hole_at - 0.012, hole_at + 0.012).is_empty():
			out_m = _grid_series(engine, engine.next_beat(hole_at + left - 0.002), most)
	return out_m

func _grid_series(engine, first_m: float, most: int) -> Array[float]:
	var out_m: Array[float] = []
	for i in range(most):
		var t: float = first_m + engine.B * 0.5 * float(i)
		if i > 0 and not engine.tempos().is_empty():
			t = engine.next_beat(out_m[-1] + 0.002)
		var has_note: bool = not engine.notes_between(t - 0.012, t + 0.012).is_empty()
		if not has_note and engine.calm(t):
			break
		# Seam model: the real series ends on the last chart note before the hole (no invented note).
		if not has_note and engine.in_seam_hole(t):
			break
		out_m.append(t)
	return out_m
