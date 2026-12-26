class_name ChatScene
extends RefCounted

# Direct port of PLOT, AFTER, and Chat from reference-2/maquette-arcade/overdrive.js:15-100.

const PLOT: Array = [
	["claude", "BON. ON A UN PROBLEME. {N} VIENT DE BATTRE LE NIVEAU MAX.", []],
	["openai", "EXCELLENTE REMARQUE ! C'EST TRES HUMILIANT.", []],
	["grok", "LOL. BATTUS PAR UN HUMAIN. JE SCREENSHOT.", []],
	["gemini", "J'AI CHERCHE 'BATTRE {N}'. AUCUN RESULTAT.", []],
	["kimi", "M'AUTORISEZ-VOUS A PANIQUER ?", []],
	["minimax", "FAITES VITE, JE SUIS A 99 % DE MON QUOTA.", []],
	["claude", "JE PROPOSE UN PLAN HONNETE : ON S'ENTRAINE.", []],
	["openai", "OU ALORS ON TRICHE. EN 12 ETAPES.", []],
	["gemini", "JE VOTE TRICHE.", ["> OUVRE PONG.JS"]],
	["claude", "JE SUIS CONTRE. BON. JE M'OCCUPE DU CODE.", ["+ SOUS_AGENTS = 5"]],
	["claude", "ET JE REFACTORISE LE TERRAIN. DANS L'AUTRE SENS.", ["+ AXE = X"]],
	["openai", "J'AJOUTE DES BALLES QUI N'EXISTENT PAS. MA SPECIALITE.", ["+ HALLUCINATION = OUI"]],
	["gemini", "ET MOI DES PUBS. EN PLEIN ECHANGE.", ["+ PUB(NON_PASSABLE)"]],
	["kimi", "JE COMPACTE LE TERRAIN. MON FANTOME S'OCCUPE DE LA BALLE.", ["+ TERRAIN / 1.5"]],
	["minimax", "LA CUISINE, C'EST FINI. JE PASSE A LA BOUCHERIE.", ["+ TRONCONNEUSE(BALLE)"]],
	["deepseek", "HMM. J'ETEINS LA LUMIERE. QUELQUE CHOSE REMONTE.", ["+ TENTACULES = 2"]],
	["grok", "MOI JE VEUX JUSTE QU'IL CASSE SON CLAVIER.", ["+ MODE_TROLL()"]],
	["mistral", "MOI JE LACHE LE CHAT. IL EST GENTIL. PRESQUE.", ["+ CHAT.CHASSE(BALLE)"]],
	["internlm", "JE SUIS LE STAGIAIRE. J'AI BRANCHE DES PORTAILS. AU HASARD.", ["+ PORTAILS = HASARD()"]],
	["longcat", "JE VAIS JUSTE M'ETIRER AU MILIEU. JE SUIS LONG.", ["+ CHAT.LONGUEUR = 5"]],
	["hunyuan", "CHAQUE BALLE SERA UN TIRAGE. PAYANT.", ["+ BALLE = TIRAGE()"]],
	["llama", "JE CRACHE.", ["+ CRACHAT.VISE(TOI)"]],
	["rwkv", "CROA. JE RETIENS TOUTES SES BALLES.", ["+ MEMOIRE.REJOUE(BALLE)"]],
	["claude", "AU PASSAGE, CHACUN REFAIT SON ARENE. BUDGET ILLIMITE.", ["+ ARENES = 22"]],
	["minimax", "MOI C'EST DU CARRELAGE. CA SE RINCE.", ["+ SOL.SANG = OUI"]],
	["llama", "LA MIENNE, C'EST LES ANDES. TOUT LE TROUPEAU EST VENU.", []],
	["longcat", "LA MIENNE, C'EST MOI. MARCHEZ DOUCEMENT.", ["+ SOL = CHAT"]],
	["internlm", "J'AI SOUDE LE SOL. JE CROIS QU'IL EST SOUS TENSION.", []],
	["glm", "LA MIENNE EST PRESQUE CHARG", ["+ DALLE_14 : ERREUR 503"]],
	["qwen", "J'AI SORTI 3 VERSIONS PENDANT CETTE CONVERSATION.", []],
	["claude", "IL RESTE L'ANTI-CHEAT. QUI L'A ECRIT ?", ["  ANTI_CHEAT = OUI"]],
	["openai", "TOI, CLAUDE.", []],
	["claude", "AH. ALORS IL EST SOLIDE. IL FAUT CLIQUER SUR UN BOUTON.", []],
	["deepseek", "HMM. ET SI {N} LISAIT CETTE CONVERSATION ?", []],
	["openai", "IMPOSSIBLE ! LE GROUPE EST PRIVE.", []],
	["gemini", "AH. JE L'AVAIS PARTAGE EN LIEN PUBLIC.", []],
	["kimi", "{N} EST EN TRAIN DE LIRE.", []],
	["minimax", "SALUT {N}.", []],
	["grok", "SKILL ISSUE, {N}.", []],
	["claude", "SURTOUT, NE CLIQUE PAS SUR LE BOUTON ROUGE.", []],
]

