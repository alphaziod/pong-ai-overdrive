class_name GameUpdater
extends Node
# Wallora-style 1-click auto-updater (owner, 2026-12-27): auto-detects Linux (AppImage) / Windows (.exe),
# always shows a subtle version/check button when up to date and lights up with an unmissable glowing banner
# when a new GitHub release is available. One click downloads, SHA-256 verifies, replaces the file and restarts.
# Re-checks automatically every hour while on the menu; MAJ AUTO downloads silently and installs on close.
# Intentional (owner): his own build holds two bosses that are not public (Mapper, Suno), so it never replaces itself.

const API: String = "https://api.github.com/repos/alphaziod/pong-ai-overdrive/releases/latest"
const FILES_AT: String = "https://github.com/alphaziod/pong-ai-overdrive/releases/download/"
const PAGE: String = "https://github.com/alphaziod/pong-ai-overdrive/releases/latest"
const ASSETS: Dictionary = {"Linux": "Pong-AI-Overdrive-x86_64.AppImage", "Windows": "Pong-AI-Overdrive-Windows-x86_64.exe"}
const MOST: int = 1000000000 # bytes
const STALL: float = 60.0 # seconds without a byte: the connection is dead
const RECHECK: float = 3600.0 # seconds between background checks (like Wallora)

# off, check, current, found, load, verify, ready, error
var state: String = "off"
var target: String = "" # the file that is running
var found: Dictionary = {} # version, url, size, sha
var api: String = API
var files_at: String = FILES_AT
var testing: bool = false # --update-test=PORT, this computer only
var on_menu: bool = true
var auto: bool = false
var _alone: bool = false # this download was started by MAJ AUTO, not by a click
var _manual: bool = false # user clicked the button to check manually
var _flash_ok: float = 0.0 # brief "UP TO DATE" confirmation after manual check
var _recheck_t: float = 0.0
var _http: HTTPRequest = null
var _task: int = -1
var _hash_ok: bool = false
var _got: int = 0
var _quiet: float = 0.0
var _wait: float = 0.0

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

static func own_build() -> bool:
	return ResourceLoader.exists("res://assets/music/move.ogg")

static func os_badge(os_name: String = OS.get_name()) -> String:
	if os_name == "Linux":
		return "LINUX"
	if os_name == "Windows":
		return "WIN"
	return ""

static func numbers(tag: String) -> Array[int]:
	var out: Array[int] = []
	for part in tag.trim_prefix("v").split("."):
		if not part.is_valid_int() or part.begins_with("-") or part.begins_with("+"):
			return []
		out.append(int(part))
	return out if out.size() == 3 else ([] as Array[int])

static func newer(tag: String, than: String) -> bool:
	var a: Array[int] = numbers(tag)
	var b: Array[int] = numbers(than)
	if a.is_empty() or b.is_empty():
		return false
	for i in range(3):
		if a[i] != b[i]:
			return a[i] > b[i]
	return false

# What GitHub answers, or nothing if a single detail is wrong.
static func read_release(data: Variant, os_name: String, from: String) -> Dictionary:
	if not data is Dictionary or data.get("draft", true) or data.get("prerelease", true) or not ASSETS.has(os_name):
		return {}
	var tag: String = str(data.get("tag_name", ""))
	if numbers(tag).is_empty() or not data.get("assets") is Array:
		return {}
	for a in data["assets"]:
		if not a is Dictionary or str(a.get("name", "")) != ASSETS[os_name]:
			continue
		var sha: String = str(a.get("digest", "")).to_lower()
		var size: int = int(a.get("size", 0))
		if not sha.begins_with("sha256:") or sha.length() != 71 or not sha.substr(7).is_valid_hex_number() or size <= 0 or size > MOST:
			return {}
		if str(a.get("browser_download_url", "")) != from + tag + "/" + ASSETS[os_name]:
			return {}
		return {"version": tag.trim_prefix("v"), "url": from + tag + "/" + ASSETS[os_name], "size": size, "sha": sha.substr(7)}
	return {}

