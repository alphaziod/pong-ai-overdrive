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
	# A prescribed length past the third anchor extends the last segment, never another turn.
	var extra: Array[Vector2] = MapPack._exact(MapPack._curve("P", [Vector2(1,229), Vector2(5,246), Vector2(23,247)], 100.0), 100.0)
	check(absf(extra[-1].distance_to(Vector2(23,247)) - 62.0) < 0.2 and extra[-1].distance_to(Vector2(78,218)) < 0.5, "S20 313647 ms extended arc: %s" % extra[-1])
	var closed := MapPack.read(small + "0,0,1100,2,0,B|100:0|100:0|0:0,2,200\n")
	check(closed.MOVE_RX[-1][6] == [0.0,0.0,100.0,0.0,0.0,0.0], "closed corner retains its return path")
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
		var expected_20: Array[String] = ["make-a-move", "amen", "angry-birds", "cthugha", "cyaegha", "dark-side", "doku-ryuu", "extra-mode", "fuego", "ghost-rule", "heart-attack", "ischezayu", "love-of-the-game", "marshmallow", "no-title", "pika-girl", "say-goodbye", "seedy-try", "sys-404", "trigger"]
		check(MapPack.install(pack(files, "repacked.zip")) == "" and MapPack.list() == expected_20 and MapPack.playable_list().size() == 19 and MapPack.final_boss_key() == "sys-404" and not MapPack.needs_update(), "packed again, another date and another name: %s" % str(MapPack.list()))
		check(MapPack.install(pack({"Pong Overdrive/Pong Overdrive.zip": FileAccess.get_file_as_bytes(his)}, "mega.zip")) == "", "the whole folder of MEGA")
		check(MapPack.install(his) == "" and MapPack.ready(), "his .zip")
		check(not FileAccess.file_exists("user://import.osz") and not FileAccess.file_exists("user://import.tmp"), "nothing left behind")
		for key in ["no-title", "cyaegha", "love-of-the-game", "fuego", "heart-attack", "ischezayu", "pika-girl", "say-goodbye", "seedy-try", "angry-birds", "dark-side", "doku-ryuu", "ghost-rule", "marshmallow", "cthugha", "extra-mode", "amen", "trigger"]:
			check_chart(key)
		for key in MapPack.playable_list():
			var it := MapPack.info(key)
			var marker: Variant = JSON.parse_string(FileAccess.get_file_as_string(MapPack.HOME + key + "/rx.json"))
			check(marker is Dictionary and marker.chart == it.md5 and Vector2i(marker.bookmarks_ms[0], marker.bookmarks_ms[1]) == it.rx_ms and marker.kiai_seconds == it.kiais, key + " imported RX and kiai")
		var bonus_path := MapPack.HOME + MapPack.BONUS_FILE
		var bonus := preload("res://scripts/bonus/partition.gd").new()
		check(FileAccess.get_sha256(bonus_path) == FileAccess.get_sha256(bonus.VAULT_PATH), "imported bonus matches encrypted source")
		check(bonus.read() and bonus.notes.size() == 543 and bonus.samples.size() == 10 and not MapPack.is_s20_vault_unlocked(), "bonus independent of locked final")
		# A prior installation can leave old files behind.
		for legacy in ["airman", "im-addicted"]:
			var dir: String = MapPack.HOME + legacy
			DirAccess.make_dir_recursive_absolute(dir)
			for name in ["map.osu", "song.wav"]:
				if not FileAccess.file_exists(dir + "/" + name):
					FileAccess.open(dir + "/" + name, FileAccess.WRITE).close()
		check(MapPack.list() == expected_20, "legacy files cannot push S20 out of stage 20")
		MapPack.select("sys-404")
		if MapPack.has_s20_vault():
			check(MapPack.data().is_empty() and not DirAccess.dir_exists_absolute(MapPack.HOME + "sys-404"), "encrypted sys_404.dat stays locked until Final Boss Chat")
			check(MapPack.unlock_s20_vault(true), "Final Boss Chat unlocks sys_404.dat in RAM")
		var dm_data: Dictionary = MapPack.data()
		check(dm_data["MOVE_RX"].size() == int(MapPack.info("sys-404")["count"]) and dm_data["MOVE_SPIN"].size() == 3 and dm_data["TEMPOS"].size() >= 20 and is_equal_approx(dm_data.HP, 5.4), "sys-404 loads full chart + 3 spinners + tempos: rx=%d spins=%d tempos=%d" % [dm_data["MOVE_RX"].size(), dm_data["MOVE_SPIN"].size(), dm_data["TEMPOS"].size()])
		MapPack.lock_s20_vault()
		MapPack.select("make-a-move")
		var duel := OverdriveFight.new(5, true)
		duel.setup_run(null, false, "mapper")
		MapPack.select("make-a-move")
		duel.cheats["mapper"].start(duel)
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
		check(MapperCheat.B == 0.296237780191567 and is_equal_approx(MapperCheat.LEN, 39.548119) and is_equal_approx(MapperCheat.OUT, 21.848) and is_equal_approx(MapperCheat.BIG, 36.48 * 0.56), "and Make a Move is as before")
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