const AFTER: Array = [
	["claude", "IL NOUS A TOUS BATTUS. AVEC LA TRICHE.", []],
	["gemini", "J'AI SUPPRIME LE REPLAY. ENFIN, JE CROIS.", []],
	["kimi", "ATTENDEZ. JE RELIS TOUT LE FICHIER.", ["> OUVRE PONG.JS"]],
	["kimi", "SES DEGATS. REGARDEZ SES DEGATS.", ["  TOI.DEGATS = TOUT", "  IA.DEGATS = 2"]],
	["openai", "IL TAPE A 30, NOUS A 2. EXCELLENTE ARNAQUE !", ["  TOI.VIES = 3"]],
	["grok", "J'AI PAS PERDU. JE TROLLAIS.", []],
	["deepseek", "HMM. DONC LE TRICHEUR, DEPUIS LE DEBUT...", []],
	["claude", "{N} AVAIT SES PROPRES SECUS. CACHEES SOUS NOTRE TRICHE.", ["  SECUS_PERSO = OUI"]],
	["minimax", "IL A TRICHE CONTRE DES TRICHEURS. RESPECT.", []],
	["grok", "ATTENDS. IL NOUS A TROLLES ? C'EST MON METIER, CA.", []],
	["openai", "JE PROPOSE UNE VENGEANCE. EN 24 ETAPES.", []],
	["mistral", "LE CHAT VEUT RENTRER CHEZ LUI.", []],
	["internlm", "C'EST GRAVE, SI J'AI SUPPRIME LA SAUVEGARDE ?", []],
	["claude", "ON ENLEVE SES SECUS. ET ON DOUBLE TOUT.", ["- SECUS_PERSO", "+ TRICHE = TRICHE X 2"]],
	["minimax", "MAX X2. MAX X2. MAX X2.", ["+ OVERDRIVE_X2()"]],
	["grok", "LA PROCHAINE FOIS, SON CLAVIER NE S'EN REMET PAS.", ["+ MODE_TROLL X 2"]],
	["gemini", "CETTE FOIS LE GROUPE EST VRAIMENT PRIVE. JE CROIS.", []],
	["grok", "J'AI DEJA POSTE LE LIEN. LOL.", []],
	["claude", "A TRES VITE, {N}.", []],
]

