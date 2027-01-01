extends SceneTree
# V2-B03: death screen (summary, cause FR/EN, rematch with hearts, checkpoint at 0 hearts, no free rematch, record once).

const DT: float = 1.0 / 260.0
var bad: int = 0
var tmp_dir: String = ""

func check(ok: bool, what: String, data: Dictionary = {}) -> void:
	if not ok:
		bad += 1
		printerr("FAIL " + what + ("" if data.is_empty() else " " + str(data)))

func _lum(hex: String) -> float:
	var c := Color(hex)
	var ch: Array[float] = [c.r, c.g, c.b]
	for i in range(3):
		ch[i] = ch[i] / 12.92 if ch[i] <= 0.04045 else pow((ch[i] + 0.055) / 1.055, 2.4)
	return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2]

func _contrast(a: String, b: String) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)

# SaveData wrapper counting record_result calls and keeping their arguments.
class CountingSave extends SaveData:
	var calls: Array[Dictionary] = []
	func _init(save_path: String = SaveData.DEFAULT_PATH) -> void:
		super(save_path)
	func record_result(boss_id: String, left: int, tricks: int, time: float, won: bool) -> Array[String]:
		calls.append({"boss_id": boss_id, "left": left, "tricks": tricks, "time": time, "won": won})
		return super.record_result(boss_id, left, tricks, time, won)

# A live run fight with a save: no intro, no hold, no AI tricks during the test.
func live_run(save: SaveData, pro: bool = false, beta_id: String = "", seed_value: int = 4242) -> OverdriveFight:
	var f := OverdriveFight.new(seed_value)
	f.setup_run(save, pro, beta_id)
	f.locale = PongLocale.new()
	f.forced_revival = 0
	f.building = false
	f.dropped = true
	f.song_time = f.drop_time
	f.intro = 0.0
	f.hold = 0.0
	f.wait = 1000000.0
	return f

# The player concedes a goal (ball out on his side, x < -8).
func left_goal(f: OverdriveFight, fire: int = 0, cause: String = "") -> void:
	var ball := PongBall.new(-8.5, 146.0, -235.0, 0.0)
	ball.fire = fire
	if not cause.is_empty():
		ball.meta["cause"] = cause
	f.balls = [ball]
	f.hold = 0.0
	f.step()

func drain(r: PongArenaRenderer, f: OverdriveFight) -> void:
	for ev in f.take_events():
		r.event(ev)

