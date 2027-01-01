class_name PongSoundBoard
extends Node

# The mix (owner, 2026-12-26: "we hear the music less and less, and Teto too"). Measured on real fights: the noises were 10 dB over the song, and each
# one pushed it down, so the faster the match, the less song. Now the song leads and hardly moves: the noises share one bus that holds them back when
# they pile up, and Teto sits at the level of the song.
const SFX_BUS: String = "Bruits"
const HS_BUS: String = "Hitsounds" # Dedicated uncompressed osu! hitsound bus: clean headroom so overlapping hitsounds blend naturally!
const VOICE_BUS: String = "Teto"
const SFX_DB: float = -1.0
const HS_BUS_DB: float = 0.0 # Unity gain on HS_BUS: per-sample peak normalization handles exact loudness cleanly
const HS_NORM_PEAK_DB: float = -6.5 # Studio reference peak (-6.5 dBFS): crisp & unmistakable over the -18.5 dBFS music bed with clean polyphonic headroom!
const HS_WHISTLE_DB: float = -4.5 # Continuous slider whistles sit smoothly beneath transient clicks
const VOICE_DB: float = -3.0
const POOL_SIZE: int = 48
# How far the song steps back, and for how long: only for the few big moments, never for what is heard all the time.
const DUCK: Dictionary = {
	"crush": [0.88, 0.08],
	"boom": [0.88, 0.1],
	"dead": [0.7, 0.6],
	"win": [0.75, 0.4],
}

# The matter of the arena, laid softly over the usual noises, which do not change (tools/make_matter.py).
const MATTER: String = "res://assets/sfx/matiere/%s_%s.wav"
const MATTER_DB: Dictionary = {"hit": -7.0, "smash": -4.0, "cheat": -3.0, "goal": -3.0}

# Procedural SFX packs (tools/prebuild_sfx.py, V3-C01 core + V3-C02 boss), played through play() on Bruits.
const PREBUILD: String = "res://assets/sfx/prebuild/%s.wav"
const PREBUILD_KINDS: Array[String] = [
	"triche_riser", "clutch_ding", "smash_sub", "tier_sting", "tier_sting_top",
	"fake_fanfare", "boss_heartbeat", "boss_heartbeat_fast", "coin_2tone", "ui_hover", "ui_click",
	"glm_503", "ernie_alarm", "ernie_klaxon", "ernie_engine", "kim_press", "minimax_chainsaw",
	"gemma_vibrate", "gemma_low_battery", "gemma_charger", "nova_cardboard", "nova_belt",
	"swipe", "portal", "real_ball_beat", "taxi_stop",
]

# V3-C03 SFX wiring: pitch ladder (+1 % per stack point and per survived trick, 15 steps like hit_0..hit_14, cap 1.14x)
# and boss heartbeat loop at <= 5 HP (light beat first, then accelerating 1.14 s run with 0.25 s keepalive).
const PITCH_STEP: float = 0.01
const LADDER_STEPS: int = 15
const HEARTBEAT_HP: int = 5
const HEARTBEAT_GAP: float = 0.9 # seconds between light beat and accelerating loop
const HEARTBEAT_RACE_GAP: float = 1.3 # seconds between accelerating boss_heartbeat_fast (1.14 s) loops
const HEARTBEAT_HOLD: float = 0.25 # seconds keepalive before auto-stop when fight stops refreshing
# Minimum interval (seconds) between ui_hover plays so fast mouse sweeps across menu buttons never stack voices.
const UI_HOVER_COOLDOWN_SEC: float = 0.06

# Pro Announcer Teto vocal chain (always active on VOICE_BUS before the final -1.5 dB safety limiter):
# glues Teto cleanly into 200 BPM tracks without harsh sibilance, boxiness, or clipping.
const VOICE_COMP_THRESHOLD_DB: float = -16.0 # dB, tames vocal peaks for consistent broadcast presence
const VOICE_COMP_RATIO: float = 3.5 # 3.5:1 announcer compression
const VOICE_COMP_ATTACK_US: float = 6000.0 # microseconds, fast enough to catch consonants without dulling clarity
const VOICE_COMP_RELEASE_MS: float = 80.0 # milliseconds, quick recovery at 200 BPM
const VOICE_COMP_GAIN_DB: float = 1.5 # dB makeup gain after compression
const VOICE_EQ_BANDS: Array[int] = [3, 4, 6, 7, 8] # EQ10 octave bands: 250, 500, 2000, 4000, 8000 Hz
const VOICE_EQ_BAND_DB: Array[float] = [-2.0, -1.5, 1.5, 1.0, -2.5] # anti-cardboard, anti-mud, presence, clarity, de-ess
const VOICE_SLAPBACK_DRY: float = 1.0 # full dry voice kept up front
const VOICE_SLAPBACK_DELAY_MS: float = 72.0 # milliseconds, subtle arena slapback echo
const VOICE_SLAPBACK_LEVEL_DB: float = -15.0 # dB, sits softly behind the dry vocal
const VOICE_SLAPBACK_PAN: float = 0.0 # centered stereo image
const VOICE_LIMITER_CEILING_DB: float = -1.5 # dB final safety ceiling at the very end of Teto's bus chain

# Dynamic mid-pocket EQ carve on the dedicated Music bus while Teto speaks (menus, intros, and combat):
# carves a 1-4 kHz vocal pocket so Teto stays intelligible without ever lowering global Music volume ("no cut in the song").
const MUSIC_POCKET_BANDS: Array[int] = [5, 6, 7] # EQ10 octave bands: 1000, 2000, 4000 Hz (bass/kicks & highs untouched)
const MUSIC_POCKET_BAND_DB: Array[float] = [-1.5, -2.5, -1.5]

