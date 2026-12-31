class_name MapSelect
extends RefCounted

# The choice of the map of Mapperatorinator, in the spirit of the song select of osu!lazer (owner): slanted cards on the right,
# what the map is on the left, its picture behind, and its drop playing.
# Every picture and every number comes from the file of the map.

const Fault = preload("res://scripts/cheats/maps/sys_404_select.gd")
const PINK: String = "#ff66ab"
const CARD_H: float = 36.0
const MID_Y: float = 122.0
const LEFT: float = 206.0
const LEAN: float = 7.0 # how much the cards lean
const BACK := Rect2(-28.0, 236.0, 78.0, 20.0)
# Why: replaces the obsolete "+ AJOUTER" button (pack must already be up to date before launch)
# with the optional Mapperatorinator run save token strictly in the exact same UI slot.
const SAVE_TOKEN := Rect2(62.0, 236.0, 96.0, 20.0)
const RANDOM := Rect2(166.0, 236.0, 82.0, 20.0)
const FACE := Vector2(-14.0, 11.0)
const PLAY := Rect2(330.0, 226.0, 98.0, 30.0)

var open: bool = false
var final_key := ""
var final_only := false
var final_ready := false
var calm := false
# Save-token button state synchronized by main.gd: "save" | "saved" | "load" | "none".
var token_mode: String = "none"
var token_count: int = 0

func on_final() -> bool:
	return not maps.is_empty() and maps[at] == final_key

# Intentional (owner, 2026-12-27): after ANY RELAX part, back here and another map is compulsory.
var continuing := false
var done: String = "" # empty after a loss, even when continuing the same run
var played: Array[String] = [] # all maps finished in this fight (locked while unplayed maps remain)
var maps: Array[String] = []
var at: int = 0
var roll: float = 0.0 # where the list really is, it follows "at"
var age: float = 0.0
# Intentional (owner): nothing pops, and the picture of the map is never alone on the screen. While the card of the boss leaves, the
# menu already comes in over it, and the picture rises slowly behind both. PLAY is last. It leaves the same way.
const CARD_OUT: float = 1.7 # beats
var from_card: bool = false # in a run, over the card of the boss
var pace: float = 0.3 # one beat of the song
var leaving: float = -1.0
var leave_len: float = 0.5
var veil: float = 0.0 # its picture fades away over what comes next
var _after: Callable
var _was: String = "" # the picture before this one
var since: float = 0.0 # since this map was chosen
var hot: String = ""
var _art: Dictionary = {}
var floors: Dictionary = {}

func show(allow_final := false, only_final := false) -> void:
	final_only = only_final
	final_ready = allow_final
	open = true
	age = 0.0
	leaving = -1.0
	veil = 0.0
	from_card = false
	pace = clampf(float(MapPack.info()["beat"]), 0.25, 0.36)
	_was = ""
	continuing = only_final
	done = ""
	played.clear()
	hot = ""
	refresh()
	roll = float(at)

func show_next(just_done: String, history: Array[String] = []) -> void:
	show()
	continuing = true
	done = just_done
	played.assign(history)
	if not done.is_empty() and not played.has(done):
		played.append(done)
	# Once the pool is exhausted only the latest clear stays locked.
	if maps.all(func(key: String) -> bool: return is_locked(key)):
		played.clear()
		if not done.is_empty():
			played.append(done)
	refresh()
	if done.is_empty() and maps.size() > 1 and maps[at] == MapPack.current:
		for i in maps.size():
			if i != at and not is_locked(maps[i]):
				at = i
				break
	roll = float(at)

func is_locked(key: String) -> bool:
	return not final_ready if key == final_key else final_only or played.has(key)

# Its picture hides everything: only then may the arena behind change.
func covers() -> bool:
	return done.is_empty() or age > pace * 2.0

func hide() -> void:
	open = false
	continuing = false
	done = ""
	played.clear()
	leaving = -1.0
	veil = 0.0

# Everything goes out, then "after" is called.
func leave(after: Callable, long: float = 0.5) -> void:
	if leaving < 0.0:
		leaving = 0.0
		leave_len = long
		_after = after
		hot = ""

