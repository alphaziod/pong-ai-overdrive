class_name SaveData
extends RefCounted

# Persistent local save matching reference-2 localStorage keys (pong-overdrive.*).

const DEFAULT_PATH: String = "user://pong_overdrive_save.json"
# Number of single-use save tokens granted at the start of each Mapperatorinator run (valid range: int >= 1).
const MAPPER_SAVE_TOKENS_PER_RUN: int = 1
# Valid osu! play mode identifiers separating raw Boss maps from 1/2-beat Predict variants (Normal & Boss).
const VALID_OSU_MODES: Array[String] = ["boss", "predict_normal", "predict_boss"]
# Per-boss record defaults (V4-E03): best_left -1 = never died there, best_time 0.0 = never won.
const RECORD_DEFAULTS: Dictionary = {"best_left": -1, "best_tricks": 0, "best_time": 0.0, "wins": 0, "deaths": 0}

var path: String = DEFAULT_PATH
var player_name: String = "USER"
var name_known: bool = false # false: the menu asks for the name, like the web version
var english: bool = false
var beatmap: String = "make-a-move" # the map of Mapperatorinator
var osu_mode: String = "boss" # "boss" (raw maps, zero nerf), "predict_normal" (1/2 fluid normal), or "predict_boss" (1/2 fluid boss)
var mapper_run_save: Dictionary = {} # saved Mapperatorinator run checkpoint created via the beatmap-menu save token
var voice: String = "ja" # Teto: "ja", "en" or "off"
var light_mode: bool = false
var max_light: bool = false
# The details of the graphics (a player asked for them). light_mode turns them all off, whatever they are.
var fx_pulse: bool = true # the picture beats with the bass
var fx_shake: int = 100 # % of the shake of the hits
var fx_glow: bool = true
var fx_floor: bool = true
var bubbles: bool = true # what the AI says during the match
var click_smash: bool = false # Intentional (owner): the space bar only, unless the player asks for the click too
var osu_key_pong: int = KEY_SPACE # Intentional (owner, 2026-12-29): single configurable key for normal Pong & regular osu! maps (Maps 1-19); may share a key with osu_key_1/osu_key_2 with zero conflict
var osu_key_1: int = KEY_W # Intentional (owner, 2026-12-29): 2-key bindings strictly for Stage 20 (hidden in Settings until Stage 20 is played, never trigger elsewhere)
var osu_key_2: int = KEY_X
var auto_update: bool = false # nothing is downloaded before the player asks for it
var fullscreen: bool = false
var audio_offset_ms: int = 0
var arena_size: int = 100 # % of the web size during a match
var sound_off: bool = false
var sound_vol: float = 0.6
# Whole-pixel integer scaling of the 456x256 logical canvas (V2-D03); false keeps the default fractional stretch.
var pixels_nets: bool = false

var pong_level: int = 0
var pong_open: int = 0
var best_pong: int = 0
var extra_best: Dictionary = {"score": 0, "acc": 0.0, "time": 0.0, "grade": "", "maps": 0, "deaths": 0, "won": false}
var secret: Dictionary = {"ready": false, "seen": false, "won": false, "pro": false, "extra": false, "mapper_chat": false, "after_chat": false, "final_chat": false, "s20_played": false, "sys_404_clear": false}
var course_at: int = 0
var course_order: Array[String] = []
var deaths: int = 0
# Per-boss personal records keyed by boss id (V4-E03), see RECORD_DEFAULTS.
var records: Dictionary = {}

# Starting token balance for a brand-new player profile (0 so the first booster is earned through gameplay).
const STARTING_COINS: int = 0

var coins: int = STARTING_COINS
var own: Dictionary = {}
var done: Array[String] = []
var stats: Dictionary = {"play": 0, "win": 0, "lose": 0, "smash": 0, "bonus": 0, "dead": 0, "pack": 0, "spent": 0, "click": 0, "wind": 0, "time": 0.0}
var equipped_face: String = "arch-app"
var equipped_bar: String = "vert"
var equipped_nick: String = "vert"
var joke_bags: Dictionary = {}
var fresh_overdrive: bool = false