# V3-C06 Teto combat staging: light radio band-pass + discreet per-arena reverb on Teto bus,
# and dynamic Bruits sidechain carve while she speaks. Hitsounds bus is never modified.
const RADIO_LOW_HZ: float = 150.0
const RADIO_HIGH_HZ: float = 7000.0
const CARVE_DB: float = -2.0
const CARVE_BANDS: Array[int] = [5, 6, 7] # EQ10 octave bands: 1000, 2000, 4000 Hz
const CARVE_BAND_DB: Array[float] = [-1.0, -3.0, -1.0]
const CARVE_ATTACK: float = 0.03 # seconds
const CARVE_RELEASE: float = 0.15 # seconds
const REVERB_DRY: float = 1.0
const REVERB_PREDELAY_MS: float = 20.0
const REVERB_DEFAULT: Dictionary = {"room_size": 0.22, "damping": 0.5, "wet": 0.12}
# Per-arena reverb parameters (estimated tail 0.6-1.2 s): DeepSeek longest, MiniMax shortest.
const ARENA_REVERB: Dictionary = {
	"claude": {"room_size": 0.26, "damping": 0.45, "wet": 0.13},
	"openai": {"room_size": 0.30, "damping": 0.50, "wet": 0.12},
	"gemini": {"room_size": 0.20, "damping": 0.40, "wet": 0.13},
	"kimi": {"room_size": 0.18, "damping": 0.45, "wet": 0.11},
	"deepseek": {"room_size": 0.44, "damping": 0.75, "wet": 0.16},
	"minimax": {"room_size": 0.04, "damping": 0.30, "wet": 0.10},
	"grok": {"room_size": 0.24, "damping": 0.55, "wet": 0.12},
	"mistral": {"room_size": 0.28, "damping": 0.45, "wet": 0.12},
	"qwen": {"room_size": 0.32, "damping": 0.40, "wet": 0.13},
	"llama": {"room_size": 0.22, "damping": 0.50, "wet": 0.11},
	"glm": {"room_size": 0.34, "damping": 0.60, "wet": 0.14},
	"internlm": {"room_size": 0.16, "damping": 0.55, "wet": 0.10},
	"yi": {"room_size": 0.38, "damping": 0.35, "wet": 0.13},
	"gemma": {"room_size": 0.14, "damping": 0.50, "wet": 0.11},
	"longcat": {"room_size": 0.28, "damping": 0.40, "wet": 0.12},
	"ernie": {"room_size": 0.12, "damping": 0.35, "wet": 0.11},
	"doubao": {"room_size": 0.26, "damping": 0.45, "wet": 0.12},
	"hunyuan": {"room_size": 0.36, "damping": 0.60, "wet": 0.14},
	"nova": {"room_size": 0.18, "damping": 0.40, "wet": 0.11},
	"rwkv": {"room_size": 0.40, "damping": 0.65, "wet": 0.15},
	"mapper": {"room_size": 0.06, "damping": 0.30, "wet": 0.10},
	"suno": {"room_size": 0.30, "damping": 0.35, "wet": 0.14},
}
# Named effects on Teto (baseline vocal chain + final limiter) and Music (dynamic mid-pocket EQ).
const FX_VOICE_COMP: String = "teto_vocal_comp"
const FX_VOICE_EQ: String = "teto_vocal_eq"
const FX_VOICE_SLAPBACK: String = "teto_slapback"
const FX_VOICE_LIMITER: String = "teto_limiter"
const FX_MUSIC_POCKET: String = "music_voice_pocket"

# Bus effects owned by combat staging, matched by resource_name so re-entry never stacks and exit preserves baseline chains.
# Why APPLY_BRUITS_REVERB is false: 10-16% wet reverb with a 0.6-1.2 s tail on Bruits muddies fast 200 BPM
# hit/wall/smash/heartbeat transients, while Teto keeps her full radio chain + arena reverb + Bruits sidechain carve.
const APPLY_BRUITS_REVERB: bool = false
const FX_RADIO_HP: String = "teto_radio_hp"
const FX_RADIO_LP: String = "teto_radio_lp"
const FX_VOICE_REVERB: String = "teto_arena_reverb"
const FX_CARVE_EQ: String = "bruits_carve"
const FX_SFX_REVERB: String = "bruits_arena_reverb"
const FX_NAMES: Array[String] = [FX_RADIO_HP, FX_RADIO_LP, FX_VOICE_REVERB, FX_CARVE_EQ, FX_SFX_REVERB]

var place: String = "" # the boss whose arena it is, "" = none
var combat: bool = false # true in a fight, false in menus and screens
var arena: String = "" # arena whose reverb is currently applied
var carve_gain: float = 0.0 # 0..1 sidechain carve on Bruits while Teto speaks in combat
var voice_pocket_gain: float = 0.0 # 0..1 dynamic 1-4 kHz mid-pocket EQ on Music while Teto speaks
var _fx_installed: bool = false # true while this board has combat effects mounted on AudioServer
var streams: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var pool_index: int = 0
var mix := preload("reworks/mix.gd").new()
var in_duel := false
var bank: MusicBank
var muted: bool = false
var voice := AudioStreamPlayer.new() # Teto speaks alone: a new line cuts the last one
var voice_name: String = ""
var whir := AudioStreamPlayer.new() # the spinner: louder with the hand, higher with each turn (0.5 to 1.5, as in osu!lazer)
var whir_to: Array = [0.0, 0.5] # [volume, pitch]
var whir_left: float = 0.0
var slider_sound := AudioStreamPlayer.new()
var slider_left: float = 0.0
var slider_db: float = -80.0
var duck_gain: float = 1.0
var duck_target: float = 1.0
var duck_hold: float = 0.0
var heartbeat_on: bool = false
var heartbeat_raced: bool = false
var heartbeat_wait: float = 0.0
var heartbeat_hold: float = 0.0
var _last_ui_hover_msec: int = -100000 # monotonic timestamp (ms) of last ui_hover voice to enforce UI_HOVER_COOLDOWN_SEC

