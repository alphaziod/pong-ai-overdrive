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

var place: String = "" # the boss whose arena it is, "" = none
var streams: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var pool_index: int = 0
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
	_setup_buses()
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
			var v_top := AudioEffectHardLimiter.new()
			v_top.ceiling_db = -1.5
			AudioServer.add_bus_effect(at, v_top)

func _set_volume() -> void:
	var vol: float = bank.master_vol if bank != null else 0.6
	var base_db: float = linear_to_db(maxf(0.0001, vol * vol))
	for n in [SFX_BUS, VOICE_BUS]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(n), base_db)
	var hs_idx: int = AudioServer.get_bus_index(HS_BUS)
	if hs_idx >= 0:
		AudioServer.set_bus_volume_db(hs_idx, base_db + HS_BUS_DB)

# The one place that writes the volume of the music: level, room for the noises, fades.
func _process(delta: float) -> void:
	_set_volume()
	_run_whir(delta)
	_run_slider(delta)
	if duck_hold > 0.0:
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

func hit_key(rally: int) -> String:
	var n: int = absi(rally)
	var index: int = mini(2, n / 5) * 5 + (n % 5)
	return "hit_%d" % index

func combo_key(step: int) -> String:
	return "combo_%d" % clampi(step, 1, 6)

func _apply_duck(kind: String, last: float = 0.0) -> void:
	if not DUCK.has(kind):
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

func play(kind: String, n: int = 0, ducks: bool = true) -> void:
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
	var player: AudioStreamPlayer = _next()
	player.bus = HS_BUS if is_hs else SFX_BUS
	player.stream = stream
	if is_hs:
		var vol_n: int = n if n > 0 else 100
		player.volume_db = hs_volume_db(stream, vol_n, false) + (-2.0 if kind == "osu_break" else 0.0)
	else:
		player.volume_db = SFX_DB + extra_db
	player.play()

# Intentional (owner, 2026-12-26): the music never steps back for her, it sounded like a cut in the song.
# Teto, the announcer. lang: "ja", "en", or "" for the lines that are the same in both.
func say(line: String, lang: String = "") -> void:
	var path: String = "res://assets/voix/%s%s.ogg" % ["" if lang.is_empty() else lang + "/", line]
	if muted or not ResourceLoader.exists(path) or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	voice.stream = load(path)
	voice.volume_db = VOICE_DB
	voice.play()
	voice_name = lang + "/" + line

func voice_length(line: String, lang: String) -> float:
	var path: String = "res://assets/voix/%s/%s.ogg" % [lang, line]
	return (load(path) as AudioStream).get_length() if ResourceLoader.exists(path) else 0.0

# The match begins: she fades out in a tenth of a second.
func hush(delta: float) -> void:
	if voice.playing:
		voice.volume_db -= delta * 300.0
		if voice.volume_db < -40.0:
			voice.stop()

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
				play("crush" if data.get("boss", true) or (int(data.get("side", 0)) == 0 and int(data.get("chain", 0)) > 1) else "smash")
			else:
				play("hit", rally)
			if rally > 0 and rally % 10 == 0:
				play("combo", rally / 10)
		"wall":
			play("wall")
		"bonus":
			play("power")
		"goal":
			play("point_win" if int(data.get("side", 0)) == 0 else "point_lose")
			play("boom")
			if int(data.get("damage", 0)) > 11:
				play("crush")
		"build_beat":
			# The music never steps back here: the growl is the star.
			var beat: int = int(data.get("beat", 0))
			var is_extra: bool = bool(data.get("extra", false))
			if beat == 0:
				play("crush", 0, false)
				play("boom", 0, false)
				if is_extra:
					play("osu_break", 110, false)
			elif beat >= 8:
				play("smash", 0, false)
				if is_extra:
					play("osu_hit", 110, false)
					if beat == 11:
						play("crush", 0, false)
			elif beat % 2 == 0:
				play("zap", 0, false)
				if is_extra:
					play("osu_hit", 90, false)
			elif is_extra and beat == 5:
				play("osu_break", 95, false)
		"entrance":
			play(["boom", "smash", "power"][int(data.get("beat", 0))])
		"cheat_warning":
			play("alarm")
		"cheat_start", "drop", "phase", "opened":
			play("crush")
		"heart_lost":
			play("dead")
			play("crush")
		"aimbot", "trio_start", "fury":
			play("zap")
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
