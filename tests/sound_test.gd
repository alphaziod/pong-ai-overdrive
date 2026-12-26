extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var board := PongSoundBoard.new()
	board.muted = true
	board._ready()
	check(board.streams.size() == 49, "All 49 audio SFX streams loaded (got %d)" % board.streams.size())
	check(board.streams.has("osu_hit") and board.streams.has("osu_break"), "Mapper OGG SFX loaded")
	check(board._map_sound("drum-hitnormal!") == board.streams["osu_hit"] and board._map_sound("soft-hitclap!") == board.streams["osu_add"] and board._map_sound("drum-hitfinish!") == null, "a map without its own hitsounds uses his skin")
	for often in ["hit", "wall", "smash", "whoosh", "zap", "alarm", "talk", "osu_hit", "osu_add", "map:soft-hitnormal"]:
		board.play(often, 50)
		check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "the song does not step back for %s" % often)
	for k in PongSoundBoard.DUCK:
		check(float(PongSoundBoard.DUCK[k][0]) >= 0.7, "the song stays in front of %s" % k)
	check(board.pool.all(func(p: AudioStreamPlayer) -> bool: return p.bus == PongSoundBoard.SFX_BUS) and board.whir.bus == PongSoundBoard.SFX_BUS and board.voice.bus == PongSoundBoard.VOICE_BUS, "every noise goes through the bus that holds them back")
	check(AudioServer.get_bus_index(PongSoundBoard.SFX_BUS) > 0 and AudioServer.get_bus_effect_count(AudioServer.get_bus_index(PongSoundBoard.SFX_BUS)) == 2, "the bus of the noises")
	check(board.streams.has("couac"), "couac WAV loaded")
	check(board.streams.has("talk_0") and board.streams.has("toast"), "Batch G talk/toast WAVs loaded")
	check(board.hit_key(0) == "hit_0", "hit rally 0 -> hit_0")
	check(board.hit_key(4) == "hit_4", "hit rally 4 -> hit_4")
	check(board.hit_key(5) == "hit_5", "hit rally 5 -> hit_5")
	check(board.hit_key(14) == "hit_14", "hit rally 14 -> hit_14")
	check(board.hit_key(15) == "hit_10", "hit rally 15 wraps octave 2 -> hit_10")
	check(board.combo_key(1) == "combo_1" and board.combo_key(9) == "combo_6", "combo clamped 1..6")
	for ev in [
		{"kind": "swing", "data": {}},
		{"kind": "paddle", "data": {"smash": false, "rally": 7}},
		{"kind": "paddle", "data": {"smash": false, "rally": 10}},
		{"kind": "paddle", "data": {"smash": true, "rally": 11}},
		{"kind": "wall", "data": {}},
		{"kind": "bonus", "data": {"kind": "over"}},
		{"kind": "goal", "data": {"side": 0, "damage": 15}},
		{"kind": "goal", "data": {"side": 1, "damage": 2}},
		{"kind": "cheat_warning", "data": {}},
		{"kind": "cheat_start", "data": {}},
		{"kind": "aimbot", "data": {}},
		{"kind": "trio_start", "data": {}},
		{"kind": "trio_shot", "data": {}},
		{"kind": "revert", "data": {}},
		{"kind": "revive_pending", "data": {}},
		{"kind": "retry", "data": {}},
		{"kind": "win", "data": {}},
		{"kind": "lose", "data": {}},
	]:
		board.event(ev)
	check(board.duck_hold > 0.0, "Music ducking triggered by SFX")
	board.free()
	if failures == 0:
		print("SOUND OK: 49 SFX streams, rally pitch progression, ducking, all fight events")
	quit(failures)
