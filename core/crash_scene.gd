class_name CrashScene
extends RefCounted

# Intentional (owner): the click on OVERDRIVE blows the game up at once, while Bass Roar growls for 3.3 s.
# The screen you clicked breaks and falls, and the word behind it screams: one letter per band of the growl.

const WORD: String = "OVERDRIVE"
const EXTRA_WORD: String = "OVERMAP!!"
const S20_WORD: String = "SYS_404"
const RED: Array[Color] = [Color("#4a0818"), Color("#ff2f4f"), Color("#fff0c8")]
const EXTRA_COLS: Array[Color] = [Color("#2b0418"), Color("#ff0055"), Color("#e8ffff")]
const S20_COLS: Array[Color] = [Color("#280006"), Color("#ff001e"), Color("#ffffff")]
# Loudness of the growl, 0 to 9, 30 values per second from 43.43 s. One line per letter, low to high.
const SCREAM: Array[String] = [
	"288999987775788888888776542202000000001012333325335445555566666666666666665567888899998888878898999",
	"798633100000000122333344333333101344445544444534233445555555555555545555443999876766665435557896868",
	"877799640000000012333443322212100112112311222322344566677777777666666666659977777423446667675464646",
	"223345899999886343112121002333201221012000000211122211100001101122221222216532255445345435543555344",
	"011133324344679999888988999876999888995201002000001100011111111111211000006446777654666656664546655",
	"000000123333434344432333323331233224359999989989876776656773331000000011225343333334333233423522432",
	"000000000222333555455454565669777766789644542122233343234249789778889977888122442223222334320001100",
	"000000324566776667777898788778777788888778888999898786666665665333122334479556654333232322101202100",
	"000012345667777787788888888888888999988989989988888887888887777777777778899666655444332222210000000",
]
const ERRORS: Array[String] = [
	"PITIE.EXE A CESSE DE FONCTIONNER", "ARBITRE : INTROUVABLE", "LIMITE DE VITESSE : AUCUNE",
	"REGLES DU PONG : EFFACEES", "SAUVEGARDE DE TON EGO : ECHEC", "BONNE CHANCE.",
]
const EXTRA_ERRORS: Array[String] = [
	"BEATMAP CORROMPUE", "AR 11  //  VITESSE MAX", "SLIDERS : HORS LIMITES",
	"OVERMAP CRITIQUE DETECTE", "MAPPERATORINATOR NE REPOND PLUS", "NE CLIQUE PAS TROP TARD.",
]
const S20_ERRORS: Array[String] = [
	"404 // MAP INTROUVABLE", "SURVIE : 0.00 %", "SYS_404 : VERROUILLE",
	"AUCUNE ISSUE DETECTEE", "NE REGARDE PAS DERRIERE TOI.", "5:39. BONNE CHANCE.",
]
const SPOTS: Array[Vector2] = [Vector2(24, 34), Vector2(236, 168), Vector2(196, 58), Vector2(18, 150), Vector2(150, 206), Vector2(90, 96)]
const TILE := Vector2(24.0, 16.0)

static func _hash(i: int, s: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(s) * 78.233) * 43758.5453, 1.0)

static func level(t: float, letter: int) -> float:
	var at: float = clampf(t * 30.0, 0.0, 97.99)
	var row: String = SCREAM[letter]
	return lerpf(float(row[int(at)]), float(row[int(at) + 1]), fposmod(at, 1.0)) / 9.0

static func loud(t: float) -> float:
	var sum: float = 0.0
	for i in range(9):
		sum += level(t, i)
	return sum / 9.0

static func draw(r: PongArenaRenderer, fight: OverdriveFight) -> void:
	if fight.s20_crash:
		_draw_s20(r, fight)
		return
	if fight.extra_rush:
		_draw_extra(r, fight)
		return
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var t: float = maxf(0.0, fight.song_time - fight.song_from)
	var left: float = fight.drop_time - fight.song_time
	var calm: bool = r.game.light_mode
	var power: float = loud(t) * (0.25 if calm else 1.0)
	var tick: int = int(t * 24.0)
	g.save()
	var shake: float = power * float(r.game.save.fx_shake) / 100.0
	g.translateXY((_hash(tick, 1) - 0.5) * 16.0 * shake, (_hash(tick, 2) - 0.5) * 12.0 * shake)
	g.set_fill("#0a0209")
	g.fill_rect(-44.0, -12.0, 488.0, 280.0)
	var last: bool = t >= OverdriveFight.CRASH_HITS[8]
	if not last:
		_scream(g, gfx, t, tick, power, WORD, RED)
	_shards(g, r, t, tick, power)
	_errors(g, gfx, t, tick, power, ERRORS)
	if last: # the last four hits: nothing left but the word
		_scream(g, gfx, t, tick, power, WORD, RED)
	g.restore()
	for i in range(2 if calm else 3 + int(power * 8.0)):
		g.add_copy_strip(floorf(_hash(i, tick) * 236.0), 3.0 + floorf(_hash(i, tick + 1) * 22.0), roundf((_hash(i, tick + 2) - 0.5) * 120.0 * power))
	if left < 0.06: # one breath of black, then the drop
		gfx.rect(-28.0, 0.0, 456.0, 256.0, "#05060f")
		gfx.rect(200.0 - 3800.0 * left, 127.0, 7600.0 * left, 2.0, "#ffffff")

