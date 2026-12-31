extends RefCounted

const ALIAS := "L1L1TH.ERR"
const VAULT_PATH := "res://assets/data/b01_vault.dat"
const VAULT_DOMAIN := 301
# --- Configurable studio song auto-mastering parameters (matching MapPack._decode_track) ---
# Target pre-fader stream RMS (dBFS) so combined with MusicBank.LEVEL_DB (-3.0 dB) the music bed sits at -18.5 dBFS RMS,
# leaving 9.5+ dB of clean headroom for map hitsounds over brickwalled tracks.
const TARGET_SONG_RMS_DB: float = -15.5
# Pre-fader peak ceiling (dBFS) preventing inter-sample saturation on Master's -0.5 dB safety limiter.
const MAX_SONG_PEAK_DB: float = -2.5
# Allowed auto-mastering trim range (dB) applied via MusicBank.play_song(..., extra_db).
const SONG_GAIN_MIN_DB: float = -16.0
const SONG_GAIN_MAX_DB: float = 1.5

var cs: float = 4.0
var ar: float = 10.0
var od: float = 10.0
var bpm: float = 183.0
var radius: float = 20.43
var title: String
var artist: String
var creator: String
var song: AudioStream
var song_gain_db: float = -3.0
var background: Texture2D
var samples := {}
var anim := {}
var notes := []
var raw_rows := []
var raw_hs := []
var kiai_ranges := []
var red := []
var spin := Vector2.ZERO
var loop_start := 0.0
var end_sec := 0.0

