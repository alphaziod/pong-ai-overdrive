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
	"move": [9.346000, 48.894119, 30.675],
	"tubephonk": [10.638458, 65.107313],
	"tubebrphonk": [10.588229, 67.058792],
	"tubeakato": [10.464896, 55.115125],
	"tubeescape": [10.451146, 59.997292],
	"tubenever": [10.700188, 59.615271],
	"tubenoise": [10.628979, 54.516333],
	"tubefeel": [10.567542, 54.201313],
	"tubefriday": [10.751375, 52.453667],
	"tubepixel": [10.720729, 65.610854],
	"tubemaid": [10.536104, 44.251604],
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
	"mapper": "move",
}

const SUNO_TUBES: Array[String] = [
	"tubephonk", "tubebrphonk", "tubeakato", "tubeescape", "tubenever",
	"tubenoise", "tubefeel", "tubefriday", "tubepixel", "tubemaid",
	"kawaii", "tango", "brainrot", "guitarra", "fate", "decay", "rubber", "woodwork", "funky", "fmgrowl",
]
# Saya's own songs in his playlist (owner, 2026-12-26), in the order of the scenes of suno.gdshader.
const SUNO_OWN: Array[String] = ["kawaii", "tango", "brainrot", "guitarra", "fate", "decay", "rubber", "woodwork", "funky", "fmgrowl"]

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
	"tubephonk": "TRUE PEAK, SUNO - PHONK",
	"tubebrphonk": "TRUE PEAK, SUNO - BRAZILIAN PHONK",
	"tubeakato": "SUNO - AKATORIMON V1",
	"tubeescape": "SUNO - ESCAPE UDAR",
	"tubenever": "SUNO - NEVER STOP RUNNING",
	"tubenoise": "SUNO - NOISE COMPLAINT",
	"tubefeel": "SUNO - I CAN FEEL IT AGAIN, REMIX",
	"tubefriday": "SUNO - FRIDAY RUNS ON OCTANE",
	"tubepixel": "SUNO - PIXEL HEARTBEAT",
	"tubemaid": "SUNO - MY MAID IS A MAGICAL CRIMEFIGHTING ROAD CONE",
	"chainsaw": "SUNO - CHAINSAW RIFF",
	"move": "ICON FOR HIRE - MAKE A MOVE, SPEED UP",
}

# Loudness and EQ are baked in the files by tools/master_music.py: bosses -14 LUFS, menu -16.5.
# The free tracks (pong, snake) keep their own level.
const FREE_DB: float = 5.0
const LEVEL_DB: float = -3.0 # Clean -18.5 LUFS music bed leaving 9 dB of crisp headroom for hitsounds, SFX & voice
# The growl of Bass Roar is 5 dB under its drop in the file: the click on OVERDRIVE needs it to scream.
const GROWL_DB: float = 1.5
const SHOP_DB: float = -3.0
const BUS: String = "Music"
const OUT_BUS: String = "MusicOut"
# Real place of every 16th beat, from the drop to the loop end: these songs float, a fixed tempo is up to 0.24 s off.
const BEATS: Dictionary = {
	"chainsaw": [14.39, 21.091, 27.791, 34.491, 41.196, 47.901, 54.606, 61.306, 67.991, 74.686, 81.371, 88.036, 94.706, 101.373],
	"funky": [7.0, 13.676, 20.336, 27.006, 33.671, 40.341, 47.001, 53.666, 60.326, 66.991, 73.641, 80.296, 86.941, 93.546, 100.136, 106.721, 113.301, 114.936],
}
# V2-C08: one short procedural ambience bed per arena, at -30 dB (full volume), off in light mode.
const AMBIENCE_PATH: String = "res://assets/sfx/ambience/%s.wav"
const AMBIENCE_DB: float = -30.0
const AMBIENCE_OFF_DB: float = -80.0
# Perceptual S-curve fade-in floor (dB) and curve exponent for pro-grade smooth music entrances.
# Starting at -48 dB avoids the abrupt -80 -> -20 dB jump caused by linear amplitude ramps.
const SMOOTH_FADE_FLOOR_DB: float = -48.0
const SMOOTH_FADE_EXP: float = 0.72

