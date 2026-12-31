class_name MapperCheat
extends BossCheat

const Rhythm = preload("res://scripts/cheats/mapper/rhythm.gd")
const Rails = preload("res://scripts/cheats/mapper/rails.gd")
const Attacks = preload("res://scripts/cheats/mapper/attacks.gd")
const PlayerReverses = preload("res://scripts/cheats/mapper/player_reverses.gd")
const Returns = preload("res://scripts/cheats/mapper/returns.gd")
const Judgments = preload("res://scripts/cheats/mapper/judgments.gd")
const Transitions = preload("res://scripts/cheats/mapper/transitions.gd")
const Chart = preload("res://scripts/cheats/mapper/chart.gd")
const Relax = preload("res://scripts/cheats/mapper/relax.gd")
const S20Visuals = preload("res://scripts/cheats/mapper/s20_visuals.gd")
const Arena = preload("res://scripts/cheats/mapper/arena.gd")
const TransitionView = preload("res://scripts/cheats/mapper/transition_view.gd")
const RelaxView = preload("res://scripts/cheats/mapper/relax_view.gd")
const Catalog = preload("res://scripts/cheats/maps/catalog.gd")
const MapBehavior = preload("res://scripts/cheats/maps/map_behavior.gd")
const S20 = preload("res://scripts/cheats/maps/s20_stage.gd")
static var behavior: MapBehavior = Catalog.MAPS[0].new()

static func chart_rows() -> Array:
	return _data.get("MOVE_RX", [])

static func tempos() -> Array:
	return _data.get("TEMPOS", [])

# Keep module preloads local to the delegates so the public constant map stays unchanged.

# ============================================================================
# DESIGN LAW (owner, 2026-12-29 — READ BEFORE TOUCHING ANY DIFFICULTY/SPEED):
# This game MUST be HARD — NEVER easy mode, and NEVER untankable/impossible!
# - NEVER create slow floaters / easy balls (no >0.45s lazy straight balls in Stage 20).
# - NEVER create sub-human untankable RNG teleports (no 0.12s 1000 px/s blind wall snaps).
# - Difficulty MUST come from MECHANICS and SHARP, LOGICAL, FAST, READABLE RETURNS
#   that reward genuine skill, reading, timing, and reflexes!
# ============================================================================

# Intentional (owner, 2026-12-29): fixed ±38 ms 300 window across all Pong phases (constant muscle memory; RX/RELAX keep OD 9.5).
const GREAT_TABLE: Array[float] = [0.038, 0.038, 0.038, 0.038, 0.038, 0.038, 0.038]
const WILD: float = 0.24
const R_NORMAL: float = 17.0
# RELAX is the real map on the whole screen: one scale for the places, the circles and the sliders, so nothing is out of shape.
const OSU: float = 0.56
static var BIG: float = 36.48 * OSU
const OSU_X: float = 200.0 - 256.0 * OSU
const OSU_Y: float = 128.0 - 192.0 * OSU
# Intentional (owner, 2026-12-29): one unified standardized osu! cursor size across Pong, RELAX, 2-Key, and all transitions
# (balanced between lazer 0.35 = 30.6 px and old Pong ball = 41.2 px: agile for aiming, crisp & readable as the Pong ball).
const STD_CURSOR_W: float = 34.5
const CURSOR_W: float = STD_CURSOR_W
const RX_CURSOR_W: float = STD_CURSOR_W
const GEARS: Array[float] = [3.0, 2.5, 2.0]
# The map being played (MapPack.info). These are the values of Make a Move, use_map() puts the ones of another map.
static var B: float = 0.296237780191567
static var G: float = 3.422
static var LAG: float = 0.027
static var FROM: float = 9.346
static var LEN: float = 39.548119
static var CUE: float = 30.675
static var KIAI: float = 30.649
static var KIAI_END: float = 48.719
static var KIAIS: Array = [[30.649, 39.536], [40.128, 48.719]]
static var SLOW: float = 364.0 / (3.0 * B)
# Keep slower charts on their own beat while matching the ball speed of Make a Move.
static var PACE: float = 1.0
const STD_AR: float = 9.5 # Intentional (owner, 2026-12-29): standardized AR 9.5 (Stage 20's AR) across all maps
static var AR: float = STD_AR
static var CS: float = 4.0
const STD_OD: float = 9.4 # Intentional (owner, 2026-12-31): standardized OD 9.4 across all Extra/RELAX maps for crisp timing
static var OD: float = STD_OD
static var DIFF: String = "TOP DIFF"
const REST: int = 3
# Intentional (owner, 2026-12-26): the head of a reverse slider is clicked like a circle, and that decides how the ball comes back.
# 300: the ball as it should be. 100: a hard shot. MISS: a huge one, and it burns (2 PV). Same path each time, shown by the arrow.
const MINE: Array[float] = [1.0, 1.26, 1.62]
# Intentional (owner): his own sliders shoot a little less hard than the 100 of a reverse (1.3), by level. The arrow shows the path during the whole ride.
# Intentional (owner, 2026-12-26): his shots get harder during the whole fight, up to LONG_RUN exchanges, and each map has its own top.
# AIR: seconds from his shot to the player, at the start and at the top. TELL: how long the arrow is seen before the shot, once he is hot;
# 0 = from the start of the attack. The two together never go under 0.42 s, his rule.
const LONG_RUN: float = 12.0 # 20, then 17: the same top, but the start was too simple for too long
static var AIR: Array[float] = [0.44, 0.3]
static var TELL: float = 0.0
# Intentional (owner, Step 2): reverse slider heads use the same 300 window as circles (no hidden 0.7x penalty).
const HEAD_OD: float = 1.0
const MINE_COL: Array[String] = ["#ffffff", "#ff9a3d", "#ff3b4f"]
static var RX0: float = 27.006
static var OUT: float = 22.54 # Intentional (owner): the whole drop, down to the last circle
const SKIN_COLS: Array[String] = ["#e4cfa0", "#b99bf6", "#87dcaa", "#fface5"]
const SKIN_BORDER: String = "#5a6984"
const SOFT: String = "#a4a9b8" # the white parts of the skin, under the level that makes a halo
static var _data: Dictionary = {}
# Intentional (owner, 2026-12-26): a map is played as it is written, Make a Move too. Half beats at every level, each slider at its own size
# and its own speed, and a long one only where the map has a long one. He attacks with the runs of the map. The wave stays, in Make a Move only.
const TRUE_K: float = 0.62 # from the pixels of osu! to the field
const LONG_PX: float = 100.0
const CHAIN: Array[int] = [3, 4, 4, 5, 5]

var radius: float = R_NORMAL
var osu: Dictionary = {}
var rx: Dictionary = {}
var mods: Dictionary = {}
var force: Variant = null # null, true, false, "rx"
var only: String = "" # optional slider family name for tests