func _ready() -> void:
	var names: Array[String] = [
		"wall", "whoosh", "smash", "crush", "alarm", "zap",
		"laugh", "boom", "power", "point_win", "point_lose",
		"start", "win", "dead", "couac", "move", "toast", "quota",
	]
	for n in range(15):
		names.append("hit_%d" % n)
	for n in range(1, 7):
		names.append("combo_%d" % n)
	for n in range(12):
		names.append("note_%d" % n)
	for n in range(7):
		names.append("talk_%d" % n)
	for kind in names:
		var path: String = "res://assets/sfx/%s.wav" % kind
		if ResourceLoader.exists(path):
			streams[kind] = load(path) as AudioStream
	for okind in ["osu_hit", "osu_add", "osu_break"]:
		var opath: String = "res://assets/sfx/%s.ogg" % okind
		if ResourceLoader.exists(opath):
			var ost: AudioStream = load(opath) as AudioStream
			streams[okind] = ost
			_cache_hs_trim(ost)
	for kind in PREBUILD_KINDS:
		var ppath: String = PREBUILD % kind
		if ResourceLoader.exists(ppath):
			var pst: AudioStream = load(ppath) as AudioStream
			if pst != null:
				streams[kind] = pst
			else:
				push_error("PongSoundBoard: failed to load prebuild SFX stream: %s" % ppath)
		else:
			push_error("PongSoundBoard: missing prebuild SFX asset: %s" % ppath)
	mix.mount()
	_setup_buses()
	AudioServer.set_bus_send(AudioServer.get_bus_index(SFX_BUS), "SFX_Core")
	voice.bus = VOICE_BUS
	whir.bus = SFX_BUS
	slider_sound.bus = HS_BUS
	slider_sound.volume_db = -80.0
	add_child(voice)
	add_child(whir)
	add_child(slider_sound)
	var loop := load("res://assets/sfx/osu_spin.wav") as AudioStreamWAV
	if loop != null:
		loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		loop.loop_end = int(loop.get_length() * float(loop.mix_rate))
		whir.stream = loop
		whir.volume_db = -80.0
	for _i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		pool.append(player)

# Clean 4-bus studio gain staging (owner, 2026-12-29):
# - Bruits: gentle 2:1 bus glue above -10 dB so single game SFX stay untouched while stacked explosions never clip.
# - Hitsounds: NO compressor (only a -1.0 dB safety limiter); per-sample peak trim to -6 dBFS gives 6 dB headroom
#   so long finishes/whistles and fast stream clicks blend cleanly together just like osu!lazer.
# - Teto: clean voice bus with -1.5 dB safety limiter.
static func _setup_buses() -> void:
	for n in [SFX_BUS, HS_BUS, VOICE_BUS]:
		if AudioServer.get_bus_index(n) >= 0:
			continue
		var at: int = AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, n)
		AudioServer.set_bus_send(at, "Master")
		if n == SFX_BUS:
			var hold := AudioEffectCompressor.new()
			hold.threshold = -10.0
			hold.ratio = 2.0
			hold.gain = 0.0
			hold.attack_us = 6000.0
			hold.release_ms = 60.0
			AudioServer.add_bus_effect(at, hold)
			var top := AudioEffectHardLimiter.new()
			top.ceiling_db = -1.5
			AudioServer.add_bus_effect(at, top)
		elif n == HS_BUS:
			var hs_top := AudioEffectHardLimiter.new()
			hs_top.ceiling_db = -1.0
			AudioServer.add_bus_effect(at, hs_top)
		elif n == VOICE_BUS:
			# True studio vocal order: corrective EQ -> dynamics compressor -> slapback delay -> final safety limiter.
			var v_eq := AudioEffectEQ10.new()
			v_eq.resource_name = FX_VOICE_EQ
			for i in range(VOICE_EQ_BANDS.size()):
				v_eq.set_band_gain_db(VOICE_EQ_BANDS[i], VOICE_EQ_BAND_DB[i])
			AudioServer.add_bus_effect(at, v_eq)
			var v_comp := AudioEffectCompressor.new()
			v_comp.resource_name = FX_VOICE_COMP
			v_comp.threshold = VOICE_COMP_THRESHOLD_DB
			v_comp.ratio = VOICE_COMP_RATIO
			v_comp.attack_us = VOICE_COMP_ATTACK_US
			v_comp.release_ms = VOICE_COMP_RELEASE_MS
			v_comp.gain = VOICE_COMP_GAIN_DB
			AudioServer.add_bus_effect(at, v_comp)
			var v_slap := AudioEffectDelay.new()
			v_slap.resource_name = FX_VOICE_SLAPBACK
			v_slap.dry = VOICE_SLAPBACK_DRY
			v_slap.tap1_active = true
			v_slap.tap1_delay_ms = VOICE_SLAPBACK_DELAY_MS
			v_slap.tap1_level_db = VOICE_SLAPBACK_LEVEL_DB
			v_slap.tap1_pan = VOICE_SLAPBACK_PAN
			v_slap.tap2_active = false
			v_slap.feedback_active = false
			AudioServer.add_bus_effect(at, v_slap)
			var v_top := AudioEffectHardLimiter.new()
			v_top.resource_name = FX_VOICE_LIMITER
			v_top.ceiling_db = VOICE_LIMITER_CEILING_DB
			AudioServer.add_bus_effect(at, v_top)

func _set_volume() -> void:
	var vol: float = bank.master_vol if bank != null else 0.6
	var base_db: float = linear_to_db(maxf(0.0001, vol * vol))
	for n in [SFX_BUS, VOICE_BUS, "SFX_Boss"]:
		var at: int = AudioServer.get_bus_index(n)
		if at >= 0:
			# Why: sidechain carve lowers only Bruits while Teto speaks in combat, never Teto/Hitsounds/Music.
			AudioServer.set_bus_volume_db(at, base_db + (CARVE_DB * carve_gain if n == SFX_BUS else 0.0))
	var hs_idx: int = AudioServer.get_bus_index(HS_BUS)
	if hs_idx >= 0:
		AudioServer.set_bus_volume_db(hs_idx, base_db + HS_BUS_DB)

