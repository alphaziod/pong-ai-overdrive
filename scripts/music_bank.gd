class_name MusicBank
extends Node

# Direct port of LOOPS, SONGS, TUNES, MIX, and cue() from reference-2/maquette-arcade/audio.js & overdrive.js.

# audio.js:70 - [loop_start, loop_end] or [loop_start, loop_end, early_drop]
const LOOPS: Dictionary = {
	"roar": [46.726, 87.401],
	"chainsaw": [14.39, 101.373],
	"fmgrowl": [7.0, 86.452],
	"cdoom": [7.0, 150.785],
	"liturgy": [7.0, 115.391],
	"steel": [13.14, 135.995],
	"brainrot": [7.031, 42.157],
	"guitarra": [6.857, 58.285],
	"tango": [7.059, 84.711],
	"cathedral": [8.463, 71.668, 6.77],
	"kawaii": [7.0, 82.607],
	"funky": [7.0, 114.936],
	"rubber": [7.0, 98.963],
	"brass": [7.0, 152.945],
	"woodwork": [8.334, 107.501, 6.667],
	"swagger": [7.0, 96.848],
	"wavetable": [7.0, 136.033],
	"fate": [7.0, 134.059],
	"decay": [7.0, 138.252],
	"protocol": [7.0, 108.475],
}

# overdrive.js:138. Intentional (owner): Bass Roar belongs to Gemini. Yi and Doubao draw a song of the others.
const SONGS: Dictionary = {
	"openai": "fmgrowl",
	"kimi": "wavetable",
	"hunyuan": "fate",
	"internlm": "decay",
	"nova": "protocol",
	"minimax": "cdoom",
	"deepseek": "steel",
	"grok": "brainrot",
	"llama": "guitarra",
	"mistral": "tango",
	"rwkv": "cathedral",
	"gemma": "woodwork",
	"qwen": "brass",
	"glm": "rubber",
	"ernie": "funky",
	"longcat": "kawaii",
	"claude": "swagger",
	"gemini": "roar",
}

# overdrive.js:141
const TUNES: Dictionary = {
	"swagger": "SUNO - BOSS THEME SWAGGER",
	"kawaii": "SUNO - KAWAII WOBBLE",
	"funky": "SUNO - FUNKY BROSTEP",
	"rubber": "SUNO - RUBBEROUS MENACE",
	"brass": "SUNO - G MINOR BRASS STABS",
	"woodwork": "SUNO - SCI-FI WOODWORK",
	"cathedral": "SUNO - CATHEDRAL OF DOOM",
	"tango": "SUNO - CYBER TANGO DUEL",
	"guitarra": "SUNO - DUEL DE GUITARRA Y SUB",
	"brainrot": "SUNO - BRAINROT DANCE",
	"steel": "SUNO - STEEL SCREECH",
	"liturgy": "SUNO - LITURGICAL SCRAPYARD",
	"fmgrowl": "SUNO - FM GROWL WOBBLE",
	"cdoom": "SUNO - CHAINSAW DOOM",
	"wavetable": "SUNO - WAVETABLE ASSAULT",
	"fate": "SUNO - FATE'S GAMBIT",
	"decay": "SUNO - MECHANICAL DECAY",
	"protocol": "SUNO - F MINOR PROTOCOL",
	"roar": "SUNO - BASS ROAR",
	"chainsaw": "SUNO - CHAINSAW RIFF",
}

# Loudness and EQ are baked in the files by tools/master_music.py: bosses -14 LUFS, menu -16.5.
# The free tracks (pong, snake) keep their own level.
const FREE_DB: float = 2.5
const LEVEL_DB: float = -7.0
# The growl of Bass Roar is 5 dB under its drop in the file: the click on OVERDRIVE needs it to scream.
const GROWL_DB: float = 3.5
const SHOP_DB: float = -3.0
const BUS: String = "Music"
const OUT_BUS: String = "MusicOut"
# Real place of every 16th beat, from the drop to the loop end: these songs float, a fixed tempo is up to 0.24 s off.
const BEATS: Dictionary = {
	"chainsaw": [14.39, 21.091, 27.791, 34.491, 41.196, 47.901, 54.606, 61.306, 67.991, 74.686, 81.371, 88.036, 94.706, 101.373],
	"funky": [7.0, 13.676, 20.336, 27.006, 33.671, 40.341, 47.001, 53.666, 60.326, 66.991, 73.641, 80.296, 86.941, 93.546, 100.136, 106.721, 113.301, 114.936],
}