func check_chart(key: String) -> void:
	MapPack.select(key)
	check(MapPack.current == key, key + " selectable")
	var info := MapPack.info()
	var audio := MapPack.stream() as AudioStreamWAV
	check(audio != null and absf(audio.get_length() - info.end) < 0.001 and absf(float(audio.loop_begin) / audio.mix_rate - info.from) < 0.001, key + " decoded loop")
	check(float(info.rx) + float(info.out) < float(info.end), key + " RELAX finishes cleanly before audio loop end: %.3f < %.3f" % [float(info.rx) + float(info.out), float(info.end)])
	check(MapPack.art(key) != null and MapPack.floor_art(key) != null, key + " artwork")
	var duel := OverdriveFight.new(5, true)
	duel.setup_run(null, false, "mapper")
	duel.start_with_song()
	var boss: MapperCheat = duel.cheats["mapper"]
	boss.start(duel)
	check(is_equal_approx(duel.song_from, float(info.entry)), key + " Make a Move setup")
	var data := MapperCheat._data
	check(data.MOVE_RX.size() == int(info.count) and not data.JUMPS.is_empty(), key + " chart objects and jumps")
	var phrases := 0
	var rails := 0
	var reverses := 0
	for i in range(32):
		var t: float = info.from + (info.end - info.from) * i / 32.0
		var ball := PongBall.new(350, 146, -360, 0)
		duel.balls.assign([ball])
		if boss._phrase(duel, ball, t) != null:
			phrases += 1
		ball = PongBall.new(30, 146, 320, 0)
		duel.balls.assign([ball])
		if boss._rail(duel, ball, t) != null:
			rails += 1
		var rev_p: Variant = boss._curve(duel, ball, t, true)
		if rev_p != null:
			reverses += 1
			var half_s: float = (float(rev_p["T1"]) - float(rev_p["T0"])) * 0.5
			var half_steps: float = half_s / (MapperCheat.B * 0.5)
			check(float(rev_p["L"]) >= 45.0, key + " reverse slider long enough (no tiny buzz): L=%.1f" % float(rev_p["L"]))
			check(boss._sound_at(float(rev_p["T0"])) and boss._sound_at(float(rev_p["T0"]) + half_s) and half_s >= MapperCheat.B * 0.49 and half_s <= MapperCheat.B * 1.51 and absf(half_steps - roundf(half_steps)) < 0.05, key + " reverse mapped on beat/sound: half=%.3fs" % half_s)
	boss.mods = {"n": 0}
	check(boss._rx_begin(duel, info.rx) and boss.rx.N.size() > 0, key + " populated RELAX")
	check(phrases > 0 and rails > 0 and reverses > 0, key + " phrases, player series and reverses")
	if key in ["no-title", "cyaegha", "fuego", "ischezayu", "say-goodbye"]:
		check(data.TEMPOS.is_empty(), key + " fixed 200 BPM")
		check(is_equal_approx(MapperCheat.B, 0.3), key + " half-beat is 150 ms")
	if key == "ischezayu":
		var js_seen := 0
		for ts in [11.8, 13.8, 19.6, 20.8, 49.2, 55.0]:
			var ib := PongBall.new(30, 146, 320, 0)
			duel.balls.assign([ib])
			var irl: Variant = boss._rail(duel, ib, ts)
			if irl != null:
				for nd in irl["R"]:
					if nd.has("slide"): js_seen += 1
		check(js_seen > 0, "ischezayu converts 1/4 bursts & jump sliders on player turn: %d" % js_seen)
	if key == "fuego":
		# Verify slow-slider feint (81.605s / 86.405s) and stacked sliders (62.105s / 71.705s) work cleanly in _phrase().
		var got_feint := false
		for ts in [76.5, 81.2, 86.1, 87.3, 133.5]:
			var fb := PongBall.new(350, 146, -360, 0)
			duel.balls.assign([fb])
			var fp: Variant = boss._phrase(duel, fb, ts)
			if fp != null and fp.has("feint"):
				got_feint = true
				check(not boss._told(duel, fp, float(fp["T0"])) and boss._told(duel, fp, float(fp["T1"]) - 0.1), "fuego slow slider feints then shows arrow before shot")
		check(got_feint, "fuego slow curved sliders trigger feint")
		var sb := PongBall.new(350, 146, -360, 0)
		duel.balls.assign([sb])
		check(boss._phrase(duel, sb, 61.9) != null and boss._phrase(duel, sb, 71.5) != null, "fuego stacked sliders playable in _phrase()")
	if key == "cyaegha":
		# Verify all 5 kiai C->C->L perfect stacks are logically unstacked in RELAX (readable spacing, zero overlap, slider anchored).
		var min_stack_d: float = 999.0
		var rx_n: Array = boss.rx["N"]
		for k in range(1, rx_n.size()):
			var dt: float = float(rx_n[k]["T"]) - float(rx_n[k - 1]["T"])
			if dt < 0.09:
				var dd: float = Vector2(float(rx_n[k]["x"]), float(rx_n[k]["y"])).distance_to(Vector2(float(rx_n[k - 1]["x"]), float(rx_n[k - 1]["y"])))
				min_stack_d = minf(min_stack_d, dd)
		check(min_stack_d >= 7.0, "cyaegha RELAX unstacks 1/4 perfect triples logically: min_d=%.2f" % min_stack_d)
		# Verify 01:28:835 straight lines & 01:33:635 micro-doublets become angled Sotarks-style jumps in _rail().
		for ts in [88.6, 93.4, 69.3]:
			var b := PongBall.new(30, 146, 320, 0)
			duel.balls.assign([b])
			var rl: Variant = boss._rail(duel, b, ts)
			check(rl != null and rl["R"].size() >= 3, "cyaegha rail valid around %.1fs" % ts)
			if rl != null:
				var rr: Array = rl["R"]
				for k in range(1, rr.size()):
					var dd: float = Vector2(float(rr[k]["x"]) * PongArenaRenderer.WIDE, float(rr[k]["y"])).distance_to(Vector2(float(rr[k - 1]["x"]) * PongArenaRenderer.WIDE, float(rr[k - 1]["y"])))
					check(dd >= 22.0, "cyaegha rail spaced around %.1fs: d=%.1f" % [ts, dd])
		# Verify 00:43:835 tail-to-head cut-back tech sliders stay playable in _phrase().
		var pb := PongBall.new(350, 146, -360, 0)
		duel.balls.assign([pb])
		check(boss._phrase(duel, pb, 43.65) != null, "cyaegha 00:43:835 tech cut-back sliders playable in _phrase()")
	# Verify true uniform 1/2 (or pure 1/1) rhythm across ALL pack maps:
	# - First & last notes are always real taps (_tap_at); max 2 rhythmic bridges per series, never 2 consecutive bridges.
	# - ZERO mixed 1/2 + 1/1 cuts inside any 3+ note series!
	var overmap_bad := 0
	var mixed_cut_bad := 0
	var scan_t: float = float(info["from"])
	while scan_t < float(info["end"]):
		var ser: Array[float] = boss._series(scan_t, 6)
		if not ser.is_empty():
			if not boss._tap_at(ser[0]) or not boss._tap_at(ser[-1]):
				overmap_bad += 1
			var br_n: int = 0
			var prev_br: bool = false
			for k in range(ser.size()):
				var is_br: bool = not boss._tap_at(ser[k])
				if is_br:
					br_n += 1
					if prev_br or not boss._break_at(ser[k]).is_empty():
						overmap_bad += 1
				prev_br = is_br
			if br_n > 2:
				overmap_bad += 1
			if ser.size() >= 3:
				var has_h := false
				var has_w := false
				for k in range(1, ser.size()):
					var gap: float = ser[k] - ser[k - 1]
					if gap < MapperCheat.B * 0.72:
						has_h = true
					elif gap > MapperCheat.B * 0.80:
						has_w = true
				if has_h and has_w:
					mixed_cut_bad += 1
		scan_t += 1.2
	check(overmap_bad == 0, key + " rhythmic light-bridge contract (<=2 non-consecutive bridges, real ends): %d" % overmap_bad)
	check(mixed_cut_bad == 0, key + " zero mixed 1/2+1/1 cuts inside player series: %d" % mixed_cut_bad)
	if key in ["angry-birds", "cthugha", "amen"]:
		# Verify Make-a-Move-style anti-stack spacing across player rails on angry-birds, cthugha, and amen!
		var stack_bad := 0
		var st_t: float = float(info["from"])
		while st_t < float(info["end"]) - 2.0:
			var sb_r := PongBall.new(30, 146, 340, 0)
			duel.balls.assign([sb_r])
			var srl: Variant = boss._rail(duel, sb_r, st_t)
			if srl != null:
				var srr: Array = srl["R"]
				for k in range(1, srr.size()):
					var dd: float = Vector2(float(srr[k]["x"]) * PongArenaRenderer.WIDE, float(srr[k]["y"])).distance_to(Vector2(float(srr[k - 1]["x"]) * PongArenaRenderer.WIDE, float(srr[k - 1]["y"])))
					if dd < 26.0:
						stack_bad += 1
			st_t += 2.5
		check(stack_bad == 0, key + " zero stacked player jumps across song: %d" % stack_bad)
	if key == "extra-mode":
		var replay := preload("res://tests/extra_playthrough.gd").Replay.new()
		for direction in [-1, 1]:
			replay.run(141.5, 155.0, direction)
		check(replay.bad == 0, "extra-mode twin spirals on opposite paddle contacts")
	var kiais: Array = MapPack.info(key).get("kiais", [])
	check(not kiais.is_empty(), key + " has explicit kiai ranges")
	var prev_end: float = -1.0
	for kr in kiais:
		check(kr.size() == 2 and float(kr[0]) < float(kr[1]) and float(kr[0]) >= prev_end, key + " valid ordered kiai range %s" % str(kr))
		check(MapperCheat.is_kiai_song((float(kr[0]) + float(kr[1])) * 0.5), key + " is_kiai_song active inside %s" % str(kr))
		prev_end = float(kr[1])
	if key == "fuego":
		check(MapperCheat.is_kiai_song(38.6) and not MapperCheat.is_kiai_song(39.5), "fuego short kiai flash active at 38.6s, off at 39.5s")
	print("%s: %d objects, %d RELAX, %d phrases, %d series, %d reverses, %d kiai" % [key, data.MOVE_RX.size(), boss.rx.N.size(), phrases, rails, reverses, kiais.size()])