# The pictures are ready before the screen opens.
func warm(refresh_art := false) -> void:
	if refresh_art:
		_art.clear()
		floors.clear()
	for key in MapPack.playable_list():
		_tex(key)
		if not floors.has(key):
			floors[key] = MapPack.floor_art(key)

static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

# How far a piece has come in, from 0 to 1. "start" and "long" are in beats.
func _in(start: float, long: float = 1.1) -> float:
	var u: float = _out(clampf((age / pace - start) / long, 0.0, 1.0))
	if leaving >= 0.0:
		u *= 1.0 - _ease(clampf(leaving / leave_len, 0.0, 1.0))
	return u

func refresh() -> void:
	maps = MapPack.playable_list()
	final_key = MapPack.final_boss_key()
	if not final_key.is_empty():
		maps.append(final_key)
	at = maps.size() - 1 if final_only and not final_key.is_empty() else maxi(0, maps.find(MapPack.current))
	if not final_only and maps.size() > 1 and is_locked(maps[at]):
		for i in range(maps.size()):
			if not is_locked(maps[i]):
				at = i
				break
	since = 0.0

func step(dt: float) -> void:
	age += dt
	since += dt
	roll = lerpf(roll, float(at), 1.0 - exp(-dt * 14.0))
	if leaving >= 0.0:
		leaving += dt
		if leaving >= leave_len:
			var after: Callable = _after
			after.call()
			veil = 1.0

func move(by: int) -> bool:
	var to: int = clampi(at + by, 0, maps.size() - 1)
	var step_dir: int = signi(by)
	while step_dir != 0 and to != at and is_locked(maps[to]) and maps[to] != final_key:
		var nxt: int = clampi(to + step_dir, 0, maps.size() - 1)
		if nxt == to:
			break
		to = nxt
	if to == at or (is_locked(maps[to]) and maps[to] != final_key):
		return false
	_was = maps[at]
	at = to
	since = 0.0
	return true

func _card_box(i: int) -> Rect2:
	var d: float = float(i) - roll
	var x: float = LEFT + minf(absf(d), 4.0) * 9.0 + 14.0 * minf(1.0, absf(d))
	return Rect2(x + (1.0 - _in(0.5 + 0.3 * minf(4.0, absf(d)))) * 260.0, MID_Y - CARD_H * 0.5 + d * (CARD_H + 5.0), 440.0 - x, CARD_H)

static func _out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)

func zone(gx: float, gy: float) -> String:
	if leaving >= 0.0:
		return ""
	if not final_key.is_empty() and Fault.PIN.has_point(Vector2(gx, gy)):
		return "pin"
	if PLAY.has_point(Vector2(gx, gy)):
		return "play"
	for b in [[BACK, "back"], [SAVE_TOKEN, "save_token"], [RANDOM, "random"]]:
		if not final_only and b[0].has_point(Vector2(gx, gy)) and (not continuing or b[1] == "save_token"):
			return b[1]
	if gy > 24.0 and gy < 226.0:
		for i in range(maps.size()):
			if _card_box(i).has_point(Vector2(gx, gy)):
				return "map%d" % i
	return ""

func _tex(key: String) -> Texture2D:
	if not _art.has(key):
		_art[key] = MapPack.art(key)
	return _art[key]

static func _lean(g: Canvas2D, x: float, y: float, w: float, h: float, c: Variant, lean: float = LEAN) -> void:
	g.set_fill(c)
	g.begin_path()
	g.move_to(x + lean, y)
	g.line_to(x + w + lean, y)
	g.line_to(x + w, y + h)
	g.line_to(x, y + h)
	g.fill()

static func _cut(gfx: ArcadeGfx, t: String, w: float, s: float = 1.0) -> String:
	t = t.to_upper()
	if gfx.raw_text_width(t, s) <= w:
		return t
	while t.length() > 1 and gfx.raw_text_width(t + "...", s) > w:
		t = t.left(-1)
	return t.strip_edges() + "..."