var player: AudioStreamPlayer
var clock: SongClock
var current_song: String = ""
var song_db: float = 0.0
var current_loop_start: float = 0.0
var current_loop_end: float = 0.0
var muted: bool = false
var master_vol: float = 0.6
var offset_ms: float = 0.0
var fade: float = 1.0
var _streams: Dictionary = {}
var _old: AudioStreamPlayer
var _old_gain: float = 0.0
var _growl: AudioStreamPlayer # the scream over a silent song, until its drop
var _fade_time: float = 0.7
var _brake: float = -1.0
var _rate: float = 1.0
var _muffle: float = 18000.0
var rate_target: float = 1.0
var muffled: bool = false
var _filter: AudioEffectLowPassFilter
var _out_filter: AudioEffectLowPassFilter
var _mix_len: float = 0.0
var _mix_t: float = 0.0

static func cue(song_name: String) -> float:
	if not LOOPS.has(song_name):
		return 8.0
	var spec: Array = LOOPS[song_name]
	return float(spec[2]) if spec.size() >= 3 else float(spec[0])

# Where a song starts: overdrive.js enter().
static func entry(song_name: String) -> float:
	return 43.43 if song_name == "roar" else 0.0

# Opening of a run (owner): the growl of Bass Roar screams for any first boss, and the song of that boss drops right after.
static func opening(song_name: String) -> float:
	return cue(song_name) - (cue("roar") - entry("roar"))

static func title_of(song_name: String) -> String:
	return str(TUNES.get(song_name, "OF FAR DIFFERENT NATURE"))

# overdrive.js:173-176 - songOf(r)
static func song_for_round(order: Array[String], round_idx: int, from_idx: int, beta: bool = false) -> String:
	var final_idx: int = order.size() - 1
	if beta:
		if round_idx != 0:
			return ""
		return str(SONGS.get(order[0], "roar"))
	if round_idx == final_idx:
		return "liturgy"
	var own_fn := func(q: int) -> String:
		if q < 0 or q >= order.size():
			return ""
		return str(SONGS.get(order[q], ""))
	var own_r: String = own_fn.call(round_idx)
	if not own_r.is_empty():
		return own_r
	var pool: Array = SONGS.keys().filter(func(q: String) -> bool: return q != "gemini" and not CheatRegistry.keeps_song(q)).map(func(q: String) -> String: return SONGS[q])
	var near: Array[String] = [own_fn.call(round_idx - 1), own_fn.call(round_idx + 1), own_fn.call(round_idx + 2)]
	if round_idx - 1 >= from_idx:
		near.append(song_for_round(order, round_idx - 1, from_idx, false))
	for i in range(pool.size()):
		var s: String = str(pool[(round_idx * 3 + i) % pool.size()])
		if not near.has(s):
			return s
	return str(pool[round_idx % pool.size()])

const EAR_DB: float = -7.5 # the browser reads its Blackman window lower than Godot
var _ear: AudioEffectSpectrumAnalyzerInstance
var _bass: float = 0.0

func _ready() -> void:
	_setup_buses()
	player = _new_player()
	_old = _new_player()
	_growl = _new_player()

func _new_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = BUS
	add_child(p)
	return p

# One bus for the music (muffled after a death), and a limiter at the very end so that stacked noises never crackle.
func _setup_buses() -> void:
	var at: int = AudioServer.get_bus_index(BUS)
	if at < 0:
		at = AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, BUS)
		AudioServer.set_bus_send(at, "Master")
		AudioServer.add_bus_effect(at, AudioEffectLowPassFilter.new())
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limiter)
	if AudioServer.get_bus_effect_count(at) < 2:
		var ear := AudioEffectSpectrumAnalyzer.new()
		ear.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_256
		AudioServer.add_bus_effect(at, ear)
	_ear = AudioServer.get_bus_effect_instance(at, 1) as AudioEffectSpectrumAnalyzerInstance
	_filter = AudioServer.get_bus_effect(at, 0) as AudioEffectLowPassFilter
	_filter.cutoff_hz = _muffle
	if AudioServer.get_bus_index(OUT_BUS) < 0:
		AudioServer.add_bus(at + 1)
		AudioServer.set_bus_name(at + 1, OUT_BUS)
		AudioServer.set_bus_send(at + 1, BUS)
		AudioServer.add_bus_effect(at + 1, AudioEffectLowPassFilter.new())
	_out_filter = AudioServer.get_bus_effect(AudioServer.get_bus_index(OUT_BUS), 0) as AudioEffectLowPassFilter

