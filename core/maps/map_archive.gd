extends RefCounted

# .zip / .osz archive verification, extraction, audio decoding/loop crossfading, and art loading.
# Why: separates binary I/O, image luminance grading, and PCM decoding from MapPack's catalog/vault state.
# Has zero back-reference to MapPack (all config arrives via `cfg` dicts) to prevent cyclic dependencies.

const OsuParser = preload("res://core/maps/osu_parser.gd")

const MAX_ZIP_ENTRIES: int = 60
const ART_WIDTH_PX: int = 912
const ART_HEIGHT_PX: int = 512
const FLOOR_CROP_Y_PX: int = 28
const FLOOR_HEIGHT_PX: int = 456
const ART_TONE: Dictionary = {"max_mean": 0.28, "max_p90": 0.48, "contrast": 1.08, "sat": 0.92}
const FLOOR_TONE: Dictionary = {"max_mean": 0.19, "max_p90": 0.34, "contrast": 1.12, "sat": 0.78}
const TONE_SAMPLE_STEP_PX: int = 12

# Auto-mastering targets (-15.5 dBFS RMS, -2.5 dBFS peak cap) so every added track matches the game's audio bed.
const AUTO_MASTER_TARGET_RMS_DB: float = -15.5
const AUTO_MASTER_PEAK_CAP_DB: float = -2.5
const AUTO_MASTER_GAIN_MIN: float = 0.15
const AUTO_MASTER_GAIN_MAX: float = 1.2
const DEFAULT_LOOP_CROSSFADE_SEC: float = 0.04

# Deterministic content fingerprint independent of archive filename, timestamps, or compression order.
static func fingerprint(zip: ZIPReader) -> String:
	var all := PackedStringArray()
	for f in zip.get_files():
		if not f.ends_with("/"):
			all.append(sha256(zip.read_file(f)))
	all.sort()
	return sha256("\n".join(all).to_utf8_buffer())

