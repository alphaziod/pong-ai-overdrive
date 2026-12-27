class_name PongArenaRenderer
extends Node2D

# Direct port of the drawing code from reference-2:
# - Menu: pong-pour-un-ami/edition.js:14-35
# - Pong & Juice: maquette-arcade/arcade.js:126-156, 367-382
# - Overdrive & OpenAI cheats: maquette-arcade/overdrive.js:158-165, 265-315
# Uses Canvas2D + ArcadeGfx + Barres + Salles + EclatPipeline (no invented visuals).

var game
var fight: OverdriveFight
var canvas: Canvas2D
var main_canvas: Canvas2D
var hud_canvas: Canvas2D
var pure_canvas: Canvas2D
var gfx: ArcadeGfx
var main_gfx: ArcadeGfx
var hud_gfx: ArcadeGfx
var barres: Barres
var salles: Salles

var now: float = 0.0
var fx_rng := PongRNG.new(771)

# Interpolation state (Fix 2 - preserved untouched).
var interp_alpha: float = 1.0
var prev_balls: Dictionary = {}
var prev_me: float = 146.0
var prev_them: float = 146.0
var has_prev: bool = false
var prev_trio_active: bool = false
var prev_trio_t: float = 0.0

# Menu & Pause UI state (edition.js & arcade.js:534-547).
var menu_stars: Array[Array] = []
var menu_hot: String = ""
var menu_level: int = 4
var menu_top_level: int = 4
var menu_coins: int = 0
var menu_wins: int = 0
var menu_total_wins: int = Trophies.ACH.size()
var menu_seen_overdrive: bool = true
var menu_won_overdrive: bool = false
var menu_pro_won: bool = false
var menu_been: bool = false
var show_no_chat: bool = false # the box OVERDRIVE of PRESENTATION: straight to the scene
var menu_show_modal: bool = false

# Intentional (owner, 2026-12-26): in the debug app only, PRESENTATION has its button under the tokens, left of the title. One click, one boss, and it plays:
# the chat, then the OVERDRIVE scene, then that boss.
const SHOW_BOX := Rect2(12.0, 23.0, 106.0, 56.0)

const GET_BOX := Rect2(12.0, 23.0, 106.0, 30.0)

func show_boxes() -> Dictionary:
	var out: Dictionary = {}
	for i in range(ArcadeGfx.AIS.size()):
		out["show-" + str(ArcadeGfx.AIS[i]["id"])] = ArcadeGfx.cell(i % 6, 6, 58.0 + float(i / 6) * 40.0, 36.0, 1, 4.0, 20.0, 380.0)
	out["no-chat"] = ArcadeGfx.cell(4, 6, 178.0, 36.0, 2, 4.0, 20.0, 380.0) # the two free places after the 22 bosses
	return out
var menu_map_modal: bool = false # how to bring the map of Mapperatorinator
var menu_info_modal: bool = false
var menu_name_modal: bool = false
var menu_name_draft: String = ""
var menu_name_first: bool = false # first start: no way out without a name
const MAP_GET := Rect2(72.0, 154.0, 126.0, 20.0)
const MAP_PICK := Rect2(202.0, 154.0, 126.0, 20.0)
const NAME_OK := Rect2(110.0, 126.0, 180.0, 24.0)
const NAME_LANG := Rect2(110.0, 176.0, 180.0, 16.0)

# Every box of the main menu, on three equal columns. The drawing and the clicks both read it.
func menu_boxes() -> Dictionary:
	var out: Dictionary = {"wins": ArcadeGfx.cell(2, 3, 4.0, 13.0), "play": ArcadeGfx.cell(0, 1, 170.0, 20.0)}
	for i in range(ArcadeGfx.LEVELS.size()):
		out["level%d" % i] = ArcadeGfx.cell(i, 5, 90.0, 14.0, 1, 2.0, 16.0, 384.0)
	# Intentional (owner, 2026-12-26): in the normal game, whoever has beaten level 5 can TEST Mapperatorinator for free, and gets his maps from here.
	# Not in the debug app, where PRESENTATION does it for any boss.
	var debug: bool = game != null and game.debug_mode
	var tests: bool = not debug and (menu_seen_overdrive or menu_won_overdrive or menu_been)
	if menu_won_overdrive:
		out["over"] = ArcadeGfx.cell(0, 3 if tests else 2, 194.0, 15.0)
		out["pro"] = ArcadeGfx.cell(1, 3 if tests else 2, 194.0, 15.0)
	elif menu_seen_overdrive or not menu_been:
		out["over" if menu_seen_overdrive else "locked"] = ArcadeGfx.cell(0, 3, 194.0, 15.0, 2 if tests else 3)
	if debug:
		out["show"] = SHOW_BOX
	if tests:
		out["test"] = ArcadeGfx.cell(2, 3, 194.0, 15.0)
		out["getmap"] = GET_BOX
	var row: Array[String] = ["shop", "album", "settings"]
	for i in range(3):
		out[row[i]] = ArcadeGfx.cell(i, 3, 213.0, 15.0)
	out["auto"] = ArcadeGfx.cell(1, 3, 232.0, 13.0) # the last line of the menu (owner, 2026-12-26)
	if game != null and game.updater != null and game.updater.visible():
		out["update"] = Rect2(137.0, 2.0, 126.0, 17.0) if game.updater.has_update() else ArcadeGfx.cell(1, 3, 4.0, 13.0)
	return out
var player_name: String = "USER"
var pause_open: bool = false
var pause_at: int = 0
var pause_count: float = 0.0
var pause_items: Array[String] = []
var volume_note_t: float = 0.0
var volume_note_text: String = ""

# Juice state matching J in arcade.js:126 and Sparks in arcade.js:70.
var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var cracks: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var lit_floor: bool = false # the arena is the lit floor of EclatPipeline, not a painted room
var backdrop: String = "" # the same light behind the menu ("menu"), the shop, the settings and the chat ("mur")
var lamp: Vector2 = Vector2(200.0, 120.0) # the mouse
var floor_hits: Array[Vector4] = [] # x, y, age, power
var _path: Array[Vector3] = [] # where the first ball was: x, y, moment
var told: String = "" # the hint of a cheat, for this frame
var told_col: String = "#ffffff"
var pop_words: Array[Dictionary] = []
var j_punch: float = 0.0
var j_tilt: float = 0.0
var j_flash: float = 0.0
var j_col: String = "#ffffff"
var j_glitch: float = 0.0
var j_frame: float = 0.0
var j_calm: float = 0.0
# arcade.js J.stop and J.slow: the game freezes on a hard hit, then slows down on a big moment.
var j_stop: float = 0.0
var j_slow: float = 0.0
var _blasts: Array = []
var _laugh_due: bool = false
var j_beat: float = 0.0
var j_glow: float = 0.0 # the bass, slowed down: the light of the menu and of the shop breathes with it
var crash_tex: Texture2D = null
var crash_from := Vector2(200.0, 146.0)
var show_mute_prompt: bool = false

func _init() -> void:
	for _i in range(90):
		menu_stars.append([fx_rng.next() * ArcadeGfx.W, fx_rng.next() * ArcadeGfx.H, 1 + fx_rng.next_int(3)])

# Intentional (owner): the cursor of his skin keeps its own colours, so it is drawn over the light effects.
# Under a menu, or when a trick hides the picture, it goes back under them.
func skin_canvas() -> Canvas2D:
	var p: EclatPipeline = game.eclat if game != null else null
	if pure_canvas == null or p == null or pause_open or game.settings.open or game.shop.open or p.night_rect.visible or p.pixelate_rect.visible or p.phone_rect.visible or p.glitch_rect.visible:
		return canvas
	return pure_canvas

func attach_canvas(c: Canvas2D, hud_c: Canvas2D = null) -> void:
	main_canvas = c
	hud_canvas = hud_c if hud_c != null else c
	canvas = main_canvas
	main_gfx = ArcadeGfx.new(main_canvas)
	hud_gfx = ArcadeGfx.new(hud_canvas) if hud_canvas != main_canvas else main_gfx
	gfx = main_gfx
	barres = Barres.new(gfx)
	salles = Salles.new(gfx)

func reset_interpolation() -> void:
	prev_balls.clear()
	has_prev = false
	prev_trio_active = false
	prev_trio_t = 0.0
	interp_alpha = 1.0
	if fight != null:
		prev_me = fight.me
		prev_them = fight.them

func clear_juice() -> void:
	particles.clear()
	rings.clear()
	cracks.clear()
	bits.clear()
	pop_words.clear()
	j_punch = 0.0
	j_tilt = 0.0
	j_flash = 0.0
	j_glitch = 0.0
	j_frame = 0.0
	j_calm = 0.0
	j_stop = 0.0
	j_slow = 0.0
	_blasts.clear()

func snapshot_before_step() -> void:
	if fight == null:
		return
	prev_balls.clear()
	for ball in fight.balls:
		prev_balls[ball.get_instance_id()] = Vector2(ball.x, ball.y)
	prev_me = fight.me
	prev_them = fight.them
	has_prev = true
	prev_trio_active = fight.trio.active()
	prev_trio_t = float(fight.trio.current["t"]) if prev_trio_active else 0.0

# From the match to the picture. Decision (owner, 2026-12-26): the paddles stand at the edges of the screen, nothing empty
# behind them. The match keeps its 400 units (same times, same difficulty), the picture is wider.
# Claude's REFACTO also turns the arena by a quarter.
const WIDE: float = 1.18
var _in_field: bool = false # between field_on and field_off the canvas itself is widened

func field_on() -> void:
	if fight.turned > 0.0 or _in_field:
		return
	_in_field = true
	canvas.save()
	canvas.widen(200.0, WIDE)

func field_off() -> void:
	if not _in_field:
		return
	_in_field = false
	canvas.restore()

static func wide_x(x: float) -> float:
	return 200.0 + (x - 200.0) * WIDE

func at(x: float, y: float) -> Vector2:
	if fight == null or fight.turned <= 0.0:
		return Vector2(x if _in_field else wide_x(x), y)
	var t: float = smoothstep(0.0, 1.0, fight.turned)
	var d := Vector2((x - 200.0) * lerpf(WIDE, OverdriveFight.TURN_LOW, t), (y - 146.0) * lerpf(1.0, OverdriveFight.TURN_WIDE, t))
	return Vector2(200.0, lerpf(146.0, 128.0, t)) + d.rotated(-PI * 0.5 * t)

func ball_draw_pos(ball: PongBall) -> Vector2:
	var p: Vector2 = _ball_pos(ball)
	return at(p.x, p.y)

func _ball_pos(ball: PongBall) -> Vector2:
	var curr := Vector2(ball.x, ball.y)
	var id: int = ball.get_instance_id()
	if not prev_balls.has(id):
		return curr
	var prev: Vector2 = prev_balls[id]
	if prev.distance_to(curr) > 16.0:
		return curr
	return prev.lerp(curr, interp_alpha)

func fake_draw_pos(fake: Dictionary) -> Vector2:
	var curr := Vector2(float(fake["x"]), float(fake["y"]))
	if not fake.has("px"):
		return at(curr.x, curr.y)
	var prev := Vector2(float(fake["px"]), float(fake["py"]))
	if prev.distance_to(curr) <= 16.0:
		curr = prev.lerp(curr, interp_alpha)
	return at(curr.x, curr.y)

func player_draw_y() -> float:
	if not fight.auto or not has_prev or absf(fight.me - prev_me) > 12.0:
		return fight.me
	return lerpf(prev_me, fight.me, interp_alpha)

func boss_draw_y() -> float:
	if not has_prev or absf(fight.them - prev_them) > 12.0:
		return fight.them
	return lerpf(prev_them, fight.them, interp_alpha)

func _is_rallying() -> bool:
	return game != null and game.state == "fight" and fight != null and not fight.over and not fight.falling and fight.pause_left <= 0.0

# arcade.js:70-75 (Sparks.add)
func burst(x: float, y: float, color: Variant, amount: int = 10, vel: float = 70.0) -> void:
	var col: String = color if color is String else "#" + (color as Color).to_html(false)
	for _i in range(amount):
		var a: float = fx_rng.next() * 6.28
		var s: float = vel * (0.3 + fx_rng.next())
		particles.append({"x": x, "y": y, "c": col, "vx": cos(a) * s, "vy": sin(a) * s, "t": 0.25 + fx_rng.next() * 0.45})

# arcade.js:132 (debris)
func add_debris(x: float, y: float, col: String, n: int) -> void:
	for i in range(n):
		if bits.size() >= 420:
			break
		var a: float = fx_rng.next() * 6.283
		var v: float = 60.0 + fx_rng.next() * 260.0
		bits.append({"c": col if i % 4 != 0 else "#ffffff", "z": 1 + fx_rng.next_int(4), "x": x, "y": y, "vx": cos(a) * v, "vy": sin(a) * v - 60.0, "t": 0.4 + fx_rng.next() * 0.7})

# arcade.js:134 (crack)
func add_crack(x: float, y: float, col: String, p: int) -> void:
	var segs: Array = []
	var n: int = 5 + p
	for i in range(n):
		var a: float = float(i) / float(n) * 6.283 + fx_rng.next() * 0.6
		var cx: float = x
		var cy: float = y
		var m: int = 3 + fx_rng.next_int(3)
		for _k in range(m):
			var d: float = 6.0 + fx_rng.next() * (6.0 + float(p) * 4.0)
			var u: float = cx + cos(a) * d
			var v: float = cy + sin(a) * d
			segs.append([cx, cy, u, v])
			cx = u
			cy = v
			a += (fx_rng.next() - 0.5) * 1.3
	cracks.append({"L": segs, "c": col, "t": 1.6})
	if cracks.size() > 5:
		cracks.pop_front()

# arcade.js:135 (word)
func add_word(t: String, col: String = "#d6f8ff", s: float = 3.0, y: float = 78.0) -> void:
	pop_words = pop_words.filter(func(w: Dictionary) -> bool: return absf(float(w["y"]) - y) > 12.0)
	pop_words.append({"t": t, "c": col, "s": s, "y": y, "a": 0.0})

# The floor keeps the last six hits: it ripples, cracks or glows there.
func floor_hit(x: float, y: float, power: float) -> void:
	floor_hits.append(Vector4(x, y, 0.0, power))
	if floor_hits.size() > 6:
		floor_hits.pop_front()

# arcade.js:128-130 (bang)
func bang(x: float, y: float, col: String, p: int = 1) -> void:
	floor_hit(x, y, clampf(float(p) * 0.28, 0.0, 1.0))
	rings.append({"x": x, "y": y, "c": col, "r": 2.0, "max": 14.0 + float(p) * 15.0, "t": 1.0})
	if p > 2:
		rings.append({"x": x, "y": y, "c": "#ffffff", "r": 0.0, "max": 24.0 + float(p) * 26.0, "t": 1.0})
	j_punch = maxf(j_punch, float(p) * 0.26)
	j_tilt = (-1.0 if fx_rng.next() < 0.5 else 1.0) * float(p) * 0.25
	if fight != null:
		fight.shake = maxf(fight.shake, float(p) * 0.09)
	if p > 1:
		j_stop = maxf(j_stop, float(p) * (0.03 if p > 2 else 0.022))
	if p > 2:
		j_glitch = maxf(j_glitch, float(p) * 0.07)
		add_debris(x, y, col, p * 5)
		j_flash = minf(0.18, float(p) * 0.042)
		j_col = col
	if p > 3:
		add_crack(x, y, col, p)
		if j_calm <= 0.0:
			j_frame = 0.05
			j_calm = 0.4
	burst(x, y, col, p * 14, 70.0 + float(p) * 40.0)
	if p > 1:
		burst(x, y, "#ffffff", p * 4, 60.0 + float(p) * 45.0)

