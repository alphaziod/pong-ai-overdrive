class_name LegacyGemmaCheat
extends BossCheat

# Direct port of reference-2/maquette-arcade/modeles.js:210-254 (gemma / MODE TELEPHONE).
# Field becomes an unplugged Android phone tilting with incoming balls; battery drains 100 -> 15 -> 1%
# (with 0.3% chance of instant drop at 90/80/70%), then fast charger rescues it at t > 0.86 * LAST.

# By level: how strong the slope is, and how many times it turns over while the ball comes.
const SLOPE: Array[float] = [130.0, 200.0, 290.0, 320.0, 370.0]
const FLIPS: Array[int] = [0, 0, 0, 1, 2]

const PANNE: float = 0.003
const LAST: float = 7.2
const NOSE: float = PI * 0.5

var phone: Dictionary = {}
var force_drop: bool = false

func id() -> String:
	return "gemma"

func start(fight: OverdriveFight) -> void:
	fight.active_cheats["gemma"] = LAST
	fight.active = maxf(fight.active, LAST)
	var prev_k: float = float(phone.get("k", 0.0))
	phone = {
		"k": prev_k,
		"a": 0.0,
		"dir": 1 if fight.rng.next_int(2) != 0 else -1,
		"bat": 100.0,
		"t": 0.0,
		"fell": 0.0,
		"from": 0,
		"charge": 0.0,
		"was": false,
		"has_rate": false,
		"rate": 0.0,
	}
	fight.emit_sfx("power")

func outplayed(_fight: OverdriveFight) -> bool:
	return not phone.is_empty() and float(phone["bat"]) <= 15.0

func clear(_fight: OverdriveFight) -> void:
	phone.clear()

func always(fight: OverdriveFight, dt: float) -> void:
	if phone.is_empty():
		return
	var on: bool = fight.is_cheat_active("gemma")
	var k: float = clampf(float(phone["k"]) + (dt if on else -dt) / 0.4, 0.0, 1.0)
	phone["k"] = k
	if not on:
		var a: float = float(phone["a"])
		phone["a"] = a + (-a) * minf(1.0, dt * 8.0)
		if k <= 0.0:
			phone.clear()

func step(fight: OverdriveFight, dt: float) -> void:
	if phone.is_empty():
		return
	var before: float = float(phone["bat"])
	var pt: float = float(phone["t"]) + dt
	phone["t"] = pt
	phone["fell"] = float(phone["fell"]) - dt
	if pt > LAST * 0.86:
		if float(phone["charge"]) <= 0.0:
			fight.emit_sfx("power")
			fight.emit_glitch(0.25)
		phone["charge"] = float(phone["charge"]) + dt
		phone["bat"] = minf(100.0, before + 190.0 * dt)
	else:
		var drain: float
		if before > 15.0:
			drain = 85.0 / (LAST * 0.48)
		else:
			if not bool(phone["has_rate"]):
				phone["has_rate"] = true
				phone["rate"] = (before - 1.0) / maxf(0.5, LAST * 0.85 - pt)
			drain = float(phone["rate"])
		var bat: float = maxf(1.0, before - drain * dt)
		phone["bat"] = bat
		for q in [90, 80, 70]:
			if before > float(q) and bat <= float(q) and ((force_drop and q == 80) or (not force_drop and fight.extra_rng.next() < PANNE)):
				phone["bat"] = 15.0
				bat = 15.0
				phone["fell"] = 1.3
				phone["from"] = q
				fight.emit_sfx("zap")
				fight.emit_sfx("crush")
				fight.emit_glitch(0.6)
				fight.shake = maxf(fight.shake, 0.5)
		if before > 15.0 and bat <= 15.0:
			fight.emit_sfx("alarm")

	var lead_b: PongBall = null
	for b in fight.balls:
		if fight.coming(b) and (lead_b == null or b.x < lead_b.x):
			lead_b = b
	var was: bool = bool(phone["was"])
	if was and lead_b == null:
		phone["dir"] = 1 if fight.rng.next_int(2) != 0 else -1
	if not was and lead_b != null and pt > 0.5:
		fight.emit_sfx("whoosh")
	phone["was"] = lead_b != null
	if lead_b == null:
		phone["flips"] = 0
	elif int(phone.get("flips", 0)) < FLIPS[fight.level()] and lead_b.x < (270.0 if int(phone.get("flips", 0)) == 0 else 180.0) and fight.ball_left(lead_b) > 0.4:
		phone["flips"] = int(phone.get("flips", 0)) + 1
		phone["dir"] = -int(phone["dir"])
		fight.emit_sfx("whoosh")

	var to_a: float = float(phone["dir"]) if (lead_b != null and pt > 0.4 and float(phone["charge"]) < 0.5) else 0.0
	var a: float = float(phone["a"])
	a += (to_a - a) * minf(1.0, dt * 5.5)
	phone["a"] = a
	var pull: float = SLOPE[fight.level()]
	for q in fight.balls:
		if fight.coming(q):
			q.vy = clampf(q.vy + a * pull * dt, -330.0, 330.0)