# Soft glitchy reboot sequence for replaying after a Game Over:
# clearly shows the game rebooting in a glitched way without the violent Bass Roar shatter!
static func draw_reboot(r: PongArenaRenderer, fight: OverdriveFight) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var t: float = maxf(0.0, fight.reboot_t)
	var u: float = clampf(t / OverdriveFight.REBOOT_LEN, 0.0, 1.0)
	var extra: bool = fight.extra_rush
	var tick: int = int(t * 20.0)
	var calm: bool = r.game.light_mode
	var bg_col: String = "#08030f" if extra else "#050814"
	var acc_col: String = "#ff2a9d" if extra else ArcadeGfx.N["cy"]
	var acc2_col: String = "#00eeff" if extra else "#ff2f4f"

	g.set_fill(bg_col)
	g.fill_rect(-44.0, -12.0, 488.0, 280.0)

	# Phase 1 (0.0 -> 0.34): previous screen softly glitches and collapses into reboot
	if u < 0.34 and r.crash_tex != null:
		var k: float = 1.0 - u / 0.34
		var squeeze: float = lerpf(0.08, 1.0, k * k)
		var draw_h: float = 256.0 * squeeze
		var draw_y: float = (256.0 - draw_h) * 0.5
		g.global_alpha = 0.72 * k
		g.draw_image(r.crash_tex, -ArcadeGfx.SIDE, draw_y, ArcadeGfx.WW, draw_h)
		g.global_alpha = 1.0
		if not calm:
			for i in range(3):
				g.add_copy_strip(floorf(_hash(i, tick) * 236.0), 3.0 + floorf(_hash(i, tick + 3) * 10.0), roundf((_hash(i, tick + 5) - 0.5) * 32.0 * (1.0 - k)))

	# Subtle CRT scanlines
	g.set_fill("#140920" if extra else "#0b132b")
	for sy in range(0, 256, 4):
		if _hash(sy, tick / 3) > 0.35:
			g.fill_rect(-44.0, float(sy), 488.0, 1.0)

	# Faint glitched boss silhouette during reboot
	if u >= 0.18 and u < 0.88:
		var face: Texture2D = gfx.get_img("mapper" if extra else fight.ai_id)
		if face != null:
			var fk: float = sin(clampf((u - 0.18) / 0.70, 0.0, 1.0) * PI)
			g.global_alpha = (0.14 if extra else 0.10) * fk
			var jx: float = (_hash(tick, 17) - 0.5) * (6.0 if not calm else 1.5)
			g.draw_image(face, 146.0 + jx, 74.0, 108.0, 108.0)
			g.global_alpha = 1.0

	# Phase 2 (0.16 -> 0.88): clean buggy terminal reboot window with glitching progress bar
	if u >= 0.16 and u < 0.88:
		var box_a: float = clampf((u - 0.16) / 0.12, 0.0, 1.0) * clampf((0.88 - u) / 0.10, 0.0, 1.0)
		var prog: float = clampf((u - 0.22) / 0.60, 0.0, 1.0)
		# Slight intentional glitch stutter on the progress readout
		var stutter: float = -0.04 if (_hash(tick, 41) > 0.84 and prog < 0.92) else 0.0
		var show_p: float = clampf(prog + stutter, 0.0, 1.0)
		var pct: int = int(roundf(show_p * 100.0))
		var gx: float = ((_hash(tick, 29) - 0.5) * 3.5) if (not calm and _hash(tick, 31) > 0.72) else 0.0
		g.global_alpha = box_a
		if absf(gx) > 0.5:
			g.global_alpha = box_a * 0.40
			gfx.rect(86.0 - gx, 86.0, 228.0, 82.0, acc2_col)
			gfx.rect(86.0 + gx, 86.0, 228.0, 82.0, acc_col)
			g.global_alpha = box_a
		gfx.frame(Rect2(86.0 + gx * 0.4, 86.0, 228.0, 82.0), acc_col, "#0c071a" if extra else "#080f22")
		gfx.rect(87.0 + gx * 0.4, 87.0, 226.0, 14.0, "#1c0929" if extra else "#0f1c3b")
		var hdr_s: String = ("REBOOT // MAPPERATOR" if extra else "REBOOT // OVERDRIVE")
		gfx.draw_text(hdr_s, 94.0 + gx * 0.4, 91.0, acc_col)
		gfx.right("%d %%" % pct, 306.0, 91.0, "#ffffff")
		var l1: String = "> RELOAD BEATMAP..." if extra else "> REBOOT SESSION..."
		var l2: String = ("> AR 11 // SYNC [OK]" if prog > 0.55 else "> SYNC ARENA...") if extra else ("> ARENE PRETE [OK]" if prog > 0.55 else "> RECONNEXION BOSS...")
		gfx.draw_text(l1, 96.0, 110.0, "#cfd8f6")
		gfx.draw_text(l2, 96.0, 122.0, "#3dffb0" if prog > 0.55 else "#8ea2d6")
		# Glitchy segmented bar
		gfx.rect(96.0, 142.0, 208.0, 12.0, "#191230" if extra else "#101a38")
		var fill_w: float = 204.0 * show_p
		gfx.rect(98.0, 144.0, fill_w, 8.0, acc_col)
		if fill_w > 6.0 and not calm and _hash(tick, 53) > 0.65:
			gfx.rect(98.0 + fill_w - 6.0, 144.0, 6.0, 8.0, acc2_col)
		g.global_alpha = 1.0
		if not calm and _hash(tick, 61) > 0.72:
			g.add_copy_strip(floorf(86.0 + _hash(tick, 67) * 82.0), 2.0, roundf((_hash(tick, 73) - 0.5) * 18.0))

	# Phase 3 (0.88 -> 1.0): clean CRT power-on horizontal flash straight into the arena
	if u >= 0.88:
		var fk2: float = (u - 0.88) / 0.12
		var bar_h: float = lerpf(2.0, 260.0, fk2 * fk2)
		g.global_alpha = 1.0 - fk2 * 0.85
		gfx.rect(-44.0, 128.0 - bar_h * 0.5, 488.0, bar_h, acc2_col if fk2 < 0.45 else "#ffffff")
		g.global_alpha = 1.0

# Intentional (owner, 2026-12-27): Mode Extra Mapperatorinator opening — an even more unsettling, extreme Overdrive crash
# with a looming light-horror glitched Mapperatorinator behind the shattered screen, plus violently bugged hitcircles & sliders.
static func _draw_extra(r: PongArenaRenderer, fight: OverdriveFight) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var t: float = maxf(0.0, fight.song_time - fight.song_from)
	var left: float = fight.drop_time - fight.song_time
	var calm: bool = r.game.light_mode
	var power: float = loud(t) * (0.3 if calm else 1.0)
	var tick: int = int(t * 28.0)
	var last: bool = t >= OverdriveFight.CRASH_HITS[8]
	g.save()
	var shake: float = (0.35 + power) * float(r.game.save.fx_shake) / 100.0
	g.translateXY((_hash(tick, 1) - 0.5) * 22.0 * shake, (_hash(tick, 2) - 0.5) * 16.0 * shake)
	# Pitch-dark blood-violet analog horror void
	var flash_inv: bool = not calm and t >= OverdriveFight.CRASH_HITS[5] and _hash(tick, 71) > 0.91
	g.set_fill("#240212" if flash_inv else "#050108")
	g.fill_rect(-44.0, -12.0, 488.0, 280.0)
	# Subtle analog horror CRT scanlines & dark crimson vignette
	g.set_fill("#140310")
	for sy in range(0, 256, 4):
		if _hash(sy, tick / 2) > 0.25:
			g.fill_rect(-44.0, float(sy), 488.0, 1.0)
	# 1. Looming light-horror glitched Mapperatorinator behind everything
	_horror_mapper(g, gfx, t, tick, power, calm, flash_inv)
	# 2. Bugged / corrupted osu! sliders & hitcircles snapping across the void
	_corrupted_osu(g, gfx, t, tick, power, calm)
	# 3. Screaming OVERMAP!! behind the shattering menu shards
	if not last:
		_scream(g, gfx, t, tick, power, EXTRA_WORD, EXTRA_COLS)
	_shards(g, r, t, tick, power * 1.15)
	_errors(g, gfx, t, tick, power, EXTRA_ERRORS)
	if last:
		# Final 4 hits: giant horror Mapper + bugged circles + screaming OVERMAP!!
		_horror_mapper(g, gfx, t, tick, 1.0, calm, flash_inv)
		_corrupted_osu(g, gfx, t, tick, 1.0, calm)
		_scream(g, gfx, t, tick, power, EXTRA_WORD, EXTRA_COLS)
	# Eerie staring eyes cutting right through the glitch chaos
	if t >= OverdriveFight.CRASH_HITS[2]:
		_horror_eyes(g, gfx, t, tick, power, flash_inv)
	g.restore()
	# Heavy horizontal analog-horror screen tears
	for i in range(3 if calm else 6 + int(power * 11.0)):
		g.add_copy_strip(floorf(_hash(i, tick) * 240.0), 2.0 + floorf(_hash(i, tick + 1) * 24.0), roundf((_hash(i, tick + 2) - 0.5) * 170.0 * (0.4 + power)))
	if left < 0.07:
		gfx.rect(-44.0, 0.0, 488.0, 256.0, "#040108")
		gfx.rect(200.0 - 4200.0 * left, 126.0, 8400.0 * left, 3.0, "#ff0066")
		gfx.rect(200.0 - 3200.0 * left, 127.0, 6400.0 * left, 1.0, "#00eeff")

