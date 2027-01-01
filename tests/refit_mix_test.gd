extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var bank := MusicBank.new()
	var board := PongSoundBoard.new()
	board.bank = bank
	root.add_child(bank)
	root.add_child(board)
	await process_frame
	board.in_duel = true
	board.muted = false
	bank.muted = false
	bank.master_vol = 0.6
	for id in ["deepseek","minimax"]:
		board.mix.load_room(id)
		for cue in board.mix.layers:
			board.mix.strike(board,"spell",{"cue":cue,"major":true})
			board.event({"kind":"paddle","data":{"smash":true}})
			# Let the audio thread start the clips before requesting a stop.
			await create_timer(.07).timeout
			check(board.pool.any(func(p): return p.playing and p.bus=="SFX_Boss"),id+" audible cue "+cue)
			check(board.duck_gain==1 and board.duck_hold==0,id+" music gain "+cue)
			check(bank._filter.cutoff_hz>=17999,id+" music bandwidth "+cue)
			check(board.mix.clips.size()>0 and not board.mix.clips.values().has(null),id+" layers")
			for player in board.pool:
				player.stop()
	board.in_duel = false
	board._process(.05)
	check(is_zero_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))),"normal ambience restored")
	board.muted=true
	board.play("crush")
	check(board.duck_hold>0,"classic mix restored")
	await create_timer(.3).timeout
	board.queue_free()
	bank.queue_free()
	await create_timer(.2).timeout
	print("Duel mix failures ",failures)
	quit(failures)