# Why: decrypts the entire Bonus 01 bundle (chart, audio, art, hitsounds, and animation cues/keyframes)
# strictly into RAM via VaultCrypto (AES-256-CBC + HMAC-SHA256); never writes plaintext to disk.
func read() -> bool:
	var imported := MapPack.HOME + MapPack.BONUS_FILE
	var vault := VaultCrypto.open_file(imported, VAULT_DOMAIN) if FileAccess.file_exists(imported) else {}
	if vault.is_empty():
		vault = VaultCrypto.open_file(VAULT_PATH, VAULT_DOMAIN)
	if vault.is_empty():
		return false
	var text_bytes: PackedByteArray = vault.get("map.osu", PackedByteArray())
	var song_bytes: PackedByteArray = vault.get("song.mp3", PackedByteArray())
	if text_bytes.is_empty() or song_bytes.is_empty():
		return false
	var text: String = text_bytes.get_string_from_utf8()
	song = AudioStreamMP3.load_from_buffer(song_bytes)
	var anim_bytes: PackedByteArray = vault.get("anim.json", PackedByteArray())
	if not anim_bytes.is_empty():
		var parsed: Variant = JSON.parse_string(anim_bytes.get_string_from_utf8())
		if parsed is Dictionary:
			anim = parsed
	var bg_bytes: PackedByteArray = vault.get("bg.png", PackedByteArray())
	if not bg_bytes.is_empty():
		var art := Image.new()
		if art.load_png_from_buffer(bg_bytes) == OK:
			background = ImageTexture.create_from_image(MapPack._tone_down(art, 0.19, 0.34, 1.12, 0.78))
	for k in vault.keys():
		var key_s: String = str(k)
		if not key_s.begins_with("hs/"):
			continue
		var fn: String = key_s.trim_prefix("hs/")
		var bytes: PackedByteArray = vault[k]
		match fn.get_extension().to_lower():
			"wav":
				# Fix malformed RIFF length header on 104124-byte clap sample if present.
				if fn == "soft-hitclap.wav" and bytes.size() == 104124 and bytes.decode_u32(4) == 104120 and bytes.decode_u32(40) + 44 <= bytes.size():
					bytes.encode_u32(4, bytes.size() - 8)
				samples[fn.get_basename()] = AudioStreamWAV.load_from_buffer(bytes)
			"ogg":
				samples[fn.get_basename()] = AudioStreamOggVorbis.load_from_buffer(bytes)
	if song == null:
		return false
	# Match Stage 20's exact CS (`MapperCheat.S20_CS = 4.5`) at full `OSU = 0.56` scale so circles stay crisp inside Pong.
	cs = MapperCheat.S20_CS
	ar = clampf(float(MapPack._value(text, "ApproachRate")), 5.0, 10.0)
	od = clampf(float(MapPack._value(text, "OverallDifficulty")), 5.0, 10.0)
	radius = (54.4 - 4.48 * cs) * MapperCheat.OSU
	title = MapPack._value(text, "Title").to_upper()
	artist = MapPack._value(text, "Artist").to_upper()
	creator = MapPack._value(text, "Creator").to_upper()
	var data := MapPack.read(text, false, false)
	if data.is_empty() or data.MOVE_RX.size() != 543 or data.MOVE_SPIN.size() != 1:
		return false
	raw_rows = data.MOVE_RX
	raw_hs = data.MOVE_HS
	var active := false
	var k_start := 0.0
	for row in MapPack._section(text, "TimingPoints"):
		if row[6] == "1":
			red.append([float(row[0]), float(row[1])])
		var on := (int(row[7]) & 1) != 0
		if on and not active:
			k_start = float(row[0]) / 1000.0
			active = true
		elif not on and active:
			kiai_ranges.append([k_start, float(row[0]) / 1000.0])
			active = false
	if red.is_empty():
		return false
	bpm = 60000.0 / maxf(1.0, float(red[0][1]))
	spin = Vector2(data.MOVE_SPIN[0][0], data.MOVE_SPIN[0][1]) / 1000.0
	# Build full-scale (OSU = 0.56) chart nodes matching S20Stage._s20_pose() format so Full Pong uses exact CS & shapes.
	notes.clear()
	var col_idx := 0
	var last_t := 0.0
	for i in raw_rows.size():
		var r: Array = raw_rows[i]
		var head: float = float(r[0]) / 1000.0
		var num: int = (int(r[3]) % 9) + 1
		var is_nc: bool = int(r[3]) == 0
		if is_nc:
			col_idx += 1
		var nx: float = MapperCheat.OSU_X + float(r[1]) * MapperCheat.OSU
		var ny: float = MapperCheat.OSU_Y + float(r[2]) * MapperCheat.OSU
		var n := {
			"T": head, "z": head, "x": nx, "y": ny, "n": num, "new_combo": is_nc,
			"c": MapperCheat.SKIN_COLS[col_idx % 4],
			"hs": raw_hs[i] if i < raw_hs.size() else [[80, "drum-hitnormal!"]],
			"idx": i,
		}
		if r.size() >= 7:
			var p := []
			var dist := 0.0
			var prev := Vector2(nx, ny)
			for j in range(0, r[6].size(), 2):
				var vx: float = MapperCheat.OSU_X + float(r[6][j]) * MapperCheat.OSU
				var vy: float = MapperCheat.OSU_Y + float(r[6][j + 1]) * MapperCheat.OSU
				var v := Vector2(vx, vy)
				if not p.is_empty():
					dist += v.distance_to(prev)
				p.append([vx, vy, dist])
				prev = v
			n["z"] = float(r[4]) / 1000.0
			n["times"] = int(r[5])
			n["P"] = p
			n["L"] = dist
		last_t = maxf(last_t, float(n["z"]))
		notes.append(n)
	if active:
		kiai_ranges.append([k_start, last_t + 1.0])
	# Keep the original notes for import validation. The last slider marks the loop cut.
	if not notes[-1].has("P") or notes[-1].T <= notes[-2].z or song.get_length() < notes[-1].T:
		return false
	loop_start = notes[0].T
	end_sec = notes[-1].T
	song_gain_db = _measure_song_gain_db()
	var wav := MapPack._decode_track(song, {"from": loop_start, "end": end_sec}, 1.0)
	wav.loop_begin = roundi(loop_start * wav.mix_rate)
	wav.loop_end = roundi(end_sec * wav.mix_rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	# Match the planner to the exact sample boundaries over repeated laps.
	loop_start = float(wav.loop_begin) / wav.mix_rate
	end_sec = float(wav.loop_end) / wav.mix_rate
	song = wav
	return true

# Why: auto-masters unmastered vault MP3 streams to the exact same -15.5 dBFS pre-fader RMS bed as MapPack._decode_track
# so dense Kiai drops never mask custom beatmap hitsounds.
func _measure_song_gain_db() -> float:
	if song == null:
		return -3.0
	var pb: AudioStreamPlayback = song.instantiate_playback()
	if pb == null:
		return -3.0
	var probe_from: float = float(kiai_ranges[0][0]) if not kiai_ranges.is_empty() else maxf(0.0, end_sec * 0.35)
	pb.start(probe_from)
	var sum_sq: float = 0.0
	var cnt: int = 0
	var pk_m: float = 0.0
	for _s in range(96):
		var seg: PackedVector2Array = pb.mix_audio(1.0, 4096)
		if seg.is_empty():
			break
		for v in seg:
			var m: float = maxf(absf(v.x), absf(v.y))
			pk_m = maxf(pk_m, m)
			sum_sq += 0.5 * (v.x * v.x + v.y * v.y)
			cnt += 1
	pb.stop()
	if cnt <= 0 or pk_m <= 0.001:
		return -3.0
	var rms_db: float = linear_to_db(maxf(0.001, sqrt(sum_sq / float(cnt))))
	var pk_db: float = linear_to_db(pk_m)
	return clampf(minf(TARGET_SONG_RMS_DB - rms_db, MAX_SONG_PEAK_DB - pk_db), SONG_GAIN_MIN_DB, SONG_GAIN_MAX_DB)
