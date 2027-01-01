extends SceneTree
# V3-C01/V3-C02 procedural SFX packs (tools/prebuild_sfx.py): the 26 chips exist as 16-bit mono 44100 Hz WAVs,
# keep their durations, their peak under -1 dBFS and their calibrated loudness, play through play() like the
# other noises without lowering the music, ignore unknown kinds, and leave the 4 existing ducks untouched.

const WAV_DIR: String = "res://assets/sfx/prebuild/"
const RATE: int = 44100
const BASE_STREAMS: int = 49

# kind -> [expected seconds, calibrated file max momentary loudness (LUFS), measured in-mix momentary (LUFS)]
const EXPECTED: Dictionary = {
	"triche_riser": [0.900, -25.93, -30.00],
	"clutch_ding": [0.200, -18.61, -30.05],
	"smash_sub": [0.100, -30.46, -30.46],
	"tier_sting": [0.620, -26.81, -29.98],
	"tier_sting_top": [0.950, -27.02, -29.99],
	"fake_fanfare": [0.620, -26.44, -29.95],
	"boss_heartbeat": [0.450, -26.15, -29.97],
	"boss_heartbeat_fast": [1.140, -26.27, -30.00],
	"coin_2tone": [0.480, -26.82, -29.93],
	"ui_hover": [0.110, -30.82, -30.82],
	"ui_click": [0.095, -28.80, -28.80],
	"glm_503": [0.660, -27.14, -30.01],
	"ernie_alarm": [0.500, -27.09, -30.01],
	"ernie_klaxon": [0.440, -27.07, -29.99],
	"ernie_engine": [0.850, -27.14, -29.99],
	"kim_press": [0.780, -27.13, -30.00],
	"minimax_chainsaw": [0.840, -26.54, -29.99],
	"gemma_vibrate": [0.420, -27.15, -30.02],
	"gemma_low_battery": [0.230, -27.13, -29.99],
	"gemma_charger": [0.360, -26.14, -30.00],
	"nova_cardboard": [0.260, -26.85, -29.95],
	"nova_belt": [0.700, -25.66, -30.00],
	"swipe": [0.180, -24.55, -30.00],
	"portal": [0.600, -26.15, -30.00],
	"real_ball_beat": [0.300, -27.12, -30.00],
	"taxi_stop": [0.520, -27.14, -29.98],
}

var failures: int = 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _read_wav(kind: String) -> Dictionary:
	var path: String = WAV_DIR + kind + ".wav"
	if not FileAccess.file_exists(path):
		return {"ok": false, "why": kind + ": missing " + path}
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 12 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return {"ok": false, "why": kind + ": not a RIFF/WAVE file"}
	var pos: int = 12
	var fmt: Dictionary = {}
	var pcm := PackedByteArray()
	while pos + 8 <= bytes.size():
		var cid: String = bytes.slice(pos, pos + 4).get_string_from_ascii()
		var size: int = bytes.decode_u32(pos + 4)
		var body: int = pos + 8
		if cid == "fmt " and size >= 16:
			fmt = {
				"format": bytes.decode_u16(body),
				"channels": bytes.decode_u16(body + 2),
				"rate": bytes.decode_u32(body + 4),
				"bits": bytes.decode_u16(body + 14),
			}
		elif cid == "data":
			pcm = bytes.slice(body, mini(body + size, bytes.size()))
		pos = body + size + (size & 1)
	if fmt.is_empty() or pcm.is_empty():
		return {"ok": false, "why": kind + ": missing fmt or data chunk"}
	var x := PackedFloat32Array()
	x.resize(pcm.size() / 2)
	for i in range(x.size()):
		x[i] = float(pcm.decode_s16(i * 2)) / 32768.0
	return {"ok": true, "fmt": fmt, "x": x}

func _biquad(x: PackedFloat32Array, b0: float, b1: float, b2: float, a1: float, a2: float) -> PackedFloat32Array:
	var y := PackedFloat32Array()
	y.resize(x.size())
	var x1: float = 0.0
	var x2: float = 0.0
	var y1: float = 0.0
	var y2: float = 0.0
	for i in range(x.size()):
		var xi: float = x[i]
		var yi: float = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = xi
		y2 = y1
		y1 = yi
		y[i] = yi
	return y