var _kiai_env: float = 0.0
var _kiai_prev_now: float = -1.0
var _dyn_pace: float = 1.0 # smoothly follows Kiai + local note spacing (0.76x soft outside drops .. 1.19x big-jump Kiai)
# Refresh cadence (seconds) for local_spacing() pace evaluation so 260 Hz ticks do not allocate Array[Vector3] every sub-step.
const PACE_CACHE_STEP_SEC: float = 0.04
var _pace_cache_c: float = -999.0
var _pace_cache_val: float = 1.0
var _pace_cache_key: String = ""
# Active held Pong tap keys for osu!lazer multi-key slider hold handoff (K1 -> K2 overlap never drops slider hold).
var _pong_held_keys: Array[int] = []
var _last_swing_key: int = KEY_SPACE

func press_pong_key(key: int) -> void:
	if key == KEY_NONE:
		return
	_last_swing_key = key
	if not s20.is_empty():
		s20["swing_key"] = key
	if not _pong_held_keys.has(key):
		_pong_held_keys.append(key)

func _cached_pace_target(c: float) -> float:
	if _pace_cache_key != MapPack.current or absf(c - _pace_cache_c) >= PACE_CACHE_STEP_SEC:
		_pace_cache_key = MapPack.current
		_pace_cache_c = c
		_pace_cache_val = pace_target(c)
	return _pace_cache_val

static func ball_court_at(b: PongBall, c: float) -> Vector2:
	return preload("mapper/path_geometry.gd").ball_court_at(b, c)

# Next major Kiai drop (>= 2.5 s) in clock time `c` within (0.04, horizon] seconds, or -1.0 if none.
func _next_drop(c: float, horizon: float = 1.9) -> float:
	if KIAIS.is_empty():
		return -1.0
	var tc: float = turn_time(c)
	var base: float = c - tc
	var best: float = 1e9
	for lap in [0, 1]:
		var shift: float = base + float(lap) * LEN
		for r in KIAIS:
			var a: float = float(r[0])
			var b: float = float(r[1])
			if b - a < 2.5:
				continue
			var s0: float = a + LAG
			if s0 > FROM + LEN - 0.02 or (lap > 0 and s0 < FROM - 0.02):
				continue
			var kt: float = s0 + shift
			var rem: float = kt - c
			if rem > 0.04 and rem <= horizon and kt < best:
				best = kt
	return best if best < 1e8 else -1.0

# Subtle, imperceptible ball speed steering before a Kiai drop so the next boss attack or player rail
# lands its first hitcircle RIGHT on the exact beat for natural musical emphasis.
func _steer_drop(b: PongBall, c: float, way: int, v_base: float, is_chill: bool) -> float:
	var k_at: float = _next_drop(c, 1.85)
	if k_at < 0.0:
		return v_base
	# Boss attack starts ~0.18 s after reaching x=340; player rail starts ~0.44 s after reaching x=24.
	var dist: float = maxf(12.0, 340.0 - b.x) if way > 0 else maxf(12.0, b.x - 24.0)
	var lead: float = 0.18 if way > 0 else 0.44
	var rem_t: float = k_at - lead - c
	var lo_v: float = maxf(SLOW * 0.68, v_base * (0.82 if is_chill else 0.88))
	var hi_v: float = minf(680.0, v_base * (1.24 if is_chill else 1.15))
	if rem_t > 0.10:
		var v_need: float = dist / rem_t
		if v_need >= lo_v and v_need <= hi_v:
			return lerpf(v_base, v_need, 0.72 if is_chill else 0.62)
		# If direct arrival is too soon, check a natural 2-leg bounce so the NEXT return lands on the drop!
		var other_lead: float = 0.44 if way > 0 else 0.18
		var rem_two: float = k_at - other_lead - c
		if rem_two > 0.45:
			var v_two: float = (dist + 316.0) / rem_two
			if v_two >= lo_v and v_two <= hi_v:
				return lerpf(v_base, v_two, 0.62)
		return clampf(v_need, v_base * 0.88, v_base * 1.14)
	return v_base

static func is_kiai_song(t_song: float) -> bool:
	for r in KIAIS:
		if t_song >= float(r[0]) - 0.015 and t_song < float(r[1]):
			return true
	return false

static func kiai_onset_song(t_song: float) -> float:
	for r in KIAIS:
		var a: float = float(r[0])
		if t_song >= a - 0.015 and t_song < minf(float(r[1]), a + 0.24):
			return 1.0 - clampf((t_song - a) / 0.24, 0.0, 1.0)
	return 0.0

static func _before_ms(row: Array, ms: float) -> bool:
	return float(row[0]) < ms

func _rail_space_k(c: float) -> float:
	return Rhythm.rail_space_k(self, c)

func pace_target(c: float) -> float:
	return Rhythm.pace_target(self, c)

func kiai_level(s: OverdriveFight) -> float:
	if osu.is_empty() or s == null or s.over:
		return 0.0
	var c: float = clock_time(s)
	var t_song: float = ((0.0 if is_manual_song() else RX0) + ((c - float(rx["c0"])) if s.song_clock_live else float(rx.get("c", 0.0))) - LAG) if is_rx_active() else (turn_time(c) - LAG)
	if not is_kiai_song(t_song):
		return 0.0
	var u: float = fposmod((c - G) / maxf(0.1, B), 1.0)
	var beat_p: float = pow(1.0 - u, 1.7)
	var onset: float = kiai_onset_song(t_song)
	return clampf(0.32 + 0.68 * beat_p + 0.45 * onset, 0.0, 1.0)

static func use_map(m: Dictionary) -> void:
	_data = {}
	behavior = Catalog.create(m.key)
	B = float(m["beat"])
	G = float(m["g"])
	LAG = float(m["lag"])
	FROM = float(m["from"])
	LEN = behavior.loop_length(m)
	CUE = float(m["drop"])
	KIAI = float(m["kiai"])
	KIAI_END = float(m["kiai_end"])
	KIAIS = m.get("kiais", [[KIAI, KIAI_END]])
	PACE = float(m.get("pace", 1.0))
	SLOW = 364.0 * PACE / (3.0 * B)
	RX0 = float(m["rx"])
	OUT = float(m["out"])
	AR = STD_AR # standardized AR 9.5 (Stage 20's AR) across all maps
	CS = clampf(float(m["cs"]), 2.0, 7.0)
	OD = STD_OD # standardized OD 9.5 across all maps
	BIG = (54.4 - 4.48 * CS) * OSU
	AIR.assign(m["air"])
	TELL = float(m["tell"])
	DIFF = behavior.difficulty(m)

static func _ensure_data() -> void:
	if not _data.is_empty():
		return
	var txt: String = FileAccess.get_file_as_string("res://assets/data/mapper_data.json")
	if not txt.is_empty():
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			_data = parsed
	if MapPack._on_disk(MapPack.current) and MapPack.ready(): # the map comes from the .osz of the player
		_data.merge(MapPack.data(), true)