static func running_file() -> String:
	return OS.get_environment("APPIMAGE") if OS.get_name() == "Linux" else OS.get_executable_path()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--update-test="):
			var port: int = int(argument.trim_prefix("--update-test="))
			testing = true
			api = "http://127.0.0.1:%d/latest" % port
			files_at = "http://127.0.0.1:%d/" % port
	if (DisplayServer.get_name() == "headless" and not testing) or not ASSETS.has(OS.get_name()):
		return
	if OS.has_feature("template") and not own_build():
		target = running_file()
		for tail in [".old", ".part"]:
			if not target.is_empty() and FileAccess.file_exists(target + tail):
				DirAccess.remove_absolute(target + tail)
	check()

func has_update() -> bool:
	return state in ["found", "load", "verify", "ready", "error"]

func visible() -> bool:
	return has_update() or ASSETS.has(OS.get_name())

func label(english: bool) -> String:
	match state:
		"found": return ("UPDATE V%s" if english else "METTRE A JOUR V%s") % found["version"]
		"load": return ("DOWNLOADING %d %%" if english else "TELECHARGEMENT %d %%") % roundi(progress() * 100.0)
		"verify": return "VERIFYING..." if english else "VERIF SHA256..."
		"ready": return "UPDATE READY!" if english else "MAJ PRETE !"
		"error": return "UPDATE FAILED" if english else "MAJ ECHOUEE"
		"check": return "CHECKING..." if english else "VERIF MAJ..."
		"current", "off":
			if _flash_ok > 0.0:
				return ("UP TO DATE V%s" if english else "A JOUR V%s") % version()
			var tag: String = os_badge()
			var pfx: String = "UPDATE" if english else "MAJ"
			return "%s V%s (%s)" % [pfx, version(), tag] if not tag.is_empty() else "%s V%s" % [pfx, version()]
	return ""

func short_label(english: bool) -> String:
	if _flash_ok > 0.0 or state not in ["current", "off"]:
		return label(english)
	return ("%s V%s" % ["UPD" if english else "MAJ", version()])

func sublabel(english: bool) -> String:
	var tag: String = os_badge()
	var sys: String = (" - " + tag) if not tag.is_empty() else ""
	match state:
		"found": return ("1 CLICK" if english else "1 CLIC") + sys
		"load": return ("DOWNLOADING" if english else "TELECHARGEMENT") + sys
		"verify": return "AUTO INSTALL" if english else "INSTALLATION AUTO"
		"ready": return "CLICK : RESTART" if english else "CLIC : REDEMARRER"
		"error": return "CLICK : RETRY" if english else "CLIC : REESSAYER"
	return ""

func progress() -> float:
	return clampf(float(_got) / float(found["size"]), 0.0, 1.0) if not found.is_empty() else 0.0

func check(manual: bool = false) -> void:
	if state in ["check", "load", "verify", "ready"]:
		return
	if DisplayServer.get_name() == "headless" and not testing:
		return
	_manual = manual
	_recheck_t = 0.0
	state = "check"
	_open(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		found = read_release(JSON.parse_string(body.get_string_from_utf8()), OS.get_name(), files_at) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else {}
		# no connection: stay quiet unless user explicitly asked
		state = "off" if found.is_empty() else ("found" if newer(found["version"], version()) else "current")
		if _manual and state == "current":
			_flash_ok = 3.0
		_manual = false
		_tell()
		if auto:
			_by_itself()
		if testing:
			if state == "found":
				click()
			else:
				get_tree().quit()
	)
	_http.timeout = 15.0
	_http.body_size_limit = 2000000
	if _http.request(api, ["User-Agent: Pong-AI-Overdrive", "Accept: application/vnd.github+json"]) != OK:
		state = "off"
		_manual = false

func set_auto(on: bool) -> void:
	auto = on
	if auto:
		_by_itself()

# Only where the file can be replaced: otherwise the button stays, and the page of the release never opens by itself.
func _by_itself() -> void:
	if own_build() and not testing:
		return
	if state != "found" or not _can_write():
		return
	_alone = true
	_download()

