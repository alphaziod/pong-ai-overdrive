class_name PongSoundBoard
extends Node

const SFX_DB: float = 3.0
const POOL_SIZE: int = 20
const DUCK: Dictionary = {
	"hit": [0.62, 0.09],
	"wall": [0.75, 0.06],
	"smash": [0.45, 0.2],
	"crush": [0.40, 0.35],
	"boom": [0.45, 0.3],
	"point_win": [0.50, 0.4],
	"point_lose": [0.50, 0.4],
	"alarm": [0.45, 0.6],
	"laugh": [0.45, 0.9],
	"zap": [0.55, 0.2],
	"combo": [0.60, 0.25],
	"power": [0.50, 0.3],
	"dead": [0.35, 1.0],
	"win": [0.35, 0.8],
	"talk": [0.7, 0.4],
	"quota": [0.4, 0.6],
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
	for n in range(7):
		names.append("talk_%d" % n)
	for kind in names:
		var path: String = "res://assets/sfx/%s.wav" % kind
		if ResourceLoader.exists(path):
			streams[kind] = load(path) as AudioStream
	for _i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		add_child(player)
		pool.append(player)

# The one place that writes the volume of the music: level, room for the noises, fades.
func _process(delta: float) -> void:
	if duck_hold > 0.0:
		duck_hold -= delta
		duck_gain = lerpf(duck_gain, duck_target, 1.0 - exp(-delta / 0.008))
	else:
		duck_target = 1.0
		duck_gain = lerpf(duck_gain, 1.0, 1.0 - exp(-delta / 0.14))
	if bank != null and bank.player != null:
		bank.player.volume_db = maxf(-80.0, bank.base_db_for(bank.current_song) + linear_to_db(maxf(0.1, duck_gain)) + bank.fade_db())

func hit_key(rally: int) -> String:
	var n: int = absi(rally)
	var index: int = mini(2, n / 5) * 5 + (n % 5)
	return "hit_%d" % index

func combo_key(step: int) -> String:
	return "combo_%d" % clampi(step, 1, 6)

func _apply_duck(kind: String) -> void:
	if not DUCK.has(kind):
		return
	var spec: Array = DUCK[kind]
	var low: float = float(spec[0])
	var hold: float = float(spec[1])
	if duck_hold > 0.0 and low > duck_target:
		return
	duck_target = low
	duck_hold = hold

func play(kind: String, n: int = 0, ducks: bool = true) -> void:
	var key: String = kind
	var duck_kind: String = kind
	var extra_db: float = 0.0
	if kind == "hit":
		key = hit_key(n)
	elif kind == "combo":
		key = combo_key(n)
	elif kind == "talk":
		key = "talk_%d" % posmod(n, 7)
	if not streams.has(key):
		return
	if ducks:
		_apply_duck(duck_kind)
	if muted or pool.is_empty() or (bank != null and (bank.muted or bank.master_vol <= 0.001)):
		return
	var player: AudioStreamPlayer = _next()
	player.stream = streams[key]
	var vol: float = bank.master_vol if bank != null else 0.6
	player.volume_db = SFX_DB + extra_db + linear_to_db(vol * vol)
	player.play()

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
	var vol: float = bank.master_vol if bank != null else 0.6
	player.volume_db = SFX_DB + float(MATTER_DB[kind]) + linear_to_db(vol * vol)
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