# How much of the frame the game really plays (arcade.js main loop). Mapper and Suno follow the song: never slowed.
func game_delta(delta: float) -> float:
	if fight.on_beat():
		j_stop = 0.0
		j_slow = 0.0
	if j_stop > 0.0:
		j_stop -= delta
		return 0.0
	if j_slow > 0.0:
		j_slow -= delta
		return delta * 0.3
	return delta

# overdrive.js: explosions during the pause after a K.O. or a revival. Returns the noises to play.
func run_blasts() -> Array[String]:
	var noises: Array[String] = []
	while not _blasts.is_empty() and float(_blasts[0]) > fight.pause_left:
		_blasts.pop_front()
		var cols: Array = [CheatRegistry.ai_info(fight.ai_id)["col"], ArcadeGfx.P["red"], ArcadeGfx.P["sun"]]
		bang(300.0 + float(fx_rng.next_int(90)), 50.0 + float(fx_rng.next_int(180)), str(cols[fx_rng.next_int(3)]), 3)
		noises.append("boom")
	if _laugh_due and fight.rising and fight.pause_left <= 1.7:
		_laugh_due = false
		bang(200.0, 120.0, ArcadeGfx.P["red"], 5)
		j_glitch = 1.2
		noises.append_array(["laugh", "crush"])
	return noises

# arcade.js:144-147 (juiceRun) + Sparks.run + Menu star scroll
func step_visuals(dt: float) -> void:
	now += dt
	for st in menu_stars:
		st[0] = float(st[0]) - float(st[2]) * 9.0 * dt
		if float(st[0]) < 0.0:
			st[0] = ArcadeGfx.W
	var net: bool = _is_rallying()
	if fight != null and fight.boss:
		var sc: SunoCheat = fight.cheats.get("suno", null) as SunoCheat
		if sc != null and sc.has_daw():
			cracks.clear()
			j_glitch = minf(j_glitch, 0.08)
		var mc: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat
		if mc != null and mc.is_rx_active():
			cracks.clear()
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p["x"] = float(p["x"]) + float(p["vx"]) * dt
		p["y"] = float(p["y"]) + float(p["vy"]) * dt
		p["vy"] = float(p["vy"]) + 120.0 * dt
		p["t"] = float(p["t"]) - dt * (1.2 if net else 1.0)
		if float(p["t"]) <= 0.0:
			particles.remove_at(i)
	for i in range(floor_hits.size()):
		floor_hits[i].z += dt
	j_punch *= pow(0.0005, dt)
	j_tilt *= pow(0.0005, dt)
	j_flash = maxf(0.0, j_flash - dt * 1.6)
	j_glitch = maxf(0.0, j_glitch - dt * (1.2 if net else 1.0))
	j_frame -= dt
	j_calm -= dt
	for i in range(cracks.size() - 1, -1, -1):
		cracks[i]["t"] = float(cracks[i]["t"]) - dt * (2.4 if net else 1.0)
		if float(cracks[i]["t"]) <= 0.0:
			cracks.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		var r: Dictionary = rings[i]
		r["r"] = float(r["r"]) + (float(r["max"]) - float(r["r"])) * minf(1.0, dt * 9.0)
		r["t"] = float(r["t"]) - dt * (3.0 if net else 2.4)
		if float(r["t"]) <= 0.0:
			rings.remove_at(i)
	for i in range(pop_words.size() - 1, -1, -1):
		pop_words[i]["a"] = float(pop_words[i]["a"]) + dt * (1.15 if net else 1.0)
		if float(pop_words[i]["a"]) >= 0.85:
			pop_words.remove_at(i)
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b["x"] = float(b["x"]) + float(b["vx"]) * dt
		b["y"] = float(b["y"]) + float(b["vy"]) * dt
		b["vy"] = float(b["vy"]) + 260.0 * dt
		b["t"] = float(b["t"]) - dt * (1.6 if net else 1.0)
		if float(b["t"]) <= 0.0:
			bits.remove_at(i)

func _process(dt: float) -> void:
	step_visuals(dt)
	if fight != null: # real time, also while a hit freezes the game (arcade.js frame)
		fight.shake = maxf(0.0, fight.shake - dt)

# arcade.js frame(): the whole cabinet takes the hits. x, y = push in game pixels, z = zoom, w = turn.
func box_move() -> Vector4:
	var boss: bool = fight != null and fight.boss
	var mc: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat if fight != null else null
	if mc != null and mc.is_rx_active(): # nothing moves under the cursor while aiming
		return Vector4(0.0, 0.0, 1.0, 0.0)
	var m: float = minf(1.0, (fight.shake if fight != null else 0.0) * 4.0) * (13.0 if boss else 10.0) / 4.43 # 4.43 CSS px per game pixel in full screen
	# Intentional (owner): the picture never moves with the bass on the menu, the shop and the pages. It made him sick.
	var zoom: float = j_beat * (0.013 if boss else 0.005) if backdrop.is_empty() and (game == null or game.save.fx_pulse) else 0.0
	var k: float = float(game.save.fx_shake) / 100.0 if game != null else 1.0
	return Vector4((randf() - 0.5) * m * k, (randf() - 0.5) * m * k, 1.0 + j_punch * 0.05 * k + zoom, deg_to_rad(j_tilt * 1.3) * k)

func event(ev: Dictionary) -> void:
	var kind: String = ev["kind"]
	var data: Dictionary = ev["data"]
	var x: float = float(data.get("x", 200.0))
	var y: float = float(data.get("y", 146.0))
	if fight != null and kind != "word":
		var seen: Vector2 = at(382.0 if kind == "phase" else x, y)
		x = seen.x
		y = seen.y
	match kind:
		"wall":
			burst(x, y, ArcadeGfx.N["vi"], 6, 50.0)
			floor_hit(x, y, 0.3)
		"paddle":
			var side: int = int(data.get("side", 0))
			var is_smash: bool = bool(data.get("smash", false))
			var col: String = ArcadeGfx.P["sun"] if (is_smash and side == 0) else (ArcadeGfx.P["ok"] if side == 0 else "#e8e8e8")
			bang(x, y, col, 4 if is_smash else 1)
			if is_smash:
				var chain: int = int(data.get("chain", 0))
				var bot_name: String = str(CheatRegistry.ai_info(fight.ai_id)["name"]) if fight != null else "BOT"
				var label: String = ("%s SMASH !" % bot_name) if side == 1 else (("SMASH X%d !" % chain) if chain > 1 else "SMASH !")
				add_word(label, "#e8e8e8" if side == 1 else ArcadeGfx.P["sun"], 3.0 if side == 1 else 4.0, 78.0)
				if side == 0 and fight != null:
					fight.gash = 0.35
			var rally: int = int(data.get("rally", 0))
			if rally > 0 and rally % 10 == 0:
				add_word("%d ECHANGES" % rally, ArcadeGfx.N["cy"], 3.0, 78.0)
		"goal":
			var side: int = int(data.get("side", 0))
			var dmg: int = int(data.get("damage", 1))
			if fight != null and not fight.boss:
				if side == 0:
					add_word(["POINT !", "ENCORE !", "TRIPLE !", "EN FEU !", "INARRETABLE"][clampi(fight.row - 1, 0, 4)], ArcadeGfx.P["ok"], 4.0 if fight.row > 2 else 3.0, 78.0)
			else:
				add_word("-%d PV" % dmg, ArcadeGfx.P["red"] if side == 1 else ArcadeGfx.P["ok"], minf(8.0, 4.0 + floor(float(dmg) / 6.0)), 96.0 if side == 1 else 66.0)
			if dmg > 11:
				j_glitch = maxf(j_glitch, 0.3)
			bang(clampf(x, 4.0 - ArcadeGfx.SIDE, 396.0 + ArcadeGfx.SIDE), y, "#e8e8e8" if side == 1 else ArcadeGfx.P["ok"], 4)
		"bonus":
			var bkind: String = str(data.get("kind", "fork"))
			var spec: Dictionary = ArcadeGfx.BONUS.get(bkind, ArcadeGfx.BONUS["fork"])
			bang(x, y, spec["c"], 3)
			add_word(spec["n"], spec["c"], 3.0, 78.0)
		"build_beat":
			var beat: int = int(data.get("beat", 0))
			if beat == 0:
				bang(crash_from.x, crash_from.y, ArcadeGfx.P["red"], 5)
				j_glitch = 1.0
			else:
				j_glitch = maxf(j_glitch, 0.35)
				bang(40.0 + float(fx_rng.next_int(320)), 40.0 + float(fx_rng.next_int(180)), [ArcadeGfx.N["cy"], ArcadeGfx.N["mg"], ArcadeGfx.P["red"]][beat % 3], 2)
			j_stop = 0.0
		"entrance":
			var step: int = int(data.get("beat", 0))
			var ai_col: String = str(CheatRegistry.ai_info(fight.ai_id)["col"])
			bang([312.0, 120.0, 90.0][step], [106.0, 112.0, 150.0][step], ai_col, [5, 2, 1][step] if fight.opening else [3, 2, 1][step])
			j_stop = 0.0
		"fury":
			j_glitch = maxf(j_glitch, 0.35)
			add_word("TRICHE X%d" % (1 << int(data.get("level", 1))), ArcadeGfx.P["red"], 4.0 + 0.5 * float(int(data.get("level", 1))), 100.0)
		"opened":
			bang(200.0, 146.0, ArcadeGfx.P["red"], 5)
			j_glitch = 0.7
			j_stop = 0.0
			crash_tex = null
			crash_from = Vector2(200.0, 146.0)
			add_word("OVERDRIVE", ArcadeGfx.P["red"], 7.0, 66.0)
		"drop":
			bang(200.0, 146.0, ArcadeGfx.P["red"], 5)
			j_glitch = 0.7
			var last_boss: bool = fight != null and fight.run_mode and fight.boss_round == fight.order_ids.size() - 1
			add_word("DERNIER BOSS" if last_boss and not fight.beta else "OVERDRIVE", ArcadeGfx.P["red"], 5.0 if last_boss else 7.0, 66.0)
		"phase":
			bang(x if fight.turned > 0.0 else 378.0, y, ArcadeGfx.P["red"], 5)
			j_glitch = 0.6
			j_slow = 0.5
			add_word("PHASE 2", ArcadeGfx.P["red"], 6.0, 66.0)
		"cheat_warning":
			j_glitch = 0.3
		"cheat_start":
			j_glitch = 0.45
		"aimbot":
			if fight != null:
				prev_them = fight.them
			bang(x, y, ArcadeGfx.P["red"], 3)
			add_word("AIMBOT", ArcadeGfx.P["red"], 5.0, 78.0)
		"trio_start":
			j_glitch = 0.35
			bang(376.0, fight.them if fight != null else 146.0, "#e8f0ee", 2)
		"trio_shot":
			bang(x, y, "#e8f0ee", 3)
		"revert":
			bang(180.0, 22.0, ArcadeGfx.P["red"], 4)
			add_word("GIT REVERT : +20 PV", ArcadeGfx.P["red"], 3.0, 96.0)
			j_glitch = 0.6
		"revive_pending":
			j_slow = 0.9
			_blasts = [3.3, 3.1, 2.9]
			_laugh_due = true
		"boss_ko":
			j_slow = 0.9
			_blasts = [2.65, 2.45, 2.3, 2.1, 1.85, 1.5]
			add_word("K.O. !", ArcadeGfx.P["red"], 7.0, 66.0)
		"level_unlocked":
			var opened: int = int(data.get("level", 1))
			add_word("NIVEAU %d DEBLOQUE !" % (opened + 1), str(ArcadeGfx.LEVELS[opened]["c"]), 3.0, 74.0)
		"retry", "revived":
			reset_interpolation()
			clear_juice()
			if kind == "revived":
				add_word("DEBOUT", ArcadeGfx.P["red"], 5.0, 78.0)
		"win":
			j_slow = 0.9
			add_word("K.O. !", ArcadeGfx.P["red"], 7.0, 66.0)
			bang(340.0, 120.0, ArcadeGfx.P["sun"], 5)
		"lose", "heart_lost":
			bang(40.0, 146.0, ArcadeGfx.P["red"], 5)
			j_slow = 1.6 if fight != null and fight.boss else 0.9
		"word":
			add_word(str(data.get("text", "")), str(data.get("col", "#ffffff")), float(data.get("z", 3.0)), float(data.get("y", 90.0)))
		"bang":
			bang(x, y, str(data.get("col", "#ffffff")), int(data.get("power", 1)))
		"glitch":
			j_glitch = maxf(j_glitch, float(data.get("amount", 0.2)))

