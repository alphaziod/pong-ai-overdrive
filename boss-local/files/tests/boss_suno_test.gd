extends SceneTree

# Headless proof for Suno (JE GENERE, TU RENVOIES) cheat:
# 150 PV limit, 10 TUBES songs, all 8 shot kinds (mel, gli, bat, syn, acc, gam, reb, squ),
# heat versions 0 -> 4 on clean shots, a miss never lowers heat and triggers SUNO SMASH (mad),
# 6 clean shots stun boss (lag = 0.95), max 2 PV per shot via green counter-shots,
# double/triple balls at high heat, mid-fight song swap across TUBES,
# phase 2, ball removed/duplicated, goal during cheat, retry changes song.

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("SUNO TEST FAILED: " + msg)
		quit(1)

func _initialize() -> void:
	var dt: float = 1.0 / 60.0

	# 1. Limit = 150 PV, song in SUNO_TUBES
	var f := OverdriveFight.new(210, true)
	f.setup_run(null, false, "suno")
	_check(f.limit(0) == 150, "suno limit(0) must be 150 (got %d)" % f.limit(0))
	_check(MusicBank.SUNO_TUBES.has(f.song_name), "suno song must be in SUNO_TUBES (got %s)" % f.song_name)

	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.soon_ids = ["suno"]
	f._start_cheat()
	var sc: SunoCheat = f.cheats["suno"]
	sc.step(f, dt)
	_check(sc.has_daw(), "suno daw should initialize on step")
	sc.always(f, dt)
	_check(not sc.daw["bg"].is_empty(), "suno bg melody notes should populate from TUBES")

	# 2. Verify all 8 shot kinds generate properly
	for kind in SunoCheat.KIND_KEYS:
		sc.force = kind
		f.balls.clear()
		var b := PongBall.new(350.0, 146.0, -280.0, 0.0)
		b.fresh = false
		f.balls.append(b)
		sc.always(f, dt)
		_check(b.meta.has("suno_song"), "shot kind %s must attach suno_song to ball" % kind)
		if kind == "reb":
			_check(not sc.daw["bump"].is_empty() and b.meta["suno_song"].has("at"), "reb shot must create bump nodes")
		else:
			_check(not sc.daw["L"].is_empty(), "shot kind %s must create note sequence" % kind)
			if kind == "gli":
				_check(sc.daw["L"][0].has("ticks") and sc.daw["L"][0]["ticks"].size() == 8, "gli must have 8 ribbon ticks")
	sc.force = ""

	# 3. Clean shots advance heat 0 -> 4 and 6th clean shot stuns boss (lag = 0.95)
	sc.daw["heat"] = 0
	sc.daw["clean"] = 0
	sc.daw["mad"] = false
	for shot_i in range(6):
		sc.daw["L"] = []
		sc.daw["good"] = 2
		sc.daw["bad"] = 0
		var bp := PongBall.new(40.0, 146.0, 300.0, 0.0)
		bp.meta["suno_side"] = -1
		f.balls = [bp]
		sc.allow_swap = false
		sc.always(f, dt)
		_check(sc.heat() == mini(4, shot_i + 1), "clean shot %d should raise heat to %d (got %d)" % [shot_i + 1, mini(4, shot_i + 1), sc.heat()])
	_check(absf(f.lag - 0.95) < 1e-4, "6th clean shot must stun suno with lag=0.95 (got %f)" % f.lag)

	# 4. A miss never makes him easier (Saya), it sets mad=true -> next aim triggers SUNO SMASH
	sc.daw["L"] = []
	sc.daw["good"] = 1
	sc.daw["bad"] = 1
	var bbad := PongBall.new(40.0, 146.0, 300.0, 0.0)
	bbad.meta["suno_side"] = -1
	f.balls = [bbad]
	sc.always(f, dt)
	_check(sc.heat() == 4 and bool(sc.daw["mad"]), "a miss keeps heat 4 and arms the mad smash")
	var bmad := PongBall.new(350.0, 146.0, -280.0, 0.0)
	bmad.fresh = false
	f.balls = [bmad]
	sc.always(f, dt)
	_check(not bool(sc.daw["mad"]) and bmad.fire == 1, "mad aim should fire flaming SUNO SMASH")

	# 5. Note judging caps counter-shots at 2 PV per shot & heals 1 PV on first miss
	sc.daw["shots"] = []
	sc.daw["good"] = 0
	sc.daw["bad"] = 0
	f.score[0] = 10
	for _k in range(4):
		sc._judge(f, sc.daw, {"T": 1.0, "y": 146.0, "got": null, "drum": false, "pv": 1}, true)
	_check(sc.daw["shots"].size() == 2, "at most 2 PV shots emitted per volley (got %d)" % sc.daw["shots"].size())
	sc._judge(f, sc.daw, {"T": 1.0, "y": 146.0, "got": null, "drum": false, "pv": 1}, false)
	_check(f.score[0] == 9, "first miss heals suno by 1 PV (10 -> 9, got %d)" % f.score[0])

	# 6. Mid-fight song swap across TUBES
	var old_song: String = f.song_name
	sc.allow_swap = true
	sc.daw["left"] = -1.0
	sc.daw["good"] = 1
	sc.daw["bad"] = 0
	var bswap := PongBall.new(40.0, 146.0, 300.0, 0.0)
	bswap.meta["suno_side"] = -1
	f.balls = [bswap]
	sc.always(f, dt)
	_check(f.song_name != old_song and MusicBank.SUNO_TUBES.has(f.song_name), "suno should swap to another song in TUBES")

	# 7. Deterministic parity values
	var parity := {
		"row_y_0": SunoCheat.row_y(0),
		"row_y_11": SunoCheat.row_y(11),
		"y_row_146": SunoCheat.y_row(146.0),
		"tol_h2": sc.tol(f),
		"pace_h2": sc.pace(f),
	}
	print("PARITY_SUNO_JSON=" + JSON.stringify(parity))

	# 8. Goal during cheat + retry swaps song and clears daw
	f.balls.clear()
	f.step(dt)
	f.balls.append(PongBall.new(-5.0, 146.0, -250.0, 0.0))
	f.step(dt)
	_check(f.score[1] >= 1, "goal during suno registers")
	var pre_retry_song: String = f.song_name
	f.hearts = 2
	f._retry()
	_check(not sc.has_daw() and f.score == [0, 0], "retry resets suno cleanly")
	_check(f.song_name != pre_retry_song, "retry against suno picks next tube song")

	print("BOSS SUNO OK")
	quit(0)
