class_name FxBudget
extends RefCounted

# Impact readability (V2-D08, V2 6.3-6.4): per-second effect budget, intensity
# options, heavy smash shake priority and hitstop clamp, plus the numeric parts
# of the hero moments. Pure state: the caller applies the granted amounts to its
# own effect variables.

# V2 6.3 rule 2: at most 1 flash, 2 normal shakes and 1 glitch in the current second.
const MAX_FLASH_PER_SEC: int = 1
const MAX_SHAKES_PER_SEC: int = 2
const MAX_GLITCH_PER_SEC: int = 1
# Heavy smash shake priority: routine paddle taps (p=1) fill the 2 normal slots so rapid
# light exchanges stay calm, but a heavy impact (e.g. player smash p=4 or boss slam p>=3)
# may claim one reserved heavy slot per rolling second so taps never starve a smash's punch.
const HEAVY_SHAKE_MIN_POWER: float = 3.0 # minimum shake power eligible for the heavy priority slot
const MAX_HEAVY_SHAKES_PER_SEC: int = 1 # bounded rolling-window cap on heavy priority overrides
# V2 6.3 rule 4: hitstop clamped to 35-90 ms.
const HITSTOP_MIN: float = 0.035 # seconds
const HITSTOP_MAX: float = 0.090 # seconds
const WINDOW: float = 1.0 # seconds, sliding budget window
const TIME_EPSILON: float = 0.000001 # seconds, float accumulation tolerance for 60 fps ticks

# V2 6.3 rule 4: a bang is a ball contact when a ball is at most this far (field px).
const CONTACT_PX: float = 20.0

# V2 6.4 hero moments: durations, colours, sounds and words used by the hooks.
const COUPE_WORD: String = "DECOUPE"
const SLIT_TIME: float = 0.15 # seconds
const SLIT_HALF_W: float = 16.0 # logical px
const SLIT_COL: String = "#fff2f4"
const PRESS_KICK_PX: float = 5.0 # logical px
const PRESS_KICK_TIME: float = 0.25 # seconds
const PRESS_SHADOW_PX: float = 12.0 # logical px
const PRESS_SHADOW_ALPHA: float = 0.32 # max alpha (0..1)
const PRESS_SHADOW_COL: String = "#040914"
const PRESS_SFX: String = "kim_press"
const HEARTBEAT_SFX: String = "boss_heartbeat"
const AXE_WORD: String = "AXE = X"
const AXE_GLITCH: float = 0.2 # seconds
const PHASE_SLOW: float = 0.5 # seconds

# Player options (percent 0..100, reduce motion, light mode). 0 % grants nothing.
var flash_pct: int = 100
var shake_pct: int = 100
var glitch_pct: int = 100
var reduce_motion: bool = false
var light_mode: bool = false

var _now: float = 0.0
var _flash_at: Array[float] = []
var _shake_at: Array[float] = []
var _heavy_shake_at: Array[float] = []
var _glitch_at: Array[float] = []
var _phase_slowed: bool = false

# Read the player's options. save may be null (defaults: 100 %, no reduction).
# Compatible with v1.3.0 SaveData (which defines fx_shake without fx_flash/fx_glitch/reduce_motion):
# optional fields are queried safely via Object.get() and fall back to nominal defaults.
func sync_options(save: SaveData, light: bool = false) -> void:
	if save == null:
		flash_pct = 100
		shake_pct = 100
		glitch_pct = 100
		reduce_motion = false
	else:
		var f_val: Variant = save.get("fx_flash")
		var g_val: Variant = save.get("fx_glitch")
		var rm_val: Variant = save.get("reduce_motion")
		flash_pct = clampi(int(f_val) if f_val != null else 100, 0, 100)
		shake_pct = clampi(save.fx_shake, 0, 100)
		glitch_pct = clampi(int(g_val) if g_val != null else 100, 0, 100)
		reduce_motion = bool(rm_val) if rm_val != null else false
	light_mode = light

# Advance the clock and free the slots older than one second.
func update(dt: float) -> void:
	if dt <= 0.0:
		return
	_now += dt
	_prune()

