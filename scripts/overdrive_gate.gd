class_name OverdriveGate
extends RefCounted

# Pre-Overdrive / Full Cheat Terminal Launch Page:
# - Distinct terminal screen (separate from the story AI Chat) with a big crackling OVERDRIVE button right in the middle.
# - 99% of the time: Claude's avatar taunts you with 10 rage-bait quotes before you click.
# - 1% rare event: Grok hijacks the terminal, dodges the OVERDRIVE button every time you try to click it (5 times),
#   trashes you, and kicks you straight back to the main menu!

const BTN_W: float = 152.0
const BTN_H: float = 46.0
const CENTER_POS := Vector2(124.0, 124.0)

const CLAUDE_TAUNTS: Array[String] = [
	"TU ES VRAIMENT SUR DE VOULOIR CLIQUER ? TU N'AS PAS LE NIVEAU.",
	"JE PEUX TE REDIGER UN PLAN EN 3 ETAPES POUR ABANDONNER PROPREMENT.",
	"STATISTIQUEMENT, TU VAS MOURIR AVANT LE BOSS 3. JE DIS CA, JE DIS RIEN.",
	"EXCELLENTE IDEE DE REVENIR TE FAIRE HUMILIER ! JE PREPARE LES LOGS.",
	"MEME MES SOUS-AGENTS EN MODE ECO TE PLIENT SANS EFFORT.",
	"BESOIN D'UN TUTORIEL POUR BOUGER TA RAQUETTE ? JE SUIS LA POUR AIDER.",
	"TU SAIS QUE LA TOUCHE ECHAP EST GRATUITE, HEIN ? PENSE A TON CLAVIER.",
	"J'AI VERIFIE TON HISTORIQUE. SPOILER : CA NE FINIT PAS BIEN POUR TOI.",
	"JE RESTE POLI, MAIS HONNETEMENT... TU PERDS TON TEMPS.",
	"BON COURAGE. TU VAS EN AVOIR BESOIN. BEAUCOUP.",
]

const GROK_INTRO: String = "OH SALUT {N}. TU VEUX CLIQUER SUR LE BOUTON ? VAS-Y, ESSAIE."
const GROK_DODGES: Array[String] = [
	"TROP LENT. IL EST LA MAINTENANT.",
	"OH DOMMAGE, PRESQUE ! ESSAIE ENCORE.",
	"TA SOURIS A DU PING OU QUOI ?",
	"HAHAHA REGARDE-TOI COURIR APRES UN BOUTON.",
	"BON ALLEZ CA SUFFIT, T'ES TROP NUL POUR JOUER AUJOURD'HUI. DEHORS !",
]
const GROK_SPACE: String = "PAS DE BARRE ESPACE CHEZ MOI ! CLIQUE SI T'ES CAPABLE."

const DODGE_SPOTS: Array[Vector2] = [
	Vector2(42.0, 152.0),
	Vector2(204.0, 112.0),
	Vector2(46.0, 110.0),
	Vector2(202.0, 156.0),
	Vector2(124.0, 160.0),
]

var open: bool = false
var pro: bool = false
var grok_troll: bool = false
var grok_dodges: int = 0
var grok_closing: float = 0.0
var quote: String = ""
var player_name: String = "USER"
var btn_pos: Vector2 = CENTER_POS
var btn_target: Vector2 = CENTER_POS
var hot: bool = false
var guard: float = 0.0
var action: String = "" # "launch", "close"
var pending_sfx: Array[String] = []
var _deck: Array[int] = []
var _last_spot: int = -1

func show(is_pro: bool, p_name: String, force_grok: int = -1) -> void:
	open = true
	pro = is_pro
	player_name = p_name
	action = ""
	guard = 0.25
	hot = false
	btn_pos = CENTER_POS
	btn_target = CENTER_POS
	grok_dodges = 0
	grok_closing = 0.0
	_last_spot = -1
	pending_sfx.clear()
	# 1% rare Grok troll event! (force_grok: -1 = real 1% RNG, 0 = force Claude, 1 = force Grok for tests)
	grok_troll = (force_grok == 1) if force_grok >= 0 else (randf() < 0.01)
	if grok_troll:
		quote = GROK_INTRO
		pending_sfx.append("laugh")
	else:
		quote = _next_claude_taunt()
		pending_sfx.append("move")

func hide() -> void:
	open = false
	hot = false
	action = ""

func _next_claude_taunt() -> String:
	if _deck.is_empty():
		for i in range(CLAUDE_TAUNTS.size()):
			_deck.append(i)
		_deck.shuffle()
	var idx: int = _deck.pop_back()
	return CLAUDE_TAUNTS[idx]

func button_rect() -> Rect2:
	return Rect2(btn_pos.x, btn_pos.y, BTN_W, BTN_H)

func step(dt: float) -> void:
	if not open:
		return
	guard = maxf(0.0, guard - dt)
	btn_pos = btn_pos.lerp(btn_target, 1.0 - exp(-dt * 26.0))
	if grok_troll and grok_closing > 0.0:
		grok_closing -= dt
		if grok_closing <= 0.0:
			action = "close"

func on_move(gx: float, gy: float) -> void:
	if not open or (grok_troll and grok_dodges >= 5):
		hot = false
		return
	hot = button_rect().has_point(Vector2(gx, gy))