# The picture of the map, darker once the rest is there. "seen" fades the whole of it.
func draw_picture(g: Canvas2D, gfx: ArcadeGfx, seen: float, under: float = -1.0) -> void:
	if maps.is_empty():
		return
	g.global_alpha = maxf(seen, under)
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#0b0713")
	var fresh: float = _ease(clampf(since * 3.5, 0.0, 1.0)) if not _was.is_empty() else 1.0
	var z: float = 1.03 + 0.09 * (1.0 - _out(clampf(age / pace / 5.0, 0.0, 1.0)))
	g.image_smoothing = true
	for c in [[_was, 1.0], [maps[at], fresh]]: # the new one comes over the old one: the screen never goes dark
		var tex: Texture2D = _tex(c[0]) if not str(c[0]).is_empty() and c[0] != final_key else null
		if tex != null:
			g.global_alpha = seen * float(c[1])
			g.draw_image(tex, 200.0 - 228.0 * z, 128.0 - 128.0 * z, 456.0 * z, 256.0 * z)
	g.image_smoothing = false
	g.global_alpha = maxf(seen, under) * 0.5
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#0b0713")
	g.global_alpha = 1.0
	if on_final():
		Fault.background(gfx, g, age, seen, calm)

func _details(key: String) -> Dictionary:
	return MapPack.info(key)

func _position_label() -> String:
	return "%d/%d" % [route_rank(), maps.size()]

func route_rank() -> int:
	return maps.size() if final_only else mini(played.size() + 1, maps.size())

func draw(gfx: ArcadeGfx, g: Canvas2D, glow: float, card: Callable = Callable()) -> void:
	var x0: float = -ArcadeGfx.SIDE
	var wide: float = ArcadeGfx.WW
	draw_picture(g, gfx, _ease(clampf((age / pace - 0.5) / 2.3, 0.0, 1.0)) if from_card else _ease(clampf(age / pace / 2.0, 0.0, 1.0)), 1.0 if from_card else -1.0)
	if from_card and card.is_valid() and age < pace * CARD_OUT:
		card.call(_ease(clampf(age / pace / CARD_OUT, 0.0, 1.0)), FACE)
	if maps.is_empty():
		gfx.mid("AUCUNE MAP", 200.0, 120.0, "#ffffff", 2.0)
	else:
		_draw_map(gfx, g)
		_draw_list(gfx, g, glow)
	# top and bottom bars
	var top: float = -24.0 * (1.0 - _in(0.3))
	g.save()
	g.translateXY(0.0, top)
	g.global_alpha = 0.92
	gfx.rect(x0, 0.0, wide, 22.0, "#140d22")
	g.global_alpha = 1.0
	gfx.rect(x0, 22.0, wide, 1.0, PINK)
	gfx.draw_text("CHOIX DE LA MAP" if done.is_empty() else "MAP SUIVANTE", 0.0, 6.0, "#ffffff", 2.0)
	if not final_key.is_empty():
		Fault.pin(gfx, g, age, final_ready, hot == "pin", calm)
	gfx.right(_position_label(), 420.0, 8.0, PINK)
	g.restore()
	var landed: float = clampf((age / pace - CARD_OUT * 0.75) / (CARD_OUT * 0.25), 0.0, 1.0) # his face, where the card has thrown it
	if landed > 0.0:
		var face: Texture2D = gfx.get_img("mapper")
		if face != null:
			g.image_smoothing = true
			g.global_alpha = landed
			g.draw_image(face, FACE.x - 8.0, FACE.y - 8.0 + top, 16.0, 16.0)
			g.global_alpha = 1.0
			g.image_smoothing = false
	g.save()
	g.translateXY(0.0, 24.0 * (1.0 - _in(0.3)))
	g.global_alpha = 0.92
	gfx.rect(x0, 236.0, wide, 20.0, "#140d22")
	g.global_alpha = 1.0
	if not continuing: # else there is no way back
		_button(gfx, g, BACK, "RETOUR", "#c2185b" if hot != "back" else PINK, "back")
	if final_only:
		gfx.draw_text("19/19  //  SYS_404", -8.0, 244.0, "#ff4466")
	else:
		var tok_lbl: String
		var tok_col: String
		match token_mode:
			"save":
				tok_lbl = "JETON SAVE (%d)" % token_count
				tok_col = "#0d6d7a" if hot != "save_token" else "#16a6ba"
			"saved":
				tok_lbl = "SAVE ACTIF"
				tok_col = "#1a4a38"
			"load":
				tok_lbl = "CHARGER SAVE"
				tok_col = "#8f5f10" if hot != "save_token" else "#c9891a"
			_:
				tok_lbl = "JETON SAVE (0)"
				tok_col = "#221a36"
		_button(gfx, g, SAVE_TOKEN, tok_lbl, tok_col, "save_token")
	if not continuing:
		_button(gfx, g, RANDOM, "HASARD", "#2b2142" if hot != "random" else "#4a3a70", "random")
	g.restore()
	g.save()
	g.translateXY(130.0 * (1.0 - _in(1.5, 1.0)), 0.0)
	if on_final():
		Fault.play(gfx, g, age, final_ready and age >= 0.40, hot == "play", calm)
		g.restore()
		return
	_lean(g, PLAY.position.x, PLAY.position.y, PLAY.size.x + 20.0, PLAY.size.y, "#ffffff" if hot == "play" else PINK, 9.0)
	gfx.mid("JOUER", 384.0, PLAY.position.y + 10.0, "#0b0713" if hot == "play" else "#ffffff", 2.0)
	g.restore()