# Ultra-horror Final Boss (Stage 20) Big Overdrive crash: pitch-black blood abyss, smooth dark-crimson pulses (no harsh strobe!),
# 24-slice distorted Mapperatorinator, multiple hollow staring eyes emerging from the void, corrupted 404/666 circles,
# and screaming SYS_404 across the Bass Roar bands.
static func _draw_s20(r: PongArenaRenderer, fight: OverdriveFight) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var t: float = maxf(0.0, fight.song_time - fight.song_from)
	var left: float = fight.drop_time - fight.song_time
	var calm: bool = r.game.light_mode
	var power: float = loud(t) * (0.3 if calm else 1.0)
	var tick: int = int(t * 28.0)
	var last: bool = t >= OverdriveFight.CRASH_HITS[8]
	g.save()
	var shake: float = (0.40 + power * 1.15) * float(r.game.save.fx_shake) / 100.0
	g.translateXY((_hash(tick, 1) - 0.5) * 24.0 * shake, (_hash(tick, 2) - 0.5) * 18.0 * shake)
	# Smooth dark-crimson void driven by Bass Roar loudness (zero blinding white/negative strobes)
	var pulse_bg: Color = Color("#020004").lerp(Color("#1d0009"), power * (0.35 if calm else 0.78))
	g.set_fill(pulse_bg)
	g.fill_rect(-44.0, -12.0, 488.0, 280.0)
	# Subtle analog-horror scanlines & deep crimson VHS tracking bars
	g.set_fill("#130007")
	for sy in range(0, 256, 3):
		if _hash(sy, tick / 2) > 0.28:
			g.fill_rect(-44.0, float(sy), 488.0, 1.0)
	if not calm:
		for bi in range(3):
			var by: float = fmod(t * (75.0 + float(bi) * 43.0) + _hash(bi, 91) * 256.0, 256.0)
			g.global_alpha = 0.14 + 0.14 * power
			gfx.rect(-44.0, by, 488.0, 2.0, "#7a001e" if bi % 2 == 0 else "#3b0014")
		g.global_alpha = 1.0
	# 1. Giant violently sliced crimson-horror Mapperatorinator looming closer
	_horror_s20_face(g, gfx, t, tick, power, calm)
	# 2. Corrupted blood-red osu! hitcircles & snapping void sliders
	_corrupted_osu(g, gfx, t, tick, power * 1.1, calm)
	# 3. Screaming SYS_404 behind shattered Song Select shards
	if not last:
		_scream(g, gfx, t, tick, power * 1.05, S20_WORD, S20_COLS)
	_shards(g, r, t, tick, power * 1.2)
	_errors(g, gfx, t, tick, power * 1.05, S20_ERRORS)
	if last:
		_horror_s20_face(g, gfx, t, tick, 0.95, calm)
		_corrupted_osu(g, gfx, t, tick, 1.0, calm)
		_scream(g, gfx, t, tick, power * 1.1, S20_WORD, S20_COLS)
	# 4. Swarm of eerie staring hollow eyes emerging from the darkness!
	if t >= OverdriveFight.CRASH_HITS[1]:
		_horror_eyes(g, gfx, t, tick, power * 1.1, false)
	if t >= OverdriveFight.CRASH_HITS[4]:
		const WATCHERS: Array[Vector2] = [Vector2(56, 52), Vector2(344, 58), Vector2(62, 206), Vector2(338, 200)]
		for wi in range(WATCHERS.size()):
			if t < OverdriveFight.CRASH_HITS[mini(4 + wi, 9)]:
				continue
			var wp: Vector2 = WATCHERS[wi] + Vector2((_hash(tick + wi, 81) - 0.5) * 5.0 * power, (_hash(tick + wi, 82) - 0.5) * 3.5 * power)
			var blink_w: bool = _hash(wi * 17 + tick / 3, 83) > 0.14
			if not blink_w:
				continue
			for sgn in [-1.0, 1.0]:
				var ex: float = wp.x + sgn * 13.0
				var ey: float = wp.y
				g.global_alpha = 0.90
				gfx.rect(ex - 7.0, ey - 4.0, 14.0, 8.0, "#020004")
				gfx.rect(ex - 6.0, ey - 1.0, 12.0, 2.0, "#d60024")
				gfx.stamp(ex, ey, 2.1 + power * 1.0, "#ff4466" if _hash(tick / 2 + wi, 85) > 0.55 else "#ff0022")
		g.global_alpha = 1.0
	g.restore()
	for i in range(4 if calm else 8 + int(power * 11.0)):
		g.add_copy_strip(floorf(_hash(i, tick) * 244.0), 2.0 + floorf(_hash(i, tick + 1) * 24.0), roundf((_hash(i, tick + 2) - 0.5) * 195.0 * (0.4 + power)))
	if left < 0.08:
		gfx.rect(-44.0, 0.0, 488.0, 256.0, "#020004")
		gfx.rect(200.0 - 4400.0 * left, 126.0, 8800.0 * left, 3.0, "#d90026")

static func _horror_s20_face(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, calm: bool) -> void:
	var face: Texture2D = gfx.get_img("mapper")
	if face == null:
		return
	var grow_k: float = clampf(t / 2.6, 0.0, 1.0)
	# Looms all the way into the camera (150 -> 360 px!)
	var size: float = lerpf(150.0, 360.0, grow_k * grow_k) * (1.0 + 0.10 * power)
	var cx: float = 200.0 + (_hash(tick, 13) - 0.5) * 18.0 * power
	var cy: float = 128.0 + (_hash(tick, 14) - 0.5) * 14.0 * power
	var x0: float = cx - size * 0.5
	var y0: float = cy - size * 0.5
	var slices: int = 12 if calm else 24
	var tw: float = float(face.get_width())
	var th: float = float(face.get_height())
	var sh_src: float = th / float(slices)
	var sh_dst: float = size / float(slices)
	g.image_smoothing = true
	var core_col: Color = Color("#8f0020").lerp(Color("#d4002f"), power)
	for s in range(slices):
		var tear: float = (_hash(s * 9 + tick, 21) - 0.5) * (50.0 if _hash(s, tick) > 0.64 else 11.0) * (0.4 + power)
		var src_s: int = (s + int(_hash(s, tick / 2) * 5.0)) % slices if (_hash(s, tick + 5) < 0.22 * power) else s
		var sy_src: float = float(src_s) * sh_src
		var sy_dst: float = y0 + float(s) * sh_dst
		for layer in [[-8.0 * (0.45 + power), Color("#e60026"), 0.55], [7.0 * (0.45 + power), Color("#00b8d4"), 0.26], [0.0, core_col, 0.88 * (0.62 + 0.38 * grow_k)]]:
			g.global_alpha = float(layer[2])
			g.draw_image_region_tinted(face, 0.0, sy_src, tw, sh_src, x0 + tear + float(layer[0]), sy_dst, size, sh_dst + 0.6, layer[1])
	g.image_smoothing = false
	# Huge hollow sockets pouring crimson pixel-tears down the entire viewport!
	if t >= OverdriveFight.CRASH_HITS[2]:
		for side in [-1.0, 1.0]:
			var ex: float = cx + side * size * 0.165
			var ey: float = cy - size * 0.055
			g.global_alpha = 0.94
			gfx.rect(ex - 16.0, ey - 11.0, 32.0, 22.0, "#020004")
			for drip in range(5):
				var dx: float = ex - 12.0 + float(drip) * 6.0
				var dh: float = 30.0 + grow_k * 145.0 * (0.5 + 0.5 * _hash(drip + tick / 2, 61 if side < 0.0 else 62))
				gfx.rect(dx, ey + 9.0, 3.0, dh, "#d90024" if drip % 2 == 0 else "#4a0010")
			gfx.stamp(ex, ey, 3.6 + power * 2.0, "#ff4d6d" if _hash(tick / 2, 66) > 0.65 else "#ff0022")
	g.global_alpha = 1.0

