extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var board := PongSoundBoard.new()
	board.muted = true
	root.add_child(board)
	await process_frame
	check(board.streams.size() == 49 + PongSoundBoard.PREBUILD_KINDS.size(), "All %d audio SFX streams loaded (got %d)" % [49 + PongSoundBoard.PREBUILD_KINDS.size(), board.streams.size()])
	for chip in PongSoundBoard.PREBUILD_KINDS:
		check(board.streams.has(chip), "prebuild chip loaded: %s" % chip)
	check(board.streams.has("osu_hit") and board.streams.has("osu_break"), "Mapper OGG SFX loaded")
	check(board._map_sound("drum-hitnormal!") == board.streams["osu_hit"] and board._map_sound("soft-hitclap!") == board.streams["osu_add"] and board._map_sound("drum-hitfinish!") == null, "a map without its own hitsounds uses his skin")
	for often in ["hit", "wall", "smash", "whoosh", "zap", "alarm", "talk", "osu_hit", "osu_add", "map:soft-hitnormal"]:
		board.play(often, 50)
		check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "the song does not step back for %s" % often)
	for chip in PongSoundBoard.PREBUILD_KINDS:
		board.play(chip, 50)
		check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "the song does not step back for %s" % chip)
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
	_test_sfx_wiring(board)
	_test_teto_mix(board)
	board.set_combat(false)
	board.voice.stop()
	await create_timer(0.2).timeout
	board.remove_child(board.bank)
	board.bank.free()
	board.bank = null
	root.remove_child(board)
	board.free()
	await create_timer(0.2).timeout
	if failures == 0:
		print("SOUND OK: %d SFX streams, rally pitch progression, ducking, all fight events, radio voice, Bruits carve, arena reverb, SFX wiring (riser, tier sting, pitch ladder, heartbeat, hover/click/coin, no new duck)" % (49 + PongSoundBoard.PREBUILD_KINDS.size()))
	quit(failures)

func _played_count(board: PongSoundBoard, from_index: int, kind: String) -> int:
	var n: int = board.pool.size()
	var plays: int = (board.pool_index - from_index + n) % n
	var stream: AudioStream = board.streams.get(kind)
	var count: int = 0
	for k in range(plays):
		if board.pool[(from_index + k) % n].stream == stream and stream != null:
			count += 1
	return count

func _plays_since(board: PongSoundBoard, from_index: int) -> int:
	return (board.pool_index - from_index + board.pool.size()) % board.pool.size()

func _stop_pool(board: PongSoundBoard) -> void:
	for p in board.pool:
		p.stop()