func id() -> String:
	return "mapper"

func display_name() -> String:
	return "MAP GENEREE"

func intro_line() -> String:
	return "JE GENERE DES MAPS OSU. LA TIENNE EST INJOUABLE."

func boss_title() -> String:
	return "MAPPEUR SANS MAINS"

func hack_line() -> String:
	return "+ BEATMAP.GENERE()"

# Intentional (owner): his own ramp, like every boss. It starts readable, goes up every 2 exchanges, hit or missed, and
# never comes down. Before, it followed his place in the run: fought first or alone he stayed at the easiest all along.
const DIFFS: Array[String] = ["", "DIFF : HARD", "DIFF : INSANE", "DIFF : EXTRA", "DIFF : TOP DIFF"]
const RANKS: Array[int] = [0, 2, 4, 6, 6] # what each step is worth on the web's scale (approach, timing, traps)
const GEAR_MIN: Array[int] = [0, 0, 1, 2, 2]
const CIRCLES: Array[int] = [3, 4, 4, 5, 6]
const REVERSE: Array[float] = [0.05, 0.07, 0.09, 0.1, 0.11] # rare, like in the maps
# --- Configurable Mode Extra regular-map boss lethality parameters (single-variable tuning) ---
# Balanced sweet spot between old 615ms floaters and nuclear 280ms railguns: crisp, athletic, human-readable (~430-485ms).
# Target boss shot flight time (seconds) on regular Mode Extra maps in Kiai drops vs calm passages.
const EXTRA_BOSS_AIR_KIAI_SEC: float = 0.220
const EXTRA_BOSS_AIR_CALM_SEC: float = 0.245
# Backward-compatible alias kept for callers/tests inspecting the primary Kiai target flight time.
const EXTRA_BOSS_AIR_SEC: float = EXTRA_BOSS_AIR_KIAI_SEC
# Horizontal speed ceiling (px/s) on regular Mode Extra boss shots.
const EXTRA_BOSS_MAX_VX_PX: float = 1040.0
# Directional arrow telegraph windows (seconds before launch) on regular Mode Extra maps.
# Kept clearly readable on rare circle-ending fallbacks (~470ms Kiai / ~525ms calm / ~430ms punish); sliders show their curve directly.
const EXTRA_TELL_KIAI_SEC: float = 0.250
const EXTRA_TELL_CALM_SEC: float = 0.280
const EXTRA_TELL_PUNISH_SEC: float = 0.230
const EXTRA_TELL_MIN_READ_SEC: float = 0.470
# Backward-compatible alias for minimum Mode Extra telegraph window.
const EXTRA_TELL_MIN_SEC: float = EXTRA_TELL_KIAI_SEC
# Reverse-slider ("MINE") spawn probability per eligible player bounce on regular Mode Extra maps.
const EXTRA_REVERSE_PROB: float = 0.18
# Intentional (owner, 2026-12-29): pressure ramp per consecutive FC in a rally (outside drops 20% + 5%/FC, Kiai 45% + 10%/FC).
# Slow 1/1 patterns never score and never increment the FC pressure streak.
const GIVE_CALM_BASE: float = 0.20
const GIVE_CALM_STEP: float = 0.05
const GIVE_KIAI_BASE: float = 0.45
const GIVE_KIAI_STEP: float = 0.10
const HUNDREDS: Array[float] = [0.15, 0.08, 0.02] # how often he lets it through with 1, 2, 3 hundreds or more
const AWAY: Array[float] = [64.0, 50.0, 36.0] # and how far from his paddle it lands

var turns: int = 0 # exchanges since the beginning of the fight
var map_from: int = 0 # and at the beginning of this map: the second one of a match has its own climb for his shots
var called: int = 0 # the last step he shouted
var spread_last: bool = false # the last run had circles to push apart
var _last_series_slow: bool = false # true when the last _series() produced a slow 1/1 pattern (never scores / no FC ramp)
var heat: int = 0
var extra_hits: Array[int] = [0, 0, 0] # cumulative 300 / 100 / miss across Mode Extra run for osu! Fail Result Screen
var extra_max_combo: int = 0

func new_fight() -> void: # a lost heart does not calm him down, a new boss does
	turns = 0
	map_from = 0
	heat = 0
	called = 0
	extra_hits = [0, 0, 0]
	extra_max_combo = 0
	_pong_held_keys.clear()
	_last_swing_key = KEY_SPACE
	_pace_cache_c = -999.0

func _heat_up(s: OverdriveFight) -> void:
	if s.extra_rush:
		heat = 4
		return
	var h: int = s.level()
	if s.ai_id == "mapper":
		h = mini(4, 1 + turns / 2 + (1 if s.get_rank() > 2 else 0)) # one step higher from the first ball (owner, 2026-12-26)
		if s.rage:
			h = maxi(h, 3)
	if s.ai_id == "mapper" and turns in [8, int(LONG_RUN)] and turns != called: # past his last step he still grows
		called = turns
		s.emit_word("DIFF : 8 ETOILES" if turns < int(LONG_RUN) else "DIFF : 9 ETOILES", "#ff3b4f", 3.0, 96.0)
		s.shake = maxf(s.shake, 0.45)
	if h <= heat and s.ai_id == "mapper":
		return
	heat = h
	if s.ai_id == "mapper" and turns > 0:
		s.emit_word(DIFFS[heat], "#ff66ab", 3.0, 96.0)
		s.shake = maxf(s.shake, 0.35)

# 0 to 1: how far his shots have grown. Never goes down, like his difficulty.
func grow(s: OverdriveFight) -> float:
	if s.extra_rush:
		return 1.0
	return clampf(maxf(float(turns - map_from) / LONG_RUN, float(heat) * 0.1 + (0.1 if s.rage else 0.0)), 0.0, 1.0)

# How much faster than v he shoots from there. Same path: only the speed changes.
func _power(s: OverdriveFight, x: float, v: float, _far: float = 0.0) -> float:
	if s.extra_rush and s20.is_empty() and not s.b01_mode:
		var in_kiai_now: bool = is_kiai_song(turn_time(clock_time(s)) - LAG)
		var target_air: float = EXTRA_BOSS_AIR_KIAI_SEC if in_kiai_now else EXTRA_BOSS_AIR_CALM_SEC
		var extra_air: float = minf(lerpf(AIR[0], AIR[1], grow(s)), target_air)
		return minf(EXTRA_BOSS_MAX_VX_PX, (x - 24.0) / extra_air) / v
	return minf(950.0, (x - 24.0) / lerpf(AIR[0], AIR[1], grow(s))) / v

