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
	# new F2 shortcuts: GROK 1%, TERMINAL, CHAT MAPPER, CHAT PRO, RESET CHATS
	g.shop.show("debug", g.save)
	g.renderer.render_frame()
	g.shop._run_action("dbg_screen", "gate_grok", g)
	check(g.gate.open and g.gate.grok_troll, "F2 GROK 1% opens Grok troll gate")
	g.shop._run_action("dbg_screen", "gate_claude", g)
	check(g.gate.open and not g.gate.grok_troll, "F2 TERMINAL opens Claude gate")
	g.shop._run_action("dbg_screen", "chat_mapper", g)
	check(g.state == "chat" and g.chat != null and g.chat.mode == "mapper", "F2 CHAT MAPPER opens Mapperatorinator chat")
	g.shop._run_action("dbg_screen", "chat_pro", g)
	check(g.state == "chat" and g.chat != null and g.chat.is_end and g.chat.lines.size() == ChatScene.PRO.size(), "F2 CHAT PRO opens Full Cheat victory chat")
	g.save.secret["seen"] = true
	g.save.secret["mapper_chat"] = true
	g.shop._run_action("dbg_screen", "reset_chats", g)
	check(not bool(g.save.secret.get("seen", true)) and not bool(g.save.secret.get("mapper_chat", true)), "F2 RESET CHATS clears chat seen flags")
	if not MapPack.final_boss_key().is_empty():
		for entry in [["final_boss", 4.0], ["final_boss_425", 4.25], ["final_boss_45", 4.5]]:
			g.shop._run_action("dbg_screen", entry[0], g)
			var mapper: MapperCheat = g.fight.cheats.mapper
			check(is_equal_approx(mapper.s20_pong_cs, entry[1]), "debug S20 entry selects CS %s" % entry[1])
			mapper._s20_back(g.fight)
			check(is_equal_approx(mapper.CS, entry[1]), "debug S20 entry applies CS %s in Pong" % entry[1])
	g.return_to_menu()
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
