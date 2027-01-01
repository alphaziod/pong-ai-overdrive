class_name B01Hp
extends RefCounted

# Balanced player HP presets for Bonus 01 (`b01`, neutral ID).
# Tier 0 ("DEFAUT") is the balanced live default; Tiers 1..5 ("-1" .. "-5") are 5 progressively softer HP levels
# selectable exclusively in the Debug menu (`shop_ui.gd`) for live playtest calibration.
const PRESETS: Array[Dictionary] = [
	{
		"btn": "DEFAUT", "col": "#35e0ff",
		"hp_300": 8.5, "hp_fc": 10.0, "hp_smash": 6.0,
		"hp_100": -8.0, "hp_100_streak": -11.0, "hp_miss": -18.0, "hp_goal": 28,
	},
	{
		"btn": "LVL -1", "col": "#3dffb0",
		"hp_300": 9.5, "hp_fc": 11.0, "hp_smash": 7.0,
		"hp_100": -6.0, "hp_100_streak": -8.5, "hp_miss": -14.5, "hp_goal": 24,
	},
	{
		"btn": "LVL -2", "col": "#7cff6b",
		"hp_300": 10.5, "hp_fc": 12.0, "hp_smash": 8.0,
		"hp_100": -4.5, "hp_100_streak": -6.5, "hp_miss": -11.5, "hp_goal": 20,
	},
	{
		"btn": "LVL -3", "col": "#ffd23f",
		"hp_300": 11.5, "hp_fc": 13.0, "hp_smash": 9.0,
		"hp_100": -3.0, "hp_100_streak": -4.5, "hp_miss": -9.0, "hp_goal": 16,
	},
	{
		"btn": "LVL -4", "col": "#ff9a3d",
		"hp_300": 12.5, "hp_fc": 14.0, "hp_smash": 10.0,
		"hp_100": -1.5, "hp_100_streak": -2.5, "hp_miss": -6.5, "hp_goal": 13,
	},
	{
		"btn": "LVL -5", "col": "#ff66ab",
		"hp_300": 14.0, "hp_fc": 16.0, "hp_smash": 11.0,
		"hp_100": 0.0, "hp_100_streak": -1.0, "hp_miss": -4.5, "hp_goal": 10,
	},
]

static var tier: int = 0

static func set_tier(idx: int) -> void:
	tier = clampi(idx, 0, PRESETS.size() - 1)

static func preset(idx: int = -1) -> Dictionary:
	var use_i: int = tier if idx < 0 else idx
	return PRESETS[clampi(use_i, 0, PRESETS.size() - 1)]