# The one place that writes the volume of the music: level, room for the noises, fades.
func _process(delta: float) -> void:
	mix.update(delta, duck_gain, in_duel)
	_sync_arena()
	_run_carve(delta)
	_run_music_pocket(delta)
	_set_volume()
	_run_whir(delta)
	_run_slider(delta)
	_run_heartbeat(delta)
	if in_duel:
		duck_hold = 0.0
		duck_target = 1.0
		duck_gain = 1.0
	elif duck_hold > 0.0:
		duck_hold -= delta
		duck_gain = lerpf(duck_gain, duck_target, 1.0 - exp(-delta / 0.008))
	else:
		duck_target = 1.0
		duck_gain = lerpf(duck_gain, 1.0, 1.0 - exp(-delta / 0.14))
	if bank != null and bank.player != null:
		bank.player.volume_db = maxf(-80.0, bank.base_db_for(bank.current_song) + linear_to_db(maxf(0.1, duck_gain)) + bank.fade_db())

# A turn that is no longer told dies away by itself.
func _run_whir(delta: float) -> void:
	whir_left -= delta
	var off: bool = muted or bank != null and (bank.muted or bank.master_vol <= 0.001)
	var goal: float = 0.0 if whir_left <= 0.0 or off else float(whir_to[0])
	var now: float = lerpf(db_to_linear(whir.volume_db), goal, 1.0 - exp(-delta / 0.06))
	if goal <= 0.0 and now < 0.002:
		if whir.playing:
			whir.stop()
			whir.volume_db = -80.0
		return
	whir.volume_db = linear_to_db(maxf(0.0001, now))
	whir.pitch_scale = lerpf(whir.pitch_scale, float(whir_to[1]), 1.0 - exp(-delta / 0.05))
	if not whir.playing and whir.stream != null:
		whir.pitch_scale = float(whir_to[1])
		whir.play()

func _run_slider(delta: float) -> void:
	slider_left -= delta
	var off: bool = muted or bank != null and (bank.muted or bank.master_vol <= 0.001)
	var goal: float = -80.0 if slider_left <= 0.0 or off else slider_db
	slider_sound.volume_db = lerpf(slider_sound.volume_db, goal, 1.0 - exp(-delta / 0.025))
	if goal <= -80.0 and slider_sound.volume_db < -70.0:
		if slider_sound.playing:
			slider_sound.stop()
		return
	if not slider_sound.playing and slider_sound.stream != null and goal > -80.0:
		slider_sound.play()

# ---------- combat staging (V3-C06) ----------

# Enters or leaves combat voice/reverb staging. boss: arena id, "" for normal Pong default arena.
func set_combat(on: bool, boss: String = "") -> void:
	if on:
		combat = true
		place = boss
		_enter_combat()
	else:
		combat = false
		carve_gain = 0.0
		if _fx_installed:
			_remove_combat_fx()
			_fx_installed = false
		_set_volume()

func _sync_arena() -> void:
	if not combat:
		return
	if not _fx_installed:
		_enter_combat()
	elif arena != place:
		arena = place
		_apply_reverb()

# Inserts a combat effect right before the final safety limiter on Teto's bus so nothing can ever clip.
static func _add_fx_before_limiter(bus_idx: int, fx: AudioEffect) -> void:
	var count: int = AudioServer.get_bus_effect_count(bus_idx)
	var insert_at: int = count
	for i in range(count - 1, -1, -1):
		if AudioServer.get_bus_effect(bus_idx, i) is AudioEffectHardLimiter:
			insert_at = i
			break
	AudioServer.add_bus_effect(bus_idx, fx, insert_at)

func _enter_combat() -> void:
	var teto: int = AudioServer.get_bus_index(VOICE_BUS)
	var bruits: int = AudioServer.get_bus_index(SFX_BUS)
	if teto < 0 or bruits < 0:
		return
	# Combat radio HP/LP go at the FRONT (before EQ & compressor) so sub-150 Hz rumble never pumps the compressor;
	# arena reverb goes right before the final safety limiter after slapback.
	if _find_fx(VOICE_BUS, FX_RADIO_HP) == null:
		var hp := AudioEffectHighPassFilter.new()
		hp.resource_name = FX_RADIO_HP
		hp.cutoff_hz = RADIO_LOW_HZ
		AudioServer.add_bus_effect(teto, hp, 0)
	if _find_fx(VOICE_BUS, FX_RADIO_LP) == null:
		var lp := AudioEffectLowPassFilter.new()
		lp.resource_name = FX_RADIO_LP
		lp.cutoff_hz = RADIO_HIGH_HZ
		AudioServer.add_bus_effect(teto, lp, 1)
	if _find_fx(VOICE_BUS, FX_VOICE_REVERB) == null:
		_add_fx_before_limiter(teto, _new_reverb(FX_VOICE_REVERB))
	if _find_fx(SFX_BUS, FX_CARVE_EQ) == null:
		var carve := AudioEffectEQ10.new()
		carve.resource_name = FX_CARVE_EQ
		AudioServer.add_bus_effect(bruits, carve)
	if APPLY_BRUITS_REVERB and _find_fx(SFX_BUS, FX_SFX_REVERB) == null:
		AudioServer.add_bus_effect(bruits, _new_reverb(FX_SFX_REVERB))
	_fx_installed = true
	arena = place
	_apply_reverb()
	_run_carve(0.0)
	_set_volume()

