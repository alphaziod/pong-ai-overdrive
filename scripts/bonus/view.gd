extends RefCounted

const Pact = preload("res://scripts/bonus/pact.gd")
const Pursuit = preload("res://scripts/bonus/pursuit.gd")

# --- Configurable visual palette (cold analog CRT + game's crisp neon DA) ---
const INK := "#070910"
const PANEL_BG := "#0b0e18"
const PANEL_LINE := "#232e3a"
const DUST := "#728b91"
const BONE := "#c6d6d3"
const MINT := "#3dffb0"
const IRIS := "#b3a5ce"

var pact := Pact.new()
var skin := MapperCheat.new()

func _init() -> void:
	skin._wide = PongArenaRenderer.WIDE

static func _is_en(r: PongArenaRenderer) -> bool:
	return r.game != null and r.game.locale != null and r.game.locale.english

# Subtle CRT scanline + rolling phosphor hum pass tying together rules, lockout, pause, and result screens.
static func _draw_analog_pass(gfx: ArcadeGfx, g: Canvas2D, alpha: float, t: float, quiet: bool) -> void:
	if alpha <= 0.005:
		return
	g.global_alpha = alpha * 0.14
	var y: float = 0.0
	while y < 256.0:
		gfx.rect(-28.0, y, 456.0, 1.0, "#020306")
		y += 3.0
	if not quiet:
		var bar_y: float = fposmod(t * 24.0, 284.0) - 14.0
		g.global_alpha = alpha * 0.07
		gfx.rect(-28.0, bar_y, 456.0, 9.0, Pact.PHOSPHOR)
	g.global_alpha = 1.0

static func orbit(g: Canvas2D, center: Vector2, radius: float, t: float, alpha: float, aspect: Vector2 = Vector2(0.84, 1.0)) -> void:
	g.global_alpha = alpha
	g.line_width = 0.8
	for i in range(12):
		var r := radius * (0.39 + 0.052 * float(i))
		g.set_stroke(BONE if i == 7 else DUST)
		g.begin_path()
		for j in range(97):
			var a := float(j) * TAU / 96.0
			var wave := sin(3.0 * a + t + float(i) * 0.07) * 0.07 + sin(5.0 * a - t * 0.54 - float(i) * 0.16) * 0.04
			var p := center + Vector2(cos(a) * aspect.x, sin(a) * aspect.y) * r * (1.0 + wave)
			if j == 0:
				g.move_to(p.x, p.y)
			else:
				g.line_to(p.x, p.y)
		g.stroke()
	g.global_alpha = 1.0
	g.line_width = 1.0

