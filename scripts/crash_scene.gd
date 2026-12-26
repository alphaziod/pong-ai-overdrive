class_name CrashScene
extends RefCounted

# Intentional (owner): the click on OVERDRIVE blows the game up at once, while Bass Roar growls for 3.3 s.
# The screen you clicked breaks and falls, and the word behind it screams: one letter per band of the growl.

const WORD: String = "OVERDRIVE"
const RED: Array[Color] = [Color("#4a0818"), Color("#ff2f4f"), Color("#fff0c8")]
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
		_scream(g, gfx, t, tick, power)
	_shards(g, r, t, tick, power)
	_errors(g, gfx, t, tick, power)
	if last: # the last four hits: nothing left but the word
		_scream(g, gfx, t, tick, power)
	g.restore()
	for i in range(2 if calm else 3 + int(power * 8.0)):
		g.add_copy_strip(floorf(_hash(i, tick) * 236.0), 3.0 + floorf(_hash(i, tick + 1) * 22.0), roundf((_hash(i, tick + 2) - 0.5) * 120.0 * power))
	if left < 0.06: # one breath of black, then the drop
		gfx.rect(-28.0, 0.0, 456.0, 256.0, "#05060f")
		gfx.rect(200.0 - 3800.0 * left, 127.0, 7600.0 * left, 2.0, "#ffffff")

static func _scream(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float) -> void:
	var zoom: float = 1.0
	for i in range(8, OverdriveFight.CRASH_HITS.size()):
		zoom += 0.1 if t >= OverdriveFight.CRASH_HITS[i] else 0.0
	var s: float = 390.0 / gfx.raw_text_width(WORD) * zoom
	var x: float = 200.0 - gfx.raw_text_width(WORD, s) * 0.5
	for i in range(WORD.length()):
		var amp: float = level(t, i)
		var rows: PackedStringArray = gfx.font_map[WORD[i]]
		var h: float = s * (0.6 + 2.7 * amp) * zoom
		var y: float = 128.0 - h * float(rows.size()) * 0.5
		var col: Color = RED[0].lerp(RED[1], minf(1.0, amp * 2.0)).lerp(RED[2], maxf(0.0, amp * 2.0 - 1.0))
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

static func _errors(g: Canvas2D, gfx: ArcadeGfx, t: float, tick: int, power: float) -> void:
	for i in range(ERRORS.size()):
		if t < OverdriveFight.CRASH_HITS[i + 2]:
			return
		var w: float = gfx.text_width(ERRORS[i]) + 22.0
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
				gfx.draw_text(ERRORS[i], x + 11.0, y + 16.0, ArcadeGfx.P["text"])