# Continuous 2.25s A->B->C->D->E->F River-to-Sea Boss Intro into Stage 20 0:00 (2-Key):
# A (0.00->0.34s): Picks up directly from _draw_s20's crimson horizontal singularity at (200, 128), slicing open
#                  into cinematic letterbox bars and unveiling the S20 cover + Mapperatorinator chromatic crest.
# B (0.30->0.96s): Slanted SYS_404 crest locks in; twin crimson/cyan energy rails converge inward to charge a central core prism.
# C (0.94->1.54s): Charged banner rails physically split and morph along curved arcs to forge the real 2-Key HUD
#                  (right rails -> [K1]/[K2] keycaps at (396, 104/136); left rail -> 100/100 HP bar at (-22, 15);
#                  retracting letterbox deposits header, 100.0% accuracy & bottom prompt; BuiltCursor assembles on skin_canvas).
# D (1.36->1.80s): Central core prism launches along a Bezier arc from (200, 128) directly onto Note #1's head (237.0, 77.6).
# E->F (1.80->2.25s): Synced to song.wav's 0.000->0.449s pre-roll! Carves Note #1's real 1023.5px opening slider across the
#                  playfield while contracting Note #1's real osu-ring at exact C1-continuous AR 9.5 velocity into c=0.449s.
static func draw_s20_intro(r: PongArenaRenderer, fight: OverdriveFight, now: float) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var skin: Canvas2D = r.skin_canvas()
	var dur: float = OverdriveFight.S20_INTRO_LEN
	var pre_roll: float = OverdriveFight.S20_INTRO_PRE_ROLL
	var t: float = clampf(fight.s20_intro_t, 0.0, dur)
	var calm: bool = r.game.light_mode
	var fx_pulse: bool = r.game == null or r.game.save == null or r.game.save.fx_pulse
	var tick: int = int(now * 28.0)
	var mc: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat if fight != null else null
	var n0: Dictionary = mc.get_s20_opening_note() if mc != null else {}
	var n0_pos: Vector2 = Vector2(float(n0["x"]), float(n0["y"])) if not n0.is_empty() else MapperCheat.s20_first_note_pos()
	var n0_col: String = str(n0.get("c", "#b99bf6"))
	var n0_r: float = (54.4 - 4.48 * MapperCheat.S20_CS) * MapperCheat.OSU
	var pre_ar: float = 1.2 - 0.15 * (MapperCheat.AR - 5.0)
	var n0_T: float = float(n0.get("T", 0.974))
	var handoff_c: float = maxf(0.0, n0_T - pre_ar)
	var song_c: float = float(mc.s20["time"]) if (mc != null and not mc.s20.is_empty() and fight.s20_intro_song_live) else clampf(t - (dur - handoff_c), 0.0, handoff_c)

	var rip_u: float = smoothstep(0.02, 0.34, t)
	var charge_u: float = smoothstep(0.34, 0.94, t)
	var part_u: float = smoothstep(0.94, 1.44, t)
	var forge_u: float = smoothstep(0.96, 1.56, t)
	var settle_u: float = smoothstep(dur - 0.65, dur, t)
	var box_h: float = lerpf(0.0, 24.0, smoothstep(0.05, 0.28, t)) * (1.0 - smoothstep(1.16, 1.70, t))

	# 1. Exact gameplay base fill (#05040b) + S20 cover landing SUB-PIXEL EXACT on draw_s20_background(c=handoff_c, full=true)!
	g.set_fill("#05040b")
	g.fill_rect(-44.0, -12.0, 488.0, 280.0)
	var bg_tex: Texture2D = gfx.imgs.get("s20-bg")
	if bg_tex != null:
		var prog: float = smoothstep(0.0, dur, t)
		var end_t_bg: float = song_c if fight.s20_intro_song_live else handoff_c
		var target_z: float = 1.055 + 0.014 * sin(end_t_bg * 0.28)
		var target_xf: float = 0.5 + 0.43 * sin(end_t_bg * 0.19)
		var target_yf: float = 0.5 + 0.18 * cos(end_t_bg * 0.24)
		var target_glow: float = 0.0
		if fx_pulse and mc != null:
			var beat_g: Vector2 = mc.beat_grid(end_t_bg)
			var ph_g: float = (end_t_bg - beat_g.x) / maxf(0.1, beat_g.y)
			target_glow = 0.5 + 0.5 * cos(TAU * ph_g)
		var target_a: float = 0.26 + 0.012 * target_glow
		var z: float = lerpf(1.22, target_z, prog)
		var bw: float = float(bg_tex.get_width()) / z
		var bh: float = 256.0 * bw / ArcadeGfx.WW
		var bx: float = (float(bg_tex.get_width()) - bw) * lerpf(0.50, target_xf, prog)
		var by: float = (float(bg_tex.get_height()) - bh) * lerpf(0.50, target_yf, prog)
		var bg_a: float = lerpf(lerpf(0.18, 0.42, rip_u), target_a, settle_u)
		g.image_smoothing = true
		g.global_alpha = bg_a
		g.draw_image_region(bg_tex, bx, by, bw, bh, -ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, 256.0)
		g.image_smoothing = false
		g.global_alpha = 1.0
	# Fade in S20 storyboard during Stage E->F so storyboard is already live at exact 0.82 alpha on handoff frame
	if mc != null and not mc.s20.is_empty() and t >= dur - pre_roll:
		var sb_a: float = smoothstep(dur - pre_roll, dur, t)
		if sb_a > 0.01:
			g.global_alpha = 0.82 * sb_a
			mc.s20.sb.draw(g, song_c - MapperCheat.LAG, true)
			g.global_alpha = 1.0

	# 2. Atmospheric dual-core glow that condenses into the central prism as the rails charge
	var glow_a: float = rip_u * (1.0 - part_u)
	if glow_a > 0.02:
		gfx.light(func() -> void:
			g.global_alpha = 0.11 * glow_a
			g.disc(200.0, 128.0, lerpf(145.0, 95.0, charge_u), "#ff0044")
			g.global_alpha = 0.08 * glow_a
			g.disc(200.0, 128.0, lerpf(92.0, 56.0, charge_u), "#00eeff")
		)
		g.global_alpha = 1.0

	# 3. Mapperatorinator chromatic silhouette emerging from the rift, then parting right with the rails
	var face: Texture2D = gfx.get_img("mapper")
	if face != null and t >= 0.12 and part_u < 0.99:
		var fk: float = smoothstep(0.12, 0.44, t) * (1.0 - part_u)
		var fsz: float = lerpf(182.0, 146.0, smoothstep(0.12, 0.48, t))
		var fx: float = lerpf(336.0, 274.0, smoothstep(0.12, 0.48, t)) + part_u * 125.0
		g.image_smoothing = true
		g.global_alpha = 0.34 * fk
		g.draw_image_region_tinted(face, 0.0, 0.0, float(face.get_width()), float(face.get_height()), fx - fsz * 0.5 - 3.0, 128.0 - fsz * 0.5, fsz, fsz, Color("#ff0033"))
		g.global_alpha = 0.22 * fk
		g.draw_image_region_tinted(face, 0.0, 0.0, float(face.get_width()), float(face.get_height()), fx - fsz * 0.5 + 3.0, 128.0 - fsz * 0.5, fsz, fsz, Color("#00eeff"))
		g.image_smoothing = false
		g.global_alpha = 1.0

	# 4. Stage B->C (0.30 -> 1.44s): Slanted SYS_404 Crest + Converging Dual-Rail Charge into Central Core Prism
	if t >= 0.30 and part_u < 0.99:
		var slam: float = clampf((t - 0.30) / 0.14, 0.0, 1.0)
		var imp: float = pow(1.0 - slam, 2.0)
		var card_a: float = slam * (1.0 - part_u)
		var split_d: float = part_u * part_u * 270.0
		var jx: float = ((_hash(tick, 31) - 0.5) * (7.0 * imp + 0.6)) if (not calm and part_u < 0.08) else 0.0
		var jy: float = ((_hash(tick, 32) - 0.5) * (4.5 * imp + 0.4)) if (not calm and part_u < 0.08) else 0.0
		g.save()
		g.translateXY(200.0, 128.0)
		g.rotateRad(-0.065)
		g.global_alpha = 0.88 * card_a
		gfx.rect(-260.0 - split_d, -36.0, 520.0, 36.0, "#090110")
		gfx.rect(-260.0 - split_d, -36.0, 520.0, 2.5, "#ff0044")
		gfx.rect(-260.0 + split_d, 0.0, 520.0, 36.0, "#090110")
		gfx.rect(-260.0 + split_d, 33.5, 520.0, 2.5, "#00eeff")
		# Live dual-current energy pulses racing inward from both outer edges along the rails to charge (0, 0)
		if charge_u > 0.01 and part_u < 0.45:
			var span_in: float = lerpf(230.0, 0.0, charge_u)
			var plen: float = lerpf(36.0, 96.0, charge_u)
			g.global_alpha = card_a * 0.95
			gfx.rect(-span_in - plen, -36.0, plen, 3.0, "#ffd23f" if charge_u > 0.8 else "#ffffff")
			gfx.rect(span_in, 33.0, plen, 3.0, "#ffd23f" if charge_u > 0.8 else "#ffffff")
		g.restore()
		var title_s: float = 4.0 + 1.6 * imp
		var ty: float = 100.0 + jy - imp * 5.0
		g.global_alpha = 0.62 * card_a
		gfx.mid("SYS_404", 200.0 - 2.5 - jx - split_d * 0.72, ty, "#00eeff", title_s)
		gfx.mid("SYS_404", 200.0 + 2.5 + jx + split_d * 0.72, ty, "#ff0033", title_s)
		g.global_alpha = card_a
		gfx.mid("SYS_404", 200.0 + jx * 0.3, ty, "#ffffff", title_s)
		gfx.mid("PONG  X  OSU! 2-KEY", 200.0, 138.0 + part_u * 20.0, "#ffd23f", 1.5)
		if t >= 0.46:
			var k_in: float = smoothstep(0.46, 0.76, t)
			g.global_alpha = k_in * (1.0 - part_u)
			var lx: float = lerpf(-130.0, 22.0, k_in) - part_u * 145.0
			var rx_tag: float = lerpf(430.0, 274.0, k_in) + part_u * 145.0
			gfx.rect(lx, 54.0, 134.0, 16.0, "#190312")
			gfx.rect(lx, 54.0, 3.0, 16.0, "#ff0033")
			gfx.draw_raw_text("FINAL BOSS // 20/20", lx + 8.0, 59.0, "#ff4d79")
			gfx.rect(rx_tag, 54.0, 108.0, 16.0, "#051824")
			gfx.rect(rx_tag + 105.0, 54.0, 3.0, 16.0, "#00eeff")
			gfx.draw_raw_text("SOURCE UNKNOWN", rx_tag + 10.0, 59.0, "#ffd23f")
		g.global_alpha = 1.0

	# 5. Stage C->F (0.96 -> 2.25s): Causal HUD Forging — Banner Rails Split & Physically Morph Into the Real 2-Key HUD!
	if forge_u > 0.005:
		var ease_f: float = 1.0 - pow(1.0 - forge_u, 3.0)
		var k1_lbl: String = SaveData.key_label(r.game.save.osu_key_1) if (r.game != null and r.game.save != null) else "W"
		var k2_lbl: String = SaveData.key_label(r.game.save.osu_key_2) if (r.game != null and r.game.save != null) else "X"
		var rx_live: Dictionary = mc.rx if (mc != null and not mc.rx.is_empty()) else {}

		# 5a) Right banner rails detach at (254, 96/156) and morph shape (76x5 -> 26x26) along Bezier arcs into [K1] & [K2] at (396, 104/136)!
		var dock_k: float = sin(clampf((t - 1.48) / 0.20, 0.0, 1.0) * PI)
		for ki in range(2):
			var start_k := Vector2(254.0, 96.0 if ki == 0 else 156.0)
			var ctrl_k := Vector2(342.0, 68.0 if ki == 0 else 184.0)
			var end_k := Vector2(396.0 + 13.0, 104.0 + 13.0 + float(ki) * 32.0)
			var kp: Vector2 = MapperCheat._quad_bezier(start_k, ctrl_k, end_k, ease_f)
			var kw: float = lerpf(76.0, 26.0, ease_f)
			var kh: float = lerpf(5.0, 26.0, ease_f)
			var kcol: String = "#00eeff" if ki == 0 else "#ff66ab"
			var klbl: String = k1_lbl if ki == 0 else k2_lbl
			if forge_u < 0.96:
				for gw in range(1, 4):
					var gu: float = maxf(0.0, forge_u - float(gw) * 0.055)
					var ge: float = 1.0 - pow(1.0 - gu, 3.0)
					var gp: Vector2 = MapperCheat._quad_bezier(start_k, ctrl_k, end_k, ge)
					g.global_alpha = 0.24 * (1.0 - float(gw) / 4.0) * sin(forge_u * PI)
					gfx.rect(gp.x - lerpf(76.0, 26.0, ge) * 0.5, gp.y - lerpf(5.0, 26.0, ge) * 0.5, lerpf(76.0, 26.0, ge), lerpf(5.0, 26.0, ge), kcol)
			var is_h: bool = bool(rx_live.get("key_held", [false, false])[ki])
			var fl_k: float = float(rx_live.get("key_flash", [0.0, 0.0])[ki])
			var cnt_s: String = str(int(rx_live.get("key_count", [0, 0])[ki]))
			if dock_k > 0.01:
				var dp: float = 3.2 * dock_k
				g.global_alpha = 0.36 * dock_k
				gfx.rect(kp.x - kw * 0.5 - dp, kp.y - kh * 0.5 - dp, kw + dp * 2.0, kh + dp * 2.0, kcol)
			g.global_alpha = clampf(forge_u * 1.4, 0.0, 1.0)
			gfx.rect(kp.x - kw * 0.5, kp.y - kh * 0.5, kw, kh, "#ffffff" if is_h else kcol)
			var inner_u: float = smoothstep(0.32, 0.88, ease_f)
			if inner_u > 0.01:
				g.global_alpha = inner_u
				gfx.rect(kp.x - kw * 0.5 + 2.0, kp.y - kh * 0.5 + 2.0, maxf(1.0, kw - 4.0), maxf(1.0, kh - 4.0), kcol if (is_h or fl_k > 0.35) else "#120a24")
				gfx.draw_raw_text(klbl, kp.x - gfx.raw_text_width(klbl) * 0.5, kp.y - 8.0, "#090612" if is_h else "#ffffff")
				gfx.draw_raw_text(cnt_s, kp.x - gfx.raw_text_width(cnt_s) * 0.5, kp.y + 2.0, "#090612" if is_h else "#c8d0f0")

		# 5b) Left banner rail detaches from (124, 96) and arcs up-left to (-22, 15), unfolding into the 100/100 HP bar!
		var hp_origin := MapperCheat._quad_bezier(Vector2(92.0, 92.0), Vector2(6.0, 32.0), Vector2(-22.0, 0.0), ease_f)
		var rx_x: float = hp_origin.x
		var rx_y: float = hp_origin.y
		var unfold: float = smoothstep(0.18, 0.92, ease_f)
		if forge_u < 0.92:
			g.global_alpha = (1.0 - unfold) * 0.85
			MapSelect._lean(g, rx_x + 8.0, rx_y + 13.0, lerpf(110.0, 120.0, unfold), 4.0, "#ff0088", 3.0)
		if unfold > 0.01:
			g.global_alpha = unfold
			g.set_fill("#0d0718")
			g.begin_path()
			g.arc(rx_x + 12.0, rx_y + 16.0, 11.0, 0.0, TAU)
			g.fill()
			gfx.img("arch-cool", rx_x + 3.0, rx_y + 7.0, 18.0)
			g.set_stroke("#ff0088")
			g.line_width = 1.6
			g.begin_path()
			g.arc(rx_x + 12.0, rx_y + 16.0, 11.0, 0.0, TAU)
			g.stroke()
			var bar_l: float = 96.0 * unfold
			gfx.rect(rx_x + 26.0, rx_y + 10.0, maxf(14.0, bar_l), 1.5, "#00eeff")
			g.set_stroke("#00eeff")
			g.line_width = 1.3
			g.begin_path()
			g.arc(rx_x + 26.0 + maxf(14.0, bar_l) + 2.0, rx_y + 10.75, 2.0, 0.0, TAU)
			g.stroke()
			MapSelect._lean(g, rx_x + 26.0, rx_y + 15.0, bar_l, 6.0, "#180922", 3.0)
			MapSelect._lean(g, rx_x + 26.0, rx_y + 15.0, bar_l, 6.0, "#ff0088", 3.0)
			if unfold > 0.55:
				g.global_alpha = smoothstep(0.55, 0.95, unfold)
				gfx.draw_text("100/100", rx_x + 126.0, rx_y + 16.0, "#ffffff")

		# 5c) Retracting letterbox deposits Top Header, ExtraScore, 100.0% Accuracy, Bottom Prompt & Progress Rail in exact _draw_rx coords!
		var deposit_u: float = smoothstep(1.12, 1.68, t)
		if deposit_u > 0.01:
			var ease_d: float = 1.0 - pow(1.0 - deposit_u, 3.0)
			g.global_alpha = ease_d
			var hy: float = lerpf(-16.0, 7.0, ease_d)
			var end_lim_i: float = float(rx_live.get("out_end", MapperCheat.OUT))
			var rem_i: int = maxi(0, ceili(end_lim_i - song_c))
			var hp_eff_i: float = float(rx_live.get("hp_eff", MapperCheat.S20Health.s20_hp_effective()))
			var hdr_s: String = "SYS_404  %d:%02d  [HP %.1f]" % [rem_i / 60, rem_i % 60, hp_eff_i]
			gfx.draw_raw_text(hdr_s, 200.0 - gfx.raw_text_width(hdr_s) * 0.5, hy, "#ff66ab")
			if fight.extra_rush:
				var sc_s: String = ExtraScore.fmt_score(fight.extra_score.compute_score(false, fight.hearts))
				gfx.draw_raw_text(sc_s, 200.0 - gfx.raw_text_width(sc_s) * 0.5, lerpf(-7.0, 16.0, ease_d), ArcadeGfx.P["sun"])
			var acc_x: float = lerpf(470.0, 424.0, ease_d)
			var pct_keys: Array[String] = ["osu-s1", "osu-s0", "osu-s0", "osu-sdot", "osu-s0", "osu-spct"]
			var pct_w: float = 0.0
			for pk in pct_keys:
				var pt: Texture2D = gfx.get_img(pk)
				pct_w += 15.0 * (float(pt.get_width()) / float(pt.get_height()) - 0.2) if pt != null else 0.0
			var ax_cur: float = acc_x - pct_w
			g.image_smoothing = true
			for pk in pct_keys:
				var pt: Texture2D = gfx.get_img(pk)
				if pt != null:
					var pw_c: float = 15.0 * float(pt.get_width()) / float(pt.get_height())
					g.draw_image(pt, ax_cur, 8.0, pw_c, 15.0)
					ax_cur += pw_c - 3.0
			g.image_smoothing = false
			var py_p: float = lerpf(268.0, 232.0, ease_d)
			var msg_p: String = gfx.tr_str("VISE ET CLIQUE") + "  " + k1_lbl + " / " + k2_lbl
			var wp: float = gfx.raw_text_width(msg_p, 1.5)
			gfx.rect(192.0 - wp * 0.5, py_p - 4.0, wp + 16.0, 16.0, "#160e2b")
			gfx.rect(192.0 - wp * 0.5, py_p - 4.0, 2.0, 16.0, "#ff66ab")
			gfx.draw_raw_text(msg_p, 200.0 - wp * 0.5, py_p, "#ffffff", 1.5)
			gfx.rect(-ArcadeGfx.SIDE, lerpf(259.0, 253.0, ease_d), ArcadeGfx.WW * clampf(song_c / maxf(1.0, end_lim_i), 0.0, 1.0), 3.0, "#ff66ab")

		# 5d) Player's live osu! cursor + ribbon assembling on skin_canvas (same bloom-free layer as _draw_rx -> zero brightness jump!)
		var cur_k: float = smoothstep(1.06, 1.74, t)
		if cur_k > 0.01:
			var aim_p: Vector2 = MapperCheat.aim_at(fight)
			var c_pop_i: float = float(rx_live.get("cursor_pop", 0.0))
			var tr_intro: Array = rx_live.get("trail", [])
			if mc != null and cur_k >= 0.99 and tr_intro.size() > 1:
				mc._draw_cursor(gfx, skin, tr_intro, null, 72.0, MapperCheat.RX_CURSOR_W)
			BuiltCursor.draw(gfx, skin, gfx.get_img("osu-cursor"), aim_p.x, fight.cur_pos.y, MapperCheat.RX_CURSOR_W * (1.0 + 0.24 * c_pop_i), cur_k)
		g.line_width = 1.0
		g.global_alpha = 1.0

	# 6. Brief "SURVIS." launch callout behind the departing core prism (dissolves completely by t=1.72s so playfield is 100% clear)
	if t >= 1.18 and t < 1.72:
		var su: float = clampf((t - 1.18) / 0.54, 0.0, 1.0)
		g.global_alpha = sin(su * PI) * 0.86
		gfx.mid("SURVIS.", 200.0, 110.0 - su * 6.0, "#ff0033", 3.2)
		gfx.mid("SURVIS.", 200.0 - 1.5, 108.5 - su * 6.0, "#ffd23f", 3.2)
		g.global_alpha = 1.0

	# 7. Stage B->D->E->F (0.58 -> 2.25s): Central Core Prism -> Bezier Flight to Note #1 -> Unspools Real Slider & C1-Continuous AR 9.5 Ring!
	if t >= 0.58:
		var prism_in: float = smoothstep(0.58, 0.94, t)
		var fly_u: float = smoothstep(1.34, 1.80, t)
		var ctrl_n := Vector2((200.0 + n0_pos.x) * 0.5 + 18.0, minf(128.0, n0_pos.y) - 36.0)
		var p_n: Vector2 = MapperCheat._quad_bezier(Vector2(200.0, 128.0), ctrl_n, n0_pos, fly_u)
		var stage_ef: float = clampf((t - (dur - pre_roll)) / maxf(0.05, pre_roll), 0.0, 1.0)

		# Stage E->F (1.80 -> 2.25s): Carve Note #1's real 1023.5px opening slider + real hitcircle + exact C1-continuous AR 9.5 osu-ring!
		if mc != null and not n0.is_empty() and stage_ef > 0.0:
			var body_u: float = smoothstep(0.0, 0.80, stage_ef)
			var head_a: float = smoothstep(0.05, 0.65, stage_ef)
			var rt_now: float = maxf(pre_ar, n0_T - song_c)
			var ring_w_real: float = n0_r * 2.0 * (1.0 + 3.0 * rt_now / pre_ar)
			var ring_a_real: float = 0.75 * smoothstep(0.0, 0.38, stage_ef)
			mc.draw_s20_river_note(gfx, g, n0, body_u, head_a, ring_w_real, ring_a_real, p_n)

		# Travelling core prism & comet ribbon (crossfades smoothly into Note #1's real hitcircle & osu-ring during Stage E)
		var core_fade: float = prism_in * (1.0 - smoothstep(0.05, 0.55, stage_ef))
		if core_fade > 0.01:
			if fly_u > 0.01 and fly_u < 0.99:
				for ti_n in range(1, 7):
					var tu: float = maxf(0.0, fly_u - float(ti_n) * 0.048)
					var tp_n: Vector2 = MapperCheat._quad_bezier(Vector2(200.0, 128.0), ctrl_n, n0_pos, tu)
					g.global_alpha = (1.0 - float(ti_n) / 7.0) * core_fade * 0.76
					g.disc(tp_n.x, tp_n.y, lerpf(6.8, 1.8, float(ti_n) / 7.0), n0_col if ti_n % 2 == 0 else "#ffffff")
			var target_r_start: float = n0_r * (1.0 + 3.0 * (n0_T / pre_ar)) * 0.92
			var halo_r: float = lerpf(lerpf(38.0, 26.0, prism_in), target_r_start, fly_u)
			g.global_alpha = core_fade * 0.85
			g.set_stroke(n0_col if fly_u > 0.35 else ("#ffd23f" if prism_in > 0.8 else "#00eeff"))
			g.line_width = lerpf(2.4, 1.8, fly_u)
			g.begin_path()
			g.arc(p_n.x, p_n.y, halo_r, 0.0, TAU)
			g.stroke()
			g.global_alpha = core_fade * 0.95
			gfx.oval(p_n.x, p_n.y, lerpf(7.5, 4.8, fly_u), lerpf(7.5, 4.8, fly_u), 0.0, "#ffffff")
			g.line_width = 1.0
			g.global_alpha = 1.0

	# 8. Cinematic Letterbox Bars (retract completely by t=1.70s so the entire playfield is clear for Note #1's slider unspool!)
	if box_h > 0.5:
		gfx.rect(-44.0, 0.0, 488.0, box_h, "#020005")
		gfx.rect(-44.0, 256.0 - box_h, 488.0, box_h, "#020005")
		gfx.rect(-44.0, box_h - 1.5, 488.0, 1.5, "#ff0044")
		gfx.rect(-44.0, 256.0 - box_h, 488.0, 1.5, "#00eeff")
		if box_h > 14.0:
			var chg: float = clampf(t / 1.15, 0.0, 1.0)
			gfx.draw_raw_text("SYS_404  //  SIGNAL UNKNOWN", 16.0, 256.0 - box_h + 7.0, "#c8b8e8")
			gfx.rect(240.0, 256.0 - box_h + 8.0, 140.0, 6.0, "#1a0616")
			gfx.rect(240.0, 256.0 - box_h + 8.0, 140.0 * chg, 6.0, "#ff0044" if chg < 0.9 else "#ffd23f")

	# 9. Stage A (0.00 -> 0.34s): Picking up directly from _draw_s20's crimson horizontal singularity at (200, 127.5)
	#    and parting open along the slanted horizon rift!
	if rip_u < 1.0:
		var gap: float = rip_u * rip_u * 270.0
		var tilt: float = lerpf(0.0, -0.065, smoothstep(0.0, 0.24, t))
		g.save()
		g.translateXY(200.0, 128.0)
		g.rotateRad(tilt)
		gfx.rect(-340.0, -260.0 - gap, 680.0, 260.0, "#020004")
		gfx.rect(-340.0, gap, 680.0, 260.0, "#020004")
		g.global_alpha = 1.0 - rip_u * 0.78
		gfx.rect(-340.0, -gap - 2.5, 680.0, 3.0, "#d90026" if t < 0.08 else "#ff0033")
		gfx.rect(-340.0, gap - 0.5, 680.0, 3.0, "#d90026" if t < 0.05 else "#00eeff")
		if t < 0.14:
			var sing_a: float = 1.0 - t / 0.14
			g.global_alpha = sing_a
			gfx.oval(0.0, 0.0, lerpf(6.0, 36.0, t / 0.14), lerpf(3.0, 8.0, t / 0.14), 0.0, "#ffffff")
		g.restore()
		g.global_alpha = 1.0

	if not calm and t >= 0.30 and t < 0.92 and _hash(tick, 97) > 0.85:
		g.add_copy_strip(floorf(60.0 + _hash(tick, 98) * 136.0), 2.0, roundf((_hash(tick, 99) - 0.5) * 20.0))

