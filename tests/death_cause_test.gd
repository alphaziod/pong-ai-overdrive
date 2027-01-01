extends SceneTree
# V1-A11: death cause history and near-miss metrics (data layer only).

const DT: float = 1.0 / 260.0
var failures: int = 0
var checks: Array[Dictionary] = []

func check(ok: bool, label: String, data: Dictionary = {}) -> void:
	checks.append({"name": label, "ok": ok, "data": data})
	if not ok:
		failures += 1
		push_error(label)

func check_summary(s: Dictionary, hp: int, tricks: int, streak: int, hearts: int, label: String) -> void:
	var ok: bool = s.size() == 4
	ok = ok and int(s.get("boss_hp_left", -1)) == hp and int(s.get("tricks_survived", -1)) == tricks
	ok = ok and int(s.get("best_trick_streak", -1)) == streak and int(s.get("hearts_left", -1)) == hearts
	check(ok, label, s)

func live_fight(seed_value: int = 1234) -> OverdriveFight:
	var fight := OverdriveFight.new(seed_value)
	fight.forced_revival = 0
	fight.intro = 0.0
	fight.hold = 0.0
	fight.wait = 1000000.0
	return fight

# The player concedes a goal (ball out on his side, x < -8).
func left_goal(fight: OverdriveFight, fire: int = 0, cause: String = "") -> void:
	var ball := PongBall.new(-8.5, 146.0, -235.0, 0.0)
	ball.fire = fire
	if not cause.is_empty():
		ball.meta["cause"] = cause
	fight.balls = [ball]
	fight.hold = 0.0
	fight.step()

# The boss concedes a goal (ball out on his side, x > 408).
func boss_goal(fight: OverdriveFight) -> void:
	fight.pot = [1]
	fight.balls = [PongBall.new(408.5, 146.0, 235.0, 0.0)]
	fight.hold = 0.0
	fight.step()

func start_trick(fight: OverdriveFight, cid: String = "grok") -> void:
	fight.ai_id = cid
	fight.soon_ids.assign([cid])
	fight._start_cheat()

func run_trick(fight: OverdriveFight) -> void:
	var guard: int = 0
	while (fight.active > 0.0 or not fight.active_cheats.is_empty()) and guard < 4000:
		fight._cheats(DT)
		guard += 1

