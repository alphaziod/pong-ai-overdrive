class_name Trophies
extends RefCounted

# Port of the 100 achievements of reference-2/maquette-arcade/succes.js, plus one per boss trick ("m-<id>", owner, 2026-12-26).

const GROUPS: Array[Dictionary] = [
	{"id": "p", "n": "PONG", "c": "#3dffb0"},
	{"id": "b", "n": "LES IA", "c": "#35e0ff"},
	{"id": "m", "n": "TRICHES DEJOUEES", "c": "#b26bff"},
	{"id": "o", "n": "OVERDRIVE", "c": "#ff3fa4"},
	{"id": "s", "n": "BOUTIQUE", "c": "#ffe45c"},
	{"id": "c", "n": "CONNERIES", "c": "#ff3fa4"},
]

const ACH: Array[Dictionary] = [
	{"id": "smash", "g": "p", "n": "SMASH !", "d": "PREMIER SMASH AU PONG", "t": 40},
	{"id": "fork", "g": "p", "n": "FORK BOMB", "d": "2 BALLES EN JEU", "t": 60},
	{"id": "perfect", "g": "p", "n": "CODE RETOUR 0", "d": "GAGNER 5 POINTS D'AFFILEE", "t": 100},
	{"id": "rally", "g": "p", "n": "PING PONG, PONG PING", "d": "20 ECHANGES", "t": 60},
	{"id": "first", "g": "p", "n": "HELLO WORLD", "d": "JOUER TA PREMIERE PARTIE", "t": 20},
	{"id": "win1", "g": "p", "n": "CHEZ MOI CA MARCHE", "d": "GAGNER UNE PARTIE", "t": 50},
	{"id": "win10", "g": "p", "n": "VERSION STABLE", "d": "GAGNER 10 PARTIES", "t": 150},
	{"id": "win50", "g": "p", "n": "SUPPORT LONG TERME", "d": "GAGNER 50 PARTIES", "t": 400},
	{"id": "play100", "g": "p", "n": "SANS VIE SOCIALE", "d": "JOUER 100 PARTIES", "t": 300},
	{"id": "lose1", "g": "p", "n": "SKILL ISSUE", "d": "PERDRE UNE PARTIE", "t": 10},
	{"id": "lose10", "g": "p", "n": "PERDANT EN SERIE", "d": "PERDRE 10 PARTIES", "t": 50},
	{"id": "rally30", "g": "p", "n": "BOUCLE INFINIE", "d": "30 ECHANGES", "t": 80},
	{"id": "rally42", "g": "p", "n": "LA REPONSE", "d": "42 ECHANGES", "t": 142},
	{"id": "rally60", "g": "p", "n": "CA VA FINIR UN JOUR ?", "d": "60 ECHANGES", "t": 250},
	{"id": "chain3", "g": "p", "n": "COMBO", "d": "3 SMASHS DE SUITE", "t": 80},
	{"id": "chain6", "g": "p", "n": "LIMITE DE REQUETES", "d": "6 SMASHS DE SUITE", "t": 200},
	{"id": "smash100", "g": "p", "n": "MARTEAU PIQUEUR", "d": "100 SMASHS EN TOUT", "t": 100},
	{"id": "smash1000", "g": "p", "n": "TENDINITE", "d": "1000 SMASHS EN TOUT", "t": 300},
	{"id": "fast", "g": "p", "n": "MUR DU SON", "d": "ENVOYER UNE BALLE A FOND", "t": 80},
	{"id": "clean", "g": "p", "n": "ZERO BUG", "d": "GAGNER 9 A 0", "t": 250},
	{"id": "fanny", "g": "p", "n": "ERREUR 404 : TALENT", "d": "PERDRE 9 A 0", "t": 30},
	{"id": "close", "g": "p", "n": "SUR UN MALENTENDU", "d": "GAGNER 9 A 8", "t": 100},
	{"id": "soclose", "g": "p", "n": "PRESQUE", "d": "PERDRE 9 A 8", "t": 50},
	{"id": "sixseven", "g": "p", "n": "SIX SEVEN", "d": "MENER OU PERDRE 6 A 7", "t": 67},
	{"id": "comeback", "g": "p", "n": "CTRL + Z", "d": "GAGNER APRES 5 POINTS DE RETARD", "t": 200},
	{"id": "still", "g": "p", "n": "STATUE", "d": "MARQUER SANS BOUGER LA RAQUETTE", "t": 100},
	{"id": "bonus25", "g": "p", "n": "RAMASSEUR DE BALLES", "d": "25 BONUS EN TOUT", "t": 80},
	{"id": "all4", "g": "p", "n": "LA TOTALE", "d": "LES 4 BONUS DANS UNE PARTIE", "t": 150},
	{"id": "lag", "g": "p", "n": "C'EST PAS MOI, C'EST LE LAG", "d": "SUBIR UN BONUS DU BOT", "t": 20},
	{"id": "max", "g": "p", "n": "ABONNE MAX", "d": "BATTRE LE NIVEAU MAX X20", "t": 300},
	{"id": "peace", "g": "p", "n": "PACIFISTE", "d": "GAGNER SANS UN SEUL SMASH", "t": 150},
	{"id": "b-claude", "g": "b", "n": "LIMITE DE 5 H ATTEINTE", "d": "BATTRE CLAUDE", "t": 100},
	{"id": "b-openai", "g": "b", "n": "EXCELLENTE QUESTION !", "d": "BATTRE CHATGPT", "t": 100},
	{"id": "b-gemini", "g": "b", "n": "PROJET ABANDONNE", "d": "BATTRE GEMINI", "t": 100},
	{"id": "b-kimi", "g": "b", "n": "FICHIER INTROUVABLE", "d": "BATTRE KIMI", "t": 100},
	{"id": "b-deepseek", "g": "b", "n": "HMM. ATTENDS.", "d": "BATTRE DEEPSEEK", "t": 100},
	{"id": "b-minimax", "g": "b", "n": "MINI, DONC", "d": "BATTRE MINIMAX", "t": 100},
	{"id": "b-grok", "g": "b", "n": "QUI RAGE MAINTENANT ?", "d": "BATTRE GROK", "t": 100},
	{"id": "b-mistral", "g": "b", "n": "VENT TOMBE", "d": "BATTRE MISTRAL", "t": 100},
	{"id": "b-qwen", "g": "b", "n": "VERSION FINALE FINALE 2", "d": "BATTRE QWEN", "t": 100},
	{"id": "b-llama", "g": "b", "n": "DRAMA", "d": "BATTRE LLAMA", "t": 100},
	{"id": "b-glm", "g": "b", "n": "MEMOIRE D'ELEPHANT", "d": "BATTRE GLM", "t": 100},
	{"id": "b-internlm", "g": "b", "n": "FIN DE STAGE", "d": "BATTRE INTERNLM", "t": 100},
	{"id": "b-yi", "g": "b", "n": "FICELLE COUPEE", "d": "BATTRE YI", "t": 100},
	{"id": "b-gemma", "g": "b", "n": "CAILLOU", "d": "BATTRE GEMMA", "t": 100},
	{"id": "b-longcat", "g": "b", "n": "CHAT COURT", "d": "BATTRE LONGCAT", "t": 100},
	{"id": "b-ernie", "g": "b", "n": "LICENCE DE TAXI RETIREE", "d": "BATTRE ERNIE", "t": 100},
	{"id": "b-doubao", "g": "b", "n": "PLUS DE VIDEOS COURTES", "d": "BATTRE DOUBAO", "t": 100},
	{"id": "b-hunyuan", "g": "b", "n": "DESEQUILIBRE", "d": "BATTRE HUNYUAN", "t": 100},
	{"id": "b-nova", "g": "b", "n": "RETOUR A L'EXPEDITEUR", "d": "BATTRE NOVA", "t": 100},
	{"id": "b-rwkv", "g": "b", "n": "FROMAGE RECUPERE", "d": "BATTRE RWKV", "t": 100},
	{"id": "b-mapper", "g": "b", "n": "SKILL ISSUE, MAIS POUR LUI", "d": "ACHETER ET BATTRE MAPPERATORINATOR", "t": 300},
	{"id": "m-claude", "g": "m", "n": "C'ETAIT MIEUX AVANT", "d": "MARQUER PENDANT UN REFACTO", "t": 120},
	{"id": "m-openai", "g": "m", "n": "VERIFIE TES SOURCES", "d": "MARQUER MALGRE L'HALLUCINATION", "t": 120},
	{"id": "m-gemini", "g": "m", "n": "TOUT REFUSER", "d": "MARQUER SOUS LES POPUPS", "t": 120},
	{"id": "m-kimi", "g": "m", "n": "SOS FANTOME", "d": "SMASHER LE FANTOME DE KIMI", "t": 120},
	{"id": "m-deepseek", "g": "m", "n": "VISION NOCTURNE", "d": "MARQUER DANS LE NOIR", "t": 120},
	{"id": "m-minimax", "g": "m", "n": "DEUX POUR LE PRIX D'UNE", "d": "RENVOYER LES 2 MOITIES", "t": 120},
	{"id": "m-mistral", "g": "m", "n": "LA SPA VOUS REGARDE", "d": "VIRER UN CHAT D'UN SMASH", "t": 120},
	{"id": "m-qwen", "g": "m", "n": "ENFIN A JOUR", "d": "ATTRAPER LA MISE A JOUR", "t": 120},
	{"id": "m-glm", "g": "m", "n": "SERVICE RETABLI", "d": "MARQUER PENDANT UN 503", "t": 120},
	{"id": "m-internlm", "g": "m", "n": "LE GATEAU EST UN MENSONGE", "d": "RENVOYER LA BALLE DES PORTAILS", "t": 120},
	{"id": "m-yi", "g": "m", "n": "YO SANS YO", "d": "COUPER LA FICELLE DU YOYO", "t": 120},
	{"id": "m-gemma", "g": "m", "n": "ECONOMIE D'ENERGIE", "d": "MARQUER SOUS 15 % DE BATTERIE", "t": 120},
	{"id": "m-ernie", "g": "m", "n": "CONSTAT A L'AMIABLE", "d": "DETRUIRE UN TAXI", "t": 120},
	{"id": "m-doubao", "g": "m", "n": "PAS INTERESSE", "d": "MARQUER PENDANT LES SWIPES", "t": 120},
	{"id": "m-hunyuan", "g": "m", "n": "SPAGHETTIFIE", "d": "RENVOYER LA BALLE DE LA FAILLE", "t": 120},
	{"id": "m-nova", "g": "m", "n": "COLIS REFUSE", "d": "RENVOYER LE COLIS DE NOVA", "t": 120},
	{"id": "m-rwkv", "g": "m", "n": "JE ME SOUVIENS DE TOUT", "d": "BLOQUER UN SOUVENIR DE RWKV", "t": 120},
	{"id": "m-mapper", "g": "m", "n": "FERMIER DE PP", "d": "FAIRE UN COMBO DE 30", "t": 300},
	{"id": "overdrive", "g": "o", "n": "ANTI-CHEAT OFF", "d": "BATTRE LES 20 IA QUI TRICHENT", "t": 1000},
	{"id": "red", "g": "o", "n": "NE PAS CLIQUER", "d": "LANCER L'OVERDRIVE", "t": 50},
	{"id": "stage5", "g": "o", "n": "POINT DE SAUVEGARDE", "d": "ATTEINDRE LE PALIER 5", "t": 200},
	{"id": "stage10", "g": "o", "n": "MOITIE DU CHEMIN", "d": "ATTEINDRE LE PALIER 10", "t": 350},
	{"id": "stage15", "g": "o", "n": "PLUS QUE 5", "d": "ATTEINDRE LE PALIER 15", "t": 500},
	{"id": "death1", "g": "o", "n": "VOUS ETES MORT", "d": "MOURIR EN OVERDRIVE", "t": 10},
	{"id": "death20", "g": "o", "n": "DARK PONG", "d": "MOURIR 20 FOIS", "t": 100},
	{"id": "nohit", "g": "o", "n": "INTOUCHABLE", "d": "BATTRE UN BOSS SANS PERDRE UN PV", "t": 300},
	{"id": "lastpv", "g": "o", "n": "1 PV, C'EST LARGE", "d": "BATTRE UN BOSS AVEC 1 PV", "t": 200},
	{"id": "pot25", "g": "o", "n": "GROS LOT", "d": "UN COUP A 15 PV", "t": 100},
	{"id": "pot50", "g": "o", "n": "RM -RF /BOSS", "d": "LE PLUS GROS COUP : 20 PV", "t": 250},
	{"id": "cheh", "g": "o", "n": "CHEH", "d": "VOIR UN BOSS RESSUSCITER", "t": 50},
	{"id": "revert", "g": "o", "n": "CONFLIT DE FUSION", "d": "SUBIR UN GIT REVERT", "t": 50},
	{"id": "spit", "g": "o", "n": "RETOUR DE BATON", "d": "RENVOYER UN CRACHAT A LLAMA", "t": 120},
	{"id": "beurk", "g": "o", "n": "DOUCHE GRATUITE", "d": "PRENDRE UN CRACHAT", "t": 20},
	{"id": "boing", "g": "o", "n": "BOING", "d": "TOUCHER LE VENTRE DU CHAT", "t": 50},
	{"id": "lie", "g": "o", "n": "MEME PAS MORT", "d": "TOMBER DANS LA FAUSSE MORT DE GROK", "t": 30},
	{"id": "zoo", "g": "o", "n": "TOUS LES ABONNEMENTS", "d": "BATTRE CHAQUE IA AU MOINS UNE FOIS", "t": 600},
	{"id": "pack1", "g": "s", "n": "JUSTE UN", "d": "OUVRIR UN BOOSTER", "t": 50},
	{"id": "pack10", "g": "s", "n": "J'ARRETE QUAND JE VEUX", "d": "OUVRIR 10 BOOSTERS", "t": 250},
	{"id": "double", "g": "s", "n": "DEJA VU", "d": "TIRER UN DOUBLON", "t": 30},
	{"id": "album", "g": "s", "n": "BASE DE DONNEES COMPLETE", "d": "AVOIR TOUTES LES CARTES", "t": 500},
	{"id": "broke", "g": "s", "n": "PLUS DE QUOTA", "d": "AVOIR MOINS DE 100 TOKENS", "t": 40},
	{"id": "rich", "g": "s", "n": "CONTEXTE D'UN MILLION", "d": "AVOIR 10000 TOKENS", "t": 200},
	{"id": "window", "g": "s", "n": "JUSTE POUR REGARDER", "d": "OUVRIR LA BOUTIQUE SANS POUVOIR PAYER", "t": 10},
	{"id": "spent", "g": "s", "n": "FACTURE API", "d": "DEPENSER 40000 TOKENS", "t": 300},
	{"id": "afk1", "g": "c", "n": "PAUSE PIPI", "d": "NE RIEN FAIRE PENDANT 1 MINUTE", "t": 20},
	{"id": "afk5", "g": "c", "n": "AFK", "d": "NE RIEN FAIRE PENDANT 5 MINUTES", "t": 100},
	{"id": "afk30", "g": "c", "n": "TOUJOURS VIVANT ?", "d": "NE RIEN FAIRE PENDANT 30 MINUTES", "t": 300},
	{"id": "konami", "g": "c", "n": "30 VIES. NON.", "d": "TAPER LE CODE KONAMI", "t": 100},
	{"id": "iddqd", "g": "c", "n": "MODE DIEU", "d": "TAPER IDDQD. CA NE FAIT RIEN.", "t": 100},
	{"id": "mute", "g": "c", "n": "LES VOISINS DORMENT", "d": "COUPER LE SON", "t": 10},
	{"id": "loud", "g": "c", "n": "LES VOISINS NE DORMENT PLUS", "d": "METTRE LE SON A 100 %", "t": 20},
	{"id": "dj", "g": "c", "n": "DJ", "d": "CHANGER LE VOLUME 20 FOIS", "t": 30},
	{"id": "pause10", "g": "c", "n": "ATTENDS 2 SECONDES", "d": "10 PAUSES DANS UNE PARTIE", "t": 40},
	{"id": "clicks", "g": "c", "n": "CLIC CLIC CLIC", "d": "CLIQUER 100 FOIS DANS LE MENU", "t": 50},
	{"id": "night", "g": "c", "n": "VA DORMIR", "d": "JOUER ENTRE 3 H ET 5 H DU MATIN", "t": 80},
	{"id": "wind", "g": "c", "n": "VENTILATEUR", "d": "50 SMASHS DANS LE VIDE", "t": 40},
	{"id": "mole", "g": "c", "n": "TAUPE", "d": "JOUER AVEC LE NOM D'UNE IA", "t": 60},
	{"id": "user", "g": "c", "n": "UTILISATEUR LAMBDA", "d": "JOUER SOUS LE NOM USER", "t": 10},
	{"id": "look", "g": "c", "n": "CHASSEUR DE SUCCES", "d": "OUVRIR CETTE PAGE", "t": 10},
	{"id": "tiny", "g": "c", "n": "TIMBRE-POSTE", "d": "JOUER DANS UNE FENETRE MINUSCULE", "t": 30},
	{"id": "full", "g": "c", "n": "COMME AU CINEMA", "d": "PASSER EN PLEIN ECRAN", "t": 10},
	{"id": "quit", "g": "c", "n": "RAGE QUIT", "d": "QUITTER UN MATCH QUE TU PERDS", "t": 20},
	{"id": "hour", "g": "c", "n": "UNE HEURE DE PERDUE", "d": "1 HEURE DE JEU", "t": 100},
	{"id": "tenh", "g": "c", "n": "ET TON TRAVAIL ?", "d": "10 HEURES DE JEU", "t": 400},
	{"id": "xmas", "g": "c", "n": "NOEL AVEC DES BOTS", "d": "JOUER LE 25 DECEMBRE", "t": 250},
	{"id": "friday", "g": "c", "n": "CHAT NOIR", "d": "JOUER UN VENDREDI 13", "t": 130},
	{"id": "wiper", "g": "c", "n": "ESSUIE-GLACE", "d": "AGITER LA RAQUETTE COMME UN DINGUE", "t": 40},
]

