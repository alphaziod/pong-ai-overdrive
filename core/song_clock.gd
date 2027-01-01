class_name SongClock
extends RefCounted

# Smooth monotonic song clock.
# Matches reference-2/maquette-arcade/audio.js: tracks the mixed audio clock
# (Web Audio ctx.currentTime does not subtract outputLatency either), while
# tracking smoothed output_latency for diagnostics and applying user DECALAGE SON (offset_ms).

const CORRECTION_TAU: float = 1.5
const LATENCY_TAU: float = 2.0
const MAX_RATE_DELTA: float = 0.05
const FREEZE_DT: float = 0.1
const RESYNC_GAP: float = 0.15

var player: AudioStreamPlayer
var loop_start: float
var loop_end: float
var loop_count: int = 0
var raw_time: float = 0.0
var playback: float = 0.0
var since_mix: float = 0.0
var latency: float = 0.0
var avg_latency: float = 0.0
var offset_ms: float = 0.0
var previous_raw: float = -1.0
var smooth_time: float = 0.0
var last_ticks_usec: int = -1
var started: bool = false
var _heard_net_floor: float = -INF

func _init(audio_player: AudioStreamPlayer, start: float, end: float, user_offset_ms: float = 0.0) -> void:
	player = audio_player
	loop_start = start
	loop_end = end
	offset_ms = user_offset_ms

func reset() -> void:
	loop_count = 0
	raw_time = 0.0
	playback = 0.0
	since_mix = 0.0
	latency = 0.0
	avg_latency = 0.0
	previous_raw = -1.0
	smooth_time = 0.0
	last_ticks_usec = -1
	started = false
	_heard_net_floor = -INF

func _apply_offset(t: float) -> float:
	if offset_ms == 0.0:
		return t
	return maxf(0.0, t + offset_ms * 0.001)

func sample_at(now_usec: int, pos: float, playing: bool, paused: bool) -> float:
	if not playing or paused:
		last_ticks_usec = now_usec
		return _apply_offset(smooth_time)
	raw_time = maxf(0.0, pos)
	var loop_length: float = loop_end - loop_start
	if loop_length > 0.0 and previous_raw >= 0.0 and raw_time < previous_raw - loop_length * 0.5:
		loop_count += 1
	previous_raw = raw_time
	var audio_pos: float = raw_time + loop_count * loop_length
	if not started:
		started = true
		smooth_time = audio_pos
		last_ticks_usec = now_usec
		return _apply_offset(smooth_time)
	var dt: float = maxf(0.0, float(now_usec - last_ticks_usec) / 1000000.0)
	last_ticks_usec = now_usec
	if dt > FREEZE_DT:
		if loop_length > 0.0 and absf(audio_pos - smooth_time) > 0.05:
			while audio_pos + loop_length * 0.5 < smooth_time + dt:
				loop_count += 1
				audio_pos += loop_length
		smooth_time = maxf(smooth_time, audio_pos)
		return _apply_offset(smooth_time)
	var predicted: float = smooth_time + dt * (player.pitch_scale if player != null else 1.0)
	var error: float = audio_pos - predicted
	if error > RESYNC_GAP:
		smooth_time = audio_pos
	elif error < -RESYNC_GAP:
		return _apply_offset(smooth_time)
	else:
		var gain: float = 1.0 - exp(-dt / CORRECTION_TAU)
		var correction: float = clampf(error * gain, -MAX_RATE_DELTA * dt, MAX_RATE_DELTA * dt)
		smooth_time = maxf(smooth_time, predicted + correction)
	return _apply_offset(smooth_time)

func sample() -> float:
	playback = player.get_playback_position()
	since_mix = AudioServer.get_time_since_last_mix()
	latency = AudioServer.get_output_latency()
	if avg_latency <= 0.0:
		avg_latency = latency
	else: # over LATENCY_TAU seconds: 2 % at each picture was ten times faster at 240 fps, and the circles went back and forth
		var dt: float = clampf(float(Time.get_ticks_usec() - last_ticks_usec) / 1000000.0, 0.0, FREEZE_DT) if last_ticks_usec >= 0 else 0.0
		avg_latency = lerpf(avg_latency, latency, 1.0 - exp(-dt / LATENCY_TAU))
	var mixed := playback + clampf(since_mix, 0.0, FREEZE_DT) * player.pitch_scale
	var res := sample_at(Time.get_ticks_usec(), mixed, player.playing, player.stream_paused)
	if started and player.playing and not player.stream_paused:
		# Why: prevents upward driver latency spikes from ever stepping heard_time() backwards mid-stream.
		_heard_net_floor = maxf(_heard_net_floor, smooth_time - avg_latency)
	return res

func heard_time() -> float:
	var net_t: float = maxf(_heard_net_floor, smooth_time - avg_latency) if _heard_net_floor > -1e8 else (smooth_time - avg_latency)
	return maxf(0.0, net_t + offset_ms * 0.001)

# Exact heard time at the current microsecond (for _unhandled_input clicks arriving between _process ticks).
func heard_time_now() -> float:
	var extra: float = 0.0
	if started and last_ticks_usec >= 0 and (player == null or (player.playing and not player.stream_paused)):
		extra = clampf(float(Time.get_ticks_usec() - last_ticks_usec) / 1000000.0, 0.0, FREEZE_DT)
	if player != null:
		extra *= player.pitch_scale
	var base_net: float = maxf(_heard_net_floor, smooth_time - avg_latency) if _heard_net_floor > -1e8 else (smooth_time - avg_latency)
	return maxf(0.0, base_net + extra + offset_ms * 0.001)