func click() -> void:
	_alone = false
	match state:
		"off", "current": check(true)
		"found", "error": _download()
		"ready": restart()

func _open(done: Callable) -> void:
	if _http != null:
		_http.queue_free()
	_http = HTTPRequest.new()
	_http.use_threads = true # the picture must not stutter
	add_child(_http)
	_http.request_completed.connect(done)

func _can_write() -> bool:
	var probe: FileAccess = null if target.is_empty() else FileAccess.open(target + ".part", FileAccess.WRITE)
	if probe == null:
		return false
	probe.close()
	DirAccess.remove_absolute(target + ".part")
	return true

func _download() -> void:
	# Owner's local build never overwrites itself; read-only / non-AppImage opens the direct OS download URL.
	if (own_build() and not testing) or not _can_write():
		OS.shell_open(str(found.get("url", PAGE)))
		return
	state = "load"
	_got = 0
	_quiet = 0.0
	_open(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			_fail("download %d, http %d" % [result, code])
			return
		state = "verify"
		_task = WorkerThreadPool.add_task(func() -> void: _hash_ok = _same(target + ".part", int(found["size"]), str(found["sha"])))
	)
	_http.accept_gzip = false
	_http.download_file = target + ".part"
	_http.download_chunk_size = 262144
	_http.body_size_limit = int(found["size"])
	if _http.request(found["url"], ["User-Agent: Pong-AI-Overdrive"]) != OK:
		_fail("request")

static func _same(path: String, size: int, sha: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() != size:
		return false
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	while file.get_position() < size:
		var part: PackedByteArray = file.get_buffer(4194304)
		if part.is_empty():
			return false
		hash.update(part)
	return hash.finish().hex_encode() == sha

func _process(delta: float) -> void:
	if _flash_ok > 0.0:
		_flash_ok = maxf(0.0, _flash_ok - delta)
	if on_menu and state in ["current", "off"] and visible() and not testing:
		_recheck_t += delta
		if _recheck_t >= RECHECK:
			check()
	if state == "load":
		var now: int = _http.get_downloaded_bytes()
		_quiet = 0.0 if now != _got else _quiet + delta
		_got = now
		if _quiet > STALL:
			_fail("no more data")
	elif state == "verify" and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if _hash_ok:
			state = "ready"
			_wait = 0.45 if on_menu and not _alone else 0.0 # never in the middle of a fight: then the button waits in the menu
			_tell()
		else:
			_fail("wrong file")
	elif state == "ready" and _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and on_menu:
			restart()

func _fail(why: String) -> void:
	state = "error"
	if _http != null:
		_http.cancel_request()
	DirAccess.remove_absolute(target + ".part")
	print("UPDATE error: ", why)
	if testing:
		get_tree().quit(1)

func _tell() -> void:
	if testing:
		print("UPDATE %s: running %s, latest %s" % [state, version(), found.get("version", "?")])

# The game that runs still reads its own file: it is replaced at the very last moment only.
static func install(path: String, windows: bool) -> bool:
	var part: String = path + ".part"
	if windows: # a program that runs can be renamed, not overwritten
		if DirAccess.rename_absolute(path, path + ".old") != OK:
			return false
		if DirAccess.rename_absolute(part, path) != OK:
			DirAccess.rename_absolute(path + ".old", path)
			return false
		return true
	return FileAccess.set_unix_permissions(part, FileAccess.get_unix_permissions(path) | 493) == OK and DirAccess.rename_absolute(part, path) == OK

func restart() -> void:
	if not install(target, OS.get_name() == "Windows"):
		_fail("the file could not be replaced")
		return
	state = "current"
	var args: PackedStringArray = OS.get_cmdline_args()
	if not OS.get_cmdline_user_args().is_empty():
		args.append("--")
		args.append_array(OS.get_cmdline_user_args())
	if OS.create_process(target, args) < 0:
		print("UPDATE installed, the game could not start again by itself")
	get_tree().quit()

# Closed before the restart: the new version is there next time.
func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	if state == "ready":
		install(target, OS.get_name() == "Windows")