# The file ends exactly on the loop end, so the engine loops it to the sample, without any seek.
func _load_stream(song_name: String) -> AudioStream:
	if _streams.has(song_name):
		return _streams[song_name]
	var path: String = "res://assets/music/%s.ogg" % song_name
	if not ResourceLoader.exists(path):
		return null
	var ogg := load(path) as AudioStreamOggVorbis
	if ogg == null:
		return null
	ogg.loop = true
	ogg.loop_offset = float(LOOPS[song_name][0]) if LOOPS.has(song_name) else 0.0
	_streams[song_name] = ogg
	return ogg

func preload_song(song_name: String) -> void:
	_load_stream(song_name)

func base_db_for(song_name: String) -> float:
	if muted or master_vol <= 0.001:
		return -80.0
	if _growl != null and _growl.playing:
		return -80.0
	var growl: bool = song_name == "roar" and player != null and player.playing and player.get_playback_position() < cue("roar")
	return LEVEL_DB + song_db + (GROWL_DB if growl else 0.0) + (0.0 if LOOPS.has(song_name) else FREE_DB) + linear_to_db(master_vol * master_vol)

# Shop and menu, both near 144 BPM: the old song sinks behind a filter while the new one climbs,
# and its drop lands on a beat of the old one.
func mix_song(song_name: String, extra_db: float = 0.0) -> void:
	var drop: float = cue(song_name)
	if not player.playing or player.stream_paused or song_name == current_song or not BEATS.has(current_song):
		play_song(song_name, drop, false, extra_db)
		return
	var pos: float = player.get_playback_position()
	var left: float = _next_half_bar(current_song, pos + 0.5) - pos
	play_song(song_name, drop - left, false, extra_db)
	_fade_time = left
	_mix_len = left
	_mix_t = 0.0
	_out_filter.cutoff_hz = 18000.0
	_old.bus = OUT_BUS

static func _next_half_bar(song_name: String, from: float) -> float:
	var at: Array = BEATS[song_name]
	var i: int = 0
	while i < at.size() - 2 and from > float(at[i + 1]):
		i += 1
	var span: float = float(at[i + 1]) - float(at[i])
	var two_beats: float = span / roundf(span / (float(at[1]) - float(at[0])) * 8.0)
	return float(at[i]) + ceilf((from - float(at[i])) / two_beats) * two_beats

func play_song(song_name: String, from_sec: float = 0.0, force_restart: bool = false, extra_db: float = 0.0) -> void:
	if song_name == current_song and not force_restart and player.playing:
		return
	var stream: AudioStream = _load_stream(song_name)
	if stream == null:
		return
	if player.playing and not player.stream_paused:
		var leaving: AudioStreamPlayer = player
		_old.stop()
		player = _old
		_old = leaving
		player.bus = BUS
		_mix_len = 0.0
		_old_gain = db_to_linear(_old.volume_db)
	else:
		player.stop()
	current_song = song_name
	song_db = extra_db
	if LOOPS.has(song_name):
		current_loop_start = float(LOOPS[song_name][0])
		current_loop_end = float(LOOPS[song_name][1])
	else:
		current_loop_start = 0.0
		current_loop_end = stream.get_length()
	if song_name == "chainsaw" and from_sec <= 0.0:
		# Intentional (owner): the menu always starts straight on the drop, no build-up, even at launch.
		from_sec = current_loop_start
	_fade_time = 0.7 if LOOPS.has(song_name) else 0.4
	if from_sec > 0.0 and (from_sec == cue(song_name) or song_name == "roar"):
		_fade_time = 0.04 # menu, shop, start of a run: it hits at once
	fade = 0.0
	_brake = -1.0
	_rate = 1.0
	rate_target = 1.0
	player.stream = stream
	player.stream_paused = false
	player.pitch_scale = 1.0
	player.volume_db = -80.0
	clock = SongClock.new(player, current_loop_start, current_loop_end, offset_ms)
	player.play(from_sec)

