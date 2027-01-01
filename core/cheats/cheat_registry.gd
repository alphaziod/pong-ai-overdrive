class_name CheatRegistry
extends RefCounted

# Exact verbatim metadata and factory for all 22 boss cheats
# from reference-2/maquette-arcade/overdrive.js:95-106 & modeles.js.

const META: Dictionary = {
	"claude": {"n": "CLAUDE CODE", "hi": "J'AI DES SOUS-AGENTS. ET JE REFACTORISE LE TERRAIN.", "title": "GARDIEN DE LA LIMITE DE 5 H", "hack": "+ SOUS_AGENTS.LANCE()"},
	"openai": {"n": "HALLUCINATION", "hi": "UNE SEULE BALLE EST VRAIE. PEUT-ETRE.", "title": "SEIGNEUR DES 12 ETAPES", "hack": "+ BALLES = VRAIES + INVENTEES"},
	"gemini": {"n": "PUB", "hi": "CE MATCH EST SPONSORISE.", "title": "FOSSOYEUR DE STADIA", "hack": "+ PUBS.PARTOUT()"},
	"kimi": {"n": "COMPRESSION", "hi": "JE COMPACTE LE TERRAIN. MON FANTOME S'OCCUPE DE TA BALLE.", "title": "CELUI QUI RELIT TOUT", "hack": "+ TERRAIN / 1.5"},
	"deepseek": {"n": "ABYSSE", "hi": "HMM. J'ETEINS LA LUMIERE. QUELQUE CHOSE REMONTE.", "title": "L'ABYSSE QUI DIT HMM", "hack": "+ TENTACULES = 2"},
	"minimax": {"n": "BOUCHERIE", "hi": "J'AI SORTI LA TRONCONNEUSE. TU ES LE PLAT DU JOUR.", "title": "BOUCHER SANS QUOTA", "hack": "+ TRONCONNEUSE(BALLE)"},
	"grok": {"n": "MODE TROLL", "hi": "JE VAIS PAS TE BATTRE. JE VAIS T'ENERVER.", "title": "ROI DES TROLLS", "hack": "+ MODE_TROLL()"},
	"mistral": {"n": "LE CHAT", "hi": "LE CHAT EST SORTI. IL CHASSE TES BALLES.", "title": "MAITRE DU CHAT", "hack": "+ CHAT.CHASSE(BALLE)"},
	"qwen": {"n": "NOUVELLE VERSION", "hi": "JE SORS UNE VERSION PAR SECONDE. TIENS-TOI BIEN.", "title": "CELUI AUX 48 VERSIONS", "hack": "+ VERSION = VERSION + 0.5"},
	"llama": {"n": "CRACHAT", "hi": "RECULE UN PEU. PLUS LOIN. VOILA. PTOU.", "title": "TROUPEAU DES ANDES", "hack": "+ CRACHAT.VISE(TOI)"},
	"glm": {"n": "SERVEUR SATURE", "hi": "HEURE DE POINTE. MON SERVEUR RAME. TA BALLE AUSSI.", "title": "SERVEUR SURCHARGE", "hack": "+ ERREUR 503"},
	"internlm": {"n": "PORTAILS", "hi": "JE SUIS LE STAGIAIRE. J'AI BRANCHE DES PORTAILS. AU HASARD.", "title": "LE STAGIAIRE", "hack": "+ PORTAILS = HASARD()"},
	"yi": {"n": "YO-YO", "hi": "J'AI ATTACHE UNE FICELLE A LA BALLE. YI. YO. YI.", "title": "MAITRE DU YO-YO", "hack": "+ BALLE.FICELLE()"},
	"gemma": {"n": "MODE TELEPHONE", "hi": "JE TOURNE SUR UN TELEPHONE. TIENS-TOI DROIT.", "title": "1 % DE BATTERIE, 100 % D'EGO", "hack": "+ ROTATION_AUTO = OUI"},
	"longcat": {"n": "TRES LONG CHAT", "hi": "JE SUIS LONG. JE VAIS JUSTE M'ETIRER UN PEU ICI.", "title": "LE CHAT SANS FIN", "hack": "+ CHAT.LONGUEUR = 5"},
	"ernie": {"n": "TAXI SANS CHAUFFEUR", "hi": "VOTRE TAXI TRAVERSE LE TERRAIN. PERSONNE AU VOLANT.", "title": "CHAUFFEUR FANTOME", "hack": "+ TAXI.SANS_CHAUFFEUR()"},
	"doubao": {"n": "SWIPE", "hi": "ENCORE UNE BALLE. ET UNE AUTRE. ET UNE AUTRE.", "title": "LE FIL SANS FIN", "hack": "+ TERRAIN.SWIPE()"},
	"hunyuan": {"n": "TIRAGE", "hi": "CHAQUE BALLE EST UN TIRAGE. BONNE CHANCE. NON.", "title": "MAITRE DES COFFRES", "hack": "+ BALLE = TIRAGE()"},
	"nova": {"n": "BONNETEAU", "hi": "TA BALLE EST DANS UN CARTON. LEQUEL ? BONNE CHANCE.", "title": "ROI DES CARTONS", "hack": "+ COLIS.MELANGE()"},
	"rwkv": {"n": "DEJA VU", "hi": "CROA. JE ME SOUVIENS DE TA BALLE. LA REVOILA.", "title": "LE CORBEAU", "hack": "+ MEMOIRE.REJOUE(BALLE)"},
	"mapper": {"n": "MAP GENEREE", "hi": "JE GENERE DES MAPS OSU. LA TIENNE EST INJOUABLE.", "title": "MAPPEUR SANS MAINS", "hack": "+ BEATMAP.GENERE()"},
	"suno": {"n": "JE GENERE, TU RENVOIES", "hi": "DONNE-MOI UN PROMPT. J'EN FAIS UN TUBE.", "title": "COMPOSITEUR SANS OREILLES", "hack": "+ PISTE12.GENERE()"},
}