func test_summary_and_cause() -> void:
	var save := CountingSave.new(tmp_dir + "/summary.json")
	var f := live_run(save, false, "", 123)
	var boss: String = f.ai_id
	save.records[boss] = {"best_left": -1, "best_tricks": 7, "best_time": 0.0, "wins": 0, "deaths": 0}
	var r := PongArenaRenderer.new()
	r.fight = f
	var loc_en := PongLocale.new()
	loc_en.english = true
	loc_en.tr_str("X")
	# values: boss 113 HP left, 3 tricks survived, 2 hearts left after the first lost heart
	f.score[0] = 37
	f.tricks_survived = 3
	f.best_trick_streak = 2
	f.score[1] = f.limit(1) - 1
	left_goal(f)
	drain(r, f)
	check(f.falling and f.hearts == 2 and f.outcome.is_empty(), "first lost heart: falling with 2 hearts")
	var s: Dictionary = f.death_summary()
	check(int(s.get("boss_hp_left", -1)) == 113 and int(s.get("tricks_survived", -1)) == 3 and int(s.get("best_trick_streak", -1)) == 2 and int(s.get("hearts_left", -1)) == 2, "summary values from V1-A11", s)
	var lines: Array[String] = r.death_summary_lines()
	check(lines.size() == 4, "four summary lines")
	check(lines[0] == "BOSS A 113 PV PRES", "FR boss HP line: " + lines[0])
	check(lines[1] == "TU AS SURVECU A 3 TRICHES (RECORD : 7)", "FR tricks + record line: " + lines[1])
	check(lines[2] == "2 COEURS RESTANTS", "FR hearts line: " + lines[2])
	check(lines[3] == "CAUSE : BUT CLASSIQUE  -  1 PV", "FR cause line: " + lines[3])
	var en: Array[String] = r.death_summary_lines(loc_en)
	check(en[0] == "BOSS 113 HP LEFT", "EN boss HP line: " + en[0])
	check(en[1] == "YOU SURVIVED 3 CHEATS (RECORD: 7)", "EN cheats + record line: " + en[1])
	check(en[2] == "2 HEARTS LEFT", "EN hearts line: " + en[2])
	check(en[3] == "CAUSE: PLAIN GOAL  -  1 HP", "EN cause line: " + en[3])
	check(r.death_meta_line() == "MORT N 1  -  BOSS 1 / %d" % f.order_ids.size(), "FR meta line: " + r.death_meta_line())
	check(r.death_meta_line(loc_en) == "DEATH 1  -  BOSS 1 / %d" % f.order_ids.size(), "EN meta line: " + r.death_meta_line(loc_en))
	f.boss_round = 4
	check(r.death_meta_line() == "MORT N 1  -  BOSS 5 / %d" % f.order_ids.size(), "meta line follows the boss round: " + r.death_meta_line())
	# 1 trick, 1 heart left, 1 HP left
	var save2 := CountingSave.new(tmp_dir + "/summary_single.json")
	var f2 := live_run(save2, false, "", 77)
	r.fight = f2
	f2.score[0] = 149
	f2.tricks_survived = 1
	f2.hearts = 2
	f2.score[1] = f2.limit(1) - 1
	left_goal(f2)
	var l2: Array[String] = r.death_summary_lines()
	check(l2[0] == "BOSS A 1 PV PRES", "FR single HP line: " + l2[0])
	check(l2[1] == "TU AS SURVECU A 1 TRICHE (RECORD : 1)", "FR singular trick line: " + l2[1])
	check(l2[2] == "1 COEUR RESTANT", "FR singular heart line: " + l2[2])
	var e2: Array[String] = r.death_summary_lines(loc_en)
	check(e2[0] == "BOSS 1 HP LEFT" and e2[1] == "YOU SURVIVED 1 CHEAT (RECORD: 1)" and e2[2] == "1 HEART LEFT", "EN singular forms: " + str(e2))
	# 0 tricks, active cheat cause
	var save3 := CountingSave.new(tmp_dir + "/summary_zero.json")
	var f3 := live_run(save3, false, "", 78)
	r.fight = f3
	f3.score[0] = 0
	f3.tricks_survived = 0
	f3.active = 9.0
	f3.active_cheats = {"ernie": 9.0}
	f3.score[1] = f3.limit(1) - 1
	left_goal(f3)
	var l3: Array[String] = r.death_summary_lines()
	check(l3[0] == "BOSS A 150 PV PRES", "FR full HP line: " + l3[0])
	check(l3[1] == "TU AS SURVECU A 0 TRICHES (RECORD : 0)", "FR zero trick line: " + l3[1])
	check(l3[2] == "2 COEURS RESTANTS", "FR hearts after first death: " + l3[2])
	check(l3[3] == "CAUSE : TAXI SANS CHAUFFEUR  -  1 PV", "FR cause from the active cheat: " + l3[3])
	check(r.death_cause_label(true) == "DRIVERLESS TAXI", "EN cause label from the active cheat: " + r.death_cause_label(true))
	check(r.death_summary_lines(loc_en)[3] == "CAUSE: DRIVERLESS TAXI  -  1 HP", "EN cause line from the active cheat: " + r.death_summary_lines(loc_en)[3])
	# 0 hearts and unknown cause
	var save4 := CountingSave.new(tmp_dir + "/summary_unknown.json")
	var f4 := live_run(save4, false, "", 79)
	r.fight = f4
	f4.hearts = 1
	f4.score[0] = 50
	f4.score[1] = f4.limit(1) - 1
	left_goal(f4, 0, "mystere")
	var l4: Array[String] = r.death_summary_lines()
	check(f4.outcome == "lose" and f4.hearts == 0, "last heart lost: defeat with 0 hearts")
	check(l4[0] == "BOSS A 100 PV PRES", "FR HP line at defeat: " + l4[0])
	check(l4[2] == "0 COEURS RESTANTS", "FR zero hearts line: " + l4[2])
	check(l4[3] == "CAUSE : CAUSE INCONNUE  -  1 PV", "FR unknown cause line: " + l4[3])
	var e4: Array[String] = r.death_summary_lines(loc_en)
	check(e4[2] == "0 HEARTS LEFT", "EN zero hearts line: " + e4[2])
	check(e4[3] == "CAUSE: UNKNOWN CAUSE  -  1 HP", "EN unknown cause line: " + e4[3])
	# a renderer without a fight stays neutral
	r.fight = null
	check(r.death_action() == "" and r.death_prompt() == "" and r.death_meta_line() == "" and r.death_seconds() == 0.0, "no fight: no death screen action or prompt")
	check(r.death_summary_lines().size() == 4 and r.death_cause_label() == "CAUSE INCONNUE", "no fight: safe fallback summary")
	r.free()

