class_name PongLocale
extends RefCounted

# Full FR/EN translation engine (726 entries from anglais.txt) + FR/EN AI jokes (vannes.js / vannes.en.js).

static var _en_dict: Dictionary = {}
static var _vannes: Dictionary = {}
static var _number: RegEx
static var _stars: Array = [] # the longest first: the most precise one wins
static var _done: Dictionary = {}

var english: bool = false

const TEXT: Dictionary = {
	"play": ["JOUER", "PLAY"],
	"light": ["MODE LEGER", "LIGHT MODE"],
	"on": ["OUI", "ON"],
	"off": ["NON", "OFF"],
	"controls": ["SOURIS : BOUGER  -  ESPACE : SMASH", "MOUSE: MOVE  -  SPACE: SMASH"],
	"boss": ["CHATGPT, SEIGNEUR DES 12 ETAPES", "CHATGPT, LORD OF THE 12 STEPS"],
	"hallucination": ["HALLUCINATION", "HALLUCINATION"],
	"cheat_warning": ["!!  CHATGPT TRICHE  !!", "!!  CHATGPT CHEATS  !!"],
	"cheat_active": ["TRICHE : HALLUCINATION", "CHEAT: HALLUCINATION"],
	"which": ["LEQUEL EST LE VRAI ?", "WHICH ONE IS REAL?"],
	"overdrive": ["OVERDRIVE", "OVERDRIVE"],
	"phase": ["PHASE 2", "PHASE 2"],
	"get_up": ["DEBOUT", "GET UP"],
	"heart_lost": ["UN COEUR EN MOINS", "ONE HEART LEFT BEHIND"],
	"aimbot": ["AIMBOT", "AIMBOT"],
	"hack_balls": ["+ BALLES = VRAIES + INVENTEES", "+ BALLS = REAL + INVENTED"],
	"aimbot_on": ["+ AIMBOT = OUI", "+ AIMBOT = YES"],
	"hp": ["PV", "HP"],
	"revert": ["GIT REVERT : +20 PV", "GIT REVERT: +20 HP"],
	"win": ["ANTI-CHEAT VAINCU", "ANTI-CHEAT DEFEATED"],
	"lose": ["TU ES MORT", "YOU DIED"],
	"win_sub": ["CHATGPT A PERDU, MEME EN TRICHANT.", "CHATGPT LOST, EVEN WHILE CHEATING."],
	"lose_sub": ["PLUS DE VIES. CHATGPT GARDE SON TITRE.", "NO LIVES LEFT. CHATGPT KEEPS ITS TITLE."],
	"again": ["CLIC OU ESPACE : REJOUER", "CLICK OR SPACE: PLAY AGAIN"],
	"language": ["L : ENGLISH", "L : FRANCAIS"],
}

static func _ensure_loaded() -> void:
	if _en_dict.is_empty():
		var txt: String = FileAccess.get_file_as_string("res://assets/data/en_dict.json")
		if not txt.is_empty():
			var p: Variant = JSON.parse_string(txt)
			if p is Dictionary:
				_en_dict = p
	if _vannes.is_empty():
		var vtxt: String = FileAccess.get_file_as_string("res://assets/data/vannes.json")
		if not vtxt.is_empty():
			var vp: Variant = JSON.parse_string(vtxt)
			if vp is Dictionary:
				_vannes = vp

func text(key: String) -> String:
	var values: Array = TEXT.get(key, [key, key])
	return values[1 if english else 0]

# Translate any French UI/game string to English using anglais.txt (726 entries) + common prefixes.
# It is asked for every text of every frame: what was found is kept.
func tr_str(s: String) -> String:
	if not english or s.is_empty():
		return s
	if not _done.has(s):
		if _done.size() > 3000:
			_done.clear()
		_done[s] = _translate(s)
	return _done[s]

# In the dictionary, "#" is a number and "*" is a name or another text (translated too): "BOSS # SUR #", "MISE A JOUR *".
func _with_holes(s: String) -> String:
	if _number == null:
		_number = RegEx.create_from_string("[0-9]+(?:[.,][0-9]+)?")
		for key in _en_dict:
			if str(key).contains("*"):
				var rule: String = ""
				for part in str(key).split("*"):
					rule += ("(.+)" if not rule.is_empty() else "^") + RegEx.create_from_string("[^A-Za-z0-9 #]").sub(part, "\\$0", true)
				_stars.append([RegEx.create_from_string(rule + "$"), str(_en_dict[key])])
		_stars.sort_custom(func(a: Array, b: Array) -> bool: return a[0].get_pattern().length() > b[0].get_pattern().length())
	var found: Array[RegExMatch] = _number.search_all(s)
	var plain: String = _number.sub(s, "#", true) if not found.is_empty() else s
	var out: String = ""
	if _en_dict.has(plain):
		out = str(_en_dict[plain])
	else:
		for rule in _stars:
			var m: RegExMatch = rule[0].search(plain)
			if m != null:
				out = rule[1]
				for i in range(1, m.get_group_count() + 1):
					var hole: int = out.find("*")
					out = out.left(hole) + str(_en_dict.get(m.get_string(i), m.get_string(i))) + out.substr(hole + 1)
				break
	for m in found:
		var at: int = out.find("#")
		if at >= 0:
			out = out.left(at) + m.get_string() + out.substr(at + 1)
	return out

