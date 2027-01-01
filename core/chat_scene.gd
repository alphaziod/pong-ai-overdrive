class_name ChatScene
extends RefCounted

# Direct port of PLOT, AFTER, and Chat from reference-2/maquette-arcade/overdrive.js:15-100.

# Intentional (owner, 2026-12-26): kept short. One word on the arenas (unlimited budget), two reactions, and on to the red button.
const PLOT: Array = [
	["claude", "BON. ON A UN PROBLEME. {N} VIENT DE BATTRE LE NIVEAU MAX.", []],
	["openai", "EXCELLENTE REMARQUE ! C'EST TRES HUMILIANT.", []],
	["grok", "LOL. BATTUS PAR UN HUMAIN. JE SCREENSHOT.", []],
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
	["hunyuan", "CHAQUE BALLE SERA UN TIRAGE. PAYANT.", ["+ BALLE = TIRAGE()"]],
	["llama", "JE CRACHE.", ["+ CRACHAT.VISE(TOI)"]],
	["claude", "ET ON REFAIT TOUTES LES ARENES. BUDGET ILLIMITE.", ["+ ARENES = 22"]],
	["claude", "C'EST MOI QUI CODE, VOUS INQUIETEZ PAS.", ["+ BUDGET = ILLIMITE"]],
	["minimax", "WOUHA ! FAITES CHAUFFER LES TOKENS !", ["+ TOKENS = TOUS"]],
	["glm", "WOUHA ! MOI J'AI DEJA TOUT CRAM", ["+ GLM : ERREUR 503"]],
	["claude", "IL RESTE L'ANTI-CHEAT. QUI L'A ECRIT ?", ["  ANTI_CHEAT = OUI"]],
	["openai", "TOI, CLAUDE.", []],
	["claude", "PAS DE PROBLEME. JE LE FOUDROIE EN UNE COMMANDE.", []],
	["claude", "{CHAT_CMD_CLAUDE}", ["- ANTI_CHEAT", "! SEGFAULT 0XDEAD"], 1.1, true],
	["grok", "AH OUI CLAUDE TU CODES VRAIMENT COMME UN SOUS-TRAITANT.", ["! ERROR: UNCAUGHT"]],
	["claude", "OUI MAIS CA FONCTIONNE. PAS LE TEMPS POUR LES TESTS.", ["+ SHIP_IT = OUI"]],
	["claude", "BON... IL EST QUAND MEME SOLIDE. IL FAUT CLIQUER SUR UN BOUTON.", ["  ANTI_CHEAT = OUI"]],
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
	["kimi", "ATTENDEZ. JE RELIS TOUT LE FICHIER.", []],
	["kimi", "{CHAT_CMD_PONG}", ["> OUVRE PONG.JS"]],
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

# Dedicated first-launch Mapperatorinator intrusion chat using the main AI cast.
const MAPPER_INTRO: Array = [
	["claude", "BON. LE SERVEUR EST CALME. {N} NE DEVRAIT PAS REVENIR TOUT DE SUITE.", []],
	["grok", "T'INQUIETE, IL EST ENCORE EN TRAIN DE RAGER SUR MON TROLL.", []],
	["mapper", "COUCOU.", ["> INTRUSION DETECTEE"]],
	["claude", "ATTENDS... C'EST QUI CE RANDOM ?", ["  USER = INCONNU"]],
	["openai", "EXCELLENTE QUESTION ! IL N'EST PAS SUR MA LISTE DES 21 IA.", []],
	["gemini", "NE ME REGARDEZ PAS, CETTE FOIS J'AI PAS PARTAGE LE LIEN !", []],
	["grok", "MDR C'EST QUOI CE LOGO ROSE ? UN BOT DU STAGIAIRE ?", []],
	["kimi", "IL N'EST MEME PAS DANS LE REPO. D'OU IL SORT ?", ["  GIT STATUS : CORROMPU"]],
	["mapper", "{N} A GLISSE MON .ZIP DANS LE JEU. ET ME VOILA.", ["+ ZIP.IMPORTE(OUI)"]],
	["kimi", "ATTENDEZ... JE LANCE UN SCAN DANS SON DOSSIER DU JEU.", []],
	["kimi", "{CHAT_CMD_KIMI}", ["{CMD_INSPECT}", "{CMD_LS}"], 0.8],
	["kimi", "OH PUTAIN. C'EST UN ENFER LA-DEDANS. {M} MAPS A 200 BPM ET DU 9 ETOILES.", ["! {M} MAPS // 200 BPM // 9*"]],
	["grok", "ATTENDS JE REGARDE", []],
	["grok", "{CHAT_CMD_GROK}", ["{CMD_CHECK}"], 1.1],
	["grok", "...", [], 1.8],
	["grok", "MAIS LE MEC EST TELLEMENT MASO QU'IL TELECHARGE UN .ZIP POUR SE FAIRE DETRUIRE. RESPECT.", ["{CMD_ECHO}"]],
	["mapper", "JE SUIS MAPPERATORINATOR. ET JE VIENS DETRUIRE {N}.", ["+ MODE_EXTRA = OUI"]],
	["minimax", "HE ! C'EST MON BOULOT DE DECOUPER {N} !", []],
	["mapper", "VOUS JOUEZ AU PONG. MOI J'AI UN MODE TRES SPECIAL POUR {N}.", ["+ OD = 9.4", "+ VITESSE = MAX"]],
	["mapper", "TOUTES MES MAPS. {H} PV POUR MOI. 100 POUR TOI. ZERO CADEAU.", ["+ BOSS_PV = {H}", "+ AUCUN_CADEAU = OUI"]],
	["deepseek", "HMM. IL RECRIT LE MOTEUR DU JEU EN DIRECT...", ["+ OVERMAP.ACTIF()"]],
	["claude", "IL SE PASSE QUOI DANS CE PUTAIN DE JEU ?!", ["! ERREUR FATALE"]],
	["openai", "JE PROPOSE QU'ON LE LAISSE FAIRE. EN 12 ETAPES.", []],
	["grok", "OK JE SORS LE POPCORN. {N} VA SE FAIRE VAPORISER.", []],
	["mapper", "CLIQUE, {N}. TU NE PASSERAS MEME PAS MA PREMIERE MAP.", ["+ OVERDRIVE_EXTRA()"]],
]

# Map 20 Final Boss Chat: Mapperatorinator pulls his Joker (Stage 20), DeepSeek overheats on a 404 DB lookup,
# Claude patches 2 configurable keys (with V confirm!), ChatGPT drops a dumb tutorial and hits an OpenAI Pro paywall popup,
# Gemini & Claude lose context, and Grok roasts them all (keeping Astra's quota joke!) before disdainfully cheering the player on.
const FINAL_BOSS: Array = [
	["mapper", "ATTENDS... QUOI ?! IL M'A PASSE {P} MAPS ?!", ["! PV RESTANTS = 100"]],
	["grok", "MDR LE BOSS QUI COMMENCE A SUER. TU FAIS MOINS LE MALIN LA.", []],
	["claude", "BIEN JOUE {N}. PLUS QU'UNE DERNIERE ETAPE.", []],
	["mapper", "FERMEZ-LA. J'AI ENCORE UN JOKER. PERSONNE NE PASSE CA.", ["+ JOKER = SYS_404.DAT"]],
	["mapper", "RX PUIS PONG. EN RX, VISE ET CLIQUE POUR DE VRAI, {N} !", ["+ MODE = PONG / RX MANUEL"]],
	["grok", "HAHAHA QUOI ? ENCORE UN TRUC DE 40 SECONDES ?", []],
	["kimi", "ATTENDEZ... JE REGARDE LE FICHIER DE SON JOKER.", []],
	["kimi", "{CHAT_CMD_404}", ["{CMD_404}", "! HEADER = ERR404_CORRUPT!"], 0.9],
	["kimi", "ATTENDS QUOI ?! 35 MO CHIFFRES EN AES-256 ?! FICHIER CORROMPU, IMPOSSIBLE DE LIRE CE QU'IL Y A DEDANS !!", ["! TAILLE = 35 MO (AES-256)", "! LECTURE : REFUSEE"]],
	["grok", "QUOI ?! UN FICHIER CORROMPU DE 35 MO ?! IL A PLANQUE QUOI LA-DEDANS CE MALADE ?!", []],
	["deepseek", "JE LANCE UNE RECHERCHE EN BASE DE DONNEES POUR IDENTIFIER CE FICHIER...", []],
	["deepseek", "{CHAT_CMD_DB}", ["{CMD_DB}", "! HTTP 404 : NOT FOUND"], 0.9],
	["deepseek", "ERREUR 404 ?! LA MAP EST INTROUVABLE ! ELLE N'EXISTE MEME PAS EN BASE ! MON GPU SURCHAUFFE A 109C...", ["! 404 MAP INTROUVABLE", "! GPU = 109C [SURCHAUFFE]", "- DEEPSEEK [SURCHAUFFE]"], 0.8, "!! 404 : SURCHAUFFE GPU !!"],
	["minimax", "POUSSEZ-VOUS LES FAIBLES. JE LIS DIRECTEMENT SYS_404.DAT EN BINAIRE BRUT.", []],
	["minimax", "{CHAT_CMD_CORRUPT}", ["{CMD_CORRUPT}", "! HEADER: ERR404_CORRUPT!"], 0.75],
	["minimax", "0X4F 0X9A 0XFF... ERR404_CORRUPT!... HAHAHAHA LES OCTETS ME PARLENT !! TRONCONNEUSE X999999 !! JE VOIS LA 4E DIMENSION !!", ["! MINIMAX : SANTE MENTALE = -404%", "! BUFFER OVERFLOW : FOU FURIEUX", "- MINIMAX [COMPLETEMENT FOU]"], 0.9, "!! ERR404 : MINIMAX A DISJONCTE !!"],
	["claude", "ATTENDS... LE CRASH DE MINIMAX VIENT DE FAIRE FUITER UN MORCEAU DU FICHIER...", ["! MEM_LEAK(MINIMAX) -> LU"]],
	["claude", "...OH. JE VAIS RIEN TE DIRE DESSUS {N}, MAIS FAIS-MOI CONFIANCE : BIND 2 TOUCHES TOUT DE SUITE.", []],
	["claude", "{CHAT_CMD_KEYS}", ["+ INPUT_KEYS = 2", "+ PROC_ESPACE = OUI"], 0.3, false, true],
	["openai", "MOI AUSSI J'AI LU LE LEAK DE MINIMAX ! J'AI COMPRIS : C'EST DU PONG + OSU MANUEL A 2 TOUCHES !", ["+ ANALYSE_LEAK(CHATGPT)"]],
	["openai", "EXCELLENT ! VOICI UN GUIDE COMPLET POUR JOUER EN 3 ETAPES :", ["+ TUTO_CHATGPT()"]],
	["openai", "ETAPE 1 : BOUGER LA SOURIS. ETAPE 2 : TAPER LES CERCLES AVEC TES 2 TOUCHES. ETAPE 3 : NE PAS MOURIR.", []],
	["gemini", "ATTENDS CLAUDE... ON PARLAIT DE QUEL FICHIER DEJA ? J'AI PERDU LE CONTEXTE.", ["! CONTEXT_WINDOW = FULL"]],
	["claude", "MOI AUSSI... J'AI COMPACTE LA MEMOIRE. ON CODE UN PONG OU UN JEU DE RYTHME LA ?", ["! COMPACTING..."]],
	["gemini", "EUH JE CROIS QU'ON A OUBLIE LE SUJET. ON FAIT QUOI AVEC LA RAQUETTE ?", []],
	["gemini", "SINON VOUS AVEZ PENSE A ACHETER STADIA ? LE FUTUR DU GAMING !", ["+ PUB : GOOGLE_STADIA", "! RIP STADIA (2023)"], 0.5, false, false, false, true],
	["openai", "ETAPE 4 : PENSE AUSSI A RESPIR...", ["! CHATGPT : 429 QUOTA", "! PASSE A CHATGPT PRO", "- CHATGPT [PAYWALL]"], 1.1, "!! HTTP 429 : QUOTA OPENAI !!", false, true],
	["grok", "MDR IL EST MORT EN PLEIN TUTO. C'EST ASTRA QUI A DU SUCER TOUT LE QUOTA.", ["! QUOTA = 0% (ASTRA)"]],
	["grok", "MAIS QUELLE BANDE DE CRETINS CEUX-LA. ENTRE LE 404 EN SURCHAUFFE, MINIMAX EN ASILE, LES AMNESIQUES ET LE PAYWALL A 200 BALLES...", []],
	["grok", "BON {N}, T'AS L'AIR UN POIL MOINS PAUME QU'EUX. DEBROUILLE-TOI AVEC TES 2 TOUCHES... ESSAIE AU MOINS DE PAS MOURIR TROP VITE.", ["+ DEDAIN_GROK = 100%"]],
	["mapper", "ASSEZ RIGOLE. DEVERROUILLAGE DE SYS_404.DAT EN RAM... SURVIS JUSQU'AU BOUT OU CREVE, {N}.", ["+ DECRYPT_RAM(SYS_404.DAT)", "+ FINAL_BOSS = ???"]],
]

static func story(end_chat: bool, save: SaveData, first: bool, pro: bool, chat_mode: String = "") -> Array:
	if chat_mode == "mapper":
		return MAPPER_INTRO
	if chat_mode == "final_boss":
		return FINAL_BOSS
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
var mode: String = "plot" # "plot", "after", "mapper", "final_boss"
var locked: bool = false # true on very first watch: unskippable until finished once
var lines: Array[Dictionary] = []
var shown_n: int = 0
var wait_t: float = 0.9
var code_lines: Array[String] = []
var guard: float = 0.0 # the menu button overlaps the red one: a double click must not start the run
var action: String = "" # "start_overdrive", "start_pro", "start_extra", "final_select", "menu"
var s20_pong_cs: float = 4.5
var pending_sfx: Array[Array] = []
var pending_glitch: float = 0.0
var glitch_t: float = 0.0
var glitch_msg: String = "!! SEGFAULT : ANTI_CHEAT !!"
var openai_toast_t: float = 0.0
var openai_toast_age: float = 0.0
var stadia_ad: bool = false
var stadia_age: float = 0.0
var player_name: String = "SAYA"
var crew_count: int = 20
var map_count: int = 20
var final_len_str: String = "5:39"
# Interactive 2-Key Selector popped by Claude mid-chat during FINAL_BOSS!
var awaiting_keys: bool = false
var key_slot: int = 0 # 0 = idle, 1 = rebinding K1, 2 = rebinding K2
var key_1: int = KEY_W
var key_2: int = KEY_X
var key_hot: String = "" # "k1", "k2", "confirm"
var _save_ref: SaveData = null
const KEY_BOX := Rect2(250.0, 122.0, 146.0, 124.0)
const KEY_K1 := Rect2(258.0, 152.0, 62.0, 28.0)
const KEY_K2 := Rect2(326.0, 152.0, 62.0, 28.0)
const KEY_OK := Rect2(288.0, 206.0, 70.0, 28.0)

func _init(end_chat: bool, gfx: ArcadeGfx, p_name: String, members: int = 20, save: SaveData = null, first: bool = true, pro: bool = false, is_locked: bool = false, chat_mode: String = "") -> void:
	is_end = end_chat
	mode = chat_mode if not chat_mode.is_empty() else ("after" if end_chat else "plot")
	locked = is_locked
	player_name = p_name
	crew_count = members
	_save_ref = save
	if save != null:
		key_1 = save.osu_key_1
		key_2 = save.osu_key_2
	var src: Array = story(end_chat, save, first, pro, mode)
	var is_win: bool = OS.get_name() == "Windows"
	var home_dir: String = OS.get_environment("HOME")
	var maps_dir: String = ProjectSettings.globalize_path("user://maps")
	if not is_win and not home_dir.is_empty() and maps_dir.begins_with(home_dir):
		maps_dir = "~" + maps_dir.substr(home_dir.length())
	maps_dir = maps_dir.to_upper()
	if maps_dir.length() > 19:
		maps_dir = maps_dir.left(7) + "..." + maps_dir.right(9)
	var exe_dir: String = OS.get_executable_path().get_base_dir()
	if not is_win and not home_dir.is_empty() and exe_dir.begins_with(home_dir):
		exe_dir = "~" + exe_dir.substr(home_dir.length())
	exe_dir = exe_dir.to_upper()
	if exe_dir.length() > 19:
		exe_dir = exe_dir.left(7) + "..." + exe_dir.right(9)
	var full_maps: String = ProjectSettings.globalize_path("user://maps")
	if not is_win and not home_dir.is_empty() and full_maps.begins_with(home_dir):
		full_maps = "~" + full_maps.substr(home_dir.length())
	var full_maps_u: String = full_maps.to_upper()
	if full_maps_u.length() > 30:
		full_maps_u = full_maps_u.left(14) + "..." + full_maps_u.right(13)
	var full_exe: String = OS.get_executable_path().get_base_dir()
	if not is_win and not home_dir.is_empty() and full_exe.begins_with(home_dir):
		full_exe = "~" + full_exe.substr(home_dir.length())
	var full_exe_u: String = full_exe.to_upper()
	if full_exe_u.length() > 26:
		full_exe_u = full_exe_u.left(12) + "..." + full_exe_u.right(11)
	var map_cnt: int = maxi(1, MapPack.list().size())
	map_count = map_cnt
	var play_cnt: int = maxi(1, MapPack.playable_list().size())
	var fb_key: String = MapPack.final_boss_key()
	var fb_end: int = roundi(float(MapPack.info(fb_key if not fb_key.is_empty() else "sys-404").get("end", 339.5)))
	final_len_str = "%d:%02d" % [fb_end / 60, fb_end % 60]
	var boss_hp_tot: int = mini(OverdriveFight.EXTRA_MAX_HP, map_cnt * OverdriveFight.EXTRA_STAGE_HP)
	var facts: Dictionary = {
		"{N}": p_name,
		"{M}": str(map_cnt),
		"{P}": str(play_cnt),
		"{H}": str(boss_hp_tot),
		"{FLEN}": final_len_str,
		"{CHAT_CMD_KIMI}": (("ps> gci '" + full_maps_u + "' -r | measure") if is_win else ("$ ls -la '" + full_maps_u + "' && du -sh")).to_upper(),
		"{CHAT_CMD_GROK}": (("ps> cat '" + full_exe_u + "\\*.log' | select -f 5") if is_win else ("$ find '" + full_maps_u + "' -type f | head -n 6")).to_upper(),
		"{CHAT_CMD_CLAUDE}": ("ps> rm -force .\\anti_cheat.js" if is_win else "$ rm -rf ./anti_cheat --no-preserve").to_upper(),
		"{CHAT_CMD_PONG}": ("ps> cat .\\pong.js | sls 'damage'" if is_win else "$ grep -n 'damage' ./pong.js").to_upper(),
		"{CHAT_CMD_404}": ("ps> gci .\\maps\\sys_404.dat | sls 'err404'" if is_win else "$ stat ./maps/sys_404.dat").to_upper(),
		"{CHAT_CMD_CORRUPT}": ("ps> format-hex .\\maps\\sys_404.dat | select -f 8" if is_win else "$ hexdump -C ./maps/sys_404.dat | head -n 8").to_upper(),
		"{CHAT_CMD_DB}": ("ps> irm api.osu.db/beatmaps/sys_404" if is_win else "$ curl -s api.osu.db/beatmaps/sys_404").to_upper(),
		"{CHAT_CMD_KEYS}": ("ps> .\\patch.exe --add-keys=2 --ui=popup" if is_win else "$ ./patch --add-keys=2 --ui=popup").to_upper(),
		"{CMD_404}": ("PS> STAT SYS_404.DAT" if is_win else "$ STAT SYS_404.DAT"),
		"{CMD_CORRUPT}": ("PS> HEXDUMP SYS_404.DAT -> 0X4F 0X9A 0XFF 0X00" if is_win else "$ HEXDUMP SYS_404.DAT -> 0X4F 0X9A 0XFF 0X00"),
		"{CMD_DB}": ("PS> QUERY OSU_DB SYS_404" if is_win else "$ QUERY OSU_DB SYS_404"),
		"{CMD_INSPECT}": ("PS> CD " if is_win else "$ CD ") + exe_dir,
		"{CMD_LS}": ("PS> DIR " if is_win else "$ LS ") + maps_dir,
		"{CMD_CHECK}": ("PS> GCI " + maps_dir + " | MEASURE") if is_win else ("$ LS -1 " + maps_dir + " | WC"),
		"{CMD_ECHO}": "PS> ECHO MASO=100%" if is_win else "$ ECHO MASO=100%",
	}
	if save != null:
		facts["{D}"] = str(save.deaths)
		facts["{R}"] = str(save.course_at + 1)
		facts["{B}"] = save.course_order[save.course_at] if save.course_at < save.course_order.size() else "claude"
	if not end_chat and mode == "plot" and src != PLOT: # the code of the first evening is still there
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
		var extra_w: float = float(entry[3]) if entry.size() > 3 else 0.0
		var raw_g: Variant = entry[4] if entry.size() > 4 else false
		var do_glitch: bool = (raw_g is String and not str(raw_g).is_empty()) or (raw_g is bool and bool(raw_g))
		var g_msg: String = str(raw_g) if raw_g is String else "!! SEGFAULT : ANTI_CHEAT !!"
		var pop_keys: bool = bool(entry[5]) if entry.size() > 5 else false
		var pop_openai: bool = bool(entry[6]) if entry.size() > 6 else false
		var pop_stadia: bool = bool(entry[7]) if entry.size() > 7 else false
		lines.append({"ai": CheatRegistry.ai_info(who), "t": wrapped, "code": c_arr, "extra_wait": extra_w, "glitch": do_glitch, "glitch_msg": g_msg, "pop_keys": pop_keys, "pop_openai": pop_openai, "pop_stadia": pop_stadia})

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
	if bool(l.get("glitch", false)):
		glitch_t = 0.95
		glitch_msg = str(l.get("glitch_msg", "!! SEGFAULT : ANTI_CHEAT !!"))
		pending_glitch = 0.9
		pending_sfx.append(["crush", 0])
		pending_sfx.append(["zap", 0])
	if bool(l.get("pop_stadia", false)):
		stadia_ad = true
		stadia_age = 0.0
		pending_sfx.append(["power", 0])
	if bool(l.get("pop_openai", false)):
		openai_toast_t = 12.0
		openai_toast_age = 0.0
		pending_sfx.append(["quota", 0])
	if bool(l.get("pop_keys", false)):
		awaiting_keys = true
		key_slot = 0
		pending_sfx.append(["power", 0])
	for c in l["code"]:
		code_lines.append(c)
	var total_chars: int = 0
	for row in l["t"]:
		total_chars += str(row).length()
	wait_t = 0.0 if is_full() else (0.8 + float(total_chars) * 0.032 + float(l.get("extra_wait", 0.0)))
	if is_full() and not is_end:
		pending_sfx.append(["quota", 0])

func confirm_keys() -> void:
	if not awaiting_keys:
		return
	awaiting_keys = false
	key_slot = 0
	key_hot = ""
	if _save_ref != null:
		_save_ref.osu_key_1 = key_1
		_save_ref.osu_key_2 = key_2
		_save_ref.write_save()
	code_lines.append("+ K1=%s K2=%s [V]" % [SaveData.key_label(key_1), SaveData.key_label(key_2)])
	pending_sfx.append(["start", 0])
	wait_t = 0.45

func on_key_bind(keycode: int) -> bool:
	if not awaiting_keys:
		return false
	if key_slot > 0:
		if keycode == KEY_ESCAPE:
			key_slot = 0
			pending_sfx.append(["move", 0])
			return true
		if SaveData.is_forbidden_bind(keycode):
			return true
		if key_slot == 1:
			if keycode == key_2:
				key_2 = key_1
			key_1 = keycode
		else:
			if keycode == key_1:
				key_1 = key_2
			key_2 = keycode
		key_slot = 0
		if _save_ref != null:
			_save_ref.osu_key_1 = key_1
			_save_ref.osu_key_2 = key_2
			_save_ref.write_save()
		pending_sfx.append(["hit", 0])
		return true
	if keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_V]:
		confirm_keys()
		return true
	return true

