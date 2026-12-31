extends RefCounted

# Health in percentage points, time in song seconds. Reference rules:
# ppy/osu OsuHealthProcessor and DrainingHealthProcessor (no mods).
var difficulty: float
var rate := 0.0
var first := 0.0
var last := 0.0
var breaks: Array[Vector2] = []
var combo_bonus := 7.0

# Stage 20 tuning knob: effective HP tier shown on HUD & Emotional-Elevator tuning presets.
# DESIGN LAW (owner, 2026-12-29): Stage 20 uses the Mode Extra "emotional elevator" HP feel (logical punishment
# on misses/goals, dynamic climb on 300s/FCs), softer on the hardest Pong Kiai / heavy-jump passages without altering
# gameplay, and fair on 2-Key 100s (light heal so human accuracy swings breathe instead of nuking).
# Official validated Stage 20 HP default (owner, 2026-12-29): HP 5.2 emotional elevator,
# with debug comparison presets (0 = DOUX 4.5, 1 = DEFAUT 5.2, 2 = MOYEN 5.5, 3 = DUR 6.5).
const S20_HP_EFFECTIVE := 5.2
const S20_PONG_DRAIN := 2.9
const S20_PONG_300 := 9.3
const S20_PONG_FC := 10.6
const S20_PONG_SMASH := 6.6
const S20_PONG_100 := -7.1
const S20_PONG_100_STREAK := -9.8
const S20_PONG_MISS := -18.2
const S20_PONG_GOAL := -31.6
const S20_HARD_PONG_DRAIN := 1.7
const S20_HARD_PONG_300 := 11.3
const S20_HARD_PONG_100 := -3.9
const S20_HARD_PONG_MISS := -11.8
const S20_HARD_PONG_GOAL := -22.2
# Gentle mercy HP for the brutal 141-162s non-Kiai stream/jump storm in Pong #2 (owner log analysis, 2026-12-29):
# stays active past 162s while recovering and snaps back to normal HP the instant the player reaches full HP (100%).
const S20_SOFT_PONG_START := 141.0
const S20_SOFT_PONG_END := 162.0
const S20_SOFT_PONG_DRAIN := 1.1
const S20_SOFT_PONG_300 := 12.5
const S20_SOFT_PONG_100 := -1.5
const S20_SOFT_PONG_MISS := -9.0
const S20_SOFT_PONG_GOAL := -18.0
const S20_RX_DRAIN := 1.6
const S20_RX_300 := 4.0
const S20_RX_COMBO_END := 4.0
const S20_RX_100 := 1.05
const S20_RX_50 := -2.0
const S20_RX_MISS := -12.8
const S20_RX_TICK_HIT := 1.35
const S20_RX_TICK_MISS := -3.55

const S20_PRESETS := [
	{
		"btn": "DOUX (4.5)", "col": "#3dffb0", "hp_eff": 4.5,
		"pong_drain": 2.2, "pong_300": 10.0, "pong_fc": 12.0, "pong_smash": 8.0,
		"pong_100": -5.0, "pong_100_streak": -7.0, "pong_miss": -14.0, "pong_goal": -26.0,
		"hard_drain": 1.2, "hard_300": 12.0, "hard_100": -2.5, "hard_miss": -9.0, "hard_goal": -18.0,
		"rx_drain": 1.2, "rx_300": 4.5, "rx_combo_end": 4.5, "rx_100": 1.4, "rx_50": -1.0, "rx_miss": -10.0,
		"rx_tick_hit": 1.5, "rx_tick_miss": -2.5,
	},
	{
		"btn": "DEFAUT (5.2)", "col": "#35e0ff", "hp_eff": S20_HP_EFFECTIVE,
		"pong_drain": S20_PONG_DRAIN, "pong_300": S20_PONG_300, "pong_fc": S20_PONG_FC, "pong_smash": S20_PONG_SMASH,
		"pong_100": S20_PONG_100, "pong_100_streak": S20_PONG_100_STREAK, "pong_miss": S20_PONG_MISS, "pong_goal": S20_PONG_GOAL,
		"hard_drain": S20_HARD_PONG_DRAIN, "hard_300": S20_HARD_PONG_300, "hard_100": S20_HARD_PONG_100, "hard_miss": S20_HARD_PONG_MISS, "hard_goal": S20_HARD_PONG_GOAL,
		"rx_drain": S20_RX_DRAIN, "rx_300": S20_RX_300, "rx_combo_end": S20_RX_COMBO_END, "rx_100": S20_RX_100, "rx_50": S20_RX_50, "rx_miss": S20_RX_MISS,
		"rx_tick_hit": S20_RX_TICK_HIT, "rx_tick_miss": S20_RX_TICK_MISS,
	},
	{
		"btn": "MOYEN (5.5)", "col": "#ffd23f", "hp_eff": 5.5,
		"pong_drain": 3.2, "pong_300": 9.0, "pong_fc": 10.0, "pong_smash": 6.0,
		"pong_100": -8.0, "pong_100_streak": -11.0, "pong_miss": -20.0, "pong_goal": -34.0,
		"hard_drain": 1.9, "hard_300": 11.0, "hard_100": -4.5, "hard_miss": -13.0, "hard_goal": -24.0,
		"rx_drain": 1.8, "rx_300": 3.8, "rx_combo_end": 3.8, "rx_100": 0.9, "rx_50": -2.5, "rx_miss": -14.0,
		"rx_tick_hit": 1.3, "rx_tick_miss": -4.0,
	},
	{
		"btn": "DUR (6.5)", "col": "#ff5263", "hp_eff": 6.5,
		"pong_drain": 4.5, "pong_300": 8.5, "pong_fc": 9.0, "pong_smash": 5.0,
		"pong_100": -12.0, "pong_100_streak": -16.0, "pong_miss": -26.0, "pong_goal": -44.0,
		"hard_drain": 2.8, "hard_300": 10.5, "hard_100": -7.5, "hard_miss": -18.0, "hard_goal": -30.0,
		"rx_drain": 2.5, "rx_300": 3.4, "rx_combo_end": 3.5, "rx_100": 0.3, "rx_50": -4.5, "rx_miss": -18.0,
		"rx_tick_hit": 1.1, "rx_tick_miss": -5.5,
	},
]