func _translate(s: String) -> String:
	_ensure_loaded()
	if _en_dict.has(s):
		return str(_en_dict[s])
	var filled: String = _with_holes(s)
	if not filled.is_empty():
		return filled
	# Dynamic prefix/pattern translations used by HUD, pause, shop, chat, and bosses
	if s.begins_with("TRICHE : "):
		return "CHEAT: " + _tr_joined(s.substr(9), " + ")
	if s.begins_with("TRICHE ") and s.ends_with(" %"):
		return "CHEAT " + s.substr(7)
	if s.begins_with("MUSIQUE : "):
		return "MUSIC: " + s.substr(10)
	if s.begins_with("!!  ") and s.ends_with(" TRICHE  !!"):
		return "!!  " + s.substr(4, s.length() - 15) + " CHEATS  !!"
	if s.begins_with("MORT N "):
		return "DEATH #" + s.substr(7)
	if s.begins_with("SON : "):
		return "SOUND: " + ("OFF" if s.ends_with("COUPE") else s.substr(6))
	if s.begins_with("DECALAGE SON : "):
		return "AUDIO OFFSET: " + s.substr(15)
	if s.begins_with("MODE LEGER : "):
		return "LIGHT MODE: " + ("YES" if s.ends_with("OUI") else "NO")
	if s.begins_with("OUVRIR : "):
		return "OPEN: " + s.substr(9)
	if s.begins_with("ACHETER : "):
		return "BUY: " + s.substr(10)
	if s.begins_with("ENCORE "):
		return "YOU NEED " + s.substr(7)
	if s.begins_with("DOUBLON X"):
		return "DUPLICATE X" + s.substr(9)
	if s.begins_with("S : SUCCES "):
		return "S: ACHIEVEMENTS " + s.substr(11)
	if s.begins_with("B : BOUTIQUE"):
		return "B: SHOP"
	if s.begins_with("C : COLLECTION"):
		return "C: COLLECTION"
	if s.begins_with("L : ENGLISH"):
		return "L: FRANCAIS"
	if s.begins_with("GROUPE PRIVE : SANS "):
		return "PRIVATE GROUP: WITHOUT " + s.substr(20)
	if s.ends_with(" MEMBRES, TOUS DES BOTS"):
		return s.replace(" MEMBRES, TOUS DES BOTS", " MEMBERS, ALL BOTS")
	if s.ends_with(" PV") and (s.begins_with("-") or s.begins_with("+")):
		return s.substr(0, s.length() - 2) + "HP"
	if s.contains(" : \""):
		var parts: PackedStringArray = s.split(" : \"", false, 1)
		if parts.size() == 2:
			return parts[0] + ": \"" + parts[1]
	if s.contains(", "):
		var idx: int = s.find(", ")
		var tail: String = s.substr(idx + 2)
		if _en_dict.has(tail):
			return s.substr(0, idx) + ", " + str(_en_dict[tail])
	return s

func _tr_joined(s: String, sep: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	for part in s.split(sep):
		out.append(str(_en_dict.get(part, part)))
	return sep.join(out)

# Bag-shuffled AI joke matching vannes.js (no repeat until every line in pool has played).
func pick_joke(who: String, when: String, bags: Dictionary, rng: PongRNG) -> String:
	_ensure_loaded()
	var lang: String = "en" if english else "fr"
	var lang_map: Dictionary = _vannes.get(lang, _vannes.get("fr", {}))
	var who_map: Dictionary = lang_map.get(who, lang_map.get("openai", {}))
	var pool: Array = who_map.get(when, [])
	if pool.is_empty():
		return ""
	var bag_key: String = "%s:%s:%s" % [lang, who, when]
	var bag: Array = bags.get(bag_key, [])
	if bag.is_empty():
		for i in range(pool.size()):
			bag.append(i)
		for i in range(bag.size() - 1, 0, -1):
			var j: int = rng.next_int(i + 1) if rng != null else (randi() % (i + 1))
			var tmp: Variant = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
	var pick_idx: int = int(bag.pop_back())
	bags[bag_key] = bag
	return str(pool[clampi(pick_idx, 0, pool.size() - 1)])