# Bounds for vy that allow at most 1 clean wall bounce (never 2+ pinball bounces) landing inside [top_y+10, low_y-10].
static func bank_bounds(s: OverdriveFight, y: float, air: float) -> Vector2:
	var yt: float = s.top_y + 4.0
	var yb: float = s.low_y - 4.0
	var safe_air: float = maxf(0.12, air)
	var vy_min: float = (2.0 * yt - y - (yb - 10.0)) / safe_air
	var vy_max: float = (2.0 * yb - y - (yt + 10.0)) / safe_air
	return Vector2(vy_min, vy_max)

# The arrow of his shot is on the screen. On Mode Extra, reveal late (~175-205 ms before release, ~365-420 ms total read)
# so osu! players must read angles and bank shots on real reflexes instead of camping 600 ms early.
func _told(s: OverdriveFight, p: Dictionary, c: float) -> bool:
	if p.has("feint"):
		return float(p["T1"]) - c < float(p["feint"])
	var t_rel: float = float(p["T1"])
	if s.b01_mode:
		return t_rel - c < 0.32 # crisp 320 ms telegraph ahead of B01's 1000-1150 px/s cross-court boss lasers
	if not s20.is_empty():
		return t_rel - c < 0.28 # crisp directional telegraph right before Stage 20's fast boss release
	var is_extra_reg: bool = s.extra_rush and s20.is_empty() and not s.b01_mode
	if is_extra_reg:
		# Why (owner invariant): circle-ending attacks have no slider body to telegraph their exit angle,
		# so show their directional arrow immediately from the start of the attack (zero surprise blind directions).
		if p.has("chain") and not (p["R"] as Array).is_empty() and not (p["R"][-1] as Dictionary).has("slide"):
			return true
		var ex_e: float = float(p["P"][-1][0]) if p.has("P") and not (p["P"] as Array).is_empty() else 240.0
		var air_e: float = maxf(0.19, (ex_e - 24.0) / maxf(1.0, absf(float(p.get("vx", 820.0)))))
		if bool(p.get("punish", false)):
			return t_rel - c < maxf(EXTRA_TELL_PUNISH_SEC, 0.430 - air_e)
		if is_kiai_song(turn_time(t_rel) - LAG):
			return t_rel - c < maxf(EXTRA_TELL_KIAI_SEC, EXTRA_TELL_MIN_READ_SEC - air_e)
		return t_rel - c < maxf(EXTRA_TELL_CALM_SEC, (EXTRA_TELL_MIN_READ_SEC + 0.055) - air_e)
	if grow(s) >= 0.4 and is_kiai_song(turn_time(t_rel) - LAG):
		var ex: float = float(p["P"][-1][0]) if p.has("P") and not (p["P"] as Array).is_empty() else 220.0
		var air_s: float = maxf(0.20, (ex - 24.0) / maxf(1.0, absf(float(p.get("vx", 500.0)))))
		var late_tell: float = maxf(0.38, 0.62 - air_s)
		return t_rel - c < late_tell
	return TELL <= 0.0 or grow(s) < 0.4 or t_rel - c < TELL

func rank(s: OverdriveFight) -> int:
	return maxi(RANKS[heat], s.get_rank() if s.ai_id == "mapper" else 0)

func get_gear() -> int:
	return maxi(int(osu.get("gear", 0)), GEAR_MIN[heat])

func is_rx_active() -> bool:
	return not rx.is_empty()

func _tape_t() -> float:
	return float(mods["tape"]["t"]) if mods.has("tape") else -1.0

func great(s: OverdriveFight) -> float:
	if behavior != null and behavior.custom_great > 0.0:
		return behavior.custom_great
	return GREAT_TABLE[mini(6, rank(s))]

func late(s: OverdriveFight) -> float:
	return great(s) + 0.05

func early(s: OverdriveFight) -> float:
	return great(s) + 0.07

func top_speed(s: OverdriveFight, more: int = 0) -> float:
	var idx: int = mini(2, get_gear() + more)
	return minf(615.0, 364.0 * PACE / (GEARS[idx] * B))

# Intentional (owner, 2026-12-26: "we lost the satisfaction, the fluid and fast exchanges, it lacks mashing"): the series of the player and the shot
# that ends it go at one speed, but a high one. A constant speed must never mean a slow one: that made every jump short and soft.
const RUSH: Array[float] = [1.25, 1.35]
func rush(s: OverdriveFight) -> float:
	return minf(700.0, top_speed(s) * lerpf(RUSH[0], RUSH[1], grow(s)))

func tempo(s: OverdriveFight, v: float, more: int = 0) -> float:
	return clampf(v, SLOW, top_speed(s, more))

func spit(s: OverdriveFight) -> float:
	return minf(520.0, top_speed(s))

func room_time(_s: OverdriveFight) -> float:
	return maxf(B * 1.5 / PACE, 0.44)

func exit_speed(s: OverdriveFight, x: float) -> float:
	var t: float = room_time(s)
	var limit_v: float = spit(s) * 1.04
	while (x - 24.0) / t > limit_v:
		t += B * 0.5
	return (x - 24.0) / t

static func ar_pre() -> float:
	return 1.2 - 0.15 * (AR - 5.0)

func pre_time(s: OverdriveFight) -> float:
	return 1.2 - 0.15 * (3.0 + float(rank(s)) * 0.3)

func clock_time(s: OverdriveFight) -> float:
	if not s20.is_empty():
		return maxf(s20.time, s.song_heard_time) if s.song_clock_live else s20.time
	if behavior != null and behavior.use_linear_clock:
		return s.song_heard_time
	return s.song_clock(osu, "move", CUE)

func turn_time(c: float) -> float:
	if c < FROM:
		return c
	return FROM + fposmod(c - FROM, LEN)

static func fold_y(y: float, vy: float, t: float) -> float:
	var u: float = fposmod(y + vy * t - 50.0, 384.0)
	return 50.0 + (384.0 - u if u > 192.0 else u)

# The beat and its origin in the current lap, including tempo changes in the chart.
func beat_grid(t: float) -> Vector2:
	var here := turn_time(t)
	var points: Array = _data.get("TEMPOS", [])
	if points.is_empty():
		return Vector2(G + (t - here), B)
	var active: Vector2 = points.front()
	for point: Vector2 in points:
		if point.x + LAG > here + 0.00001:
			break
		active = point
	return Vector2(active.x + LAG + t - here, active.y)

func next_beat(t: float, d: float = B * 0.5) -> float:
	if _data.get("TEMPOS", []).is_empty():
		var here := turn_time(t)
		return t - here + G + ceilf((here - G) / d - 0.001) * d
	var grid := beat_grid(t)
	var step := grid.y * d / B
	var snapped := grid.x + ceilf((t - grid.x) / step - 0.001) * step
	var next_grid := beat_grid(snapped)
	return next_grid.x if next_grid.x > t and next_grid.x <= snapped else snapped