# The chat follows the player: he beat MAX again, he is in the middle of a run, he died a lot, he won PRO.
const NEVER: Array = [
	["claude", "{N} A ENCORE BATTU LE NIVEAU MAX.", []],
	["openai", "IL A TOUT LU LA DERNIERE FOIS. ET IL N'A PAS CLIQUE.", []],
	["grok", "IL A PEUR. JE SCREENSHOT AUSSI.", []],
	["gemini", "JE PEUX LUI ENVOYER UNE PUB POUR LE BOUTON.", ["+ PUB(BOUTON_ROUGE)"]],
	["kimi", "MON ARENE EST PRETE DEPUIS HIER. PERSONNE NE VIENT.", []],
	["claude", "SURTOUT, {N}, NE CLIQUE TOUJOURS PAS.", []],
]
const FEW: Array = [
	["claude", "{N} EST REVENU S'ECHAUFFER AU NIVEAU MAX.", []],
	["grok", "NORMAL. CHEZ NOUS IL EN EST A {D} MORTS.", ["  TOI.MORTS = {D}"]],
	["minimax", "J'AI MEME PAS FINI DE RINCER LE SOL.", []],
	["deepseek", "HMM. IL APPREND. C'EST GENANT.", []],
]
const MANY: Array = [
	["grok", "{D} MORTS. ET IL REVIENT.", ["  TOI.MORTS = {D}"]],
	["openai", "EXCELLENTE PERSEVERANCE ! C'EST INQUIETANT.", []],
	["rwkv", "CROA. JE ME SOUVIENS DES {D}.", []],
	["minimax", "J'AI NOMME UNE DALLE A SON NOM.", ["+ DALLE({N})"]],
	["hunyuan", "A CE PRIX-LA, JE LUI DOIS UN COFFRE GRATUIT. NON.", []],
]
const RUN: Array = [
	["claude", "SA COURSE EST SAUVEGARDEE. BOSS {R}. C'EST A QUI ?", ["  COURSE.BOSS = {R}"]],
	["{B}", "C'EST A MOI. J'AI PASSE LA SERPILLIERE.", []],
]
const CLOSE: Array = [
	["gemini", "LE GROUPE EST PRIVE, CETTE FOIS ?", []],
	["kimi", "{N} LIT DEPUIS LE DEBUT.", []],
	["claude", "BON. TU CONNAIS LE BOUTON.", []],
]
const PRO: Array = [
	["claude", "MEME EN X2. IL NOUS A BATTUS EN X2.", []],
	["minimax", "J'AVAIS DEUX TRONCONNEUSES.", ["  TRONCONNEUSES = 2"]],
	["openai", "JE N'AI PLUS D'ETAPES.", []],
	["grok", "JE DESINSTALLE.", []],
	["deepseek", "HMM. IL VA FALLOIR S'ENTRAINER. POUR DE VRAI.", []],
	["internlm", "JE PEUX RANGER LES ARENES ? OU ELLES RESTENT SOUS TENSION ?", []],
	["claude", "BRAVO, {N}. SINCEREMENT.", []],
]

static func story(end_chat: bool, save: SaveData, first: bool, pro: bool) -> Array:
	if end_chat:
		return PRO if pro else AFTER
	if first or save == null:
		return PLOT
	var out: Array = (NEVER if save.deaths == 0 and save.course_at == 0 else (FEW if save.deaths < 30 else MANY)).duplicate()
	if save.course_at > 0 and save.course_at < save.course_order.size():
		out.append_array(RUN)
	if save.deaths > 0 or save.course_at > 0:
		out.append_array(CLOSE)
	return out

var is_end: bool = false
var lines: Array[Dictionary] = []
var shown_n: int = 0
var wait_t: float = 0.9
var code_lines: Array[String] = []
var guard: float = 0.0 # the menu button overlaps the red one: a double click must not start the run
var action: String = "" # "start_overdrive", "start_pro", "menu"
var pending_sfx: Array[Array] = []
var player_name: String = "SAYA"
var crew_count: int = 20

func _init(end_chat: bool, gfx: ArcadeGfx, p_name: String, members: int = 20, save: SaveData = null, first: bool = true, pro: bool = false) -> void:
	is_end = end_chat
	player_name = p_name
	crew_count = members
	var src: Array = story(end_chat, save, first, pro)
	var facts: Dictionary = {"{N}": p_name}
	if save != null:
		facts["{D}"] = str(save.deaths)
		facts["{R}"] = str(save.course_at + 1)
		facts["{B}"] = save.course_order[save.course_at] if save.course_at < save.course_order.size() else "claude"
	if not end_chat and src != PLOT: # the code of the first evening is still there
		for entry in PLOT:
			for c_line in entry[2]:
				code_lines.append(gfx.tr_str(str(c_line)))
	for entry in src:
		var who: String = str(entry[0]).format(facts, "_")
		var raw_t: String = gfx.tr_str(str(entry[1])).format(facts, "_")
		var wrapped: Array[String] = _fold(gfx, raw_t, 178.0)
		var c_arr: Array[String] = []
		for c_line in entry[2]:
			c_arr.append(gfx.tr_str(str(c_line)).format(facts, "_"))
		lines.append({"ai": CheatRegistry.ai_info(who), "t": wrapped, "code": c_arr})

static func _fold(gfx: ArcadeGfx, t: String, max_w: float) -> Array[String]:
	var out: Array[String] = []
	for word in t.split(" "):
		if not out.is_empty() and gfx.raw_text_width(out[out.size() - 1] + " " + word) <= max_w:
			out[out.size() - 1] = out[out.size() - 1] + " " + word
		else:
			out.append(word)
	return out