# ITU-R BS.1770 K-weighting, max 400 ms momentary window (same maths as tools/prebuild_sfx.py).
func _momentary_lufs(x: PackedFloat32Array, fs: int = RATE) -> float:
	var f0: float = 1681.974450955533
	var gain_db: float = 3.999843853973347
	var q: float = 0.7071752369554196
	var k: float = tan(PI * f0 / float(fs))
	var vh: float = pow(10.0, gain_db / 20.0)
	var vb: float = pow(vh, 0.4996667741545416)
	var a0: float = 1.0 + k / q + k * k
	var s0: float = (vh + vb * k / q + k * k) / a0
	var s1: float = 2.0 * (k * k - vh) / a0
	var s2: float = (vh - vb * k / q + k * k) / a0
	var sa1: float = 2.0 * (k * k - 1.0) / a0
	var sa2: float = (1.0 - k / q + k * k) / a0
	f0 = 38.13547087602444
	q = 0.5003270373238773
	k = tan(PI * f0 / float(fs))
	a0 = 1.0 + k / q + k * k
	var h0: float = 1.0 / a0
	var h1: float = -2.0 / a0
	var h2: float = 1.0 / a0
	var ha1: float = 2.0 * (k * k - 1.0) / a0
	var ha2: float = (1.0 - k / q + k * k) / a0
	var y: PackedFloat32Array = _biquad(_biquad(x, s0, s1, s2, sa1, sa2), h0, h1, h2, ha1, ha2)
	var block: int = int(round(0.4 * float(fs)))
	var n: int = y.size()
	var energy: float = 0.0
	if n >= block:
		var acc: float = 0.0
		for i in range(block):
			acc += y[i] * y[i]
		energy = acc
		for i in range(block, n):
			acc += y[i] * y[i] - y[i - block] * y[i - block]
			if acc > energy:
				energy = acc
		energy /= float(block)
	else:
		for i in range(n):
			energy += y[i] * y[i]
		energy /= float(block)
	return -0.691 + 10.0 * log(maxf(energy, 1e-12)) / log(10.0)

# Narrow-band energy around f0 (5 points across bw), on a slice in seconds.
func _band_energy(x: PackedFloat32Array, at: float, span: float, f0: float, bw: float) -> float:
	var a: int = clampi(int(round(at * float(RATE))), 0, x.size())
	var b: int = clampi(int(round((at + span) * float(RATE))), a, x.size())
	var n: int = b - a
	if n <= 0:
		return 0.0
	var best: float = 0.0
	for slot in range(-2, 3):
		var f: float = f0 + float(slot) * bw / 4.0
		var w: float = TAU * f / float(RATE)
		var wr: float = cos(w)
		var wi: float = sin(w)
		var cr: float = 1.0
		var ci: float = 0.0
		var c: float = 0.0
		var s: float = 0.0
		for i in range(a, b):
			var v: float = x[i]
			c += v * cr
			s += v * ci
			var nr: float = cr * wr - ci * wi
			var ni: float = cr * wi + ci * wr
			cr = nr
			ci = ni
		var power: float = c * c + s * s
		if power > best:
			best = power
	return 2.0 * best / float(n * n)

func _zcr(x: PackedFloat32Array, at: float, span: float) -> float:
	var a: int = clampi(int(round(at * float(RATE))), 0, x.size())
	var b: int = clampi(int(round((at + span) * float(RATE))), a, x.size())
	var changes: int = 0
	for i in range(a + 1, b):
		if (x[i] >= 0.0) != (x[i - 1] >= 0.0):
			changes += 1
	return float(changes) / maxf(1e-6, span)

