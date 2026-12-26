class_name SaveData
extends RefCounted

# Persistent local save matching reference-2 localStorage keys (pong-overdrive.*).

const DEFAULT_PATH: String = "user://pong_overdrive_save.json"

var path: String = DEFAULT_PATH
var player_name: String = "USER"
var name_known: bool = false # false: the menu asks for the name, like the web version
var english: bool = false
var light_mode: bool = false
var max_light: bool = false
var fullscreen: bool = false
var audio_offset_ms: int = 0
var arena_size: int = 100 # % of the web size during a match
var sound_off: bool = false
var sound_vol: float = 0.6

var pong_level: int = 0
var pong_open: int = 0
var best_pong: int = 0
var secret: Dictionary = {"ready": false, "seen": false, "won": false, "pro": false}
var course_at: int = 0
var course_order: Array[String] = []
var deaths: int = 0

var coins: int = 3000
var own: Dictionary = {}
var done: Array[String] = []
var stats: Dictionary = {"play": 0, "win": 0, "lose": 0, "smash": 0, "bonus": 0, "dead": 0, "pack": 0, "spent": 0, "click": 0, "wind": 0, "time": 0.0}
var equipped_face: String = "arch-app"
var equipped_bar: String = "vert"
var equipped_nick: String = "vert"
var joke_bags: Dictionary = {}
var fresh_overdrive: bool = false

func _init(save_path: String = DEFAULT_PATH) -> void:
	path = save_path

func load_save() -> void:
	if not FileAccess.file_exists(path):
		return
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var d: Dictionary = parsed
	player_name = ArcadeGfx.plain(str(d.get("name", "USER")).strip_edges()).substr(0, 14)
	if player_name.is_empty():
		player_name = "USER"
	# "SAYA" was everybody's default name up to v1.0.1: ask those players once.
	name_known = bool(d.get("name_known", player_name != "SAYA"))
	english = bool(d.get("english", false))
	light_mode = bool(d.get("light_mode", false))
	max_light = bool(d.get("max_light", false))
	fullscreen = bool(d.get("fullscreen", false))
	audio_offset_ms = clampi(int(d.get("audio_offset_ms", 0)), -200, 200)
	arena_size = clampi(int(d.get("arena_web", 100)), 45, 100)
	sound_off = bool(d.get("sound_off", false))
	sound_vol = clampf(float(d.get("sound_vol", 0.6)), 0.0, 1.0)
	pong_level = clampi(int(d.get("pong_level", 0)), 0, ArcadeGfx.LEVELS.size() - 1)
	pong_open = clampi(int(d.get("pong_open", 0)), 0, ArcadeGfx.LEVELS.size() - 1)
	best_pong = maxi(0, int(d.get("best_pong", 0)))
	if d.get("secret") is Dictionary:
		for k in ["ready", "seen", "won", "pro"]:
			secret[k] = bool(d["secret"].get(k, false))
	course_at = maxi(0, int(d.get("course_at", 0)))
	course_order.clear()
	if d.get("course_order") is Array:
		for item in d["course_order"]:
			course_order.append(str(item))
	deaths = maxi(0, int(d.get("deaths", 0)))
	coins = maxi(0, int(d.get("coins", 3000)))
	own = d["own"].duplicate() if d.get("own") is Dictionary else {}
	done.clear()
	if d.get("done") is Array:
		for item in d["done"]:
			done.append(str(item))
	if d.get("stats") is Dictionary:
		for k in stats.keys():
			if d["stats"].has(k):
				stats[k] = d["stats"][k]
	equipped_face = str(d.get("equipped_face", "arch-app"))
	equipped_bar = str(d.get("equipped_bar", "vert"))
	equipped_nick = str(d.get("equipped_nick", "vert"))
	joke_bags = d["joke_bags"].duplicate(true) if d.get("joke_bags") is Dictionary else {}

func write_save() -> void:
	var data := {
		"name": player_name,
		"name_known": name_known,
		"english": english,
		"light_mode": light_mode,
		"max_light": max_light,
		"fullscreen": fullscreen,
		"audio_offset_ms": audio_offset_ms,
		"arena_web": arena_size,
		"sound_off": sound_off,
		"sound_vol": sound_vol,
		"pong_level": pong_level,
		"pong_open": pong_open,
		"best_pong": best_pong,
		"secret": secret,
		"course_at": course_at,
		"course_order": course_order,
		"deaths": deaths,
		"coins": coins,
		"own": own,
		"done": done,
		"stats": stats,
		"equipped_face": equipped_face,
		"equipped_bar": equipped_bar,
		"equipped_nick": equipped_nick,
		"joke_bags": joke_bags,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))
		f.close()

# arcade.js:298-300
func top_level() -> int:
	if secret["ready"] or secret["seen"]:
		return ArcadeGfx.LEVELS.size() - 1
	return maxi(pong_open, pong_level)

func open_level(n: int) -> bool:
	if n >= ArcadeGfx.LEVELS.size() or n <= top_level():
		return false
	pong_open = n
	write_save()
	return true

func set_level(n: int) -> void:
	var top: int = top_level()
	if top > pong_open:
		pong_open = top
	pong_level = clampi(n, 0, pong_open)
	write_save()

# overdrive.js:8-10
func earned_level(level_idx: int) -> void:
	if level_idx == ArcadeGfx.LEVELS.size() - 1:
		secret["ready"] = true
		fresh_overdrive = true
		write_save()

func waiting_overdrive() -> bool:
	return fresh_overdrive or (bool(secret["ready"]) and not bool(secret["seen"]))

# overdrive.js:132
func has_been_overdrive() -> bool:
	return bool(secret["won"]) or course_at > 0 or done.has("red")

# arcade.js:32 - crew()
func crew() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a in ArcadeGfx.AIS:
		if not a.has("paid") or int(own.get("x-" + str(a["id"]), 0)) > 0:
			out.append(a)
	return out

func save_course(order: Array[String], at: int) -> void:
	course_at = at
	course_order = order.duplicate()
	write_save()

func clear_course() -> void:
	course_at = 0
	course_order.clear()
	write_save()

func unlock_all() -> void:
	pong_open = ArcadeGfx.LEVELS.size() - 1
	pong_level = pong_open
	secret["ready"] = true
	secret["seen"] = true
	secret["won"] = true
	coins = maxi(coins, 99999)
	for a in ArcadeGfx.AIS:
		if a.has("paid"):
			own["x-" + str(a["id"])] = 1
	write_save()
