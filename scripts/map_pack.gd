class_name MapPack
extends RefCounted

# The osu! maps of Mapperatorinator come from the .zip that the owner hosts: the game ships neither the maps nor their songs.
# The player drops it on the window, we check that it is really that .zip, and the boss is there.
# Intentional (owner): the map is played as it was made. Places, times, combos and shapes are read, never invented.

# Several maps can be there: MapSelect shows them, "current" is the one the boss plays. Everything he needs (tempo, loop, drop,
# approach, size of the circles) comes from the file; Make a Move keeps the exact values the owner validated.
const HOME: String = "user://maps/"
const SETS: Array[String] = ["normal", "soft", "drum"]
const LINK: String = "https://mega.nz/folder/xi8lhQiB#NgLHp2psbKlw_rgboI8oaw" # hosted by the owner; empty: the button says that it comes soon
const SONG_END: float = 49.624333 # the song loops there, to the sample
const MOST_BYTES: int = 64 * 1024 * 1024
# Intentional (owner): only his own .zip is accepted. It is known by what is inside, never by its name or its date.
# A new .zip: add its fingerprint here, and its maps to KNOWN. Keep the older ones, players still have them.
const ZIPS: Array[String] = ["d12e3f92aaa07458d3cccfb920937af9311b63ffb3c5e689deae72c99085161c"]
# md5: every note, its time, place and curve, to find the right difficulty in the .osz.
const KNOWN: Array[Dictionary] = [
	{"key": "make-a-move", "title": "Make a Move (Speed Up Ver.)", "artist": "Icon For Hire", "mapper": "Sotarks", "diff": "Endless Fear",
		"md5": "45e1311c85e0a8a3d1a0223213b55dd7", "gain": 0.475,
		"beat": 0.296237780191567, "g": 3.422, "lag": 0.027, "from": 9.336, "end": 49.624333, "drop": 30.675, "entry": 20.01, "kiai": 30.6, "kiai_end": 49.0,
		"rx": 29.376, "out": 20.0, "bpm": 202.5, "ar": 9.5, "cs": 4.0, "od": 8.0, "count": 206, "air": [0.44, 0.31], "tell": 0.0},
	# Intentional (owner): his map surprises more. His shots end harder, his runs have no fixed length, and the arrow comes late.
	# The owner's own difficulty, in half beats, full of jump sliders. The loop goes back to the first drop; RELAX is the drop he chose: 00:55:666 to 01:18:666.
	{"key": "im-addicted", "title": "im addicted (cut ver.)", "artist": "Lieless", "mapper": "Saya", "diff": "SAYA'S EXTRA",
		"md5": "331f4d403aa197b5e7c115ed2b86147f", "gain": 0.351,
		"beat": 0.333333333333333, "g": 0.023, "lag": 0.023, "from": 10.678667, "end": 78.678667, "drop": 10.69, "entry": 0.0, "kiai": 55.6, "kiai_end": 78.6,
		"rx": 54.366, "out": 24.8, "bpm": 180.0, "ar": 9.7, "cs": 3.0, "od": 9.0, "count": 390, "air": [0.46, 0.28], "tell": 0.5,
		"shots": [26666, 28333, 56999, 61999]} # Intentional (owner): the sliders he chose himself, the ball is shot at their end,
]

static var no_bundle: bool = false # tests: as if the song was not in the game
static var asking: bool = false # the owner tries the way of the players: no map until he gives the file
static var current: String = "make-a-move"
static var last: String = "" # the map given by the last install
static var _stream: AudioStreamWAV
static var _infos: Dictionary = {}

# The owner's own build has the song in it.
static func bundled() -> bool:
	return not no_bundle and current == "make-a-move" and ResourceLoader.exists("res://assets/music/move.ogg")

static func _known(key: String) -> Dictionary:
	for k in KNOWN:
		if k["key"] == key:
			return k
	return {}

static func _on_disk(key: String) -> bool:
	return FileAccess.file_exists(HOME + key + "/map.osu") and FileAccess.file_exists(HOME + key + "/song.wav")