func _remove_combat_fx() -> void:
	for bus in [VOICE_BUS, SFX_BUS]:
		var at: int = AudioServer.get_bus_index(bus)
		if at < 0:
			continue
		for i in range(AudioServer.get_bus_effect_count(at) - 1, -1, -1):
			var fx: AudioEffect = AudioServer.get_bus_effect(at, i)
			if fx != null and FX_NAMES.has(fx.resource_name):
				AudioServer.remove_bus_effect(at, i)

static func _find_fx(bus: String, fx_name: String) -> AudioEffect:
	var at: int = AudioServer.get_bus_index(bus)
	if at < 0:
		return null
	for i in range(AudioServer.get_bus_effect_count(at)):
		var fx: AudioEffect = AudioServer.get_bus_effect(at, i)
		if fx != null and fx.resource_name == fx_name:
			return fx
	return null

static func _new_reverb(fx_name: String) -> AudioEffectReverb:
	var rv := AudioEffectReverb.new()
	rv.resource_name = fx_name
	rv.dry = REVERB_DRY
	rv.predelay_msec = REVERB_PREDELAY_MS
	return rv

# Reverb spec of an arena; unknown or "" uses the default arena.
static func arena_spec(name: String) -> Dictionary:
	return ARENA_REVERB.get(name, REVERB_DEFAULT)

# Estimated decay in seconds: Freeverb comb feedback 0.7 + 0.28 * room_size, mean comb delay 1378 / 44100 s.
static func reverb_tail(spec: Dictionary) -> float:
	var feedback: float = 0.7 + 0.28 * clampf(float(spec.get("room_size", 0.0)), 0.0, 1.0)
	return 6.907755 * 1378.0 / (44100.0 * -log(feedback))

func _apply_reverb() -> void:
	var spec: Dictionary = arena_spec(arena)
	for pair in [[VOICE_BUS, FX_VOICE_REVERB], [SFX_BUS, FX_SFX_REVERB]]:
		var rv: AudioEffectReverb = _find_fx(str(pair[0]), str(pair[1])) as AudioEffectReverb
		if rv == null:
			continue
		rv.room_size = float(spec["room_size"])
		rv.damping = float(spec["damping"])
		rv.wet = float(spec["wet"])
		rv.dry = REVERB_DRY

# Dynamic sidechain on Bruits: -2 dB and a small 1.5-3 kHz dip only while Teto speaks in combat.
func _run_carve(delta: float) -> void:
	var target: float = 1.0 if combat and voice.playing else 0.0
	if delta > 0.0:
		var tau: float = CARVE_ATTACK if target > carve_gain else CARVE_RELEASE
		carve_gain = lerpf(carve_gain, target, 1.0 - exp(-delta / tau))
	if target <= 0.0 and carve_gain < 0.0005:
		carve_gain = 0.0
	var eq: AudioEffectEQ10 = _find_fx(SFX_BUS, FX_CARVE_EQ) as AudioEffectEQ10
	if eq == null:
		return
	for i in range(CARVE_BANDS.size()):
		eq.set_band_gain_db(CARVE_BANDS[i], CARVE_BAND_DB[i] * carve_gain)

# Mounts the single named mid-pocket EQ on the dedicated Music bus (never on Master = 0).
static func _ensure_music_pocket() -> AudioEffectEQ10:
	var music_idx: int = AudioServer.get_bus_index(MusicBank.BUS)
	if music_idx <= 0:
		return null
	var existing: AudioEffectEQ10 = _find_fx(MusicBank.BUS, FX_MUSIC_POCKET) as AudioEffectEQ10
	if existing != null:
		return existing
	var pocket := AudioEffectEQ10.new()
	pocket.resource_name = FX_MUSIC_POCKET
	AudioServer.add_bus_effect(music_idx, pocket)
	return pocket

static func _remove_music_pocket() -> void:
	var music_idx: int = AudioServer.get_bus_index(MusicBank.BUS)
	if music_idx <= 0:
		return
	for i in range(AudioServer.get_bus_effect_count(music_idx) - 1, -1, -1):
		var fx: AudioEffect = AudioServer.get_bus_effect(music_idx, i)
		if fx != null and fx.resource_name == FX_MUSIC_POCKET:
			AudioServer.remove_bus_effect(music_idx, i)

# Dynamic 1-4 kHz vocal pocket on Music whenever Teto speaks (menus, intros, combat); flat 0 dB when silent.
func _run_music_pocket(delta: float) -> void:
	var target: float = 1.0 if voice.playing else 0.0
	if delta > 0.0:
		var tau: float = CARVE_ATTACK if target > voice_pocket_gain else CARVE_RELEASE
		voice_pocket_gain = lerpf(voice_pocket_gain, target, 1.0 - exp(-delta / tau))
	if target <= 0.0 and voice_pocket_gain < 0.0005:
		voice_pocket_gain = 0.0
	var eq: AudioEffectEQ10 = _ensure_music_pocket()
	if eq == null:
		return
	for i in range(MUSIC_POCKET_BANDS.size()):
		eq.set_band_gain_db(MUSIC_POCKET_BANDS[i], MUSIC_POCKET_BAND_DB[i] * voice_pocket_gain)

# Ladder step for a stack (pile) and a series (consecutive tricks survived): 0..14 (15 steps, matching hit_0..hit_14).
static func ladder_step(stack: int, series: int = 0) -> int:
	return clampi(maxi(0, stack) + maxi(0, series), 0, LADDER_STEPS - 1)

# Pitch multiplier of the ladder: 1.0 + 1 % per step (1.14 at the top).
static func ladder_pitch(stack: int, series: int = 0) -> float:
	return 1.0 + PITCH_STEP * float(ladder_step(stack, series))

func hit_key(rally: int) -> String:
	var n: int = absi(rally)
	var index: int = mini(2, n / 5) * 5 + (n % 5)
	return "hit_%d" % index