const DEBUG_PATH: String = "user://pong_overdrive_debug_save.json"

# Intentional (owner): the debug app and the real game share nothing. Debug starts from his settings, with everything open.
static func for_debug() -> SaveData:
	var out := SaveData.new(DEBUG_PATH)
	if FileAccess.file_exists(DEBUG_PATH):
		out.load_save()
		return out
	out.path = DEFAULT_PATH
	out.load_save()
	out.path = DEBUG_PATH
	ShopOverlay.new().unlock_all(out)
	out.clear_course()
	return out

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
	beatmap = str(d.get("beatmap", "make-a-move"))
	osu_mode = str(d.get("osu_mode", "boss"))
	if osu_mode not in VALID_OSU_MODES:
		osu_mode = "boss"
	mapper_run_save = d["mapper_run_save"].duplicate(true) if d.get("mapper_run_save") is Dictionary else {}
	voice = str(d.get("voice", "ja"))
	if voice not in ["ja", "en", "off"]:
		voice = "ja"
	light_mode = bool(d.get("light_mode", false))
	max_light = bool(d.get("max_light", false))
	fx_pulse = bool(d.get("fx_pulse", true))
	fx_shake = clampi(int(d.get("fx_shake", 100)), 0, 100)
	fx_glow = bool(d.get("fx_glow", true))
	fx_floor = bool(d.get("fx_floor", true))
	bubbles = bool(d.get("bubbles", true))
	click_smash = bool(d.get("click_smash", false))
	osu_key_pong = int(d.get("osu_key_pong", KEY_SPACE))
	osu_key_1 = int(d.get("osu_key_1", KEY_W))
	osu_key_2 = int(d.get("osu_key_2", KEY_X))
	if osu_key_pong <= 0:
		osu_key_pong = KEY_SPACE
	if osu_key_1 <= 0:
		osu_key_1 = KEY_W
	if osu_key_2 <= 0:
		osu_key_2 = KEY_X
	auto_update = bool(d.get("auto_update", false))
	fullscreen = bool(d.get("fullscreen", false))
	audio_offset_ms = clampi(int(d.get("audio_offset_ms", 0)), -200, 200)
	arena_size = 100 # Intentional (owner, 2026-12-29): arena size is fixed by the game, no user slider
	sound_off = bool(d.get("sound_off", false))
	sound_vol = clampf(float(d.get("sound_vol", 0.6)), 0.0, 1.0)
	pixels_nets = bool(d.get("pixels_nets", false))
	pong_level = clampi(int(d.get("pong_level", 0)), 0, ArcadeGfx.LEVELS.size() - 1)
	pong_open = clampi(int(d.get("pong_open", 0)), 0, ArcadeGfx.LEVELS.size() - 1)
	best_pong = maxi(0, int(d.get("best_pong", 0)))
	if d.get("extra_best") is Dictionary:
		var eb: Dictionary = d["extra_best"]
		extra_best = {
			"score": maxi(0, int(eb.get("score", 0))),
			"acc": clampf(float(eb.get("acc", 0.0)), 0.0, 1.0),
			"time": maxf(0.0, float(eb.get("time", 0.0))),
			"grade": str(eb.get("grade", "")),
			"maps": maxi(0, int(eb.get("maps", 0))),
			"deaths": maxi(0, int(eb.get("deaths", 0))),
			"won": bool(eb.get("won", false)),
		}
	if d.get("secret") is Dictionary:
		for k in secret:
			secret[k] = bool(d["secret"].get(k, false))
	course_at = maxi(0, int(d.get("course_at", 0)))
	course_order.clear()
	if d.get("course_order") is Array:
		for item in d["course_order"]:
			course_order.append(str(item))
	deaths = maxi(0, int(d.get("deaths", 0)))
	records = {}
	if d.get("records") is Dictionary:
		for key in d["records"]:
			var boss_id: String = str(key)
			if boss_id.is_empty() or not (d["records"][key] is Dictionary):
				continue
			records[boss_id] = _clean_record(d["records"][key] as Dictionary)
	coins = maxi(0, int(d.get("coins", STARTING_COINS)))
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
		"beatmap": beatmap,
		"osu_mode": osu_mode,
		"mapper_run_save": mapper_run_save,
		"voice": voice,
		"light_mode": light_mode,
		"max_light": max_light,
		"fx_pulse": fx_pulse, "fx_shake": fx_shake, "fx_glow": fx_glow, "fx_floor": fx_floor,
		"bubbles": bubbles, "click_smash": click_smash,
		"osu_key_pong": osu_key_pong, "osu_key_1": osu_key_1, "osu_key_2": osu_key_2,
		"auto_update": auto_update,
		"fullscreen": fullscreen,
		"audio_offset_ms": audio_offset_ms,
		"arena_web": arena_size,
		"sound_off": sound_off,
		"sound_vol": sound_vol,
		"pixels_nets": pixels_nets,
		"pong_level": pong_level,
		"pong_open": pong_open,
		"best_pong": best_pong,
		"extra_best": extra_best,
		"secret": secret,
		"course_at": course_at,
		"course_order": course_order,
		"deaths": deaths,
		"records": records,
		"coins": coins,
		"own": own,
		"done": done,
		"stats": stats,
		"equipped_face": equipped_face,
		"equipped_bar": equipped_bar,
		"equipped_nick": equipped_nick,
		"joke_bags": joke_bags,
	}
	# Why: write to a temporary file first and rename atomically so a crash mid-write never corrupts player progress.
	var tmp_path: String = path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("SaveData: failed to open temp save file for writing: " + tmp_path)
		return
	f.store_string(JSON.stringify(data, "  "))
	f.flush()
	f.close()
	var err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(path))
	if err != OK:
		# Fallback direct write only if cross-filesystem rename fails; never fail silently.
		var direct := FileAccess.open(path, FileAccess.WRITE)
		if direct != null:
			direct.store_string(JSON.stringify(data, "  "))
			direct.close()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		else:
			push_error("SaveData: failed to commit save file: " + path + " (err=" + str(err) + ")")

