extends SceneTree
# Teto: a line for every boss in both languages, and the setting is kept.
func _init() -> void:
	var bad: int = 0
	for a in ArcadeGfx.AIS:
		for lang in ["ja", "en"]:
			if ResourceLoader.exists("res://assets/voix/%s/%s.ogg" % [lang, a["id"]]) == false:
				bad += 1
				printerr("TETO FAILED: %s %s" % [lang, a["id"]])
	for line in ["overdrive", "challenger"]:
		if not ResourceLoader.exists("res://assets/voix/%s.ogg" % line):
			bad += 1
			printerr("TETO FAILED: " + line)
	for lang in ["ja", "en"]:
		for kind in ["good", "bad", "aid"]:
			for n in range(1, int(load("res://scripts/main.gd").TETO_LINES[kind]) + 1):
				if not ResourceLoader.exists("res://assets/voix/%s/%s%d.ogg" % [lang, kind, n]):
					bad += 1
					printerr("TETO FAILED: %s %s%d" % [lang, kind, n])
	var game: Node = load("res://scripts/main.gd").new()
	var at: Dictionary = {}
	for i in range(3000):
		var n: int = game._teto_draw("bad")
		if at.has(n) and i - int(at[n]) < 8:
			bad += 1
			printerr("TETO FAILED: %d came back after %d lines" % [n, i - int(at[n])])
		at[n] = i
	if at.size() != 15:
		bad += 1
	# normal Pong: she comforts, she never insults (owner); the insults are for OVERDRIVE
	game.sounds = PongSoundBoard.new()
	game.save = SaveData.new()
	root.add_child(game.sounds)
	await process_frame
	for boss in [false, true]:
		game.fight = OverdriveFight.new(3, false)
		game.fight.boss = boss
		for i in range(12):
			game._teto_quiet = -9.0
			game._teto_reacts("lose" if i == 0 else "goal", {"side": 1})
			if not str(game.sounds.voice_name).contains("/bad" if boss else "/aid"):
				bad += 1
				printerr("TETO FAILED: boss %s says %s" % [boss, game.sounds.voice_name])
	game.free()
	var save := SaveData.new()
	var menu := SettingsMenu.new()
	for from_menu in [true, false]:
		menu.show(from_menu)
		var rows: Array[Dictionary] = menu.items(save, false)
		if save.voice != "ja" or not rows.any(func(r: Dictionary) -> bool: return r["id"] == "voice" and r["value"] == "JAPONAIS") or SettingsMenu.TOP + rows.size() * SettingsMenu.ROW + 30.0 > ArcadeGfx.H:
			bad += 1
			printerr("TETO FAILED: settings")
	# the song never steps back when she speaks (owner)
	var board := PongSoundBoard.new()
	root.add_child(board)
	await process_frame
	board.say("bad1", "ja")
	if board.voice_name != "ja/bad1" or board.duck_hold > 0.0 or board.duck_target < 1.0:
		bad += 1
		printerr("TETO FAILED: the song steps back when she speaks")
	# V3-C06 + Pro Announcer chain: 4 baseline effects on Teto (eq, comp, slapback, final limiter), 7 in combat, carve on Bruits only while she speaks, staging removed after
	var teto_idx: int = AudioServer.get_bus_index(PongSoundBoard.VOICE_BUS)
	var bruits_idx: int = AudioServer.get_bus_index(PongSoundBoard.SFX_BUS)
	var base_db: float = linear_to_db(0.6 * 0.6)
	board.voice.stop()
	if AudioServer.get_bus_effect_count(teto_idx) != 4 or not (AudioServer.get_bus_effect(teto_idx, 3) is AudioEffectHardLimiter) or board.combat:
		bad += 1
		printerr("TETO FAILED: menu vocal chain unexpected (effects=%d)" % AudioServer.get_bus_effect_count(teto_idx))
	board.set_combat(true, "deepseek")
	for i in range(10):
		board._process(0.05)
	if not board.combat or AudioServer.get_bus_effect_count(teto_idx) != 7 or AudioServer.get_bus_effect_count(bruits_idx) != 3 or not (AudioServer.get_bus_effect(teto_idx, 0) is AudioEffectHighPassFilter) or not (AudioServer.get_bus_effect(teto_idx, 1) is AudioEffectLowPassFilter) or not (AudioServer.get_bus_effect(teto_idx, 6) is AudioEffectHardLimiter) or board.carve_gain != 0.0 or not is_equal_approx(AudioServer.get_bus_volume_db(bruits_idx), base_db):
		bad += 1
		printerr("TETO FAILED: combat voice path (teto=%d, bruits=%d) or silent carve" % [AudioServer.get_bus_effect_count(teto_idx), AudioServer.get_bus_effect_count(bruits_idx)])
	board.say("bad1", "ja")
	if not board.voice.playing or not is_equal_approx(board.voice.volume_db, PongSoundBoard.VOICE_DB) or board.duck_hold > 0.0 or board.duck_target < 1.0:
		bad += 1
		printerr("TETO FAILED: combat line level or duck")
	for i in range(12):
		board._process(0.05)
	if board.carve_gain < 0.99 or AudioServer.get_bus_volume_db(bruits_idx) > base_db - 1.9 or board.duck_target < 1.0:
		bad += 1
		printerr("TETO FAILED: carve while she speaks in combat")
	board.voice.stop()
	board.set_combat(false)
	if board.combat or AudioServer.get_bus_effect_count(teto_idx) != 4 or AudioServer.get_bus_effect_count(bruits_idx) != 2 or not (AudioServer.get_bus_effect(teto_idx, 3) is AudioEffectHardLimiter) or board.carve_gain != 0.0 or not is_equal_approx(AudioServer.get_bus_volume_db(bruits_idx), base_db):
		bad += 1
		printerr("TETO FAILED: combat staging left behind")
	print("TETO OK" if bad == 0 else "TETO FAILED: %d" % bad)
	quit(1 if bad else 0)