func combo_key(step: int) -> String:
	return "combo_%d" % clampi(step, 1, 6)

func _apply_duck(kind: String, last: float = 0.0) -> void:
	if in_duel or not DUCK.has(kind):
		return
	var spec: Array = DUCK[kind]
	var low: float = float(spec[0])
	var hold: float = last if last > 0.0 else float(spec[1])
	if duck_hold > 0.0 and low > duck_target:
		return
	duck_target = low
	duck_hold = hold

# A hitsound of the map being played, "soft-hitclap2": the file of its author, else the skin of the owner. "!": the skin only.
var _map_sounds: Dictionary = {}
# Optional RAM-only custom hitsound bank (used by encrypted standalone bonus charts so zero files touch disk).
var custom_samples: Dictionary = {}

var _warm_key := ""
var _warm_queue: Array[String] = []

func _build_warm_queue() -> void:
	_warm_key = MapPack.current
	_map_sounds.clear()
	_warm_queue.clear()
	MapperCheat._ensure_data()
	var seen := {}
	for row in MapperCheat._data.get("MOVE_HS", []):
		for edge in row:
			for i in range(1, edge.size()):
				var sample: String = edge[i]
				if not seen.has(sample):
					seen[sample] = true
					_warm_queue.append(sample)
	for edge in MapperCheat._data.get("MOVE_SW", []):
		if edge.size() > 1 and not seen.has(edge[1]):
			seen[edge[1]] = true
			_warm_queue.append(edge[1])

# Decode only the selected chart's samples during loading, never while crossing a note.
func warm_hits() -> void:
	if _warm_key != MapPack.current:
		_build_warm_queue()
	while not _warm_queue.is_empty():
		_map_sound(_warm_queue.pop_back())

# Incremental version used during Stage 20 crash/intro so zero frame stalls on click or drop.
func warm_hits_step(limit: int = 4) -> bool:
	if _warm_key != MapPack.current:
		_build_warm_queue()
	var done: int = 0
	while not _warm_queue.is_empty() and done < limit:
		_map_sound(_warm_queue.pop_back())
		done += 1
	return _warm_queue.is_empty()

var _hs_trim_db: Dictionary = {} # AudioStream -> dB trim normalizing sample peak to HS_NORM_PEAK_DB (-6 dBFS)

static func _measure_peak_db(st: AudioStream) -> float:
	if st == null:
		return HS_NORM_PEAK_DB
	var pb := st.instantiate_playback()
	if pb == null:
		return HS_NORM_PEAK_DB
	pb.start(0.0)
	var pk: float = 0.0
	for _i in range(4):
		var buf: PackedVector2Array = pb.mix_audio(1.0, 4096)
		if buf.is_empty():
			break
		for v in buf:
			pk = maxf(pk, maxf(absf(v.x), absf(v.y)))
	pb.stop()
	return linear_to_db(maxf(pk, 0.0001)) if pk > 0.0005 else HS_NORM_PEAK_DB

func _cache_hs_trim(st: AudioStream) -> float:
	if st == null:
		return 0.0
	if not _hs_trim_db.has(st):
		var pk_db: float = _measure_peak_db(st)
		_hs_trim_db[st] = clampf(HS_NORM_PEAK_DB - pk_db, -14.0, 8.0)
	return float(_hs_trim_db[st])

const HS_MUTE_VOL: int = 6 # osu! mapper convention: 5% (and <=6%) TimingPoints mean a muted slider end -> silence completely!

# Unified studio hitsound level: auto-normalized peak (-6 dBFS) + faithful osu! linear chart volume curve.
func hs_volume_db(st: AudioStream, chart_vol: int = 100, is_whistle: bool = false) -> float:
	var norm_v: float = clampf(float(chart_vol) / 100.0, 0.05, 1.0) if chart_vol > 0 else 1.0
	return _cache_hs_trim(st) + linear_to_db(norm_v) + (HS_WHISTLE_DB if is_whistle else 0.0)

func _map_sound(name: String) -> AudioStream:
	if not custom_samples.is_empty():
		var clean_n: String = name.trim_suffix("!")
		var base_n: String = clean_n.rstrip("0123456789")
		var cs_st: AudioStream = custom_samples.get(clean_n, custom_samples.get(base_n, null))
		if cs_st == null:
			cs_st = streams.get("osu_hit" if base_n.ends_with("hitnormal") else "osu_add")
		if cs_st != null:
			_cache_hs_trim(cs_st)
		return cs_st
	var key: String = MapPack.current + "/" + name
	if not _map_sounds.has(key):
		var found: AudioStream = null
		var candidates: Array[String] = [name]
		if MapPack.current == "sys-404":
			var requested := name.trim_suffix("!")
			var group := requested.get_slice("-", 0)
			var indexed_kind := requested.get_slice("-", 1)
			var sound_kind := indexed_kind.rstrip("0123456789")
			candidates = [requested]
			if indexed_kind != sound_kind:
				for fallback_group in ["normal", "soft", "drum"]:
					candidates.append(fallback_group + "-" + indexed_kind)
			candidates.append(group + "-" + sound_kind)
			for fallback_group in ["normal", "soft", "drum"]:
				candidates.append(fallback_group + "-" + sound_kind)
		for sample in candidates:
			if MapPack.current == "sys-404" and MapPack.has_s20_vault():
				var vw: PackedByteArray = MapPack.vault_file("hs/" + sample + ".wav")
				if not vw.is_empty():
					found = AudioStreamWAV.load_from_buffer(vw)
				else:
					var vo: PackedByteArray = MapPack.vault_file("hs/" + sample + ".ogg")
					if not vo.is_empty():
						found = AudioStreamOggVorbis.load_from_buffer(vo)
				if found != null:
					break
			var file: String = MapPack.HOME + MapPack.current + "/hs/" + sample
			if FileAccess.file_exists(file + ".wav"):
				found = AudioStreamWAV.load_from_file(file + ".wav")
			elif FileAccess.file_exists(file + ".ogg"):
				found = AudioStreamOggVorbis.load_from_file(file + ".ogg")
			elif MapPack.current == "sys-404":
				for ext in ["wav", "ogg"]:
					var bundled := "res://assets/sfx/s20/%s.%s" % [sample, ext]
					if ResourceLoader.exists(bundled):
						found = load(bundled) as AudioStream
						break
			if found != null:
				break
		if MapPack.current != "sys-404":
			if found == null and name.contains("hitnormal"):
				found = streams.get("osu_hit")
			elif found == null and name.begins_with("soft"): # the other ones are silent in his skin
				found = streams.get("osu_add")
		if found != null:
			_cache_hs_trim(found)
		_map_sounds[key] = found
	return _map_sounds[key]