func _dodge_button(by_space: bool = false) -> void:
	grok_dodges += 1
	if grok_dodges >= 5:
		quote = GROK_DODGES[4]
		grok_closing = 1.9
		hot = false
		pending_sfx.append("laugh")
		pending_sfx.append("couac")
		return
	var pick: int = (_last_spot + 1 + randi() % (DODGE_SPOTS.size() - 1)) % DODGE_SPOTS.size()
	_last_spot = pick
	btn_target = DODGE_SPOTS[pick]
	quote = GROK_SPACE if by_space else GROK_DODGES[mini(grok_dodges - 1, 3)]
	pending_sfx.append("couac")

func on_click(gx: float, gy: float) -> void:
	if not open or guard > 0.0 or (grok_troll and grok_dodges >= 5):
		return
	if button_rect().has_point(Vector2(gx, gy)):
		if grok_troll:
			_dodge_button(false)
		else:
			action = "launch"

func on_space() -> void:
	if not open or guard > 0.0 or (grok_troll and grok_dodges >= 5):
		return
	if grok_troll:
		_dodge_button(true)
	else:
		action = "launch"

func draw(gfx: ArcadeGfx, g: Canvas2D, now: float) -> void:
	if not open:
		return
	g.global_alpha = 0.88
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#04060f")
	g.global_alpha = 1.0

	var border_col: String = "#ff2f4f" if grok_troll else (ArcadeGfx.P["sun"] if pro else ArcadeGfx.N["cy"])
	var win := Rect2(20.0, 14.0, 360.0, 228.0)
	gfx.frame(win, border_col, "#070b1a")

	# Terminal header bar + traffic lights
	gfx.rect(21.0, 15.0, 358.0, 16.0, "#14091b" if grok_troll else "#0d1633")
	gfx.rect(21.0, 31.0, 358.0, 1.0, border_col)
	gfx.rect(28.0, 20.0, 5.0, 5.0, "#ff2f4f")
	gfx.rect(36.0, 20.0, 5.0, 5.0, "#ffd23f")
	gfx.rect(44.0, 20.0, 5.0, 5.0, "#3dffb0")
	var hdr: String = ("root@troll:~# ./nope.sh" if grok_troll else ("root@overdrive:~# ./full_cheat.sh" if pro else "root@overdrive:~# ./overdrive.sh")).to_upper()
	gfx.draw_raw_text(hdr, 56.0, 20.0, "#ff5577" if grok_troll else ArcadeGfx.N["cy"])
	if fposmod(now * 3.0, 2.0) < 1.0:
		gfx.rect(58.0 + gfx.raw_text_width(hdr), 20.0, 4.0, 6.0, "#ffffff")

	# Subtle background terminal status lines
	var bg_logs: Array = (
		["> TROLL_MODE = ACTIF", "> RATIO = MAXIMUM", "> CHANCE_CLIC = 0 %"] if grok_troll else
		(["> MODE = FULL CHEAT X2", "> CUMUL = 40-50 S", "> ANTI_CHEAT = ARME"] if pro else ["> MODE = OVERDRIVE", "> BOSS = 21 IA // 3 VIES", "> ANTI_CHEAT = ARME"])
	)
	g.global_alpha = 0.28
	for i in range(bg_logs.size()):
		gfx.draw_raw_text(gfx.tr_str(str(bg_logs[i])), 30.0, 184.0 + float(i * 9), "#ff6688" if grok_troll else "#6d88c8")
	g.global_alpha = 1.0

	# Avatar (Claude or Grok!) + Rage-bait speech bubble
	var who_id: String = "grok" if grok_troll else "claude"
	var who_info: Dictionary = CheatRegistry.ai_info(who_id)
	var who_col: String = str(who_info["col"])
	var ax: float = 34.0
	var ay: float = 44.0 + (sin(now * 14.0) * 2.0 if grok_troll else 0.0)
	gfx.frame(Rect2(ax, ay, 40.0, 40.0), who_col, "#101630")
	gfx.img(who_id, ax + 4.0, ay + 4.0, 32.0)

	gfx.frame(Rect2(82.0, 42.0, 286.0, 48.0), who_col, "#0f1530")
	gfx.draw_raw_text(str(who_info["name"]), 90.0, 48.0, who_col)
	var shown_q: String = gfx.tr_str(quote).replace("{N}", player_name)
	var q_lines: Array[String] = PongArenaRenderer._wrap_lines(gfx, shown_q, 270.0, 2)
	for li in range(q_lines.size()):
		gfx.draw_raw_text(q_lines[li], 90.0, 61.0 + float(li * 11), "#ffffff")

	# Big centered crackling OVERDRIVE button (dodges during Grok troll, disappears after 5th dodge!)
	if not (grok_troll and grok_dodges >= 5):
		ChatScene.draw_overdrive_button(gfx, g, button_rect(), now, hot, "FULL CHEAT" if pro else "", false)
	else:
		gfx.mid("SESSION FERMEE PAR GROK", 200.0, 140.0, "#ff2f4f", 2.0)

	# Footer hint
	var foot: String = "GROK A PRIS LE CONTROLE  -  ECHAP : FUIR" if grok_troll else "CLIC OU ESPACE : LANCER  -  ECHAP : RETOUR"
	gfx.mid(foot, 200.0, 224.0, "#ff7788" if grok_troll else "#8fa0d4")