# Looming light-horror Mapperatorinator sliced into jittering glitch bands, chromatic ghosts, and eerie glowing eyes.
static func _horror_mapper(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, calm: bool, flash_inv: bool) -> void:
	var face: Texture2D = gfx.get_img("mapper")
	if face == null:
		return
	var grow_k: float = clampf(t / 2.9, 0.0, 1.0)
	var size: float = lerpf(160.0, 248.0, grow_k) * (1.0 + 0.08 * power + (0.12 if flash_inv else 0.0))
	var cx: float = 200.0 + (_hash(tick, 13) - 0.5) * 14.0 * power
	var cy: float = 128.0 + (_hash(tick, 14) - 0.5) * 10.0 * power
	var x0: float = cx - size * 0.5
	var y0: float = cy - size * 0.5
	var slices: int = 10 if calm else 18
	var tw: float = float(face.get_width())
	var th: float = float(face.get_height())
	var sh_src: float = th / float(slices)
	var sh_dst: float = size / float(slices)
	g.image_smoothing = true
	for s in range(slices):
		var tear: float = (_hash(s * 7 + tick, 21) - 0.5) * (34.0 if _hash(s, tick) > 0.72 else 8.0) * (0.35 + power)
		var src_s: int = (s + int(_hash(s, tick / 2) * 3.0)) % slices if (_hash(s, tick + 5) < 0.14 * power) else s
		var sy_src: float = float(src_s) * sh_src
		var sy_dst: float = y0 + float(s) * sh_dst
		# Chromatic horror ghost layers (crimson left, sick cyan right, pale eerie core)
		for layer in [[-6.0 * (0.4 + power), Color("#ff0044"), 0.45], [5.0 * (0.4 + power), Color("#00eeff"), 0.36], [0.0, Color("#ffb8d6") if flash_inv else Color("#a82252"), 0.72 * (0.55 + 0.45 * grow_k)]]:
			g.global_alpha = float(layer[2])
			g.draw_image_region_tinted(face, 0.0, sy_src, tw, sh_src, x0 + tear + float(layer[0]), sy_dst, size, sh_dst + 0.5, layer[1])
	g.image_smoothing = false
	g.global_alpha = 1.0

