extends RefCounted

# One stateless policy per map. Match state belongs to the active fight.
const MapBrain = preload("res://scripts/cheats/mapper/map_brain.gd")
var brain: MapBrain
var pack_rules := true
var allow_true_rail := true
var wave_enabled := false
var final_boss := false
var shot_limit := INF
# When true, Pong renders circles & sliders at the chart's true CS (`engine.BIG` at `OSU = 0.56` scale) instead of `R_NORMAL`.
var use_chart_cs := false
# When true, RELAX / 2-Key transitions are disabled so the map stays 100% Full Pong from start to finish.
var disable_relax := false
# When true, `MapperCheat.clock_time()` reads the linear non-looping song timeline (`s.song_heard_time`).
var use_linear_clock := false
# Optional custom 300 timing window in seconds (> 0 overrides GREAT_TABLE for OD 10 brutal charts).
var custom_great: float = 0.0

func loop_length(info: Dictionary) -> float:
	return float(info.end) - float(info.from)

func difficulty(info: Dictionary) -> String:
	return str(info.diff).to_upper().left(28)

func rx_position(row: Array) -> Vector2:
	return Vector2(row[1], row[2])

func rail_limits(base: int, maximum: int, kiai: bool, spacing: float) -> Vector2i:
	# Let dense phrases finish before handing the ball back.
	var count := clampi(base, 3, 5) if spacing >= 0.35 else 4
	if kiai or spacing >= 0.60:
		count = clampi(maximum, 4, 7)
	return Vector2i(2, count)

func series(_engine, _lo: float, _most: int) -> Variant:
	return null

func reserve_window(_start: float, _end: float) -> bool:
	return false

func on_bounce(_engine, _fight, _ball, _clock: float, _player: bool) -> Variant:
	return null

func on_release(_fight, _ball, _rail: Dictionary) -> bool:
	return false

func pace(_engine, _fight, _ball, _clock: float, _dt: float) -> void:
	pass

# Per-frame map hook called from MapperCheat.step() even while a rail or boss attack is active.
func tick(_engine, _fight, _clock: float, _dt: float) -> void:
	pass

# Audio/chart playback speed multiplier for map-specific transitions/freeze-frames (1.0 = normal speed).
func time_rate(_engine) -> float:
	return 1.0