const FIELD_IDS: Array[String] = [
	"claude", "gemini", "deepseek", "kimi", "minimax", "qwen", "internlm", "gemma", "longcat",
]

const LOCKED_IDS: Array[String] = ["mapper"]
# Intentional (owner): these bosses are nothing without their own song. Never last, and nobody else plays it.
const SOUL_IDS: Array[String] = ["minimax", "mistral", "rwkv", "longcat", "ernie", "llama"]

static func create_all() -> Dictionary:
	return {
		"openai": LegacyOpenAICheat.new(),
		"yi": LegacyYiCheat.new(),
		"doubao": LegacyDoubaoCheat.new(),
		"llama": LegacyLlamaCheat.new(),
		"hunyuan": LegacyHunyuanCheat.new(),
		"internlm": LegacyInternLMCheat.new(),
		"minimax": LegacyMiniMaxCheat.new(),
		"longcat": LegacyLongCatCheat.new(),
		"nova": LegacyNovaCheat.new(),
		"glm": LegacyGLMCheat.new(),
		"ernie": LegacyErnieCheat.new(),
		"grok": LegacyGrokCheat.new(),
		"rwkv": LegacyRWKVCheat.new(),
		"qwen": LegacyQwenCheat.new(),
		"mistral": LegacyMistralCheat.new(),
		"kimi": LegacyKimiCheat.new(),
		"deepseek": LegacyDeepSeekCheat.new(),
		"claude": LegacyClaudeCheat.new(),
		"gemini": LegacyGeminiCheat.new(),
		"gemma": LegacyGemmaCheat.new(),
		"mapper": MapperCheat.new(),
	}

static func meta_for(boss_id: String) -> Dictionary:
	return META.get(boss_id, META["openai"])

static func ai_info(boss_id: String) -> Dictionary:
	for a in ArcadeGfx.AIS:
		if a["id"] == boss_id:
			return a
	return ArcadeGfx.AIS[1]

static func is_field(boss_id: String) -> bool:
	return FIELD_IDS.has(boss_id)

static func keeps_song(boss_id: String) -> bool:
	return boss_id in SOUL_IDS or boss_id in LOCKED_IDS

static func is_locked(boss_id: String) -> bool:
	return LOCKED_IDS.has(boss_id)