func test_cause_all_ids() -> void:
	var save := CountingSave.new(tmp_dir + "/causes.json")
	var f := live_run(save, false, "", 55)
	var r := PongArenaRenderer.new()
	r.fight = f
	var loc_en := PongLocale.new()
	loc_en.english = true
	loc_en.tr_str("X")
	for id in DeathCause.KNOWN_IDS:
		f.death_causes.clear()
		f.death_causes.append(id)
		check(r.death_cause_label() == DeathCause.label(id, false), "FR cause label: " + id)
		check(r.death_cause_label(true) == DeathCause.label(id, true), "EN cause label: " + id)
		var fr_line: String = r.death_summary_lines()[3]
		check(fr_line == "CAUSE : %s  -  1 PV" % DeathCause.label(id, false), "FR cause line: " + id + " -> " + fr_line)
		var en_line: String = r.death_summary_lines(loc_en)[3]
		check(en_line == "CAUSE: %s  -  1 HP" % DeathCause.label(id, true), "EN cause line: " + id + " -> " + en_line)
	f.death_causes.clear()
	f.death_causes.append("mystere")
	check(r.death_cause_label() == DeathCause.FALLBACK[0] and r.death_cause_label(true) == DeathCause.FALLBACK[1], "unknown cause falls back in FR and EN")
	check(r.death_summary_lines(loc_en)[3] == "CAUSE: UNKNOWN CAUSE  -  1 HP", "unknown cause line in EN")
	f.death_causes.clear()
	check(r.death_cause_label() == "CAUSE INCONNUE" and r.death_cause_label(true) == "UNKNOWN CAUSE", "no cause recorded falls back in FR and EN")
	r.free()

func test_rematch() -> void:
	var save := CountingSave.new(tmp_dir + "/rematch.json")
	var f := live_run(save, false, "", 101)
	var r := PongArenaRenderer.new()
	r.fight = f
	var boss: String = f.ai_id
	var round_idx: int = f.boss_round
	var rank_before: int = f.get_rank()
	f.score[0] = 20
	f.tricks_survived = 1
	f.score[1] = f.limit(1) - 1
	left_goal(f)
	check(f.falling and f.hearts == 2 and f.outcome.is_empty(), "death with hearts left")
	check(r.death_action() == "rematch" and r.death_rematch_allowed(), "action is rematch while hearts remain")
	check(r.death_resume_boss() == 1, "a rematch is not a checkpoint resume")
	check(r.death_prompt() == "ESPACE : REJOUER CE BOSS  -  ECHAP : MENU", "FR rematch prompt: " + r.death_prompt())
	var loc_en := PongLocale.new()
	loc_en.english = true
	loc_en.tr_str("X")
	check(r.death_prompt(loc_en) == "SPACE: REMATCH BOSS  -  ESC: MENU", "EN rematch prompt: " + r.death_prompt(loc_en))
	# existing click retry path unchanged: ignored before 0.8 s, brings the same boss back after 0.8 s
	for i in range(130):
		f.step()
	check(f.falling and f.end_t < 0.8, "still falling at 0.5 s")
	f.resume_after_death()
	check(f.falling, "click retry ignored before 0.8 s")
	for i in range(104):
		f.step()
	check(f.falling and f.end_t >= 0.8, "still falling until the click retry is allowed")
	f.resume_after_death()
	check(not f.falling and f.intro == 1.8, "existing click retry: boss back with the 1.8 s intro")
	check(f.ai_id == boss and f.boss_round == round_idx and f.get_rank() == rank_before and f.order_ids[0] == boss, "click retry: same boss, same round, same difficulty")
	check(f.hearts == 2, "click retry keeps the hearts")
	check(f.score[0] == 0 and f.score[1] == 0 and f.tricks_survived == 0, "click retry resets the fight")
	# fast rematch hook: same boss in at most 1.5 s, card skipped, difficulty unchanged
	check(f.has_method("rematch"), "fight.rematch() is wired")
	f.intro = 0.0
	f.hold = 0.0
	f.pause_left = 0.0
	f.dropped = true
	f.score[0] = 15
	f.score[1] = f.limit(1) - 1
	left_goal(f)
	check(f.falling and f.hearts == 1, "second death with one heart left")
	for i in range(130):
		f.step()
	check(not f.rematch() and f.falling, "fast rematch refused before 0.7 s")
	for i in range(54):
		f.step()
	check(f.end_t >= 0.7, "fast rematch window reached: %.4f" % f.end_t)
	var ok: bool = f.rematch()
	check(ok and not f.falling, "fast rematch accepted at 0.7 s")
	check(f.intro == 0.0 and f.pause_left == 0.0 and not f.building, "fast rematch skips the intro card")
	check(f.ai_id == boss and f.boss_round == round_idx and f.get_rank() == rank_before and f.order_ids[0] == boss, "fast rematch: same boss, same difficulty")
	check(f.hearts == 1, "fast rematch keeps the hearts")
	var steps: int = 0
	while f.hold > 0.0 and steps < 1000:
		f.step()
		steps += 1
	var delay: float = 0.7 + float(steps) * DT
	check(f.hold <= 0.0 and f.intro <= 0.0 and delay <= 1.5, "fast rematch: ball live within 1.5 s of death (%.3f s)" % delay)
	r.free()

