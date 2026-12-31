extends SceneTree
# The debug app opens a new run each time. The run saved by the normal app is neither read nor written.
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		print("FAILED: ", what)

func _init() -> void:
	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await process_frame
	var order: Array[String] = ["yi", "qwen", "gemini", "doubao", "rwkv", "minimax", "internlm", "openai", "nova", "glm", "mistral", "longcat", "claude"]
	g.save.save_course(order, 10)
	g.start_overdrive_run()
	check(g.fight.ai_id == "mistral" and g.fight.boss_round == 10, "the normal app resumes on the saved boss")
	g.debug_app = true
	var firsts: Dictionary = {}
	for i in range(12):
		g.start_overdrive_run()
		check(g.fight.boss_round == 0 and g.fight.from_round == 0 and g.fight.beaten == 0, "the debug app starts at boss 1")
		firsts[g.fight.ai_id] = true
	check(firsts.size() > 2, "the first boss changes (%s)" % [firsts.keys()])
	for won in [true, false]:
		g.start_overdrive_run()
		var f: OverdriveFight = g.fight
		f.beaten = 4
		f.boss_round = 4
		f.hearts = 1
		f.forced_revival = 0
		f.intro = 0.0
		f.hold = 0.0
		f.building = false
		f.dropped = true
		f.score[0 if won else 1] = f.limit(0 if won else 1) - 1
		f.pot.assign([1])
		f.balls.assign([PongBall.new(408.5 if won else -8.5, 146.0, 235.0 if won else -235.0, 0.0)])
		f.step()
		check(g.save.course_at == 10 and g.save.course_order == order, "the real run is untouched (won %s)" % won)
		check(f.beaten == 5 if won else f.outcome == "lose", "the match did end (won %s)" % won)
	check(not bool(g.save.secret["won"]), "a debug win does not open PRO")
	g.start_overdrive_run()
	check(ShopOverlay.boss_pay(g.fight) == 0, "the debug app earns nothing")
	g.debug_app = false
	g.start_overdrive_run()
	check(ShopOverlay.boss_pay(g.fight) == 200 and ShopOverlay.gain_for_fight(g.fight) == 0, "200 per boss, nothing more when leaving")
	g.fight.outcome = "win"
	check(ShopOverlay.gain_for_fight(g.fight) == 2200, "the last boss and the whole run")
	# the whole collection, one booster after the other
	var shop := ShopOverlay.new()
	g.save.own.clear()
	g.save.coins = 3000000
	var total_items: int = 0
	for kind in ["cards", "icons", "bars", "names"]:
		total_items += shop.pool_for(kind).size()
	var packs: int = 0
	for kind in ["cards", "icons", "bars", "names"]:
		while shop.pool_for(kind).any(func(it: Dictionary) -> bool: return not g.save.own.has(str(it["id"]))) and packs < total_items + 10:
			shop.buy_pack(g.save, g.trophies, kind)
			packs += 1
	print("COLLECTION: %d boosters, %d tokens (total items %d)" % [packs, 3000000 - g.save.coins, total_items])
	check(packs <= total_items, "a booster always brings something new (%d <= %d)" % [packs, total_items])
	print("DEBUG COURSE OK" if bad == 0 else "DEBUG COURSE: %d FAILED" % bad)
	quit(1 if bad > 0 else 0)
