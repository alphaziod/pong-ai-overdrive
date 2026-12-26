extends SceneTree
# The debug menu never leaves anything behind (owner: "the other Overdrive modes stay locked on it"), and the menu picture stays still.
var g: Node
var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		push_error("DEBUG TEST FAILED: " + what)

func firsts() -> Array[String]:
	var out: Array[String] = []
	for i in range(10):
		g.start_overdrive_run()
		check(g.fight.boss_round == 0, "a normal run starts at the first boss, not at %d" % (g.fight.boss_round + 1))
		check(str(g.fight.cheats[g.fight.ai_id].forced_attack).is_empty(), "no attack is forced on a normal run")
		if not g.fight.ai_id in out:
			out.append(g.fight.ai_id)
	return out

func finish(won: bool) -> void:
	var f: OverdriveFight = g.fight
	f.forced_revival = 0
	f.intro = 0.0
	f.hold = 0.0
	f.building = false
	f.dropped = true
	f.score[0 if won else 1] = f.limit(0 if won else 1) - 1
	f.pot.assign([1])
	f.balls.assign([PongBall.new(408.5 if won else -8.5, 146.0, 235.0 if won else -235.0, 0.0)])
	f.hearts = f.hearts if won else 1
	f.step()

func _init() -> void:
	g = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g.save.clear_course()
	for place in [5, 10, 20]: # the places where a run is saved, and the last one
		for won in [true, false]:
			g.shop.dbg_place = place
			g.shop._run_action("dbg_boss", "hunyuan", g)
			check(g.fight.ai_id == "hunyuan" and g.fight.trial, "the debug menu launches the boss")
			finish(won)
			check(g.save.course_at == 0 and g.save.course_order.is_empty(), "a debug fight saves no run (place %d, won %s)" % [place, won])
	check(firsts().size() > 2, "the first boss is still random")
	# a real run survives a debug fight
	var order: Array[String] = ["yi", "nova", "glm", "kimi", "grok", "llama", "qwen"]
	g.save.save_course(order, 5)
	for won in [true, false]:
		g.shop.dbg_place = 5
		g.shop._run_action("dbg_boss", "claude", g)
		finish(won)
		check(g.save.course_at == 5 and g.save.course_order == order, "the real run is untouched (won %s)" % won)
	g.save.clear_course()
	# an attack: at once, for this fight only
	g.shop._run_action("dbg_boss", "hunyuan", g)
	g.shop._run_action("dbg_attack", "faille", g)
	check(g.fight.cheats["hunyuan"].forced_attack == "faille", "the attack is taken at once")
	g.shop._run_action("dbg_attack", "", g)
	check(g.fight.cheats["hunyuan"].forced_attack == "", "RND frees the boss")
	g.shop._run_action("dbg_attack", "faille", g)
	g.shop._run_action("dbg_boss", "hunyuan", g)
	check(g.fight.cheats["hunyuan"].forced_attack == "", "the next fight is free")
	# the picture of the menu and of the shop never moves with the bass
	g.state = "start"
	g.fight = null
	for page in ["menu", "mur"]:
		g.renderer.backdrop = page
		g.renderer.fight = null
		g.renderer.j_beat = 1.0
		check(g.renderer.box_move() == Vector4(0.0, 0.0, 1.0, 0.0), "the picture is still: " + page)
	if bad == 0:
		print("DEBUG OK: nothing is left behind")
	quit(0 if bad == 0 else 1)