# ---------- Menu: reference-2/pong-pour-un-ami/edition.js:14-35 ----------
func _draw_menu() -> void:
	var g: Canvas2D = canvas
	gfx.in_pong = false
	var menu_tex: Texture2D = gfx.layer("menu", func(painter: ArcadeGfx.LayerPainter) -> void:
		painter.put(0.0, 212.0, ArcadeGfx.W, 44.0, "#12082e", 1.0)
		for x in range(int(ArcadeGfx.W)):
			painter.put(float(x), 211.0, 1.0, 2.0, gfx.ramp(ArcadeGfx.RAINBOW, float(x) / ArcadeGfx.W), 1.0)
	, 0, 212)
	if backdrop.is_empty():
		gfx.back(menu_tex, false)
		gfx.windows("menu", now)

	if backdrop.is_empty():
		# Synthwave grid floor (edition.js:15)
		g.save()
		g.begin_path()
		g.rect_path(-ArcadeGfx.SIDE, 213.0, ArcadeGfx.WW, 43.0)
		g.clip()
		for i in range(9):
			var u: float = (float(i) + fposmod(now * 0.8, 1.0)) / 9.0
			gfx.rect(0.0, 213.0 + u * u * 43.0, ArcadeGfx.W, 1.0, "#5b2a8c")
		g.set_fill("#5b2a8c")
		for i in range(-16, 17):
			for y in range(213, 256):
				g.fill_rect(ArcadeGfx.px(200.0 + float(i) * (12.0 + float(y - 213) * 0.9)), float(y), 1.0, 1.0)
		g.restore()

		# Stars (edition.js:16)
		var star_cols: Array[String] = ["#26305f", ArcadeGfx.N["vi"], ArcadeGfx.N["cy"]]
		for st in menu_stars:
			if float(st[1]) < 140.0:
				var z: int = int(st[2])
				gfx.rect(float(st[0]), float(st[1]), 2.0 if z > 2 else 1.0, 1.0, star_cols[z - 1])
	else:
		for x in range(-28, 428, 4):
			gfx.rect(float(x), 211.0, 4.0, 1.0, gfx.ramp(ArcadeGfx.RAINBOW, clampf(float(x) / ArcadeGfx.W, 0.0, 1.0)))

	# Bouncing rainbow PONG (edition.js:17)
	var letters: String = "PONG"
	for i in range(4):
		var c: String = letters[i]
		var lx: float = 134.0 + float(i) * 34.0
		var ly: float = 21.0 + sin(now * 3.0 + float(i) * 0.6) * 2.0
		var q: String = gfx.ramp(ArcadeGfx.RAINBOW, float(i) / 3.0)
		gfx.light(func() -> void:
			g.global_alpha = 0.05
			for e in [6.0, 3.0]:
				gfx.rect(lx - e, ly - e, 28.0 + e * 2.0, 40.0 + e * 2.0, q)
		)
		g.global_alpha = 1.0
		gfx.draw_text(c, lx + 3.0, ly + 3.0, ArcadeGfx.P["dark"], 8.0)
		gfx.draw_text(c, lx - 1.0, ly, "#ffffff", 8.0)
		gfx.draw_text(c, lx + 1.0, ly + 1.0, q, 8.0)

	# Slanted stamp (edition.js:19)
	g.save()
	g.translateXY(328.0, 50.0)
	g.rotateRad(-0.22)
	g.global_alpha = 0.8
	var sc: String = "#ff6fbb"
	gfx.rect(-50.0, -18.0, 100.0, 36.0, sc)
	gfx.rect(-48.6, -16.6, 97.2, 33.2, "#140a26")
	gfx.rect(-46.6, -14.6, 93.2, 0.8, sc)
	gfx.rect(-46.6, 13.8, 93.2, 0.8, sc)
	gfx.mid("100%", 0.0, -11.0, sc, 1.0)
	gfx.mid("VIBE CODED", 0.0, -3.0, "#ffffff", 1.6)
	gfx.mid("CERTIFIED", 0.0, 7.0, sc, 1.0)
	g.restore()
	g.global_alpha = 1.0

	# AI OVERDRIVE subtitle (edition.js:20)
	var sub_x: float = 200.0 - gfx.text_width("AI OVERDRIVE", 3.0) * 0.5
	gfx.draw_text("AI OVERDRIVE", sub_x + 1.0, 67.0, "#5a0f2a", 3.0)
	gfx.draw_text("AI", sub_x, 66.0, ArcadeGfx.N["cy"], 3.0)
	gfx.draw_text("OVERDRIVE", sub_x + gfx.text_width("AI ", 3.0) + 3.0, 66.0, "#ffffff" if fposmod(now, 3.0) < 0.08 else "#ff4f7a", 3.0)

	# Preview arena box (edition.js:21-24)
	var field: Rect2 = ArcadeGfx.cell(0, 1, 86.0, 80.0)
	var bx: float = field.position.x
	var by: float = 86.0
	var bw: float = field.size.x
	var middle: float = roundf(field.get_center().x)
	var bh: float = 80.0
	var b_off: float = sin(now * 3.7) * 22.0
	var mid_y: float = by + 49.0
	var ai: Dictionary = ArcadeGfx.AIS[int(floor(now / 1.6)) % 20]
	gfx.light(func() -> void:
		g.global_alpha = 0.07
		for e in [7.0, 4.0, 2.0]:
			gfx.rect(bx - e, by - e, bw + e * 2.0, bh + e * 2.0, ArcadeGfx.P["ok"])
	)
	g.global_alpha = 1.0
	gfx.rect(bx, by, bw, bh, ArcadeGfx.P["ok"])
	gfx.rect(bx + 2.0, by + 2.0, bw - 4.0, bh - 4.0, "#0a0f26")
	for q in range(1, ceili(bw / 12.0)):
		gfx.rect(bx + float(q) * 12.0, by + 2.0, 1.0, bh - 4.0, "#10204a")
	for q in range(1, 7):
		gfx.rect(bx + 2.0, by + float(q) * 12.0, bw - 4.0, 1.0, "#10204a")
	var qy: float = 4.0
	while qy < bh - 6.0:
		gfx.rect(middle - 1.0, by + qy, 2.0, 5.0, ArcadeGfx.N["vi"])
		qy += 10.0
	var p_face: String = game.save.equipped_face if (game != null and game.save != null) else "arch-app"
	var p_bar: String = game.save.equipped_bar if (game != null and game.save != null) else "vert"
	gfx.img(p_face, bx + 24.0, mid_y - 20.0 + b_off * 0.35)
	barres.draw_paddle(p_bar, bx + 78.0, mid_y + b_off * 0.6, 12.0, now, 0.0, false)
	barres.draw_paddle(ai["id"], bx + bw - 86.0, mid_y - b_off * 0.5, 12.0, now, 0.0, true)
	gfx.img(ai["id"], bx + bw - 58.0, mid_y - 14.0 - b_off * 0.35)
	for q in range(7, -1, -1):
		var tq: float = now - float(q) * 0.03
		gfx.stamp(middle + sin(tq * 2.4) * (bw * 0.5 - 96.0), mid_y + sin(tq * 3.7) * 22.0, 1.0 if q > 3 else (2.0 if q > 0 else 3.0), gfx.ramp([ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["mg"]], float(q) / 7.0))

	var boxes: Dictionary = menu_boxes()
	for i in range(ArcadeGfx.LEVELS.size()):
		var lv: Dictionary = ArcadeGfx.LEVELS[i]
		var lb: Rect2 = boxes["level%d" % i]
		var on: bool = i == menu_level
		var is_open: bool = i <= menu_top_level
		gfx.frame(lb, lv["c"] if on else ("#33407a" if is_open else "#1a2147"), "#231a56" if on else ArcadeGfx.N["ink"])
		var cx: float = lb.get_center().x
		if is_open:
			gfx.mid(lv["n"], cx, 95.0, "#ffffff" if on else lv["c"])
		else:
			gfx.rect(cx - 3.0, 96.0, 7.0, 5.0, "#4a568f")
			gfx.rect(cx - 2.0, 93.0, 1.0, 3.0, "#4a568f")
			gfx.rect(cx + 2.0, 93.0, 1.0, 3.0, "#4a568f")
			gfx.rect(cx - 2.0, 93.0, 5.0, 1.0, "#4a568f")

	# JOUER, the whole width, under the field: it used to hide the paddles
	var play: Rect2 = boxes["play"]
	var play_hot: bool = menu_hot == "play"
	g.global_alpha = 0.35
	var halo: float = 2.0 if play_hot else sin(now * 4.0) * 0.6 + 0.6
	gfx.rect(play.position.x - halo, play.position.y - halo, play.size.x + halo * 2.0, play.size.y + halo * 2.0, ArcadeGfx.P["ok"])
	g.global_alpha = 1.0
	gfx.button(play, "JOUER", ArcadeGfx.P["ok"], play_hot, 2.0, "#0b2a22")
	g.set_fill("#04150f" if play_hot else ArcadeGfx.P["ok"])
	g.begin_path()
	g.move_to(166.0, 175.0)
	g.line_to(174.0, 180.0)
	g.line_to(166.0, 185.0)
	g.fill()

	var blink: String = "#ff6fbb" if fposmod(now * 3.0, 2.0) < 1.0 else ArcadeGfx.P["red"]
	var rich: bool = menu_coins >= ShopOverlay.BOOSTER_COST
	for row in [["over", "O : OVERDRIVE VAINCU" if menu_won_overdrive else "O : OVERDRIVE", ArcadeGfx.P["sun"] if menu_won_overdrive else blink, 1.0, "#3a0a2a"],
			["pro", "P : OVERDRIVE FULL CHEAT", blink, 1.0, "#3a0a2a"], ["locked", "BATS LE NIVEAU MAX X20...", "#4a568f", 1.0, "#0b102a"], ["test", "T : TEST MAPPERATORINATOR", "#ff8a3d", 1.0, "#2a1408"],
			["shop", "B : BOUTIQUE", "#ffffff" if rich and fposmod(now * 2.0, 2.0) < 1.0 else ArcadeGfx.P["sun"], 2.0, ArcadeGfx.N["ink"]],
			["album", "C : COLLECTION", ArcadeGfx.N["cy"], 2.0, ArcadeGfx.N["ink"]], ["settings", "R : REGLAGES", "#a9b6e0", 2.0, ArcadeGfx.N["ink"]]]:
		if boxes.has(row[0]):
			gfx.button(boxes[row[0]], row[1], row[2], menu_hot == row[0], row[3], row[4])

	var auto_on: bool = game != null and game.save != null and game.save.auto_update
	gfx.button(boxes["auto"], "J : MAJ AUTO OUI" if auto_on else "J : MAJ AUTO NON", "#6bff9e" if auto_on else "#a9b6e0", menu_hot == "auto", 1.0, ArcadeGfx.N["ink"])

	# Top row: tokens, update, trophies
	gfx.frame(ArcadeGfx.cell(0, 3, 4.0, 13.0), "#33407a", ArcadeGfx.N["ink"])
	gfx.stamp(21.0, 10.0, 4.0, ArcadeGfx.P["sun"])
	gfx.stamp(21.0, 10.0, 2.0, "#c98a10")
	gfx.mid("%d TOKENS" % menu_coins, 74.0, 8.0, ArcadeGfx.P["sun"])
	gfx.button(boxes["wins"], "S : SUCCES %d / %d" % [menu_wins, menu_total_wins], ArcadeGfx.P["sun"] if menu_hot == "wins" else "#33407a", menu_hot == "wins", 1.0, ArcadeGfx.N["ink"])
	if menu_hot != "wins":
		gfx.mid("S : SUCCES %d / %d" % [menu_wins, menu_total_wins], boxes["wins"].get_center().x, 8.0, ArcadeGfx.P["sun"])
	if boxes.has("update"):
		var up: GameUpdater = game.updater
		var ub: Rect2 = boxes["update"]
		var hot_u: bool = menu_hot == "update"
		var eng: bool = game.save != null and game.save.english
		if up.has_update():
			# Eye-catching Wallora-style 1-click update pill (pulsing neon halo, animated download arrow, detected OS).
			var err: bool = up.state == "error"
			var pulse_u: float = 0.5 + 0.5 * sin(now * 5.5)
			var main_col: String = "#ff4f5e" if err else ("#ffe45c" if (up.state in ["found", "ready"] and fposmod(now * 3.0, 2.0) < 1.0) else "#3dffb0")
			var glow_col: String = "#ff4f5e" if err else "#3dffb0"
			g.global_alpha = 0.42 * (0.65 + 0.35 * pulse_u)
			var halo_u: float = 2.0 + 1.5 * pulse_u
			gfx.rect(ub.position.x - halo_u, ub.position.y - halo_u, ub.size.x + halo_u * 2.0, ub.size.y + halo_u * 2.0, glow_col)
			g.global_alpha = 1.0
			var fill_col: String = glow_col if hot_u else ("#3a0e18" if err else ("#124f3a" if pulse_u > 0.5 else "#0a2e23"))
			gfx.frame(ub, main_col, fill_col, 2.0)
			if not hot_u and up.state == "load":
				var pw: float = (ub.size.x - 4.0) * up.progress()
				gfx.rect(ub.position.x + 2.0, ub.position.y + 2.0, pw, ub.size.y - 4.0, "#1d8c5a")
				if pw > 2.0:
					gfx.rect(ub.position.x + pw, ub.position.y + 2.0, 2.0, ub.size.y - 4.0, "#8cffc8")
			# Animated bouncing download arrow icon on the left
			var ax: float = ub.position.x + 11.0
			var bob: float = sin(now * 7.0) * 1.4 if up.state in ["found", "load"] else 0.0
			var ic: String = ArcadeGfx.N["ink"] if hot_u else main_col
			gfx.rect(ax - 1.5, ub.position.y + 3.5 + bob, 3.0, 5.0, ic)
			g.set_fill(ic)
			g.begin_path()
			g.move_to(ax - 4.5, ub.position.y + 8.0 + bob)
			g.line_to(ax + 4.5, ub.position.y + 8.0 + bob)
			g.line_to(ax, ub.position.y + 12.2 + bob)
			g.fill()
			gfx.rect(ax - 4.5, ub.position.y + 13.5, 9.0, 1.5, ic)
			var tx: float = ub.position.x + 71.0
			gfx.mid(up.label(eng), tx, ub.position.y + 4.0, ArcadeGfx.N["ink"] if hot_u else "#ffffff")
			gfx.mid(up.sublabel(eng), tx, ub.position.y + 11.5, ArcadeGfx.N["ink"] if hot_u else ("#ff9aa2" if err else "#ffe45c"))
		else:
			# Subtle Wallora-style version / check button when up to date (click anytime to check GitHub).
			var ok_flash: bool = up._flash_ok > 0.0
			var idle_col: String = "#3dffb0" if ok_flash else ("#35e0ff" if hot_u or up.state == "check" else "#4e6d94")
			gfx.frame(ub, idle_col, "#132347" if hot_u else "#0a0f26")
			gfx.mid(up.label(eng), ub.get_center().x, ub.position.y + 4.0, "#ffffff" if hot_u else ("#3dffb0" if ok_flash else "#9bb7dc"))
	elif game.debug_mode:
		gfx.button(ArcadeGfx.cell(1, 3, 4.0, 13.0), "F2 : DEBUG", "#c8ff3d", false, 1.0, ArcadeGfx.N["ink"])
	if boxes.has("show"):
		var sb: Rect2 = boxes["show"]
		var hot_s: bool = menu_hot == "show"
		var ink: String = "#080a18" if hot_s else "#ff6fbb"
		gfx.frame(sb, "#ff6fbb", "#ff6fbb" if hot_s else "#2a0a20", 2.0)
		gfx.mid("PRESENTATION", sb.get_center().x, 29.0, ink, 1.5)
		gfx.mid("CHAT, OVERDRIVE, COMBAT", sb.get_center().x, 40.0, "#080a18" if hot_s else "#ffffff")
		gfx.img(ai["id"], sb.get_center().x - 9.0, 48.0, 18.0)
		gfx.mid("CHOISIR LE BOSS", sb.get_center().x, 70.0, "#080a18" if hot_s else ArcadeGfx.P["sun"])
	if boxes.has("getmap"):
		var mb: Rect2 = boxes["getmap"]
		var need_up: bool = MapPack.needs_update()
		var here: bool = MapPack.ready() and not need_up # nothing to download any more: it starts the boss
		var hot_g: bool = menu_hot == "getmap"
		var border_col: String = "#ffe45c" if need_up and fposmod(now * 2.5, 2.0) < 1.0 else "#ff66ab"
		gfx.frame(mb, border_col, "#ff66ab" if hot_g else "#2a0a20")
		gfx.img("mapper", mb.position.x + 3.0, mb.position.y + 6.0, 18.0)
		gfx.mid("MAJ .ZIP DISPO" if need_up else ("LANCER" if here else "DEBLOQUER"), mb.position.x + 64.0, mb.position.y + 8.0, "#080a18" if hot_g else ("#ffe45c" if need_up else "#ffffff"))
		gfx.mid("RETELECHARGER .ZIP" if need_up else "MAPPERATORINATOR", mb.position.x + 64.0, mb.position.y + 18.0, "#080a18" if hot_g else "#ff9ac4")
	if menu_show_modal:
		g.global_alpha = 0.92
		gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05060f")
		g.global_alpha = 1.0
		gfx.frame(Rect2(12.0, 34.0, 376.0, 188.0), "#ff6fbb", "#0a0f26")
		gfx.mid("PRESENTATION : CHOISIS LE BOSS", 200.0, 43.0, "#ff6fbb", 1.5)
		var picks: Dictionary = show_boxes()
		for a in ArcadeGfx.AIS:
			var pk: Rect2 = picks["show-" + str(a["id"])]
			var hot_p: bool = menu_hot == "show-" + str(a["id"])
			gfx.frame(pk, a["col"], "#231a56" if hot_p else ArcadeGfx.N["ink"])
			gfx.img(str(a["id"]), roundf(pk.get_center().x - 10.0), pk.position.y + 4.0, 20.0)
			var nm: String = str(a["name"])
			gfx.mid(nm if nm.length() < 14 else nm.substr(0, 10), pk.get_center().x, pk.position.y + 28.0, "#ffffff" if hot_p else a["col"])
		var nc: Rect2 = picks["no-chat"]
		var tick := Rect2(nc.position.x + 10.0, nc.position.y + 11.0, 14.0 / WIDE, 14.0)
		gfx.frame(nc, "#ff3b4f", "#231a56" if menu_hot == "no-chat" else ArcadeGfx.N["ink"])
		gfx.frame(tick, "#ffffff", "#05060f")
		if show_no_chat:
			gfx.rect(tick.position.x + 3.0 / WIDE, tick.position.y + 3.0, 8.0 / WIDE, 8.0, "#ff3b4f")
		gfx.draw_text("OVERDRIVE", tick.end.x + 7.0, nc.position.y + 9.0, "#ffffff" if show_no_chat else "#ff3b4f")
		gfx.draw_text("SANS LE CHAT", tick.end.x + 7.0, nc.position.y + 20.0, ArcadeGfx.P["muted"])
	if menu_map_modal:
		g.global_alpha = 0.92
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#05060f")
		g.global_alpha = 1.0
		gfx.frame(Rect2(64.0, 47.0, 272.0, 152.0), "#ff66ab", "#0a0f26")
		gfx.img("mapper", 74.0, 56.0, 28.0)
		gfx.mid("NOUVEAU .ZIP DISPO !" if MapPack.needs_update() else "DEBLOQUE MAPPERATORINATOR", 218.0, 65.0, "#ffe45c" if MapPack.needs_update() else "#ff66ab", 1.7)
		var steps: Array[String] = ["1. TELECHARGE LE .ZIP", "2. GLISSE-LE SUR LA FENETRE DU JEU", "3. LANCE LE BOSS ET JOUE"]
		for i in range(steps.size()):
			gfx.draw_text(steps[i], 104.0, 94.0 + float(i) * 17.0, "#ffffff")
		for b in [[MAP_GET, "map-get", "TELECHARGER LE .ZIP" if not MapPack.LINK.is_empty() else "LIEN BIENTOT", "#3dffb0" if not MapPack.LINK.is_empty() else "#6f7db8"], [MAP_PICK, "map-pick", "CHOISIR LE FICHIER", "#35e0ff"]]:
			var box: Rect2 = b[0]
			var on_m: bool = menu_hot == str(b[1])
			gfx.rect(box.position.x, box.position.y, box.size.x, box.size.y, b[3])
			if not on_m:
				gfx.rect(box.position.x + 1.0, box.position.y + 1.0, box.size.x - 2.0, box.size.y - 2.0, "#0a0f26")
			gfx.mid(b[2], box.get_center().x, box.position.y + 7.5, ArcadeGfx.N["ink"] if on_m else b[3])
		gfx.mid("A FAIRE UNE SEULE FOIS", 200.0, 183.0, ArcadeGfx.P["muted"])
	if menu_name_modal:
		g.global_alpha = 0.92
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#04050f")
		g.global_alpha = 1.0
		gfx.mid("TON PSEUDO ?", 200.0, 52.0, ArcadeGfx.N["cy"], 4.0, "#000000")
		gfx.rect(110.0, 94.0, 180.0, 26.0, ArcadeGfx.N["cy"])
		gfx.rect(112.0, 96.0, 176.0, 22.0, "#0a0f26")
		if menu_name_draft.is_empty():
			gfx.mid("PSEUDO", 200.0, 102.0, "#3d4775", 2.0)
		else:
			gfx.mid(menu_name_draft, 200.0, 102.0, ArcadeGfx.P["text"], 2.0)
		if fposmod(now * 2.0, 2.0) < 1.0:
			var end_x: float = 200.0 if menu_name_draft.is_empty() else 201.0 + gfx.raw_text_width(menu_name_draft, 2.0) * 0.5
			gfx.rect(end_x, 111.0 if not menu_name_draft.is_empty() else 114.0, 8.0, 2.0, ArcadeGfx.N["cy"])
		gfx.rect(NAME_OK.position.x, NAME_OK.position.y, NAME_OK.size.x, NAME_OK.size.y, "#3dffb0")
		gfx.mid("JOUER", 200.0, 131.0, ArcadeGfx.N["ink"], 3.0)
		gfx.mid("LAISSE VIDE POUR T'APPELER USER", 200.0, 160.0, ArcadeGfx.P["muted"])
		gfx.rect(NAME_LANG.position.x, NAME_LANG.position.y, NAME_LANG.size.x, NAME_LANG.size.y, "#ffe45c")
		gfx.rect(NAME_LANG.position.x + 1.0, NAME_LANG.position.y + 1.0, NAME_LANG.size.x - 2.0, NAME_LANG.size.y - 2.0, "#0a0f26")
		gfx.mid("FRANCAIS" if gfx.locale != null and gfx.locale.english else "ENGLISH", 200.0, 181.5, "#ffe45c")
		gfx.mid("ENTREE : VALIDER" if menu_name_first else "ENTREE : VALIDER  -  ECHAP : ANNULER", 200.0, 212.0, ArcadeGfx.P["muted"])