func test_checkpoint_no_free_rematch() -> void:
	var save := CountingSave.new(tmp_dir + "/checkpoint.json")
	var f := live_run(save, false, "", 202)
	var r := PongArenaRenderer.new()
	r.fight = f
	var order: Array[String] = f.order_ids.duplicate()
	var total: int = order.size()
	# a saved course (pause and leave) exists before the last heart is lost
	save.save_course(order, 5)
	f.hearts = 1
	f.score[0] = 60
	f.score[1] = f.limit(1) - 1
	left_goal(f)
	check(f.outcome == "lose" and f.hearts == 0, "last heart lost: defeat with 0 hearts")
	check(save.course_at == 0 and save.course_order.is_empty(), "owner rule kept: 0 hearts clears the saved course")
	check(r.death_action() == "checkpoint", "0 hearts: checkpoint action, not rematch: " + r.death_action())
	check(not r.death_rematch_allowed(), "no free rematch at 0 hearts")
	check(r.death_resume_boss() == 1, "after the clear the saved-course resume opens boss 1")
	check(r.death_prompt() == "ESPACE : REPRISE AU BOSS 1  -  ECHAP : MENU", "FR checkpoint prompt: " + r.death_prompt())
	var loc_en := PongLocale.new()
	loc_en.english = true
	loc_en.tr_str("X")
	check(r.death_prompt(loc_en) == "SPACE: RESUME AT BOSS 1  -  ESC: MENU", "EN checkpoint prompt: " + r.death_prompt(loc_en))
	check(not r.death_prompt().contains("REJOUER") and not r.death_prompt(loc_en).contains("REMATCH"), "0-heart prompt never offers a rematch")
	# the existing saved-course resume really starts at boss 1 after the clear
	var resumed := live_run(save, false, "", 203)
	check(resumed.boss_round == 0 and resumed.ai_id == resumed.order_ids[0], "saved-course resume after 0 hearts starts at boss 1")
	# a saved checkpoint labels the boss the existing resume opens
	save.save_course(order, 5)
	var f2 := live_run(save, false, "", 204)
	r.fight = f2
	f2.outcome = "lose"
	f2.falling = false
	check(f2.boss_round == 5, "setup_run resumes at the saved checkpoint round")
	check(r.death_resume_boss() == 6 and r.death_prompt() == "ESPACE : REPRISE AU BOSS 6  -  ECHAP : MENU", "checkpoint label follows save.course_at + 1: " + r.death_prompt())
	check(r.death_prompt(loc_en) == "SPACE: RESUME AT BOSS 6  -  ESC: MENU", "EN checkpoint label: " + r.death_prompt(loc_en))
	save.course_at = 99
	check(r.death_resume_boss() == total, "checkpoint boss clamps to the course size")
	save.course_at = 5
	f2.pro = true
	check(r.death_resume_boss() == 1 and r.death_prompt() == "ESPACE : REPRISE AU BOSS 1  -  ECHAP : MENU", "PRO run resumes at boss 1")
	# inconsistent state: falling with 0 hearts is never a rematch
	var f3 := live_run(save, false, "", 205)
	r.fight = f3
	f3.hearts = 0
	f3.falling = true
	f3.outcome = ""
	check(r.death_action() != "rematch" and not r.death_rematch_allowed(), "falling with 0 hearts is never a rematch")
	check(not r.death_prompt().contains("REJOUER"), "falling with 0 hearts offers no REJOUER")
	# beta boss: menu
	var b := live_run(save, false, "grok", 206)
	r.fight = b
	b.hearts = 1
	b.score[1] = b.limit(1) - 1
	left_goal(b)
	check(b.beta and b.outcome == "lose" and b.hearts == 0, "beta boss defeat")
	check(r.death_action() == "menu" and not r.death_rematch_allowed(), "beta boss: menu action")
	check(r.death_prompt() == "ESPACE : RETOUR AU MENU  -  ECHAP : MENU", "beta prompt: " + r.death_prompt())
	check(r.death_prompt(loc_en) == "SPACE: BACK TO THE MENU  -  ESC: MENU", "EN beta prompt: " + r.death_prompt(loc_en))
	# boss outside a run: menu
	var nb := OverdriveFight.new(207, true)
	nb.intro = 0.0
	nb.outcome = "lose"
	r.fight = nb
	check(r.death_action() == "menu", "boss outside a run: menu action")
	# normal Pong keeps the old screen
	var normal := OverdriveFight.new(208, false)
	normal.setup_normal(0, "openai")
	normal.intro = 0.0
	normal.outcome = "lose"
	r.fight = normal
	check(r.death_action() == "" and r.death_prompt() == "" and not r.death_rematch_allowed(), "normal Pong lose screen unchanged")
	r.free()