func file_time(ms: float) -> float:
	return ms / 1000.0 + LAG - RX0

func _leave(s: OverdriveFight, pts: Array, rev: bool, out_v: float) -> Array:
	return Attacks.leave(self, s, pts, rev, out_v)

func notes_between(a: float, z: float, easy: bool = false) -> Array[float]:
	return Rhythm.notes_between(self, a, z, easy)

func _break_at(c: float) -> Dictionary:
	return Rhythm.break_at(self, c)

func calm(t: float) -> bool:
	return Rhythm.calm(self, t)

func _sound_at(t: float) -> bool:
	return Rhythm.sound_at(self, t)

func _tap_at(t: float) -> bool:
	return Rhythm.tap_at(self, t)

# True when clock time t falls inside the map's note-free loop seam hole (see Rhythm.seam_hole).
func in_seam_hole(t: float) -> bool:
	return Rhythm.in_seam_hole(self, t)

# Seconds from clock time t to the end of the loop seam hole; 0.0 outside the hole (see Rhythm.seam_hole).
func seam_hole_left(t: float) -> float:
	return Rhythm.seam_hole_left(self, t)

func _series(lo: float, most: int) -> Array[float]:
	return Rhythm.series(self, lo, most)

func _run(s: OverdriveFight, lo: float, most: int, least: int, speed: float = 0.0) -> Dictionary:
	return Rails.run(self, s, lo, most, least, speed)

static func _place(at: Array, from: int, n: int, slides: Dictionary = {}, fastest: float = 1e9) -> Array:
	return preload("mapper/note_layout.gd").place(at, from, n, slides, fastest)

func window_free(s: OverdriveFight, b: PongBall, a: float, z: float = -1e9) -> bool:
	if not s20.is_empty() and maxf(a, z) >= next_section() - S20_LEAD - 0.06:
		return false
	if behavior.reserve_window(turn_time(a) - LAG, turn_time(maxf(a, z)) - LAG):
		return false
	if z < -1e8:
		z = a
	for o in s.balls:
		if o == b:
			continue
		var op: Variant = o.meta.get("mapper_path", null)
		if op is Dictionary and a < float(op["T1"]) + 0.12 and z > float(op["T0"]) - 0.12:
			return false
		var oq: Variant = o.meta.get("mapper_rail", null)
		if oq is Dictionary:
			for r in oq["R"]:
				if not bool(r["done"]) and float(r["T"]) > a - 0.12 and float(r["T"]) < z + 0.12:
					return false
	return true

# Like in osu!: every group is a new combo, it starts again at 1 with the next colour of the skin.
func next_combo() -> String:
	osu["n"] = int(osu["n"]) + 1
	return SKIN_COLS[(int(osu["n"]) - 1) % 4]

# Intentional (owner, 2026-12-26): only the real sliders of the map being played, the one it plays at that moment of the song.
# The wave is the only extra shape, and only on the map of Sotarks.
const WAVE_ONE_IN: int = 6

# Intentional (owner, 2026-12-26): between the combos the boss finds a way to shoot with the sliders of the map. He plays a phrase, its own notes at
# their own time, and the ball leaves the way the last slider ends, only when that angle is good: it can be read. Two or three sliders at the most,
# one alone when nothing better works. SHOTS are the sliders the owner chose himself. Only for his attacks: the player clicks the regular series.
const PHRASE: int = 5
const PHRASE_FAR: int = 8 # Intentional (owner, 2026-12-26): a combo goes on up to the next real slider of the map rather than end on a circle
const PHRASE_SLIDERS: int = 3
const PHRASE_SPEED: float = 800.0 # the fastest the ball goes along a slider
const PHRASE_OFF: float = 0.3 # radians between the end of the slider and the shot
# Intentional (owner, 2026-12-26): what respects the map most always wins. A pattern may be mirrored or turned, whole, so that its last slider ends toward
# a side: his when the boss shoots, the boss's when the player taps it. Only when that is not enough does the last slider turn alone, around its head.
# [the whole pattern, the last slider alone], radians, from the most faithful to the least.
const BENDS: Array = [[0.0, 0.0], [0.17, 0.0], [-0.17, 0.0], [0.35, 0.0], [-0.35, 0.0], [0.52, 0.0], [-0.52, 0.0], [0.0, 0.17], [0.0, -0.17], [0.0, 0.35], [0.0, -0.35],
	[0.35, 0.35], [-0.35, -0.35], [0.0, 0.52], [0.0, -0.52], [0.0, 0.7], [0.0, -0.7], [0.0, 0.87], [0.0, -0.87]]