func has_mapper_save() -> bool:
	return not mapper_run_save.is_empty() and mapper_run_save.get("maps_played") is Array and int(mapper_run_save.get("stage", -1)) >= 0

func save_mapper_checkpoint(payload: Dictionary) -> void:
	mapper_run_save = payload.duplicate(true)
	write_save()

func clear_mapper_save() -> void:
	if mapper_run_save.is_empty():
		return
	mapper_run_save.clear()
	write_save()

func set_osu_mode(mode_id: String) -> void:
	if mode_id not in VALID_OSU_MODES:
		push_error("SaveData: invalid osu_mode: " + mode_id)
		return
	osu_mode = mode_id
	write_save()

func record_extra(res: Dictionary) -> bool:
	var sc: int = maxi(0, int(res.get("score", 0)))
	if sc <= int(extra_best.get("score", 0)):
		return false
	extra_best = {
		"score": sc,
		"acc": clampf(float(res.get("acc", 0.0)), 0.0, 1.0),
		"time": maxf(0.0, float(res.get("time", 0.0))),
		"grade": str(res.get("grade", "")),
		"maps": maxi(0, int(res.get("maps", 0))),
		"deaths": maxi(0, int(res.get("deaths", 0))),
		"won": bool(res.get("won", false)),
	}
	write_save()
	return true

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
		if str(a["id"]) == "mapper" and not MapPack.ready(): # nothing to play without its map
			continue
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