# ---------- Overdrive helpers: reference-2/maquette-arcade/overdrive.js:265-282 ----------
func _tag_size(n: String) -> float:
	return 2.0 if gfx.text_width(n, 2.0) <= 62.0 else 1.0

# overdrive.js:265
func _draw_ladder(y: float) -> void:
	var g: Canvas2D = canvas
	var total: int = fight.order_ids.size()
	for i in range(total):
		var a_id: String = fight.order_ids[i]
		var x: float = 201.0 - float(total) * 9.0 + float(i) * 18.0
		var gone: bool = i < fight.beaten
		var here: bool = i == fight.boss_round and not gone
		gfx.rect(x - 1.0, y - 1.0, 17.0, 17.0, ArcadeGfx.P["red"] if here else (ArcadeGfx.P["ok"] if gone else ArcadeGfx.P["line"]))
		gfx.rect(x, y, 15.0, 15.0, ArcadeGfx.N["ink"])
		if i <= fight.boss_round:
			g.global_alpha = 0.35 if gone else 1.0
			gfx.img("mini-" + a_id, x + 1.0, y + 1.0)
			g.global_alpha = 1.0
		else:
			gfx.mid("?", x + 8.0, y + 5.0, ArcadeGfx.P["muted"])
		if gone:
			for q in range(2, 13):
				gfx.rect(x + float(q), y + float(q), 2.0, 1.0, ArcadeGfx.P["ok"])
				gfx.rect(x + 13.0 - float(q), y + float(q), 2.0, 1.0, ArcadeGfx.P["ok"])

# overdrive.js:267
func _draw_verdict(t: String, c: String, k: float) -> void:
	var g: Canvas2D = canvas
	g.global_alpha = 0.86 * k
	gfx.rect(0.0, 46.0, ArcadeGfx.W, 200.0, "#030308")
	g.global_alpha = k
	for i in range(14):
		g.global_alpha = k * 0.07 * float(14 - i) / 14.0
		gfx.rect(0.0, 118.0 - float(i) * 2.0, ArcadeGfx.W, 2.0, c)
		gfx.rect(0.0, 120.0 + float(i) * 2.0, ArcadeGfx.W, 2.0, c)
	g.global_alpha = k
	gfx.mid(t, 200.0, 109.0, c, 5.0, "#000000")
	g.global_alpha = 1.0

# overdrive.js:269-273

func _turn_canvas(g: Canvas2D) -> void:
	var t: float = smoothstep(0.0, 1.0, fight.turned)
	g.save()
	g.translateXY(200.0, lerpf(146.0, 128.0, t))
	g.rotateRad(-PI * 0.5 * t)
	g.scaleXY(lerpf(1.0, OverdriveFight.TURN_LOW, t), lerpf(1.0, OverdriveFight.TURN_WIDE, t))
	g.translateXY(-200.0, -146.0)

func _draw_turned_paddle(side: int, x: float, y: float, half: float, flash: float, lagged: bool) -> void:
	var g: Canvas2D = canvas
	var t: float = smoothstep(0.0, 1.0, fight.turned)
	var p: Vector2 = at(x + 4.0, y)
	g.save()
	g.translateXY(p.x, p.y)
	g.rotateRad(-PI * 0.5 * t)
	g.global_alpha = 0.45 if lagged else 1.0
	var bar: String = game.save.equipped_bar if (game != null and game.save != null) else "vert"
	barres.draw_paddle(fight.ai_id if side == 1 else bar, -4.0, 0.0, half * lerpf(1.0, OverdriveFight.TURN_WIDE, t), now, flash, side == 1)
	g.restore()
	g.global_alpha = 1.0
	var cc: Variant = fight.cheats.get("claude", null)
	var show_turn_hint: bool = side == 0 and fight.turned > 0.45 and (fight.freeze > 0.0 or (cc is ClaudeCheat and (cc.phase == "in" or (cc.phase == "play" and cc.left > ClaudeCheat.REFACTO - 0.8))))
	if show_turn_hint:
		gfx.mid("SOURIS", 200.0, p.y - 26.0, ArcadeGfx.P["ok"], 2.0, "#000000")
		var push: float = 34.0 + absf(sin(now * 6.0)) * 6.0
		gfx.arrow(200.0 - push, p.y - 21.0, -1.0, 7.0, ArcadeGfx.P["ok"])
		gfx.arrow(200.0 + push, p.y - 21.0, 1.0, 7.0, ArcadeGfx.P["ok"])

# Decision (owner): during REFACTO the boss's life bar stands on the left, where the player was.
func _draw_turned_bars() -> void:
	var v: float = clampf(1.0 - float(fight.score[0]) / float(fight.limit(0)), 0.0, 1.0)
	canvas.global_alpha = smoothstep(0.5, 1.0, fight.turned)
	var h: float = 200.0
	var x: float = 38.0
	var y: float = 28.0
	gfx.rect(x - 2.0, y - 2.0, 12.0, h + 4.0, "#5a4a2a")
	gfx.rect(x, y, 8.0, h, "#12060a")
	gfx.rect(x, y + h * (1.0 - clampf(fight.life[1], 0.0, 1.0)), 8.0, h * clampf(fight.life[1], 0.0, 1.0), ArcadeGfx.P["sun"])
	gfx.rect(x, y + h * (1.0 - v), 8.0, h * v, "#ff3b2f" if fight.rage else "#a3182c")
	gfx.rect(x, y + h * (1.0 - v), 2.0, h * v, "#ff7a6a")
	var i: int = 25
	while i < fight.limit(0):
		gfx.rect(x, roundf(y + h * float(i) / float(fight.limit(0))), 8.0, 1.0, "#12060a")
		i += 25
	gfx.right(str(CheatRegistry.ai_info(fight.ai_id)["name"]), x - 8.0, 124.0, "#e8dcc0")
	if fight.rage:
		gfx.right("PHASE 2", x - 8.0, 134.0, "#ff3b2f")
	canvas.global_alpha = 1.0

# Intentional (Saya): once the field is turned the scores go to the right, so that it takes the whole height.
# Claude's side of the field is the top one, the player's the bottom one: the column follows.
const SIDE_X: float = 384.0

func _draw_side(face: String, ai_name: String, ai_col: String, mine: int, his: int) -> void:
	var g: Canvas2D = canvas
	g.save()
	g.translateXY(100.0 * (1.0 - smoothstep(0.5, 1.0, fight.turned)), 0.0)
	gfx.img(fight.ai_id, SIDE_X - 15.0, 6.0, 30.0)
	gfx.mid(ai_name, SIDE_X, 41.0, ai_col, 2.0 if gfx.text_width(ai_name, 2.0) < 80.0 else 1.0)
	gfx.mid(str(his), SIDE_X, 57.0, ArcadeGfx.P["text"], 5.0)
	gfx.mid("TRICHE %d %%" % fight.triche_pct, SIDE_X, 88.0, ArcadeGfx.P["muted"])
	if not fight.talk.is_empty() and game.save.bubbles:
		var rows: Array[String] = ChatScene._fold(gfx, gfx.tr_str(str(fight.talk["t"])), 74.0)
		var tall: float = float(rows.size()) * 8.0 + 5.0
		gfx.rect(SIDE_X - 42.0, 101.0, 84.0, tall, ArcadeGfx.P["text"])
		gfx.rect(SIDE_X - 2.0, 98.0, 4.0, 3.0, ArcadeGfx.P["text"])
		for i in range(rows.size()):
			gfx.draw_raw_text(rows[i], SIDE_X - 37.0, 104.0 + float(i) * 8.0, ArcadeGfx.P["dark"])
	var life: float = clampf(1.0 - float(fight.score[1]) / float(fight.limit(1)), 0.0, 1.0)
	gfx.rect(SIDE_X - 41.0, 171.0, 82.0, 5.0, "#5a4a2a")
	gfx.rect(SIDE_X - 40.0, 172.0, 80.0, 3.0, "#12060a")
	gfx.rect(SIDE_X - 40.0, 172.0, 80.0 * life, 3.0, "#2fae5a")
	gfx.mid(str(mine), SIDE_X, 181.0, ArcadeGfx.P["text"], 5.0)
	gfx.nick_draw(player_name, SIDE_X - gfx.text_width(player_name) * 0.5, 211.0, 1.0, now, ArcadeGfx.P["dark"])
	_draw_hearts(SIDE_X - 14.5, 220.0)
	gfx.img(face, SIDE_X - 13.0, 229.0, 26.0)
	g.restore()

func _draw_bars() -> void:
	if fight.turned >= 0.5:
		_draw_turned_bars()
		return
	canvas.global_alpha = 1.0 - 2.0 * fight.turned
	for spec in [[1, 60.0, 238.0, 280.0], [0, 50.0, 35.0, 80.0]]:
		var s: int = spec[0]
		var x: float = spec[1]
		var y: float = spec[2]
		var w: float = spec[3]
		var v: float = clampf(1.0 - float(fight.score[1 - s]) / float(fight.limit(1 - s)), 0.0, 1.0)
		var bar_h: float = 4.0 if s == 1 else 3.0
		gfx.rect(x - 1.0, y - 1.0, w + 2.0, bar_h + 2.0, "#5a4a2a")
		gfx.rect(x, y, w, bar_h, "#12060a")
		gfx.rect(x, y, w * clampf(fight.life[s], 0.0, 1.0), bar_h, ArcadeGfx.P["sun"])
		gfx.rect(x, y, w * v, bar_h, ("#ff3b2f" if fight.rage else "#a3182c") if s == 1 else "#2fae5a")
		gfx.rect(x, y, w * v, 1.0, "#ff7a6a" if s == 1 else "#8dffb8")
	for spec in [[60.0, 238.0, 280.0, fight.limit(0), 4.0], [50.0, 35.0, 80.0, fight.limit(1), 3.0]]:
		var x: float = spec[0]
		var y: float = spec[1]
		var w: float = spec[2]
		var n: int = spec[3]
		var h: float = spec[4]
		var step: int = 25 if n > 50 else 5
		var i: int = step
		while i < n:
			gfx.rect(roundf(x + w * float(i) / float(n)), y, 1.0, h, "#12060a")
			i += step
	var ai_i: Dictionary = CheatRegistry.ai_info(fight.ai_id)
	var ai_m: Dictionary = CheatRegistry.meta_for(fight.ai_id)
	gfx.draw_text(str(ai_i["name"]) + ", " + str(ai_m["title"]), 60.0, 229.0, "#e8dcc0")
	if fight.rage:
		gfx.right("PHASE 2", 340.0, 229.0, "#ff3b2f")
	canvas.global_alpha = 1.0