func _test_sfx_wiring(board: PongSoundBoard) -> void:
	_stop_pool(board)
	board.muted = false
	board.bank = null
	board.duck_hold = 0.0
	board.duck_gain = 1.0
	board.duck_target = 1.0
	board.heartbeat(0, false)
	check(PongSoundBoard.DUCK.size() == 4 and PongSoundBoard.DUCK.has("crush") and PongSoundBoard.DUCK.has("boom") and PongSoundBoard.DUCK.has("dead") and PongSoundBoard.DUCK.has("win"), "V3-C03: the 4 ducks are still the only ones")
	# Riser at the cheat banner (0.9 s warning): alarm kept, riser once, no duck.
	var before: int = board.pool_index
	board.event({"kind": "cheat_warning", "data": {"delay": 0.9, "ids": ["openai"]}})
	check(_plays_since(board, before) == 2 and _played_count(board, before, "alarm") == 1 and _played_count(board, before, "triche_riser") == 1, "V3-C03: the cheat banner plays the riser once (with the alarm)")
	before = board.pool_index
	board.event({"kind": "cheat_warning", "data": {"delay": 0.9, "ids": ["claude"]}})
	check(_plays_since(board, before) == 2 and _played_count(board, before, "triche_riser") == 1, "V3-C03: one riser per cheat banner")
	check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "V3-C03: the riser never steps the music back")
	# Tier sting on every rage tier, brass / choir top at tier 4.
	for lvl in [1, 2, 3]:
		before = board.pool_index
		board.event({"kind": "fury", "data": {"level": lvl}})
		check(_plays_since(board, before) == 2 and _played_count(board, before, "zap") == 1 and _played_count(board, before, "tier_sting") == 1, "V3-C03: fury tier %d plays the sting once (with the zap)" % lvl)
	before = board.pool_index
	board.event({"kind": "fury", "data": {"level": 4}})
	check(_plays_since(board, before) == 2 and _played_count(board, before, "tier_sting_top") == 1 and _played_count(board, before, "tier_sting") == 0, "V3-C03: tier 4 sting gets the top variant (brass / choir)")
	check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "V3-C03: the tier sting never steps the music back")
	# Pitch ladder: 15 steps as the rally hit ladder (hit_0..hit_14), +1 % per stack point and per trick survived.
	check(PongSoundBoard.LADDER_STEPS == 15 and board.hit_key(14) == "hit_14" and board.hit_key(15) == "hit_10", "V3-C03: the 15-step rally hit ladder is the reference")
	check(is_equal_approx(PongSoundBoard.ladder_pitch(0, 0), 1.0) and PongSoundBoard.ladder_step(0, 0) == 0, "V3-C03: the ladder starts at 1.0")
	check(is_equal_approx(PongSoundBoard.ladder_pitch(1, 0), 1.01) and is_equal_approx(PongSoundBoard.ladder_pitch(5, 0), 1.05) and is_equal_approx(PongSoundBoard.ladder_pitch(12, 0), 1.12), "V3-C03: +1 % per stack point")
	check(is_equal_approx(PongSoundBoard.ladder_pitch(0, 3), 1.03) and PongSoundBoard.ladder_pitch(4, 2) > PongSoundBoard.ladder_pitch(4, 1), "V3-C03: the series raises the pitch too")
	check(PongSoundBoard.ladder_pitch(6, 0) > PongSoundBoard.ladder_pitch(3, 0) and PongSoundBoard.ladder_pitch(3, 0) > PongSoundBoard.ladder_pitch(1, 0), "V3-C03: pitch rises with the stack")
	check(PongSoundBoard.ladder_step(20, 9) == 14 and is_equal_approx(PongSoundBoard.ladder_pitch(20, 0), 1.14) and is_equal_approx(PongSoundBoard.ladder_pitch(14, 5), 1.14), "V3-C03: the ladder caps at +14 % (15 steps)")
	var rising: bool = true
	for step in range(14):
		if not (PongSoundBoard.ladder_pitch(step, 0) < PongSoundBoard.ladder_pitch(step + 1, 0)):
			rising = false
	check(rising, "V3-C03: the pitch rises at every step up to the top")
	# Sub on the player's smash, pitched by the stack / series ladder, once.
	_stop_pool(board)
	before = board.pool_index
	board.play_ladder("smash_sub", 5, 2)
	var sub: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
	check(_plays_since(board, before) == 1 and _played_count(board, before, "smash_sub") == 1, "V3-C03: the smash sub plays once")
	check(sub.stream == board.streams["smash_sub"] and sub.bus == PongSoundBoard.SFX_BUS and is_equal_approx(sub.volume_db, PongSoundBoard.SFX_DB), "V3-C03: smash sub goes through the Bruits bus at SFX_DB")
	check(is_equal_approx(sub.pitch_scale, 1.07), "V3-C03: smash sub pitch is the ladder pitch (stack 5 + series 2 -> 1.07, got %.3f)" % sub.pitch_scale)
	board.play_ladder("smash_sub", 0, 0)
	var sub0: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
	board.play_ladder("smash_sub", 6, 0)
	var sub6: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
	board.play_ladder("smash_sub", 0, 3)
	var sub_s: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
	check(sub0.pitch_scale < sub6.pitch_scale and sub0.pitch_scale < sub_s.pitch_scale and is_equal_approx(sub6.pitch_scale, 1.06) and is_equal_approx(sub_s.pitch_scale, 1.03), "V3-C03: the smash sub pitch rises with the stack and with the series")
	board.play("smash_sub")
	var plain: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
	check(is_equal_approx(plain.pitch_scale, 1.0), "V3-C03: play() without a ladder keeps pitch_scale 1.0")
	check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "V3-C03: the smash sub never steps the music back")
	# Boss heartbeat at <= 5 HP: light beat first, then the racing run; stops above 5 HP, when the boss is gone or when the fight ends.
	_stop_pool(board)
	board.heartbeat(6, true)
	check(not board.heartbeat_on, "V3-C03: heartbeat is silent above 5 HP")
	board.heartbeat(0, true)
	check(not board.heartbeat_on, "V3-C03: heartbeat is silent when the boss is gone")
	before = board.pool_index
	board.heartbeat(5, true)
	board._process(0.1)
	check(board.heartbeat_on and _plays_since(board, before) == 1 and _played_count(board, before, "boss_heartbeat") == 1, "V3-C03: heartbeat starts light at 5 HP")
	before = board.pool_index
	for i in range(12):
		board.heartbeat(5, true)
		board._process(0.1)
	check(_plays_since(board, before) == 1 and _played_count(board, before, "boss_heartbeat_fast") == 1 and _played_count(board, before, "boss_heartbeat") == 0, "V3-C03: the racing heartbeat takes over while the boss holds on")
	check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "V3-C03: the heartbeat never steps the music back")
	board.heartbeat(6, true)
	before = board.pool_index
	for i in range(10):
		board._process(0.1)
	check(not board.heartbeat_on and _plays_since(board, before) == 0, "V3-C03: the heartbeat stops when the boss goes back above 5 HP")
	board.heartbeat(3, true)
	board._process(0.1)
	before = board.pool_index
	board.heartbeat(3, false)
	for i in range(10):
		board._process(0.1)
	check(not board.heartbeat_on and _plays_since(board, before) == 0, "V3-C03: the heartbeat stops when the fight ends")
	board.heartbeat(4, true)
	before = board.pool_index
	for i in range(10):
		board._process(0.05)
	check(not board.heartbeat_on and _plays_since(board, before) == 1 and _played_count(board, before, "boss_heartbeat") == 1, "V3-C03: the heartbeat stops when no fight step refreshes it")
	# Hover, click and coin chips: one play each, on the Bruits bus, no duck.
	_stop_pool(board)
	for kind in ["ui_hover", "ui_click", "coin_2tone"]:
		before = board.pool_index
		board.play(kind)
		var p: AudioStreamPlayer = board.pool[(board.pool_index - 1 + board.pool.size()) % board.pool.size()]
		check(_plays_since(board, before) == 1 and p.stream == board.streams[kind] and p.bus == PongSoundBoard.SFX_BUS and is_equal_approx(p.volume_db, PongSoundBoard.SFX_DB) and is_equal_approx(p.pitch_scale, 1.0), "V3-C03: %s plays once at SFX_DB" % kind)
	# ui_hover cooldown prevents rapid sweeps from stacking voices in the same frame.
	before = board.pool_index
	for _i in range(4):
		board.play("ui_hover")
	check(_plays_since(board, before) == 0, "V3-C03: ui_hover cooldown throttles rapid back-to-back hover calls")
	before = board.pool_index
	board.event({"kind": "sfx", "data": {"name": "ui_click", "n": 0}})
	check(_plays_since(board, before) == 1 and _played_count(board, before, "ui_click") == 1, "V3-C03: an emit_sfx event plays its chip once")
	check(board.duck_hold <= 0.0 and board.duck_target >= 1.0 and is_equal_approx(board.duck_gain, 1.0), "V3-C03: no SFX wiring event ducks the music")
	_stop_pool(board)

