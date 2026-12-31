class_name MapPack
extends RefCounted

# Public facade for Mapperatorinator osu! map packs: catalog state, selection, encrypted Stage 20 RAM vault,
# and thin static forwarders to scripts/maps/map_archive.gd (I/O, audio, art) and scripts/maps/osu_parser.gd (.osu chart parsing).

const OsuParser = preload("res://scripts/maps/osu_parser.gd")
const MapArchive = preload("res://scripts/maps/map_archive.gd")
const Catalog = preload("res://scripts/cheats/maps/catalog.gd")

const HOME: String = "user://maps/"
const VAULT_FILE: String = "sys_404.dat"
const BONUS_FILE: String = "b01_vault.dat"
const S20_KEY: String = "sys-404"
const S20_ANIM_VAULT: String = "res://assets/data/s20_anim.dat"
const S20_MAP_DOMAIN: int = 201
const S20_ANIM_DOMAIN: int = 202
const SETS: Array[String] = OsuParser.SETS
const LINK: String = "https://mega.nz/folder/xi8lhQiB#NgLHp2psbKlw_rgboI8oaw" # Hosted by the owner; empty disables the download link.
const SONG_END: float = 48.894119 # Make a Move loop end used by validated catalog maps.
const MOST_BYTES: int = 256 * 1024 * 1024
const LOOP_CROSSFADE_SEC: float = MapArchive.DEFAULT_LOOP_CROSSFADE_SEC

# Intentional (owner): only his exact .zip is accepted by content SHA-256 fingerprint, never by filename or date.
const ZIPS: Array[String] = ["e0aff8d9577384085d01851966b66a8896f09a44e3c70770cfe07cd013918e20"]
const OLD_ZIPS: Array[String] = ["88181303b23186dea34baf209c58f2afa276ec20aa31aaf34cd9ae01fd2aeed1", "2e870548a9a58962eee2b8c58b0eed043621c0a5b0ffe5b895f59ea5160d359a", "563345c5abaa7f0c52642e8787b1e50450f103d4717925aad7ff34f32769a02f", "ff7b9141f980fe2b3013bebb6300ca0d3b157ef87680b67f75a029acbab3b43c", "37ad5e754be02966ab41c8f32bd797dfa23b30cffcb88559cfb16922f9e09585", "e25daf964010d51b99bff61eb7a38b68d03b893055553579fd6cd36503c45f9a", "760058f9f327ceb768d4844dddf16c7273368d7b5b14da733e40b321ad5c1967", "d76fd5455390b3b31503788b34670edfd5f974fb255b1ec42501a6c332bba7ae", "b92352a347229a680aa8048e0ecf359c23e1310c976d1d65533b12a86133c7f1", "1aa5e3618513c3ad63681748a82489b282c9548769507fb61fe5ad105ac39e17", "b245132484af78f0fcf161ac8be6158121baa86306c7e1f3cf79fc79e3cb19da", "3bcfd26f387c7de1bf363b82dce07e9670633e061f9a9ba1eb7c3e548378d121", "d6a0e381553f04fc58cca04b573993889de544d08cce26829d59230aaa986f61", "0b99d11de450e62441e486729fbb1bc8b68d0d7f326bb00695b066b8fe144589", "d12e3f92aaa07458d3cccfb920937af9311b63ffb3c5e689deae72c99085161c"]
static var KNOWN: Array[Dictionary] = Catalog.infos()

static var no_bundle: bool = false # Tests: simulate missing bundled move.ogg.
static var asking: bool = false # Owner try-as-player toggle: hides maps until an archive is dropped.
static var current: String = "make-a-move"
static var last: String = "" # Most recently installed map key.
static var _stream: AudioStreamWAV
static var _mastered_move: AudioStreamWAV
static var _infos: Dictionary = {}
static var _vault_unlocked: bool = false
static var _vault_ram: Dictionary = {} # Decrypted Stage 20 payload kept strictly in RAM.
static var _s20_anim_ram: Dictionary = {} # Decrypted Stage 20 animation choreography kept strictly in RAM.

static func has_s20_vault() -> bool:
	return FileAccess.file_exists(HOME + VAULT_FILE)

static func is_s20_vault_unlocked() -> bool:
	return _vault_unlocked

static func unlock_s20_vault(allowed: bool) -> bool:
	if not allowed:
		return false
	_vault_unlocked = true
	_load_s20_anim_ram()
	if not has_s20_vault():
		return true
	if not _vault_ram.is_empty():
		return true
	_vault_ram = VaultCrypto.open_file(HOME + VAULT_FILE, S20_MAP_DOMAIN)
	return not _vault_ram.is_empty()

static func _load_s20_anim_ram() -> void:
	if not _s20_anim_ram.is_empty():
		return
	var entries: Dictionary = VaultCrypto.open_file(S20_ANIM_VAULT, S20_ANIM_DOMAIN)
	var ab: PackedByteArray = entries.get("anim.json", PackedByteArray())
	if not ab.is_empty():
		var parsed: Variant = JSON.parse_string(ab.get_string_from_utf8())
		if parsed is Dictionary:
			_s20_anim_ram = parsed