func _init() -> void:
	var board := PongSoundBoard.new()
	root.add_child(board)
	await process_frame
	board.muted = false

	check(PongSoundBoard.PREBUILD_KINDS.size() == EXPECTED.size(), "PREBUILD_KINDS lists the %d chips of the pack" % EXPECTED.size())
	check(board.streams.size() == BASE_STREAMS + PongSoundBoard.PREBUILD_KINDS.size(), "all %d SFX streams loaded (got %d)" % [BASE_STREAMS + PongSoundBoard.PREBUILD_KINDS.size(), board.streams.size()])

	var waves: Dictionary = {}
	var ceiling: float = pow(10.0, -1.0 / 20.0)
	for kind in EXPECTED:
		check(PongSoundBoard.PREBUILD_KINDS.has(kind), "PREBUILD_KINDS lists " + str(kind))
		check(board.streams.has(kind) and board.streams[kind] is AudioStreamWAV, "streams exposes %s as an AudioStreamWAV" % kind)
		var w: Dictionary = _read_wav(kind)
		check(bool(w.get("ok", false)), str(w.get("why", str(kind))))
		if not bool(w.get("ok", false)):
			continue
		var fmt: Dictionary = w["fmt"]
		check(int(fmt.get("format", 0)) == 1 and int(fmt.get("channels", 0)) == 1 and int(fmt.get("rate", 0)) == RATE and int(fmt.get("bits", 0)) == 16, "%s: 16-bit mono 44100 Hz PCM" % kind)
		var x: PackedFloat32Array = w["x"]
		waves[kind] = x
		var spec: Array = EXPECTED[kind]
		var sec: float = float(x.size()) / float(RATE)
		check(absf(sec - float(spec[0])) <= 0.002, "%s lasts %.3f s (expected %.3f)" % [kind, sec, float(spec[0])])
		var peak: float = 0.0
		var sum_sq: float = 0.0
		for i in range(x.size()):
			var v: float = x[i]
			peak = maxf(peak, absf(v))
			sum_sq += v * v
		var rms_db: float = 20.0 * log(maxf(sqrt(sum_sq / maxf(1.0, float(x.size()))), 1e-9)) / log(10.0)
		check(peak <= ceiling + 0.0002, "%s peak %.2f dBFS is at most -1 dBFS" % [kind, 20.0 * log(maxf(peak, 1e-9)) / log(10.0)])
		check(rms_db <= -16.0, "%s RMS %.2f dBFS stays human-safe (<= -16.0 dBFS)" % [kind, rms_db])
		check(peak < 0.999, kind + ": no clipped sample")
		var mom: float = _momentary_lufs(x)
		check(absf(mom - float(spec[1])) <= 0.3, "%s loudness %.2f LUFS matches its calibrated %.2f LUFS" % [kind, mom, float(spec[1])])

	# Character of each core pack chip (V3-C01).
	if waves.has("triche_riser"):
		var xr: PackedFloat32Array = waves["triche_riser"]
		check(_band_energy(xr, 0.0, 0.15, 110.0, 30.0) > 20.0 * _band_energy(xr, 0.70, 0.20, 110.0, 30.0), "triche_riser: low bell at the start")
		check(_zcr(xr, 0.63, 0.22) > 4.0 * _zcr(xr, 0.03, 0.15), "triche_riser: pitch rises over 0.9 s")
	if waves.has("clutch_ding"):
		var xd: PackedFloat32Array = waves["clutch_ding"]
		check(_band_energy(xd, 0.0, 0.12, 1318.51, 60.0) > 5.0 * _band_energy(xd, 0.0, 0.12, 2637.0, 60.0), "clutch_ding: FM bell around 1318 Hz")
	if waves.has("smash_sub"):
		var xs: PackedFloat32Array = waves["smash_sub"]
		var sub: float = _band_energy(xs, 0.0, 0.10, 75.0, 50.0)
		var snap: float = _band_energy(xs, 0.0, 0.10, 4500.0, 1000.0)
		check(sub > 50.0 * snap and sub > 0.001, "smash_sub: warm sub-bass dominance (<150 Hz) without harsh >3.5 kHz noise")
		check(snap < 0.0001, "smash_sub: negligible >3.5 kHz harsh snap energy")
	if waves.has("tier_sting") and waves.has("tier_sting_top"):
		var x3: PackedFloat32Array = waves["tier_sting"]
		var xt: PackedFloat32Array = waves["tier_sting_top"]
		check(_band_energy(x3, 0.0, 0.08, 587.33, 50.0) > 5.0 * _band_energy(x3, 0.0, 0.08, 739.99, 50.0), "tier_sting: note 1 D5")
		var second: float = _band_energy(x3, 0.10, 0.11, 739.99, 50.0)
		check(second > 1.5 * _band_energy(x3, 0.10, 0.11, 587.33, 50.0) and second > 2.0 * _band_energy(x3, 0.10, 0.11, 880.0, 50.0), "tier_sting: note 2 F#5")
		var third: float = _band_energy(x3, 0.23, 0.12, 880.0, 50.0)
		check(third > 2.0 * _band_energy(x3, 0.23, 0.12, 739.99, 50.0) and third > 3.0 * _band_energy(x3, 0.23, 0.12, 587.33, 50.0), "tier_sting: note 3 A5")
		check(_band_energy(xt, 0.20, 0.30, 293.66, 50.0) > 5.0 * _band_energy(x3, 0.20, 0.30, 293.66, 50.0) and _band_energy(xt, 0.20, 0.30, 440.0, 50.0) > 5.0 * _band_energy(x3, 0.20, 0.30, 440.0, 50.0), "tier_sting_top: brass/choir body")
	if waves.has("fake_fanfare"):
		var xf: PackedFloat32Array = waves["fake_fanfare"]
		check(_band_energy(xf, 0.0, 0.29, 523.25, 50.0) > 2e-6 and _band_energy(xf, 0.0, 0.29, 659.25, 50.0) > 2e-6 and _band_energy(xf, 0.0, 0.29, 783.99, 50.0) > 2e-6, "fake_fanfare: three notes C5-E5-G5")
		check(_band_energy(xf, 0.30, 0.30, 1046.5, 50.0) > 10.0 * _band_energy(xf, 0.0, 0.29, 1046.5, 50.0), "fake_fanfare: last chord on C6")
		check(float(xf.size()) / float(RATE) <= 0.65, "fake_fanfare: cut short")
	if waves.has("boss_heartbeat") and waves.has("boss_heartbeat_fast"):
		var xh: PackedFloat32Array = waves["boss_heartbeat"]
		var xhf: PackedFloat32Array = waves["boss_heartbeat_fast"]
		var low: float = _band_energy(xh, 0.0, 0.25, 70.0, 30.0) + _band_energy(xh, 0.0, 0.25, 85.0, 30.0)
		check(low > 5.0 * _band_energy(xh, 0.0, 0.25, 200.0, 100.0), "boss_heartbeat: low thump")
		check(xhf.size() > 2 * xh.size(), "boss_heartbeat_fast: long accelerating run")
		var windows: Array = [[0.0, 0.20], [0.30, 0.15], [0.55, 0.12], [0.75, 0.12]]
		for win in windows:
			var beat: float = _band_energy(xhf, float(win[0]), float(win[1]), 70.0, 30.0) + _band_energy(xhf, float(win[0]), float(win[1]), 85.0, 30.0)
			check(beat > 0.0002, "boss_heartbeat_fast: beat at %.2f s" % float(win[0]))
	if waves.has("coin_2tone"):
		var xc: PackedFloat32Array = waves["coin_2tone"]
		check(_band_energy(xc, 0.0, 0.075, 2093.0, 40.0) > 10.0 * _band_energy(xc, 0.0, 0.075, 2637.0, 40.0), "coin_2tone: first tone 2093 Hz")
		check(_band_energy(xc, 0.10, 0.32, 2637.0, 40.0) > 10.0 * _band_energy(xc, 0.10, 0.32, 2093.0, 40.0), "coin_2tone: second tone 2637 Hz")
		check(_band_energy(xc, 0.10, 0.32, 4186.0, 80.0) > 5e-7, "coin_2tone: shimmer on top")

	# Boss pack character (V3-C02).
	if waves.has("glm_503"):
		var xg: PackedFloat32Array = waves["glm_503"]
		var busy1: float = _band_energy(xg, 0.31, 0.10, 480.0, 60.0) + _band_energy(xg, 0.31, 0.10, 620.0, 60.0)
		var busy2: float = _band_energy(xg, 0.52, 0.10, 480.0, 60.0) + _band_energy(xg, 0.52, 0.10, 620.0, 60.0)
		var gap: float = _band_energy(xg, 0.445, 0.045, 480.0, 60.0) + _band_energy(xg, 0.445, 0.045, 620.0, 60.0)
		check(busy1 > 0.001 and busy1 > 10.0 * gap and busy2 > 0.001 and busy2 > 10.0 * gap, "glm_503: two busy-tone bursts (480+620 Hz) with a gap")
		check(_band_energy(xg, 0.050, 0.020, 2025.0, 120.0) > 10.0 * _band_energy(xg, 0.52, 0.10, 2025.0, 120.0) and _band_energy(xg, 0.050, 0.020, 2025.0, 120.0) > 0.0005, "glm_503: modem FSK warble before the busy tone")
	if waves.has("ernie_alarm"):
		var xa: PackedFloat32Array = waves["ernie_alarm"]
		check(_zcr(xa, 0.35, 0.14) > 2.0 * _zcr(xa, 0.02, 0.14), "ernie_alarm: rising pitch over the wind-up")
		check(_band_energy(xa, 0.35, 0.14, 600.0, 400.0) > 1.5 * _band_energy(xa, 0.02, 0.14, 600.0, 400.0), "ernie_alarm: energy grows toward the release")
	if waves.has("ernie_klaxon"):
		var xk: PackedFloat32Array = waves["ernie_klaxon"]
		check(_band_energy(xk, 0.02, 0.14, 392.0, 50.0) > 10.0 * _band_energy(xk, 0.02, 0.14, 440.0, 50.0) and _band_energy(xk, 0.02, 0.14, 493.88, 50.0) > 10.0 * _band_energy(xk, 0.02, 0.14, 554.37, 50.0), "ernie_klaxon: first horn blast on G4+B4")
		check(_band_energy(xk, 0.25, 0.14, 440.0, 50.0) > 10.0 * _band_energy(xk, 0.25, 0.14, 392.0, 50.0) and _band_energy(xk, 0.25, 0.14, 554.37, 50.0) > 10.0 * _band_energy(xk, 0.25, 0.14, 493.88, 50.0), "ernie_klaxon: second horn blast on A4+C#5")
		check(_band_energy(xk, 0.205, 0.02, 450.0, 200.0) < 0.00001, "ernie_klaxon: gap between the two tones")
	if waves.has("ernie_engine"):
		var xe: PackedFloat32Array = waves["ernie_engine"]
		check(_band_energy(xe, 0.04, 0.16, 70.0, 30.0) > 5.0 * _band_energy(xe, 0.66, 0.16, 70.0, 30.0), "ernie_engine: low engine early")
		check(_band_energy(xe, 0.66, 0.16, 200.0, 60.0) > 3.0 * _band_energy(xe, 0.04, 0.16, 200.0, 60.0), "ernie_engine: pitch rises to 200 Hz")
	if waves.has("kim_press"):
		var xp: PackedFloat32Array = waves["kim_press"]
		check(_band_energy(xp, 0.03, 0.15, 450.0, 120.0) > 5.0 * _band_energy(xp, 0.32, 0.18, 450.0, 120.0) and _band_energy(xp, 0.32, 0.18, 200.0, 80.0) > 5.0 * _band_energy(xp, 0.03, 0.15, 200.0, 80.0), "kim_press: descending metallic creak")
		check(_band_energy(xp, 0.55, 0.15, 3000.0, 2000.0) > 0.0000001, "kim_press: hydraulic hiss tail")
		check(_band_energy(xp, 0.52, 0.20, 65.0, 30.0) > 0.0001 and _band_energy(xp, 0.52, 0.20, 65.0, 30.0) > 100.0 * _band_energy(xp, 0.05, 0.35, 65.0, 30.0), "kim_press: hydraulic thud at the end")
	if waves.has("minimax_chainsaw"):
		var xm: PackedFloat32Array = waves["minimax_chainsaw"]
		var idle43: float = _band_energy(xm, 0.05, 0.30, 43.0, 20.0)
		var idle_hi: float = _band_energy(xm, 0.05, 0.30, 3500.0, 1400.0)
		var bite_hi: float = _band_energy(xm, 0.47, 0.22, 3500.0, 1400.0)
		check(idle43 > 0.0000005 and _zcr(xm, 0.47, 0.22) > 1.5 * _zcr(xm, 0.05, 0.30), "minimax_chainsaw: two-stroke idle then rev")
		check(bite_hi > 10.0 * idle_hi and bite_hi > 0.0000002, "minimax_chainsaw: metal bite on top")
	if waves.has("gemma_vibrate"):
		var xv: PackedFloat32Array = waves["gemma_vibrate"]
		var vg: float = _band_energy(xv, 0.185, 0.035, 165.0, 40.0)
		check(_band_energy(xv, 0.02, 0.13, 165.0, 40.0) > 0.0005 and _band_energy(xv, 0.26, 0.13, 165.0, 40.0) > 0.0005, "gemma_vibrate: two 165 Hz pulses")
		check(_band_energy(xv, 0.02, 0.13, 165.0, 40.0) > 10.0 * vg and _band_energy(xv, 0.26, 0.13, 165.0, 40.0) > 10.0 * vg, "gemma_vibrate: gap between the pulses")
	if waves.has("gemma_low_battery"):
		var xb: PackedFloat32Array = waves["gemma_low_battery"]
		var bg: float = _band_energy(xb, 0.09, 0.022, 1568.0, 50.0)
		check(_band_energy(xb, 0.005, 0.06, 1568.0, 50.0) > 0.001 and _band_energy(xb, 0.12, 0.06, 1568.0, 50.0) > 0.001, "gemma_low_battery: bip-bip at 1568 Hz")
		check(_band_energy(xb, 0.005, 0.06, 1568.0, 50.0) > 10.0 * bg and _band_energy(xb, 0.12, 0.06, 1568.0, 50.0) > 10.0 * bg, "gemma_low_battery: gap between the beeps")
	if waves.has("gemma_charger"):
		var xcc: PackedFloat32Array = waves["gemma_charger"]
		check(_band_energy(xcc, 0.03, 0.06, 659.25, 50.0) > 10.0 * _band_energy(xcc, 0.03, 0.06, 987.77, 50.0) and _band_energy(xcc, 0.03, 0.06, 659.25, 50.0) > 0.0005, "gemma_charger: first rising chime note E5")
		check(_band_energy(xcc, 0.12, 0.14, 987.77, 50.0) > 10.0 * _band_energy(xcc, 0.12, 0.14, 659.25, 50.0) and _band_energy(xcc, 0.12, 0.14, 987.77, 50.0) > 0.0005, "gemma_charger: second rising chime note B5")
		check(_band_energy(xcc, 0.0, 0.012, 3000.0, 1800.0) > 0.000001, "gemma_charger: plug click")
		check(_band_energy(xcc, 0.06, 0.20, 100.0, 30.0) > 0.0001 and _band_energy(xcc, 0.06, 0.20, 100.0, 30.0) > 5.0 * _band_energy(xcc, 0.06, 0.20, 1000.0, 300.0), "gemma_charger: charging hum")
	if waves.has("nova_cardboard"):
		var xn: PackedFloat32Array = waves["nova_cardboard"]
		var low: float = _band_energy(xn, 0.0, 0.18, 90.0, 70.0)
		check(low > 0.0001 and low > 10.0 * _band_energy(xn, 0.0, 0.18, 4500.0, 2000.0), "nova_cardboard: dull low thud")
		check(_band_energy(xn, 0.0, 0.07, 90.0, 70.0) > 5.0 * _band_energy(xn, 0.16, 0.08, 90.0, 70.0), "nova_cardboard: sharp cardboard hit")
	if waves.has("nova_belt"):
		var xnb: PackedFloat32Array = waves["nova_belt"]
		check(_band_energy(xnb, 0.10, 0.30, 100.0, 30.0) > 0.0001 and _band_energy(xnb, 0.10, 0.30, 50.0, 20.0) > 0.00002, "nova_belt: conveyor motor hum")
		var rip: float = _band_energy(xnb, 0.03, 0.05, 3500.0, 2600.0)
		check(rip > 0.000001 and rip > 2.5 * _band_energy(xnb, 0.40, 0.18, 3500.0, 2600.0), "nova_belt: packing-tape rip")
	if waves.has("swipe"):
		var xsw: PackedFloat32Array = waves["swipe"]
		check(_band_energy(xsw, 0.01, 0.12, 3500.0, 3000.0) > 5.0 * _band_energy(xsw, 0.01, 0.12, 400.0, 300.0), "swipe: bright swoosh")
		check(_band_energy(xsw, 0.005, 0.05, 3500.0, 3000.0) > 5.0 * _band_energy(xsw, 0.09, 0.08, 3500.0, 3000.0), "swipe: short fast decay")
	if waves.has("portal"):
		var xpo: PackedFloat32Array = waves["portal"]
		check(_band_energy(xpo, 0.02, 0.12, 900.0, 400.0) > 10.0 * _band_energy(xpo, 0.40, 0.15, 900.0, 400.0), "portal: descending glide")
		check(_band_energy(xpo, 0.24, 0.12, 4000.0, 2600.0) > 5.0 * _band_energy(xpo, 0.0, 0.08, 4000.0, 2600.0), "portal: airy shimmer in the middle")
		check(_band_energy(xpo, 0.02, 0.22, 60.0, 30.0) > 0.00001, "portal: low sub body")
	if waves.has("real_ball_beat"):
		var xrb: PackedFloat32Array = waves["real_ball_beat"]
		var lub: float = _band_energy(xrb, 0.0, 0.11, 70.0, 30.0) + _band_energy(xrb, 0.0, 0.11, 85.0, 30.0)
		var dub: float = _band_energy(xrb, 0.115, 0.11, 70.0, 30.0) + _band_energy(xrb, 0.115, 0.11, 85.0, 30.0)
		check(lub > 0.001 and lub > 10.0 * _band_energy(xrb, 0.0, 0.11, 200.0, 100.0), "real_ball_beat: low lub thump")
		check(dub > 0.001 and dub > 0.25 * lub, "real_ball_beat: second dub beat")
		check(xrb.size() < waves["boss_heartbeat"].size() * 0.8, "real_ball_beat: shorter than the boss heartbeat")
	if waves.has("taxi_stop"):
		var xt: PackedFloat32Array = waves["taxi_stop"]
		var squeal: float = _band_energy(xt, 0.03, 0.12, 1800.0, 400.0)
		check(squeal > 0.000001 and squeal > 10.0 * _band_energy(xt, 0.20, 0.12, 1800.0, 400.0), "taxi_stop: descending tyre squeal")
		var stop: float = _band_energy(xt, 0.34, 0.15, 65.0, 30.0)
		check(stop > 0.0001 and stop > 50.0 * _band_energy(xt, 0.04, 0.20, 65.0, 30.0), "taxi_stop: suspension thud at the stop")

	# play() exposes the chips like the other noises, at the pack level, without lowering the music.
	for kind in PongSoundBoard.PREBUILD_KINDS:
		var before: int = board.pool_index
		board.play(kind)
		var p: AudioStreamPlayer = board.pool[before]
		check(board.pool_index == (before + 1) % board.pool.size(), "%s: play() takes the next voice" % kind)
		check(p.stream == board.streams.get(kind), "%s: play() sends its stream" % kind)
		check(is_equal_approx(p.volume_db, PongSoundBoard.SFX_DB), "%s: play() uses the pack level" % kind)
		check(p.bus == PongSoundBoard.SFX_BUS, "%s: routed to the Bruits bus" % kind)
		check(board.duck_hold <= 0.0 and board.duck_target >= 1.0, "%s: the music never steps back" % kind)
	var before3: int = board.pool_index
	board.play("tier_sting", 3)
	check(board.pool[before3].stream == board.streams.get("tier_sting"), "tier_sting n < 4 stays on the plain sting")
	var before4: int = board.pool_index
	board.play("tier_sting", 4)
	check(board.pool[before4].stream == board.streams.get("tier_sting_top"), "tier_sting n >= 4 plays the top sting")
	var before_top: int = board.pool_index
	board.play("tier_sting_top")
	check(board.pool[before_top].stream == board.streams.get("tier_sting_top"), "tier_sting_top is playable directly")

	# ui_hover cooldown prevents stacking multiple voices in the same frame / 50 ms window.
	var hover_idx: int = board.pool_index
	board.play("ui_hover")
	board.play("ui_hover")
	board.play("ui_hover")
	check(board.pool_index == hover_idx, "ui_hover cooldown suppresses back-to-back calls within %.0f ms" % (PongSoundBoard.UI_HOVER_COOLDOWN_SEC * 1000.0))

	# Unknown kinds are silently ignored.
	var quiet: int = board.pool_index
	board.play("not_a_chip")
	board.play("")
	board.play("triche_riser_v2")
	check(board.pool_index == quiet, "unknown kinds are ignored without touching the pool")

	# The 4 existing ducks and live v1.3.0 studio mix levels are untouched.
	check(PongSoundBoard.DUCK.size() == 4 and PongSoundBoard.DUCK.has("crush") and PongSoundBoard.DUCK.has("boom") and PongSoundBoard.DUCK.has("dead") and PongSoundBoard.DUCK.has("win"), "ducks stay limited to crush, boom, dead, win")
	check(is_equal_approx(PongSoundBoard.SFX_DB, -1.0) and is_equal_approx(PongSoundBoard.VOICE_DB, -3.0), "v1.3.0 SFX (-1.0) and voice (-3.0) levels unchanged")

	for p in board.pool:
		p.stop()
	board.whir.stop()
	board.voice.stop()
	await create_timer(0.5).timeout
	root.remove_child(board)
	board.free()
	waves.clear()
	await create_timer(0.5).timeout
	if failures == 0:
		print("PREBUILD SFX OK: %d chips, 16-bit mono WAVs, durations, <= -1 dBFS, calibrated loudness, play() exposure, unknown kinds ignored, 4 ducks untouched" % EXPECTED.size())
	quit(failures)