# Why: replaces the old cartoon/rune contract with a stark clinical threshold ("rules") that snaps on click ("loading")
# into an unmistakable cold dead-air input-revocation blackout ("you shouldn't have clicked, and you can't go back").
func _threshold_and_lockout(b, r: PongArenaRenderer) -> void:
	var gfx := r.gfx
	var g := r.canvas
	var en := _is_en(r)
	var boxes: Dictionary = r.extra_rules_boxes()
	var accept_box: Rect2 = boxes["extra-accept"]
	var refuse_box: Rect2 = boxes["extra-refuse"]

	if b.phase == "rules":
		gfx.rect(-28.0, 0.0, 456.0, 256.0, "#05060a")
		gfx.frame(Rect2(14.0, 14.0, 372.0, 224.0), PANEL_LINE, PANEL_BG, 1.5)
		gfx.rect(15.5, 15.5, 369.0, 2.0, Pact.ACID)
		gfx.draw_raw_text(Pact.ALIAS, 26.0, 24.0, "#e6f2f5", 1.8)
		gfx.right("ARCHIVE // EXTRA_01" if en else "ARCHIVE // HORS INDEX", 374.0, 27.0, Pact.ACID)
		gfx.frame(Rect2(26.0, 46.0, 348.0, 48.0), "#1e2a36", "#070910")
		gfx.draw_raw_text("MODE : FULL PONG  /  2 KEYS" if en else "MODE : FULL PONG  /  2 TOUCHES", 34.0, 53.0, Pact.ICE)
		gfx.right("TARGET : 100 HP" if en else "CIBLE : 100 PV", 366.0, 53.0, "#e6f2f5")
		gfx.draw_raw_text("SPEC : CS 4.5   AR 10   OD 10", 34.0, 66.0, BONE)
		gfx.right("TEMPO : 183 BPM", 366.0, 66.0, DUST)
		gfx.draw_raw_text("INPUT : MOUSE + K1 / K2" if en else "ENTREES : SOURIS + K1 / K2", 34.0, 79.0, DUST)
		gfx.right("RELAX : NONE" if en else "RELAX : AUCUN", 366.0, 79.0, Pact.ACID)

		var clauses: Array = [
			"01 // UNSUPERVISED DIRECT EXECUTION" if en else "01 // EXECUTION DIRECTE NON SUPERVISEE",
			"02 // ABORT / ESCAPE DISABLED UPON COMMIT" if en else "02 // INTERRUPTION / ECHAP DESACTIVES A L'ENGAGEMENT",
			"03 // POINTER AUTHORITY SUBJECT TO OVERRIDE" if en else "03 // AUTORITE DU POINTEUR NON GARANTIE",
			"04 // DO NOT PROCEED UNLESS CERTAIN" if en else "04 // NE PAS VALIDER EN CAS DE DOUTE",
		]
		for i in range(clauses.size()):
			var cy: float = 108.0 + float(i) * 16.0
			var c_col: String = Pact.ACID if i == 3 else (BONE if i < 2 else DUST)
			gfx.rect(28.0, cy + 1.5, 2.0, 4.0, c_col)
			gfx.draw_raw_text(clauses[i], 36.0, cy, c_col)

		var hot_yes: bool = accept_box.has_point(b.target)
		var hot_no: bool = refuse_box.has_point(b.target)
		gfx.frame(accept_box, Pact.ACID, Pact.ACID if hot_yes else "#1c0910", 1.5)
		gfx.mid("COMMIT" if en else "ACCEPTER", accept_box.get_center().x, accept_box.position.y + 8.0, "#06060a" if hot_yes else "#ffd6de", 1.2)
		gfx.frame(refuse_box, DUST, DUST if hot_no else "#0c1118", 1.5)
		gfx.mid("STEP BACK" if en else "REFUSER", refuse_box.get_center().x, refuse_box.position.y + 8.0, "#06060a" if hot_no else BONE, 1.2)
		_draw_analog_pass(gfx, g, 0.75, b.age, b.quiet)
		return

	# Phase "loading" (beat 0.0 .. 8.0): dead-air blackout + burned-in click scar + clinical system-log revocation.
	var t: float = b.beat
	var roll_out: float = smoothstep(6.3, 8.0, t)
	g.save()
	g.translateXY(0.0, -264.0 * roll_out)
	gfx.rect(-28.0, 0.0, 456.0, 256.0, "#030407")
	gfx.frame(Rect2(14.0, 14.0, 372.0, 224.0), "#141b22", "#04060a", 1.0)
	gfx.rect(15.0, 15.0, 370.0, 1.0, "#5e1526")
	gfx.draw_raw_text(Pact.ALIAS + "  //  COMMIT_LOCK", 26.0, 24.0, DUST, 1.3)
	gfx.right("STATE : IRREVERSIBLE" if en else "ETAT : IRREVERSIBLE", 374.0, 26.0, "#9e203b")

	# Refuse button dies immediately into an unmapped hollow slot; Accept freezes inverted as a phosphor scar.
	gfx.frame(refuse_box, "#161c22", "#05070b", 1.0)
	gfx.mid("[ -- ]", refuse_box.get_center().x, refuse_box.position.y + 8.5, "#2b3540")
	var scar_a: float = 1.0 - 0.38 * smoothstep(0.5, 5.5, t)
	g.global_alpha = scar_a
	gfx.frame(accept_box, "#7d192f", "#19070d", 1.0)
	gfx.mid("LOCKED" if en else "VERROUILLE", accept_box.get_center().x, accept_box.position.y + 8.5, "#c93050")
	# Exact pixel reticle where the player clicked, with clean gap so button text stays legible.
	var ax: float = b.anchor.x
	var ay: float = b.anchor.y
	gfx.rect(ax - 8.0, ay, 5.0, 0.8, Pact.PHOSPHOR)
	gfx.rect(ax + 3.0, ay, 5.0, 0.8, Pact.PHOSPHOR)
	gfx.rect(ax, ay - 8.0, 0.8, 5.0, Pact.PHOSPHOR)
	gfx.rect(ax, ay + 3.0, 0.8, 5.0, Pact.PHOSPHOR)
	gfx.draw_raw_text("LOCK @ (%03d,%03d)" % [roundi(ax), roundi(ay)], accept_box.position.x, accept_box.position.y - 11.0, "#5d6e78")
	g.global_alpha = 1.0

	var who: String = pact.name_tag if not pact.name_tag.is_empty() else "USER"
	var logs: Array = [
		[0.55, "> EXTERNAL INPUT : REVOKED" if en else "> ENTREES EXTERNES : REVOQUEES", BONE],
		[1.85, "> INTERRUPT [ESC] : UNMAPPED" if en else "> INTERRUPTION [ESC] : NON ALLOUEE", DUST],
		[3.15, "> HID POINTER : AUTHORITY REASSIGNED" if en else "> POINTEUR HID : AUTORITE REATTRIBUEE", DUST],
		[4.40, ("> SESSION [%s] : PASSIVE WITNESS" if en else "> SESSION [%s] : TEMOIN PASSIF") % who, "#9e203b"],
	]
	for entry in logs:
		if t >= float(entry[0]):
			var idx_l: int = logs.find(entry)
			var ly: float = 64.0 + float(idx_l) * 18.0
			var flash_in: float = clampf((t - float(entry[0])) * 5.0, 0.0, 1.0)
			g.global_alpha = flash_in
			gfx.draw_raw_text(str(entry[1]), 30.0, ly, str(entry[2]))
	g.global_alpha = 1.0

	# Brief cold dissociative intrusion that flickers in and disappears before the selector rolls up.
	if t > 5.35 and t < 6.25:
		g.global_alpha = 0.72
		var regret: String = "YOU SHOULD NOT HAVE CLICKED." if en else "TU N'AURAIS PAS DU CLIQUER."
		gfx.draw_raw_text(regret, 30.0, 152.0, "#d4dee2", 1.2)
		g.global_alpha = 1.0

	_draw_analog_pass(gfx, g, 1.0, t, b.quiet)
	if not b.quiet and (t < 0.35 or (t > 5.4 and t < 7.8)):
		var tick := int(t * 9.0)
		for i in range(4):
			g.add_copy_strip(36.0 + float((tick * 37 + i * 53) % 184), 1.0 + float(i % 3), sin(float(i + tick)) * 14.0)
	g.restore()