# Eerie hollow glitch eyes + faint vertical static tear streaks staring straight through the corrupted crash.
static func _horror_eyes(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, flash_inv: bool) -> void:
	var grow_k: float = clampf(t / 2.9, 0.0, 1.0)
	var size: float = lerpf(160.0, 248.0, grow_k) * (1.0 + 0.08 * power + (0.12 if flash_inv else 0.0))
	var cx: float = 200.0 + (_hash(tick, 13) - 0.5) * 14.0 * power
	var cy: float = 128.0 + (_hash(tick, 14) - 0.5) * 10.0 * power
	var eye_alpha: float = clampf(0.35 + grow_k * 0.6, 0.0, 0.95)
	for side in [-1.0, 1.0]:
		var ex: float = cx + side * size * 0.17 + (_hash(tick, 31 if side < 0.0 else 32) - 0.5) * 4.0 * power
		var ey: float = cy - size * 0.06 + (_hash(tick, 33) - 0.5) * 3.0 * power
		g.global_alpha = eye_alpha * 0.85
		g.set_fill("#040108")
		g.fill_rect(ex - 11.0, ey - 8.0, 22.0, 15.0)
		for k in range(3):
			var drop_h: float = 10.0 + _hash(k + tick, 41 if side < 0.0 else 42) * 26.0 * (0.4 + power)
			g.fill_rect(ex - 7.0 + float(k) * 6.0, ey + 6.0, 2.5, drop_h)
		g.global_alpha = eye_alpha
		var pcol: String = "#ffffff" if (flash_inv or _hash(tick, 50) > 0.72) else "#ff004c"
		gfx.stamp(ex, ey, 3.0 + power * 2.0, pcol)
		gfx.rect(ex - 9.0, ey - 0.5, 18.0, 1.0, "#00eeff" if _hash(tick, 51) > 0.6 else "#ff004c")
	g.global_alpha = 1.0