func test_record_once() -> void:
	var save := CountingSave.new(tmp_dir + "/record.json")
	var f := live_run(save, false, "", 303)
	var r := PongArenaRenderer.new()
	r.fight = f
	var boss: String = f.ai_id
	drain(r, f)
	check(r.death_record_count == 0 and save.calls.is_empty(), "no record before a death")
	check(r.death_broken_records.is_empty(), "no broken record before a death")
	r.now = 100.0
	r.event({"kind": "round_enter", "data": {}})
	r.now = 102.25
	f.score[0] = 37
	f.tricks_survived = 3
	f.score[1] = f.limit(1) - 1
	left_goal(f)
	check(f.falling and f.hearts == 2 and f.deaths == 1, "first lost heart")
	drain(r, f)
	check(save.calls.size() == 1, "record_result called once for the lost heart: %d" % save.calls.size())
	check(r.death_record_count == 1, "renderer counts one record call")
	var c: Dictionary = save.calls[0] if not save.calls.is_empty() else {}
	check(str(c.get("boss_id", "")) == boss, "record boss id: " + str(c.get("boss_id", "")))
	check(int(c.get("left", -1)) == 113, "record boss HP left: %s" % str(c.get("left", -1)))
	check(int(c.get("tricks", -1)) == 3, "record tricks survived: %s" % str(c.get("tricks", -1)))
	check(absf(float(c.get("time", -1.0)) - 2.25) <= 0.01, "record seconds since the round start: %s" % str(c.get("time", -1.0)))
	check(bool(c.get("won", true)) == false, "record won = false")
	var rec: Dictionary = save.records.get(boss, {})
	check(int(rec.get("deaths", -1)) == 1 and int(rec.get("best_left", -1)) == 113 and int(rec.get("best_tricks", -1)) == 3 and int(rec.get("wins", -1)) == 0, "record stored in save.records", rec)
	check(r.death_broken_records == ["best_left", "best_tricks"], "first death breaks best_left and best_tricks: " + str(r.death_broken_records))
	# the summary reads the record and the duplicate event never records again
	var lines: Array[String] = r.death_summary_lines()
	check(lines[1] == "TU AS SURVECU A 3 TRICHES (RECORD : 3)", "summary shows the updated record: " + lines[1])
	check(not r.death_record(), "death_record refuses a second call for the same death")
	r.event({"kind": "heart_lost", "data": {"hearts": 2}})
	check(save.calls.size() == 1 and r.death_record_count == 1, "the same death event never records twice")
	# a second lost heart in the same run: one more call, worse HP, no new record
	for i in range(235):
		f.step()
	f.resume_after_death()
	check(not f.falling and f.intro == 1.8, "retry after the first heart loss")
	f.intro = 0.0
	f.hold = 0.0
	f.pause_left = 0.0
	f.dropped = true
	f.score[0] = 0
	f.score[1] = f.limit(1) - 1
	r.now = 104.0
	left_goal(f)
	check(f.hearts == 1 and f.deaths == 2, "second lost heart")
	drain(r, f)
	check(f.falling and save.calls.size() == 2, "one record_result per lost heart: %d" % save.calls.size())
	c = save.calls[1] if save.calls.size() > 1 else {}
	check(int(c.get("left", -1)) == 150 and int(c.get("tricks", -1)) == 0 and bool(c.get("won", true)) == false, "second record: fresh fight values")
	check(float(c.get("time", -1.0)) >= 0.0 and is_finite(float(c.get("time", -1.0))), "record time finite and >= 0")
	rec = save.records.get(boss, {})
	check(int(rec.get("deaths", -1)) == 2 and int(rec.get("best_left", -1)) == 113 and int(rec.get("best_tricks", -1)) == 3, "worse death keeps the bests and counts the death", rec)
	check(r.death_broken_records.is_empty(), "worse death breaks no record")
	# 0-heart defeat records once through the lose event
	var save_lose := CountingSave.new(tmp_dir + "/record_lose.json")
	var fl := live_run(save_lose, false, "", 304)
	r.fight = fl
	drain(r, fl)
	r.event({"kind": "round_enter", "data": {}})
	fl.hearts = 1
	fl.score[0] = 120
	fl.tricks_survived = 5
	fl.score[1] = fl.limit(1) - 1
	left_goal(fl)
	check(fl.outcome == "lose" and fl.hearts == 0, "0-heart defeat")
	drain(r, fl)
	check(save_lose.calls.size() == 1 and int(save_lose.calls[0].get("left", -1)) == 30 and int(save_lose.calls[0].get("tricks", -1)) == 5 and bool(save_lose.calls[0].get("won", true)) == false, "lose event records once with the final values")
	check(int(save_lose.records.get(fl.ai_id, {}).get("deaths", -1)) == 1, "lose event stored in save.records")
	# trial, tryout and debug runs never write records
	var quiet := CountingSave.new(tmp_dir + "/record_quiet.json")
	for flag in ["trial", "tryout", "own_course"]:
		var sf := live_run(quiet, false, "", 410)
		match flag:
			"trial":
				sf.trial = true
			"tryout":
				sf.tryout = true
			"own_course":
				sf.own_course = true
		r.fight = sf
		r.event({"kind": "round_enter", "data": {}})
		var n0: int = r.death_record_count
		sf.hearts = 2
		sf.score[1] = sf.limit(1) - 1
		left_goal(sf)
		drain(r, sf)
		check(sf.falling and quiet.calls.is_empty() and r.death_record_count == n0, "no record for " + flag)
	# a boss outside a run, normal Pong, and no save: no record, no crash
	var n1: int = r.death_record_count
	var nb := OverdriveFight.new(420, true)
	nb.save_data = quiet
	nb.intro = 0.0
	r.fight = nb
	r.event({"kind": "heart_lost", "data": {"hearts": 2}})
	check(quiet.calls.is_empty() and r.death_record_count == n1, "no record outside a run")
	var normal := OverdriveFight.new(421, false)
	normal.save_data = quiet
	normal.setup_normal(0, "openai")
	r.fight = normal
	r.event({"kind": "lose", "data": {}})
	check(quiet.calls.is_empty() and r.death_record_count == n1, "no record in normal Pong")
	var ns := live_run(null, false, "grok", 422)
	r.fight = ns
	r.event({"kind": "round_enter", "data": {}})
	ns.hearts = 2
	ns.score[1] = ns.limit(1) - 1
	left_goal(ns)
	drain(r, ns)
	check(ns.falling and r.death_record_count == n1 and quiet.calls.is_empty(), "no save: no record and no crash")
	# source locks: one record_result call in modular renderer/results.gd, display only
	var res_src: String = FileAccess.get_file_as_string("res://scripts/renderer/results.gd")
	check(res_src.count("record_result(") == 1, "one record_result call site in renderer/results.gd")
	check(res_src.contains("s.record_result(f.ai_id,") and res_src.contains("death_seconds(view), false)"), "record_result gets the boss id, the summary values, the seconds and won = false")
	check(not res_src.contains("resume_after_death") and not res_src.contains(".clear_course(") and not res_src.contains("._retry("), "renderer does not change gameplay or the saved course")
	r.free()