# Intentional (owner, 2026-12-26: "very few patterns with the sliders, and some are great"): on his map, the real sliders first. The tiny jump sliders
# are circles there: they filled the count of sliders, and the boss shot with one of them just before a great one. For a real one he may also
# start up to LATE seconds later, so without the notes before it.
const LATE: float = 0.9
const PHRASE_TRIES: int = 6
func _phrase(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	return Attacks.phrase(self, s, b, c)

static func _clutter(R: Array, see: float) -> int:
	return preload("mapper/note_layout.gd").clutter(R, see)

static func _pivot(v: Vector2, head: Vector2, a: float) -> Vector2:
	return preload("mapper/note_layout.gd").pivot(v, head, a)

func _plain(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	return Attacks.plain(self, s, b, c)

func _burst(s: OverdriveFight, b: PongBall, c: float, phrase: Dictionary = {}) -> Variant:
	return Attacks.burst(self, s, b, c, phrase)

func _curve(s: OverdriveFight, b: PongBall, c: float, rev: bool = false) -> Variant:
	return Attacks.curve(self, s, b, c, rev)

# How much a slider lies on itself, 0 to 1. A tight shape under such a wide body was a black lump: nobody could read it.
const LUMP: float = 0.12
static func _lump(all: Array, width: float) -> float:
	return preload("mapper/note_layout.gd").overlap_ratio(all, width)

static func _at_path(p: Dictionary, d: float) -> Vector2:
	return preload("mapper/path_geometry.gd").at_path(p, d)

# One speed for the whole series, close to the one the ball leaves with: a jump that is too short or too long for its time is made longer or shorter,
# in its own direction, and what follows moves with it. So the pattern keeps its shape, and the ball neither brakes nor leaps.
const EVEN_LEAST: float = 0.96
const EVEN_MOST: float = 1.15
const LEANS: Array[float] = [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]
func _rail(s: OverdriveFight, b: PongBall, c: float) -> Variant:
	return Rails.rail(self, s, b, c)

static func leg_position(q: Dictionary, c: float) -> Vector2:
	return preload("mapper/path_geometry.gd").leg_position(q, c)

static func _flow(u: float, out: float) -> float:
	return preload("mapper/path_geometry.gd").flow(u, out)

static func _show(R: Array) -> void:
	preload("mapper/path_geometry.gd").show_slides(R)

static func _on_slide(sl: Dictionary, d: float) -> Vector2:
	return preload("mapper/path_geometry.gd").on_slide(sl, d)

func _pop(x: float, y: float, t_kind: String, col: String = "", num: int = 0) -> void:
	osu["pops"].append({"x": x, "y": y, "t": t_kind, "c": col, "n": num, "a": 0.0})

func _judge(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	Judgments.judge(self, s, b, r)

# ============================================================================
# MAPPERATORINATOR DEDICATED AI & FULL-COMBO MISS INVARIANTS
# Intentional (owner, 2026-12-27 — read before touching Mapper's AI or _release):
#
# PROBLEM THAT USED TO HAPPEN:
# Generic Pong miss logic sets a large `ball.miss` offset (±32 px) so the AI
# stops short of the ball and lets it pass. On Mapperatorinator, that caused
# her to visibly miss/whiff balls landing RIGHT NEXT to her paddle — which
# looks completely broken for an osu! boss that plays at top level.
#
# REQUIRED BEHAVIOUR (DO NOT BREAK):
# 1. A full attack (longer than the entry pattern, perfect OR with 100s) that
#    beats her (`beaten == true`) MUST NEVER go near her paddle. It must fire
#    FAR from `s.them` (opposite corner / steep wall bank) fast enough to
#    PHYSICALLY OUTRUN her paddle at 100% full sprint (`_short >= half + 8`).
#    She aims straight at the ball (`abs(b.miss) = 0.5` marker only) and dives
#    at full throttle all the way — never freezing next to the ball.
# 2. She must always know WHERE she is and WHY:
#    - While the player taps a combo (`mapper_rail`), she shadows the jump flow
#      with a slight beat-synced lag (trailing the previous jump note), so a
#      cross-court finish naturally leaves her committed to the other side.
#    - While executing her own osu! attack (`mapper_path`), she holds behind
#      her attack lane.
#    - On calm/non-rail balls near her, she never randomly whiffs beside her.
# 3. Each map owns its brain. Movement and FC prediction share its calibration.
func move_ai(s: OverdriveFight, dt: float, top: float, bottom: float) -> void:
	behavior.brain.move_ai(self, s, dt, top, bottom)

func _release(s: OverdriveFight, b: PongBall, r: Dictionary) -> void:
	Returns.release(self, s, b, r)

func _short(s: OverdriveFight, b: PongBall) -> float:
	return Returns.short(self, s, b)

func _log_timing(s: OverdriveFight, kind: String, signed_s: float, win_s: float, grade: String) -> void:
	if not GameUpdater.own_build() or DisplayServer.get_name() == "headless" or OS.has_environment("PONG_TEST"):
		return
	_write_timing.call_deferred("%s\t%s\t%+.2f\t%.1f\t%s\t%d\t%.1f" % [MapPack.current, kind, signed_s * 1000.0, win_s * 1000.0, grade, rank(s), s.song_lag * 1000.0])

func _write_timing(line: String) -> void:
	var path: String = "user://mapper_timing.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE) if FileAccess.file_exists(path) else FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	if f.get_length() == 0:
		f.store_line("map\tkind\tsigned_ms\twin_ms\tgrade\trank\tlag_ms")
	else:
		f.seek_end()
	f.store_line(line)
	f.close()

func release_slider(s: OverdriveFight, key: int) -> void:
	Judgments.release_slider(self, s, key)

func on_swing(s: OverdriveFight) -> bool:
	return Judgments.on_swing(self, s)

func mercy_keep(s: OverdriveFight, next_score: int) -> int:
	if s.extra_rush:
		return 0
	if next_score <= s.limit(0) - 15 or s.ai_id != "mapper" or s.song_name != "move" or not s.has_cursor or int(mods.get("n", 0)) > 0:
		return 0
	s.emit_word("PAS AVANT LE DROP !", "#ff66ab", 4.0, 96.0)
	return 15

# Intentional (owner, 2026-12-26): phase 2 IS the RELAX. He stops the match himself, then an osu! spinner: the player turns the disc, and the song and the map
# run back or forward under his hand to the drop. So the boss can no longer be beaten before it, and the player sees that something happens.
const TAPE_STOP: float = 1.0
const TAPE_LEAD: float = 0.0 # RX0 already includes ~1.3 s of lead-in before note 1; no dead spinner zone after the 6s spin.
# Intentional (owner, 2026-12-29): 6-second interactive reverse spinner on the 19 maps;
# balanced 3.5-second high-impact mode-transformation spinner on Stage 20 switches (entry & exit).
const SPINS: float = 8.0
const SPIN_FOR: float = 6.0
static var S20_SPINS: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_SPINS
static var S20_SPIN_FOR: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_SPIN_FOR
const SPIN_AT := Vector2(200.0, 140.0)

func _check_rx_event(s: OverdriveFight, dt: float) -> bool:
	return Transitions.check_rx_event(self, s, dt)

func _rx_begin(s: OverdriveFight, c0: float) -> bool:
	return Chart.rx_begin(self, s, c0)

# Map 20 Final Boss Song (Stage 20, 5:39): manual sections alternate with chart-driven Pong.
const S20Health = preload("res://scripts/cheats/s20_health.gd")
var health: S20Health
# Off for now (owner, 2026-12-28): the same lazer bar in the Pong phases of every other Mode Extra map, with that map's HP +1.
const LAZER_HP_ALL_MAPS := false
var pong_book: Dictionary = {} # lazer HP store of those maps, empty while the switch is off

func lazer_pong() -> bool:
	return not s20.is_empty() or not pong_book.is_empty()

func _pong_book_start(s: OverdriveFight) -> void:
	preload("mapper/lazer_hp.gd").start_pong(self, s)

static var S20_RX: Array[Vector2i]:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_RX
static var S20_STOP: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_STOP
static var S20_BRAKE: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_BRAKE
static var S20_BUILD: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_BUILD
static var S20_LEAD: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_LEAD
static var S20_RX_WARNING: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_RX_WARNING
static var S20_PONG_WARNING: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_PONG_WARNING
static var S20_CS: float:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_CS
var s20: Dictionary = {}
var s20_pong_cs: float = 4.5

func _s20_prepare(s: OverdriveFight, nodes: Array, spins: Array) -> void:
	s20 = S20.prepare(nodes, spins, rx, LAG)
	_s20_enter(s)

func next_section() -> float:
	return S20_RX[s20.next].x / 1000.0 + LAG if s20.next < S20_RX.size() else INF


static func s20_first_note_pos() -> Vector2:
	_ensure_data()
	var row := S20.opening_row(chart_rows())
	if row.is_empty():
		return Vector2(200, 128)
	return Vector2(OSU_X + row[1] * OSU, OSU_Y + row[2] * OSU)

func get_s20_opening_note() -> Dictionary:
	_ensure_data()
	return S20.opening_note(self)

func draw_s20_river_note(gfx: ArcadeGfx, g: Canvas2D, n0: Dictionary, body_u: float, head_a: float, ring_w: float, ring_a: float, ring_pos: Vector2 = Vector2(-9999.0, -9999.0)) -> void:
	S20Visuals.draw_s20_river_note(self, gfx, g, n0, body_u, head_a, ring_w, ring_a, ring_pos)

func _s20_enter(s: OverdriveFight) -> void:
	S20.s20_enter(self, s)

func _s20_back(s: OverdriveFight) -> void:
	S20.s20_back(self, s)

func s20_rate() -> float:
	return S20.s20_rate(self)

# Unified playback speed multiplier for MusicBank.transition_rate:
# Stage 20 transitions or map-specific freeze-frames (e.g. Extra Mode twin-spiral handoff).
func time_rate() -> float:
	if not s20.is_empty():
		return s20_rate()
	return behavior.time_rate(self)

func _s20_whistle(s: OverdriveFight, c: float) -> void:
	S20.s20_whistle(self, s, c)

var _s20_sparks: Array[Dictionary] = []
var _s20_ur: Array[Dictionary] = [] # [{dt, col, age}] osu!-style live hit-error ticks

func _s20_tick(s: OverdriveFight, dt: float) -> bool:
	return S20.s20_tick(self, s, dt)

static var S20_OUTRO_HITS: int:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_OUTRO_HITS
static var S20_OUTRO_AT: Vector2:
	get:
		S20.ensure_anim_loaded()
		return S20.S20_OUTRO_AT

func final_win(s: OverdriveFight) -> void:
	preload("mapper/map_cycle.gd").final_win(self, s)

func start_final_boss_song(s: OverdriveFight) -> bool:
	return Chart.start_final_boss_song(self, s)

func lazer_hp_add(s: OverdriveFight, delta_hp: float, judge: bool = true) -> bool:
	return preload("mapper/lazer_hp.gd").add(self, s, delta_hp, judge)

func player_has_playable_notes(s: OverdriveFight) -> bool:
	return preload("mapper/lazer_hp.gd").has_playable_notes(self, s)

func sync_s20_hp_tier() -> void:
	S20.sync_s20_hp_tier(self)

func s20_drain_rate(c: float) -> float:
	return S20.s20_drain_rate(self, c)

func pong_hp(s: OverdriveFight, grade: int, extra_delta: int, can_kill: bool = true) -> bool:
	return preload("mapper/lazer_hp.gd").pong_hp(self, s, grade, extra_delta, can_kill)

func pong_goal_hp(s: OverdriveFight) -> bool:
	return preload("mapper/lazer_hp.gd").goal(self, s)

func pong_smash_hp(s: OverdriveFight) -> void:
	preload("mapper/lazer_hp.gd").smash(self, s)

func is_manual_song() -> bool:
	return not rx.is_empty() and bool(rx.get("manual", false))

func on_manual_key(s: OverdriveFight, slot: int, pressed: bool) -> void:
	Relax.on_manual_key(self, s, slot, pressed)

static func _osu_stack(nodes: Array, pre: float, stack_leniency: float, cs_val: float) -> void:
	preload("mapper/note_layout.gd").stack(nodes, pre, stack_leniency, cs_val)

static func _spread(objs: Array, from: Array, to: Array, see: float, near: float, gap: float, box: Rect2) -> Array[Vector2]:
	return preload("mapper/note_layout.gd").spread(objs, from, to, see, near, gap, box)

func rx_point(n: Dictionary, c: float) -> Vector2:
	return preload("mapper/path_geometry.gd").rx_point(n, c)

func rx_sound(s: OverdriveFight, n: Dictionary, edge: int) -> void:
	var hs: Array = n["hs"]
	if edge < hs.size():
		for k in range(1, hs[edge].size()):
			s.emit_sfx("map:" + str(hs[edge][k]), int(hs[edge][0]))

# O(1) completed-note counter for RELAX / 2-Key (falls back to recount only if a test replaced rx["N"] directly).
func _rx_done_count() -> int:
	var N_arr: Array = rx.get("N", [])
	if is_same(rx.get("done_ref"), N_arr) and rx.has("done"):
		return int(rx["done"])
	var done: int = 0
	for n in N_arr:
		done += int(int(n["got"]) >= 0)
	rx["done"] = done
	rx["done_ref"] = N_arr
	return done

# What the boss has lost so far: a bit at each good click, and he takes some back at a miss. Intentional (owner, 2026-12-26): 5 PV at the very most, C B A S = 1, 2, 3, 5.
func _rx_pv() -> float:
	var done: int = _rx_done_count()
	return _pv_of(float(rx["sum"]) / float(300 * maxi(1, done))) * float(done) / float(maxi(1, (rx["N"] as Array).size()))

static func _pv_of(acc: float) -> float:
	var from := Vector2.ZERO
	for to in [Vector2(0.6, 1.0), Vector2(0.76, 2.0), Vector2(0.88, 3.0), Vector2(0.95, 5.0)]:
		if acc < to.x:
			return lerpf(from.y, to.y, (acc - from.x) / (to.x - from.x))
		from = to
	return 5.0

func rx_motion(s: OverdriveFight, heard: float) -> void:
	Relax.rx_motion(self, s, heard)

static func _rx_contact(center: Vector2, segs: Array[Vector2], times: Array, reach: float, start: float, end: float) -> float:
	return preload("mapper/path_geometry.gd").contact_time(center, segs, times, reach, start, end)

static func _seg_dist(pt: Vector2, segs: Array[Vector2]) -> float:
	return preload("mapper/path_geometry.gd").segment_distance(pt, segs)

func play_rx(s: OverdriveFight, dt: float) -> void:
	Relax.rx_play(self, s, dt)

# --- Configurable break / chill-phase rally parameters (single-variable tuning) ---
# Speed multiplier applied to `SLOW` during note-free breaks/pauses (`chill_now`).
# Raised from 0.72 to 0.94 so break-time Pong exchanges stay livelier and exit breaks faster,
# while remaining calmer than active pattern combat (`top_speed` / `rush`). Valid range: [0.65 .. 1.15].
const CHILL_SPEED_MULT: float = 0.94
# Maximum vertical return speed (px/s) on pattern-less break bounces (boss / player).
# Slightly livelier than old 80/100 px/s so breaks feel brisk without becoming punishing.
const CHILL_BOSS_MAX_VY_PX: float = 115.0
const CHILL_PLAYER_MAX_VY_PX: float = 135.0
# Minimum non-break Pong transit speed multiplier applied to `SLOW` so neutral flights between patterns
# stay brisk and get the player back into circles quickly without dead floating time. Valid range: [0.85 .. 1.40].
const NEUTRAL_FLIGHT_MIN_MULT: float = 1.18
# Damage-pot (`s.pot`) stacking cadence during pattern-less break bounces (`chill_now`):
# Keep 1 damage stack every N exchanges (2 = 1 out of 2 bounces) so livelier break rallies
# do not farm excessive free damage before circles resume. Set to 1 to stack every bounce.
const CHILL_POT_STACK_EVERY_N_HITS: int = 2

func start(s: OverdriveFight) -> void:
	_ensure_data()
	s.active_cheats["mapper"] = 7.0
	if s.extra_rush:
		heat = 4
		turns = maxi(turns, int(LONG_RUN))
		s.rage = true
	osu = {"n": 0, "combo": 0, "fc_streak": 0, "t": 0.0, "pops": [], "last": 0.0, "has_last": false, "gear": 2 if s.extra_rush else 0, "since": 0, "kind": "", "shape": -1, "by": str(MapPack.info()["mapper"])}
	_dyn_pace = 1.0
	_pace_cache_c = -999.0
	_pong_held_keys.clear()
	for b in s.balls:
		b.meta.erase("mapper_path")
		b.meta.erase("exit_flow")
		b.meta.erase("mapper_rail")
		b.meta["mapper_way"] = 0

func first_map(s: OverdriveFight) -> void:
	preload("mapper/map_cycle.gd").enter(self, s, true)

func next_map(s: OverdriveFight) -> void:
	preload("mapper/map_cycle.gd").enter(self, s, false)

func step(s: OverdriveFight, dt: float) -> void:
	if osu.is_empty():
		return
	S20Visuals.tick_s20_juice(self, dt)
	_heat_up(s)
	if s.ai_id == "mapper":
		s.active_cheats["mapper"] = maxf(float(s.active_cheats.get("mapper", 0.0)), 1.0)
	if not s20.is_empty() and _s20_tick(s, dt):
		return
	if not rx.is_empty():
		play_rx(s, dt)
		return
	if not pong_book.is_empty() and s20.is_empty() and _break_at(clock_time(s)).is_empty():
		lazer_hp_add(s, -health.rate * dt, false) # looped Pong clock: drain per frame, once
	if mods.has("back"):
		preload("mapper/map_cycle.gd").rebuild(self, s, dt)
		return
	if s20.is_empty() and not behavior.disable_relax and _check_rx_event(s, dt):
		return
	preload("mapper/rally.gd").step(self, s, dt)

# The picture of the match is wider than the match. Only the places are spread, never the shapes:
# drawn inside the stretched canvas, the circles were ovals and the sliders too fat.
var _wide: float = 1.0

func px(x: float) -> float:
	return 200.0 + (x - 200.0) * _wide

# Why: PongCore already pushed this bounce's damage stack into `s.pot` on the previous physics tick.
# During note-free breaks (`chill_now`), keep only 1 stack every `CHILL_POT_STACK_EVERY_N_HITS` exchanges
# so livelier break rallies do not inflate free goal damage before circles resume.
func _throttle_chill_pot(s: OverdriveFight) -> void:
	var chill_hits: int = int(osu.get("chill_pot_hits", 0)) + 1
	osu["chill_pot_hits"] = chill_hits
	if CHILL_POT_STACK_EVERY_N_HITS > 1 and (chill_hits % CHILL_POT_STACK_EVERY_N_HITS) != 0 and not s.pot.is_empty():
		s.pot.pop_back()

func draw(s: OverdriveFight, r: PongArenaRenderer, _now: float) -> void:
	Arena.draw(self, s, r, _now)

var pointer_seen: float = -1.0 # when the built pointer was last whole: it comes apart from there

func draw_post_always(s: OverdriveFight, r: PongArenaRenderer, now: float) -> void:
	Arena.draw_post_always(self, s, r, now)

func draw_s20_background(gfx: ArcadeGfx, g: Canvas2D, full: bool, pulse: bool, alpha_mul: float = 1.0) -> void:
	S20Visuals.draw_s20_background(self, gfx, g, full, pulse, alpha_mul)

# He puts his hand on the match: everything is dimmed and the sign of a pause falls on the screen.
# Intentional (owner, 2026-12-26): after RELAX the arena builds itself again, broken at first, block by block from the middle to the edges, with no spinner.
const BACK_FOR: float = 1.5
const BACK_HOLD: float = 0.5 # and the ball goes
func _draw_back(gfx: ArcadeGfx, g: Canvas2D, u: float, tick: int) -> void:
	TransitionView.draw_back(self, gfx, g, u, tick)

static func _ease_out_back(u: float) -> float:
	var c := clampf(u, 0.0, 1.0) - 1.0
	return 1.0 + 2.70158 * c * c * c + 1.70158 * c * c

static func _quad_bezier(a: Vector2, ctrl: Vector2, b: Vector2, u: float) -> Vector2:
	var t := clampf(u, 0.0, 1.0)
	return a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)

# Intentional (owner): in this fight the ball is his osu! cursor and nothing else. The renderer then leaves out its own ball and ribbon.
func draws_ball(s: OverdriveFight) -> bool:
	var tp_stop: float = float(mods["tape"].get("stop", TAPE_STOP)) if mods.has("tape") else TAPE_STOP
	return s.ai_id == "mapper" and not osu.is_empty() and rx.is_empty() and _tape_t() < tp_stop and s.intro <= 0.0 and not s.over and not s.trio.active()

func _draw_cursor(gfx: ArcadeGfx, g: Canvas2D, pts: Array, fire: Canvas2D, long: float = 80.0, w: float = CURSOR_W) -> void:
	Arena.draw_cursor(self, gfx, g, pts, fire, long, w)

const FLY: float = 0.2 # from a circle to the face of the boss
const FACE := Vector2(399.0, 48.0)

# RELAX is drawn on the screen, not on the widened field: there its circles were ovals and its texts too fat.
func wide() -> bool:
	return false

# Where the mouse really is on the screen: the circles of RELAX are aimed at there.
static func aim_at(s: OverdriveFight) -> Vector2:
	return s.cur_pos if s.turned > 0.0 else Vector2(PongArenaRenderer.wide_x(s.cur_pos.x), s.cur_pos.y)

func stop(_s: OverdriveFight) -> void:
	pass

func clear(s: OverdriveFight) -> void:
	health = null
	s20.clear()
	osu.clear()
	rx.clear()
	mods.clear()
	_s20_sparks.clear()
	_s20_ur.clear()
	_pong_held_keys.clear()
	_pace_cache_c = -999.0
	radius = R_NORMAL
	for b in s.balls:
		b.meta.erase("mapper_path")
		b.meta.erase("exit_flow")
		b.meta.erase("mapper_rail")
		b.meta.erase("mapper_way")
		b.meta.erase("mapper_sync")
		b.meta.erase("mapper_easy")
