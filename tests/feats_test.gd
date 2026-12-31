extends SceneTree
# Every trophy can really be earned: one per boss trick, and those that nothing gave any more (owner, 2026-12-26).
const DT: float = 1.0 / 240.0
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		push_error("FEATS TEST FAILED: " + what)

func fight_of(id: String, which: String, fury: int = 0, seed_n: int = 5) -> OverdriveFight:
	var f := OverdriveFight.new(seed_n, true)
	f.setup_run(null, false, id)
	f.beta = false
	f.intro = 0.0
	f.hold = 0.0
	f.building = false
	f.dropped = true
	f.fury = fury
	f.wait = 99.0
	f.cheats[id].forced_attack = which
	f.soon_ids.assign([id])
	if not CheatRegistry.is_locked(id):
		f._start_cheat()
	f.take_events()
	return f

func feats(f: OverdriveFight) -> Array[String]:
	var out: Array[String] = []
	for ev in f.take_events():
		if ev["kind"] == "feat":
			out.append(str(ev["data"]["id"]))
	return out

# The player scores now.
func score(f: OverdriveFight) -> Array[String]:
	f.pot.assign([1])
	f.balls.assign([PongBall.new(409.5, 146.0, 300.0, 0.0)])
	f.step(DT)
	return feats(f)

# A perfect player, until the trophy falls.
func play(id: String, which: String, seconds: float = 40.0, smashes: bool = false) -> bool:
	for seed_n in range(6):
		var f := fight_of(id, which, 0, 100 + seed_n)
		f.cheats[id].sure_smash = true
		for i in range(int(seconds * 240.0)):
			f.fury = 0
			f.wait = 99.0
			f.score = [0, 0]
			if f.active_cheats.is_empty() and i % 240 == 0 and not CheatRegistry.is_locked(id):
				f.soon_ids.assign([id])
				f._start_cheat()
			var near: PongBall = f.nearest(0)
			if near != null:
				f.mouse(near.y)
				if smashes and near.x < 60.0:
					f.swing()
			f.step(DT)
			if ("m-" + id) in feats(f):
				return true
	return false

func _init() -> void:
	# scoring while the trick is on
	for pair in [["openai", ""], ["gemini", ""], ["glm", ""], ["doubao", ""]]:
		var f := fight_of(pair[0], pair[1])
		check(("m-" + str(pair[0])) in score(f), "goal during the trick: " + str(pair[0]))
	var f := fight_of("claude", "refacto")
	check(not "m-claude" in score(f), "not turned yet")
	f = fight_of("claude", "refacto")
	f.cheats["claude"].phase = "play"
	check("m-claude" in score(f), "goal in the turned arena")
	f = fight_of("claude", "agents")
	check(not "m-claude" in score(f), "his sub-agents are not the refactor")
	f = fight_of("deepseek", "lanterne")
	f.cheats["deepseek"].dark = 0.9
	check("m-deepseek" in score(f), "goal in the dark")
	f = fight_of("gemma", "")
	check(not "m-gemma" in score(f), "the battery is full")
	f = fight_of("gemma", "")
	f.cheats["gemma"].phone["bat"] = 9.0
	check("m-gemma" in score(f), "goal with a low battery")
	# the tricks beaten by playing
	for item in [["hunyuan", "faille", false], ["nova", "", false], ["internlm", "portails", false], ["minimax", "coupe", false], ["rwkv", "", false], ["qwen", "maj", false], ["mistral", "chat", true], ["yi", "", true], ["kimi", "fantome", true], ["ernie", "", true]]:
		check(play(item[0], item[1], 40.0, item[2]), "beaten by playing: " + str(item[0]))
	# the paid ones
	f = fight_of("mapper", "")
	var m: Object = f.cheats["mapper"]
	m.osu["combo"] = 29
	check(m.has_method("outplayed"), "mapper is a trick")
	var src: String = FileAccess.get_file_as_string("res://scripts/cheats/mapper.gd") + FileAccess.get_file_as_string("res://scripts/cheats/mapper/judgments.gd") + FileAccess.get_file_as_string("res://scripts/cheats/suno.gd")
	check(src.contains('s.feat("m-mapper")'), "mapper gives its feat")
	for a in Trophies.ACH:
		if str(a["g"]) == "m":
			check(str(a["d"]).length() <= 32, "the page cuts it: " + str(a["d"]))
	var with_trick: int = Trophies.ACH.filter(func(a: Dictionary) -> bool: return str(a["g"]) == "m").size()
	check(with_trick + 3 == f.cheats.size(), "one per boss: Llama, LongCat and Grok already had theirs")

	# what the match shows
	var save := SaveData.new("/tmp/pong_feats_test_save.json")
	var tr := Trophies.new()
	var n := OverdriveFight.new(3)
	n.setup_normal(0)
	n.intro = 0.0
	tr.watch(n, DT)
	for i in range(34):
		n.me = 146.0 + (20.0 if i % 2 == 0 else -20.0)
		tr.watch(n, 0.05)
	check(tr.fact["wiper"], "the wiper")
	n.score = [0, 6]
	tr.watch(n, DT)
	n.score = [1, 6]
	tr.watch(n, DT)
	check(tr.fact["still"] and not tr.fact["six"], "scored without moving")
	n.score = [6, 7]
	tr.watch(n, DT)
	check(tr.fact["six"], "six seven")
	n.balls.assign([PongBall.new(200.0, 146.0, 760.0, 0.0)])
	tr.watch(n, DT)
	check(tr.fact["fast"], "a ball at full speed")
	for kind in ["fork", "a", "b", "c"]:
		tr.on_event("bonus", {"side": 0, "kind": kind}, n, save)
	check(int(tr.fact["kinds"]) == 4, "the four bonuses")
	tr.on_event("swing", {}, n, save)
	tr.on_event("swing", {}, n, save)
	check(int(save.stats.get("wind", 0)) == 1, "a smash in the void")
	tr.on_event("win", {}, n, save)
	check(tr.fact["back"] and tr.fact["peace"], "came back, without a smash")
	for id in ["spit", "beurk", "boing", "lie"]:
		tr.on_event("feat", {"id": id}, n, save)
		check(tr.fact[id], id)
	tr.on_event("feat", {"id": "m-kimi"}, n, save)
	check(save.done.has("m-kimi"), "a trick trophy is saved")
	for i in range(21):
		save.sound_vol = 0.1 * float(i % 2)
		tr.tick(0.01, save, false, [])
	check(int(tr.fact["vol"]) >= 20, "the DJ")
	var b := fight_of("yi", "")
	tr.watch(b, DT)
	b.score[0] += 30
	tr.watch(b, DT)
	check(int(tr.fact["pot"]) >= OverdriveFight.MOST_DAMAGE, "the biggest hit")
	DirAccess.remove_absolute("/tmp/pong_feats_test_save.json")
	if bad == 0:
		print("FEATS OK: 121 trophies, every trick has its own")
	quit(0 if bad == 0 else 1)