var player: AudioStreamPlayer
var clock: SongClock
var current_song: String = ""
var playing_map: String = ""
var song_db: float = 0.0
var _supplied_song: bool = false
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
var _fade_smooth: bool = false # true for perceptual dB S-curve fade-ins (e.g. boot intro build)
var _brake: float = -1.0
var _rate: float = 1.0
var _muffle: float = 18000.0
var rate_target: float = 1.0
var transition_rate: float = 1.0
var muffled: bool = false
var loader_fade: float = 1.0
var _filter: AudioEffectLowPassFilter
var _out_filter: AudioEffectLowPassFilter
var _mix_len: float = 0.0
var _mix_t: float = 0.0
var _ambience: AudioStreamPlayer
var _amb_streams: Dictionary = {}
var ambience_id: String = ""
var ambience_off: bool = false

# The song of Mapperatorinator is the one of the map that is chosen.
static func loop_of(song_name: String) -> Array:
	if song_name == "move":
		var m: Dictionary = MapPack.info()
		return [m["from"], m["end"], m["drop"]]
	return LOOPS[song_name]

static func cue(song_name: String) -> float:
	if not LOOPS.has(song_name):
		return 8.0
	var spec: Array = loop_of(song_name)
	return float(spec[2]) if spec.size() >= 3 else float(spec[0])

# Where a song starts: overdrive.js enter().
static func entry(song_name: String) -> float:
	return float(MapPack.info()["entry"]) if song_name == "move" else (43.43 if song_name == "roar" else 0.0)

# Opening of a run (owner): the growl of Bass Roar screams for any first boss, and the song of that boss drops right after.
static func opening(song_name: String) -> float:
	return maxf(0.0, cue(song_name) - (cue("roar") - entry("roar")))

static func title_of(song_name: String) -> String:
	if song_name == "move":
		return ("%s - %s" % [MapPack.info()["artist"], MapPack.info()["title"]]).to_upper()
	return str(TUNES.get(song_name, "OF FAR DIFFERENT NATURE"))

# overdrive.js:173-176 - songOf(r)
static func song_for_round(order: Array[String], round_idx: int, from_idx: int, beta: bool = false, suno_tk: int = 0) -> String:
	var final_idx: int = order.size() - 1
	if beta:
		if round_idx != 0:
			return ""
		var id0: String = order[0]
		if id0 == "suno":
			return SUNO_TUBES[suno_tk % SUNO_TUBES.size()]
		return str(SONGS.get(id0, "roar"))
	if round_idx == final_idx:
		return "liturgy"
	var own_fn := func(q: int) -> String:
		if q < 0 or q >= order.size():
			return ""
		if order[q] == "suno":
			return SUNO_TUBES[suno_tk % SUNO_TUBES.size()]
		return str(SONGS.get(order[q], ""))
	var own_r: String = own_fn.call(round_idx)
	if not own_r.is_empty():
		return own_r
	var pool: Array = SONGS.keys().filter(func(q: String) -> bool: return q != "gemini" and not CheatRegistry.keeps_song(q)).map(func(q: String) -> String: return SONGS[q])
	var near: Array[String] = [own_fn.call(round_idx - 1), own_fn.call(round_idx + 1), own_fn.call(round_idx + 2)]
	if round_idx - 1 >= from_idx:
		near.append(song_for_round(order, round_idx - 1, from_idx, false, suno_tk))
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
	_back = _new_player()
	preload("reworks/mix.gd").bus("Ambience")
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambience"
	_ambience.volume_db = AMBIENCE_OFF_DB
	add_child(_ambience)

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
		limiter.ceiling_db = -0.5 # Transparent broadcast safety ceiling on Master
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
	# "move" names 20 different tracks. MapPack owns their cache and their sample cuts.
	if song_name == "move":
		return MapPack.stream()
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
	# Why: FREE_DB (+5 dB) compensates only bundled unmastered normal-Pong/Snake loops; supplied beatmap tracks manage their own studio song_db.
	return LEVEL_DB + song_db + (GROWL_DB if growl else 0.0) + (0.0 if (LOOPS.has(song_name) or _supplied_song) else FREE_DB) + linear_to_db(master_vol * master_vol)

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

