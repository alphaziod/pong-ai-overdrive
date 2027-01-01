extends SceneTree
# No French is left in the English game (a player found some): every text of the scripts goes through the translator.
# A name or a joke that stays as it is: add it to SAME. The numbers and the names are filled like in the game.
const SAME: Array[String] = ["PLUS", "SUNO - DUEL DE GUITARRA Y SUB", "RAGE QUIT", "IL TE RESTE %d%s  -  ESPACE : REVENIR SUR %s"]
var bad: int = 0
func words(s: String) -> PackedStringArray:
	var r := RegEx.create_from_string("[A-Z][A-Z']+"); var out := PackedStringArray()
	for m in r.search_all(s): out.append(m.get_string())
	return out
func _init() -> void:
	var loc := PongLocale.new(); loc.english = true; loc.tr_str("X")
	var en := {}; var fr := {}
	for k in PongLocale._en_dict: 
		for w in words(str(PongLocale._en_dict[k])): en[w] = 1
	for k in PongLocale._en_dict:
		for w in words(k): if not en.has(w): fr[w] = 1
	for w in ["LE","LA","LES","UN","UNE","DES","DU","ET","EST","PAS","TON","TA","TES","POUR","SUR","AVEC","QUE","QUI","TU","IL","CE","PLUS","SANS","DANS"]: fr[w] = 1
	for w in ["GROK","KIMI","SAYA","QWEN"]: fr.erase(w)
	var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var hole := RegEx.create_from_string("%[+0-9.]*[dsf]")
	var todo: Array[String] = ["res://core", "res://bosses", "res://bosses_old"]; var seen := {}
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d): todo.append(d + "/" + s)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd") or f in ["locale.gd", "entrance_jokes.gd", "updater.gd"]: continue
			var n := 0
			for line in FileAccess.get_file_as_string(d + "/" + f).split("\n"):
				n += 1
				if line.strip_edges().begins_with("#"): continue
				for m in re.search_all(line):
					var t: String = m.get_string(1).c_unescape()
					var filled: String = hole.sub(t, "7", true).replace("%%", "%")
					if filled.length() < 3 or filled != filled.to_upper() or seen.has(t): continue
					var out: String = loc.tr_str(filled)
					var left := []
					for w in words(out): if fr.has(w): left.append(w)
					if not left.is_empty() and not SAME.has(t):
						seen[t] = 1
						bad += 1
						printerr("FRENCH LEFT: %s:%d  %s  => %s" % [f, n, t, out])
	var v: Dictionary = PongLocale._vannes.get("en", {})
	for who in v:
		for w in v[who]:
			for line in v[who][w]:
				for x in words(str(line)): if x in ["LE","LES","UNE","DES","EST","PAS","TON","TES","POUR","AVEC","TU","SANS","DANS"]: bad += 1; printerr("FRENCH JOKE: ", who, " ", line); break
	for f in ["suno_songs", "suno_tubes"]:
		var fp: String = "res://assets/data/%s.json" % f
		if not FileAccess.file_exists(fp):
			continue
		var songs: Variant = JSON.parse_string(FileAccess.get_file_as_string(fp))
		for k in songs if songs is Dictionary else {}:
			var p: String = str(songs[k].get("p", "")) if songs[k] is Dictionary else ""
			if not p.is_empty() and not PongLocale._en_dict.has(p):
				bad += 1
				printerr("FRENCH PROMPT: ", p)
	for pair in [["NIVEAU 3 DEBLOQUE !", "LEVEL 3 UNLOCKED!"], ["IL TE RESTE 1 VIE  -  ESPACE : REVENIR SUR GLM", "1 LIFE LEFT  -  SPACE: BACK TO GLM"], ["ESPACE : ENCORE UN  -  NIVEAU 2 : FACILE", ""], ["BATTERIE : 7 %... NON, 15 %", "BATTERY: 7 %... NO, 15 %"], ["BOSS 3 / 20", "BOSS 3 / 20"], ["UN BOT, PROMIS  -  GRATUIT", "JUST A BOT, PROMISE  -  FREE"], ["1 - GRATUIT", "1 - FREE"], ["!!  LE CHAT + PORTAILS  !!", "!!  THE CAT + PORTALS  !!"], ["DECALAGE SON -15 MS", "AUDIO OFFSET -15 MS"]]:
		if not pair[1].is_empty() and loc.tr_str(pair[0]) != pair[1]:
			bad += 1
			printerr("ENGLISH FAILED: %s => %s" % [pair[0], loc.tr_str(pair[0])])
	print("ENGLISH OK" if bad == 0 else "ENGLISH FAILED: %d" % bad)
	quit(1 if bad else 0)