# Intentional (owner): nothing is written over the ball. Hints go in the top band of the field, where the ball never comes.
const BAND: float = 47.0

func tell(text: String, col: String) -> void:
	told = text
	told_col = col

func _draw_band(ids: Array[String]) -> void:
	if fight.turned > 0.0 or fight.soon > 0.0:
		return
	var parts: Array = []
	if not told.is_empty():
		parts.append([told, told_col])
	else:
		for cid in ids:
			var own: Array = fight.cheats[cid].hack() if fight.cheats.has(cid) else []
			if own.is_empty():
				own = [CheatRegistry.meta_for(cid)["hack"]]
			for l in own:
				parts.append([str(l), ArcadeGfx.P["red"] if str(l).begins_with("-") else ArcadeGfx.P["ok"]])
		if fight.aimbot > 0:
			parts.append(["+ AIMBOT = OUI", ArcadeGfx.P["ok"]])
	var x: float = 8.0
	for q in parts:
		var w: float = gfx.text_width(q[0])
		if x + w > (340.0 if fight.talk.is_empty() else 346.0 - gfx.text_width(str(fight.talk["t"])) - 12.0):
			break
		canvas.global_alpha = 0.7
		gfx.rect(x - 4.0, BAND, w + 8.0, 10.0, "#05060f")
		canvas.global_alpha = 1.0
		gfx.rect(x - 4.0, BAND, 1.0, 10.0, q[1])
		gfx.draw_text(q[0], x, BAND + 3.0, q[1])
		x += w + 12.0

# overdrive.js:275
func _draw_purse() -> void:
	var g: Canvas2D = canvas
	var t: int = fight.stake()
	if t <= 0:
		return
	if fight.turned > 0.0:
		if fight.turned >= 1.0:
			gfx.mid("-%d" % t, SIDE_X, 150.0, ArcadeGfx.P["sun"], 3.0, "#000000")
		return
	var c: String = gfx.ramp(["#d6f8ff", ArcadeGfx.P["sun"], "#ff7a3d", "#ff2f4f"], float(t) / float(OverdriveFight.MOST_DAMAGE))
	gfx.mid("-%d" % t, 200.0, 30.0, c, 2.0, "#000000")

# overdrive.js:280-282
func _draw_lifes() -> void:
	_draw_hearts(50.0 + gfx.text_width(player_name, _tag_size(player_name)) + 7.0)

func _draw_hearts(left: float, y: float = 11.0) -> void:
	for i in range(3):
		var x: float = left + float(i) * 11.0
		var on: bool = i < fight.hearts
		var c: String = "#ff2f4f" if on else "#33203a"
		gfx.rect(x, y, 3.0, 3.0, c)
		gfx.rect(x + 4.0, y, 3.0, 3.0, c)
		gfx.rect(x, y + 2.0, 7.0, 2.0, c)
		gfx.rect(x + 1.0, y + 4.0, 5.0, 1.0, c)
		gfx.rect(x + 2.0, y + 5.0, 3.0, 1.0, c)
		gfx.rect(x + 3.0, y + 6.0, 1.0, 1.0, c)
		if on:
			gfx.rect(x + 1.0, y + 1.0, 1.0, 1.0, "#ffd0d8")

# Intentional (Saya): in both tricks of ChatGPT the real ball is red, among the invented ones and among the three paddles.
func _is_real(b: PongBall) -> bool:
	return b.vx < 0.0 and not fight.fakes.items.is_empty()

func _mark_real(at: Vector2) -> void:
	gfx.light(func() -> void:
		canvas.global_alpha = 0.22
		gfx.stamp(at.x, at.y, 9.0, "#ff2038")
	)
	canvas.global_alpha = 1.0
	gfx.stamp(at.x, at.y, 4.0, "#ff2038")
	gfx.stamp(at.x, at.y, 2.0, "#ff8f9c")