func _breach(b, r: PongArenaRenderer) -> void:
	var t: float = b.beat - b.CLICK
	var g := r.canvas
	var gfx := r.gfx
	var art: Texture2D = b.data.background
	var enter := smoothstep(0.35, 2.2, t)
	var exit := smoothstep(5.4, Pursuit.BREACH_END_BEAT, t)
	g.save()
	g.image_smoothing = true
	for i in range(32):
		var y := float(i) * 8.0
		var glide := smoothstep(0.2 + float(i) * 0.027, 1.5 + float(i) * 0.027, t)
		var split := -1.0 if i < 16 else 1.0
		var shift := (1.0 - glide) * (255.0 + 100.0 * sin(float(i) * 31.0)) + exit * split * (516.0 + 60.0 * cos(float(i) * 67.0))
		var z := 1.0 + 0.58 * (1.0 - smoothstep(1.0, 8.0, t))
		var dy := lerpf(122.0, y, glide) + exit * split * 53.0
		if glide <= 0.0:
			continue
		g.global_alpha = glide
		gfx.rect(-28.0 + shift, dy, 456.0, 8.5, Pact.VOID)
		if art != null:
			var size := art.get_size()
			var origin := size * (1.0 - 1.0 / z) * Vector2(0.8, 0.54)
			g.draw_image_region(art, origin.x, origin.y + size.y * float(i) / (32.0 * z), size.x / z, size.y / (32.0 * z), -28.0 + shift, dy, 456.0, 8.5)
	g.global_alpha = 1.0
	var punch := enter * (1.0 - exit)
	g.translateXY(200.0, 128.0)
	g.rotateRad(-0.15 * (1.0 - exit))
	for j in [-1, 1]:
		var drift: float = float(j) * ((1.0 - enter) * 530.0 + exit * 530.0)
		var y: float = float(j) * 37.0
		gfx.rect(-260.0 + drift, y, 520.0, 2.0, Pact.ACID if j > 0 else Pact.ICE)
		gfx.rect(-222.0 + drift, y + float(j) * 4.0, 444.0, 0.7, "#ffdfec")
		for i in range(43):
			var x: float = drift + float(j) * (float(i) * 11.0 - 223.0)
			var v := 1.0 + absf(sin(float(i) * 61.0 + t * 2.0)) * 7.0
			gfx.rect(x, y + 6.0 if j > 0 else y - 4.0 - v, 4.0, v, MapSelect.PINK if i % 3 else Pact.ICE)
	g.global_alpha = punch * 0.87
	gfx.rect(-263.0, -35.0, 526.0, 71.0, Pact.VOID)
	g.global_alpha = punch
	var bx := (enter - 1.0) * 150.0 + exit * 230.0
	var reveal := smoothstep(1.25, 2.4, t)
	var title: String = Pact.ALIAS if reveal == 0.0 else b.data.title
	var caption: String = "???" if reveal == 0.0 else (b.data.artist + "   /   MAP BY " + b.data.creator)
	var size := minf(5.0, 386.0 / maxf(1.0, gfx.raw_text_width(title)))
	var shift := 1.0
	if not b.quiet and reveal > 0.0 and reveal < 1.0:
		var cut := int(float(title.length()) * reveal)
		title = title.left(cut) + Pact.ALIAS.repeat(3).left(title.length() - cut)
		shift += 6.0 * sin(PI * reveal)
	var y := -9.0 - size * 3.0
	gfx.mid(title, bx - shift, y - 1.0, Pact.ICE, size)
	gfx.mid(title, bx + shift, y + 1.0, Pact.ACID, size)
	gfx.mid(title, bx, y, "#fff1f7", size)
	gfx.mid(caption, -bx, 12.0, "#ff86ae", 2.0)
	g.restore()
	if not b.quiet and t < 8.0:
		for i in range(72):
			var u := fposmod(t * 0.42 + float(i) * 0.618, 1.0)
			var dir := Vector2.from_angle(float(i) * 2.4 + t * 0.14) * Vector2(1.7, 1.0)
			var pos := Vector2(200.0, 128.0) + dir * (51.0 + 139.0 * u * u)
			g.global_alpha = punch * sin(PI * u)
			g.stroke_round_polyline([pos, pos + dir * (1.0 + u * u * 27.0)], 0.55 + float(i % 3) * 0.28, Pact.ACID if i % 3 else Pact.ICE)
		g.global_alpha = 1.0