func play_song(song_name: String, from_sec: float = 0.0, force_restart: bool = false, extra_db: float = 0.0, supplied: AudioStream = null) -> void:
	var map_key := MapPack.current if song_name == "move" else ""
	if song_name == current_song and playing_map == map_key and not force_restart and player.playing:
		return
	var stream: AudioStream = supplied if supplied != null else _load_stream(song_name)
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
	_tape.clear()
	_back.stop()
	current_song = song_name
	playing_map = map_key
	song_db = extra_db
	_supplied_song = supplied != null
	if supplied is AudioStreamWAV and supplied.loop_mode == AudioStreamWAV.LOOP_FORWARD:
		current_loop_start = float(supplied.loop_begin) / supplied.mix_rate
		current_loop_end = float(supplied.loop_end) / supplied.mix_rate
	elif supplied != null or (song_name == "move" and bool(MapPack.info().get("final_boss", false))):
		# Stage 20 never loops: disable SongClock loop wrap so the closing outro plays naturally to the end.
		current_loop_start = 0.0
		current_loop_end = 0.0
	elif LOOPS.has(song_name):
		current_loop_start = float(loop_of(song_name)[0])
		current_loop_end = float(loop_of(song_name)[1])
	else:
		current_loop_start = 0.0
		current_loop_end = stream.get_length()
	if song_name == "chainsaw" and from_sec <= 0.0:
		# Intentional (owner): the menu always starts straight on the drop, no build-up, even at launch.
		from_sec = current_loop_start
	var clean_handoff: bool = loader_fade < 0.25
	loader_fade = 1.0
	_fade_time = 0.06 if clean_handoff else (0.7 if LOOPS.has(song_name) else 0.4)
	if from_sec > 0.0 and (from_sec == cue(song_name) or song_name == "roar"):
		_fade_time = 0.04 # menu, shop, start of a run: it hits at once
	elif song_name == "move" and from_sec <= 0.05 and bool(MapPack.info().get("final_boss", false)):
		_fade_time = 0.04 # Stage 20 0:00 has a silent 0.45s pre-roll into an immediate pickup riser
	if clean_handoff:
		_muffle = 18000.0
		if _filter != null:
			_filter.cutoff_hz = _muffle
	fade = 0.0
	_fade_smooth = false
	_brake = -1.0
	_rate = 1.0
	rate_target = 1.0
	transition_rate = 1.0
	player.stream = stream
	player.stream_paused = false
	player.pitch_scale = 1.0
	player.volume_db = -80.0
	clock = SongClock.new(player, current_loop_start, current_loop_end, offset_ms)
	player.play(from_sec)

# Starts a track silently and glides it up to exact target menu/game dB using a perceptual S-curve,
# preventing any sudden loudness slam or level jump when an intro hands off to gameplay/menus.
func play_song_fade_in(song_name: String, from_sec: float, fade_sec: float, force_restart: bool = true, extra_db: float = 0.0) -> void:
	play_song(song_name, from_sec, force_restart, extra_db)
	_fade_time = maxf(0.05, fade_sec)
	_fade_smooth = true
	fade = 0.0
	if player != null:
		player.volume_db = -80.0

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

# Mapperatorinator stops the match: the record is braked by hand for `stop` seconds, then it is heard backwards, fast at first and slower and slower
# up to the drop, louder with the hand on the spinner. The piece is made while the record brakes, a bit at each frame.
const REWIND: float = 14.0 # seconds of the song at the least
const REWIND_RATE: float = 2.0 # it is read twice as coarse, it goes by fast
var _tape: Dictionary = {}
var _back: AudioStreamPlayer

func tape(stop: float, to: float, long: float) -> void:
	if _brake >= 0.0:
		return
	var stream: AudioStream = player.stream if player.stream != null else _load_stream(current_song)
	if stream == null:
		return
	_back.stop()
	_tape = {"t": 0.0, "stop": maxf(0.0, stop), "hand": 0.0, "for": maxf(0.1, long)}
	if long > 0.0:
		var stream_end: float = maxf(2.0, (current_loop_end if current_loop_end > 0.5 else stream.get_length()) - 0.1)
		var pos: float = player.get_playback_position() if player.playing else to
		var span: float = clampf(maxf(pos - to, REWIND), 2.0, minf(REWIND, stream_end))
		var read_from: float = clampf(to, 0.0, maxf(0.0, stream_end - span))
		var read_to: float = minf(stream_end, read_from + span)
		var reader: AudioStreamPlayback = stream.instantiate_playback()
		reader.start(read_from)
		_tape.merge({"reader": reader, "left": maxi(64, int((read_to - read_from) * AudioServer.get_mix_rate() / REWIND_RATE)), "raw": PackedVector2Array(), "pcm": PackedByteArray(), "n": 0})

