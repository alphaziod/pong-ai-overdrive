class_name BuildScene
extends RefCounted

# Intentional (owner): the first boss of a run opens on a growl of 3.3 s. The arena assembles itself block by block
# while everything glitches, then one breath of black, and the match starts on the drop with the cheat already on.

const LOG: Array[String] = [
	"TERRAIN : EN CONSTRUCTION", "ANTI-TRICHE : SUPPRIME", "LIMITE DE VITESSE : AUCUNE", "ARBITRE : INTROUVABLE",
	"REGLES DU PONG : EFFACEES", "PITIE.EXE A CESSE DE FONCTIONNER", "SAUVEGARDE DE TON EGO : ECHEC", "BONNE CHANCE.",
]
const TITLE: String = "OVERDRIVE"
const JUNK: String = "X0Z1K7VHN4E3"
const TILE := Vector2(24.0, 16.0)

static func _hash(i: int, s: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(s) * 78.233) * 43758.5453, 1.0)

static func draw(r: PongArenaRenderer, fight: OverdriveFight, now: float) -> void:
	var g: Canvas2D = r.canvas
	var gfx: ArcadeGfx = r.gfx
	var u: float = clampf((fight.song_time - fight.song_from) / maxf(0.01, fight.drop_time - fight.song_from), 0.0, 1.0)
	var beat: int = mini(7, int(u * 8.0))
	var tick: int = int(now * 16.0) # the noise changes 16 times a second, whatever the screen
	var calm: bool = r.game.light_mode
	var cols: Array = [ArcadeGfx.N["cy"], ArcadeGfx.N["mg"], ArcadeGfx.P["red"], ArcadeGfx.N["vi"]]

	# The blocks: black until their turn, garbage just before, a bright edge when they land. Some fall off again.
	for i in range(19 * 16):
		var x: float = -28.0 + float(i % 19) * TILE.x
		var y: float = float(i / 19) * TILE.y
		var due: float = _hash(i, 1) * 0.82
		var lost: bool = _hash(i, tick) < 0.14 * (1.0 - u)
		if u >= due and not lost:
			var fresh: float = (u - due) / 0.05
			if fresh < 1.0:
				g.global_alpha = 1.0 - fresh
				gfx.rect(x, y, TILE.x, 1.0, cols[i % 4])
				gfx.rect(x, y, 1.0, TILE.y, cols[i % 4])
				g.global_alpha = 1.0
			continue
		gfx.rect(x, y, TILE.x, TILE.y, "#05060f")
		if due - u < 0.16 and _hash(i, tick + 7) < 0.45:
			var w: float = 4.0 + 20.0 * _hash(i, tick + 3)
			gfx.rect(x, y + 14.0 * _hash(i, tick + 5), w, 2.0, cols[(i + tick) % 4])
			if i % 5 == 0:
				gfx.draw_raw_text(JUNK[(i + tick) % JUNK.length()] + JUNK[(i * 3 + tick) % JUNK.length()], x + 4.0, y + 5.0, cols[(i + 1) % 4])

	# The boss, torn between two places.
	if beat >= 2:
		var info: Dictionary = CheatRegistry.ai_info(fight.ai_id)
		var push: float = (_hash(tick, 2) - 0.5) * 34.0 * (1.2 - u)
		g.global_alpha = 0.35
		gfx.img(fight.ai_id, 180.0 - push * 1.6, 54.0, 40.0)
		g.global_alpha = 1.0
		gfx.img(fight.ai_id, 180.0 + push, 54.0, 40.0)
		if beat >= 4:
			gfx.mid(str(info["name"]), 200.0 + push * 0.5, 98.0, info["col"], 2.0, "#05060f")

	# OVERDRIVE decodes letter after letter, in three colours that do not agree.
	var title: String = ""
	for i in range(TITLE.length()):
		title += TITLE[i] if u > 0.12 + 0.075 * float(i) and _hash(i, tick) > 0.12 else JUNK[int(_hash(i, tick + 11) * JUNK.length())]
	var split: float = 6.0 if _hash(tick, 4) > 0.8 else 2.0
	var ty: float = 122.0 + (_hash(tick, 6) - 0.5) * 6.0
	gfx.rect(-28.0, ty - 5.0, 456.0, 40.0, "#05060fcc")
	g.global_alpha = 0.6
	gfx.mid(title, 200.0 - split, ty, ArcadeGfx.N["mg"], 6.0)
	gfx.mid(title, 200.0 + split, ty, ArcadeGfx.N["cy"], 6.0)
	g.global_alpha = 1.0
	gfx.mid(title, 200.0, ty, "#dfe6ff", 6.0, "#05060f")

	# The install, far too sure of itself.
	var pct: int = int(u * u * 666.0)
	gfx.rect(99.0, 163.0, 202.0, 7.0, "#05060f")
	gfx.rect(100.0, 164.0, 200.0 * minf(1.0, u * 1.15), 5.0, ArcadeGfx.P["red"])
	gfx.mid("INSTALLATION DE LA TRICHE", 186.0, 174.0, "#ffffff", 1.0, "#05060f")
	gfx.draw_raw_text("%d %%" % pct, 270.0, 174.0, ArcadeGfx.P["sun"], 1.0, "#05060f")
	for i in range(maxi(0, beat - 4), beat + 1):
		var ly: float = 226.0 - float(beat - i) * 10.0
		g.global_alpha = 1.0 - 0.17 * float(beat - i)
		gfx.draw_text(LOG[i], 8.0 + (3.0 if i == beat and tick % 2 == 0 else 0.0), ly, ArcadeGfx.P["ok"] if i < beat else "#ffffff", 1.0, "#05060f")
	g.global_alpha = 1.0

	# Torn strips, wider and wider.
	for i in range(4 if calm else 9):
		var wide: float = (12.0 if calm else 26.0) + 60.0 * u * (0.3 if calm else 1.0)
		g.add_copy_strip(floorf(_hash(i, tick) * 236.0), 3.0 + floorf(_hash(i, tick + 1) * 20.0), roundf((_hash(i, tick + 2) - 0.5) * wide))

	# One breath of black before the drop.
	if u > 0.95:
		var k: float = (1.0 - u) / 0.05
		gfx.rect(-28.0, 0.0, 456.0, 256.0, "#05060f")
		gfx.rect(200.0 - 228.0 * k, 145.0, 456.0 * k, 2.0, "#ffffff")