# Why: compact 2-beat diagonal glitch-reset shutter for the dedicated fast restart animation ("restart" phase),
# snapping open cleanly into the live Pong arena right at BREACH_END_BEAT (27.968s) as the vortex catches the ball.
func _restart_shutter(b, r: PongArenaRenderer) -> void:
	var op: float = b.beat - b.CLICK
	var t0: float = Pursuit.RESTART_OPEN_BEAT
	var t1: float = Pursuit.BREACH_END_BEAT + 0.55
	if op < t0 or op > t1:
		return
	var g := r.canvas
	var gfx := r.gfx
	var enter := smoothstep(t0, t0 + 0.35, op)
	var exit := smoothstep(Pursuit.BREACH_END_BEAT - 0.55, t1, op)
	var punch := enter * (1.0 - exit)
	if punch <= 0.01:
		return
	g.save()
	g.global_alpha = 0.55 * (1.0 - exit)
	gfx.rect(-28.0, 0.0, 456.0, 256.0, Pact.VOID)
	g.translateXY(200.0, 128.0)
	g.rotateRad(-0.15 * (1.0 - exit))
	for j in [-1, 1]:
		var drift: float = float(j) * ((1.0 - enter) * 320.0 + exit * 460.0)
		var y: float = float(j) * 28.0
		g.global_alpha = punch
		gfx.rect(-260.0 + drift, y, 520.0, 2.0, Pact.ACID if j > 0 else Pact.ICE)
	g.global_alpha = punch * 0.90
	gfx.rect(-260.0, -26.0, 520.0, 52.0, Pact.VOID)
	g.global_alpha = punch
	var title: String = b.data.title if (b.data != null and not b.data.title.is_empty()) else Pact.ALIAS
	var sz := minf(3.6, 360.0 / maxf(1.0, gfx.raw_text_width(title)))
	var ty := -5.0 - sz * 2.5
	gfx.mid(title, -1.5, ty - 0.8, Pact.ICE, sz)
	gfx.mid(title, 1.5, ty + 0.8, Pact.ACID, sz)
	gfx.mid(title, 0.0, ty, "#fff1f7", sz)
	gfx.mid("SESSION // RESET", 0.0, 11.0, MapSelect.PINK, 1.2)
	g.restore()
	g.global_alpha = 1.0
	if not b.quiet and op < t0 + 0.55:
		var tick := int((op - t0) * 18.0)
		for i in range(5):
			g.add_copy_strip(32.0 + float((tick * 41 + i * 47) % 192), 2.0 + float(i % 3), sin(float(i + tick)) * 18.0 * (1.0 - exit))