# Samples from a stand-alone chart never enter the selected map cache.
func chart_hit(hs: Array, samples: Dictionary) -> void:
	if muted or pool.is_empty() or bank.muted or bank.master_vol <= 0.001 or (hs[0] > 0 and hs[0] <= HS_MUTE_VOL):
		return
	for i in range(1, hs.size()):
		var key: String = hs[i].rstrip("0123456789")
		var sample: AudioStream = samples.get(hs[i],samples.get(key))
		if sample == null:
			sample = streams.get("osu_hit" if key.ends_with("hitnormal") else "osu_add")
		if sample != null:
			var channel := _next()
			channel.bus = HS_BUS
			channel.stream = sample
			channel.volume_db = hs_volume_db(sample,hs[0])
			channel.play()

func play(kind: String, n: int = 0, ducks: bool = true, pitch: float = 1.0) -> void:
	if kind.begins_with("mapwhistle:"):
		var sample := kind.substr(11)
		if sample.is_empty() or (n > 0 and n <= HS_MUTE_VOL):
			slider_left = 0.0
			return
		var whistle := _map_sound(sample)
		if whistle == null:
			slider_left = 0.0
			return
		if slider_sound.stream != whistle:
			slider_sound.stop()
			slider_sound.volume_db = -80.0
			slider_sound.stream = whistle
		if whistle is AudioStreamWAV:
			whistle.loop_mode = AudioStreamWAV.LOOP_FORWARD
			whistle.loop_begin = 0
			whistle.loop_end = int(whistle.get_length() * float(whistle.mix_rate))
		elif whistle is AudioStreamOggVorbis:
			whistle.loop = true
		slider_db = hs_volume_db(whistle, n, true)
		slider_left = 0.15
		return
	var key: String = kind
	var duck_kind: String = kind
	var extra_db: float = 0.0
	var is_hs: bool = false
	if kind == "hit":
		key = hit_key(n)
	elif kind == "combo":
		key = combo_key(n)
	elif kind == "note":
		key = "note_%d" % posmod(n, 12)
	elif kind == "talk":
		key = "talk_%d" % posmod(n, 7)
	elif kind == "osu_hit" or kind == "osu_add" or kind == "osu_break":
		is_hs = true
	elif kind == "tier_sting" and n >= 4:
		key = "tier_sting_top"
	var stream: AudioStream = null
	if kind.begins_with("map:"):
		if n > 0 and n <= HS_MUTE_VOL:
			return # osu! muted slider end (<= 6%): keep completely silent!
		is_hs = true
		stream = _map_sound(kind.substr(4))
	else:
		stream = streams.get(key)
	if stream == null:
		return
	if ducks:
		_apply_duck(duck_kind)
	if muted or pool.is_empty() or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	if kind == "ui_hover":
		var now_msec: int = Time.get_ticks_msec()
		if float(now_msec - _last_ui_hover_msec) < UI_HOVER_COOLDOWN_SEC * 1000.0:
			return
		_last_ui_hover_msec = now_msec
	var player: AudioStreamPlayer = _next()
	player.bus = HS_BUS if is_hs else SFX_BUS
	player.stream = stream
	if is_hs:
		var vol_n: int = n if n > 0 else 100
		player.volume_db = hs_volume_db(stream, vol_n, false) + (-2.0 if kind == "osu_break" else 0.0)
	else:
		player.volume_db = SFX_DB + extra_db - (2.5 if in_duel else 0.0)
	if kind in ["hit", "wall"]:
		pitch *= randf_range(0.955, 1.045)
		if not in_duel:
			mix.variation = randf_range(10200, 17500)
	player.pitch_scale = clampf(pitch, 0.5, 2.0)
	player.play()

# Plays a chip pitched by the stack / series ladder (+1 % per step, capped at 1.14).
func play_ladder(kind: String, stack: int, series: int = 0, n: int = 0) -> void:
	play(kind, n, true, ladder_pitch(stack, series))

# Intentional (owner, 2026-12-26): the music never steps back for her, it sounded like a cut in the song.
# Teto, the announcer. lang: "ja", "en", or "" for the lines that are the same in both.
func say(line: String, lang: String = "") -> void:
	var path: String = "res://assets/voix/%s%s.ogg" % ["" if lang.is_empty() else lang + "/", line]
	if muted or not ResourceLoader.exists(path) or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	if combat and not _fx_installed:
		_enter_combat()
	_ensure_music_pocket()
	voice.stream = load(path)
	voice.volume_db = VOICE_DB
	voice.play()
	voice_name = lang + "/" + line

func voice_length(line: String, lang: String) -> float:
	var path: String = "res://assets/voix/%s/%s.ogg" % [lang, line]
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 0.0

func _exit_tree() -> void:
	mix.reset()
	if _fx_installed:
		_remove_combat_fx()
		_fx_installed = false
		carve_gain = 0.0
	_remove_music_pocket()
	voice_pocket_gain = 0.0