# Violently bugged hitcircles (stuttering/broken approach rings, corrupted numbers) & warped sliders snapping across the screen.
static func _corrupted_osu(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, calm: bool) -> void:
	var n_sliders: int = 2 if calm else 4
	# 1. Corrupted / glitching sliders bending wildly out of geometry
	for i in range(n_sliders):
		if t < OverdriveFight.CRASH_HITS[mini(i + 1, 7)]:
			continue
		var p0 := Vector2(45.0 + _hash(i, 101) * 310.0, 42.0 + _hash(i, 102) * 172.0)
		var p1 := Vector2(55.0 + _hash(i, 103) * 290.0, 46.0 + _hash(i, 104) * 164.0)
		var p2 := Vector2(45.0 + _hash(i, 105) * 310.0, 42.0 + _hash(i, 106) * 172.0)
		# Glitch control points violently on tick!
		var j1 := Vector2((_hash(i * 11 + tick, 110) - 0.5) * 68.0 * (0.3 + power), (_hash(i * 11 + tick, 111) - 0.5) * 54.0 * (0.3 + power))
		var j2 := Vector2((_hash(i * 13 + tick, 112) - 0.5) * 44.0 * (0.3 + power), (_hash(i * 13 + tick, 113) - 0.5) * 36.0 * (0.3 + power))
		var pts: Array[Vector2] = [p0, p1 + j1, p2 + j2]
		var scol: String = ["#ff0077", "#00eeff", "#ff2a4f", "#c855ff"][(i + tick / 3) % 4]
		# Chromatic split slider body + dark void track
		for pass_s in [[Vector2(-3.0, 0.0), "#00eeff", 16.0, 0.35], [Vector2(3.0, 0.0), "#ff0055", 16.0, 0.45], [Vector2.ZERO, scol, 14.0, 0.72], [Vector2.ZERO, "#08030e", 9.0, 0.9]]:
			var off: Vector2 = pass_s[0]
			g.global_alpha = float(pass_s[3])
			g.set_stroke(pass_s[1])
			g.line_width = float(pass_s[2])
			g.begin_path()
			g.move_to(pts[0].x + off.x, pts[0].y + off.y)
			g.line_to(pts[1].x + off.x, pts[1].y + off.y)
			g.line_to(pts[2].x + off.x, pts[2].y + off.y)
			g.stroke()
		# Teleporting bugged sliderball + glitching reverse arrow
		var u_ball: float = fposmod(t * 4.5 + _hash(i, tick / 2), 1.0)
		var ball_p: Vector2 = pts[0].lerp(pts[1], u_ball * 2.0) if u_ball < 0.5 else pts[1].lerp(pts[2], (u_ball - 0.5) * 2.0)
		g.global_alpha = 0.9
		g.set_stroke("#ffffff")
		g.line_width = 2.0
		g.begin_path()
		g.arc(ball_p.x, ball_p.y, 8.0 + _hash(i, tick) * 4.0, 0.0, TAU)
		g.stroke()
		gfx.mid("<", pts[2].x + (_hash(i, tick) - 0.5) * 5.0, pts[2].y - 3.0, "#ffffff")

	# 2. Glitching hitcircles with stuttering/broken approach rings & corrupted combo glyphs
	var n_circles: int = 4 if calm else 9
	const GLYPHS: Array[String] = ["1", "2", "6", "9", "X", "0", "!", "?", "ERR"]
	for i in range(n_circles):
		if t < OverdriveFight.CRASH_HITS[mini(i / 2, 7)]:
			continue
		var cx: float = 36.0 + _hash(i, 201 + (tick / 5 if _hash(i, tick / 4) > 0.75 else 0)) * 328.0
		var cy: float = 32.0 + _hash(i, 202 + (tick / 5 if _hash(i, tick / 4) > 0.75 else 0)) * 192.0
		cx += (_hash(i * 3 + tick, 205) - 0.5) * 14.0 * power
		cy += (_hash(i * 3 + tick, 206) - 0.5) * 10.0 * power
		var r_c: float = 12.0 + _hash(i, 207) * 5.0
		var col_c: String = ["#ff0077", "#00eeff", "#ff2f4f", "#ffd23f"][(i + tick / 4) % 4]
		# Broken / stuttering approach ring (snaps backwards & splits RGB)
		var ap_u: float = fposmod(1.0 - t * (2.8 + float(i % 3) * 0.7) + _hash(i, tick / 3) * 0.35, 1.0)
		var ap_r: float = r_c * (1.0 + ap_u * 2.1)
		for ring_p in [[-2.5, "#00eeff", 0.5], [2.5, "#ff0055", 0.6], [0.0, col_c, 0.85]]:
			g.global_alpha = float(ring_p[2])
			g.set_stroke(ring_p[1])
			g.line_width = 1.6
			g.begin_path()
			# Broken arc with random missing glitch wedge
			var gap_a: float = _hash(i, tick) * TAU
			g.arc(cx + float(ring_p[0]), cy, ap_r, gap_a, gap_a + TAU * (0.65 + 0.3 * _hash(i + 1, tick)))
			g.stroke()
		# Hitcircle body (dark void core + double white/pink border)
		g.global_alpha = 0.85
		g.set_fill("#12041a")
		g.begin_path()
		g.arc(cx, cy, r_c, 0.0, TAU)
		g.fill()
		g.set_stroke("#ffffff")
		g.line_width = 2.0
		g.begin_path()
		g.arc(cx, cy, r_c, 0.0, TAU)
		g.stroke()
		g.set_stroke(col_c)
		g.line_width = 1.2
		g.begin_path()
		g.arc(cx, cy, r_c - 2.0, 0.0, TAU)
		g.stroke()
		var gl: String = GLYPHS[(i + tick) % GLYPHS.size()]
		gfx.mid(gl, cx, cy - 3.0, "#ffffff" if gl != "ERR" else "#ff2f4f")
	g.global_alpha = 1.0