static func sha256(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish().hex_encode()

static func write_bytes(bytes: PackedByteArray, to: String) -> bool:
	var out := FileAccess.open(to, FileAccess.WRITE)
	return out != null and out.store_buffer(bytes)

# Validates and installs a pack .zip; returns {"error": String, "installed_keys": Array[String]}.
static func install(path: String, cfg: Dictionary) -> Dictionary:
	var is_content_uri: bool = path.begins_with("content://")
	if not is_content_uri and path.get_extension().to_lower() != "zip":
		return {"error": "IL FAUT LE .ZIP DU JEU", "installed_keys": []}
	var file := FileAccess.open(path, FileAccess.READ)
	var size: int = file.get_length() if file != null else 0
	var open_path: String = path
	var staged_src: String = ""
	if is_content_uri:
		# Android Storage Access Framework returns content:// URIs that ZIPReader cannot open directly;
		# verify size & ZIP magic header (PK) first, then stage into a fixed internal file under user://.
		if file == null or size < 4:
			file = null
			return {"error": "CE FICHIER EST ABIME", "installed_keys": []}
		if size > int(cfg["most_bytes"]):
			file = null
			return {"error": "CE N'EST PAS LE .ZIP DU JEU", "installed_keys": []}
		var raw_bytes: PackedByteArray = file.get_buffer(size)
		file = null
		if raw_bytes.size() < 4 or raw_bytes[0] != 0x50 or raw_bytes[1] != 0x4B:
			return {"error": "IL FAUT LE .ZIP DU JEU", "installed_keys": []}
		staged_src = "user://import_src.zip"
		if not write_bytes(raw_bytes, staged_src):
			return {"error": "IMPOSSIBLE D'ECRIRE LA MAP", "installed_keys": []}
		open_path = staged_src
	else:
		file = null
	var zip := ZIPReader.new()
	if size == 0 or zip.open(open_path) != OK:
		if not staged_src.is_empty():
			DirAccess.remove_absolute(staged_src)
		return {"error": "CE FICHIER EST ABIME", "installed_keys": []}
	var names: PackedStringArray = zip.get_files()
	if size > int(cfg["most_bytes"]) or names.size() > MAX_ZIP_ENTRIES:
		zip.close()
		if not staged_src.is_empty():
			DirAccess.remove_absolute(staged_src)
		return {"error": "CE N'EST PAS LE .ZIP DU JEU", "installed_keys": []}
	var tmp: String = "user://import.tmp" # Always use a fixed internal name, never an archive-supplied filename.
	var fp: String = fingerprint(zip)
	var zips: Array = cfg["zips"]
	var old_zips: Array = cfg["old_zips"]
	if not zips.has(fp): # MEGA wraps the folder inside an outer .zip; inspect nested .zip archives too.
		var saw_old: bool = old_zips.has(fp)
		for f in names:
			if f.get_extension().to_lower() == "zip" and write_bytes(zip.read_file(f), tmp):
				var inner := ZIPReader.new()
				if inner.open(tmp) == OK:
					var ifp: String = fingerprint(inner)
					if zips.has(ifp):
						zip.close()
						var res: Dictionary = add_all(inner, cfg)
						DirAccess.remove_absolute(tmp)
						if not staged_src.is_empty():
							DirAccess.remove_absolute(staged_src)
						return res
					if old_zips.has(ifp):
						saw_old = true
					inner.close()
		zip.close()
		DirAccess.remove_absolute(tmp)
		if not staged_src.is_empty():
			DirAccess.remove_absolute(staged_src)
		return {"error": "ANCIEN .ZIP : RETELECHARGE-LE" if saw_old else "CE N'EST PAS LE .ZIP DU JEU", "installed_keys": []}
	var result: Dictionary = add_all(zip, cfg)
	if not staged_src.is_empty():
		DirAccess.remove_absolute(staged_src)
	return result

static func add_all(zip: ZIPReader, cfg: Dictionary) -> Dictionary:
	var tmp: String = "user://import.osz"
	var said: String = "CE FICHIER EST ABIME"
	var installed_keys: Array[String] = []
	var magic: PackedByteArray = cfg["vault_magic"]
	var hdr_len: int = int(cfg["vault_header_len"])
	var home: String = str(cfg["home"])
	var vault_file_name: String = str(cfg["vault_file"])
	for f in zip.get_files():
		var low: String = f.get_file().to_lower()
		var raw_f: PackedByteArray = zip.read_file(f)
		if low == vault_file_name or (raw_f.size() >= hdr_len and raw_f.slice(0, 8) == magic):
			DirAccess.make_dir_recursive_absolute(home)
			var ok_v: bool = write_bytes(raw_f, home + vault_file_name)
			said = "" if ok_v else "IMPOSSIBLE D'ECRIRE LA MAP"
			if not said.is_empty():
				break
		elif f.get_extension().to_lower() == "osz":
			if write_bytes(raw_f, tmp):
				var res: Dictionary = add_osz(tmp, cfg)
				said = str(res["error"])
				var key: String = str(res["installed_key"])
				if not key.is_empty():
					installed_keys.append(key)
			else:
				said = "IMPOSSIBLE D'ECRIRE LA MAP"
			DirAccess.remove_absolute(tmp)
			if not said.is_empty():
				break
	zip.close()
	return {"error": said, "installed_keys": installed_keys}

# Extracts a single .osz archive (or encrypted vault carrier) into `cfg["home"]`.
static func add_osz(path: String, cfg: Dictionary) -> Dictionary:
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return {"error": "CE FICHIER EST ABIME", "installed_key": ""}
	var home: String = str(cfg["home"])
	var vault_file_name: String = str(cfg["vault_file"])
	var bonus_file_name: String = str(cfg["bonus_file"])
	var magic: PackedByteArray = cfg["vault_magic"]
	var hdr_len: int = int(cfg["vault_header_len"])
	for vf in zip.get_files():
		var dest := vf.get_file().to_lower()
		if dest == vault_file_name or dest == bonus_file_name:
			var vraw: PackedByteArray = zip.read_file(vf)
			if vraw.size() >= hdr_len and vraw.slice(0, 8) == magic:
				zip.close()
				DirAccess.make_dir_recursive_absolute(home)
				return {"error": "" if write_bytes(vraw, home + dest) else "IMPOSSIBLE D'ECRIRE LA MAP", "installed_key": ""}
	var text: String = ""
	var it: Dictionary = {}
	var known: Array[Dictionary] = cfg["known"]
	for f in zip.get_files():
		if f.get_extension().to_lower() == "osu" and it.is_empty():
			text = zip.read_file(f).get_string_from_utf8()
			for k in known:
				if not bool(k.get("final_boss", false)) and OsuParser.value(text, "Version") == k.get("source_version", k["diff"]) and OsuParser.notes_md5(text) == k["md5"]:
					it = k
	if it.is_empty(): # Map from a newer pack than this build understands: ignore cleanly.
		zip.close()
		return {"error": "", "installed_key": ""}
	var song: PackedByteArray = zip_file_ci(zip, OsuParser.value(text, "AudioFilename"))
	var picture: String = str(it["art"]) if it.has("art") else bg_picture_name(text)
	var art_bytes: PackedByteArray = zip_file_ci(zip, picture) if not picture.is_empty() else PackedByteArray()
	var noises: Dictionary = {}
	var allowed := RegEx.create_from_string("^(normal|soft|drum)-(hit(normal|whistle|finish|clap)|sliderwhistle)[0-9]{0,3}\\.(wav|ogg)$")
	for f in zip.get_files():
		if allowed.search(f.to_lower()) != null:
			noises[f.to_lower()] = zip.read_file(f)
	zip.close()
	var wav: AudioStreamWAV = decode(song, it) if not song.is_empty() else null
	if wav == null:
		return {"error": "CETTE MUSIQUE NE SE LIT PAS", "installed_key": ""}
	var dir: String = home + str(it["key"])
	DirAccess.make_dir_recursive_absolute(dir)
	if wav.save_to_wav(dir + "/song.wav") != OK or not write_bytes(text.to_utf8_buffer(), dir + "/map.osu"):
		return {"error": "IMPOSSIBLE D'ECRIRE LA MAP", "installed_key": ""}
	# Keep original editor bookmarks intact; archive the game's separate RX markers beside each chart.
	if it.has("rx_ms"):
		var markers := {"bookmarks_ms": [it.rx_ms.x, it.rx_ms.y], "kiai_seconds": it.kiais, "chart": it.md5}
		if not write_bytes(JSON.stringify(markers).to_utf8_buffer(), dir + "/rx.json"):
			return {"error": "IMPOSSIBLE D'ECRIRE LA MAP", "installed_key": ""}
	DirAccess.make_dir_recursive_absolute(dir + "/hs")
	for f in noises:
		write_bytes(noises[f], dir + "/hs/" + f)
	var pic := Image.new()
	if not art_bytes.is_empty() and (pic.load_png_from_buffer(art_bytes) if picture.get_extension().to_lower() == "png" else pic.load_jpg_from_buffer(art_bytes)) == OK:
		var k: float = maxf(float(ART_WIDTH_PX) / float(pic.get_width()), float(ART_HEIGHT_PX) / float(pic.get_height()))
		pic.resize(maxi(ART_WIDTH_PX, roundi(pic.get_width() * k)), maxi(ART_HEIGHT_PX, roundi(pic.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		pic.get_region(Rect2i((pic.get_width() - ART_WIDTH_PX) / 2, (pic.get_height() - ART_HEIGHT_PX) / 2, ART_WIDTH_PX, ART_HEIGHT_PX)).save_png(dir + "/art.png")
	return {"error": "", "installed_key": str(it["key"])}

static func zip_file_ci(zip: ZIPReader, name: String) -> PackedByteArray:
	var target: String = name.to_lower().replace("\\", "/")
	for f in zip.get_files(): # osu! archives are case-insensitive across platforms.
		if f.to_lower() == target:
			return zip.read_file(f)
	return PackedByteArray()

static func bg_picture_name(text: String) -> String:
	for e in OsuParser.section(text, "Events"):
		if e.size() > 2 and e[0] == "0":
			return e[2].strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""

# Caps image brightness/percentile luminance so custom backgrounds stay legible under Pong gameplay.
static func tone_down(pic: Image, max_mean: float, max_p90: float, contrast: float, sat: float) -> Image:
	var vals: Array[float] = []
	var sum: float = 0.0
	var w: int = pic.get_width()
	var h: int = pic.get_height()
	for y in range(0, h, TONE_SAMPLE_STEP_PX):
		for x in range(0, w, TONE_SAMPLE_STEP_PX):
			var c: Color = pic.get_pixel(x, y)
			var l: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			vals.append(l)
			sum += l
	if vals.is_empty():
		return pic
	vals.sort()
	var mean_l: float = sum / float(vals.size())
	var p90_l: float = vals[vals.size() * 9 / 10]
	var k: float = minf(1.0, minf(max_mean / maxf(0.01, mean_l), max_p90 / maxf(0.01, p90_l)))
	if k < 0.99 or sat < 0.99:
		pic.adjust_bcs(k, contrast if k < 0.85 else 1.0, sat)
	return pic

static func load_art_from_buffer(bytes: PackedByteArray, tone: Dictionary, crop_floor: bool = false) -> Texture2D:
	if bytes.is_empty():
		return null
	var pic := Image.new()
	if pic.load_png_from_buffer(bytes) != OK:
		return null
	var target: Image = pic.get_region(Rect2i(0, FLOOR_CROP_Y_PX, ART_WIDTH_PX, FLOOR_HEIGHT_PX)) if crop_floor else pic
	tone_down(target, float(tone["max_mean"]), float(tone["max_p90"]), float(tone["contrast"]), float(tone["sat"]))
	return ImageTexture.create_from_image(target)

static func load_art_from_file(path: String, apply_tone: bool, tone: Dictionary, crop_floor: bool = false) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var pic: Image = Image.load_from_file(path)
	if pic == null:
		return null
	var target: Image = pic.get_region(Rect2i(0, FLOOR_CROP_Y_PX, ART_WIDTH_PX, FLOOR_HEIGHT_PX)) if crop_floor else pic
	if apply_tone:
		tone_down(target, float(tone["max_mean"]), float(tone["max_p90"]), float(tone["contrast"]), float(tone["sat"]))
	return ImageTexture.create_from_image(target)

# Decodes OGG/MP3 bytes into loop-ready 16-bit stereo PCM WAV.
static func decode(bytes: PackedByteArray, it: Dictionary) -> AudioStreamWAV:
	var is_ogg: bool = bytes.size() >= 4 and bytes.slice(0, 4).get_string_from_ascii() == "OggS"
	var song: AudioStream = AudioStreamOggVorbis.load_from_buffer(bytes) if is_ogg else AudioStreamMP3.load_from_buffer(bytes)
	if song == null or song.get_length() < float(it["drop"]) + 4.0:
		return null
	return decode_track(song, it, float(it.get("gain", 0.0)))

static func decode_track(song: AudioStream, it: Dictionary, gain: float) -> AudioStreamWAV:
	var rate: int = int(AudioServer.get_mix_rate())
	var pb: AudioStreamPlayback = song.instantiate_playback()
	if gain <= 0.0:
		pb.start(float(it.get("from", 0.0)))
		var sum_sq: float = 0.0
		var cnt: int = 0
		var pk_m: float = 0.0
		for _s in range(60):
			var seg: PackedVector2Array = pb.mix_audio(1.0, 4096)
			if seg.is_empty():
				break
			for v in seg:
				var m: float = maxf(absf(v.x), absf(v.y))
				pk_m = maxf(pk_m, m)
				sum_sq += 0.5 * (v.x * v.x + v.y * v.y)
				cnt += 1
		pb.stop()
		var rms: float = sqrt(sum_sq / float(maxi(1, cnt)))
		var target_rms: float = db_to_linear(AUTO_MASTER_TARGET_RMS_DB)
		var peak_cap: float = db_to_linear(AUTO_MASTER_PEAK_CAP_DB) / maxf(pk_m, 0.001)
		gain = clampf(minf(target_rms / maxf(rms, 0.001), peak_cap), AUTO_MASTER_GAIN_MIN, AUTO_MASTER_GAIN_MAX)
	pb.start(0.0)
	var left: int = roundi(float(it["end"]) * float(rate))
	var pcm := PackedByteArray()
	pcm.resize(left * 4)
	var at: int = 0
	while left > 0:
		var part: PackedVector2Array = pb.mix_audio(1.0, mini(4096, left))
		if part.is_empty():
			break
		for v in part:
			pcm.encode_s16(at, clampi(roundi(v.x * gain * 32767.0), -32768, 32767))
			pcm.encode_s16(at + 2, clampi(roundi(v.y * gain * 32767.0), -32768, 32767))
			at += 4
		left -= part.size()
	pb.stop()
	var end_frames: int = at / 4
	var from_i: int = roundi(float(it["from"]) * float(rate))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = rate
	wav.data = pcm
	loop_crossfade(wav, from_i, end_frames, it)
	return wav

# Raised-cosine pre-loop blend right before end_frames into start_frames so wraps are click-free and keep the downbeat attack.
static func loop_crossfade(wav: AudioStreamWAV, start_frames: int, end_frames: int, track: Dictionary, default_sec: float = DEFAULT_LOOP_CROSSFADE_SEC) -> void:
	if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or not wav.stereo:
		return
	var pcm: PackedByteArray = wav.data
	var xfade: int = roundi(float(track.get("crossfade", default_sec)) * float(wav.mix_rate))
	if start_frames < xfade or end_frames > pcm.size() / 4 or end_frames <= start_frames + xfade:
		return
	for k in range(xfade):
		var w: float = 0.5 - 0.5 * cos(PI * float(k) / float(xfade))
		var a_off: int = (end_frames - xfade + k) * 4
		var b_off: int = (start_frames - xfade + k) * 4
		var al: int = pcm.decode_s16(a_off)
		var ar: int = pcm.decode_s16(a_off + 2)
		var bl: int = pcm.decode_s16(b_off)
		var br: int = pcm.decode_s16(b_off + 2)
		pcm.encode_s16(a_off, clampi(roundi(lerpf(float(al), float(bl), w)), -32768, 32767))
		pcm.encode_s16(a_off + 2, clampi(roundi(lerpf(float(ar), float(br), w)), -32768, 32767))
	wav.data = pcm