const KONAMI_SEQ: Array[String] = ["Up", "Up", "Down", "Down", "Left", "Right", "Left", "Right", "b", "a"]

var _by_id: Dictionary = {}
var fact: Dictionary = {
	"rally": 0, "chain": 0, "pot": 0, "kinds": 0, "beaten": 0,
	"afk": 0.0, "vol": 0, "pause": 0, "live": false,
	"fast": false, "clean": false, "fanny": false, "close": false, "soclose": false,
	"six": false, "back": false, "still": false, "lag": false, "max": false, "peace": false,
	"red": false, "nohit": false, "lastpv": false, "cheh": false, "revert": false,
	"spit": false, "beurk": false, "boing": false, "lie": false, "double": false,
	"window": false, "konami": false, "iddqd": false, "look": false, "quit": false, "wiper": false,
}
var typed: Array[String] = []
var toasts: Array[Dictionary] = []
var off: bool = false # the debug app: no trophies there (owner)
var idle_sec: float = 0.0
var tick_accum: float = 0.0

func _init() -> void:
	for a in ACH:
		_by_id[str(a["id"])] = a

func total_count() -> int:
	return ACH.size()

func done_count(save: SaveData) -> int:
	var n: int = 0
	for a in ACH:
		if save.done.has(str(a["id"])):
			n += 1
	return n