# New fight: one slow per fight and a fresh budget window.
func reset_fight() -> void:
	_phase_slowed = false
	_flash_at.clear()
	_shake_at.clear()
	_heavy_shake_at.clear()
	_glitch_at.clear()

func request_flash(amount: float) -> float:
	return _request(_flash_at, MAX_FLASH_PER_SEC, amount, _gain(flash_pct))

# reduce_motion removes shakes (and glitch below).
# Heavy impacts (>= HEAVY_SHAKE_MIN_POWER) may claim a reserved priority slot if the
# normal 2/s shake slots were already consumed by small paddle taps.
func request_shake(amount: float) -> float:
	if reduce_motion:
		return 0.0
	var gain: float = _gain(shake_pct)
	if amount <= 0.0 or gain <= 0.0:
		return 0.0
	_prune()
	if _shake_at.size() < MAX_SHAKES_PER_SEC:
		_shake_at.append(_now)
		return amount * gain
	if amount >= HEAVY_SHAKE_MIN_POWER and _heavy_shake_at.size() < MAX_HEAVY_SHAKES_PER_SEC:
		_heavy_shake_at.append(_now)
		return amount * gain
	return 0.0

func request_glitch(amount: float) -> float:
	if reduce_motion:
		return 0.0
	return _request(_glitch_at, MAX_GLITCH_PER_SEC, amount, _gain(glitch_pct))

# Hitstop: 35-90 ms, refused on the ball's trajectory (on_ball_trajectory), in
# light mode or for a non-positive request. Not counted by the per-second budgets.
func request_hitstop(seconds: float, on_ball_trajectory: bool = false) -> float:
	if seconds <= 0.0 or on_ball_trajectory or light_mode:
		return 0.0
	return clampf(seconds, HITSTOP_MIN, HITSTOP_MAX)

# Phase 2 hero slow: granted once per fight, 0 afterwards.
func request_phase_slow(seconds: float) -> float:
	if seconds <= 0.0 or _phase_slowed:
		return 0.0
	_phase_slowed = true
	return seconds

func phase_slowed() -> bool:
	return _phase_slowed

func _gain(pct: int) -> float:
	if light_mode:
		return 0.0
	return clampf(float(pct) / 100.0, 0.0, 1.0)

func _request(times: Array[float], limit: int, amount: float, gain: float) -> float:
	if amount <= 0.0 or gain <= 0.0:
		return 0.0
	_prune()
	if times.size() >= limit:
		return 0.0
	times.append(_now)
	return amount * gain

func _prune() -> void:
	_prune_times(_flash_at)
	_prune_times(_shake_at)
	_prune_times(_heavy_shake_at)
	_prune_times(_glitch_at)

func _prune_times(times: Array[float]) -> void:
	while not times.is_empty() and _now - times[0] >= WINDOW - TIME_EPSILON:
		times.pop_front()

# True when a bang at field (x, y) is a contact with a ball: only contacts may
# request a hitstop, never an event while the ball is flying free (rule 4).
static func at_ball(x: float, y: float, balls: Array) -> bool:
	for item in balls:
		var b: PongBall = item as PongBall
		if b == null:
			continue
		if absf(b.x - x) <= CONTACT_PX and absf(b.y - y) <= CONTACT_PX:
			return true
	return false

# MiniMax coupe light slit: 1 at the cut, 0 after SLIT_TIME (ease-out).
static func slit_alpha(age: float) -> float:
	if age < 0.0:
		return 1.0
	if age >= SLIT_TIME:
		return 0.0
	var k: float = 1.0 - age / SLIT_TIME
	return k * k

# Kimi press slam: vertical kick in px toward the middle, damped over PRESS_KICK_TIME.
static func press_kick(age: float) -> float:
	if age < 0.0 or age >= PRESS_KICK_TIME:
		return 0.0
	var u: float = age / PRESS_KICK_TIME
	var k: float = 1.0 - u
	return PRESS_KICK_PX * k * k * cos(TAU * u)

# Kimi press shadow: strength of the border shadow for a press closing 0..1.
static func press_shadow(press: float) -> float:
	return clampf(press, 0.0, 1.0) * PRESS_SHADOW_ALPHA