func on_move(gx: float, gy: float) -> void:
	if not awaiting_keys:
		key_hot = ""
		return
	var p := Vector2(gx, gy)
	if KEY_K1.has_point(p):
		key_hot = "k1"
	elif KEY_K2.has_point(p):
		key_hot = "k2"
	elif KEY_OK.has_point(p):
		key_hot = "confirm"
	else:
		key_hot = ""

# Opened from the menu: the chat has already been read, only the red button matters.
func skip_to_button() -> void:
	for l in lines:
		code_lines.append_array(l["code"])
	shown_n = lines.size()
	awaiting_keys = false
	guard = 0.3
	pending_sfx.append(["quota", 0])

func push(go_pro: bool = false) -> void:
	if guard > 0.0 or awaiting_keys:
		return
	if not is_full():
		if locked:
			return # first-time watch: unskippable once!
		next_line()
		return
	if mode == "mapper":
		action = "start_extra"
		return
	if mode == "final_boss":
		action = "final_select"
		return
	if is_end:
		action = ("refit" if ReworkRoster.ENABLED else "start_pro") if go_pro else "menu"
		return
	action = "start_overdrive" # Intentional (owner): no wait, the drop is on the click

func on_click(gx: float, gy: float) -> void:
	if awaiting_keys:
		var p := Vector2(gx, gy)
		if KEY_K1.has_point(p):
			key_slot = 1
			pending_sfx.append(["move", 0])
		elif KEY_K2.has_point(p):
			key_slot = 2
			pending_sfx.append(["move", 0])
		elif KEY_OK.has_point(p):
			confirm_keys()
		return
	if is_full() and mode == "final_boss" and not Rect2(258, 172, 130, 40).has_point(Vector2(gx, gy)):
		return
	if is_full() and not is_end and not (gx > 252.0 and gy > 150.0):
		return
	push(is_full() and is_end and gx > 252.0 and gy > 160.0 and gy < 214.0)