static func list() -> Array[String]:
	var out: Array[String] = []
	if asking:
		return out
	if _on_disk("make-a-move") or not no_bundle and ResourceLoader.exists("res://assets/music/move.ogg"):
		out.append("make-a-move")
	if not DirAccess.dir_exists_absolute(HOME):
		return out
	for d in DirAccess.get_directories_at(HOME):
		if d != "make-a-move" and _on_disk(d) and not _known(d).is_empty():
			out.append(d)
	return out

static func ready() -> bool:
	return not list().is_empty()

# The map the boss will play. One that is not there any more gives its place to the first of the list.
static func select(key: String) -> void:
	var all: Array[String] = list()
	current = key if all.has(key) else (all[0] if not all.is_empty() else "make-a-move")
	_stream = null
	MapperCheat.use_map(info())

static func info(key: String = current) -> Dictionary:
	if not _infos.has(key):
		_infos[key] = _known(key) if not _known(key).is_empty() else KNOWN[0]
	return _infos[key]

# The owner's build only: its song is set aside until the file is given, or until he gives up.
static func try_as_player(on: bool) -> void:
	asking = on
	no_bundle = on
	_stream = null

# What is inside a .zip, whatever its name, its date and how it was packed.
static func fingerprint(zip: ZIPReader) -> String:
	var all := PackedStringArray()
	for f in zip.get_files():
		if not f.ends_with("/"):
			all.append(_sha(zip.read_file(f)))
	all.sort()
	return _sha("\n".join(all).to_utf8_buffer())

