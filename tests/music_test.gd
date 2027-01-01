extends SceneTree

# Songs: exact engine loop, fresh clock at every new song, drop, and one volume for everything.

var failures: int = 0

func check(ok: bool, label: String, data: Variant = "") -> void:
	if not ok:
		failures += 1
		push_error("%s %s" % [label, data])

# Mixes across the loop end, and compares with the same stream started at the loop start.
func seam_error(stream: AudioStream, loop: Array) -> float:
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
	var bank := MusicBank.new()
	var tested_songs := 0
	for song_name in MusicBank.LOOPS:
		if song_name == "move" or song_name.begins_with("tube"):
			continue
		tested_songs += 1
		var stream := bank._load_stream(song_name)
		var loop := MusicBank.loop_of(song_name)
		check(absf(stream.get_length() - float(loop[1])) < 0.0005, "%s ends on its loop end" % song_name, [stream.get_length(), loop[1]])
		var err: float = seam_error(stream, loop)
		worst = maxf(worst, err)
		check(err < 0.12, "%s loops back to the right place" % song_name, err)

	bank.free()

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

	# V2-C08: one short procedural ambience bed per arena, played at -30 dB, off in light mode.
	var amb_bank := MusicBank.new()
	root.add_child(amb_bank)
	await process_frame
	var ids: Array = CheatRegistry.create_all().keys()
	check(ids.size() == 21, "21 boss arenas for the ambience", ids.size())
	var wavs: Array[String] = []
	for fn in DirAccess.get_files_at(MusicBank.AMBIENCE_PATH.get_base_dir()):
		if fn.ends_with(".wav"):
			wavs.append(fn)
	check(wavs.size() == 21, "21 ambience WAV files", wavs.size())
	check(MusicBank.AMBIENCE_DB == -30.0, "ambience bed is played at -30 dB", MusicBank.AMBIENCE_DB)
	var bed_len: Dictionary = {}
	var rms_lo: float = 0.0
	var rms_hi: float = 0.0
	for boss_id in ids:
		var rel: String = MusicBank.AMBIENCE_PATH % boss_id
		check(ResourceLoader.exists(rel), "%s ambience file exists" % boss_id)
		var raw := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(rel))
		check(raw != null and raw.format == AudioStreamWAV.FORMAT_16_BITS and raw.mix_rate == 44100 and not raw.stereo, "%s ambience is 16-bit mono 44100" % boss_id)
		if raw == null:
			continue
		var frames: int = raw.data.size() / 2
		var seconds: float = float(frames) / 44100.0
		bed_len[boss_id] = seconds
		check(seconds >= 4.0 and seconds <= 10.0, "%s ambience is a short loop" % boss_id, seconds)
		var sum: float = 0.0
		var energy: float = 0.0
		var peak: float = 0.0
		var first: float = 0.0
		var prev: float = 0.0
		var last: float = 0.0
		var max_step: float = 0.0
		for i in range(frames):
			var v: float = float(raw.data.decode_s16(i * 2)) / 32768.0
			if i == 0:
				first = v
			else:
				max_step = maxf(max_step, absf(v - prev))
			prev = v
			last = v
			sum += v
			energy += v * v
			peak = maxf(peak, absf(v))
		var mean: float = sum / float(frames)
		var rms: float = sqrt(energy / float(frames))
		var rms_db: float = linear_to_db(maxf(0.000001, rms))
		var peak_db: float = linear_to_db(maxf(0.000001, peak))
		check(absf(mean) < 0.002, "%s ambience has no DC" % boss_id, mean)
		check(peak_db <= -1.0, "%s ambience peak at or under -1 dBFS" % boss_id, peak_db)
		check(rms_db > -22.0 and rms_db < -18.0, "%s ambience RMS around -20 dBFS" % boss_id, rms_db)
		rms_lo = rms_db if rms_lo == 0.0 else minf(rms_lo, rms_db)
		rms_hi = rms_db if rms_hi == 0.0 else maxf(rms_hi, rms_db)
		check(absf(first - last) <= max_step + 0.0005, "%s ambience loops without a seam step" % boss_id, [absf(first - last), max_step])
	check(rms_hi - rms_lo < 1.0, "all arena beds share one loudness", [rms_lo, rms_hi])

	amb_bank.master_vol = 1.0
	amb_bank.muted = false
	amb_bank.set_paused(false)
	for boss_id in ids:
		amb_bank.set_ambience(boss_id, false)
		var ap: AudioStreamPlayer = amb_bank._ambience
		check(amb_bank.ambience_id == boss_id and not amb_bank.ambience_off, "%s ambience is selected" % boss_id)
		check(ap.playing and ap.bus == "Ambience", "%s ambience plays on the Ambience bus" % boss_id)
		check(is_equal_approx(ap.volume_db, -30.0), "%s ambience plays at -30 dB" % boss_id, ap.volume_db)
		var snd := ap.stream as AudioStreamWAV
		check(snd != null and snd.loop_mode == AudioStreamWAV.LOOP_FORWARD and snd.loop_begin == 0, "%s ambience loops forward" % boss_id)
		if snd != null:
			check(snd.loop_end == int(snd.get_length() * float(snd.mix_rate)) and snd.loop_end > 0, "%s ambience loops on the whole file" % boss_id, [snd.loop_end, snd.get_length()])
			check(absf(snd.get_length() - float(bed_len.get(boss_id, -1.0))) < 0.01, "%s ambience stream length matches its WAV" % boss_id, [snd.get_length(), bed_len.get(boss_id, -1.0)])
	amb_bank.master_vol = 0.6
	amb_bank.set_ambience("claude", false)
	check(is_equal_approx(amb_bank._ambience.volume_db, -30.0 + linear_to_db(0.6 * 0.6)), "ambience follows the master volume", amb_bank._ambience.volume_db)
	amb_bank.master_vol = 1.0
	amb_bank.set_ambience("claude", true)
	check(amb_bank.ambience_off and amb_bank.ambience_id.is_empty() and not amb_bank._ambience.playing, "ambience is off in light mode")
	check(is_equal_approx(amb_bank._ambience.volume_db, -80.0), "off ambience is silent", amb_bank._ambience.volume_db)
	amb_bank.set_ambience("claude", false)
	check(amb_bank._ambience.playing and amb_bank.ambience_id == "claude" and not amb_bank.ambience_off, "ambience comes back outside light mode")
	amb_bank.set_ambience("", false)
	check(not amb_bank._ambience.playing and amb_bank.ambience_id.is_empty(), "no arena stops the ambience")
	amb_bank.set_ambience("unknown_arena", false)
	check(not amb_bank._ambience.playing and amb_bank.ambience_id.is_empty(), "an unknown arena is silent")
	amb_bank.set_ambience("claude", false)
	amb_bank.muted = true
	amb_bank.set_ambience("claude", false)
	check(not amb_bank._ambience.playing and amb_bank.ambience_id.is_empty(), "muted stops the ambience")
	amb_bank.muted = false
	amb_bank.master_vol = 0.0
	amb_bank.set_ambience("claude", false)
	check(not amb_bank._ambience.playing and amb_bank.ambience_id.is_empty(), "zero volume stops the ambience")
	amb_bank.master_vol = 0.6
	amb_bank.set_ambience("openai", false)
	amb_bank.set_paused(true)
	check(amb_bank._ambience.stream_paused, "pause freezes the ambience with the music")
	amb_bank.set_paused(false)
	check(not amb_bank._ambience.stream_paused, "resume unfreezes the ambience")
	amb_bank.set_ambience("", true)
	amb_bank.stop_song()
	root.remove_child(amb_bank)
	amb_bank.free()
	await create_timer(0.15).timeout

	if failures == 0:
		print("MUSIC OK: %d songs loop on the exact place (worst %.3f), %d song changes, retry on click, 21 ambience beds at -30 dB" % [tested_songs, worst, changes])
	quit(failures)