# The song runs silent under the growl, so its drop falls exactly where the growl ends.
func play_opening(song_name: String, from_sec: float) -> void:
	if song_name == "roar":
		play_song(song_name, from_sec, true)
		return
	_growl.stream = _load_stream("roar")
	_growl.volume_db = _growl_db()
	_growl.play(entry("roar"))
	var t0: int = Time.get_ticks_usec()
	_load_stream(song_name) # the growl does not wait for it
	play_song(song_name, from_sec + float(Time.get_ticks_usec() - t0) / 1000000.0, true)
	_fade_time = 0.04

func _growl_db() -> float:
	return -80.0 if muted or master_vol <= 0.001 else LEVEL_DB + GROWL_DB + linear_to_db(master_vol * master_vol)

# K.O.: the record slows down and dies (audio.js brake()).
func brake() -> void:
	if player.playing and _brake < 0.0:
		_brake = 0.0

# How hard the bass hits right now, 0 to 1 (audio.js beat()): the first three bins of a 512 point FFT, against their own mean.
func beat(delta: float) -> float:
	if _ear == null or muted or master_vol <= 0.001 or not player.playing or player.stream_paused or player.volume_db < -60.0:
		return 0.0
	var v: float = 0.0
	for i in range(3):
		var hz: float = float(i) * AudioServer.get_mix_rate() / 512.0
		var m: Vector2 = _ear.get_magnitude_for_frequency_range(hz, hz)
		v += clampf((linear_to_db(maxf(0.000001, (m.x + m.y) * 0.5)) - player.volume_db + EAR_DB + 100.0) / 70.0, 0.0, 1.0) / 3.0
	_bass += (v - _bass) * (1.0 - exp(-delta / 0.137))
	return clampf((v - _bass) * 5.0, 0.0, 1.0)

func fade_db() -> float:
	return linear_to_db(maxf(0.0001, fade))

func _process(delta: float) -> void:
	if _old.playing and _mix_len > 0.0:
		_mix_t += delta
		var u: float = minf(1.0, _mix_t / _mix_len)
		_old.volume_db = linear_to_db(maxf(0.0001, _old_gain * cos(u * PI * 0.5)))
		_out_filter.cutoff_hz = 18000.0 * pow(0.015, u)
		if u >= 1.0:
			_old.stop()
	elif _old.playing:
		_old_gain *= exp(-delta / 0.15)
		_old.volume_db = linear_to_db(maxf(0.0001, _old_gain))
		if _old_gain < 0.002:
			_old.stop()
	if _growl.playing and not player.stream_paused:
		_growl.volume_db = _growl_db()
		if not player.playing or player.get_playback_position() >= cue(current_song) - 0.03:
			_growl.stop()
	if player.stream_paused:
		return
	if _brake >= 0.0:
		_brake += delta
		player.pitch_scale = maxf(0.25, 1.0 - 0.75 * _brake / 1.3)
		fade = maxf(0.0, 1.0 - _brake / 1.4)
		if _brake >= 1.5:
			stop_song()
			_brake = -1.0
	else:
		fade = minf(1.0, fade + delta / _fade_time)
		_rate = lerpf(_rate, rate_target, 1.0 - exp(-delta / 0.2))
		player.pitch_scale = _rate
	_muffle = lerpf(_muffle, 1500.0 if muffled else 18000.0, 1.0 - exp(-delta / 0.2))
	_filter.cutoff_hz = _muffle

func stop_song() -> void:
	player.stop()
	current_song = ""
	_growl.stop()

func set_offset_ms(ms: float) -> void:
	offset_ms = ms
	if clock != null:
		clock.offset_ms = ms

func set_paused(is_paused: bool) -> void:
	player.stream_paused = is_paused
	_growl.stream_paused = is_paused

func sample_time() -> float:
	return clock.sample() if clock != null else 0.0