func _init() -> void:
	# 1. Death cause data module
	var all_cheats: Array = CheatRegistry.create_all().keys()
	var ids: Array[String] = DeathCause.KNOWN_IDS
	check(ids.size() == 24 and DeathCause.LABELS.size() == 24, "24 known cause ids and 24 labels", {"ids": ids.size(), "labels": DeathCause.LABELS.size()})
	var unique: Dictionary = {}
	for id in ids:
		unique[id] = true
		check(DeathCause.known(id), "known id: " + id)
		check(not DeathCause.label(id, false).is_empty() and not DeathCause.label(id, true).is_empty(), "label pair: " + id)
	check(unique.size() == ids.size(), "no duplicate cause id")
	check(ids.has("but") and ids.has("but_feu"), "the two goal ids are listed")
	var missing: Array = []
	for cid in all_cheats:
		if not ids.has(str(cid)):
			missing.append(cid)
	check(missing.is_empty(), "every cheat id is a known cause id", {"missing": missing})
	for cid in all_cheats:
		var meta: Dictionary = CheatRegistry.META.get(str(cid), {})
		check(DeathCause.label(str(cid), false) == str(meta.get("n", "")), "cheat label is the official trick name: " + str(cid))
	check(DeathCause.label("but") == "BUT CLASSIQUE" and DeathCause.label("but", true) == "PLAIN GOAL", "plain goal labels")
	check(DeathCause.label("but_feu") == "BUT EN FEU" and DeathCause.label("but_feu", true) == "FIRE GOAL", "fire goal labels")
	check(not DeathCause.known("mystere") and DeathCause.label("mystere") == "CAUSE INCONNUE", "unknown id falls back to the generic French label")
	check(DeathCause.label("mystere", true) == "UNKNOWN CAUSE", "unknown id falls back to the generic English label")
	var loc := PongLocale.new()
	loc.english = true
	var en_ok: bool = true
	for id in ids:
		if loc.tr_str(DeathCause.label(id, false)) != DeathCause.label(id, true):
			en_ok = false
			push_error("EN label mismatch: " + id)
	if loc.tr_str("CAUSE INCONNUE") != "UNKNOWN CAUSE":
		en_ok = false
	check(en_ok, "every FR label translates to its EN label through en_dict")
	check(DeathCause.resolve("", [], false) == "but", "resolve plain goal")
	check(DeathCause.resolve("", [], true) == "but_feu", "resolve fire goal")
	check(DeathCause.resolve("", ["grok", "llama"], false) == "grok", "resolve takes the first active cheat id")
	check(DeathCause.resolve("", ["grok"], true) == "grok", "an active cheat id beats the fire goal")
	check(DeathCause.resolve("openai", ["grok"], true) == "openai", "the ball meta cause beats the active cheat id")

	# 2. Empty state, plain goal, boss-side goal
	var fresh := live_fight()
	check(fresh.last_death_cause() == "" and fresh.death_cause_history().is_empty() and fresh.death_cause_counts().is_empty(), "fresh fight: no cause recorded")
	check_summary(fresh.death_summary(), 150, 0, 0, 3, "fresh fight summary")
	var plain := live_fight()
	plain.score[1] = 4
	left_goal(plain)
	check(plain.score[1] == 5, "plain goal still costs 1 PV", {"score": plain.score[1]})
	check(plain.last_death_cause() == "but", "plain goal records 'but'", {"cause": plain.last_death_cause()})
	check(plain.death_cause_history() == ["but"], "plain goal history")
	boss_goal(plain)
	check(plain.score[0] == 1, "boss-side goal still costs 1 PV to the boss", {"score": plain.score})
	check(plain.death_cause_history() == ["but"], "a boss-side goal records nothing")

	# 3. Fire goal, clamped PV, history copy
	var fire := live_fight()
	left_goal(fire, 1)
	check(fire.score[1] == 2, "fire goal still costs 2 PV", {"score": fire.score[1]})
	check(fire.death_cause_history() == ["but_feu", "but_feu"], "fire goal records one cause per PV lost")
	check(fire.death_cause_counts() == {"but_feu": 2}, "counts give the PV lost per cause")
	var copy: Array[String] = fire.death_cause_history()
	copy.append("openai")
	check(fire.death_cause_history() == ["but_feu", "but_feu"], "death_cause_history returns a copy")
	var clamp_fire := live_fight()
	clamp_fire.score[1] = clamp_fire.limit(1) - 1
	left_goal(clamp_fire, 1)
	check(clamp_fire.score[1] == clamp_fire.limit(1), "fire goal at 29 PV reaches 30")
	check(clamp_fire.death_cause_history() == ["but_feu"], "only the PV really lost are recorded")
	check(clamp_fire.hearts == 2 and clamp_fire.falling, "the lost heart waits for the retry")
	check_summary(clamp_fire.death_summary(), 150, 0, 0, 2, "summary after a lost heart")

	# 4. Active cheat ids and ball meta cause
	var active := live_fight()
	active.score[1] = 3
	active.active = 9.0
	active.active_cheats = {"grok": 9.0}
	left_goal(active)
	check(active.score[1] == 4 and active.last_death_cause() == "grok", "active cheat id is the cause", {"cause": active.last_death_cause()})
	var legacy := live_fight()
	legacy.ai_id = "openai"
	legacy.active = 5.0
	left_goal(legacy, 1)
	check(legacy.death_cause_history() == ["openai", "openai"], "active without active_cheats uses ai_id", {"history": legacy.death_cause_history()})
	var meta := live_fight()
	meta.score[1] = 2
	meta.active = 9.0
	meta.active_cheats = {"grok": 9.0, "llama": 9.0}
	left_goal(meta, 0, "openai")
	check(meta.last_death_cause() == "openai" and meta.score[1] == 3, "ball meta cause wins over the active cheats")
	left_goal(meta, 1, "ernie")
	check(meta.death_cause_history() == ["openai", "ernie", "ernie"], "meta cause repeated for each PV of a fire goal")
	left_goal(meta, 0, "mystere")
	check(meta.last_death_cause() == "mystere" and DeathCause.label(meta.last_death_cause()) == "CAUSE INCONNUE", "unknown meta cause is recorded and falls back to the generic label")
	var empty_meta := PongBall.new(-8.5, 146.0, -235.0, 0.0)
	empty_meta.meta["cause"] = ""
	meta.balls = [empty_meta]
	meta.hold = 0.0
	meta.step()
	check(meta.last_death_cause() == "grok", "empty meta cause falls back to the first active cheat id", {"cause": meta.last_death_cause()})

	# 5. History order and per-cause counts
	var order := live_fight()
	left_goal(order)
	order.active = 9.0
	order.active_cheats = {"grok": 9.0}
	left_goal(order)
	order.active_cheats = {"grok": 9.0, "llama": 9.0}
	left_goal(order)
	left_goal(order, 0, "openai")
	order.active = 0.5
	left_goal(order)
	order.active = 0.0
	order.active_cheats = {}
	left_goal(order, 1)
	var expected: Array[String] = ["but", "grok", "grok", "openai", "grok", "but_feu", "but_feu"]
	check(order.death_cause_history() == expected, "history keeps every PV lost, most recent last", {"history": order.death_cause_history()})
	check(order.death_cause_history().size() == order.score[1], "one history entry per PV lost", {"n": order.death_cause_history().size(), "score": order.score[1]})
	check(order.last_death_cause() == "but_feu", "last_death_cause is the most recent PV lost")
	check(order.death_cause_counts() == {"but": 1, "grok": 3, "openai": 1, "but_feu": 2}, "counts give the PV lost per cause", order.death_cause_counts())

	# 6. Cheat-specific damage (sting)
	var sting_fight := live_fight()
	sting_fight.ai_id = "llama"
	sting_fight.active = 5.0
	sting_fight.active_cheats = {"llama": 5.0}
	sting_fight.score[1] = 7
	sting_fight.sting("BEURK  -1 PV")
	check(sting_fight.score[1] == 8, "sting still costs 1 PV")
	check(sting_fight.last_death_cause() == "llama", "sting records the active cheat id", {"cause": sting_fight.last_death_cause()})
	sting_fight.active_cheats = {"llama": 5.0, "rwkv": 5.0}
	sting_fight.sting("OUBLIE !  -1 PV")
	check(sting_fight.score[1] == 9 and sting_fight.last_death_cause() == "llama", "sting records the first active cheat id")
	sting_fight.score[1] = sting_fight.limit(1) - 1
	var hist_n: int = sting_fight.death_cause_history().size()
	sting_fight.sting("BEURK  -1 PV")
	check(sting_fight.score[1] == sting_fight.limit(1) - 1 and sting_fight.death_cause_history().size() == hist_n, "a capped sting loses no PV and records nothing")
	var lone := live_fight()
	lone.score[1] = 2
	lone.sting("x")
	check(lone.score[1] == 3 and lone.last_death_cause() == "but", "sting without an active cheat falls back to 'but'")

	# 7. Tricks survived, best streak, death summary
	var f := live_fight(4321)
	f.ai_id = "grok"
	f.score[0] = 37
	f.hearts = 2
	f.score[1] = 5
	start_trick(f)
	run_trick(f)
	check(f.tricks_survived == 1 and f.best_trick_streak == 1, "first trick survived", {"survived": f.tricks_survived, "best": f.best_trick_streak})
	start_trick(f)
	f.sting("OUBLIE !  -1 PV")
	run_trick(f)
	check(f.tricks_survived == 1 and f.best_trick_streak == 1 and f._trick_streak == 0, "a trick with a PV lost is not survived and breaks the streak")
	check(f.score[1] == 6 and f.last_death_cause() == "grok", "the PV lost during the trick is recorded")
	start_trick(f)
	run_trick(f)
	start_trick(f)
	run_trick(f)
	check(f.tricks_survived == 3 and f.best_trick_streak == 2, "two survived tricks in a row: best streak 2", {"survived": f.tricks_survived, "best": f.best_trick_streak})
	start_trick(f)
	left_goal(f)
	run_trick(f)
	check(f.score[1] == 7 and f.tricks_survived == 3 and f.best_trick_streak == 2, "a goal during the trick breaks the streak, best and count stay", {"score": f.score[1], "survived": f.tricks_survived, "best": f.best_trick_streak})
	var summary: Dictionary = f.death_summary()
	check_summary(summary, 150 - 37, 3, 2, 2, "death summary: boss HP left, tricks survived, best streak, hearts left")
	check(typeof(summary.get("boss_hp_left")) == TYPE_INT and typeof(summary.get("tricks_survived")) == TYPE_INT and typeof(summary.get("best_trick_streak")) == TYPE_INT and typeof(summary.get("hearts_left")) == TYPE_INT, "summary values are ints", summary)

	# 8. Phase 2 cuts an active trick
	var cut := live_fight(555)
	cut.ai_id = "grok"
	start_trick(cut)
	cut._phase()
	check(cut.rage and cut.active_cheats.is_empty(), "phase 2 clears the active trick")
	check(cut.tricks_survived == 1 and cut.best_trick_streak == 1, "a trick cut by phase 2 without PV loss counts as survived")
	var cut2 := live_fight(556)
	cut2.ai_id = "grok"
	start_trick(cut2)
	run_trick(cut2)
	start_trick(cut2)
	cut2.sting("OUBLIE !  -1 PV")
	cut2._phase()
	check(cut2.tricks_survived == 1 and cut2.best_trick_streak == 1 and cut2._trick_streak == 0, "a trick cut by phase 2 after a PV loss is not survived and breaks the streak")

	# 9. Death flow, retry and round resets
	var dead := live_fight(888)
	dead.hearts = 1
	dead.score[1] = dead.limit(1) - 1
	left_goal(dead)
	check(dead.outcome == "lose" and dead.hearts == 0, "the last lost heart opens the defeat screen")
	check(dead.last_death_cause() == "but" and dead.death_cause_history() == ["but"], "cause and history are kept at death")
	check_summary(dead.death_summary(), 150, 0, 0, 0, "summary at final death: 0 hearts left")
	var two := live_fight(889)
	two.hearts = 2
	two.score[1] = two.limit(1) - 1
	left_goal(two)
	check(two.hearts == 1 and two.falling and two.outcome.is_empty(), "first lost heart waits for the retry")
	check_summary(two.death_summary(), 150, 0, 0, 1, "summary after the first lost heart")
	for i in range(261):
		two.step()
	two.resume_after_death()
	check(two.death_cause_history().is_empty() and two.last_death_cause() == "" and two.death_cause_counts().is_empty(), "retry clears the cause history")
	check_summary(two.death_summary(), 150, 0, 0, 1, "retry resets the fight metrics, hearts stay")
	two.intro = 0.0
	two.hold = 0.0
	left_goal(two)
	check(two.death_cause_history() == ["but"], "a new attempt records fresh causes")

	var run := OverdriveFight.new(999)
	run.setup_run(null, false, "grok")
	run.forced_revival = 0
	run.intro = 0.0
	run.hold = 0.0
	run.wait = 1000000.0
	run.dropped = true
	run.score[1] = 2
	run.score[0] = 10
	left_goal(run)
	check(run.score[1] == 3 and run.last_death_cause() == "but", "run fight records goals")
	start_trick(run)
	run_trick(run)
	check(run.tricks_survived == 1 and run.best_trick_streak == 1, "run fight counts survived tricks")
	run.enter_round(0)
	check(run.death_cause_history().is_empty() and run.last_death_cause() == "" and run.tricks_survived == 0 and run.best_trick_streak == 0, "enter_round clears the fight metrics")
	check_summary(run.death_summary(), 150, 0, 0, 3, "enter_round summary")

	var normal := live_fight(1001)
	normal.score[1] = 2
	left_goal(normal)
	start_trick(normal)
	run_trick(normal)
	normal.setup_normal(0, "openai")
	check(normal.death_cause_history().is_empty() and normal.tricks_survived == 0 and normal.best_trick_streak == 0 and normal.last_death_cause() == "", "setup_normal clears the fight metrics")
	normal.intro = 0.0
	normal.hold = 0.0
	normal.balls = [PongBall.new(-8.5, 146.0, -235.0, 0.0)]
	normal.step()
	check(not normal.boss and normal.score[1] == 1 and normal.death_cause_history().is_empty(), "a point conceded in normal Pong is not a PV loss")

	if failures == 0:
		print("DEATH CAUSE OK: %d checks, plain/fire goals, active cheat, ball meta, sting, history order, tricks, summary, resets" % checks.size())
	quit(failures)