# overdrive.js:158-165 - TRIO.draw (no red tell; all 3 paddles visibly charge their white-laser spell before firing)
func _draw_trio() -> void:
	var g: Canvas2D = canvas
	var m: float = fight.half(1)
	if fight.trio.active():
		var curr_t: float = float(fight.trio.current["t"])
		var draw_t: float = lerpf(prev_trio_t, curr_t, interp_alpha) if prev_trio_active else curr_t
		var real_idx: int = int(fight.trio.current["real"])
		var end_t: float = float(fight.trio.current["end"])
		var k: float = clampf((draw_t - 0.35) / maxf(0.01, end_t - 0.35), 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(now * (10.0 + 28.0 * k))
		for i in range(3):
			var y: float = fight.trio.paddle_y_at(i, draw_t)
			var jitter: float = sin(now * 67.0 + float(i) * 2.1) * maxf(0.0, k - 0.65) * 3.0
			var cy: float = y + jitter
			if i != real_idx:
				barres.draw_paddle("openai", 378.0, y, m, now, k * 0.55, true)
			# Spell charge visuals: converging sparks, contracting focus ring, growing white flare, and charge gauge
			if draw_t > 0.35:
				gfx.light(func() -> void:
					g.global_alpha = 0.12 + k * 0.34
					gfx.stamp(366.0, cy, 8.0 + roundf(k * 9.0), "#d8f8ff")
					g.global_alpha = 0.2 + k * 0.55
					g.set_stroke("#ffffff" if pulse > 0.5 else "#9ef6ff")
					g.line_width = 1.0 + k * 1.4
					g.begin_path()
					g.arc(366.0, cy, maxf(4.5, 22.0 * (1.0 - k * 0.78)), 0.0, TAU)
					g.stroke()
					# Converging energy sparks pulled into the charging core
					for sp in range(6):
						var phase: float = fposmod(now * (2.4 + 3.2 * k) + float(sp) / 6.0 + float(i) * 0.17, 1.0)
						var ang: float = float(sp) * (TAU / 6.0) + now * (1.8 + 4.0 * k) + float(i)
						var r_out: float = (1.0 - phase) * (24.0 + 6.0 * k)
						var r_in: float = maxf(2.0, r_out - 5.5)
						g.global_alpha = phase * (0.35 + 0.65 * k)
						g.set_stroke("#ffffff" if sp % 2 == 0 else "#9ef6ff")
						g.line_width = 1.2
						g.begin_path()
						g.move_to(366.0 + cos(ang) * r_out, cy + sin(ang) * r_out)
						g.line_to(366.0 + cos(ang) * r_in, cy + sin(ang) * r_in)
						g.stroke()
					# Vertical & horizontal laser lens flare at high charge
					if k > 0.45:
						var fl: float = (k - 0.45) / 0.55
						g.global_alpha = fl * (0.45 + 0.45 * pulse)
						gfx.rect(365.0, cy - (6.0 + fl * 18.0), 2.0, 12.0 + fl * 36.0, "#ffffff")
						gfx.rect(366.0 - (10.0 + fl * 36.0), cy - 0.75, 10.0 + fl * 36.0, 1.5, "#ffffff")
				)
				g.line_width = 1.0
				g.global_alpha = 0.75
				var bar_h: float = m * 2.0 * k
				gfx.rect(376.0, y + m - bar_h, 1.5, bar_h, "#ffffff")
			g.global_alpha = 1.0
			gfx.stamp(366.0, cy, 4.0 + k * 2.0, "#dff8ff")
			gfx.stamp(366.0, cy, 3.0 + k * 1.5, "#ffffff")
			if draw_t < 0.4:
				gfx.tear(376.0, y, 44.0, m * 2.0 + 12.0, 1.0 - draw_t / 0.4, now)
		if draw_t > 0.35:
			for i in range(3):
				var py: float = fight.trio.paddle_y_at(i, draw_t)
				gfx.mid("?", 348.0, py - 3.0 + roundf(sin(now * (5.0 + 8.0 * k) + float(i))), "#ffffff" if k > 0.75 and pulse > 0.5 else "#e8f0ee")
	elif not fight.trio.gone.is_empty():
		var k: float = float(fight.trio.gone["t"]) / 0.45
		if fight.trio.gone.has("shot_y"):
			var sy: float = float(fight.trio.gone["shot_y"])
			var flash: float = clampf((k - 0.45) / 0.55, 0.0, 1.0)
			if flash > 0.01:
				gfx.light(func() -> void:
					g.global_alpha = flash * 0.75
					g.set_stroke("#ffffff")
					g.line_width = 2.0 * flash
					g.begin_path()
					g.arc(370.0, sy, 6.0 + (1.0 - flash) * 28.0, 0.0, TAU)
					g.stroke()
					gfx.rect(368.0, sy - 24.0 * flash, 4.0, 48.0 * flash, "#ffffff")
				)
				g.line_width = 1.0
		for py in fight.trio.gone["positions"]:
			var y: float = float(py)
			if k > 0.5:
				barres.draw_paddle("openai", 378.0, y, m, now, 0.0, true)
				gfx.tear(376.0, y, 60.0, m * 2.0 + 16.0, 1.2 - k * 0.6, now)
			g.global_alpha = clampf(k, 0.0, 1.0)
			gfx.mid("404", 356.0, y - 3.0, "#ff5263")
			g.global_alpha = 1.0

# What the AI says. It is under the paddles and the balls, and it fades when a ball comes near (a player could not see through it).
var _bubble_a: float = 0.0
func _draw_bubble(g: Canvas2D, top_bar: bool) -> void:
	if fight.talk.is_empty() or not top_bar or not game.save.bubbles:
		_bubble_a = 0.0
		return
	var txt: String = str(fight.talk["t"])
	var tw: float = gfx.text_width(txt) + 12.0
	var tx: float = ArcadeGfx.W - 44.0 - tw
	var near: bool = false
	for b in fight.balls:
		var p: Vector2 = ball_draw_pos(b)
		near = near or (p.x > tx - 45.0 and p.y < BAND + 45.0)
	_bubble_a = lerpf(_bubble_a, 0.16 if near else 0.8, 0.12)
	g.global_alpha = _bubble_a
	gfx.rect(tx, BAND, tw, 11.0, ArcadeGfx.P["text"])
	gfx.rect(tx + tw, BAND + 3.0, 3.0, 3.0, ArcadeGfx.P["text"])
	gfx.draw_text(txt, tx + 6.0, BAND + 3.0, ArcadeGfx.P["dark"])
	g.global_alpha = 1.0

# ---------- Pong + Overdrive draw: arcade.js:367-382 + overdrive.js:284-315 ----------
func _draw_fight() -> void:
	var g: Canvas2D = canvas
	gfx.in_pong = true
	var glow_on: bool = game.save.fx_glow and not game.light_mode
	var ai_info: Dictionary = CheatRegistry.ai_info(fight.ai_id)
	var ai_name: String = str(ai_info["name"])
	var ai_col: String = str(ai_info["col"])
	var ai_meta: Dictionary = CheatRegistry.meta_for(fight.ai_id)
	var playing_cli: bool = fight.intro <= 0.0 and fight.soon <= 0.0 and fight.active_cheat_ids().is_empty()
	if fight.boss:
		if fight.turned > 0.0:
			_turn_canvas(g)
			salles.draw_room(fight.ai_id, now, fight.rage, false, j_beat, player_name, fight, lit_floor)
			g.restore()
			g.global_alpha = fight.turned # the sides are free: life bar on the left, scores on the right
			for x_side in [-ArcadeGfx.SIDE, 340.0]:
				gfx.rect(x_side, 0.0, 88.0, ArcadeGfx.H, "#0a0a10")
			g.global_alpha = 1.0
		else:
			salles.draw_room(fight.ai_id, now, fight.rage, playing_cli, j_beat, player_name, fight, lit_floor)
	else:
		salles.draw_pong_room(lit_floor)

	# Top faces, names, scores (arcade.js:372-374)
	var eq_face: String = game.save.equipped_face if (game != null and game.save != null) else "arch-app"
	var face_key: String = eq_face
	if eq_face == "arch-app" and fight.over:
		face_key = "arch-hype" if fight.outcome == "win" else "arch-panik"
	var top_bar: bool = fight.turned < 0.5 # then it leaves by the top, and _draw_side comes from the right
	g.save()
	var in_rx: bool = fight.cheats.has("mapper") and bool(fight.cheats["mapper"].is_rx_active()) # osu! takes the whole screen
	g.translateXY(0.0, -60.0 if in_rx else -60.0 * smoothstep(0.0, 0.5, fight.turned))
	gfx.img(face_key, 6.0, 1.0)
	var tag_z: float = _tag_size(player_name)
	gfx.nick_draw(player_name, 50.0, 10.0 if tag_z > 1.0 else 13.0, tag_z, now, ArcadeGfx.P["dark"])
	gfx.draw_text("ESPACE : SMASH", 50.0, 27.0, ArcadeGfx.P["muted"])

	gfx.img(fight.ai_id, ArcadeGfx.W - 38.0, 6.0)
	var ai_z: float = 1.0 if gfx.text_width(ai_name, 2.0) > 90.0 else 2.0
	gfx.right(ai_name, ArcadeGfx.W - 45.0, 10.0 if ai_z > 1.0 else 13.0, ai_col, ai_z)
	var sub_right: String = ("TRICHE %d %%" % fight.triche_pct) if fight.boss else ("UN BOT, PROMIS  -  " + fight.level_name)
	gfx.right(sub_right, ArcadeGfx.W - 45.0, 27.0, ArcadeGfx.P["muted"])

	var left_tally: int = (fight.limit(1) - fight.score[1]) if fight.boss else fight.score[0]
	var right_tally: int = (fight.limit(0) - fight.score[0]) if fight.boss else fight.score[1]
	gfx.right(str(left_tally), 190.0, 9.0, ArcadeGfx.P["text"], 5.0)
	gfx.draw_text(str(right_tally), 210.0, 9.0, ArcadeGfx.P["text"], 5.0)
	gfx.mid(":", 200.0, 12.0, ArcadeGfx.P["muted"], 3.0)
	g.restore()

	# Bonus pickup (arcade.js:375)
	if not fight.gift.is_empty():
		var q: Dictionary = fight.gift
		var b_spec: Dictionary = ArcadeGfx.BONUS[q["kind"]]
		var g_at: Vector2 = at(float(q["x"]), float(q["y"]))
		var gx: float = g_at.x
		var gy: float = g_at.y + sin(now * 4.0) * 3.0
		if float(q["t"]) > 2.0 or fposmod(now * 8.0, 2.0) < 1.0:
			gfx.light(func() -> void:
				g.global_alpha = 0.1
				gfx.stamp(gx, gy, 17.0, b_spec["c"])
				gfx.stamp(gx, gy, 13.0, b_spec["c"])
			)
			g.global_alpha = 1.0
			gfx.stamp(gx, gy, 10.0, b_spec["c"])
			gfx.stamp(gx, gy, 9.0, ArcadeGfx.N["tube"])
			gfx.mid(b_spec["s"], gx + 0.5, gy - 2.0, b_spec["c"])
			gfx.mid(b_spec["n"], gx, gy + 14.0, b_spec["c"])

	told = ""
	if _is_rallying():
		_draw_hits()

	# Speed lines + smash gash (arcade.js:376)
	var max_vx: float = 0.0
	for b in fight.balls:
		max_vx = maxf(max_vx, absf(b.vx))
	var k_spd: float = clampf((max_vx - 330.0) / 420.0, 0.0, 1.0)
	if k_spd > 0.0 and not fight.over and fight.outcome.is_empty() and fight.turned <= 0.0:
		var sgn: float = signf(fight.balls[0].vx) if not fight.balls.is_empty() else 1.0
		if sgn == 0.0:
			sgn = 1.0
		gfx.light(func() -> void:
			var count: int = int(30.0 * k_spd)
			for i in range(count):
				var sy: float = float(50 + (i * 71) % 194)
				var sl: float = 20.0 + k_spd * 60.0 + float((i * 13) % 30)
				var sx: float = fposmod(sgn * now * float(500 + i * 40) + float(i * 97), ArcadeGfx.WW + sl) - sl - ArcadeGfx.SIDE
				g.global_alpha = 0.05 + k_spd * 0.09
				gfx.rect(sx, sy, sl, 1.0, ArcadeGfx.N["vi"] if i % 3 != 0 else ArcadeGfx.P["red"])
		)
		g.global_alpha = 1.0
	if fight.gash > 0.0 and fight.turned <= 0.0:
		var gw: float = fight.gash / 0.35 * 10.0
		var py: float = player_draw_y()
		gfx.light(func() -> void:
			for i in range(8): # short, and gone before the ball comes back
				g.global_alpha = 0.3 * (1.0 - float(i) / 8.0)
				gfx.rect(wide_x(20.0) + float(i) * 12.0, py - gw * 0.25, 12.0, gw * 0.5, ArcadeGfx.P["sun"])
		)
		g.global_alpha = 1.0

	# Ball ribbon trails (arcade.js:377)
	var own_ball: bool = fight.cheats.has("mapper") and bool(fight.cheats["mapper"].draws_ball(fight))
	for b in fight.balls:
		if own_ball:
			break
		var pos: Vector2 = ball_draw_pos(b)
		if bool(b.meta.get("openai_laser", false)) and b.vx < 0.0:
			var from_p: Vector2 = b.meta.get("openai_laser_from", Vector2(370.0, b.y))
			var dir: Vector2 = Vector2(b.vx * WIDE, b.vy).normalized()
			var back_len: float = minf(195.0, pos.distance_to(at(from_p.x, from_p.y)))
			var tail: Vector2 = pos - dir * back_len
			gfx.light(func() -> void:
				g.global_alpha = 0.35
				g.set_stroke("#c8f6ff")
				g.line_width = 9.0
				g.begin_path()
				g.move_to(tail.x, tail.y)
				g.line_to(pos.x, pos.y)
				g.stroke()
				g.global_alpha = 0.95
				g.set_stroke("#ffffff")
				g.line_width = 3.5
				g.begin_path()
				g.move_to(tail.x, tail.y)
				g.line_to(pos.x, pos.y)
				g.stroke()
			)
			g.line_width = 1.0
			g.global_alpha = 1.0
			continue
		var n_tr: int = 24 if b.fire != 0 else 16
		var pts: Array[Vector2] = [pos]
		for p in b.trail:
			if pts.size() >= n_tr:
				break
			pts.append(at(p.x, p.y))
		var stops: Array = ["#ffffff", ArcadeGfx.P["sun"], "#ff7a3d", ArcadeGfx.N["mg"]] if b.fire != 0 else ([ArcadeGfx.N["ice"], ArcadeGfx.N["mg"], "#ff7a3d", ArcadeGfx.N["vi"]] if fight.rally > 13 else [ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["vi"], ArcadeGfx.N["mg"]])
		if _is_real(b):
			stops = ["#ff8f9c", "#ff2038", "#ff2038", "#3a0a14"]
		elif b.meta.has("tint"):
			stops = ["#ffd9dd", b.meta["tint"], b.meta["tint"], "#3a0a14"]
		for i in range(pts.size() - 1, 0, -1):
			var u: float = 1.0 - float(i) / float(n_tr)
			g.global_alpha = (0.85 if b.fire != 0 else 0.6) * u
			g.set_stroke(gfx.ramp(stops, float(i) / float(n_tr)))
			g.line_width = (10.0 if b.fire != 0 else 7.0) * u
			g.begin_path()
			g.move_to(pts[i].x, pts[i].y)
			g.line_to(pts[i - 1].x, pts[i - 1].y)
			g.stroke()
	g.global_alpha = 1.0

	_draw_bubble(g, top_bar)
	# Paddles (arcade.js:378)
	g.solid = true
	var paddle_specs: Array = [
		[0, 14.0, player_draw_y(), ArcadeGfx.P["ok"]],
		[1, 378.0, boss_draw_y(), ai_col],
	]
	var aiming: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat
	if aiming != null and aiming.is_rx_active(): # RELAX hides the table: their shade was still seen at the edges
		paddle_specs = []
	for spec in paddle_specs:
		var side: int = spec[0]
		var px_base: float = spec[1]
		var py: float = spec[2]
		var c0: String = spec[3]
		var h_hit: float = fight.hit[side]
		var lagged: bool = fight.lag > 0.0 if side == 1 else fight.stunned
		var col: String = "#5f6da0" if lagged else c0
		var m: float = fight.half(side)
		var px_draw: float = px_base + (h_hit * 25.0 if side == 1 else (5.0 if fight.strike > 0.0 else -h_hit * 25.0))
		if fight.turned > 0.0:
			_draw_turned_paddle(side, px_draw, py, m, 0.75 if h_hit > 0.0 else 0.0, lagged)
			continue
		px_draw = at(px_draw + 4.0, py).x - 4.0
		if not glow_on:
			gfx.light(func() -> void:
				for pair in [[6.0, 0.05], [4.0, 0.08], [2.0, 0.12]]:
					var q: float = pair[0]
					g.global_alpha = pair[1]
					gfx.pill(px_draw - q, py - m - 1.0 - q, 8.0 + q * 2.0, m * 2.0 + 2.0 + q * 2.0, col)
			)
			g.global_alpha = 1.0
		if lagged:
			g.global_alpha = 0.45
		var flash: float = 0.75 if h_hit > 0.0 else (0.6 if side == 0 and fight.strike > 0.0 else 0.0)
		var p_bar_id: String = game.save.equipped_bar if (game != null and game.save != null) else "vert"
		barres.draw_paddle(fight.ai_id if side == 1 else p_bar_id, px_draw, py, m, now, flash, side == 1)
		g.global_alpha = 1.0
		if lagged:
			gfx.mid("LAG" if side == 1 else "429", px_draw + 3.0, py - m - 11.0, ArcadeGfx.N["mg"])

	# Balls (arcade.js:379)
	if not own_ball and (not fight.over and fight.outcome.is_empty() and fight.hold <= 0.0) or (not own_ball and fight.hold > 0.0 and fposmod(now * 8.0, 2.0) < 1.0):
		for b in fight.balls:
			var pos: Vector2 = ball_draw_pos(b)
			var is_laser: bool = bool(b.meta.get("openai_laser", false)) and b.vx < 0.0
			var c: String = "#ffffff" if is_laser else ("#ff2038" if _is_real(b) else str(b.meta.get("tint", ArcadeGfx.P["sun"] if b.fire != 0 else ArcadeGfx.N["cy"])))
			var z: float = float(b.meta.get("size", 1.0))
			var k: float = 0.55 if is_laser else clampf(Vector2(b.vx, b.vy).length() / 1500.0, 0.0, 0.42)
			var a: float = atan2(b.vy, b.vx)
			if fight.turned > 0.0:
				a = (at(200.0 + b.vx, 146.0 + b.vy) - Vector2(200.0, 146.0)).angle()
			if is_laser or not glow_on:
				gfx.light(func() -> void:
					g.global_alpha = 0.35 if is_laser else 0.14
					gfx.oval(pos.x, pos.y, 12.0 if is_laser else 10.0, 12.0 if is_laser else 10.0, 0.0, "#dff8ff" if is_laser else c)
				)
				g.global_alpha = 1.0
			gfx.oval(pos.x, pos.y, 5.0 * z * (1.0 + k), 5.0 * z * (1.0 - k * 0.5), a, c)
			gfx.oval(pos.x, pos.y, 3.7 * z * (1.0 + k), 3.7 * z * (1.0 - k * 0.5), a, "#ff5a6c" if _is_real(b) and not is_laser else "#ffffff")

	g.solid = false
	# Intro box (arcade.js:381 + overdrive.js:278)
	if fight.intro > 0.0 and not fight.auto and not fight.boss:
		gfx.rect(0.0, 92.0, ArcadeGfx.W, 92.0, "#080a18ee")
		gfx.rect(0.0, 92.0, ArcadeGfx.W, 1.0, ai_col)
		gfx.rect(0.0, 183.0, ArcadeGfx.W, 1.0, ai_col)
		gfx.mid(fight.hello, 200.0, 169.0, ArcadeGfx.P["text"])
		gfx.img(game.save.equipped_face if game != null and game.save != null else "arch-app", 78.0, 108.0, 40.0)
		gfx.nick_draw(player_name, 98.0 - gfx.text_width(player_name) * 0.5, 153.0, 1.0, now)
		gfx.mid("VS", 200.0, 112.0, ArcadeGfx.P["acc"], 5.0, ArcadeGfx.P["dark"])
		var top_lv: int = menu_top_level
		for q in range(5):
			gfx.rect(174.0 + float(q) * 11.0, 143.0, 9.0, 5.0, fight.level_col if q <= fight.level_idx else ArcadeGfx.P["line"])
			if q > top_lv:
				gfx.rect(175.0 + float(q) * 11.0, 144.0, 7.0, 3.0, "#080a18")
		if fight.level_idx == top_lv and top_lv < ArcadeGfx.LEVELS.size() - 1:
			gfx.mid("GAGNE POUR DEBLOQUER LE %d" % (top_lv + 2), 200.0, 161.0, ArcadeGfx.P["muted"])
		gfx.mid("%d - %s" % [fight.level_idx + 1, fight.level_name], 200.0, 153.0, fight.level_col)
		gfx.img(fight.ai_id, 284.0, 108.0, 40.0)
		gfx.mid(ai_name, 304.0, 153.0, ai_col)

	if not fight.boss:
		if fight.over:
			var won_n: bool = fight.outcome == "win"
			var sub_n: String = "ESPACE : MESSAGES SECRETS DEBLOQUES !" if (fight.save_data != null and fight.save_data.waiting_overdrive()) else ("ESPACE : ENCORE UN  -  NIVEAU %d : %s" % [fight.level_idx + 1, fight.level_name])
			gfx.banner("TU GAGNES !" if won_n else (ai_name + " GAGNE !"), sub_n, ArcadeGfx.P["ok"] if won_n else ai_col)
			var lw: float = gfx.text_width(fight.last_quote) + 40.0
			gfx.rect(200.0 - lw * 0.5, 164.0, lw, 28.0, ArcadeGfx.P["text"])
			gfx.rect(202.0 - lw * 0.5, 166.0, 24.0, 24.0, ArcadeGfx.P["bg"])
			gfx.img(fight.ai_id, 204.0 - lw * 0.5, 168.0, 20.0)
			gfx.draw_text(fight.last_quote, 230.0 - lw * 0.5, 176.0, ArcadeGfx.P["dark"])
			gfx.plate(fight.nix_quote, ArcadeGfx.W * 0.5, 206.0, ArcadeGfx.P["ok"] if won_n else ArcadeGfx.N["mg"])
		return

	# Overdrive ambient red veil (overdrive.js:285)
	var rank_val: float = float(roundi(float(fight.boss_round) * 6.0 / maxf(1.0, float(fight.order_ids.size() - 1))))
	gfx.light(func() -> void:
		g.global_alpha = 0.1 if fight.soon > 0.0 else 0.012 * rank_val
		gfx.rect(0.0, 46.0 if fight.turned <= 0.0 else 0.0, ArcadeGfx.W, 200.0 if fight.turned <= 0.0 else ArcadeGfx.H, ArcadeGfx.P["red"])
	)
	g.global_alpha = 1.0

	# Fake balls (overdrive.js:289)
	for f in fight.fakes.items:
		if own_ball:
			break
		var pos: Vector2 = fake_draw_pos(f)
		var f_fire: bool = int(f["fire"]) != 0
		var fc: String = ArcadeGfx.P["sun"] if f_fire else ArcadeGfx.N["cy"]
		var fn: int = 24 if f_fire else 14
		var stops: Array = ["#ffffff", ArcadeGfx.P["sun"], "#ff7a3d", ArcadeGfx.N["mg"]] if f_fire else ([ArcadeGfx.N["ice"], ArcadeGfx.N["mg"], "#ff7a3d", ArcadeGfx.N["vi"]] if fight.rally > 13 else [ArcadeGfx.N["ice"], ArcadeGfx.N["cy"], ArcadeGfx.N["vi"], ArcadeGfx.N["mg"]])
		for q in range(1, fn):
			var fx: float = pos.x - float(f["vx"]) * float(q) * 0.008 * WIDE
			if fx > wide_x(376.0):
				break
			g.global_alpha = (0.75 if f_fire else 0.5) * (1.0 - float(q) / float(fn))
			var sr: float = float(maxi(1, 5 - (q >> 2))) if f_fire else (3.0 if q < 5 else (2.0 if q < 10 else 1.0))
			gfx.stamp(fx, pos.y - float(f["vy"]) * float(q) * 0.008, sr, gfx.ramp(stops, float(q) / float(fn)))
		gfx.light(func() -> void:
			g.global_alpha = 0.12
			gfx.stamp(pos.x, pos.y, 11.0, fc)
			gfx.stamp(pos.x, pos.y, 8.0, fc)
		)
		g.global_alpha = 1.0
		g.solid = true
		gfx.stamp(pos.x, pos.y, 4.0, fc)
		gfx.stamp(pos.x, pos.y, 3.0, "#ffffff")
		g.solid = false

	# Trio + faint pink heart on real ball when fakes exist (overdrive.js:290-291)
	if fight.trio.active() or not fight.trio.gone.is_empty():
		field_on()
		g.solid = true
		_draw_trio()
		g.solid = false
		field_off()
	if fight.is_cheat_active("openai") and fight.hallu == 1:
		tell("LEQUEL EST LE VRAI ?", "#e8f0ee")
	for b in fight.balls:
		if _is_real(b):
			_mark_real(ball_draw_pos(b))

	# Aimbot blink (overdrive.js:301)
	field_on()
	if fight.blink_left > 0.0:
		g.global_alpha = clampf(fight.blink_left * 2.0, 0.0, 1.0)
		var low: float = minf(fight.blink_y, fight.them)
		var bh: float = absf(fight.blink_y - fight.them)
		gfx.rect(378.0, fight.blink_y - 18.0, 8.0, 36.0, ArcadeGfx.P["red"])
		var y_off: int = 0
		while float(y_off) < bh:
			gfx.rect(372.0 + float((y_off * 7) % 16), low + float(y_off), 8.0, 2.0, ArcadeGfx.P["red"] if y_off % 8 != 0 else "#ffffff")
			y_off += 4
		g.global_alpha = 1.0

	# Active cheat custom draws + always-on lingering draws (e.g. grok hips/stuck)
	g.solid = true
	for cid in fight.active_cheat_ids():
		if fight.cheats.has(cid):
			fight.cheats[cid].draw(fight, self, now)
	for cid in fight.cheats:
		fight.cheats[cid].draw_always(fight, self, now)
	g.solid = false
	field_off()
	g.global_alpha = 1.0

	# Switch to HUD canvas above post-field effects (internlm pixelate / gemma phone)
	canvas = hud_canvas
	gfx = hud_gfx
	barres.gfx = hud_gfx
	barres.g = hud_canvas
	g = canvas
	for cid in fight.active_cheat_ids():
		if fight.cheats.has(cid):
			field_on()
			fight.cheats[cid].draw_post_field(fight, self, now)
			field_off()
	for cid in fight.cheats:
		if fight.cheats[cid].wide():
			field_on()
		fight.cheats[cid].draw_post_always(fight, self, now)
		field_off()
	g.global_alpha = 1.0

	# Hazard stripes, pulsing red borders, terminal hack box, warning banner (overdrive.js:304-307)
	var is_rx: bool = fight.cheats.has("mapper") and fight.cheats["mapper"].has_method("is_rx_active") and bool(fight.cheats["mapper"].is_rx_active())
	var has_daw: bool = fight.cheats.has("suno") and fight.cheats["suno"].has_method("has_daw") and bool(fight.cheats["suno"].has_daw())
	var active_ids: Array[String] = fight.active_cheat_ids()
	if (not active_ids.is_empty() or fight.soon > 0.0) and not is_rx and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0:
		var k_h: float = 0.5 + sin(now * 7.0) * 0.5
		gfx.light(func() -> void:
			for i in range(7):
				g.global_alpha = float(7 - i) * 0.018 * (0.6 + k_h * 0.6)
				var from_y: float = 46.0 if top_bar else 0.0
				var tall: float = 200.0 if top_bar else ArcadeGfx.H
				gfx.rect(float(i * 4) - ArcadeGfx.SIDE, from_y, 4.0, tall, "#ff1f3d")
				gfx.rect(ArcadeGfx.W + ArcadeGfx.SIDE - float(i * 4) - 4.0, from_y, 4.0, tall, "#ff1f3d")
		)
		g.global_alpha = 1.0
		if fight.turned > 0.0: # the stripes follow the walls
			_turn_canvas(g)
		for hy in [42.0, 247.0]:
			gfx.rect(0.0, hy, ArcadeGfx.W, 4.0, "#12060a")
			var hx: float = -44.0 + fposmod(now * 60.0, 16.0)
			while hx < ArcadeGfx.W + ArcadeGfx.SIDE:
				for q in range(4):
					gfx.rect(hx + float(q), hy + float(q), 8.0, 1.0, "#ff2f4f")
				hx += 16.0
		if fight.turned > 0.0:
			g.restore()
		if not has_daw and fight.soon > 0.0:
			var names_arr: PackedStringArray = PackedStringArray()
			for cid in (fight.soon_ids if not fight.soon_ids.is_empty() else [fight.ai_id]):
				names_arr.append(str(CheatRegistry.meta_for(cid)["n"]))
			var cheat_label: String = "!!  " + " + ".join(names_arr) + "  !!"
			gfx.rect(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 13.0, gfx.ramp(["#6f0f20", "#a81a34"], 0.5 + 0.5 * sin(now * 9.0)))
			gfx.mid(cheat_label, 200.0, 48.0, "#ffffff", 2.0 if gfx.text_width(cheat_label, 2.0) < 390.0 else 1.0, "#1a0408")
	if not is_rx and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0 and fight.intro <= 0.0:
		var none: Array[String] = []
		_draw_band(none if has_daw else active_ids)

	# Life bars & rally stake (overdrive.js:308)
	if not is_rx and fight.intro <= 0.0 and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0:
		_draw_bars()
		_draw_purse()

	# Intro mist & ladder (overdrive.js:310)
	if fight.intro > 0.0:
		if not fight.auto:
			EntranceScene.draw(self, fight, now)
	elif top_bar and not in_rx:
		g.save()
		g.translateXY(0.0, -60.0 * smoothstep(0.0, 0.5, fight.turned))
		_draw_lifes()
		g.restore()
	else:
		_draw_side(face_key, ai_name, ai_col, left_tally, right_tally)

	# End / Fallen / Revival / KO-Next screens (overdrive.js:311-315)
	if fight.falling:
		var k: float = clampf(fight.end_t * 0.9, 0.0, 1.0)
		_draw_verdict("TU ES MORT", "#c2182f", k)
		if k >= 1.0:
			gfx.mid(ai_name + " : \"" + fight.last_quote + "\"", 200.0, 150.0, ArcadeGfx.P["text"])
			_draw_ladder(172.0)
			var life_word: String = " VIES" if fight.hearts > 1 else " VIE"
			gfx.mid("IL TE RESTE %d%s  -  ESPACE : REVENIR SUR %s" % [fight.hearts, life_word, ai_name], 200.0, 206.0, ArcadeGfx.P["sun"])
			gfx.mid("MORT N %d" % fight.deaths, 200.0, 218.0, ArcadeGfx.P["muted"])
	elif fight.rising and fight.pause_left < 1.7:
		gfx.rect(0.0, 46.0, ArcadeGfx.W, 200.0, "#1a0206")
		var z: float = float(5 + int(floor(fposmod(now * 9.0, 2.0))))
		gfx.mid("HAHAHA", 200.0 + float(fx_rng.next_int(5) - 2), 66.0 + float(fx_rng.next_int(3)), "#ff2f4f", z, "#000000")
		gfx.mid("CHEH !", 200.0 + float(fx_rng.next_int(5) - 2), 112.0 + float(fx_rng.next_int(3)), "#ffffff", z + 1.0, "#000000")
		gfx.img(fight.ai_id, 180.0 + float(fx_rng.next_int(5) - 2), 158.0 + absf(sin(now * 16.0)) * -7.0, 40.0)
		gfx.mid(ai_name + " A RELANCE SA SESSION", 200.0, 210.0, ArcadeGfx.P["sun"])
	elif (fight.ko_next or fight.rising) and fight.pause_left > 0.0: # Intentional (owner): a boss about to get up shows the same victory first
		_draw_verdict("IA VAINCUE", ArcadeGfx.P["sun"], clampf((2.8 - fight.pause_left) * 1.6, 0.0, 1.0))
		gfx.mid(ai_name + " : \"" + fight.last_quote + "\"", 200.0, 150.0, ArcadeGfx.P["text"])
		if fight.ko_next:
			_draw_ladder(172.0)
		if fight.ko_next and fight.stage_saved_banner > 0 and not fight.pro:
			gfx.plate("PALIER %d SAUVE  -  %d VIES" % [fight.stage_saved_banner, OverdriveFight.LIVES], 200.0, 204.0, ArcadeGfx.P["ok"])
	elif fight.outcome == "win":
		var k: float = clampf(maxf(fight.end_t, 1.2) * 0.9, 0.0, 1.0)
		var win_title: String = ("FULL CHEAT VAINCU" if fight.pro else "ANTI-CHEAT VAINCU") if fight.run_mode else "IA VAINCUE"
		_draw_verdict(win_title, ArcadeGfx.P["sun"], k)
		gfx.mid(ai_name + " : \"" + fight.last_quote + "\"", 200.0, 150.0, ArcadeGfx.P["text"])
		_draw_ladder(172.0)
	elif fight.outcome == "lose":
		var k: float = clampf(maxf(fight.end_t, 1.2) * 0.9, 0.0, 1.0)
		_draw_verdict("TU ES MORT", "#c2182f", k)
		if k >= 1.0:
			gfx.mid(ai_name + " : \"" + fight.last_quote + "\"", 200.0, 150.0, ArcadeGfx.P["text"])
			_draw_ladder(172.0)
			gfx.mid("PLUS DE VIES, MORT N %d  -  BOSS %d / %d  -  ESPACE : RETOUR AU BOSS 1" % [fight.deaths, fight.boss_round + 1, fight.order_ids.size()], 200.0, 206.0, ArcadeGfx.P["muted"])

# ---------- Juice draw: reference-2/maquette-arcade/arcade.js:149-156 ----------
# Rings, cracks, debris, sparks and words. While the ball is in play they are drawn first and faint: they never cover it.
func _draw_hits() -> void:
	var live: bool = _is_rallying()
	var g: Canvas2D = canvas
	# Rings (arcade.js:149)
	gfx.light(func() -> void:
		for q in rings:
			var t_val: float = maxf(0.0, float(q["t"]))
			g.global_alpha = t_val * (0.22 if live else 0.8)
			g.set_stroke(q["c"])
			g.line_width = 0.6 + 2.0 * t_val
			g.begin_path()
			g.arc(float(q["x"]), float(q["y"]), maxf(0.1, float(q["r"])), 0.0, 6.2832)
			g.stroke()
	)
	g.global_alpha = 1.0

	# Cracks (arcade.js:150)
	var veil: float = 0.16 if live else 1.0
	for q in cracks:
		var qt: float = minf(1.0, float(q["t"]))
		var col: String = q["c"]
		for seg in q["L"]:
			var x0: float = seg[0]
			var y0: float = seg[1]
			var u: float = seg[2]
			var v: float = seg[3]
			var n: int = maxi(1, int(ceilf(maxf(absf(u - x0), absf(v - y0)))))
			for i in range(n):
				var cx: float = ArcadeGfx.px(x0 + (u - x0) * float(i) / float(n))
				var cy: float = ArcadeGfx.px(y0 + (v - y0) * float(i) / float(n))
				g.global_alpha = qt * 0.9 * veil
				g.set_fill("#ffffff")
				g.fill_rect(cx, cy, 1.0, 1.0)
				g.global_alpha = qt * 0.45 * veil
				g.set_fill(col)
				g.fill_rect(cx + 1.0, cy + 1.0, 1.0, 1.0)
	g.global_alpha = 1.0

	# Debris (arcade.js:151)
	for b in bits:
		g.global_alpha = minf(1.0, float(b["t"]) * 2.5) * (0.6 if live else 1.0)
		gfx.rect(float(b["x"]), float(b["y"]), float(b["z"]), float(b["z"]), b["c"])
	g.global_alpha = 1.0

	# Sparks (arcade.js:75, 380)
	for p in particles:
		var sz: float = 2.0 if float(p["t"]) > 0.3 else 1.0
		gfx.rect(float(p["x"]), float(p["y"]), sz, sz, p["c"])

	# Outlined pop words (arcade.js:152)
	for w in pop_words:
		var a: float = float(w["a"])
		var base_s: float = float(w["s"])
		var s: float = base_s + 2.0 if a < 0.07 else (base_s + 1.0 if a < 0.13 else base_s)
		var wy: float = float(w["y"]) - ((a - 0.45) * 60.0 if a > 0.45 else 0.0)
		g.global_alpha = maxf(0.0, (0.85 - a) / 0.35) if a > 0.5 else 0.95
		if live: # big letters on the floor
			g.global_alpha *= 0.3
			var big: float = base_s + 2.0
			while big > 1.0 and gfx.text_width(w["t"], big) > 420.0: # a long name never runs off the screen
				big -= 1.0
			gfx.mid(w["t"], 200.0, 146.0 - 2.5 * big, w["c"], big)
			continue
		for off in [[-1.0, 0.0], [1.0, 0.0], [0.0, -1.0], [0.0, 1.0]]:
			gfx.mid(w["t"], 200.0 + float(off[0]) * s * 0.7, wy + float(off[1]) * s * 0.7, ArcadeGfx.N["nv"], s)
		gfx.mid(w["t"], 201.0, wy + 1.0, w["c"], s)
		gfx.mid(w["t"], 200.0, wy, "#ffffff" if a < 0.1 else ArcadeGfx.lighter(w["c"], 1.25), s)
	g.global_alpha = 1.0

func _draw_juice() -> void:
	var g: Canvas2D = canvas
	if not _is_rallying():
		_draw_hits()

	# Screen flash (arcade.js:153). Never in DeepSeek's night: it would blind the player.
	var by_night: bool = fight != null and fight.cheats.has("deepseek") and float(fight.cheats["deepseek"].dark) > 0.0
	if j_flash > 0.0 and not by_night:
		g.global_alpha = j_flash * (0.35 if _is_rallying() else 1.0)
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, j_col)
		g.global_alpha = 1.0

	# The edges beat with the bass (arcade.js:155)
	var edges: float = j_beat if backdrop.is_empty() else j_glow
	if edges > 0.05 and not by_night:
		gfx.light(func() -> void:
			for i in range(5):
				var k: float = float(i) * 2.0
				g.global_alpha = edges * 0.09 * (5.0 - float(i)) / 5.0
				gfx.rect(0.0, k, ArcadeGfx.W, 2.0, ArcadeGfx.N["cy"])
				gfx.rect(0.0, ArcadeGfx.H - k - 2.0, ArcadeGfx.W, 2.0, ArcadeGfx.N["mg"])
				gfx.rect(k - ArcadeGfx.SIDE, 0.0, 2.0, ArcadeGfx.H, ArcadeGfx.N["cy"])
				gfx.rect(ArcadeGfx.W + ArcadeGfx.SIDE - k - 2.0, 0.0, 2.0, ArcadeGfx.H, ArcadeGfx.N["mg"])
		)
		g.global_alpha = 1.0

	# Impact frame (arcade.js:154)
	if j_frame > 0.0 and not by_night and not _is_rallying():
		g.save()
		g.composite = "difference"
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#6a6a6a")
		g.restore()

	# Horizontal glitch strips (arcade.js:155)
	if j_glitch > 0.0:
		var k: float = minf(0.25 if _is_rallying() else 1.0, j_glitch * 4.0)
		var count: int = int(3.0 + k * 7.0)
		for i in range(count):
			var gy: float = float(fx_rng.next_int(int(ArcadeGfx.H) - 14))
			var gh: float = float(2 + fx_rng.next_int(12))
			var gd: float = roundf((fx_rng.next() - 0.5) * 34.0 * k)
			g.add_copy_strip(gy, gh, gd)
			if i % 3 == 0:
				g.global_alpha = 0.35 * k
				gfx.rect(0.0, gy, ArcadeGfx.W, 1.0, ArcadeGfx.N["mg"] if i % 2 != 0 else ArcadeGfx.N["cy"])
				g.global_alpha = 1.0

