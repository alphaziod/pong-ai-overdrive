extends SceneTree

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _init() -> void:
	var loop_start: float = 10.666667
	var loop_end: float = 48.583667
	var loop_len: float = loop_end - loop_start
	var clock := SongClock.new(null, loop_start, loop_end)

	# 1. Monotonic under +/-16ms audio jitter and across 3 loops.
	var prev: float = 0.0
	var worst_ms: float = 0.0
	var dt: float = 1.0 / 60.0
	for i in range(60 * 140):
		var t: float = i * dt
		var stream_pos: float = t if t < loop_end else loop_start + fmod(t - loop_start, loop_len)
		var jitter: float = -0.016 if i % 53 == 0 else (0.008 if i % 7 == 0 else -0.005)
		var s: float = clock.sample_at(int(t * 1000000.0), maxf(0.0, stream_pos + jitter), true, false)
		check(s >= prev, "Clock never goes backwards at step %d (%.6f < %.6f)" % [i, s, prev])
		prev = s
		if i > 10:
			worst_ms = maxf(worst_ms, absf(s - t) * 1000.0)
	check(clock.loop_count == 3, "Loop count across 140s (got %d)" % clock.loop_count)
	check(worst_ms < 5.0, "Smooth error under jitter < 5ms (got %.3f ms)" % worst_ms)

	# 2. Pause via stream_paused: clock holds steady, resumes without jump.
	var c_pause := SongClock.new(null, loop_start, loop_end)
	var t0: float = c_pause.sample_at(0, 0.0, true, false)
	var t1: float = c_pause.sample_at(16667, 0.016667, true, false)
	var t2: float = c_pause.sample_at(2000000, 0.016667, true, true)
	var t3: float = c_pause.sample_at(4000000, 0.016667, true, true)
	var t4: float = c_pause.sample_at(4016667, 0.033334, true, false)
	check(is_equal_approx(t2, t1) and is_equal_approx(t3, t1), "Clock freezes while stream_paused")
	check(absf(t4 - 0.033334) < 0.002, "Clock resumes cleanly after stream_paused (got %.6f)" % t4)

	# 3. Uncalled pause (e.g. SceneTree paused for 5s, audio also paused).
	var c_tree := SongClock.new(null, loop_start, loop_end)
	c_tree.sample_at(0, 5.0, true, false)
	var after_tree_pause: float = c_tree.sample_at(5000000, 5.0, true, false)
	check(absf(after_tree_pause - 5.0) < 0.002, "Uncalled pause does not jump ahead (got %.6f)" % after_tree_pause)

	# 4. Window freeze (2.5s stall while audio keeps playing, crossing loop point).
	var c_freeze := SongClock.new(null, loop_start, loop_end)
	c_freeze.sample_at(0, 47.5, true, false)
	var pos_after_loop: float = loop_start + (47.5 + 2.5 - loop_end)
	var after_freeze: float = c_freeze.sample_at(2500000, pos_after_loop, true, false)
	check(c_freeze.loop_count == 1, "Freeze across loop increments loop_count")
	check(absf(after_freeze - 50.0) < 0.005, "Window freeze resyncs to audio (got %.6f)" % after_freeze)

	# 5. Reset / retry.
	c_freeze.reset()
	var after_reset: float = c_freeze.sample_at(3000000, 0.002, true, false)
	check(c_freeze.loop_count == 0 and absf(after_reset - 0.002) < 0.001, "Reset restarts cleanly")

	# 6. Instantaneous input clock (heard_time_now) recovers elapsed time since last _process sample.
	var c_now := SongClock.new(null, loop_start, loop_end)
	c_now.avg_latency = 0.030
	var now_us: int = Time.get_ticks_usec()
	c_now.sample_at(now_us - 12000, 15.0, true, false)
	var recovered_ms: float = (c_now.heard_time_now() - c_now.heard_time()) * 1000.0
	check(recovered_ms > 10.0 and recovered_ms < 25.0, "heard_time_now recovers elapsed ms (got %.2f ms)" % recovered_ms)

	if failures == 0:
		print("CLOCK OK: monotonic, 3 loops, jitter %.3f ms, pause, freeze, reset" % worst_ms)
	quit(failures)