static func s20_anim_spec() -> Dictionary:
	if _s20_anim_ram.is_empty():
		_load_s20_anim_ram()
	return _s20_anim_ram

static func lock_s20_vault() -> void:
	_vault_ram.clear()
	_s20_anim_ram.clear()
	_vault_unlocked = false
	if current == S20_KEY:
		_stream = null

static func vault_file(rel: String) -> PackedByteArray:
	if not _vault_unlocked:
		return PackedByteArray()
	return _vault_ram.get(rel, PackedByteArray())

static func bundled() -> bool:
	return not no_bundle and current == "make-a-move" and ResourceLoader.exists("res://assets/music/move.ogg")

static func _known(key: String) -> Dictionary:
	for k in KNOWN:
		if k["key"] == key:
			return k
	return {}

static func _on_disk(key: String) -> bool:
	if key == S20_KEY and has_s20_vault():
		return true
	return FileAccess.file_exists(HOME + key + "/map.osu") and FileAccess.file_exists(HOME + key + "/song.wav")

static func list() -> Array[String]:
	var out: Array[String] = []
	if asking:
		return out
	if _on_disk("make-a-move") or not no_bundle and ResourceLoader.exists("res://assets/music/move.ogg"):
		out.append("make-a-move")
	if not DirAccess.dir_exists_absolute(HOME):
		return out
	var others: Array[String] = []
	for d in DirAccess.get_directories_at(HOME):
		if d != "make-a-move" and _on_disk(d) and not _known(d).is_empty():
			others.append(d)
	if has_s20_vault() and not others.has(S20_KEY):
		others.append(S20_KEY)
	others.sort()
	out.append_array(others)
	return out

static func playable_list() -> Array[String]:
	var out: Array[String] = []
	for k in list():
		if not bool(info(k).get("final_boss", false)):
			out.append(k)
	return out

static func final_boss_key() -> String:
	for k in list():
		if bool(info(k).get("final_boss", false)):
			return k
	return ""

static func ready() -> bool:
	return not playable_list().is_empty()

static func needs_update() -> bool:
	return not asking and not bundled() and ready() and (
		not _on_disk("no-title") or not _on_disk("cyaegha") or not _on_disk("love-of-the-game")
		or not _on_disk("fuego") or not _on_disk("heart-attack") or not _on_disk("ischezayu")
		or not _on_disk("pika-girl") or not _on_disk("say-goodbye") or not _on_disk("seedy-try")
		or not _on_disk("angry-birds") or not _on_disk("dark-side") or not _on_disk("doku-ryuu")
		or not _on_disk("ghost-rule") or not _on_disk("marshmallow") or not _on_disk("cthugha")
		or not _on_disk("extra-mode") or not _on_disk("amen") or not _on_disk("trigger")
		or not _on_disk(S20_KEY)
	)

static func select(key: String) -> void:
	var all: Array[String] = list()
	current = key if all.has(key) else (all[0] if not all.is_empty() else "make-a-move")
	_stream = null
	MapperCheat.use_map(info())

static func info(key: String = current) -> Dictionary:
	if not _infos.has(key):
		_infos[key] = _known(key) if not _known(key).is_empty() else KNOWN[0]
	return _infos[key]

static func try_as_player(on: bool) -> void:
	asking = on
	no_bundle = on
	_stream = null

static func _archive_cfg() -> Dictionary:
	return {
		"home": HOME,
		"vault_file": VAULT_FILE,
		"bonus_file": BONUS_FILE,
		"known": KNOWN,
		"zips": ZIPS,
		"old_zips": OLD_ZIPS,
		"most_bytes": MOST_BYTES,
		"vault_magic": VaultCrypto.VAULT_MAGIC,
		"vault_header_len": VaultCrypto.HEADER_LEN,
	}

static func _apply_installed_keys(keys: Array) -> void:
	for k in keys:
		var ks: String = str(k)
		_infos.erase(ks)
		_stream = null
		asking = false
		last = ks
		select(last)

static func fingerprint(zip: ZIPReader) -> String:
	return MapArchive.fingerprint(zip)

static func _sha(bytes: PackedByteArray) -> String:
	return MapArchive.sha256(bytes)

static func _copy(bytes: PackedByteArray, to: String) -> bool:
	return MapArchive.write_bytes(bytes, to)

static func install(path: String) -> String:
	var res: Dictionary = MapArchive.install(path, _archive_cfg())
	_apply_installed_keys(res.get("installed_keys", []))
	return str(res.get("error", ""))

static func _add_all(zip: ZIPReader) -> String:
	var res: Dictionary = MapArchive.add_all(zip, _archive_cfg())
	_apply_installed_keys(res.get("installed_keys", []))
	return str(res.get("error", ""))

static func _add(path: String) -> String:
	var res: Dictionary = MapArchive.add_osz(path, _archive_cfg())
	var key: String = str(res.get("installed_key", ""))
	if not key.is_empty():
		_apply_installed_keys([key])
	return str(res.get("error", ""))

static func _tone_down(pic: Image, max_mean: float, max_p90: float, contrast: float, sat: float) -> Image:
	return MapArchive.tone_down(pic, max_mean, max_p90, contrast, sat)