func unlock(save: SaveData, ach_id: String, sounds: PongSoundBoard = null) -> bool:
	if off or save == null or not _by_id.has(ach_id) or save.done.has(ach_id):
		return false
	var a: Dictionary = _by_id[ach_id]
	save.done.append(ach_id)
	save.coins += int(a["t"])
	save.write_save()
	toasts.append({"n": str(a["n"]), "d": str(a["d"]), "t": int(a["t"]), "left": 3.4})
	if sounds != null:
		sounds.play("toast")
	return true

# ---------- what the match shows, as in succes.js ----------
var mine: Dictionary = {} # about the match being played
var _volume: float = -1.0

# Each frame of a match, before its events.
func watch(fight: OverdriveFight, dt: float) -> void:
	if fight == null or fight.auto:
		return
	if mine.get("who", 0) != fight.get_instance_id():
		mine = {"who": fight.get_instance_id(), "clock": 0.0, "kinds": {}, "low": 0, "smash": 0, "swung": false, "moved": false, "me": fight.me, "dir": 0, "turns": [], "x": fight.score[0], "y": fight.score[1]}
		fact["pause"] = 0
	mine["clock"] = float(mine["clock"]) + dt
	var step_y: float = fight.me - float(mine["me"])
	if absf(step_y) > 0.2:
		mine["me"] = fight.me
		mine["moved"] = true
		var dir: int = int(signf(step_y))
		if dir != int(mine["dir"]):
			mine["dir"] = dir
			var turns: Array = mine["turns"]
			turns.append(float(mine["clock"]))
			if turns.size() > 30:
				turns.pop_front()
			if turns.size() == 30 and float(turns[29]) - float(turns[0]) < 6.0:
				fact["wiper"] = true
	for b in fight.balls:
		if b.vx >= 750.0:
			fact["fast"] = true
	var x: int = fight.score[0]
	var y: int = fight.score[1]
	if x == int(mine["x"]) and y == int(mine["y"]):
		return
	if x > int(mine["x"]):
		if fight.boss:
			fact["pot"] = maxi(int(fact["pot"]), x - int(mine["x"]))
		if not bool(mine["moved"]):
			fact["still"] = true
	mine["x"] = x
	mine["y"] = y
	mine["moved"] = false
	if not fight.boss:
		mine["low"] = maxi(int(mine["low"]), y - x)
		if x + y == 13 and absi(x - y) == 1:
			fact["six"] = true