static func _scream(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, word: String = WORD, palette: Array[Color] = RED) -> void:
	var zoom: float = 1.0
	for i in range(8, OverdriveFight.CRASH_HITS.size()):
		zoom += 0.1 if t >= OverdriveFight.CRASH_HITS[i] else 0.0
	var s: float = 390.0 / gfx.raw_text_width(word) * zoom
	var x: float = 200.0 - gfx.raw_text_width(word, s) * 0.5
	for i in range(word.length()):
		var amp: float = level(t, i)
		var rows: PackedStringArray = gfx.font_map[word[i]]
		var h: float = s * (0.6 + 2.7 * amp) * zoom
		var y: float = 128.0 - h * float(rows.size()) * 0.5
		var col: Color = palette[0].lerp(palette[1], minf(1.0, amp * 2.0)).lerp(palette[2], maxf(0.0, amp * 2.0 - 1.0))
		for part in [[-5.0, Color(ArcadeGfx.N["mg"]), 0.55], [5.0, Color(ArcadeGfx.N["cy"]), 0.45], [0.0, col, 1.0]]:
			g.set_fill(part[1])
			g.global_alpha = float(part[2])
			for j in range(rows.size()):
				var torn: float = (_hash(i * 5 + j, tick) - 0.5) * 16.0 * amp * power + float(part[0]) * (0.3 + power)
				for q in range(rows[j].length()):
					if rows[j][q] == "#":
						g.fill_rect(x + torn + float(q) * s, y + float(j) * h, s + 0.4, h + 0.4)
		g.global_alpha = 1.0
		x += float(rows[0].length() + 1) * s

# The broken screen: each hit takes the next ring of blocks, from the button outwards.
static func _shards(g: Canvas2D, r: PongArenaRenderer, t: float, tick: int, power: float) -> void:
	var tex: Texture2D = r.crash_tex
	var k := Vector2(tex.get_width() / 456.0, tex.get_height() / 256.0) if tex != null else Vector2.ONE
	for i in range(19 * 16):
		var at := Vector2(float(i % 19), float(i / 19)) * TILE
		var mid: Vector2 = at + TILE * 0.5 - Vector2(28.0, 0.0)
		var away: Vector2 = mid - r.crash_from
		var ring: int = mini(6, int(away.length() / 62.0))
		var gone: float = t - OverdriveFight.CRASH_HITS[ring] - _hash(i, 3) * 0.16
		var from: Vector2 = at
		var turn: float = 0.0
		if gone > 0.0:
			var push: Vector2 = away.normalized() * (50.0 + 190.0 * _hash(i, 4)) + Vector2(0.0, -60.0 - 90.0 * _hash(i, 5))
			mid += push * gone + Vector2(0.0, 330.0 * gone * gone)
			turn = (_hash(i, 6) - 0.5) * 9.0 * gone
			if mid.y > 280.0:
				continue
		else:
			mid += Vector2(_hash(i, tick) - 0.5, _hash(i, tick + 9) - 0.5) * 7.0 * power
			if _hash(i, tick / 3) < 0.14 * power: # corrupted: shows another piece of the screen
				from = Vector2(float((i * 7 + tick) % 19), float((i * 3 + tick / 2) % 16)) * TILE
		g.save()
		g.translateXY(mid.x, mid.y)
		g.rotateRad(turn)
		if tex != null:
			g.draw_image_region(tex, from.x * k.x, from.y * k.y, TILE.x * k.x, TILE.y * k.y, -12.0, -8.0, TILE.x, TILE.y)
		else:
			g.set_fill("#121938")
			g.fill_rect(-12.0, -8.0, TILE.x, TILE.y)
		g.restore()

static func _errors(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float, list: Array[String] = ERRORS) -> void:
	for i in range(list.size()):
		if t < OverdriveFight.CRASH_HITS[i + 2]:
			return
		var w: float = gfx.text_width(list[i]) + 22.0
		var jump := Vector2(_hash(i, tick) - 0.5, _hash(i, tick + 4) - 0.5) * 8.0 * power
		var trail: int = 7 if i % 2 == 1 else 0 # a dead window leaves copies of itself behind
		for q in range(trail, -1, -1):
			var x: float = SPOTS[i].x + jump.x - float(q) * 6.0
			var y: float = SPOTS[i].y + jump.y - float(q) * 5.0
			gfx.rect(x - 1.0, y - 1.0, w + 2.0, 32.0, "#05060f")
			gfx.rect(x, y, w, 30.0, "#1b2454")
			gfx.rect(x, y, w, 9.0, ArcadeGfx.P["red"])
			if q == 0:
				gfx.draw_text("ERREUR", x + 4.0, y + 2.0, "#ffffff")
				gfx.draw_raw_text("X", x + w - 7.0, y + 2.0, "#ffffff")
				gfx.draw_text(list[i], x + 11.0, y + 16.0, ArcadeGfx.P["text"])