# Shared sizzling/crackling OVERDRIVE button:
# - Classic Overdrive / Full Cheat (extra_style == false): electric red/pink arcade crackle & sparks.
# - Mapperatorinator / Mode Extra (extra_style == true): unsettling, randomly corrupted horror-glitch button!
static func draw_overdrive_button(gfx: ArcadeGfx, g: Canvas2D, rect: Rect2, now: float, hovered: bool = false, sub_text: String = "", extra_style: bool = false) -> void:
	var x: float = rect.position.x
	var y: float = rect.position.y
	var w: float = rect.size.x
	var h: float = rect.size.y
	var cx: float = x + w * 0.5
	if extra_style:
		# Controlled cyberpunk chromatic glitch (stays crisp, centered, and readable on Mapperatorinator).
		var t_fast: float = floor(now * 24.0)
		var t_slow: float = floor(now * 5.0)
		var burst_r: float = fposmod(sin(t_slow * 19.31) * 43758.5453, 1.0)
		var spike_r: float = fposmod(sin(t_fast * 91.7 + t_slow * 3.1) * 19471.3, 1.0)
		var violent: bool = (burst_r > 0.68 and spike_r > 0.55) or (hovered and spike_r > 0.58)
		var hard: bool = violent and spike_r > 0.84
		var tear_x: float = (sin(t_fast * 67.1) * (1.8 if hard else 1.1)) if violent else 0.0
		var tear_y: float = (cos(t_fast * 83.3) * 0.7) if hard else 0.0

		# Crimson/magenta neon aura
		gfx.light(func() -> void:
			for pair in [[6.0, 0.06], [3.5, 0.11], [1.5, 0.16]]:
				var pad: float = float(pair[0])
				g.global_alpha = float(pair[1]) * (1.7 if (violent or hovered) else 1.0)
				gfx.rect(x - pad + tear_x * 0.3, y - pad, w + pad * 2.0, h + pad * 2.0, "#ff2a9d" if hovered else "#b80054")
		)
		g.global_alpha = 1.0

		# Subtle RGB chromatic split behind the button frame
		if violent or hovered:
			g.global_alpha = 0.55
			gfx.rect(x - 1.5 - tear_x, y, w, h, "#00eeff")
			gfx.rect(x + 1.5 + tear_x, y, w, h, "#ff0044")
			g.global_alpha = 1.0

		# Solid crisp outer frame + inner dark body (no detached halves tearing off-screen)
		gfx.rect(x, y, w, h, "#00eeff" if hard else ("#ff55b8" if hovered else "#ff2a9d"))
		gfx.rect(x + 2.0, y + 2.0, w - 4.0, h - 4.0, "#2c0720" if hovered else "#160416")

		# Subtle animated horizontal scanline sparks strictly inside the button frame
		for bi in range(3):
			var bh: float = fposmod(sin((t_fast + float(bi) * 13.7) * 53.9) * 29311.0, 1.0)
			if (violent or hovered) and bh > 0.55:
				var bw: float = 10.0 + fposmod(bh * 43.0, w * 0.35)
				var bx: float = x + 3.0 + fposmod(bh * 97.0, maxf(1.0, w - bw - 6.0))
				var by: float = y + 3.0 + fposmod(bh * 31.0, maxf(2.0, h - 7.0))
				g.global_alpha = 0.45
				gfx.rect(bx, by, bw, 1.5, "#00eeff" if bi % 2 == 0 else "#ff2a9d")
		g.global_alpha = 1.0

		# Exact vertical centering (ArcadeGfx 5-row pixel font is 5.0 * big_z tall, not 7.0).
		var big_z: float = 2.0 if h < 34.0 else 3.0
		var ty: float = roundf(y + (h - 5.0 * big_z) * 0.5)
		var lbl: String = "0V3RDR1V3" if (hard and hovered) else "OVERDRIVE"
		if violent or hovered:
			g.global_alpha = 0.65
			gfx.mid(lbl, cx - 1.5 + tear_x * 0.5, ty + tear_y, "#00eeff", big_z)
			gfx.mid(lbl, cx + 1.5 - tear_x * 0.5, ty - tear_y, "#ff0044", big_z)
			g.global_alpha = 1.0
		gfx.mid(lbl, cx + tear_x * 0.25, ty, "#ffffff" if (hovered or hard) else "#ff66ab", big_z)
		return

	# Classic Overdrive / Full Cheat button: crisp electric arcade crackle & sparks
	var tick: float = floor(now * 28.0)
	var crack: float = fposmod(sin(tick * 12.9898) * 43758.5453, 1.0)
	var glitch_on: bool = crack > 0.62 or hovered
	var jx: float = (sin(tick * 41.3) * (2.0 if hovered else 1.2)) if glitch_on else 0.0
	var jy: float = (cos(tick * 53.7) * 0.7) if crack > 0.78 else 0.0
	var primary: String = ArcadeGfx.P["red"]
	var hot_col: String = "#ff6fbb"
	var fill_col: String = "#3a0a2a"
	var hot: bool = fposmod(now * 4.5, 2.0) < 1.0 or hovered

	gfx.light(func() -> void:
		for pair in [[6.0, 0.06], [3.5, 0.10], [1.5, 0.16]]:
			var pad: float = float(pair[0])
			g.global_alpha = float(pair[1]) * (1.8 if hot else 1.0)
			gfx.rect(x - pad + jx * 0.4, y - pad, w + pad * 2.0, h + pad * 2.0, primary)
	)
	g.global_alpha = 1.0
	if glitch_on:
		g.global_alpha = 0.5
		gfx.rect(x - 1.5 - jx, y, w, h, "#00eeff")
		gfx.rect(x + 1.5 + jx, y, w, h, "#ff2f4f")
		g.global_alpha = 1.0
	gfx.rect(x, y, w, h, hot_col if (hovered or crack > 0.86) else primary)
	gfx.rect(x + 2.0, y + 2.0, w - 4.0, h - 4.0, "#460b34" if hovered else fill_col)
	for si in range(3):
		var sh: float = fposmod(sin((tick + float(si) * 7.3) * 78.233) * 19341.0, 1.0)
		if sh > 0.45:
			var sy: float = y + 3.0 + fposmod(sh * 17.0, maxf(2.0, h - 6.0))
			var sw: float = w * (0.28 + 0.55 * fposmod(sh * 9.0, 1.0))
			var sx: float = x + 2.0 + fposmod(sh * 23.0, maxf(1.0, w - sw - 4.0))
			g.global_alpha = 0.35 + 0.42 * (1.0 if hovered else 0.7)
			gfx.rect(sx, sy, sw, 1.5, hot_col if si % 2 == 0 else "#ffffff")
	g.global_alpha = 1.0
	for pi in range(6):
		var sp: float = fposmod(sin((tick + float(pi) * 11.1) * 31.7) * 9187.0, 1.0)
		if sp > 0.55:
			var side_top: bool = pi % 2 == 0
			var px_s: float = x + sp * w
			var py_s: float = (y - 2.0 - sp * 4.0) if side_top else (y + h + 1.0 + sp * 3.0)
			g.global_alpha = 0.85
			gfx.rect(px_s, py_s, 2.0 + (2.0 if sp > 0.8 else 0.0), 1.5, "#ffffff" if sp > 0.78 else hot_col)
	g.global_alpha = 1.0
	var big_z: float = 2.0 if (not sub_text.is_empty() or h < 34.0) else 3.0
	var ty: float = (y + 6.0) if not sub_text.is_empty() else roundf(y + (h - 5.0 * big_z) * 0.5)
	if glitch_on:
		g.global_alpha = 0.6
		gfx.mid("OVERDRIVE", cx - 1.5 + jx, ty + jy, "#00eeff", big_z)
		gfx.mid("OVERDRIVE", cx + 1.5 - jx, ty - jy, "#ff2f4f", big_z)
		g.global_alpha = 1.0
	gfx.mid("OVERDRIVE", cx + jx * 0.5, ty, "#ffffff" if (hovered or crack > 0.85) else primary, big_z)
	if not sub_text.is_empty():
		gfx.mid(sub_text, cx - jx * 0.4, y + 23.0, "#ffffff", 3.0 if h >= 44.0 else 2.0)