static func _sha(bytes: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		h.update(bytes)
	return h.finish().hex_encode()

static func _copy(bytes: PackedByteArray, to: String) -> bool:
	var out := FileAccess.open(to, FileAccess.WRITE)
	return out != null and out.store_buffer(bytes)

# Empty when all went well, else what to tell the player.
static func install(path: String) -> String:
	if path.get_extension().to_lower() != "zip":
		return "IL FAUT LE .ZIP DU JEU"
	var file := FileAccess.open(path, FileAccess.READ)
	var size: int = file.get_length() if file != null else 0
	file = null
	var zip := ZIPReader.new()
	if size == 0 or zip.open(path) != OK:
		return "CE FICHIER EST ABIME"
	var names: PackedStringArray = zip.get_files()
	if size > MOST_BYTES or names.size() > 60:
		zip.close()
		return "CE N'EST PAS LE .ZIP DU JEU"
	var tmp: String = "user://import.tmp" # our name, never one written in the file
	if not ZIPS.has(fingerprint(zip)): # MEGA packs a whole folder in a .zip: ours is then inside that one
		for f in names:
			if f.get_extension().to_lower() == "zip" and _copy(zip.read_file(f), tmp):
				var inner := ZIPReader.new()
				if inner.open(tmp) == OK and ZIPS.has(fingerprint(inner)):
					zip.close()
					var said: String = _add_all(inner)
					DirAccess.remove_absolute(tmp)
					return said
		zip.close()
		DirAccess.remove_absolute(tmp)
		return "CE N'EST PAS LE .ZIP DU JEU"
	return _add_all(zip)

static func _add_all(zip: ZIPReader) -> String:
	var tmp: String = "user://import.osz"
	var said: String = "CE FICHIER EST ABIME"
	for f in zip.get_files():
		if f.get_extension().to_lower() == "osz":
			said = _add(tmp) if _copy(zip.read_file(f), tmp) else "IMPOSSIBLE D'ECRIRE LA MAP"
			DirAccess.remove_absolute(tmp)
			if not said.is_empty():
				break
	zip.close()
	return said

static func _add(path: String) -> String:
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return "CE FICHIER EST ABIME"
	var text: String = ""
	var it: Dictionary = {}
	for f in zip.get_files():
		if f.get_extension().to_lower() == "osu" and it.is_empty():
			text = zip.read_file(f).get_string_from_utf8()
			for k in KNOWN:
				if _value(text, "Version") == k["diff"] and notes_md5(text) == k["md5"]:
					it = k
	if it.is_empty(): # a map of a newer .zip than this game
		zip.close()
		return ""
	var song: PackedByteArray = _file(zip, _value(text, "AudioFilename"))
	var picture: String = _picture(text)
	var art: PackedByteArray = _file(zip, picture) if not picture.is_empty() else PackedByteArray()
	var noises: Dictionary = {} # our own names again: only a hitsound can be written
	var allowed := RegEx.create_from_string("^(normal|soft|drum)-hit(normal|whistle|finish|clap)[0-9]{0,3}\\.(wav|ogg)$")
	for f in zip.get_files():
		if allowed.search(f.to_lower()) != null:
			noises[f.to_lower()] = zip.read_file(f)
	zip.close()
	var wav: AudioStreamWAV = decode(song, it) if not song.is_empty() else null
	if wav == null:
		return "CETTE MUSIQUE NE SE LIT PAS"
	var dir: String = HOME + str(it["key"])
	DirAccess.make_dir_recursive_absolute(dir)
	if wav.save_to_wav(dir + "/song.wav") != OK or not _copy(text.to_utf8_buffer(), dir + "/map.osu"):
		return "IMPOSSIBLE D'ECRIRE LA MAP"
	DirAccess.make_dir_recursive_absolute(dir + "/hs")
	for f in noises:
		_copy(noises[f], dir + "/hs/" + f)
	var pic := Image.new()
	if not art.is_empty() and (pic.load_png_from_buffer(art) if picture.get_extension().to_lower() == "png" else pic.load_jpg_from_buffer(art)) == OK:
		var k: float = maxf(912.0 / float(pic.get_width()), 512.0 / float(pic.get_height()))
		pic.resize(maxi(912, roundi(pic.get_width() * k)), maxi(512, roundi(pic.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		pic.get_region(Rect2i((pic.get_width() - 912) / 2, (pic.get_height() - 512) / 2, 912, 512)).save_png(dir + "/art.png")
	_infos.erase(it["key"])
	_stream = null
	asking = false
	last = str(it["key"])
	select(last)
	return ""

static func _file(zip: ZIPReader, name: String) -> PackedByteArray:
	for f in zip.get_files(): # osu! does not mind the capitals
		if f.to_lower() == name.to_lower().replace("\\", "/"):
			return zip.read_file(f)
	return PackedByteArray()

static func _picture(text: String) -> String:
	for e in _section(text, "Events"):
		if e.size() > 2 and e[0] == "0":
			return e[2].strip_edges().trim_prefix("\"").trim_suffix("\"")
	return ""

static func art(key: String) -> Texture2D:
	if FileAccess.file_exists(HOME + key + "/art.png"):
		var pic: Image = Image.load_from_file(HOME + key + "/art.png")
		if pic != null:
			return ImageTexture.create_from_image(pic)
	return load("res://assets/img/bg-mapper.jpg") if key == "make-a-move" and ResourceLoader.exists("res://assets/img/bg-mapper.jpg") else null

# The same picture for the floor of the match, twice as wide as high. None in the file: the one of the boss.
static func floor_art(key: String) -> Texture2D:
	var tex: Texture2D = art(key)
	if tex == null or key == "make-a-move":
		return load("res://assets/img/bg-mapper.jpg") if ResourceLoader.exists("res://assets/img/bg-mapper.jpg") else tex
	return ImageTexture.create_from_image(tex.get_image().get_region(Rect2i(0, 28, 912, 456)))

# The boss thinks in steps near 0.3 s: a slow song is counted twice as fast, a very fast one twice as slow.
static func step_of(beat: float) -> float:
	while beat > 0.45:
		beat *= 0.5
	while beat < 0.21:
		beat *= 2.0
	return beat

static func _value(text: String, key: String) -> String:
	for line in text.split("\n"):
		if line.begins_with(key + ":"):
			return line.substr(key.length() + 1).strip_edges()
	return ""

static func _section(text: String, title: String) -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	var on: bool = false
	for raw in text.split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("["):
			on = line == "[" + title + "]"
		elif on and not line.is_empty() and not line.begins_with("//"):
			out.append(line.split(","))
	return out

static func notes_md5(text: String) -> String:
	var all := PackedStringArray()
	for h in _section(text, "HitObjects"):
		if h.size() < 5:
			return ""
		all.append("%d %d %d %d %s" % [roundi(float(h[2])), roundi(float(h[0])), roundi(float(h[1])), int(h[3]) & 15, h[5] + "x" + h[6] if int(h[3]) & 2 and h.size() > 6 else ""])
	return "\n".join(all).md5_text() if not all.is_empty() else ""

# The song as samples: it then loops without a gap, at the same place as the one of the owner's build.
static func decode(bytes: PackedByteArray, it: Dictionary) -> AudioStreamWAV:
	var song := AudioStreamMP3.load_from_buffer(bytes)
	if song == null or song.get_length() < float(it["drop"]) + 4.0:
		return null
	var rate: int = int(AudioServer.get_mix_rate())
	var pb: AudioStreamPlayback = song.instantiate_playback()
	var gain: float = float(it["gain"]) # as loud as the other songs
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
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = rate
	wav.data = pcm
	return wav

static func stream() -> AudioStream:
	var file: String = HOME + current + "/song.wav"
	if _stream == null and FileAccess.file_exists(file):
		_stream = AudioStreamWAV.load_from_file(file)
		if _stream != null:
			_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_stream.loop_begin = roundi(float(info()["from"]) * float(_stream.mix_rate))
			_stream.loop_end = mini(roundi(float(info()["end"]) * float(_stream.mix_rate)), roundi(_stream.get_length() * float(_stream.mix_rate)))
	return _stream

static func data() -> Dictionary:
	if current == "make-a-move":
		return read(FileAccess.get_file_as_string(HOME + current + "/map.osu"), true)
	var d: Dictionary = read(FileAccess.get_file_as_string(HOME + current + "/map.osu"), true)
	var last_ms: float = (float(info()["end"]) - float(info()["lag"])) * 1000.0 + 1.0 # what comes after the loop is never heard
	d["MOVE"]["n"] = d["MOVE"]["n"].filter(func(ms: float) -> bool: return ms < last_ms)
	d["MOVE"]["s"] = d["MOVE"]["s"].filter(func(shape: Array) -> bool: return float(shape[0]) < last_ms)
	d["JUMPS"] = d["JUMPS"].filter(func(run: Array) -> bool: return float(run[0]) < last_ms)
	return d

# ---- the map itself ----

static func _curve(kind: String, pts: Array[Vector2], length: float) -> Array[Vector2]:
	var line: Array[Vector2] = []
	if kind.begins_with("P") and pts.size() == 3 and absf((pts[1] - pts[0]).cross(pts[2] - pts[0])) > 0.01:
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[1]
		var c: Vector2 = pts[2]
		var d: float = 2.0 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
		var mid := Vector2(
			(a.length_squared() * (b.y - c.y) + b.length_squared() * (c.y - a.y) + c.length_squared() * (a.y - b.y)) / d,
			(a.length_squared() * (c.x - b.x) + b.length_squared() * (a.x - c.x) + c.length_squared() * (b.x - a.x)) / d)
		var from: float = (a - mid).angle()
		var way: float = 1.0 if (b - a).cross(c - b) > 0.0 else -1.0
		var r: float = a.distance_to(mid)
		var turn: float = length / r
		var steps: int = clampi(ceili(turn / (2.0 * acos(1.0 - minf(0.5, 0.05 / r)))), 2, 60) # like osu!lazer: as many points as the bend needs
		for i in range(steps + 1):
			line.append(mid + Vector2.from_angle(from + way * turn * float(i) / float(steps)) * r)
	elif kind.begins_with("B") or kind.begins_with("P"):
		var part: Array[Vector2] = []
		for i in range(pts.size()): # the same point twice: a corner, a new curve starts there
			part.append(pts[i])
			if i == pts.size() - 1 or pts[i] == pts[i + 1]:
				if part.size() > 1:
					for k in range(49):
						var q: Array[Vector2] = part.duplicate()
						while q.size() > 1:
							for j in range(q.size() - 1):
								q[j] = q[j].lerp(q[j + 1], float(k) / 48.0)
							q.pop_back()
						line.append(q[0])
				part = []
	else:
		line = pts
	return line

# The line itself, like SliderPath of osu!lazer: its own points, the last one moved so that the length is the one the mapper gave.
static func _exact(line: Array[Vector2], length: float) -> Array[Vector2]:
	var way: Array[Vector2] = []
	for q in line:
		if way.is_empty() or q.distance_to(way[-1]) > 0.01:
			way.append(q)
	if way.size() < 2:
		return [line[0], line[0] + Vector2(maxf(0.1, length), 0.0)]
	var out: Array[Vector2] = [way[0]]
	var left: float = maxf(0.1, length)
	for i in range(1, way.size()):
		var leg: float = way[i - 1].distance_to(way[i])
		if leg >= left or i == way.size() - 1:
			out.append(way[i - 1] + (way[i] - way[i - 1]) / leg * left)
			break
		left -= leg
		out.append(way[i])
	return _thin(out, 0.04)

# Drops the points that change nothing to the line (Douglas-Peucker). The corners always stay.
static func _thin(pts: Array[Vector2], off: float) -> Array[Vector2]:
	if pts.size() < 3:
		return pts
	var far: int = 0
	var most: float = off
	for i in range(1, pts.size() - 1):
		var d: float = pts[i].distance_to(Geometry2D.get_closest_point_to_segment(pts[i], pts[0], pts[-1]))
		if d > most:
			most = d
			far = i
	if far == 0:
		return [pts[0], pts[-1]]
	var out: Array[Vector2] = _thin(pts.slice(0, far + 1), off)
	out.pop_back()
	out.append_array(_thin(pts.slice(far), off))
	return out

# n points at equal steps along the line, cut or prolonged to the length the mapper gave. The sharp corners are kept exactly.
static func _walk(line: Array[Vector2], length: float, n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var i: int = 1
	var done: float = 0.0
	for k in range(n):
		var want: float = length * float(k) / float(n - 1)
		while i < line.size() - 1 and done + line[i - 1].distance_to(line[i]) < want:
			done += line[i - 1].distance_to(line[i])
			if absf((line[i] - line[i - 1]).angle_to(line[i + 1] - line[i])) > 0.3 and line[i].distance_to(out[-1]) > 0.5:
				out.append(line[i])
			i += 1
		var leg: Vector2 = line[i] - line[i - 1]
		out.append(line[i - 1] + leg.normalized() * (want - done))
	return out

# jump_sliders: a slider so short that it is played like a circle belongs to a run of jumps, and stays a slider on the screen (owner).
static func read(text: String, jump_sliders: bool = false) -> Dictionary:
	var speed: float = float(_value(text, "SliderMultiplier"))
	var timing: Array[PackedStringArray] = _section(text, "TimingPoints")
	var beat: float = 0.0
	var start: float = 0.0
	for t in timing:
		if t.size() > 6 and int(t[6]) == 1:
			start = float(t[0])
			beat = float(t[1])
			break
	if beat <= 0.0 or speed <= 0.0:
		return {}
	var step: float = step_of(beat / 1000.0) * 1000.0
	var n: Array = []
	var shapes: Array = []
	var at: Array = []
	var rx: Array = []
	var hs: Array = []
	var base: int = maxi(1, ["None", "Normal", "Soft", "Drum"].find(_value(text, "SampleSet")))
	var jumps: Array = []
	var run: Array = []
	var circle_before: bool = false
	var combo: int = 0
	for h in _section(text, "HitObjects"):
		var kind: int = int(h[3])
		if kind & 8: # a spinner
			continue
		var ms: float = roundf(float(h[2]))
		var p := Vector2(roundf(float(h[0])), roundf(float(h[1])))
		combo = 0 if kind & 4 or n.is_empty() else combo + 1
		if circle_before and absf((ms - float(n[-1])) / step - 0.5) < 0.04:
			run.append([ms, p.x, p.y, []])
		else:
			_keep_run(jumps, run, start, step)
			run = [[ms, p.x, p.y, []]]
		circle_before = (kind & 1) == 1
		n.append(ms)
		at.append(p.x)
		at.append(p.y)
		var row: Array = [ms, p.x, p.y, combo]
		if kind & 2:
			var bits: PackedStringArray = h[5].split("|")
			var pts: Array[Vector2] = [p]
			for k in range(1, bits.size()):
				var xy: PackedStringArray = bits[k].split(":")
				if xy.size() == 2:
					pts.append(Vector2(float(xy[0]), float(xy[1])))
			var length: float = float(h[7])
			var rate: float = 1.0
			for t in timing:
				if float(t[0]) <= ms + 0.5 and t.size() > 6 and int(t[6]) == 0:
					rate = clampf(-100.0 / float(t[1]), 0.1, 10.0)
			var line: Array[Vector2] = _curve(bits[0], pts, length)
			var times: int = int(h[6])
			row.append(roundf(ms + length / (speed * 100.0 * rate) * beat * float(times)))
			row.append(times)
			var flat: Array = []
			for q in _exact(line, length):
				flat.append(q.x)
				flat.append(q.y)
			row.append(flat)
			if jump_sliders and (float(row[4]) - ms) < step * 0.3:
				circle_before = true
				run[-1][3] = [float(row[4]) - ms, times, flat]
			var form: Array[Vector2] = _walk(line, length, 33)
			var way: Vector2 = form[-1] - form[0]
			var norm: Array = []
			for q in form:
				var u: float = (q - form[0]).dot(way) / way.length_squared()
				var v: float = way.cross(q - form[0]) / way.length_squared()
				norm.append(u)
				norm.append(v)
			if way.length() > 20.0: # every slider of the map, the straight ones too (owner)
				shapes.append([ms, norm, way.length(), length / (speed * 100.0 * rate) * beat, times]) # its true size and the time of one way
		rx.append(row)
		hs.append(_hitsounds(h, row, timing, base))
	_keep_run(jumps, run, start, step)
	return {"MOVE": {"n": n, "s": shapes}, "MOVE_AT": at, "MOVE_RX": rx, "MOVE_HS": hs, "JUMPS": jumps}

# What each click of an object sounds like, as its author wrote it: [volume, "soft-hitnormal2", "soft-hitclap2"...]. One row for a circle,
# one for the head, each turn and the end of a slider.
static func _hitsounds(h: PackedStringArray, row: Array, timing: Array[PackedStringArray], base: int) -> Array:
	var slide: bool = row.size() >= 7
	var turns: int = int(row[5]) if slide else 0
	var extra: PackedStringArray = (h[10] if slide and h.size() > 10 else (h[5] if not slide and h.size() > 5 else "")).split(":")
	var bits: PackedStringArray = h[8].split("|") if slide and h.size() > 8 else PackedStringArray()
	var sets: PackedStringArray = h[9].split("|") if slide and h.size() > 9 else PackedStringArray()
	var out: Array = []
	for e in range(turns + 1):
		var ms: float = float(row[0]) if not slide else lerpf(float(row[0]), float(row[4]), float(e) / float(turns))
		var point: PackedStringArray = timing[0]
		for t in timing:
			if float(t[0]) <= ms + 2.0 and t.size() > 5:
				point = t
		var of: PackedStringArray = sets[e].split(":") if e < sets.size() else extra
		var mine: int = int(of[0]) if of.size() > 1 else 0
		var more: int = int(of[1]) if of.size() > 1 else 0
		if mine < 1 or mine > 3:
			mine = int(point[3]) if int(point[3]) in [1, 2, 3] else base
		if more < 1 or more > 3:
			more = mine
		var idx: int = int(extra[2]) if extra.size() > 2 and int(extra[2]) > 0 else int(point[4])
		var loud: int = int(extra[3]) if extra.size() > 3 and int(extra[3]) > 0 else int(point[5])
		var end: String = "!" if idx <= 0 else ("" if idx == 1 else str(idx))
		var what: int = int(bits[e]) if e < bits.size() else int(h[4])
		var one: Array = [clampi(loud, 1, 100), SETS[mine - 1] + "-hitnormal" + end]
		for k in [[2, "whistle"], [4, "finish"], [8, "clap"]]:
			if what & int(k[0]):
				one.append(SETS[more - 1] + "-hit" + str(k[1]) + end)
		out.append(one)
	return out

# Real runs of jumps, half a beat apart, from a strong beat.
static func _keep_run(jumps: Array, run: Array, start: float, beat: float) -> void:
	if run.is_empty():
		return
	var from: int = posmod(roundi((float(run[0][0]) - start) / beat * 2.0), 2)
	if run.size() - from < 3:
		return
	var flat: Array = []
	var slides: Dictionary = {}
	for i in range(from, run.size()):
		flat.append(run[i][1])
		flat.append(run[i][2])
		if not run[i][3].is_empty():
			slides[i - from] = run[i][3]
	jumps.append([run[from][0], flat] if slides.is_empty() else [run[from][0], flat, slides])