# Draws the central elliptical vortex spinner during [BREACH_END_BEAT .. SPIRAL_END_BEAT] rotating counter-clockwise
# in exact lockstep with Pursuit.release's spiral so the ball rides with the vortex current into (200, 145).
func _draw_suction_spinner(b, r: PongArenaRenderer) -> void:
	var op: float = b.beat - b.CLICK
	var t0: float = Pursuit.BREACH_END_BEAT - 0.6
	var t1: float = Pursuit.SPIRAL_END_BEAT + 0.35
	if op < t0 or op > t1:
		return
	var g := r.canvas
	var u_suck: float = clampf((op - Pursuit.BREACH_END_BEAT) / maxf(0.01, Pursuit.SPIRAL_END_BEAT - Pursuit.BREACH_END_BEAT), 0.0, 1.0)
	var fade_in: float = smoothstep(t0, Pursuit.BREACH_END_BEAT, op)
	var fade_out: float = 1.0 - smoothstep(Pursuit.SPIRAL_END_BEAT, t1, op)
	var alpha: float = fade_in * fade_out
	if alpha <= 0.01:
		return
	g.save()
	var v_rad: float = lerpf(96.0, 14.0, pow(u_suck, 1.2))
	var spin_phase: float = -op * (1.8 + 4.2 * u_suck)
	orbit(g, Pursuit.SERVE_CENTER, v_rad, spin_phase, 0.85 * alpha, Vector2(1.22, 0.78))
	for i in range(10):
		var a: float = TAU * float(i) / 10.0 - op * (1.4 + 3.0 * u_suck)
		var r_out: float = v_rad * (1.05 + 0.25 * sin(op * 3.0 + float(i)))
		var r_in: float = maxf(2.0, v_rad * 0.22)
		var p_out := Pursuit.SERVE_CENTER + Vector2(cos(a) * 1.15, sin(a) * 0.76) * r_out
		var p_in := Pursuit.SERVE_CENTER + Vector2(cos(a - 0.35) * 1.15, sin(a - 0.35) * 0.76) * r_in
		g.global_alpha = 0.55 * alpha * (0.4 + 0.6 * u_suck)
		g.stroke_round_polyline([p_out, p_in], 1.1, Pact.ICE if i % 2 == 0 else Pact.ACID)
	var lock_flash: float = smoothstep(0.75, 1.0, u_suck) * fade_out
	if lock_flash > 0.01:
		g.global_alpha = 0.45 * lock_flash
		g.disc(Pursuit.SERVE_CENTER.x, Pursuit.SERVE_CENTER.y, lerpf(16.0, 4.0, u_suck), Pact.ACID)
		g.global_alpha = 0.9 * lock_flash
		g.disc(Pursuit.SERVE_CENTER.x, Pursuit.SERVE_CENTER.y, 4.5, "#ffffff")
	g.restore()
	g.global_alpha = 1.0

# Introduce the keys right below the animated serve so the player knows their bindings before Circle #1.
func _bindings(b, r: PongArenaRenderer) -> void:
	var gfx := r.gfx
	var g := r.canvas
	var en := _is_en(r)
	var label := "KEYS / SPACE" if en else "TOUCHES / ESPACE"
	var amount := smoothstep(Pursuit.SPIRAL_END_BEAT - 0.8, Pursuit.SERVE_STRIKE_BEAT + 0.4, b.beat - b.CLICK) if b.phase in ["open", "restart"] else 1.0
	if amount <= 0.0:
		return
	var y := 192.0 + (1.0 - amount) * 10.0
	g.global_alpha = amount
	gfx.rect(146.0, y + 3.0, 108.0, 15.0, Pact.VOID)
	gfx.mid(label, 200.0, y + 6.0, "#ffdeef", 1.1)
	for i in range(2):
		var key := SaveData.key_label(r.game.save.osu_key_1 if i == 0 else r.game.save.osu_key_2)
		var w := clampf(gfx.raw_text_width(key, 2.0) + 14.0, 29.0, 88.0)
		var col := Pact.ICE if i == 0 else MapSelect.PINK
		var x := 146.0 - w if i == 0 else 254.0
		gfx.frame(Rect2(x, y, w, 21.0), col, Pact.VOID, 1.5)
		var size := minf(2.0, (w - 8.0) / maxf(1.0, gfx.raw_text_width(key)))
		gfx.mid(key, x + w * 0.5, y + 10.5 - size * 2.5, "#ffffff", size)
	g.global_alpha = 1.0