func _button(gfx: ArcadeGfx, g: Canvas2D, b: Rect2, t: String, c: String, _z: String) -> void:
	_lean(g, b.position.x, b.position.y, b.size.x, b.size.y, c, 5.0)
	gfx.mid(t, b.get_center().x + 3.0, b.position.y + 7.0, "#ffffff")

func _draw_map(gfx: ArcadeGfx, g: Canvas2D) -> void:
	if on_final():
		Fault.details(gfx, g, age, final_ready, calm)
		return
	var m: Dictionary = _details(maps[at])
	var shade: float = _in(0.5, 1.5)
	for i in range(8): # darker under the text
		g.global_alpha = 0.16 * shade
		gfx.rect(-ArcadeGfx.SIDE, 0.0, 250.0 - float(i) * 22.0, ArcadeGfx.H, "#0b0713")
	var u: float = _out(clampf(since * 5.0, 0.0, 1.0))
	var x: float = -20.0
	g.save()
	g.translateXY(-250.0 * (1.0 - _in(0.6)), 0.0)
	g.global_alpha = 0.85
	_lean(g, x - 30.0, 36.0, 232.0, 82.0, "#1c1330", 12.0)
	g.global_alpha = 1.0
	_lean(g, x - 30.0, 36.0, 4.0 + 18.0, 82.0, PINK, 12.0)
	g.global_alpha = u
	var tx: float = x + 14.0
	var title: String = str(m["title"]).to_upper()
	var big: float = 2.0 if gfx.raw_text_width(title, 2.0) < 172.0 else 1.0
	gfx.draw_raw_text(_cut(gfx, title, 172.0, big), tx, 44.0 if big > 1.0 else 48.0, "#ffffff", big)
	gfx.draw_raw_text(_cut(gfx, str(m["artist"]), 172.0), tx - 1.0, 63.0, "#d8c8f0")
	var dw: float = minf(150.0, gfx.raw_text_width(str(m["diff"]).to_upper()) + 12.0)
	_lean(g, tx - 3.0, 76.0, dw, 13.0, "#8f5bff", 3.0)
	gfx.draw_raw_text(_cut(gfx, str(m["diff"]), 140.0), tx + 4.0, 79.0, "#ffffff")
	gfx.draw_raw_text((gfx.tr_str("MAP PAR") + " " + str(m["mapper"])).to_upper(), tx - 4.0, 96.0, PINK)
	g.restore()
	# figures
	g.save()
	g.translateXY(-250.0 * (1.0 - _in(0.9)), 0.0)
	g.global_alpha = 0.85
	_lean(g, x - 30.0, 124.0, 222.0, 84.0, "#1c1330", 12.0)
	g.global_alpha = u
	var len_s: int = roundi(float(m["end"]))
	for c in [[0.0, "BPM", "%d" % roundi(float(m["bpm"]))], [58.0, "NOTES", "%d" % int(m["count"])], [122.0, "DUREE", "%d:%02d" % [len_s / 60, len_s % 60]]]:
		gfx.draw_text(c[1], x + 12.0 + float(c[0]), 130.0, "#9b8cc0")
		gfx.draw_text(c[2], x + 11.0 + float(c[0]), 140.0, "#ffffff", 2.0)
	var row: int = 0
	for c in [["TAILLE DES CERCLES", "cs"], ["VITESSE D'APPROCHE", "ar"], ["PRECISION", "od"]]:
		var y: float = 163.0 + float(row) * 14.0
		var v: float = float(m[c[1]])
		gfx.draw_text(c[0], x + 8.0 - float(row), y, "#c9bce6")
		gfx.rect(x + 98.0, y + 2.0, 66.0, 3.0, "#38295a")
		gfx.rect(x + 98.0, y + 2.0, 66.0 * clampf(v / 10.0, 0.0, 1.0) * u * _in(1.4, 1.4), 3.0, PINK if c[1] != "ar" else "#66ccff")
		gfx.draw_text(("%.1f" % v).trim_suffix(".0"), x + 169.0, y, "#ffffff")
		row += 1
	g.global_alpha = 1.0
	g.restore()