static var s20_tier: int = 1

static func set_s20_tier(tier: int) -> void:
	s20_tier = clampi(tier, 0, S20_PRESETS.size() - 1)

static func s20_preset(tier: int = -1) -> Dictionary:
	var idx: int = s20_tier if tier < 0 else tier
	return S20_PRESETS[clampi(idx, 0, S20_PRESETS.size() - 1)]

static func s20_hp_effective(tier: int = -1) -> float:
	return float(s20_preset(tier)["hp_eff"])

# Base HP handed to _init(): Stage 20 ignores the map value so its effective HP matches the selected preset.
static func base_hp(map_hp: float, s20_map: bool) -> float:
	return s20_hp_effective() - 1.0 if s20_map else map_hp

func _range(low: float, mid: float, high: float) -> float:
	return lerpf(low, mid, difficulty / 5.0) if difficulty <= 5.0 else lerpf(mid, high, (difficulty - 5.0) / 5.0)

func _init(base: float, notes: Array, spins: Array, pauses: Array, lag: float) -> void:
	difficulty = clampf(base + 1.0, 0.0, 10.0)
	var events: Array = []
	for n in notes:
		events.append([n.T, 3.0])
		if not n.has("P"):
			continue
		for t in n.ticks:
			events.append([t, 1.5])
		for edge in range(1, n.times + 1):
			events.append([lerpf(n.T, n.z, float(edge) / n.times), 2.0])
	for sp in spins:
		events.append([sp.t1, 3.0])
	if events.is_empty():
		return
	events.sort()
	first = events[0][0]
	if not spins.is_empty():
		first = minf(first, spins[0].t0)
	last = events[-1][0]
	# A declared break spans the whole gap between the surrounding objects.
	for pause in pauses:
		var a := first
		var b := last
		for n in notes:
			var end := maxf(n.T, n.z)
			if end <= pause[0] / 1000.0 + lag:
				a = end
			if n.T >= pause[1] / 1000.0 + lag:
				b = n.T
				break
		for sp in spins:
			if sp.t1 <= pause[0] / 1000.0 + lag:
				a = maxf(a, sp.t1)
			if sp.t0 >= pause[1] / 1000.0 + lag:
				b = minf(b, sp.t0)
		breaks.append(Vector2(a, b))
	if events.size() < 2:
		return
	# Simulate perfect play without combo or spinner bonuses, sampling HP before each hit.
	var previous := first
	for e in events:
		var t: float = e[0]
		e[0] = active_seconds(previous, t)
		previous = t
	var target := _range(99.0, 90.0, 40.0)
	var step := 100000.0
	rate = step
	for iteration in 31:
		var hp := 100.0
		var lowest := hp
		for e in events:
			hp -= rate * e[0]
			lowest = minf(lowest, hp)
			if lowest < 0.0:
				break
			hp = minf(100.0, hp + e[1])
		if absf(lowest - target) <= 1.0:
			break
		step *= 0.5
		rate += step * signf(lowest - target)

func active_seconds(start: float, end: float) -> float:
	var a := maxf(first, start)
	var b := minf(last, end)
	var elapsed := b - a
	for pause in breaks:
		elapsed -= maxf(0.0, minf(b, pause.y) - maxf(a, pause.x))
	return maxf(0.0, elapsed)

func judgement(grade: int, combo_end: bool) -> float:
	var gain := 3.0
	match grade:
		0:
			combo_bonus = 3.0
			return _range(-3.0, -12.5, -20.0)
		50:
			combo_bonus = 3.0
			gain = 0.2
		100:
			combo_bonus = minf(combo_bonus, 5.0)
			gain = 1.1
	return finish(gain, combo_end)

func slider_part(hit: bool, tick: bool, tail: bool, combo_end: bool = false) -> float:
	if not hit:
		combo_bonus = minf(combo_bonus, 5.0)
		return 0.0 if tail else _range(-2.0, -7.5, -14.0)
	return finish(1.5 if tick else 2.0, combo_end)

func finish(gain: float, combo_end: bool) -> float:
	if combo_end and gain > 0.0:
		gain += combo_bonus
	return gain