func _draw_pause_menu(b, r: PongArenaRenderer) -> void:
	var gfx := r.gfx
	var g := r.canvas
	var en := _is_en(r)
	if b.resume_left > 0.0:
		g.global_alpha = 0.28
		gfx.rect(-28.0, 0.0, 456.0, 256.0, "#04050c")
		g.global_alpha = 1.0
		var count_n: int = maxi(1, ceili(b.resume_left / 0.25))
		gfx.mid(str(count_n), 200.0, 114.0, Pact.ICE, 7.0, "#000000")
		return

	var gt: float = floor(r.now * 20.0)
	var gr: float = fposmod(sin(gt * 31.7) * 43758.5453, 1.0)
	var gx_off: float = (sin(gt * 47.3) * 1.8) if (not b.quiet and gr > 0.78) else 0.0

	g.global_alpha = 0.78
	gfx.rect(-28.0, 0.0, 456.0, 256.0, "#05060f")
	g.global_alpha = 1.0
	_draw_analog_pass(gfx, g, 0.85, r.now, b.quiet)

	var panel := Rect2(66.0 + gx_off * 0.35, 40.0, 268.0, 174.0)
	gfx.frame(panel, MapSelect.PINK if gr <= 0.90 else Pact.ACID, "#0a0d1c", 1.5)
	gfx.rect(panel.position.x + 1.5, panel.position.y + 1.5, panel.size.x - 3.0, 2.0, Pact.ICE)
	gfx.mid("PAUSE", 200.0 + gx_off * 0.3, 50.0, Pact.ICE, 3.2, "#000000")

	var f: OverdriveFight = b.fight
	var boss_rem: int = maxi(0, f.limit(0) - f.score[0]) if f != null else 100
	var boss_max: int = f.limit(0) if f != null else 100
	var pct: int = 0
	if f != null and b.data != null:
		var lap_time: float = f.cheats.mapper.turn_time(f.song_heard_time)
		pct = clampi(roundi((lap_time - b.data.loop_start) / (b.data.end_sec - b.data.loop_start) * 100.0), 0, 100)
	var sub_txt: String = ("%s   //   BOSS %d/%d HP   //   %d%%" if en else "%s   //   BOSS %d/%d PV   //   %d%%") % [Pact.ALIAS, boss_rem, boss_max, pct]
	gfx.mid(sub_txt, 200.0, 74.0, DUST)

	var labels: Array = ["RESUME", "RESTART", "QUIT TO EXTRA"] if en else ["REPRENDRE", "RECOMMENCER", "QUITTER EXTRA"]
	var cols: Array = [Pact.ICE, MapSelect.PINK, Pact.ACID]
	var boxes: Array[Rect2] = b.pause_boxes()
	for i in range(boxes.size()):
		var box: Rect2 = boxes[i]
		var active: bool = i == b.pause_index
		var col: String = cols[i]
		MapSelect._lean(g, box.position.x - 3.0, box.position.y, box.size.x, box.size.y, col if active else "#171c32", 6.0)
		if not active:
			MapSelect._lean(g, box.position.x - 3.0, box.position.y, 3.5, box.size.y, col, 6.0)
		else:
			gfx.draw_raw_text(">", box.position.x + 8.0, box.position.y + 8.0, "#070912", 1.4)
		gfx.mid(labels[i], box.get_center().x, box.position.y + 7.5, "#070912" if active else "#eaf6fa", 1.4)

	var hint: String = "ARROWS / MOUSE : SELECT   -   ENTER / CLICK : CONFIRM" if en else "FLECHES / SOURIS : CHOISIR   -   ENTREE / CLIC : VALIDER"
	gfx.mid(hint, 200.0, 198.0, "#6f7db8")

static func _compute_b01_grade(won: bool, acc: float, misses: int) -> String:
	if not won:
		return "F"
	if acc >= 0.995 and misses == 0:
		return "SS"
	if acc >= 0.94:
		return "S"
	if acc >= 0.86:
		return "A"
	if acc >= 0.76:
		return "B"
	if acc >= 0.64:
		return "C"
	return "D"