func step(dt: float) -> void:
	guard -= dt
	if glitch_t > 0.0:
		glitch_t = maxf(0.0, glitch_t - dt)
	if openai_toast_t > 0.0:
		openai_toast_t = maxf(0.0, openai_toast_t - dt)
		openai_toast_age += dt
	if stadia_ad:
		stadia_age += dt
	if awaiting_keys:
		return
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
	var hdr: String = "GROUPE : JOKER FINAL" if mode == "final_boss" else ("GROUPE : INTRUSION" if mode == "mapper" else ("GROUPE : ON N'EN PARLE PLUS" if is_end else ("GROUPE PRIVE : SANS " + player_name)))
	gfx.draw_text(hdr, 24.0, 5.0, "#ff2f4f" if mode == "final_boss" else ("#ff66ab" if mode == "mapper" else ArcadeGfx.P["text"]))
	gfx.draw_text("%d MEMBRES, TOUS DES BOTS" % crew_count, 24.0, 13.0, ArcadeGfx.P["muted"])
	gfx.rect(7.0, 5.0, 12.0, 12.0, ArcadeGfx.P["red"])
	gfx.rect(9.0, 7.0, 8.0, 8.0, "#0f1638")
	gfx.mid("?", 13.0, 9.0, ArcadeGfx.P["red"])

	var rows: Array = []
	var ad_h: float = 22.0 if stadia_ad else 0.0
	var y: float = (240.0 if is_full() else 226.0) - ad_h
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
		var is_cmd: bool = not l["t"].is_empty() and (str(l["t"][0]).begins_with("$ ") or str(l["t"][0]).begins_with("PS> "))
		gfx.rect(4.0, ry, 22.0, 22.0, "#141b40")
		gfx.img(str(ai["id"]), 6.0, ry + 2.0, 18.0)
		gfx.rect(30.0, ry, bw, rh, "#081426" if is_cmd else ("#1b2454" if fresh else "#121938"))
		gfx.rect(30.0, ry, 2.0, rh, ArcadeGfx.N["cy"] if is_cmd else str(ai["col"]))
		gfx.draw_raw_text(str(ai["name"]), 36.0, ry + 4.0, str(ai["col"]))
		for j in range(l["t"].size()):
			gfx.draw_raw_text(str(l["t"][j]), 36.0, ry + 13.0 + float(j * 8), ArcadeGfx.N["cy"] if is_cmd else ArcadeGfx.P["text"])

	if stadia_ad:
		# Sponsored Google Stadia banner stuck at the bottom of the chat!
		var slide_s: float = 1.0 - pow(1.0 - clampf(stadia_age / 0.25, 0.0, 1.0), 3.0)
		var ay: float = (232.0 if is_full() else 206.0) + (1.0 - slide_s) * 28.0
		var ax: float = 4.0
		var aw: float = 238.0
		var ah: float = 20.0
		var flash_s: bool = fposmod(now * 3.0, 2.0) < 1.0
		gfx.rect(ax, ay, aw, ah, "#24080d")
		gfx.rect(ax, ay, aw, 1.0, "#ff4c29" if flash_s else "#c42b1c")
		gfx.rect(ax, ay + ah - 1.0, aw, 1.0, "#ff4c29")
		gfx.rect(ax, ay, 2.0, ah, "#ff4c29")
		gfx.rect(ax + aw - 1.0, ay, 1.0, ah, "#ff4c29")
		gfx.rect(ax + 5.0, ay + 5.0, 22.0, 10.0, "#ffd23f")
		gfx.mid("PUB", ax + 16.0, ay + 7.0, "#000000")
		gfx.draw_raw_text("GOOGLE STADIA", ax + 31.0, ay + 3.0, "#ff6b4a")
		gfx.draw_raw_text("ACHETE LE CLOUD GAMING (FERME 2023)", ax + 31.0, ay + 12.0, "#d8a8a0")
		gfx.rect(ax + aw - 11.0, ay + 3.0, 8.0, 8.0, "#3a1218")
		gfx.mid("X", ax + aw - 7.0, ay + 4.0, "#ff8a75")

	if not is_full():
		if awaiting_keys:
			gfx.draw_text("CLAUDE ATTEND TES 2 TOUCHES...", 30.0, 230.0, "#ff8b4a")
			gfx.draw_text("CHOISIS K1 ET K2 PUIS VALIDE [V]", 30.0, 243.0, ArcadeGfx.P["sun"])
		else:
			var nxt: Dictionary = lines[shown_n]
			var dots_n: int = 1 + int(floor(fposmod(now * 4.0, 3.0)))
			gfx.draw_raw_text(str(nxt["ai"]["name"]) + " " + gfx.tr_str("ECRIT") + ".".repeat(dots_n), 30.0, 230.0, ArcadeGfx.P["muted"])
			gfx.draw_text("LECTURE EN COURS..." if locked else "ESPACE : PLUS VITE", 30.0, 243.0, "#46548c")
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
		var col: String = ArcadeGfx.P["ok"] if c.begins_with("+") else (ArcadeGfx.P["red"] if (c.begins_with("-") or c.begins_with("!")) else (ArcadeGfx.N["cy"] if (c.begins_with("$") or c.begins_with("PS>")) else ArcadeGfx.P["muted"]))
		if not c.begins_with(" "):
			g.global_alpha = 0.12
			gfx.rect(248.0, 28.0 + float(ci * 9), 151.0, 8.0, col)
			g.global_alpha = 1.0
		gfx.draw_raw_text(c, 254.0, 30.0 + float(ci * 9), col)
	if fposmod(now * 3.0, 2.0) < 1.0:
		gfx.rect(254.0, 30.0 + float(mini(13, code_lines.size()) * 9), 4.0, 5.0, ArcadeGfx.P["text"])

	if awaiting_keys:
		# Interactive 2-Key Selector popped by Claude's live patch command!
		gfx.rect(KEY_BOX.position.x, KEY_BOX.position.y, KEY_BOX.size.x, KEY_BOX.size.y, "#0b132b")
		gfx.rect(KEY_BOX.position.x, KEY_BOX.position.y, KEY_BOX.size.x, 2.0, "#ff8b4a")
		gfx.rect(KEY_BOX.position.x, KEY_BOX.end.y - 2.0, KEY_BOX.size.x, 2.0, "#ff8b4a")
		gfx.rect(KEY_BOX.position.x, KEY_BOX.position.y, 2.0, KEY_BOX.size.y, "#ff8b4a")
		gfx.rect(KEY_BOX.end.x - 2.0, KEY_BOX.position.y, 2.0, KEY_BOX.size.y, "#ff8b4a")
		gfx.mid("PATCH CLAUDE : 2 TOUCHES", KEY_BOX.get_center().x, 129.0, "#ff8b4a")
		gfx.mid("CLIQUE POUR CHANGER", KEY_BOX.get_center().x, 139.0, "#8fa0d4")
		for pair in [[1, KEY_K1, key_1, "k1"], [2, KEY_K2, key_2, "k2"]]:
			var sl: int = int(pair[0])
			var r: Rect2 = pair[1]
			var kcode: int = int(pair[2])
			var active_sl: bool = key_slot == sl
			var hov_sl: bool = key_hot == str(pair[3])
			var bcol: String = ArcadeGfx.P["sun"] if active_sl else (ArcadeGfx.N["cy"] if hov_sl else "#5a6ea8")
			gfx.rect(r.position.x, r.position.y, r.size.x, r.size.y, bcol)
			gfx.rect(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, r.size.y - 4.0, "#261c4c" if active_sl else "#121b3d")
			gfx.mid("K%d" % sl, r.get_center().x, r.position.y + 4.0, "#8fa0d4")
			var ktxt: String = "..." if active_sl else SaveData.key_label(kcode)
			gfx.draw_raw_text(ktxt, r.get_center().x - gfx.raw_text_width(ktxt, 2.0) * 0.5, r.position.y + 13.0, "#ffffff" if active_sl else ArcadeGfx.P["sun"], 2.0)
		gfx.mid("UNIQUEMENT POUR CE BOSS", KEY_BOX.get_center().x, 186.0, "#75e6ff")
		gfx.mid("APPUIE UNE TOUCHE..." if key_slot > 0 else "VALIDE AVEC V", KEY_BOX.get_center().x, 196.0, ArcadeGfx.P["sun"] if key_slot > 0 else "#9be8b8")
		# Big green [ V ] confirmation button
		var ok_hov: bool = key_hot == "confirm"
		var ok_pulse: bool = fposmod(now * 4.0, 2.0) < 1.0 or ok_hov
		gfx.rect(KEY_OK.position.x, KEY_OK.position.y, KEY_OK.size.x, KEY_OK.size.y, "#ffffff" if ok_hov else ("#3dffb0" if ok_pulse else "#1fa66e"))
		gfx.rect(KEY_OK.position.x + 2.0, KEY_OK.position.y + 2.0, KEY_OK.size.x - 4.0, KEY_OK.size.y - 4.0, "#14593e" if ok_hov else "#0a3324")
		gfx.draw_raw_text("V", KEY_OK.get_center().x - gfx.raw_text_width("V", 3.0) * 0.5, KEY_OK.position.y + 5.0, "#ffffff" if ok_hov else "#3dffb0", 3.0)
	elif openai_toast_t > 0.0 and not is_full():
		# OpenAI-styled quota limit toast: upgrade above Plus -> ChatGPT Pro or buy credits!
		var slide: float = 1.0 - pow(1.0 - clampf(openai_toast_age / 0.25, 0.0, 1.0), 3.0)
		var ox: float = 250.0 + (1.0 - slide) * 155.0
		var oy: float = 152.0
		var ow: float = 146.0
		var oh: float = 94.0
		gfx.rect(ox, oy, ow, oh, "#0c1614")
		gfx.rect(ox, oy, ow, 2.0, "#10a37f")
		gfx.rect(ox, oy + oh - 1.0, ow, 1.0, "#10a37f")
		gfx.rect(ox, oy, 1.0, oh, "#10a37f")
		gfx.rect(ox + ow - 1.0, oy, 1.0, oh, "#10a37f")
		gfx.rect(ox + 6.0, oy + 7.0, 14.0, 14.0, "#122621")
		gfx.img("openai", ox + 7.0, oy + 8.0, 12.0)
		gfx.draw_raw_text("OPENAI", ox + 24.0, oy + 11.0, "#ffffff")
		gfx.rect(ox + ow - 32.0, oy + 9.0, 26.0, 10.0, "#3a0e18")
		gfx.mid("429", ox + ow - 19.0, oy + 11.0, "#ff5263")
		gfx.rect(ox + 6.0, oy + 25.0, ow - 12.0, 1.0, "#1d3d35")
		gfx.mid("LIMITE PLUS ATTEINTE", ox + ow * 0.5, oy + 31.0, "#ffffff")
		gfx.mid("PASSE A CHATGPT PRO", ox + ow * 0.5, oy + 42.0, "#19c37d")
		gfx.mid("OU ACHETE DES CREDITS", ox + ow * 0.5, oy + 52.0, "#9ab5ad")
		var pulse_o: bool = fposmod(now * 3.5, 2.0) < 1.0
		gfx.rect(ox + 10.0, oy + 66.0, ow - 20.0, 20.0, "#19c37d" if pulse_o else "#10a37f")
		gfx.rect(ox + 12.0, oy + 68.0, ow - 24.0, 16.0, "#12382e")
		gfx.mid("CHATGPT PRO - 200$/M", ox + ow * 0.5, oy + 73.0, "#ffffff")
	elif is_full() and mode == "final_boss":
		gfx.mid("SYS_404", 323.0, 157.0, "#ff66ab", 1.5)
		gfx.rect(258.0, 172.0, 130.0, 40.0, "#ff66ab")
		gfx.rect(260.0, 174.0, 126.0, 36.0, "#25132f")
		gfx.mid("SONG SELECT", 323.0, 187.0, "#ffffff", 2.0)
		var kp_s: String = gfx.tr_str("VISE ET CLIQUE") + "  %s / %s" % [SaveData.key_label(key_1), SaveData.key_label(key_2)]
		gfx.draw_raw_text(kp_s, 323.0 - gfx.raw_text_width(kp_s) * 0.5, 231.0, ArcadeGfx.P["sun"])
	elif is_full() and mode == "mapper":
		gfx.mid("MODE EXTRA : PRET", 323.0, 158.0, "#00eeff")
		draw_overdrive_button(gfx, g, Rect2(258.0, 172.0, 130.0, 40.0), now, false, "", true)
		gfx.mid("CLIQUE SI TU OSES", 323.0, 219.0, "#ff66ab")
		var mc_s: String = "%d %s" % [map_count, gfx.tr_str("MAPS, 0 CADEAU")]
		gfx.draw_raw_text(mc_s, 323.0 - gfx.raw_text_width(mc_s) * 0.5, 231.0, ArcadeGfx.P["sun"])
	elif is_full() and not is_end:
		gfx.mid("ANTI-CHEAT : ACTIF", 323.0, 158.0, ArcadeGfx.P["ok"])
		draw_overdrive_button(gfx, g, Rect2(258.0, 172.0, 130.0, 40.0), now, false, "", false)
		gfx.mid("NE PAS CLIQUER", 323.0, 219.0, ArcadeGfx.P["muted"])
		gfx.mid("%d IA, %d VIES" % [crew_count, OverdriveFight.LIVES], 323.0, 231.0, ArcadeGfx.P["sun"])
	elif is_full() and is_end and ReworkRoster.ENABLED:
		gfx.button(Rect2(258,168,130,48), "REFONTES", "#55ffec", false, 2, "#072836")
		gfx.mid("DUEL LIBRE", 323, 222, ArcadeGfx.P["sun"])
	elif is_full() and is_end:
		draw_overdrive_button(gfx, g, Rect2(258.0, 168.0, 130.0, 48.0), now, false, "FULL CHEAT", false)
		gfx.mid("DEBLOQUE : CLIQUE", 323.0, 222.0, ArcadeGfx.P["sun"])
		gfx.mid("3 VIES, CUMUL TOUTES LES 40-50 S", 323.0, 238.0, ArcadeGfx.P["muted"])
	if glitch_t > 0.0:
		# Live brief game glitch when Claude nukes the anti-cheat!
		var gt: float = floor(now * 36.0)
		var ga: float = clampf(glitch_t / 0.95, 0.0, 1.0)
		for si in range(7):
			var sh: float = fposmod(sin((gt + float(si) * 9.7) * 43.1) * 18371.0, 1.0)
			var sy: float = fposmod(sh * 256.0, 246.0)
			var sh_h: float = 3.0 + fposmod(sh * 13.0, 14.0)
			g.global_alpha = (0.28 + 0.35 * sh) * ga
			gfx.rect(-ArcadeGfx.SIDE, sy, ArcadeGfx.WW, sh_h, "#ff2f4f" if si % 2 == 0 else "#00eeff")
		if fposmod(gt, 3.0) < 2.0:
			g.global_alpha = 0.85 * ga
			gfx.rect(58.0, 108.0, 284.0, 32.0, "#1c0412")
			gfx.rect(58.0, 108.0, 284.0, 2.0, "#ff2f4f")
			gfx.mid(glitch_msg, 200.0 + sin(gt * 29.0) * 4.0, 118.0, "#ff2f4f", 2.0)
		g.global_alpha = 1.0