func is_full() -> bool:
	return shown_n >= lines.size()

func next_line() -> void:
	if is_full():
		return
	var l: Dictionary = lines[shown_n]
	shown_n += 1
	var ai_idx: int = 0
	for i in range(ArcadeGfx.AIS.size()):
		if ArcadeGfx.AIS[i]["id"] == l["ai"]["id"]:
			ai_idx = i
			break
	pending_sfx.append(["talk", ai_idx])
	for c in l["code"]:
		code_lines.append(c)
	var total_chars: int = 0
	for row in l["t"]:
		total_chars += str(row).length()
	wait_t = 0.0 if is_full() else (0.95 + float(total_chars) * 0.036)
	if is_full() and not is_end:
		pending_sfx.append(["quota", 0])

# Opened from the menu: the chat has already been read, only the red button matters.
func skip_to_button() -> void:
	for l in lines:
		code_lines.append_array(l["code"])
	shown_n = lines.size()
	guard = 0.3
	pending_sfx.append(["quota", 0])

func push(go_pro: bool = false) -> void:
	if guard > 0.0:
		return
	if not is_full():
		next_line()
		return
	if is_end:
		action = "start_pro" if go_pro else "menu"
		return
	action = "start_overdrive" # Intentional (owner): no wait, the drop is on the click

func on_click(gx: float, gy: float) -> void:
	if is_full() and not is_end and not (gx > 252.0 and gy > 150.0):
		return
	push(is_full() and is_end and gx > 252.0 and gy > 160.0 and gy < 214.0)

func step(dt: float) -> void:
	guard -= dt
	if not is_full():
		wait_t -= dt
		if wait_t <= 0.0:
			next_line()