func _draw_list(gfx: ArcadeGfx, g: Canvas2D, glow: float) -> void:
	for i in range(maps.size()):
		var b: Rect2 = _card_box(i)
		if b.end.y < 20.0 or b.position.y > 238.0:
			continue
		var on: bool = i == at
		if maps[i] == final_key:
			Fault.card(gfx, g, b, age, final_ready, on or hot == "map%d" % i, calm)
			continue
		var m: Dictionary = _details(maps[i])
		var x: float = b.position.x
		var y: float = b.position.y
		if on: # it breathes slowly with the bass: on every beat, it blinked
			gfx.light(func() -> void:
				for e in [[6.0, 0.07], [3.0, 0.12]]:
					g.global_alpha = float(e[1]) * (1.0 + 0.5 * glow)
					_lean(g, x - float(e[0]), y - float(e[0]), b.size.x + 20.0, CARD_H + 2.0 * float(e[0]), PINK)
			)
			g.global_alpha = 1.0
			_lean(g, x - 1.5, y - 1.5, b.size.x + 20.0, CARD_H + 3.0, PINK)
		g.global_alpha = 1.0
		_lean(g, x, y, b.size.x + 20.0, CARD_H, "#3a2260" if on else ("#2c2048" if hot == "map%d" % i else "#1d1533"))
		var tex: Texture2D = _tex(maps[i])
		if tex != null:
			g.image_smoothing = true
			g.global_alpha = 1.0 if on else 0.6
			var h0: float = float(tex.get_height()) / 18.0
			var w1: float = float(tex.get_height()) * 50.0 / CARD_H
			var w0: float = (float(tex.get_width()) - w1) * 0.5
			for k in range(18): # cut in thin rows, so that it leans like the card
				g.draw_image_region(tex, w0, float(k) * h0, w1, h0, x + 4.0 + LEAN * (1.0 - float(k) / 17.0), y + float(k) * 2.0, 50.0, 2.0)
			g.image_smoothing = false
		g.global_alpha = 1.0
		_lean(g, x, y, 4.0, CARD_H, PINK if on else "#6a4fa0")
		var tx: float = x + 62.0
		var w: float = 424.0 - tx
		gfx.draw_raw_text(_cut(gfx, str(m["title"]), w), tx + 3.0, y + 5.0, "#ffffff")
		gfx.draw_raw_text(_cut(gfx, str(m["artist"]), w), tx + 1.0, y + 15.0, "#b8a8dc")
		gfx.draw_raw_text(_cut(gfx, str(m["diff"]), w), tx - 1.0, y + 25.0, "#ffd36b" if on else "#8d7cb8")
		if is_locked(maps[i]):
			g.global_alpha = 0.72
			_lean(g, x, y, b.size.x + 20.0, CARD_H, "#0b0713")
			g.global_alpha = 1.0
			gfx.mid("FINIE", (x + 430.0) * 0.5, y + 11.0, PINK, 2.0)