func test_draw_and_layout() -> void:
	var c2d := Canvas2D.new()
	root.add_child(c2d)
	await process_frame
	var gfx := ArcadeGfx.new(c2d)
	var loc_fr := PongLocale.new()
	var loc_en := PongLocale.new()
	loc_en.english = true
	loc_en.tr_str("X")
	var save := CountingSave.new(tmp_dir + "/layout.json")
	var f := live_run(save, false, "", 505)
	var r := PongArenaRenderer.new()
	r.fight = f
	r.canvas = c2d
	r.gfx = gfx
	# vertical layout: title, 4 summary lines, prompt, meta and ladder stay inside the verdict plate (46..246)
	var hp_scale: float = PongArenaRenderer.DEATH_HP_SCALE
	var line_scale: float = PongArenaRenderer.DEATH_LINE_SCALE
	var prompt_scale: float = PongArenaRenderer.DEATH_PROMPT_SCALE
	var meta_scale: float = PongArenaRenderer.DEATH_META_SCALE
	check(hp_scale >= 1.33 and line_scale >= 1.33 and prompt_scale >= 1.33 and meta_scale >= 1.33, "essential death texts at the V2 7.1 minimum scale (>= 1.33)")
	var title_bottom: float = 109.0 + 5.0 * 5.0
	check(PongArenaRenderer.DEATH_FADE < 0.7, "the summary is readable before the fast rematch delay (0.7 s)")
	check(PongArenaRenderer.DEATH_HP_Y >= title_bottom, "HP line below the verdict title")
	check(PongArenaRenderer.DEATH_TRICKS_Y >= PongArenaRenderer.DEATH_HP_Y + 5.0 * hp_scale, "tricks line below HP")
	check(PongArenaRenderer.DEATH_HEARTS_Y >= PongArenaRenderer.DEATH_TRICKS_Y + 5.0 * line_scale, "hearts line below tricks")
	check(PongArenaRenderer.DEATH_CAUSE_Y >= PongArenaRenderer.DEATH_HEARTS_Y + 5.0 * line_scale, "cause line below hearts")
	check(PongArenaRenderer.DEATH_PROMPT_Y >= PongArenaRenderer.DEATH_CAUSE_Y + 5.0 * line_scale, "prompt below cause")
	check(PongArenaRenderer.DEATH_META_Y >= PongArenaRenderer.DEATH_PROMPT_Y + 5.0 * prompt_scale, "meta below prompt")
	check(PongArenaRenderer.DEATH_LADDER_Y - 1.0 >= PongArenaRenderer.DEATH_META_Y + 5.0 * meta_scale, "ladder below meta")
	check(PongArenaRenderer.DEATH_LADDER_Y + 16.0 <= 246.0, "ladder inside the verdict plate")
	# contrast on the #030308 verdict plate (AA normal text >= 4.5; the scale 5 title is large text >= 3.0)
	check(_contrast(PongArenaRenderer.DEATH_TITLE_COL, "#030308") >= 3.0, "title contrast (large text)")
	for col in [PongArenaRenderer.DEATH_HP_COL, PongArenaRenderer.DEATH_LINE_COL, PongArenaRenderer.DEATH_HEARTS_COL, PongArenaRenderer.DEATH_CAUSE_COL, PongArenaRenderer.DEATH_PROMPT_COL, PongArenaRenderer.DEATH_META_COL]:
		check(_contrast(str(col), "#030308") >= 4.5, "line contrast on the verdict plate: " + str(col))
	# worst-case strings fit the width in FR and EN at the declared scales
	var total: int = f.order_ids.size()
	f.score[0] = 0
	f.tricks_survived = 99
	f.hearts = 3
	save.records[f.ai_id] = {"best_left": -1, "best_tricks": 99, "best_time": 0.0, "wins": 0, "deaths": 0}
	for lang in [false, true]:
		var loc: PongLocale = loc_en if lang else loc_fr
		var tag: String = "EN" if lang else "FR"
		var lines: Array[String] = r.death_summary_lines(loc)
		check(gfx.raw_text_width(lines[0], hp_scale) <= PongArenaRenderer.DEATH_MAX_W, "%s HP line fits: %s" % [tag, lines[0]])
		check(gfx.raw_text_width(lines[1], line_scale) <= PongArenaRenderer.DEATH_MAX_W, "%s tricks line fits: %s" % [tag, lines[1]])
		check(gfx.raw_text_width(lines[2], line_scale) <= PongArenaRenderer.DEATH_MAX_W, "%s hearts line fits: %s" % [tag, lines[2]])
		var max_cause: float = 0.0
		for id in DeathCause.KNOWN_IDS:
			f.death_causes.clear()
			f.death_causes.append(id)
			max_cause = maxf(max_cause, gfx.raw_text_width(r.death_summary_lines(loc)[3], line_scale))
		f.death_causes.clear()
		f.death_causes.append("mystere")
		max_cause = maxf(max_cause, gfx.raw_text_width(r.death_summary_lines(loc)[3], line_scale))
		check(max_cause <= PongArenaRenderer.DEATH_MAX_W, "%s longest cause line fits (%.1f <= %.1f)" % [tag, max_cause, PongArenaRenderer.DEATH_MAX_W])
		# prompts for the three actions
		f.falling = true
		f.hearts = 3
		f.outcome = ""
		f.beta = false
		f.run_mode = true
		f.pro = false
		var w_rem: float = gfx.raw_text_width(r.death_prompt(loc), prompt_scale)
		check(w_rem <= PongArenaRenderer.DEATH_MAX_W, "%s rematch prompt fits (%.1f): %s" % [tag, w_rem, r.death_prompt(loc)])
		f.falling = false
		f.hearts = 0
		f.outcome = "lose"
		save.course_order = f.order_ids.duplicate()
		save.course_at = total - 1
		var chk_prompt: String = r.death_prompt(loc)
		var w_chk: float = gfx.raw_text_width(chk_prompt, prompt_scale)
		check(w_chk <= PongArenaRenderer.DEATH_MAX_W and chk_prompt.contains(str(total)), "%s checkpoint prompt fits with boss %d (%.1f): %s" % [tag, total, w_chk, chk_prompt])
		save.course_at = 0
		save.course_order.clear()
		f.beta = true
		var w_menu: float = gfx.raw_text_width(r.death_prompt(loc), prompt_scale)
		check(w_menu <= PongArenaRenderer.DEATH_MAX_W, "%s menu prompt fits (%.1f): %s" % [tag, w_menu, r.death_prompt(loc)])
		f.beta = false
		# meta line
		f.deaths = 12
		f.boss_round = total - 1
		var meta: String = r.death_meta_line(loc)
		var w_meta: float = gfx.raw_text_width(meta, meta_scale)
		var expect_meta: String = ("DEATH 12  -  BOSS %d / %d" if lang else "MORT N 12  -  BOSS %d / %d") % [total, total]
		check(meta == expect_meta and w_meta <= PongArenaRenderer.DEATH_MAX_W, "%s meta line fits: %s" % [tag, meta])
	# the ladder fits the 400-unit game width for the 20 bosses of a run
	check(201.0 - float(total) * 9.0 >= 1.0 and 201.0 - float(total) * 9.0 + float(total - 1) * 18.0 + 16.0 <= 399.0, "ladder fits the width for %d bosses" % total)
	# gfx translation path (what gfx.mid renders): FR literal -> EN through en_dict
	gfx.locale = loc_en
	var pairs: Dictionary = {
		"BOSS A 12 PV PRES": "BOSS 12 HP LEFT",
		"TU AS SURVECU A 5 TRICHES (RECORD : 7)": "YOU SURVIVED 5 CHEATS (RECORD: 7)",
		"TU AS SURVECU A 1 TRICHE (RECORD : 1)": "YOU SURVIVED 1 CHEAT (RECORD: 1)",
		"2 COEURS RESTANTS": "2 HEARTS LEFT",
		"1 COEUR RESTANT": "1 HEART LEFT",
		"0 COEURS RESTANTS": "0 HEARTS LEFT",
		"CAUSE : TAXI SANS CHAUFFEUR  -  1 PV": "CAUSE: DRIVERLESS TAXI  -  1 HP",
		"CAUSE : CAUSE INCONNUE  -  1 PV": "CAUSE: UNKNOWN CAUSE  -  1 HP",
		"ESPACE : REJOUER CE BOSS  -  ECHAP : MENU": "SPACE: REMATCH BOSS  -  ESC: MENU",
		"ESPACE : REPRISE AU BOSS 6  -  ECHAP : MENU": "SPACE: RESUME AT BOSS 6  -  ESC: MENU",
		"ESPACE : RETOUR AU MENU  -  ECHAP : MENU": "SPACE: BACK TO THE MENU  -  ESC: MENU",
		"MORT N 3  -  BOSS 3 / 20": "DEATH 3  -  BOSS 3 / 20"
	}
	for fr in pairs:
		var got: String = gfx.tr_str(fr)
		check(got == pairs[fr], "gfx EN translation: %s -> %s (got %s)" % [fr, pairs[fr], got])
	gfx.locale = loc_fr
	check(gfx.tr_str("BOSS A 12 PV PRES") == "BOSS A 12 PV PRES", "FR keeps the literal")
	# draw smoke: FR and EN draw the verdict title, the four lines, the prompt, the meta and the ladder
	for lang in [false, true]:
		gfx.locale = loc_en if lang else loc_fr
		f.run_mode = true
		f.beta = false
		f.pro = false
		f.boss = true
		f.falling = true
		f.hearts = 2
		f.outcome = ""
		f.score[0] = 138
		f.tricks_survived = 5
		f.deaths = 3
		f.boss_round = 2
		f.death_causes.clear()
		f.death_causes.append("ernie")
		save.records[f.ai_id] = {"best_left": 12, "best_tricks": 7, "best_time": 0.0, "wins": 0, "deaths": 2}
		save.course_at = 0
		save.course_order.clear()
		c2d.begin_frame()
		r._draw_verdict("TU ES MORT", PongArenaRenderer.DEATH_TITLE_COL, 1.0)
		r._draw_death_screen()
		check(c2d._rid_used > 0, "death screen draws title, summary, prompt, meta and ladder (en=%s)" % str(lang))
		check(is_equal_approx(c2d.global_alpha, 1.0), "global alpha restored after the death screen (en=%s)" % str(lang))
	# source locks for v1.3.0 modular architecture
	var rend_src: String = FileAccess.get_file_as_string("res://scripts/arena_renderer.gd")
	check(rend_src.rfind("Field.draw_players") >= 0 and rend_src.rfind("Field.draw_players") < rend_src.rfind("Results.draw_outcome"), "outcome/death screen drawn after the players/ball plane")
	var res_src: String = FileAccess.get_file_as_string("res://scripts/renderer/results.gd")
	var fall_at: int = res_src.find("elif view.fight.falling:")
	check(fall_at >= 0 and res_src.find("clampf(view.fight.end_t / PongArenaRenderer.DEATH_FADE, 0.0, 1.0)", fall_at) > fall_at and res_src.find("view._draw_death_screen()", fall_at) > fall_at, "falling death uses the fade and the new death screen")
	var lose_at: int = res_src.find('elif view.fight.outcome == "lose":')
	check(lose_at >= 0 and res_src.find("view._draw_overdrive_gameover(", lose_at) > lose_at and res_src.find("death_cause_label(view", res_src.find("static func draw_overdrive_gameover")) > 0, "boss lose draws Overdrive Game Over with clickable buttons and death cause")
	check(not res_src.contains("IL TE RESTE"), "the old remaining-lives line is gone from the death screen")
	var out_src: String = FileAccess.get_file_as_string("res://scripts/fight/round_outcome.gd")
	check(out_src.contains("state.save_data.clear_course()"), "owner rule kept: 0 hearts clears the saved course")
	check(out_src.contains("static func resume_after_death(") and out_src.contains("end_t >= 0.8"), "existing 0.8 s click retry untouched")
	r.free()
	c2d.free()

func _cleanup_tmp() -> void:
	var d := DirAccess.open(tmp_dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)
	DirAccess.remove_absolute(tmp_dir)

func _init() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() and OS.get_environment("CI").is_empty():
		print("DEATH SCREEN FAILED: no XDG_DATA_HOME, it would write in the real save")
		quit(1)
		return
	tmp_dir = ProjectSettings.globalize_path("user://death_screen_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	check(DirAccess.make_dir_recursive_absolute(tmp_dir) == OK, "temp folder created")
	if bad == 0:
		test_summary_and_cause()
		test_cause_all_ids()
		test_rematch()
		test_checkpoint_no_free_rematch()
		test_record_once()
		await test_draw_and_layout()
		_cleanup_tmp()
	print("DEATH SCREEN OK" if bad == 0 else "DEATH SCREEN FAILED: %d" % bad)
	quit(1 if bad else 0)