# The match begins: she fades out in a tenth of a second.
func hush(delta: float) -> void:
	if not combat: # ensures combat staging activates when the intro ends
		set_combat(true, place)
	if voice.playing:
		voice.volume_db -= delta * 300.0
		if voice.volume_db < -40.0:
			voice.stop()

# ---------- boss heartbeat (V3-C03) ----------

# Refreshed each fight step with remaining boss HP and live flag. Activates at 1..5 HP and stops
# immediately above 5 HP, at 0 HP, when not live, or 0.25 s after the last refresh.
func heartbeat(hp_left: int, live: bool = true) -> void:
	var on: bool = live and hp_left >= 1 and hp_left <= HEARTBEAT_HP
	if not on:
		heartbeat_on = false
		heartbeat_raced = false
		heartbeat_wait = 0.0
		heartbeat_hold = 0.0
		return
	heartbeat_hold = HEARTBEAT_HOLD
	if not heartbeat_on:
		heartbeat_on = true
		heartbeat_raced = false
		heartbeat_wait = 0.0

# Plays a light beat first (boss_heartbeat), then loops the accelerating run (boss_heartbeat_fast) while the boss holds on.
func _run_heartbeat(delta: float) -> void:
	if not heartbeat_on:
		return
	heartbeat_hold -= delta
	if heartbeat_hold <= 0.0:
		heartbeat_on = false
		heartbeat_raced = false
		heartbeat_wait = 0.0
		return
	heartbeat_wait -= delta
	if heartbeat_wait > 0.0:
		return
	if heartbeat_raced:
		play("boss_heartbeat_fast")
		heartbeat_wait = HEARTBEAT_RACE_GAP
	else:
		play("boss_heartbeat")
		heartbeat_raced = true
		heartbeat_wait = HEARTBEAT_GAP

func matter(kind: String) -> void:
	if place.is_empty() or muted or pool.is_empty() or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	var key: String = place + "_" + kind
	if not streams.has(key):
		var path: String = MATTER % [place, kind]
		streams[key] = load(path) if ResourceLoader.exists(path) else null
	if streams[key] == null:
		return
	var player: AudioStreamPlayer = _next()
	player.stream = streams[key]
	player.pitch_scale = randf_range(0.94, 1.06) # never twice the same
	player.volume_db = SFX_DB + float(MATTER_DB[kind])
	player.play()

func _next() -> AudioStreamPlayer:
	for i in range(pool.size()):
		var idx: int = (pool_index + i) % pool.size()
		if not pool[idx].playing:
			pool_index = (idx + 1) % pool.size()
			pool[idx].pitch_scale = 1.0
			return pool[idx]
	var player: AudioStreamPlayer = pool[pool_index]
	pool_index = (pool_index + 1) % pool.size()
	player.pitch_scale = 1.0
	return player

func event(ev: Dictionary) -> void:
	var kind: String = ev["kind"]
	var data: Dictionary = ev["data"]
	match kind:
		"paddle":
			matter("smash" if data.get("smash", false) else "hit")
		"goal", "boss_ko", "heart_lost":
			matter("goal")
		"cheat_start":
			matter("cheat")
	match kind:
		"spin":
			whir_to = [clampf(float(data["hand"]) / 3.0, 0.0, 1.0) * 0.45, 0.5 + float(data["u"]) + clampf(float(data["hand"]) / 24.0, 0.0, 0.35)]
			whir_left = 0.15
		"swing":
			play("whoosh")
		"paddle":
			var rally: int = int(data.get("rally", 0))
			if data.get("smash", false):
				_apply_duck("crush")
				play("crush" if data.get("boss", true) or (int(data.get("side", 0)) == 0 and int(data.get("chain", 0)) > 1) else "smash")
			else:
				play("hit", rally)
			if data.get("break", false):
				play("zap", 0, false, 0.76)
			elif rally > 0 and rally % 10 == 0:
				play("combo", rally / 10)
		"wall":
			play("wall")
		"bonus":
			play("power")
		"goal":
			var heat: float = data.get("intensity", 0.0)
			play("point_win" if int(data.get("side", 0)) == 0 else "point_lose", 0, true, 1.0 + 0.18 * heat)
			play("boom", 0, true, 1.0 - 0.22 * heat)
			if int(data.get("damage", 0)) > 11 or heat >= 0.70:
				play("crush", 0, true, 0.92 + 0.16 * heat)
		"build_beat":
			# The music never steps back here: the growl is the star.
			var beat: int = int(data.get("beat", 0))
			var is_extra: bool = bool(data.get("extra", false))
			# One downbeat per entrance, including a fast-forwarded build.
			if is_extra and beat in [0, 5]:
				play("osu_break", 95, false)
			elif is_extra and (beat >= 8 or beat % 2 == 0):
				play("osu_hit", 90, false)
			elif beat < 8 and beat % 2 == 0:
				play("zap", 0, false)
		"entrance":
			var beat := int(data.get("beat", 0))
			if beat != 1:
				play("boom" if beat == 0 else "power")
		"cheat_warning":
			play("alarm")
			play("triche_riser") # V3-C03: 0.9 s riser leading into the trick start
		"opened":
			play("whoosh", 0, false)
		"cheat_start", "drop", "phase":
			play("crush")
		"heart_lost":
			play("dead")
			play("crush")
		"aimbot", "trio_start":
			play("zap")
		"fury":
			play("zap")
			play("tier_sting", int(data.get("level", 1))) # V3-C03: tier 4+ triggers brass/choir tier_sting_top
		"trio_shot":
			play("smash")
		"revert":
			play("zap")
			play("crush")
		"boss_ko":
			play("win")
			play("crush")
		"revive_pending":
			play("win")
		"retry":
			play("start")
		"win":
			play("win")
		"lose":
			play("dead")
		"sfx":
			play(str(data.get("name", "")), int(data.get("n", 0)))
