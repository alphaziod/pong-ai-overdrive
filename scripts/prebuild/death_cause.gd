class_name DeathCause
extends RefCounted

# Cause ids of the PV lost by the player and their labels (data only, V1-A11).
# Labels are consumed by the death screen (V2-B03).

const PLAIN: String = "but"
const FIRE: String = "but_feu"

# Known ids: the two plain goals, then the 22 boss trick ids.
const KNOWN_IDS: Array[String] = [
	"but", "but_feu",
	"claude", "openai", "gemini", "kimi", "deepseek", "minimax", "grok", "mistral",
	"qwen", "llama", "glm", "internlm", "yi", "gemma", "longcat", "ernie",
	"doubao", "hunyuan", "nova", "rwkv", "mapper", "suno",
]

# Labels per id: [French, English]. Cheat ids reuse the official trick names.
const LABELS: Dictionary = {
	"but": ["BUT CLASSIQUE", "PLAIN GOAL"],
	"but_feu": ["BUT EN FEU", "FIRE GOAL"],
	"claude": ["CLAUDE CODE", "CLAUDE CODE"],
	"openai": ["HALLUCINATION", "HALLUCINATION"],
	"gemini": ["PUB", "AD"],
	"kimi": ["COMPRESSION", "COMPRESSION"],
	"deepseek": ["ABYSSE", "ABYSS"],
	"minimax": ["BOUCHERIE", "BUTCHER SHOP"],
	"grok": ["MODE TROLL", "TROLL MODE"],
	"mistral": ["LE CHAT", "THE CAT"],
	"qwen": ["NOUVELLE VERSION", "NEW VERSION"],
	"llama": ["CRACHAT", "SPIT"],
	"glm": ["SERVEUR SATURE", "SERVER OVERLOADED"],
	"internlm": ["PORTAILS", "PORTALS"],
	"yi": ["YO-YO", "YO-YO"],
	"gemma": ["MODE TELEPHONE", "PHONE MODE"],
	"longcat": ["TRES LONG CHAT", "VERY LONG CAT"],
	"ernie": ["TAXI SANS CHAUFFEUR", "DRIVERLESS TAXI"],
	"doubao": ["SWIPE", "SWIPE"],
	"hunyuan": ["TIRAGE", "GACHA PULL"],
	"nova": ["BONNETEAU", "SHELL GAME"],
	"rwkv": ["DEJA VU", "DEJA VU"],
	"mapper": ["MAP GENEREE", "GENERATED MAP"],
	"suno": ["JE GENERE, TU RENVOIES", "I GENERATE, YOU RETURN"],
}

const FALLBACK: Array[String] = ["CAUSE INCONNUE", "UNKNOWN CAUSE"]

# Cause rule: ball meta cause, else the first active cheat id, else the plain or fire goal.
static func resolve(meta_cause: String, active_ids: Array, fire: bool) -> String:
	if not meta_cause.is_empty():
		return meta_cause
	if not active_ids.is_empty():
		return str(active_ids[0])
	return FIRE if fire else PLAIN

static func known(id: String) -> bool:
	return LABELS.has(id)

static func label(id: String, english: bool = false) -> String:
	var pair: Array = LABELS.get(id, FALLBACK)
	return str(pair[1 if english else 0])