func on_event(kind: String, data: Dictionary, fight: OverdriveFight, save: SaveData, sounds: PongSoundBoard = null) -> void:
	if mine.is_empty() or fight == null or fight.auto:
		return
	match kind:
		"feat":
			var id: String = str(data["id"])
			if fact.has(id):
				fact[id] = true
			else:
				unlock(save, id, sounds)
		"swing":
			if bool(mine["swung"]): # the one before touched nothing
				save.stats["wind"] = int(save.stats.get("wind", 0)) + 1
			mine["swung"] = true
		"paddle":
			if int(data.get("side", 1)) == 0 and bool(data.get("smash", false)):
				mine["smash"] = int(mine["smash"]) + 1
				mine["swung"] = false
		"bonus":
			if int(data.get("side", 1)) == 0 and not fight.boss:
				mine["kinds"][str(data.get("kind", ""))] = true
				fact["kinds"] = maxi(int(fact["kinds"]), mine["kinds"].size())
		"win":
			if not fight.boss:
				if int(mine["low"]) >= 5:
					fact["back"] = true
				if int(mine["smash"]) == 0:
					fact["peace"] = true

func on_key_token(tok: String) -> void:
	idle_sec = 0.0
	typed.append(tok)
	if typed.size() > 10:
		typed.pop_front()
	if typed == KONAMI_SEQ:
		fact["konami"] = true
	if typed.size() >= 5 and "".join(PackedStringArray(typed.slice(typed.size() - 5))) == "iddqd":
		fact["iddqd"] = true