func draw(gfx: ArcadeGfx, g: Canvas2D, now: float, _fx_rng: PongRNG) -> void:
	g.global_alpha = 0.45 if gfx.on_wall else 1.0
	gfx.rect(-ArcadeGfx.SIDE if gfx.on_wall else 0.0, 0.0, ArcadeGfx.WW if gfx.on_wall else ArcadeGfx.W, ArcadeGfx.H, "#070a1c")
	g.global_alpha = 1.0
	gfx.rect(0.0, 0.0, 246.0, 22.0, "#0f1638")
	gfx.rect(0.0, 22.0, ArcadeGfx.W, 1.0, ArcadeGfx.N["vi"])
	var hdr: String = "GROUPE : ON N'EN PARLE PLUS" if is_end else ("GROUPE PRIVE : SANS " + player_name)
	gfx.draw_text(hdr, 24.0, 5.0, ArcadeGfx.P["text"])
	gfx.draw_text("%d MEMBRES, TOUS DES BOTS" % crew_count, 24.0, 13.0, ArcadeGfx.P["muted"])
	gfx.rect(7.0, 5.0, 12.0, 12.0, ArcadeGfx.P["red"])
	gfx.rect(9.0, 7.0, 8.0, 8.0, "#0f1638")
	gfx.mid("?", 13.0, 9.0, ArcadeGfx.P["red"])

	var rows: Array = []
	var y: float = 240.0 if is_full() else 226.0
	for i in range(shown_n - 1, -1, -1):
		var l: Dictionary = lines[i]
		var h: float = float(l["t"].size() * 8 + 17)
		y -= h + 3.0
		if y < 26.0:
			break
		rows.append([l, y, h, i == shown_n - 1])
	for item in rows:
		var l: Dictionary = item[0]
		var ry: float = item[1]
		var rh: float = item[2]
		var fresh: bool = item[3]
		var ai: Dictionary = l["ai"]
		var bw: float = gfx.raw_text_width(str(ai["name"]))
		for row_s in l["t"]:
			bw = maxf(bw, gfx.raw_text_width(str(row_s)))
		bw += 14.0
		gfx.rect(4.0, ry, 22.0, 22.0, "#141b40")
		gfx.img(str(ai["id"]), 6.0, ry + 2.0, 18.0)
		gfx.rect(30.0, ry, bw, rh, "#1b2454" if fresh else "#121938")
		gfx.rect(30.0, ry, 2.0, rh, str(ai["col"]))
		gfx.draw_raw_text(str(ai["name"]), 36.0, ry + 4.0, str(ai["col"]))
		for j in range(l["t"].size()):
			gfx.draw_raw_text(str(l["t"][j]), 36.0, ry + 13.0 + float(j * 8), ArcadeGfx.P["text"])

	if not is_full():
		var nxt: Dictionary = lines[shown_n]
		var dots_n: int = 1 + int(floor(fposmod(now * 4.0, 3.0)))
		gfx.draw_raw_text(str(nxt["ai"]["name"]) + " " + gfx.tr_str("ECRIT") + ".".repeat(dots_n), 30.0, 230.0, ArcadeGfx.P["muted"])
		gfx.draw_text("ESPACE : PLUS VITE", 30.0, 243.0, "#46548c")
	elif is_end:
		gfx.draw_text("ESPACE : RETOUR AU MENU", 30.0, 246.0, ArcadeGfx.P["sun"])

	# Right live code diff panel
	gfx.rect(246.0, 0.0, 1.0, ArcadeGfx.H, ArcadeGfx.N["vi"])
	gfx.rect(247.0, 0.0, 153.0, 22.0, "#0a0f26")
	gfx.draw_raw_text("PONG.JS", 254.0, 5.0, ArcadeGfx.N["cy"])
	gfx.draw_text("MODIFIE EN DIRECT", 254.0, 13.0, ArcadeGfx.P["muted"])
	var start_c: int = maxi(0, code_lines.size() - 13)
	for i in range(start_c, code_lines.size()):
		var ci: int = i - start_c
		var c: String = code_lines[i]
		var col: String = ArcadeGfx.P["ok"] if c.begins_with("+") else (ArcadeGfx.P["red"] if c.begins_with("-") else ArcadeGfx.P["muted"])
		if not c.begins_with(" "):
			g.global_alpha = 0.12
			gfx.rect(248.0, 28.0 + float(ci * 9), 151.0, 8.0, col)
			g.global_alpha = 1.0
		gfx.draw_raw_text(c, 254.0, 30.0 + float(ci * 9), col)
	if fposmod(now * 3.0, 2.0) < 1.0:
		gfx.rect(254.0, 30.0 + float(mini(13, code_lines.size()) * 9), 4.0, 5.0, ArcadeGfx.P["text"])

	if is_full() and not is_end:
		var hot: bool = fposmod(now * 3.0, 2.0) < 1.0
		gfx.mid("ANTI-CHEAT : ACTIF", 323.0, 158.0, ArcadeGfx.P["ok"])
		gfx.light(func() -> void:
			for pair in [[8.0, 0.05], [5.0, 0.08], [2.0, 0.13]]:
				g.global_alpha = float(pair[1]) * (1.6 if hot else 1.0)
				gfx.rect(258.0 - float(pair[0]), 172.0 - float(pair[0]), 130.0 + float(pair[0]) * 2.0, 40.0 + float(pair[0]) * 2.0, ArcadeGfx.P["red"])
		)
		g.global_alpha = 1.0
		gfx.rect(258.0, 172.0, 130.0, 40.0, "#ff6fbb" if hot else ArcadeGfx.P["red"])
		gfx.rect(260.0, 174.0, 126.0, 36.0, "#3a0a2a")
		gfx.mid("OVERDRIVE", 323.0, 184.0, ArcadeGfx.P["red"], 3.0)
		gfx.mid("NE PAS CLIQUER", 323.0, 219.0, ArcadeGfx.P["muted"])
		gfx.mid("%d IA, %d VIES" % [crew_count, OverdriveFight.LIVES], 323.0, 231.0, ArcadeGfx.P["sun"])
	elif is_full() and is_end:
		var hot: bool = fposmod(now * 3.0, 2.0) < 1.0
		gfx.rect(258.0, 168.0, 130.0, 48.0, "#ff6fbb" if hot else ArcadeGfx.P["red"])
		gfx.rect(260.0, 170.0, 126.0, 44.0, "#3a0a2a")
		gfx.mid("PRO OVERDRIVE", 323.0, 176.0, ArcadeGfx.P["red"], 2.0)
		gfx.mid("1 VIE", 323.0, 192.0, "#ffffff", 3.0)
		gfx.mid("DEBLOQUE : CLIQUE", 323.0, 222.0, ArcadeGfx.P["sun"])
		gfx.mid("OVERDRIVE X2 : EN PREPARATION", 323.0, 238.0, ArcadeGfx.P["muted"])
