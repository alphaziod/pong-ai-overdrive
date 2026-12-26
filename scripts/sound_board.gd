class_name PongSoundBoard
extends Node

# The mix (owner, 2026-12-26: "we hear the music less and less, and Teto too"). Measured on real fights: the noises were 10 dB over the song, and each
# one pushed it down, so the faster the match, the less song. Now the song leads and hardly moves: the noises share one bus that holds them back when
# they pile up, and Teto sits at the level of the song.
const SFX_BUS: String = "Bruits"
const VOICE_BUS: String = "Teto"
const SFX_DB: float = -1.0
const VOICE_DB: float = -2.5
const POOL_SIZE: int = 20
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
			streams[okind] = load(opath) as AudioStream
	_setup_buses()
	voice.bus = VOICE_BUS
	whir.bus = SFX_BUS
	add_child(voice)
	add_child(whir)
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

# The volume of the player is put after the compressor: the mix is the same at any volume.
static func _setup_buses() -> void:
	for n in [SFX_BUS, VOICE_BUS]:
		if AudioServer.get_bus_index(n) >= 0:
			continue
		var at: int = AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, n)
		AudioServer.set_bus_send(at, "Master")
		if n == SFX_BUS:
			var hold := AudioEffectCompressor.new()
			hold.threshold = -20.0
			hold.ratio = 3.0
			hold.gain = 4.0
			hold.attack_us = 4000.0 # the click itself goes through, the pile behind it is held
			hold.release_ms = 110.0
			AudioServer.add_bus_effect(at, hold)
			var top := AudioEffectHardLimiter.new()
			top.ceiling_db = -1.0
			AudioServer.add_bus_effect(at, top)

func _set_volume() -> void:
	var vol: float = bank.master_vol if bank != null else 0.6
	for n in [SFX_BUS, VOICE_BUS]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(n), linear_to_db(maxf(0.0001, vol * vol)))

# The one place that writes the volume of the music: level, room for the noises, fades.
func _process(delta: float) -> void:
	_set_volume()
	_run_whir(delta)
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

func _map_sound(name: String) -> AudioStream:
	var key: String = MapPack.current + "/" + name
	if not _map_sounds.has(key):
		var found: AudioStream = null
		var file: String = MapPack.HOME + MapPack.current + "/hs/" + name
		if FileAccess.file_exists(file + ".wav"):
			found = AudioStreamWAV.load_from_file(file + ".wav")
		elif FileAccess.file_exists(file + ".ogg"):
			found = AudioStreamOggVorbis.load_from_file(file + ".ogg")
		if found == null and name.contains("hitnormal"):
			found = streams.get("osu_hit")
		elif found == null and name.begins_with("soft"): # the other ones are silent in his skin
			found = streams.get("osu_add")
		_map_sounds[key] = found
	return _map_sounds[key]

func play(kind: String, n: int = 0, ducks: bool = true) -> void:
	var key: String = kind
	var duck_kind: String = kind
	var extra_db: float = 0.0
	if kind == "hit":
		key = hit_key(n)
	elif kind == "combo":
		key = combo_key(n)
	elif kind == "note":
		key = "note_%d" % posmod(n, 12)
	elif kind == "talk":
		key = "talk_%d" % posmod(n, 7)
	elif kind == "osu_hit" or kind == "osu_break":
		if n > 0:
			extra_db = linear_to_db(clampf(float(n) / 100.0, 0.1, 2.0))
	var stream: AudioStream = null
	if kind.begins_with("map:"):
		stream = _map_sound(kind.substr(4))
		extra_db = linear_to_db(clampf(float(n) / 100.0, 0.01, 1.0))
	else:
		stream = streams.get(key)
	if stream == null:
		return
	if ducks:
		_apply_duck(duck_kind)
	if muted or pool.is_empty() or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	var player: AudioStreamPlayer = _next()
	player.stream = stream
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
			if beat == 0:
				play("crush", 0, false)
				play("boom", 0, false)
			elif beat >= 8:
				play("smash", 0, false)
			elif beat % 2 == 0:
				play("zap", 0, false)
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