func _draw_result_menu(b, r: PongArenaRenderer) -> void:
	var gfx := r.gfx
	var g := r.canvas
	var en := _is_en(r)
	gfx.rect(-28.0, 0.0, 456.0, 256.0, "#06060d")
	if b.data != null and b.data.background != null:
		g.image_smoothing = true
		g.global_alpha = 0.16
		g.draw_image(b.data.background, -28.0, 0.0, 456.0, 256.0)
		g.image_smoothing = false
		g.global_alpha = 1.0
	_draw_analog_pass(gfx, g, 0.9, b.age, b.quiet)

	if b.phase == "error":
		gfx.frame(Rect2(60.0, 68.0, 280.0, 102.0), Pact.ACID, "#0a0d18", 1.5)
		gfx.mid("VAULT / AUDIO FAULT" if en else "ERREUR ARCHIVE / AUDIO", 200.0, 96.0, Pact.ACID, 1.8)
		gfx.mid(Pact.ALIAS, 200.0, 126.0, DUST, 1.2)
		var err_boxes: Array[Rect2] = b.result_boxes()
		var err_labels: Array[String] = ["EXTRA", "MENU"]
		var err_cols: Array[String] = [MapSelect.PINK, BONE]
		for i in range(err_boxes.size()):
			var eb: Rect2 = err_boxes[i]
			var on_e: bool = i == b.result_index
			MapSelect._lean(g, eb.position.x - 3.0, eb.position.y, eb.size.x, eb.size.y, err_cols[i] if on_e else "#171c30", 6.0)
			gfx.mid(err_labels[i], eb.get_center().x, eb.position.y + 7.5, "#070912" if on_e else err_cols[i], 1.4)
		return

	var f: OverdriveFight = b.fight
	var boss_max: int = f.limit(0) if f != null else 100
	var boss_rem: int = maxi(0, boss_max - f.score[0]) if f != null else 100
	var won_f: bool = f != null and boss_rem == 0
	var player_dead: bool = f != null and f.extra_hp <= 0.0
	var hits: Array = [0, 0, 0]
	var max_combo: int = 0
	if f != null and f.cheats.has("mapper"):
		var mc: MapperCheat = f.cheats["mapper"]
		hits = mc.extra_hits
		max_combo = mc.extra_max_combo
	var acc: float = ExtraScore.accuracy(int(hits[0]), int(hits[1]), int(hits[2]))
	var grade: String = _compute_b01_grade(won_f, acc, int(hits[2]))
	var accent: String = MINT if won_f else (Pact.ACID if player_dead else "#ff8a3d")

	# Slanted header banner with verdict & decrypted track metadata.
	MapSelect._lean(g, -36.0, 10.0, 468.0, 48.0, "#121022", 10.0)
	MapSelect._lean(g, -36.0, 10.0, 468.0, 2.0, accent, 10.0)
	var verdict: String
	if won_f:
		verdict = "VICTORY" if en else "VICTOIRE"
	elif player_dead:
		verdict = "DEFEAT" if en else "DEFAITE"
	else:
		verdict = "TIME UP" if en else "TEMPS ECOULE"
	gfx.draw_raw_text(verdict, 18.0, 18.0, accent, 2.6, "#040308")
	var map_title: String = b.data.title if (b.data != null and not b.data.title.is_empty()) else Pact.ALIAS
	gfx.draw_raw_text(MapSelect._cut(gfx, map_title, 224.0), 18.0, 42.0, "#e6f2f5")
	gfx.right(Pact.ALIAS + "  //  SR 12", 382.0, 20.0, Pact.ICE)
	if b.data != null and not b.data.creator.is_empty():
		gfx.right(MapSelect._cut(gfx, b.data.artist + " // " + b.data.creator, 170.0), 382.0, 42.0, DUST)

	# Left column: animated osu!-style accuracy ring & grade letter.
	var ring_col: String = ArcadeGfx.P["sun"] if grade in ["SS", "S"] else (MINT if grade == "A" else (Pact.ICE if grade == "B" else accent))
	var anim_k: float = MapSelect._out(clampf(b.age / 0.65, 0.0, 1.0))
	MapLoader.ring(g, 66.0, 126.0, 39.0, 1.0, "#242238", 4.5)
	MapLoader.ring(g, 66.0, 126.0, 39.0, maxf(0.03, acc) * anim_k, ring_col, 4.5)
	g.line_width = 1.0
	var g_scale: float = 6.0 if grade.length() == 1 else 4.5
	gfx.mid(grade, 66.0, 108.0 if grade.length() == 1 else 112.0, ring_col, g_scale, "#05040a")
	gfx.mid("CLEAR" if won_f else ("FAILED" if en else "ECHEC"), 66.0, 148.0, MINT if won_f else "#ff6e8a")
	var b01_sc: int = f.extra_score.compute_score(won_f, f.hearts) if f != null else 0
	gfx.mid(ExtraScore.fmt_score(b01_sc), 66.0, 173.0, ArcadeGfx.P["sun"] if b01_sc >= 950000 else "#ffffff", 1.35)

	# Right column: Boss HP bar + Accuracy / Max Combo + 300 / 100 / MISS breakdown.
	MapSelect._lean(g, 122.0, 68.0, 258.0, 116.0, "#121324", 8.0)
	MapSelect._lean(g, 122.0, 68.0, 3.0, 116.0, Pact.ICE if won_f else MapSelect.PINK, 8.0)
	gfx.draw_raw_text("BOSS HP" if en else "BOSS PV", 136.0, 76.0, BONE)
	var hp_str: String = ("%d / %d HP" if en else "%d / %d PV") % [boss_rem, boss_max]
	gfx.right(hp_str, 368.0, 76.0, MINT if won_f else "#ffffff", 1.3)
	r._draw_slanted_bar(136.0, 89.0, 232.0, 6.0, float(boss_rem) / float(maxi(1, boss_max)), Pact.ACID, "#ff8ea6", 3.0, false)

	gfx.draw_raw_text("ACCURACY" if en else "PRECISION", 136.0, 104.0, DUST)
	gfx.draw_raw_text("%.1f %%" % (acc * 100.0), 136.0, 115.0, "#ffffff", 2.0)
	gfx.draw_raw_text("MAX COMBO" if en else "COMBO MAX", 262.0, 104.0, DUST)
	gfx.draw_raw_text("%dX" % max_combo, 262.0, 115.0, Pact.ICE if (int(hits[2]) == 0 and int(hits[0]) > 0) else "#ffffff", 2.0)

	gfx.rect(134.0, 136.0, 234.0, 1.0, "#2a2b44")
	var j_labels: Array[String] = ["300", "100", "MISS"]
	var j_cols: Array[String] = [Pact.ICE, MINT, Pact.ACID]
	for i in range(3):
		var jx: float = 138.0 + float(i) * 80.0
		gfx.draw_raw_text(j_labels[i], jx, 144.0, j_cols[i])
		gfx.draw_raw_text(str(int(hits[i])), jx, 156.0, "#ffffff", 2.0)

	# Bottom 3 clickable + keyboard-navigable action buttons: REESSAYER / EXTRA / MENU.
	var r_boxes: Array[Rect2] = b.result_boxes()
	var r_labels: Array = ["RETRY", "EXTRA", "MENU"] if en else ["REESSAYER", "EXTRA", "MENU"]
	var r_cols: Array = [Pact.ICE, MapSelect.PINK, "#a9b6e0"]
	for i in range(r_boxes.size()):
		var rb: Rect2 = r_boxes[i]
		var on_r: bool = i == b.result_index
		var rc: String = r_cols[i]
		MapSelect._lean(g, rb.position.x - 3.0, rb.position.y, rb.size.x, rb.size.y, rc if on_r else "#171c32", 6.0)
		if not on_r:
			MapSelect._lean(g, rb.position.x - 3.0, rb.position.y, 3.5, rb.size.y, rc, 6.0)
		gfx.mid(r_labels[i], rb.get_center().x, rb.position.y + 7.5, "#070912" if on_r else "#eaf6fa", 1.4)

	var footer: String = "ARROWS / MOUSE : SELECT   -   ENTER / CLICK : CONFIRM" if en else "FLECHES / SOURIS : CHOISIR   -   ENTREE / CLIC : VALIDER"
	gfx.mid(footer, 200.0, 234.0, "#6f7db8")

