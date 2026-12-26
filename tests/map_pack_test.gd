extends SceneTree
# The .zip of the owner: refused when it is another one, and the boss is there when it is his.
# It is not in the game: ZIP=path gives it, else only the refusals are tested.
var bad: int = 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("MAP PACK FAILED: " + what)

func pack(files: Dictionary, name: String) -> String:
	var path: String = OS.get_user_data_dir() + "/" + name
	var z := ZIPPacker.new()
	z.open(path)
	for f in files:
		z.start_file(f)
		z.write_file(files[f].to_utf8_buffer() if files[f] is String else files[f])
		z.close_file()
	z.close()
	return path

func _init() -> void:
	MapPack.no_bundle = true
	check(not MapPack.ready(), "no map at the first start")
	check(not SaveData.new().crew().any(func(a: Dictionary) -> bool: return a["id"] == "mapper"), "and no boss")
	check(MapPack.install("/tmp/x.osz") == "IL FAUT LE .ZIP DU JEU", "a map alone")
	check(MapPack.install("/nowhere/x.zip") == "CE FICHIER EST ABIME", "no file")
	check(MapPack.install(pack({"readme.txt": "hello"}, "a.zip")) == "CE N'EST PAS LE .ZIP DU JEU", "another .zip")
	check(MapPack.install(pack({"in.zip": "not a zip"}, "b.zip")) == "CE N'EST PAS LE .ZIP DU JEU", "a false .zip in a .zip")
	var small: String = "osu file format v14\n[Difficulty]\nSliderMultiplier:2\n[TimingPoints]\n0,300,4,2,1,50,1,0\n[HitObjects]\n10,20,300,5,0,0:0:0:0:\n100,200,450,1,0\n30,40,600,1,0\n50,60,900,2,0,B|80:60|80:60|80:90,1,60\n"
	var d: Dictionary = MapPack.read(small)
	check(d["JUMPS"].size() == 1 and d["MOVE"]["n"].size() == 4, "a small map is read")
	var flat: Array = d["MOVE_RX"][3][6]
	check(Vector2(flat[-2], flat[-1]).distance_to(Vector2(80, 90)) < 0.6 and float(d["MOVE_RX"][3][4]) == 990.0, "a curve with a corner: %s" % str(d["MOVE_RX"][3]))
	check(range(0, flat.size(), 2).any(func(i: int) -> bool: return Vector2(flat[i], flat[i + 1]).distance_to(Vector2(80, 60)) < 0.01), "the corner itself is there")
	var long_one: Array[Vector2] = [Vector2.ZERO, Vector2(300, 0), Vector2(280, 200), Vector2(10, 210)]
	var exact: Array[Vector2] = MapPack._exact(long_one, 600.0)
	check(exact.size() == 4 and exact[1] == long_one[1] and exact[2] == long_one[2] and absf(exact[2].distance_to(exact[3]) + 300.0 + long_one[1].distance_to(long_one[2]) - 600.0) < 0.1, "a long slider keeps its corners and its length: %s" % [exact])
	var arc: Array[Vector2] = MapPack._exact(MapPack._curve("P", [Vector2(0, 0), Vector2(50, 50), Vector2(100, 0)], 150.0), 150.0)
	check(arc.all(func(q: Vector2) -> bool: return absf(q.distance_to(Vector2(50, 0)) - 50.0) < 0.05), "a round slider is round")
	var sel := MapSelect.new()
	sel.maps.assign(["a", "b", "c"])
	sel.age = 9.0
	check(sel.zone(380.0, 240.0) == "play" and sel.zone(0.0, 245.0) == "back" and sel.zone(300.0, 122.0) == "map0" and sel.move(1) and sel.move(1) and not sel.move(1), "the list of maps")
	var his: String = OS.get_environment("ZIP")
	if FileAccess.file_exists(his):
		var z := ZIPReader.new()
		z.open(his)
		var files: Dictionary = {}
		for f in z.get_files():
			files[f] = z.read_file(f)
		z.close()
		var one: Dictionary = files.duplicate()
		one.erase(files.keys()[0])
		check(MapPack.install(pack(one, "one.zip")) == "CE N'EST PAS LE .ZIP DU JEU", "a map is missing")
		var more: Dictionary = files.duplicate()
		more["extra.osz"] = "x"
		check(MapPack.install(pack(more, "more.zip")) == "CE N'EST PAS LE .ZIP DU JEU", "something was added")
		var bent: Dictionary = files.duplicate()
		bent[files.keys()[1]] = files.values()[1].duplicate()
		bent[files.keys()[1]][5000] ^= 1
		check(MapPack.install(pack(bent, "bent.zip")) == "CE N'EST PAS LE .ZIP DU JEU", "one bit was changed")
		check(not MapPack.ready() and DirAccess.get_files_at("user://").find("import.tmp") < 0, "nothing was kept")
		check(MapPack.install(pack(files, "repacked.zip")) == "" and MapPack.list().size() == 2, "packed again, another date and another name: %s" % str(MapPack.list()))
		check(MapPack.install(pack({"Pong Overdrive/Pong Overdrive.zip": FileAccess.get_file_as_bytes(his)}, "mega.zip")) == "", "the whole folder of MEGA")
		check(MapPack.install(his) == "" and MapPack.ready(), "his .zip")
		check(not FileAccess.file_exists("user://import.osz") and not FileAccess.file_exists("user://import.tmp"), "nothing left behind")
		MapPack.select("im-addicted")
		var duel := OverdriveFight.new(5, true) # the passages chosen by the owner: these notes, then a shot in the way of the slider
		duel.setup_run(null, false, "mapper")
		var boss: MapperCheat = duel.cheats["mapper"]
		boss.start(duel)
		for want in [[25.8, [25999, 26166, 26333, 26499, 26666]], [27.62, [27833, 27999, 28333]], [56.48, [56666, 56999]], [61.48, [61666, 61999]]]:
			duel.balls[0].x = 340.0
			duel.balls[0].y = 120.0
			duel.balls[0].vx = -400.0
			var play: Variant = boss._phrase(duel, duel.balls[0], float(want[0]) + MapperCheat.LAG)
			check(play != null and play["R"].map(func(q: Dictionary) -> int: return roundi((float(q["T"]) - MapperCheat.LAG) * 1000.0)) == want[1] and float(play["off"]) < 0.3, "his passage at %.2f" % want[0])
		# Intentional (owner): the last slider the player taps points at the boss, whatever the map does, and the rest of the run does not move
		for sd in range(200):
			var tap: Variant = boss._rail(duel, PongBall.new(26.0, 146.0, 320.0, 0.0), MapperCheat.CUE + MapperCheat.LEN * float(sd) / 200.0)
			if tap != null and tap["R"][-1].has("slide"):
				var tip: Array = tap["R"][-1]["slide"]["P"][-1]
				var away := Vector2((float(tip[0]) - float(tap["R"][-1]["x"])) * PongArenaRenderer.WIDE, float(tip[1]) - float(tap["R"][-1]["y"]))
				check(absf(away.angle()) < 0.28, "the last slider points at the boss: %.2f" % away.angle())
		var by_slider: int = 0
		for sd in range(300):
			var at_c: float = MapperCheat.CUE + MapperCheat.LEN * float(sd) / 300.0
			duel.cheats["mapper"].osu["t"] = at_c - MapperCheat.CUE
			var any_p: Variant = duel.cheats["mapper"]._phrase(duel, duel.balls[0], at_c)
			if any_p != null:
				by_slider += 1
				var end_y: float = float(any_p["P"][0][1]) + float(any_p["vy"]) * (float(any_p["P"][0][0]) - 24.0) / -float(any_p["vx"])
				check(end_y > 46.0 and end_y < 246.0, "a slider shoots at the player's side, never at a wall: %.0f" % end_y)
				var body: Dictionary = any_p["R"][-1]["slide"]
				check(int(body["times"]) % 2 == 1 and absf(float(body["P"][-1][0]) - float(any_p["P"][0][0])) < 0.1, "the ball leaves from the end that is drawn, never backwards: %d %.1f %.1f" % [int(body["times"]), float(body["P"][-1][0]), float(any_p["P"][0][0])])
		check(by_slider > 210, "his combos end on a real slider of the map: %d of 300" % by_slider)
		check(MapperCheat.AR == 9.7 and is_equal_approx(MapperCheat.B, 1.0 / 3.0) and MusicBank.cue("move") == 10.69, "his tempo and his approach")
		var slides: int = 0
		for run in MapPack.data()["JUMPS"]:
			slides += run[2].size() if run.size() > 2 else 0
		var osz: Array = MapPack.data()["MOVE"]["s"]
		check(osz.size() > 80, "all his sliders are there: %d" % osz.size())
		check(slides > 60, "the jump sliders are in the runs: %d" % slides)
		var little: int = 0
		for h in osz:
			little += int(float(h[2]) < 100.0)
		check(little > osz.size() / 2, "most of his sliders are small, with their true size: %d of %d" % [little, osz.size()])
		MapPack.select("make-a-move")
		duel.cheats["mapper"].only = "wave"
		for sd in range(60):
			var w_at: float = MapperCheat.CUE + 0.5 * float(sd)
			duel.cheats["mapper"].osu["t"] = w_at - MapperCheat.CUE
			for back in [false, true]:
				var w_p: Variant = duel.cheats["mapper"]._curve(duel, duel.balls[0], w_at, back)
				if w_p != null:
					var from_p: Array = w_p["P"][0] if back else w_p["P"][-1]
					var lands: float = float(from_p[1]) + float(w_p["vy"]) * (float(from_p[0]) - 24.0) / -float(w_p["vx"])
					check(lands > 46.0 and lands < 246.0, "the wave never shoots at a wall: %.0f" % lands)
		duel.cheats["mapper"].only = ""
		check(MapperCheat.B == 0.296237780191567 and MapperCheat.LEN == 40.288338 and MapperCheat.OUT == 20.0 and is_equal_approx(MapperCheat.BIG, 36.48 * 0.56), "and Make a Move is as before")
		var song: AudioStreamWAV = MapPack.stream()
		check(song != null and song.loop_mode == AudioStreamWAV.LOOP_FORWARD and absf(song.get_length() - MapPack.SONG_END) < 0.001, "the song loops")
		check(MapPack.data()["MOVE_RX"].size() == 206, "every note is there")
		var kept: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/mapper_data.json"))["MOVE"]["s"]
		var real: Array = MapPack.data()["MOVE"]["s"]
		check(real.size() == 55 and kept.size() == 55 and absf(float(kept[30][1][20]) - float(real[30][1][20])) < 0.001, "the 55 sliders of Sotarks: %d %d" % [real.size(), kept.size()])
		MapPack.no_bundle = false
		MapPack.try_as_player(true)
		check(not MapPack.ready() and GameUpdater.own_build(), "the owner tries the way of the players, and his build stays his")
		check(not MapPack.install("/tmp/x.osz").is_empty() and not MapPack.ready(), "a wrong file changes nothing")
		check(MapPack.install(his) == "" and MapPack.ready(), "then he plays with the file")
		MapPack.try_as_player(true)
		MapPack.try_as_player(false)
		MapPack.select("make-a-move")
		check(MapPack.ready() and MapPack.bundled(), "he gave up: his song is back")
		MapPack.no_bundle = true
		var with_it := SaveData.new()
		with_it.own["x-mapper"] = 1
		check(with_it.crew().any(func(a: Dictionary) -> bool: return a["id"] == "mapper"), "the boss is there")
		print("MAP PACK: his .zip tested")
	print("MAP PACK OK" if bad == 0 else "MAP PACK FAILED: %d" % bad)
	quit(1 if bad else 0)