static func _box2(g: Canvas2D, x: float, y: float, w: float, h: float, rad: float, c: String) -> void:
	g.set_fill(c)
	g.begin_path()
	g.round_rect(x, y, w, h, rad)
	g.fill()

func wide() -> bool:
	return false

func draw_post_always(fight: OverdriveFight, renderer: PongArenaRenderer, now: float) -> void:
	if phone.is_empty() or not fight.outcome.is_empty() or fight.over or fight.pause_left > 0.0:
		return
	var k_raw: float = float(phone["k"])
	if k_raw <= 0.0:
		return
	var gfx: ArcadeGfx = renderer.gfx
	var g: Canvas2D = renderer.canvas
	var e: float = k_raw * k_raw * (3.0 - 2.0 * k_raw)
	var z: float = 1.0 - 0.2 * e
	var pa: float = float(phone["a"])
	var bat: float = float(phone["bat"])
	var charge: float = float(phone["charge"])
	var pt: float = float(phone["t"])
	var fell: float = float(phone["fell"])
	var low: float = clampf((15.0 - bat) / 14.0, 0.0, 1.0)
	var blink: float = 0.08 if (bat < 4.0 and charge <= 0.0 and fposmod(now * 9.0, 2.0) < 0.6) else 0.0
	var dark: float = (clampf(0.8 - charge * 4.0, 0.0, 0.8) * low) if charge > 0.0 else (low * 0.8 + blink)
	var is_red: bool = bat <= 15.0
	var col_sys: String = "#ff4f5e" if is_red else ("#3dffb0" if charge > 0.0 else "#ffffff")
	var plug: float = clampf((1.0 - charge * 7.0) if charge > 0.0 else (pt * 2.4), 0.0, 1.0)

	g.save()
	g.begin_path()
	g.rect_path(-ArcadeGfx.SIDE, 46.0, ArcadeGfx.WW, 200.0)
	g.clip()
	g.translateXY(200.0, 146.0 - 6.0 * e)
	g.rotateRad(-pa * 0.075 * e)
	g.scaleXY(z, z)

	# USB-C cable unplugging at start / plugging back at end
	if plug < 1.0 and e > 0.3:
		var cx: float = 237.0 + plug * 46.0
		_box2(g, cx + 9.0, -2.5, 60.0, 5.0, 2.0, "#dfe6f5")
		_box2(g, cx, -7.0, 14.0, 14.0, 3.0, "#ffffff")
		_box2(g, cx - 6.0, -4.0, 7.0, 8.0, 1.0, "#9aa7c4")
		if charge > 0.0:
			gfx.light(func() -> void:
				g.global_alpha = 0.5
				gfx.stamp(cx - 3.0, 0.0, 14.0, "#3dffb0")
			)
			g.global_alpha = 1.0

	# Inside screen overlays clipped to (-200, -100, 400, 200)
	g.save()
	g.begin_path()
	g.round_rect(-228.0, -100.0, 456.0, 200.0, 12.0 * e)
	g.clip()

	# Slope arrows
	if absf(pa) > 0.15:
		var d: float = signf(pa)
		g.global_alpha = absf(pa) * 0.2
		g.set_stroke("#8fd0ff")
		g.line_width = 3.0
		var sx: float = -190.0
		while sx < 200.0:
			for i in range(4):
				var u: float = fposmod(now * 46.0 + float(i * 50) + sx, 200.0)
				var sy: float = d * (u - 100.0)
				g.begin_path()
				g.move_to(sx - 8.0, sy - d * 5.0)
				g.line_to(sx, sy + d * 3.0)
				g.line_to(sx + 8.0, sy - d * 5.0)
				g.stroke()
			sx += 46.0
		g.global_alpha = 1.0

	# Low battery dimming + glowing ball indicators
	if dark > 0.0:
		g.global_alpha = clampf(dark, 0.0, 0.88)
		g.set_fill("#000000")
		g.fill_rect(-228.0, -100.0, 456.0, 200.0)
		g.global_alpha = 1.0
		for b in fight.balls:
			var pos: Vector2 = renderer.ball_draw_pos(b)
			g.global_alpha = 0.45 * low
			gfx.stamp(pos.x - 200.0, pos.y - 146.0, 3.0, ArcadeGfx.P["sun"] if b.fire != 0 else ArcadeGfx.N["cy"])
		g.global_alpha = 1.0

	# System status bar
	g.global_alpha = 0.55
	g.set_fill("#05070d")
	g.fill_rect(-228.0, -100.0, 456.0, 14.0)
	g.global_alpha = 1.0
	var dt_now: Dictionary = Time.get_time_dict_from_system()
	var clock_s: String = "%02d:%02d" % [int(dt_now["hour"]), int(dt_now["minute"])]
	gfx.draw_text(clock_s, -212.0, -96.0, "#ffffff")
	for i in range(4):
		gfx.rect(140.0 + float(i * 4), -91.0 - float(i) * 1.6, 3.0, 2.0 + float(i) * 1.6, "#ffffff" if i < 3 else "#5a6580")
	gfx.right("%d %%" % ceili(bat), 188.0, -96.0, col_sys)
	g.set_stroke(col_sys)
	g.line_width = 1.0
	g.begin_path()
	g.round_rect(193.0, -96.5, 18.0, 8.0, 2.0)
	g.stroke()
	gfx.rect(212.0, -94.5, 1.5, 4.0, col_sys)
	_box2(g, 194.5, -95.0, maxf(1.0, 15.0 * bat / 100.0), 5.0, 1.0, col_sys)
	gfx.oval(0.0, -93.0, 3.6, 3.6, 0.0, "#000000")
	gfx.oval(0.8, -93.8, 1.0, 1.0, 0.0, "#2c3f6e")
	g.global_alpha = 0.7
	_box2(g, -34.0, 94.0, 68.0, 2.5, 1.2, "#ffffff")
	g.global_alpha = 1.0

	# Next tilt direction indicator
	if not bool(phone["was"]) and charge <= 0.0 and fposmod(now * 7.0, 2.0) < 1.3:
		var d_next: float = float(phone["dir"])
		_box2(g, -13.0, 62.0, 26.0, 26.0, 13.0, "#1d2a4a")
		g.save()
		g.translateXY(0.0, 75.0)
		g.scaleXY(1.0, d_next)
		g.set_stroke("#ffffff")
		g.line_width = 2.0
		g.begin_path()
		g.move_to(0.0, -7.0)
		g.line_to(0.0, 6.0)
		g.move_to(-5.0, 1.0)
		g.line_to(0.0, 6.0)
		g.line_to(5.0, 1.0)
		g.stroke()
		g.restore()

	# System notifications / fast charge ring
	if fell > 0.0:
		var txt: String = "BATTERIE : %d %%... NON, 15 %%" % int(phone["from"])
		var cw: float = gfx.text_width(txt) + 18.0
		_box2(g, -cw * 0.5, -80.0, cw, 17.0, 6.0, "#f2f5fc")
		gfx.mid(txt, 0.0, -74.0, "#c2182f")
	elif charge > 0.0:
		var ck: float = clampf(bat / 100.0, 0.0, 1.0)
		g.line_width = 6.0
		g.set_stroke("#123c33")
		g.begin_path()
		g.arc(0.0, 0.0, 32.0, 0.0, 6.2832)
		g.stroke()
		g.set_stroke("#3dffb0")
		g.begin_path()
		g.arc(0.0, 0.0, 32.0, -NOSE, -NOSE + 6.2832 * ck)
		g.stroke()
		gfx.mid("%d%%" % roundi(bat), 0.0, -7.0, "#ffffff", 2.0)
		gfx.mid("CHARGE RAPIDE", 0.0, 42.0, "#3dffb0")
	elif bat <= 15.0 and bat > 11.0:
		_box2(g, -68.0, -80.0, 136.0, 17.0, 6.0, "#f2f5fc")
		gfx.mid("BATTERIE FAIBLE : %d %%" % ceili(bat), 0.0, -74.0, "#c2182f")
	elif pt < 1.9 and pt > 0.3:
		_box2(g, -94.0, -82.0, 188.0, 32.0, 7.0, "#f2f5fc")
		gfx.mid("GEMMA VEUT ACCEDER A TA RAQUETTE", 0.0, -77.0, "#1a2340")
		for m in [-1.0, 1.0]:
			_box2(g, m * 42.0 - 26.0, -67.0, 52.0, 13.0, 6.0, "#2f6fe8")
			gfx.mid("OUI", m * 42.0, -63.0, "#ffffff")

	g.restore()
	g.restore()
	g.global_alpha = 1.0