# The crash or a boss entrance has the whole screen.
func on_stage() -> bool:
	return game.state == "fight" and fight != null and fight.boss and not fight.auto and (fight.building or fight.intro > 0.3) # until the drop is heard: the arena must not show before the card of the boss

func render_frame() -> void:
	if main_canvas == null or game == null:
		return
	var nick_id: String = game.save.equipped_nick if game.save != null else "vert"
	main_gfx.locale = game.locale
	main_gfx.nick_style = nick_id
	if hud_gfx != null:
		hud_gfx.locale = game.locale
		hud_gfx.nick_style = nick_id
	canvas = main_canvas
	gfx = main_gfx
	barres.gfx = main_gfx
	barres.g = main_canvas
	salles.gfx = main_gfx
	salles.g = main_canvas
	main_canvas.begin_frame()
	if hud_canvas != main_canvas:
		hud_canvas.begin_frame()
		hud_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	if pure_canvas != null:
		pure_canvas.begin_frame()
		pure_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	# arcade.js:559 - g.setTransform(K, 0, 0, K, SIDE * K, 0); rect(0, 0, W, H, "#05060f");
	main_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	lit_floor = game.state == "fight" and fight != null and game.save.fx_floor and not game.light_mode and not on_stage()
	var page: bool = game.settings.open or (game.shop != null and game.shop.open)
	backdrop = ""
	if game.save.fx_floor and not game.light_mode:
		if page or game.state == "chat":
			backdrop = "mur"
		elif game.state == "start" or fight == null:
			backdrop = "menu"
	main_gfx.on_wall = backdrop == "mur"
	if hud_gfx != null:
		hud_gfx.on_wall = main_gfx.on_wall
	if not backdrop.is_empty():
		pass # the wall or the city is already there
	elif lit_floor:
		if fight.turned <= 0.0: # turned, the field takes the whole height
			gfx.rect(0.0, 0.0, ArcadeGfx.W, 46.0, "#05060f")
			gfx.rect(0.0, 246.0, ArcadeGfx.W, 10.0, "#05060f")
	else:
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#05060f")
	var result_visible: bool = game.result.open or (game.maps.open and not game.maps.done.is_empty() and not game.maps.covers() and not game.result.score.is_empty())
	if backdrop == "mur" and page: # nothing shows through any more
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.state == "chat" and game.chat != null:
		game.chat.draw(gfx, main_canvas, now, fx_rng)
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.state == "start" or fight == null:
		_draw_menu()
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.loader.open or result_visible or (game.maps.open and game.maps.covers()): # the song is picked in the middle of a run: the maps are drawn over everything, below
		if result_visible:
			fight.cheats["mapper"]._draw_back(gfx, canvas, 0.0, 0)
			canvas.copy_strips.clear() # the broken floor must not displace the result above it
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif on_stage(): # nothing of the match shows under it, so it is not drawn
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
		if fight.building:
			CrashScene.draw(self, fight)
		else:
			EntranceScene.draw(self, fight, now)
	else:
		_draw_fight()
		if game.maps.open: # the end of the first map, while the maps come in over it
			canvas = hud_canvas
			gfx = hud_gfx
			barres.gfx = hud_gfx
			barres.g = hud_canvas
	if backdrop != "mur" and not result_visible and not game.loader.open:
		_draw_juice()
	if pause_open and not (backdrop == "mur" and page):
		_draw_pause()
	if game.settings.open:
		game.settings.draw(gfx, canvas, game.save, game.is_fullscreen(), now)
	if menu_info_modal:
		_draw_credits()
	if result_visible:
		game.result.draw(hud_gfx, hud_canvas)
	if game.loader.open:
		game.loader.draw(hud_gfx, hud_canvas, game.light_mode)
	elif game.maps.open:
		game.maps.draw(gfx, canvas, j_glow, func(k: float, land: Vector2) -> void: EntranceScene.draw(self, fight, now, k, land))
	elif game.maps.veil > 0.0 and not game.result.open:
		game.maps.draw_picture(canvas, gfx, MapSelect._ease(game.maps.veil))
	if game.shop != null and game.shop.open:
		game.shop.draw(hud_gfx, hud_canvas, barres, game.save, game.trophies, now, fight)
	if game.trophies != null and not on_stage():
		game.trophies.draw_toasts(hud_gfx, hud_canvas, 210.0 if game.shop != null and game.shop.open else 4.0) # in the shop: never on the tabs
	if volume_note_t > 0.0 and not volume_note_text.is_empty():
		gfx.plate(volume_note_text, 200.0, 14.0, ArcadeGfx.N["cy"])
	if show_mute_prompt:
		gfx.plate("CLIQUE POUR LE SON", 200.0, 52.0 if game.state == "fight" else 194.0, ArcadeGfx.P["sun"])