# True once the piece is ready. all: no time left, the rest at once.
func _make_rewind(all: bool) -> bool:
	if not _tape.has("reader"):
		return false
	var raw: PackedVector2Array = _tape["raw"]
	var rounds: int = 0
	while int(_tape["left"]) > 0 and (all or rounds < 6):
		var part: PackedVector2Array = (_tape["reader"] as AudioStreamPlayback).mix_audio(REWIND_RATE, mini(4096, int(_tape["left"])))
		if part.is_empty():
			_tape["left"] = 0
			break
		raw.append_array(part)
		_tape["left"] = int(_tape["left"]) - part.size()
		rounds += 1
	_tape["raw"] = raw
	if int(_tape["left"]) > 0 or raw.size() < 8:
		return false
	var rate: float = AudioServer.get_mix_rate() / REWIND_RATE
	var total: int = int(float(_tape["for"]) * rate)
	var pcm: PackedByteArray = _tape["pcm"]
	if pcm.is_empty():
		pcm.resize(total * 2)
	var n: int = _tape["n"]
	var until: int = total if all else mini(total, n + 6000)
	var last: float = float(raw.size() - 1)
	while n < until:
		var u: float = 1.0 - float(n) / float(total)
		var at: float = last * u * u
		var gap: float = 2.0 * last * u / float(total) / 3.0
		var a: Vector2 = raw[int(at)]
		var b: Vector2 = raw[int(maxf(0.0, at - gap))]
		var c: Vector2 = raw[int(maxf(0.0, at - 2.0 * gap))]
		pcm.encode_s16(n * 2, clampi(int((a.x + a.y + b.x + b.y + c.x + c.y) * 5461.0 * minf(1.0, float(n) / 800.0)), -32768, 32767))
		n += 1
	_tape["n"] = n
	_tape["pcm"] = pcm
	return n >= total

func _run_tape(delta: float) -> void:
	_tape["t"] = float(_tape["t"]) + delta
	var stop_at: float = float(_tape["stop"])
	if stop_at > 0.0 and float(_tape["t"]) < stop_at:
		var v: float = clampf(float(_tape["t"]) / maxf(0.05, stop_at * 0.75), 0.0, 1.0)
		player.pitch_scale = maxf(0.2, 1.0 - v)
		fade = 1.0 - v
		if not _tape.has("ready"):
			if _make_rewind(false):
				_tape["ready"] = true
		return
	fade = 0.0
	if _tape.has("reader") and not _tape.has("on"):
		if not _tape.has("ready"):
			# Build incrementally so stop_at == 0.0 (S20 switches) never freezes a frame decoding 14s synchronously.
			var finish_now: bool = stop_at > 0.0 or float(_tape["t"]) >= 0.18
			if _make_rewind(finish_now):
				_tape["ready"] = true
			elif not finish_now:
				return
		var pcm: PackedByteArray = _tape.get("pcm", PackedByteArray())
		_tape.erase("raw")
		_tape["on"] = true
		if pcm.size() >= 16:
			var piece := AudioStreamWAV.new()
			piece.format = AudioStreamWAV.FORMAT_16_BITS
			piece.mix_rate = int(AudioServer.get_mix_rate() / REWIND_RATE)
			piece.data = pcm
			_back.stream = piece
			_back.volume_db = -80.0
			_back.play()
	var goal: float = 0.35 + 0.75 * clampf(float(_tape["hand"]) / 3.0, 0.0, 1.0)
	_tape["loud"] = lerpf(float(_tape.get("loud", 0.35)), goal, 1.0 - exp(-delta / 0.08))
	_back.volume_db = maxf(-80.0, base_db_for(current_song) + linear_to_db(float(_tape["loud"])))
	_back.pitch_scale = 1.0

func tape_hand(hand: float) -> void: # turns per second
	if not _tape.is_empty():
		_tape["hand"] = hand

func tape_end(to: float) -> void:
	_back.stop()
	if not _tape.is_empty() and not current_song.is_empty():
		play_song(current_song, maxf(0.0, to), true, song_db)
		_fade_time = 0.04
	else:
		_tape.clear()