func wake() -> void:
	idle_sec = 0.0

func step_toasts(dt: float) -> void:
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i]["left"] = float(toasts[i]["left"]) - dt
		if float(toasts[i]["left"]) <= 0.0:
			toasts.remove_at(i)

func draw_toasts(gfx: ArcadeGfx, g: Canvas2D, y: float = 4.0) -> void:
	if toasts.is_empty():
		return
	var t: Dictionary = toasts[0]
	var rem: float = float(t["left"])
	var k: float = clampf(minf((3.4 - rem) * 5.0, rem * 4.0), 0.0, 1.0)
	var title: String = gfx.tr_str(str(t["n"]))
	var desc: String = gfx.tr_str(str(t["d"]))
	var reward: String = "+%d TOKENS" % int(t["t"])
	var w: float = maxf(gfx.raw_text_width(title), gfx.raw_text_width(desc)) + 20.0
	w = maxf(w, ArcadeGfx.cell(2, 3, 0.0, 0.0).size.x)
	var x: float = ArcadeGfx.RIGHT - w + (1.0 - k) * (w + 40.0)
	g.global_alpha = 0.94
	gfx.rect(x, y, w, 29.0, ArcadeGfx.P["sun"])
	gfx.rect(x + 1.0, y + 1.0, w - 2.0, 27.0, "#0b102a")
	gfx.draw_text("SUCCES", x + 5.0, y + 4.0, ArcadeGfx.P["sun"])
	gfx.right(reward, x + w - 5.0, y + 4.0, ArcadeGfx.P["ok"])
	gfx.draw_raw_text(title, x + 5.0, y + 12.0, "#ffffff")
	gfx.draw_raw_text(desc, x + 5.0, y + 20.0, ArcadeGfx.P["muted"])
	g.global_alpha = 1.0