func draw(b, r: PongArenaRenderer) -> void:
	var gfx := r.gfx
	gfx.in_pong = b.phase == "play"
	if b.phase == "play":
		var prev_pause_open: bool = r.pause_open
		if b.paused:
			r.pause_open = true
		r.draw_bonus_fight(b, true)
		r.pause_open = prev_pause_open
		if b.fight != null and b.data != null and not b.data.notes.is_empty() and b.fight.song_heard_time < float(b.data.notes[0]["T"]) - 0.35:
			_bindings(b, r)
		if b.paused:
			_draw_pause_menu(b, r)
		return
	gfx.rect(-28.0, 0.0, 456.0, 256.0, Pact.VOID)
	match b.phase:
		"rules", "loading":
			if b.beat > 6.2:
				pact.scene(b, r)
			_threshold_and_lockout(b, r)
			if b.phase == "loading":
				Pursuit.draw(b, r, skin)
		"launcher":
			pact.scene(b, r)
			Pursuit.draw(b, r, skin)
		"open":
			if b.beat < b.CLICK + 3.0:
				pact.scene(b, r)
			else:
				r.draw_bonus_fight(b, false)
			_breach(b, r)
			_draw_suction_spinner(b, r)
			if b.beat >= b.CLICK + 3.0:
				_bindings(b, r)
			Pursuit.draw(b, r, skin)
		"restart":
			r.draw_bonus_fight(b, false)
			_restart_shutter(b, r)
			_draw_suction_spinner(b, r)
			_bindings(b, r)
			Pursuit.draw(b, r, skin)
		"result", "error":
			_draw_result_menu(b, r)