# Updates records[boss_id] from one fight result (V4-E03), persists, and returns the broken record ids.
func record_result(boss_id: String, left: int, tricks: int, seconds: float, won: bool) -> Array[String]:
	var broken: Array[String] = []
	if boss_id.is_empty():
		return broken
	var entry: Dictionary = RECORD_DEFAULTS.duplicate(true)
	if records.get(boss_id) is Dictionary:
		entry = _clean_record(records[boss_id] as Dictionary)
	var left_broken: bool = false
	var tricks_broken: bool = false
	var time_broken: bool = false
	if won:
		entry["wins"] = int(entry["wins"]) + 1
		if is_finite(seconds) and seconds > 0.0 and (float(entry["best_time"]) <= 0.0 or seconds < float(entry["best_time"])):
			entry["best_time"] = seconds
			time_broken = true
	else:
		entry["deaths"] = int(entry["deaths"]) + 1
		if left >= 0 and (int(entry["best_left"]) < 0 or left < int(entry["best_left"])):
			entry["best_left"] = left
			left_broken = true
	if tricks > int(entry["best_tricks"]):
		entry["best_tricks"] = tricks
		tricks_broken = true
	records[boss_id] = entry
	if left_broken:
		broken.append("best_left")
	if tricks_broken:
		broken.append("best_tricks")
	if time_broken:
		broken.append("best_time")
	write_save()
	return broken

func _clean_record(src: Dictionary) -> Dictionary:
	var best_time: float = maxf(0.0, _num(src.get("best_time"), 0.0))
	if not is_finite(best_time):
		best_time = 0.0
	return {
		"best_left": maxi(-1, int(_num(src.get("best_left"), -1.0))),
		"best_tricks": maxi(0, int(_num(src.get("best_tricks"), 0.0))),
		"best_time": best_time,
		"wins": maxi(0, int(_num(src.get("wins"), 0.0))),
		"deaths": maxi(0, int(_num(src.get("deaths"), 0.0))),
	}

func _num(value: Variant, fallback: float) -> float:
	if value is int or value is float:
		return float(value)
	return fallback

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

# LEGER, NORMAL, MAX, or PERSO when a detail was changed.
func graphics() -> String:
	if light_mode:
		return "LEGER"
	if not (fx_pulse and fx_shake == 100 and fx_glow and fx_floor):
		return "PERSO"
	return "MAX" if max_light else "NORMAL"

func set_graphics(preset: String) -> void:
	light_mode = preset == "LEGER"
	max_light = preset == "MAX"
	fx_pulse = true
	fx_shake = 100
	fx_glow = true
	fx_floor = true

# One detail. From the light mode, everything else stays off.
func change_effect(id: String, dir: int) -> void:
	if light_mode:
		light_mode = false
		fx_pulse = false
		fx_shake = 0
		fx_glow = false
		fx_floor = false
	match id:
		"pulse": fx_pulse = not fx_pulse
		"shake": fx_shake = posmod(fx_shake + 50 * (dir if dir != 0 else 1), 150)
		"glow": fx_glow = not fx_glow
		"floor": fx_floor = not fx_floor
		"rays":
			max_light = not max_light
			fx_floor = fx_floor or max_light # the rays need the floor
	max_light = max_light and fx_floor
	if not fx_pulse and fx_shake == 0 and not fx_glow and not fx_floor:
		light_mode = true

static func is_forbidden_bind(code: int) -> bool:
	return code in [KEY_ESCAPE, KEY_F, KEY_F11, KEY_F2, KEY_F8, KEY_M, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]

static func key_label(code: int) -> String:
	if code == KEY_SPACE:
		return "ESPACE"
	if code == KEY_SHIFT:
		return "SHIFT"
	if code == KEY_CTRL:
		return "CTRL"
	if code == KEY_ALT:
		return "ALT"
	var raw: String = OS.get_keycode_string(code).to_upper().strip_edges()
	return raw if not raw.is_empty() else "?"