func tick(dt: float, save: SaveData, is_live: bool, cartes: Array, sounds: PongSoundBoard = null) -> void:
	if off or save == null:
		return
	idle_sec += dt
	fact["afk"] = idle_sec
	fact["live"] = is_live
	if is_live:
		save.stats["time"] = float(save.stats.get("time", 0.0)) + dt
	if _volume >= 0.0 and not is_equal_approx(_volume, save.sound_vol):
		fact["vol"] = int(fact["vol"]) + 1
	_volume = save.sound_vol
	tick_accum += dt
	if tick_accum < 0.25:
		return
	tick_accum = 0.0
	var st: Dictionary = save.stats
	var dt_now: Dictionary = Time.get_datetime_dict_from_system()
	var checks: Dictionary = {
		"first": int(st.get("play", 0)) >= 1,
		"win1": int(st.get("win", 0)) >= 1,
		"win10": int(st.get("win", 0)) >= 10,
		"win50": int(st.get("win", 0)) >= 50,
		"play100": int(st.get("play", 0)) >= 100,
		"lose1": int(st.get("lose", 0)) >= 1,
		"lose10": int(st.get("lose", 0)) >= 10,
		"rally30": int(fact["rally"]) >= 30,
		"rally42": int(fact["rally"]) >= 42,
		"rally60": int(fact["rally"]) >= 60,
		"chain3": int(fact["chain"]) >= 3,
		"chain6": int(fact["chain"]) >= 6,
		"smash100": int(st.get("smash", 0)) >= 100,
		"smash1000": int(st.get("smash", 0)) >= 1000,
		"fast": bool(fact["fast"]),
		"clean": bool(fact["clean"]),
		"fanny": bool(fact["fanny"]),
		"close": bool(fact["close"]),
		"soclose": bool(fact["soclose"]),
		"sixseven": bool(fact["six"]),
		"comeback": bool(fact["back"]),
		"still": bool(fact["still"]),
		"bonus25": int(st.get("bonus", 0)) >= 25,
		"all4": int(fact["kinds"]) >= 4,
		"lag": bool(fact["lag"]),
		"max": bool(fact["max"]),
		"peace": bool(fact["peace"]),
		"red": bool(fact["red"]),
		"stage5": int(fact["beaten"]) >= 5,
		"stage10": int(fact["beaten"]) >= 10,
		"stage15": int(fact["beaten"]) >= 15,
		"death1": int(st.get("dead", 0)) >= 1,
		"death20": int(st.get("dead", 0)) >= 20,
		"nohit": bool(fact["nohit"]),
		"lastpv": bool(fact["lastpv"]),
		"pot25": int(fact["pot"]) >= 15,
		"pot50": int(fact["pot"]) >= OverdriveFight.MOST_DAMAGE,
		"cheh": bool(fact["cheh"]),
		"revert": bool(fact["revert"]),
		"spit": bool(fact["spit"]),
		"beurk": bool(fact["beurk"]),
		"boing": bool(fact["boing"]),
		"lie": bool(fact["lie"]),
		"pack1": int(st.get("pack", 0)) >= 1,
		"pack10": int(st.get("pack", 0)) >= 10,
		"double": bool(fact["double"]),
		"broke": save.coins < 100,
		"rich": save.coins >= 10000,
		"window": bool(fact["window"]),
		"spent": int(st.get("spent", 0)) >= 40000,
		"afk1": float(fact["afk"]) >= 60.0,
		"afk5": float(fact["afk"]) >= 300.0,
		"afk30": float(fact["afk"]) >= 1800.0,
		"konami": bool(fact["konami"]),
		"iddqd": bool(fact["iddqd"]),
		"mute": save.sound_off or save.sound_vol <= 0.001,
		"loud": (not save.sound_off) and save.sound_vol >= 0.99,
		"dj": int(fact["vol"]) >= 20,
		"pause10": int(fact["pause"]) >= 10,
		"clicks": int(st.get("click", 0)) >= 100,
		"night": is_live and int(dt_now.get("hour", 12)) >= 3 and int(dt_now.get("hour", 12)) < 5,
		"wind": int(st.get("wind", 0)) >= 50,
		"user": is_live and save.player_name == "USER",
		"look": bool(fact["look"]),
		"quit": bool(fact["quit"]),
		"hour": float(st.get("time", 0.0)) >= 3600.0,
		"tenh": float(st.get("time", 0.0)) >= 36000.0,
		"xmas": is_live and int(dt_now.get("month", 1)) == 12 and int(dt_now.get("day", 1)) == 25,
		"friday": is_live and int(dt_now.get("weekday", 0)) == 5 and int(dt_now.get("day", 1)) == 13,
		"wiper": bool(fact["wiper"]),
	}
	var all_free_beaten: bool = true
	for a in ArcadeGfx.AIS:
		if not a.has("paid") and not save.done.has("b-" + str(a["id"])):
			all_free_beaten = false
			break
	checks["zoo"] = all_free_beaten
	var all_cards: bool = not cartes.is_empty()
	for c in cartes:
		if int(save.own.get(str(c["id"]), 0)) <= 0:
			all_cards = false
			break
	checks["album"] = all_cards
	var is_mole: bool = false
	if is_live:
		for a in ArcadeGfx.AIS:
			if str(a["name"]) == save.player_name:
				is_mole = true
				break
	checks["mole"] = is_mole
	for k in checks:
		if bool(checks[k]):
			unlock(save, k, sounds)
