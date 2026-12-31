extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	# 1. SongClock DECALAGE SON (offset_ms)
	var clk := SongClock.new(null, 10.666667, 48.583667, 25.0)
	var t_pos: float = clk.sample_at(0, 1.0, true, false)
	check(absf(t_pos - 1.025) < 0.0001, "SongClock +25ms offset (got %.6f)" % t_pos)
	clk.offset_ms = -50.0
	var t_neg: float = clk.sample_at(16667, 1.016667, true, false)
	check(absf(t_neg - 0.966667) < 0.002, "SongClock -50ms offset (got %.6f)" % t_neg)

	# 2. SaveData persistence & 5-level Pong unlocking + Overdrive unlock
	var tmp_save: String = ProjectSettings.globalize_path("res://tests/_tmp_save_test.json")
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(tmp_save)
	var s1 := SaveData.new(tmp_save)
	s1.player_name = "TESTER"
	s1.coins = 1250
	s1.audio_offset_ms = -15
	s1.light_mode = true
	s1.max_light = true
	s1.write_save()
	var s2 := SaveData.new(tmp_save)
	s2.load_save()
	check(s2.player_name == "TESTER" and s2.coins == 1250 and s2.audio_offset_ms == -15 and s2.light_mode and s2.max_light, "SaveData round-trip")
	check(s2.top_level() == 0, "Starts at level 0 (GRATUIT)")

	# Normal Pong progression: beat levels 0..4 -> unlocks Overdrive on MAX X20
	for lv in range(5):
		var m := OverdriveFight.new(100 + lv, false)
		m.save_data = s2
		m.setup_normal(lv, "openai")
		check(not m.boss and m.limit(0) == 9 and m.level_idx == lv, "Normal Pong level %d setup" % lv)
		m.intro = 0.0
		m.hold = 0.0
		m.score[0] = 8
		m.balls = [PongBall.new(408.5, 146.0, 235.0, 0.0)]
		m.step()
		check(m.outcome == "win", "Normal Pong level %d win" % lv)
	check(s2.top_level() == 4 and bool(s2.secret["ready"]) and s2.waiting_overdrive(), "Beating MAX X20 unlocks Overdrive")

	# 3. Overdrive run: random shuffled order, paid bosses never first/last, songs per boss, 3 lives, stage save
	s2.own["x-mapper"] = 1
	var run := OverdriveFight.new(4242, true)
	run.setup_run(s2, false)
	check(run.order_ids.size() == 20 and not run.order_ids.has("mapper"), "Run includes 20 regular bosses (Mapper is in Mode Extra)")
	check(not CheatRegistry.keeps_song(run.order_ids[-1]), "Paid and soul bosses never last")
	check(run.hearts == 3 and run.building and is_equal_approx(run.drop_time - run.song_from, 3.296), "Run starts with 3 lives, on the growl of Bass Roar")
	var first_seen := {}
	for sd in range(600):
		var r := OverdriveFight.new(9000 + sd, true)
		r.setup_run(s2, false)
		first_seen[r.ai_id] = r.song_name
		check(not CheatRegistry.keeps_song(r.order_ids[-1]), "Paid and soul bosses never last")
		check(r.building and r.song_from > 0.0 and r.song_name == str(MusicBank.SONGS.get(r.ai_id, r.song_name)) or r.ai_id == "suno", "%s opens with its own song" % r.ai_id)
		for k in range(r.order_ids.size() - 1):
			var played: String = MusicBank.song_for_round(r.order_ids, k, 0, false, 0)
			check(played != "roar" or r.order_ids[k] == "gemini", "Bass Roar is only for Gemini")
			check(k == 0 or played != MusicBank.song_for_round(r.order_ids, k - 1, 0, false, 0), "Never the same song twice in a row")
	check(first_seen.size() == 20, "All 20 Overdrive bosses can open a run (%d)" % first_seen.size())
	for who in first_seen: # each opening goes through: growl, drop, entrance, match with the cheat on
		var o := OverdriveFight.new(1, true)
		for sd in range(9000, 9600):
			o = OverdriveFight.new(sd, true)
			o.setup_run(s2, false)
			if o.ai_id == who:
				break
		var from: float = o.song_time
		for i in range(240 * 8):
			o.song_time = from + float(i) / 240.0
			o.song_heard_time = o.song_time
			o.song_clock_live = true
			o.step(1.0 / 240.0)
			if i == 240 * 3:
				check(o.building, "%s: still the growl at 3 s" % who)
			if i == 240 * 4:
				check(o.opening and not o.building, "%s: walks in after the drop" % who)
		check(not o.opening and o.intro <= 0.0 and o.dropped, "%s: the match started" % who)
	# The opening: crash during the growl, entrance on the drop, then the match with the cheat at once
	var show := OverdriveFight.new(4243, true)
	show.first_boss = "openai"
	show.setup_run(s2, false)
	show.song_time = show.song_from + 1.57
	show.step()
	check(show.building and show.build_beat == 4, "The crash follows the hits of the growl")
	show.song_time = show.drop_time + 0.014
	show.step()
	check(not show.building and show.opening and show.intro > 3.0, "The boss walks in on the drop")
	var kinds: Array = show.take_events().map(func(e: Dictionary) -> String: return e["kind"])
	check("entrance" in kinds and not "opened" in kinds, "The first landing is on the drop")
	show.song_time = show.drop_time + 3.294
	for i in range(30):
		show.step()
	check(not show.opening and show.intro <= 0.0 and show.is_cheat_active(show.ai_id), "Two bars later the match starts, cheat on")
	# Dark Souls hard (owner): the trick starts simple, doubles each time it is survived, and never calms down
	check(show.fury == 1 and show.power() == 1, "The first trick is readable, not simple (owner)")
	var ladder: Array = []
	for i in range(6):
		show.active_cheats = {show.ai_id: 0.001}
		show.active = 0.0
		show._trick_lost = show.score[1]
		show._cheats(0.01)
		ladder.append(show.power())
	check(ladder == [3, 6, 6, 6, 6, 6], "The trick explodes in two steps and stays at the top")
	show.score[1] += 1
	show.active_cheats = {show.ai_id: 0.001}
	show._cheats(0.01)
	check(show.fury == 4, "A goal does not calm the boss down")
	show._calm_down()
	var lost: Array = []
	for i in range(4): # he loses a point on purpose in every trick
		show._trick_lost = show.score[1] - 1
		show.active_cheats = {show.ai_id: 0.001}
		show._cheats(0.01)
		lost.append(show.fury)
	check(lost == [1, 2, 2, 3], "Losing on purpose does not keep him easy")
	show.fury = 4
	show.pot = [100]
	check(show.stake() == 20 and show.lag_speed() == 160.0, "No free kill on a boss")
	for id in CheatRegistry.META: # 150 HP for all, the stack stops at 20 (owner)
		var one := OverdriveFight.new(9, true)
		one.setup_run(s2, false, id)
		one.pot = [100]
		var exp_stake: int = OverdriveFight.OSU_MOST_DAMAGE if id == "mapper" else OverdriveFight.MOST_DAMAGE
		check(one.limit(0) == 150 and one.limit(1) == 30 and one.stake() == exp_stake, "HP and stack of " + id)
	for id in CheatRegistry.META:
		check(EntranceJokes.ALL[id].size() == 3, "Three entrance jokes for " + id)
	var last_song: String = MusicBank.song_for_round(run.order_ids, run.order_ids.size() - 1, 0, false, 0)
	check(last_song == "liturgy", "Final boss gets Liturgical Scrapyard")
	var openai_idx: int = run.order_ids.find("openai")
	if openai_idx > 0 and openai_idx < run.order_ids.size() - 1:
		check(MusicBank.song_for_round(run.order_ids, openai_idx, 0, false, 0) == "fmgrowl", "ChatGPT gets FM Growl Wobble")

	# Stage save every 5 bosses restores 3 lives
	run.boss_round = 4
	run.beaten = 4
	run.hearts = 1
	run.forced_revival = 0
	run.intro = 0.0
	run.hold = 0.0
	run.score[0] = run.limit(0) - 1
	run.pot = [1]
	run.balls = [PongBall.new(408.5, 146.0, 235.0, 0.0)]
	run.step()
	check(run.ko_next and run.beaten == 5 and run.hearts == 3 and s2.course_at == 5, "Stage 1 saved at boss 5 and restores 3 lives")

	# 4. Full Cheat (3 lives, rank 6) & BetaFight (rank 3, single boss)
	var pro_run := OverdriveFight.new(77, true)
	pro_run.setup_run(s2, true)
	check(pro_run.pro and pro_run.hearts == 3 and pro_run.get_rank() == 6, "Full Cheat has 3 lives and rank 6")
	for fight in [run, pro_run]:
		fight.ai_id = "glm"
		fight._calm_down()
		fight._clear_all_cheats()
		fight.soon = 0.0
		fight.soon_ids.clear()
		var pairs := 0
		var since := 0.0
		for i in range(16000):
			fight._cheats(0.01)
			since += 0.01
			for event in fight.take_events():
				if event.kind == "cheat_start" and event.data.ids.size() == 2:
					check(fight.pro and since >= 39.98 and since <= 50.02, "40-50 active seconds between double cheats: %.2f" % since)
					check(fight.is_cheat_active("glm") and fight.is_cheat_active(event.data.ids[1]) and CheatRegistry.is_field("glm") != CheatRegistry.is_field(event.data.ids[1]), "two compatible cheats active")
					pairs += 1
					since = 0.0
		check(pairs >= 3 if fight.pro else pairs == 0, "Full Cheat borrows, normal Overdrive stays solo")
	var beta_run := OverdriveFight.new(88, true)
	beta_run.setup_run(s2, false, "mapper")
	check(beta_run.beta and beta_run.order_ids == ["mapper"] and beta_run.get_rank() == 3 and beta_run.limit(0) == 150, "BetaFight Mapper setup")

	# Clean up temp save
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(tmp_save)

	if failures == 0:
		print("BATCH A OK: random seed, DECALAGE SON, SaveData, 5 Pong levels, Overdrive unlock, run order, songs, stage save, Pro, Beta")
	quit(failures)