static func art(key: String) -> Texture2D:
	if key == S20_KEY and has_s20_vault():
		return MapArchive.load_art_from_buffer(vault_file("art.png"), MapArchive.ART_TONE, false)
	var tex: Texture2D = MapArchive.load_art_from_file(HOME + key + "/art.png", key != "make-a-move", MapArchive.ART_TONE, false)
	if tex != null:
		return tex
	return load("res://assets/img/bg-mapper.jpg") if key == "make-a-move" and ResourceLoader.exists("res://assets/img/bg-mapper.jpg") else null

static func alt_art(key: String) -> Texture2D:
	if key == S20_KEY and has_s20_vault():
		return MapArchive.load_art_from_buffer(vault_file("art_alt.png"), MapArchive.ART_TONE, false)
	return MapArchive.load_art_from_file(HOME + key + "/art_alt.png", true, MapArchive.ART_TONE, false)

static func floor_art(key: String) -> Texture2D:
	if key == "make-a-move" and ResourceLoader.exists("res://assets/img/bg-mapper.jpg"):
		return load("res://assets/img/bg-mapper.jpg")
	if key == S20_KEY and has_s20_vault():
		return MapArchive.load_art_from_buffer(vault_file("art.png"), MapArchive.FLOOR_TONE, true)
	var tex: Texture2D = MapArchive.load_art_from_file(HOME + key + "/art.png", true, MapArchive.FLOOR_TONE, true)
	if tex != null:
		return tex
	return art(key)

static func decode(bytes: PackedByteArray, it: Dictionary) -> AudioStreamWAV:
	return MapArchive.decode(bytes, it)

static func _decode_track(song: AudioStream, it: Dictionary, gain: float) -> AudioStreamWAV:
	return MapArchive.decode_track(song, it, gain)

static func _loop_crossfade(wav: AudioStreamWAV, start_frames: int, end_frames: int, track: Dictionary) -> void:
	MapArchive.loop_crossfade(wav, start_frames, end_frames, track, LOOP_CROSSFADE_SEC)

static func stream() -> AudioStream:
	if current == S20_KEY and has_s20_vault():
		if _stream == null:
			var sb: PackedByteArray = vault_file("song")
			if not sb.is_empty():
				_stream = decode(sb, info(S20_KEY))
				if _stream != null:
					_stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		return _stream
	var file: String = HOME + current + "/song.wav"
	if _stream == null and bundled():
		# Mastered OGG loops at EOF (~730 ms after the chart wraps); decode & crossfade to exact loop_end.
		if _mastered_move == null:
			var source := load("res://assets/music/move.ogg") as AudioStreamOggVorbis
			if source != null:
				_mastered_move = _decode_track(source, info(), 1.0)
		_stream = _mastered_move
	elif _stream == null and FileAccess.file_exists(file):
		_stream = AudioStreamWAV.load_from_file(file)
	else:
		return _stream
	if _stream != null:
		if bool(info().get("final_boss", false)):
			_stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
		else:
			_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_stream.loop_begin = roundi(float(info()["from"]) * float(_stream.mix_rate))
			var frames: int = roundi(_stream.get_length() * float(_stream.mix_rate))
			_stream.loop_end = roundi(float(info()["end"]) * float(_stream.mix_rate))
			if _stream.loop_end > frames:
				_stream = null
				return null
			if _stream.loop_end < frames:
				_loop_crossfade(_stream, _stream.loop_begin, _stream.loop_end, info())
	return _stream

static func data() -> Dictionary:
	if current == "make-a-move":
		return read(FileAccess.get_file_as_string(HOME + current + "/map.osu"), true, false)
	var osu_txt: String = ""
	if current == S20_KEY and has_s20_vault():
		var mb: PackedByteArray = vault_file("map.osu")
		if mb.is_empty():
			return {}
		osu_txt = mb.get_string_from_utf8()
	else:
		osu_txt = FileAccess.get_file_as_string(HOME + current + "/map.osu")
	var trim: bool = bool(info().get("trim_streams", false)) and not bool(info().get("final_boss", false))
	var d: Dictionary = read(osu_txt, true, trim)
	return OsuParser.trim_to_loop(d, info())

static func step_of(beat: float) -> float:
	return OsuParser.step_of(beat)

static func _value(text: String, key: String) -> String:
	return OsuParser.value(text, key)

static func _section(text: String, title: String) -> Array[PackedStringArray]:
	return OsuParser.section(text, title)

static func notes_md5(text: String) -> String:
	return OsuParser.notes_md5(text)

static func _curve(kind: String, pts: Array[Vector2], length: float) -> Array[Vector2]:
	return OsuParser.curve(kind, pts, length)

static func _exact(line: Array[Vector2], length: float) -> Array[Vector2]:
	return OsuParser.exact(line, length)

static func _thin(pts: Array[Vector2], off: float) -> Array[Vector2]:
	return OsuParser.thin(pts, off)

static func read(text: String, jump_sliders: bool = false, trim_streams: bool = false) -> Dictionary:
	return OsuParser.read(text, jump_sliders, trim_streams, current == S20_KEY)
