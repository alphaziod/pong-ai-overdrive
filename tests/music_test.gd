extends SceneTree

# Songs: exact engine loop, fresh clock at every new song, drop, and one volume for everything.

var failures: int = 0

func check(ok: bool, label: String, data: Variant = "") -> void:
	if not ok:
		failures += 1
		push_error("%s %s" % [label, data])

# Mixes across the loop end, and compares with the same stream started at the loop start.
func seam_error(song_name: String) -> float:
	var stream := load("res://assets/music/%s.ogg" % song_name) as AudioStreamOggVorbis
	var loop: Array = MusicBank.LOOPS[song_name]
	stream.loop = true
	stream.loop_offset = float(loop[0])
	var rate: float = AudioServer.get_mix_rate()
	var before: int = int(rate * 0.25)
	var turning: AudioStreamPlayback = stream.instantiate_playback()
	turning.start(float(loop[1]) - 0.25)
	var around: PackedVector2Array = turning.mix_audio(1.0, before + int(rate * 0.5))
	var plain: AudioStreamPlayback = stream.instantiate_playback()
	plain.start(float(loop[0]))
	var reference: PackedVector2Array = plain.mix_audio(1.0, int(rate * 0.4))
	# Best alignment within 4 ms, then the mean difference relative to the signal.
	var best: float = 1.0e9
	var skip: int = int(rate * 0.05)
	for shift in range(-180, 181, 1):
		var gap: float = 0.0
		var power: float = 0.0001
		for i in range(skip, skip + 3000, 5):
			gap += absf(around[before + i + shift].x - reference[i].x)
			power += absf(reference[i].x)
		best = minf(best, gap / power)
	return best

func _init() -> void:
	var worst: float = 0.0
	for song_name in MusicBank.LOOPS:
		if not ResourceLoader.exists("res://assets/music/%s.ogg" % song_name): # the songs that are not published
			continue
		var stream := load("res://assets/music/%s.ogg" % song_name) as AudioStreamOggVorbis
		var loop: Array = MusicBank.LOOPS[song_name]
		check(absf(stream.get_length() - float(loop[1])) < 0.0005, "%s ends on its loop end" % song_name, [stream.get_length(), loop[1]])
		var err: float = seam_error(song_name)
		worst = maxf(worst, err)
		check(err < 0.12, "%s loops back to the right place" % song_name, err)

	# Second boss: the old song was far past the drop, the new one starts at its own beginning.
	var fight := OverdriveFight.new(5)
	fight.setup_run(SaveData.new("user://music_test.json"))
	var changes: int = 0
	for round_i in range(1, fight.order_ids.size()):
		var before: String = fight.song_name
		fight.song_time = 90.0
		fight.dropped = true
		fight.enter_round(round_i)
		if fight.song_name != before:
			changes += 1
			check(fight.song_time == MusicBank.entry(fight.song_name), "New song, new clock", [fight.song_name, fight.song_time])
			check(not fight.dropped or fight.song_time >= fight.drop_time, "Drop still ahead", fight.song_name)
			check(fight.dropped or fight.rest == 99.0, "No cheat during the build-up", fight.rest)
	check(changes > 5, "The run changes song", changes)
	fight.hearts = 2
	fight.falling = true
	fight.end_t = 0.5
	fight.resume_after_death()
	check(fight.falling, "A click too early does nothing")
	fight.end_t = 0.9
	fight.resume_after_death()
	check(not fight.falling and fight.intro == 1.8, "Then the click brings the boss back")
	if failures == 0:
		print("MUSIC OK: %d songs loop on the exact place (worst %.3f), %d song changes, retry on click" % [MusicBank.LOOPS.size(), worst, changes])
	quit(failures)