func _draw_credits() -> void:
	canvas.global_alpha = 0.9
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, ArcadeGfx.H, "#05060f")
	canvas.global_alpha = 1.0
	gfx.frame(Rect2(64.0, 61.0, 272.0, 138.0), ArcadeGfx.N["vi"], "#0a0f26")
	gfx.mid("CREDITS", 200.0, 72.0, ArcadeGfx.N["cy"], 3.0, "#000000")
	var notice: Array[String] = [
		"PONG AI OVERDRIVE EST UN JEU PARODIQUE INDEPENDANT,",
		"SANS AFFILIATION, APPROBATION NI PARTENARIAT",
		"AVEC LES ENTREPRISES REPRESENTEES.", "",
		"LES MARQUES ET LOGOS APPARTIENNENT",
		"A LEURS PROPRIETAIRES RESPECTIFS.", "",
		"MUSIQUE DU MENU : SUNO - CHAINSAW RIFF",
		"MUSIQUE DU JEU : OF FAR DIFFERENT NATURE (CC BY 4.0)",
	]
	for i in range(notice.size()):
		if not notice[i].is_empty():
			gfx.mid(notice[i], 200.0, 98.0 + float(i) * 9.0, "#d5def5")
	gfx.mid("CLIC : RETOUR", 200.0, 187.0, ArcadeGfx.P["muted"])

# arcade.js:543-547 - Pause.draw
func _draw_pause() -> void:
	var g: Canvas2D = canvas
	if pause_count > 0.0:
		gfx.mid(str(ceili(pause_count / 0.3)), 200.0, 122.0, ArcadeGfx.N["cy"], 8.0, "#000000")
		return
	var h: float = float(pause_items.size()) * 20.0 + 56.0
	g.global_alpha = 0.72
	gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#05060f")
	g.global_alpha = 1.0
	gfx.frame(Rect2(64.0, 50.0, 272.0, h), ArcadeGfx.N["vi"], "#0a0f26")
	gfx.mid("PAUSE" if game.state == "fight" else "MENU", 200.0, 60.0, ArcadeGfx.N["cy"], 4.0, "#000000")
	for i in range(pause_items.size()):
		var y: float = 90.0 + float(i) * 20.0
		var on: bool = i == pause_at
		if on:
			gfx.rect(72.0, y, 256.0, 18.0, "#231a56")
			gfx.rect(72.0, y, 2.0, 18.0, ArcadeGfx.N["mg"])
			if fposmod(now * 3.0, 2.0) < 1.4:
				gfx.draw_text(">", 80.0, y + 7.0, ArcadeGfx.N["mg"])
		gfx.mid(pause_items[i], 200.0, y + 7.0, "#ffffff" if on else ArcadeGfx.P["muted"])
	gfx.mid("SOURIS : CHOISIR   -   CLIC : VALIDER", 200.0, 90.0 + float(pause_items.size()) * 20.0 + 5.0, "#6f7db8")

# Build uniform arrays for eclat.js:40-42.
func fill_eclat_uniforms(pipeline: EclatPipeline) -> void:
	var r_arr: Array[Vector4] = []
	var start_r: int = maxi(0, rings.size() - 8)
	for i in range(8):
		var idx: int = start_r + i
		if idx < rings.size():
			var o: Dictionary = rings[idx]
			r_arr.append(Vector4(float(o["x"]), float(o["y"]), float(o["r"]), maxf(0.0, float(o["t"])) * minf(9.0, float(o["max"]) * 0.11)))
		else:
			r_arr.append(Vector4.ZERO)
	var l_arr: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var c_arr: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var heat_val: float = 0.0
	var split_val: float = 0.0
	var own: bool = fight != null and fight.cheats.has("mapper") and bool(fight.cheats["mapper"].draws_ball(fight))
	if game != null and game.state == "fight" and fight != null:
		if not fight.over and fight.outcome.is_empty():
			for i in range(mini(3, fight.balls.size())):
				var b: PongBall = fight.balls[i]
				var pos: Vector2 = ball_draw_pos(b)
				l_arr[i] = Vector3(pos.x, pos.y, 0.95 if b.fire != 0 else 0.7)
				c_arr[i] = Vector3(1.0, 0.62, 0.2) if b.fire != 0 else Vector3(0.3, 0.85, 1.0)
				if own: # his cursor keeps its own pink: the light of the ball washed it out to white
					l_arr[i].z = 0.16
					c_arr[i] = Vector3(1.0, 0.3, 0.62)
		heat_val = 0.35 if fight.rage else 0.0
		split_val = minf(2.2, j_glitch * 6.0 + j_punch * 0.9)
		if fight.building and not game.light_mode:
			split_val += 5.0 * CrashScene.loud(fight.song_time - fight.song_from)
		var pix_on: bool = fight.boss and fight.is_cheat_active("internlm") and fight.cheats["internlm"].attack == "pixels" and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0
		var pix_k: float = InternLMCheat.block_size(fight)
		pipeline.set_pixelate(pix_on, pix_k)
		var sea: DeepSeekCheat = fight.cheats.get("deepseek", null) as DeepSeekCheat
		var in_dark: float = sea.night(fight) if sea != null and fight.boss and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0 else 0.0
		pipeline.set_night(in_dark, at(sea.lamp().x, sea.lamp().y) if sea != null else Vector2.ZERO, sea.lamp_reach(fight) if sea != null else 90.0, l_arr, sea.ball_seen(fight) if sea != null else 0.36)
		for i in range(3): # the glow of the ball would light the whole arena
			l_arr[i].z *= 1.0 - 0.8 * in_dark
		var gemma_c: GemmaCheat = fight.cheats.get("gemma", null) as GemmaCheat
		var phone_on: bool = fight.boss and gemma_c != null and not gemma_c.phone.is_empty() and float(gemma_c.phone.get("k", 0.0)) > 0.0 and fight.outcome.is_empty() and not fight.over and fight.pause_left <= 0.0
		if phone_on:
			pipeline.set_phone(true, float(gemma_c.phone["k"]), float(gemma_c.phone["a"]))
		else:
			pipeline.set_phone(false)
	else:
		pipeline.set_pixelate(false, 10.0)
		pipeline.set_phone(false)
		pipeline.set_night(0.0, Vector2.ZERO, 90.0, l_arr)
	_light_floor(pipeline)
	_trace(pipeline)
	pipeline.update_uniforms(r_arr, l_arr, c_arr, heat_val, split_val, now)

# LUMIERE MAX. Off where a trick hides or remakes the picture: the lantern, the big pixels, the phone.
func _trace(pipeline: EclatPipeline) -> void:
	if not game.max_light or not lit_floor or not backdrop.is_empty() or pipeline.night_rect.visible or pipeline.pixelate_rect.visible or pipeline.phone_rect.visible:
		pipeline.set_rays(0.0)
		return
	var lamps := PackedVector4Array()
	if not fight.over and fight.outcome.is_empty() and fight.pause_left <= 0.0 and not (fight.cheats.has("mapper") and bool(fight.cheats["mapper"].draws_ball(fight))):
		for b in fight.balls:
			if lamps.size() < 4:
				var q: Vector2 = ball_draw_pos(b)
				lamps.append(Vector4(q.x + ArcadeGfx.SIDE, q.y, 1.0, 1.0 if b.fire != 0 else 0.0))
	while lamps.size() < 4:
		lamps.append(Vector4.ZERO)
	pipeline.set_rays(1.0, lamps)

func _light_floor(pipeline: EclatPipeline) -> void:
	if not backdrop.is_empty():
		pipeline.set_floor(backdrop, null, Color("#a99cff"), true)
		pipeline.light_floor({
			"t": fmod(now, 600.0), "beat": j_glow, "rage": 0.0, "bars": Vector4(-999.0, 1.0, -999.0, 1.0),
			"balls": PackedVector4Array([Vector4(lamp.x, lamp.y, 0.9, 0.0), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]),
			"turn_x": Vector3(1.0, 0.0, 0.0), "turn_y": Vector3(0.0, 1.0, 0.0),
		})
		return
	if not lit_floor:
		pipeline.set_floor("")
		_path.clear()
		floor_hits.clear()
		return
	if fight.boss:
		pipeline.set_floor(fight.ai_id, gfx.get_img("bg-mapper" if fight.ai_id == "mapper" else fight.ai_id), Color(str(CheatRegistry.ai_info(fight.ai_id)["col"])), fight.turned > 0.0)
		if fight.ai_id == "suno": # one arena for each song
			pipeline.light_floor({"song": MusicBank.SUNO_OWN.find(fight.song_name)})
	else:
		pipeline.set_floor("think_%d" % (fight.level_idx + 1), null, Color(fight.level_col))
	var back: Transform2D = Transform2D.IDENTITY # from the picture to the pattern of the floor
	if fight.turned > 0.0:
		var t: float = smoothstep(0.0, 1.0, fight.turned)
		back = (Transform2D(0.0, Vector2(200.0, lerpf(146.0, 128.0, t))) * Transform2D(-PI * 0.5 * t, Vector2.ZERO) * Transform2D(Vector2(lerpf(1.0, OverdriveFight.TURN_LOW, t), 0.0), Vector2(0.0, lerpf(1.0, OverdriveFight.TURN_WIDE, t)), Vector2.ZERO) * Transform2D(0.0, Vector2(-200.0, -146.0))).affine_inverse()
	var lamps := PackedVector4Array()
	var trail := PackedVector4Array()
	var marks := PackedVector4Array()
	var live: bool = not fight.over and fight.outcome.is_empty() and fight.pause_left <= 0.0
	if live:
		for b in fight.balls:
			if lamps.size() < 4:
				var q: Vector2 = back * ball_draw_pos(b)
				lamps.append(Vector4(q.x, q.y, 1.25 if b.fire != 0 else 1.0, 1.0 if b.fire != 0 else 0.0))
	if not lamps.is_empty():
		_path.append(Vector3(lamps[0].x, lamps[0].y, now))
	while _path.size() > 1 and now - _path[0].z > 0.7:
		_path.pop_front()
	for i in range(4):
		var then: Vector4 = Vector4.ZERO
		for q in _path:
			if now - q.z >= 0.15 * float(i + 1):
				then = Vector4(q.x, q.y, 1.0, 0.0)
			else:
				break
		trail.append(then)
	for h in floor_hits:
		var on: Vector2 = back * Vector2(h.x, h.y)
		marks.append(Vector4(on.x, on.y, h.z, h.w))
	while lamps.size() < 4:
		lamps.append(Vector4.ZERO)
	while marks.size() < 6:
		marks.append(Vector4(-999.0, -999.0, 99.0, 0.0))
	pipeline.light_floor({
		"t": fmod(now, 600.0), "beat": j_beat, "rage": 1.0 if fight.rage else 0.0, "fury": clampf(float(fight.fury) / 4.0, 0.0, 1.0),
		"balls": lamps, "past": trail, "hits": marks,
		"bars": Vector4(player_draw_y(), fight.half(0), boss_draw_y(), fight.half(1)),
		"bars_x": Vector2((back * at(17.0, 146.0)).x, (back * at(382.0, 146.0)).x),
		"turn_x": Vector3(back.x.x, back.y.x, back.origin.x), "turn_y": Vector3(back.x.y, back.y.y, back.origin.y),
	})
