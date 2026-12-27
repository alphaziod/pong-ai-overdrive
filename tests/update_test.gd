extends SceneTree
# The updater: which version is newer, what it refuses, how it replaces the file.
var bad: int = 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("UPDATE ERROR: " + what)

func release(change: Dictionary = {}, asset: Dictionary = {}) -> Dictionary:
	var a := {"name": "Pong-AI-Overdrive-x86_64.AppImage", "size": 1000, "digest": "sha256:" + "ab".repeat(32), "browser_download_url": GameUpdater.FILES_AT + "v1.2.0/Pong-AI-Overdrive-x86_64.AppImage"}
	a.merge(asset, true)
	var r := {"tag_name": "v1.2.0", "draft": false, "prerelease": false, "assets": [{"name": "SHA256SUMS.txt"}, a]}
	r.merge(change, true)
	return r

func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _init() -> void:
	check(GameUpdater.newer("v1.0.10", "1.0.9") and GameUpdater.newer("v2.0.0", "1.9.9"), "a newer version is seen")
	check(not GameUpdater.newer("v1.0.1", "1.0.1") and not GameUpdater.newer("v1.0.0", "1.0.1"), "never the same one, never an older one")
	check(not GameUpdater.newer("latest", "1.0.0") and not GameUpdater.newer("v1.0", "0.9.0"), "a strange name is refused")
	var good: Dictionary = GameUpdater.read_release(release(), "Linux", GameUpdater.FILES_AT)
	check(good.get("version") == "1.2.0" and good.get("sha") == "ab".repeat(32), "a normal release is read")
	for r in [release({"draft": true}), release({"prerelease": true}), release({"tag_name": "../../x"}), release({"assets": []}), release({}, {"digest": ""}), release({}, {"digest": "sha256:zz"}), release({}, {"size": 0}), release({}, {"browser_download_url": "https://example.com/x"}), null, [], "x", {}]:
		check(GameUpdater.read_release(r, "Linux", GameUpdater.FILES_AT).is_empty(), "refused: %s" % str(r).left(90))
	check(GameUpdater.read_release(release(), "macOS", GameUpdater.FILES_AT).is_empty(), "no file for this system")
	check(GameUpdater.os_badge("Linux") == "LINUX" and GameUpdater.os_badge("Windows") == "WIN" and GameUpdater.os_badge("macOS") == "", "OS auto-detection badge")
	var u := GameUpdater.new()
	u.found = good
	u.state = "found"
	check(u.has_update() and u.label(false).contains("1.2.0") and u.label(true).contains("1.2.0"), "found labels show version")
	check(u.sublabel(false).contains("1 CLIC") and u.sublabel(true).contains("1 CLICK"), "sublabel shows 1-click OS badge")
	u.state = "current"
	check(not u.has_update(), "current state is not an alert")
	u.free()
	check(not GameUpdater.own_build(), "the public build can update itself")
	check(not GameUpdater.numbers(GameUpdater.version()).is_empty(), "the game knows its version")
	for windows in [false, true]:
		var path: String = OS.get_user_data_dir() + "/update_game"
		DirAccess.remove_absolute(path + ".old")
		write(path, "old")
		check(not GameUpdater.install(path, windows) and FileAccess.get_file_as_string(path) == "old", "nothing downloaded: the game stays")
		write(path + ".part", "new")
		check(GameUpdater._same(path + ".part", 3, "new".sha256_text()) and not GameUpdater._same(path + ".part", 3, "old".sha256_text()) and not GameUpdater._same(path + ".part", 4, "new".sha256_text()), "only the right file passes")
		check(GameUpdater.install(path, windows) and FileAccess.get_file_as_string(path) == "new" and not FileAccess.file_exists(path + ".part"), "replaced")
		check(windows or FileAccess.get_unix_permissions(path) & 73 == 73, "it can be started")
	print("UPDATE OK" if bad == 0 else "UPDATE KO")
	quit(bad)