# K.O.: the record slows down and dies (audio.js brake()).
func brake() -> void:
	_tape.clear()
	_back.stop()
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
	var loader_db: float = linear_to_db(maxf(0.0001, loader_fade))
	if _fade_smooth and fade < 1.0:
		if fade <= 0.0001:
			return -80.0
		# Smoothstep S-curve mapped in perceptual dB: zero sudden onset, zero corner at 0.0 dB arrival.
		var u: float = clampf(fade, 0.0, 1.0)
		var s: float = u * u * (3.0 - 2.0 * u)
		return lerpf(SMOOTH_FADE_FLOOR_DB, 0.0, pow(s, SMOOTH_FADE_EXP)) + loader_db
	return linear_to_db(maxf(0.0001, fade * loader_fade))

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
	if not _tape.is_empty():
		_run_tape(delta)
	elif _brake >= 0.0:
		_brake += delta
		player.pitch_scale = maxf(0.25, 1.0 - 0.75 * _brake / 1.3)
		fade = maxf(0.0, 1.0 - _brake / 1.4)
		if _brake >= 1.5:
			stop_song()
			_brake = -1.0
	else:
		fade = minf(1.0, fade + delta / _fade_time)
		if fade >= 1.0:
			_fade_smooth = false
		_rate = lerpf(_rate, rate_target, 1.0 - exp(-delta / 0.2))
		player.pitch_scale = _rate * transition_rate
	var target_muffle: float = 1500.0 if muffled else lerpf(1600.0, 18000.0, loader_fade)
	_muffle = lerpf(_muffle, target_muffle, 1.0 - exp(-delta / (0.1 if loader_fade < 0.99 else 0.2)))
	_filter.cutoff_hz = _muffle

func stop_song() -> void:
	loader_fade = 1.0
	_tape.clear()
	_back.stop()
	player.stop()
	current_song = ""
	playing_map = ""
	_supplied_song = false
	_growl.stop()

func set_offset_ms(ms: float) -> void:
	offset_ms = ms
	if clock != null:
		clock.offset_ms = ms

func set_paused(is_paused: bool) -> void:
	if not is_paused and player.stream_paused and clock != null and clock.started:
		clock.last_ticks_usec = Time.get_ticks_usec()
	player.stream_paused = is_paused
	_growl.stream_paused = is_paused
	_back.stream_paused = is_paused
	if _ambience != null:
		_ambience.stream_paused = is_paused

# V2-C08: loads and caches the seamless procedural bed for an arena (assets/sfx/ambience/<boss>.wav).
func _amb_stream(boss_id: String) -> AudioStream:
	if _amb_streams.has(boss_id):
		return _amb_streams[boss_id]
	var snd: AudioStreamWAV = null
	var path: String = AMBIENCE_PATH % boss_id
	if ResourceLoader.exists(path):
		snd = load(path) as AudioStreamWAV
	elif CheatRegistry.META.has(boss_id):
		push_error("MusicBank: missing arena ambience asset for known boss '%s': %s" % [boss_id, path])
	if snd != null:
		snd.loop_mode = AudioStreamWAV.LOOP_FORWARD
		snd.loop_begin = 0
		snd.loop_end = int(snd.get_length() * float(snd.mix_rate))
	_amb_streams[boss_id] = snd
	return snd

# Selects or stops the active arena ambience bed; off = light mode (save.light_mode), muted or zero volume stops it.
func set_ambience(boss_id: String, off: bool = false) -> void:
	ambience_off = off
	if _ambience == null:
		ambience_id = ""
		return
	var snd: AudioStream = null if off or boss_id.is_empty() or muted or master_vol <= 0.001 else _amb_stream(boss_id)
	if snd == null:
		if _ambience.playing:
			_ambience.stop()
		_ambience.volume_db = AMBIENCE_OFF_DB
		ambience_id = ""
		return
	var vol: float = AMBIENCE_DB + linear_to_db(master_vol * master_vol)
	if _ambience.stream == snd and _ambience.playing:
		_ambience.volume_db = vol
	else:
		_ambience.stream = snd
		_ambience.stream_paused = player != null and player.stream_paused
		_ambience.volume_db = vol
		_ambience.play()
	ambience_id = boss_id

func sample_time() -> float:
	return clock.sample() if clock != null else 0.0