func _test_teto_mix(board: PongSoundBoard) -> void:
	board.muted = false
	board.duck_hold = 0.0
	board.duck_gain = 1.0
	board.duck_target = 1.0
	var bruits: int = AudioServer.get_bus_index(PongSoundBoard.SFX_BUS)
	var hs: int = AudioServer.get_bus_index(PongSoundBoard.HS_BUS)
	var teto: int = AudioServer.get_bus_index(PongSoundBoard.VOICE_BUS)
	check(bruits > 0 and hs > 0 and teto > 0, "V3-C06: Bruits, Hitsounds and Teto buses exist")
	check(is_equal_approx(PongSoundBoard.VOICE_DB, -3.0) and is_equal_approx(PongSoundBoard.SFX_DB, -1.0) and PongSoundBoard.DUCK.size() == 4, "V3-C06: v1.3.0 voice level (-3.0), SFX level (-1.0) and the 4 ducks are unchanged")
	check(is_equal_approx(PongSoundBoard.RADIO_LOW_HZ, 150.0) and is_equal_approx(PongSoundBoard.RADIO_HIGH_HZ, 7000.0), "V3-C06: radio filter constants (150 Hz, 7 kHz)")
	check(is_equal_approx(PongSoundBoard.CARVE_DB, -2.0), "V3-C06: carve constant is -2 dB")
	var bank := MusicBank.new()
	bank.master_vol = 0.6
	board.bank = bank
	board.add_child(bank)
	var music: int = AudioServer.get_bus_index(MusicBank.BUS)
	var music_out: int = AudioServer.get_bus_index(MusicBank.OUT_BUS)
	var master: int = AudioServer.get_bus_index("Master")
	check(AudioServer.get_bus_count() == 9 and AudioServer.get_bus_index("Ambience") > 0 and AudioServer.get_bus_index("SFX_Boss") > 0 and music > 0 and music_out > 0, "V3-C06: three combat buses and original six (Master, Bruits, Hitsounds, Teto, Music, MusicOut)")
	check(AudioServer.get_bus_effect_count(music) >= 2 and AudioServer.get_bus_effect(music, 0) is AudioEffectLowPassFilter and AudioServer.get_bus_effect(music, 1) is AudioEffectSpectrumAnalyzer, "V3-C06: Music keeps its low-pass then analyzer")
	check(AudioServer.get_bus_effect_count(music_out) == 1 and AudioServer.get_bus_effect(music_out, 0) is AudioEffectLowPassFilter, "V3-C06: MusicOut keeps its low-pass")
	check(AudioServer.get_bus_effect_count(master) == 1 and AudioServer.get_bus_effect(master, 0) is AudioEffectHardLimiter, "V3-C06: Master keeps its single limiter")
	check(AudioServer.get_bus_effect_count(hs) == 1 and AudioServer.get_bus_effect(hs, 0) is AudioEffectHardLimiter, "V3-C06: Hitsounds keeps its single safety limiter")
	var base_db: float = linear_to_db(0.6 * 0.6)
	var music_db0: float = AudioServer.get_bus_volume_db(music)
	var music_out_db0: float = AudioServer.get_bus_volume_db(music_out)
	# Menus: pro announcer baseline chain on Teto (anti-box/de-ess EQ -> comp -> slapback -> -1.5 dB limiter last), baseline Bruits (compressor + limiter).
	check(not board.combat and AudioServer.get_bus_effect_count(teto) == 4 and AudioServer.get_bus_effect_count(bruits) == 2, "V3-C06: menus keep 4-effect pro vocal chain on Teto and baseline Bruits (2 effects)")
	var vcomp := AudioServer.get_bus_effect(teto, 1) as AudioEffectCompressor
	var veq := AudioServer.get_bus_effect(teto, 0) as AudioEffectEQ10
	var vslap := AudioServer.get_bus_effect(teto, 2) as AudioEffectDelay
	var vlim := AudioServer.get_bus_effect(teto, 3) as AudioEffectHardLimiter
	check(vcomp != null and vcomp.resource_name == PongSoundBoard.FX_VOICE_COMP and is_equal_approx(vcomp.threshold, -16.0) and is_equal_approx(vcomp.ratio, 3.5) and is_equal_approx(vcomp.attack_us, 6000.0) and is_equal_approx(vcomp.release_ms, 80.0) and is_equal_approx(vcomp.gain, 1.5), "Pro vocal compressor on Teto[1]")
	check(veq != null and veq.resource_name == PongSoundBoard.FX_VOICE_EQ and is_equal_approx(veq.get_band_gain_db(3), -2.0) and is_equal_approx(veq.get_band_gain_db(4), -1.5) and is_equal_approx(veq.get_band_gain_db(6), 1.5) and is_equal_approx(veq.get_band_gain_db(7), 1.0) and is_equal_approx(veq.get_band_gain_db(8), -2.5), "Anti-box / de-ess / presence EQ on Teto[0]")
	if veq != null:
		var flat_other: bool = true
		for band in [0, 1, 2, 5, 9]:
			if not is_equal_approx(veq.get_band_gain_db(band), 0.0):
				flat_other = false
		check(flat_other, "Teto vocal EQ leaves untouched bands flat")
	check(vslap != null and vslap.resource_name == PongSoundBoard.FX_VOICE_SLAPBACK and is_equal_approx(vslap.dry, 1.0) and vslap.tap1_active and is_equal_approx(vslap.tap1_delay_ms, 72.0) and is_equal_approx(vslap.tap1_level_db, -15.0) and is_equal_approx(vslap.tap1_pan, 0.0) and not vslap.tap2_active and not vslap.feedback_active, "Subtle 72 ms slapback delay on Teto[2]")
	check(vlim != null and vlim.resource_name == PongSoundBoard.FX_VOICE_LIMITER and is_equal_approx(vlim.ceiling_db, -1.5), "Final -1.5 dB safety limiter stays last on Teto[3]")
	check(AudioServer.get_bus_effect(bruits, 0) is AudioEffectCompressor and AudioServer.get_bus_effect(bruits, 1) is AudioEffectHardLimiter, "V3-C06: Bruits stays compressor then limiter in menus")
	check(board.voice.bus == PongSoundBoard.VOICE_BUS, "V3-C06: the voice goes through the Teto bus")
	board.say("bad1", "ja")
	check(board.voice_name == "ja/bad1" and board.voice.playing, "V3-C06: a menu line plays")
	check(AudioServer.get_bus_effect_count(teto) == 4, "V3-C06: menu voice carries no combat radio/reverb")
	for i in range(12):
		board._process(0.05)
	var pocket := PongSoundBoard._find_fx(MusicBank.BUS, PongSoundBoard.FX_MUSIC_POCKET) as AudioEffectEQ10
	check(pocket != null and AudioServer.get_bus_effect_count(music) == 3, "Dynamic music_voice_pocket EQ mounted on Music bus (never Master)")
	if pocket != null:
		check(board.voice_pocket_gain > 0.99 and absf(pocket.get_band_gain_db(5) + 1.5) < 0.05 and absf(pocket.get_band_gain_db(6) + 2.5) < 0.05 and absf(pocket.get_band_gain_db(7) + 1.5) < 0.05, "music_voice_pocket dips 1k/2k/4k (-1.5/-2.5/-1.5 dB) while Teto speaks in menu")
		var bass_hi_flat: bool = true
		for band in [0, 1, 2, 3, 4, 8, 9]:
			if not is_equal_approx(pocket.get_band_gain_db(band), 0.0):
				bass_hi_flat = false
		check(bass_hi_flat, "music_voice_pocket leaves bass/kicks and highs at 0.0 dB")
	check(board.carve_gain == 0.0 and is_equal_approx(AudioServer.get_bus_volume_db(bruits), base_db) and is_equal_approx(AudioServer.get_bus_volume_db(music), music_db0) and board.duck_hold == 0.0 and board.duck_target == 1.0, "V3-C06: a menu line never carves Bruits nor ducks Music volume")
	board.voice.stop()
	for i in range(40):
		board._process(0.05)
	if pocket != null:
		check(board.voice_pocket_gain == 0.0 and is_equal_approx(pocket.get_band_gain_db(5), 0.0) and is_equal_approx(pocket.get_band_gain_db(6), 0.0) and is_equal_approx(pocket.get_band_gain_db(7), 0.0), "music_voice_pocket returns to 0.0 dB flat after Teto finishes")
	# Combat: radio HP/LP + arena reverb inserted BEFORE Teto's final safety limiter; carve EQ on Bruits (no Bruits reverb).
	board.set_combat(true, "deepseek")
	check(board.combat and board.place == "deepseek" and board.arena == "deepseek", "V3-C06: set_combat enters the DeepSeek arena")
	check(AudioServer.get_bus_effect_count(teto) == 7, "V3-C06: combat Teto bus carries radio HP/LP + eq + comp + slapback + arena reverb + final limiter (got %d)" % AudioServer.get_bus_effect_count(teto))
	var hp := AudioServer.get_bus_effect(teto, 0) as AudioEffectHighPassFilter
	var lp := AudioServer.get_bus_effect(teto, 1) as AudioEffectLowPassFilter
	check(AudioServer.get_bus_effect(teto, 2) == veq and AudioServer.get_bus_effect(teto, 3) == vcomp and AudioServer.get_bus_effect(teto, 4) == vslap, "Combat keeps EQ, compressor and slapback between radio and reverb")
	var vrev := AudioServer.get_bus_effect(teto, 5) as AudioEffectReverb
	var vlim_combat := AudioServer.get_bus_effect(teto, 6) as AudioEffectHardLimiter
	check(hp != null and hp.resource_name == PongSoundBoard.FX_RADIO_HP and is_equal_approx(hp.cutoff_hz, 150.0), "V3-C06: radio high-pass at 150 Hz on the voice path")
	check(lp != null and lp.resource_name == PongSoundBoard.FX_RADIO_LP and is_equal_approx(lp.cutoff_hz, 7000.0), "V3-C06: radio low-pass at 7 kHz on the voice path")
	check(vrev != null and vrev.resource_name == PongSoundBoard.FX_VOICE_REVERB and is_equal_approx(vrev.dry, 1.0), "V3-C06: voice send carries the arena reverb, dry kept")
	check(vlim_combat != null and vlim_combat.resource_name == PongSoundBoard.FX_VOICE_LIMITER and is_equal_approx(vlim_combat.ceiling_db, -1.5), "V3-C06: -1.5 dB safety limiter stays at the very end of combat Teto chain")
	check(not PongSoundBoard.APPLY_BRUITS_REVERB, "V3-C06: Bruits combat reverb is disabled to keep fast SFX transients dry")
	check(AudioServer.get_bus_effect_count(bruits) == 3 and AudioServer.get_bus_effect(bruits, 0) is AudioEffectCompressor and AudioServer.get_bus_effect(bruits, 1) is AudioEffectHardLimiter, "V3-C06: Bruits keeps compressor then limiter, then the carve EQ (no reverb)")
	var carve := AudioServer.get_bus_effect(bruits, 2) as AudioEffectEQ10
	check(carve != null and carve.resource_name == PongSoundBoard.FX_CARVE_EQ, "V3-C06: Bruits carries the carve EQ")
	check(PongSoundBoard._find_fx(PongSoundBoard.SFX_BUS, PongSoundBoard.FX_SFX_REVERB) == null, "V3-C06: Bruits has zero combat reverb effect")
	check(AudioServer.get_bus_send(teto) == "Master" and AudioServer.get_bus_send(bruits) == "SFX_Core" and AudioServer.get_bus_send(AudioServer.get_bus_index("SFX_Core")) == "Master", "V3-C06: SFX_Core routes Bruits to Master")
	# Per-arena reverb parameters: DeepSeek longer, MiniMax shorter, on Teto only (nothing on Bruits or Music).
	var dspec: Dictionary = PongSoundBoard.arena_spec("deepseek")
	var mspec: Dictionary = PongSoundBoard.arena_spec("minimax")
	check(is_equal_approx(vrev.room_size, float(dspec["room_size"])) and is_equal_approx(vrev.wet, float(dspec["wet"])) and is_equal_approx(vrev.damping, float(dspec["damping"])), "V3-C06: DeepSeek reverb on the voice send")
	var dt: float = PongSoundBoard.reverb_tail(dspec)
	var mt: float = PongSoundBoard.reverb_tail(mspec)
	check(dt > mt and dt >= 0.6 and dt <= 1.2 and mt >= 0.6 and mt <= 1.2, "V3-C06: DeepSeek tail (%.3f s) longer than MiniMax (%.3f s), both in 0.6-1.2 s" % [dt, mt])
	var ids: Array[String] = []
	var longest: String = ""
	var shortest: String = ""
	for a in ArcadeGfx.AIS:
		ids.append(str(a["id"]))
	var all_in: bool = true
	var tails_ok: bool = true
	var wet_ok: bool = true
	var longest_t: float = -1.0
	var shortest_t: float = 99.0
	for id in ids:
		if not PongSoundBoard.ARENA_REVERB.has(id):
			all_in = false
			continue
		var spec: Dictionary = PongSoundBoard.ARENA_REVERB[id]
		var tail: float = PongSoundBoard.reverb_tail(spec)
		if tail < 0.6 or tail > 1.2:
			tails_ok = false
		if float(spec["wet"]) <= 0.0 or float(spec["wet"]) > 0.2:
			wet_ok = false
		if tail > longest_t:
			longest_t = tail
			longest = id
		if tail < shortest_t:
			shortest_t = tail
			shortest = id
	check(ids.size() == 21 and all_in and PongSoundBoard.ARENA_REVERB.size() == CheatRegistry.META.size(), "Reverb settings cover all 21 public arenas and the optional arena")
	check(tails_ok, "V3-C06: every arena tail stays in 0.6-1.2 s")
	check(wet_ok, "V3-C06: every arena wet stays discreet (0 to 0.2)")
	check(longest == "deepseek" and shortest == "minimax", "V3-C06: DeepSeek is the longest tail, MiniMax the shortest")
	var def_spec: Dictionary = PongSoundBoard.arena_spec("unknown-arena")
	check(def_spec == PongSoundBoard.REVERB_DEFAULT and PongSoundBoard.arena_spec("") == PongSoundBoard.REVERB_DEFAULT and PongSoundBoard.arena_spec("claude") == PongSoundBoard.ARENA_REVERB["claude"], "V3-C06: unknown or empty arena falls back to the default reverb")
	check(float(PongSoundBoard.REVERB_DEFAULT["wet"]) > 0.0 and float(PongSoundBoard.REVERB_DEFAULT["wet"]) <= 0.2 and PongSoundBoard.reverb_tail(PongSoundBoard.REVERB_DEFAULT) >= 0.6 and PongSoundBoard.reverb_tail(PongSoundBoard.REVERB_DEFAULT) <= 1.2, "V3-C06: default arena reverb is discreet and inside 0.6-1.2 s")
	# Arena change while in combat retunes Teto's reverb.
	board.place = "minimax"
	board._process(0.05)
	check(board.arena == "minimax" and is_equal_approx(vrev.room_size, float(mspec["room_size"])) and is_equal_approx(vrev.damping, float(mspec["damping"])) and is_equal_approx(vrev.wet, float(mspec["wet"])), "V3-C06: changing place retunes Teto reverb")
	board.place = "deepseek"
	board._process(0.05)
	check(board.arena == "deepseek" and is_equal_approx(vrev.room_size, float(dspec["room_size"])), "V3-C06: the arena follows place back")
	# Silent in combat: no carve, buses at base mix.
	for i in range(6):
		board._process(0.05)
	check(board.carve_gain == 0.0 and is_equal_approx(AudioServer.get_bus_volume_db(bruits), base_db) and is_equal_approx(carve.get_band_gain_db(6), 0.0), "V3-C06: no carve while she is silent")
	# Speaking in combat: -2 dB and the 1.5-3 kHz dip on Bruits only.
	board._process(0.05)
	var music_before: float = bank.player.volume_db
	board.say("bad1", "ja")
	check(board.voice.playing and board.voice_name == "ja/bad1" and is_equal_approx(board.voice.volume_db, PongSoundBoard.VOICE_DB), "V3-C06: combat line plays at VOICE_DB (-3.0 dB)")
	check(board.duck_hold == 0.0 and board.duck_target == 1.0, "V3-C06: speaking never triggers a music duck")
	for i in range(12):
		board._process(0.05)
	var g: float = board.carve_gain
	check(g > 0.999, "V3-C06: carve ramps up while she speaks (%.4f)" % g)
	check(is_equal_approx(AudioServer.get_bus_volume_db(bruits), base_db + PongSoundBoard.CARVE_DB), "V3-C06: Bruits carved -2 dB while she speaks (%.3f dB)" % AudioServer.get_bus_volume_db(bruits))
	check(absf(carve.get_band_gain_db(6) - float(PongSoundBoard.CARVE_BAND_DB[1]) * g) < 0.001 and carve.get_band_gain_db(6) < -2.9 and carve.get_band_gain_db(5) < 0.0 and carve.get_band_gain_db(7) < 0.0, "V3-C06: 1.5-3 kHz dip on Bruits while she speaks (2 kHz at %.2f dB)" % carve.get_band_gain_db(6))
	check(absf(carve.get_band_gain_db(5) - float(PongSoundBoard.CARVE_BAND_DB[0]) * g) < 0.001 and absf(carve.get_band_gain_db(7) - float(PongSoundBoard.CARVE_BAND_DB[2]) * g) < 0.001 and is_equal_approx(carve.get_band_gain_db(0), 0.0), "V3-C06: the dip stays around 1.5-3 kHz, other bands untouched")
	check(is_equal_approx(AudioServer.get_bus_volume_db(teto), base_db), "V3-C06: Teto bus volume unchanged")
	check(is_equal_approx(AudioServer.get_bus_volume_db(hs), base_db + PongSoundBoard.HS_BUS_DB), "V3-C06: Hitsounds bus volume unchanged")
	check(is_equal_approx(bank.player.volume_db, music_before), "V3-C06: music player volume untouched while she speaks")
	check(is_equal_approx(AudioServer.get_bus_volume_db(music), music_db0) and is_equal_approx(AudioServer.get_bus_volume_db(music_out), music_out_db0), "V3-C06: music buses volume untouched while she speaks")
	check(AudioServer.get_bus_effect_count(music) == 3 and AudioServer.get_bus_effect_count(music_out) == 1 and AudioServer.get_bus_effect_count(master) == 1 and AudioServer.get_bus_effect_count(hs) == 1, "V3-C06: Music carries only low-pass + analyzer + music_voice_pocket; MusicOut/Master/Hitsounds untouched")
	if pocket != null:
		check(board.voice_pocket_gain > 0.99 and absf(pocket.get_band_gain_db(6) + 2.5) < 0.05 and is_equal_approx(pocket.get_band_gain_db(0), 0.0) and is_equal_approx(pocket.get_band_gain_db(9), 0.0), "music_voice_pocket active during combat speech")
	check(board.duck_hold == 0.0 and board.duck_target == 1.0 and is_equal_approx(board.duck_gain, 1.0), "V3-C06: the 4 existing ducks are untouched by speech")
	# Carve releases when she stops.
	board.voice.stop()
	board._process(0.05)
	check(board.carve_gain > 0.0 and board.carve_gain < 1.0, "V3-C06: carve releases smoothly after speech (%.3f)" % board.carve_gain)
	for i in range(40):
		board._process(0.05)
	check(board.carve_gain == 0.0 and board.voice_pocket_gain == 0.0 and is_equal_approx(AudioServer.get_bus_volume_db(bruits), base_db) and is_equal_approx(carve.get_band_gain_db(6), 0.0), "V3-C06: carve and music pocket are off once she stops speaking")
	# Re-entering combat never stacks effects.
	board.set_combat(true, "claude")
	board.set_combat(true, "claude")
	check(AudioServer.get_bus_effect_count(teto) == 7 and AudioServer.get_bus_effect_count(bruits) == 3 and board.arena == "claude" and is_equal_approx((AudioServer.get_bus_effect(teto, 5) as AudioEffectReverb).room_size, float(PongSoundBoard.ARENA_REVERB["claude"]["room_size"])) and AudioServer.get_bus_effect(teto, 6) is AudioEffectHardLimiter, "V3-C06: entering combat twice never stacks effects and keeps limiter last")
	# Leaving combat: baseline vocal chain and baseline Bruits.
	board.set_combat(false)
	check(not board.combat and AudioServer.get_bus_effect_count(teto) == 4 and AudioServer.get_bus_effect_count(bruits) == 2 and AudioServer.get_bus_effect(teto, 3) is AudioEffectHardLimiter, "V3-C06: leaving combat removes combat staging and keeps 4-effect vocal chain (Teto %d, Bruits %d)" % [AudioServer.get_bus_effect_count(teto), AudioServer.get_bus_effect_count(bruits)])
	check(AudioServer.get_bus_effect(bruits, 0) is AudioEffectCompressor and AudioServer.get_bus_effect(bruits, 1) is AudioEffectHardLimiter, "V3-C06: Bruits is back to compressor then limiter")
	check(is_equal_approx(AudioServer.get_bus_volume_db(bruits), base_db) and is_equal_approx(AudioServer.get_bus_volume_db(teto), base_db), "V3-C06: bus volumes are back to the base mix")
	board.say("bad1", "ja")
	check(board.voice.playing and AudioServer.get_bus_effect_count(teto) == 4 and board.carve_gain == 0.0, "V3-C06: back in menus, baseline vocal chain is active without combat radio/reverb")
	board.voice.stop()
	# hush() marks the fight as on for the boss arenas.
	board.place = "minimax"
	board.hush(0.016)
	check(board.combat and board.arena == "minimax" and AudioServer.get_bus_effect_count(teto) == 7 and AudioServer.get_bus_effect_count(bruits) == 3, "V3-C06: hush() starts the combat staging in the current arena")
	check(is_equal_approx((AudioServer.get_bus_effect(teto, 5) as AudioEffectReverb).room_size, float(mspec["room_size"])), "V3-C06: hush() applies the MiniMax reverb")
	board.set_combat(false)
	check(AudioServer.get_bus_effect_count(teto) == 4 and AudioServer.get_bus_effect_count(bruits) == 2, "V3-C06: staging removed again")
	var all_ok: bool = AudioServer.get_bus_effect_count(music) == 3 and AudioServer.get_bus_effect_count(music_out) == 1 and AudioServer.get_bus_effect_count(master) == 1 and is_equal_approx(AudioServer.get_bus_volume_db(music), music_db0)
	check(all_ok, "V3-C06: the music buses came through every transition with volume untouched")
	check(is_equal_approx(bank.master_vol, 0.6) and is_equal_approx(MusicBank.LEVEL_DB, -3.0), "V3-C06: v1.3.0 music level reference (-3.0 dB) is unchanged")
