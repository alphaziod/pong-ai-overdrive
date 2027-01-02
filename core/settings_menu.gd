class_name SettingsMenu
extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

# One settings screen, shared by the main menu and the pause.

const TOP: float = 32.0
const RHYTHM_ROW := 12.0
const ROW: float = 15.0
const LEFT: float = 72.0 # inside ArcadeGfx.WINDOW
const RIGHT: float = 328.0
# The value sits here: a click on its left half lowers it, on its right half raises it.
const VALUE_X: float = 268.0

var open: bool = false
var at: int = 0
var from_menu: bool = true
var effects: bool = false # GRAPHISMES sub-page
var controls: bool = false # COMMANDES sub-page
var osu_page: bool = false # OSU! sub-page
var chats: bool = false # LORE (AI chat replays) sub-page
var binding_slot: int = 0 # 1 = osu_key_1 (2-key rhythm), 2 = osu_key_2 (2-key rhythm), 3 = osu_key_pong (1-button action)

func show(in_menu: bool) -> void:
	open = true
	at = 0
	effects = false
	controls = false
	osu_page = false
	chats = false
	binding_slot = 0
	from_menu = in_menu

func hide() -> void:
	open = false
	binding_slot = 0

func turn(to_effects: bool) -> void:
	effects = to_effects
	controls = false
	osu_page = false
	chats = false
	binding_slot = 0
	at = 0 if to_effects else 3

func turn_controls(to_controls: bool) -> void:
	controls = to_controls
	effects = false
	osu_page = false
	chats = false
	binding_slot = 0
	at = 0 if to_controls else 4

func turn_osu(to_osu: bool) -> void:
	osu_page = to_osu
	effects = false
	controls = false
	chats = false
	binding_slot = 0
	at = 0 if to_osu else 5

func turn_chats(to_chats: bool) -> void:
	chats = to_chats
	effects = false
	controls = false
	osu_page = false
	binding_slot = 0
	at = 0 if to_chats else 8

func _has_any_chat(save: SaveData, debug_all: bool) -> bool:
	return debug_all or bool(save.secret.get("seen", false)) or bool(save.secret.get("mapper_chat", false)) or bool(save.secret.get("final_chat", false)) or bool(save.secret.get("after_chat", false)) or bool(save.secret.get("won", false)) or bool(save.secret.get("pro", false))

func items(save: SaveData, fullscreen: bool, debug_all: bool = false) -> Array[Dictionary]:
	if chats:
		var clist: Array[Dictionary] = []
		if debug_all or bool(save.secret.get("seen", false)):
			clist.append({"id": "chat_intro", "label": "CHAT OVERDRIVE (INTRO)", "value": ""})
		if debug_all or bool(save.secret.get("mapper_chat", false)):
			clist.append({"id": "chat_mapper", "label": "CHAT MAPPERATORINATOR", "value": ""})
		if debug_all or bool(save.secret.get("final_chat", false)):
			clist.append({"id": "chat_final", "label": "CHAT BOSS FINAL", "value": ""})
		if debug_all or bool(save.secret.get("won", false)) or bool(save.secret.get("after_chat", false)):
			clist.append({"id": "chat_after", "label": "CHAT VICTOIRE OVERDRIVE", "value": ""})
		if debug_all or bool(save.secret.get("pro", false)):
			clist.append({"id": "chat_pro", "label": "CHAT VICTOIRE FULL CHEAT", "value": ""})
		clist.append({"id": "chats_back", "label": "RETOUR", "value": ""})
		return clist
	if effects:
		var off: bool = save.light_mode
		return [
			{"id": "preset", "label": "PREREGLAGE", "value": save.graphics(), "adjust": true},
			{"id": "pulse", "label": "PULSATION MUSIQUE", "value": "OUI" if save.fx_pulse and not off else "NON"},
			{"id": "shake", "label": "SECOUSSES", "value": "%d %%" % (0 if off else save.fx_shake), "adjust": true},
			{"id": "glow", "label": "LUEUR", "value": "OUI" if save.fx_glow and not off else "NON"},
			{"id": "floor", "label": "SOL ANIME", "value": "OUI" if save.fx_floor and not off else "NON"},
			{"id": "rays", "label": "LUMIERE MAX", "value": "OUI" if save.max_light else "NON"},
			{"id": "bubbles", "label": "BULLES DES IA", "value": "OUI" if save.bubbles else "NON"},
			{"id": "pixels", "label": "PIXELS NETS", "value": "OUI" if save.pixels_nets else "NON"},
			{"id": "effects_back", "label": "RETOUR", "value": ""},
		]
	if controls:
		return [
			{"id": "key_pong", "label": "TOUCHE ACTION", "value": "..." if binding_slot == 3 else SaveData.key_label(save.osu_key_pong), "raw": true},
			{"id": "smash", "label": "CLIC SOURIS", "value": "OUI" if save.click_smash else "NON"},
			{"id": "controls_back", "label": "RETOUR", "value": ""},
		]
	if osu_page:
		var sign_o: String = "+" if save.audio_offset_ms > 0 else ""
		var olist: Array[Dictionary] = [
			{"id": "offset", "label": "DECALAGE SON", "value": "%s%d MS" % [sign_o, save.audio_offset_ms], "adjust": true},
		]
		# Intentional (owner, 2026-12-29): hide 2-key rhythm bindings until the final boss has been played (zero spoiler).
		if debug_all or bool(save.secret.get("s20_played", false)):
			olist.append({"id": "key1", "label": "RYTHME K1", "value": "..." if binding_slot == 1 else SaveData.key_label(save.osu_key_1), "raw": true})
			olist.append({"id": "key2", "label": "RYTHME K2", "value": "..." if binding_slot == 2 else SaveData.key_label(save.osu_key_2), "raw": true})
		olist.append({"id": "osu_back", "label": "RETOUR", "value": ""})
		return olist
	var sign_txt: String = "+" if save.audio_offset_ms > 0 else ""
	var osu_summary: String = "%s / %s" % [SaveData.key_label(save.osu_key_1), SaveData.key_label(save.osu_key_2)] if (debug_all or bool(save.secret.get("s20_played", false))) else "%s%d MS" % [sign_txt, save.audio_offset_ms]
	var list: Array[Dictionary] = [
		{"id": "volume", "label": "VOLUME", "value": "%d %%" % (0 if save.sound_off else roundi(save.sound_vol * 100.0)), "adjust": true},
		{"id": "voice", "label": "VOIX DE TETO", "value": {"ja": "JAPONAIS", "en": "ANGLAIS", "off": "COUPEE"}[save.voice]},
		{"id": "full", "label": "PLEIN ECRAN", "value": "OUI" if fullscreen else "NON"},
		{"id": "effects", "label": "GRAPHISMES", "value": save.graphics()},
		{"id": "controls", "label": "COMMANDES", "value": SaveData.key_label(save.osu_key_pong), "raw": true},
		{"id": "osu_page", "label": "OSU!", "value": osu_summary, "raw": true},
		{"id": "lang", "label": "LANGUE", "value": "ENGLISH" if save.english else "FRANCAIS"},
	]
	if from_menu:
		list.append({"id": "auto", "label": "MAJ AUTO", "value": "OUI" if save.auto_update else "NON"})
		if _has_any_chat(save, debug_all):
			list.append({"id": "chats", "label": "REPLAY CHATS", "value": "VOIR"})
		list.append({"id": "name", "label": "PSEUDO", "value": save.player_name, "raw": true})
	list.append({"id": "credits", "label": "CREDITS  -  V" + GameUpdater.version(), "value": ""})
	list.append({"id": "back", "label": "RETOUR", "value": ""})
	return list

func row_at(gx: float, gy: float, count: int) -> int:
	if gx < LEFT or gx > RIGHT:
		return -1
	var i: int = int(floor((gy - TOP) / (RHYTHM_ROW if osu_page else ROW)))
	return i if i >= 0 and i < count else -1

func draw(gfx: ArcadeGfx, g: Canvas2D, save: SaveData, fullscreen: bool, now: float, debug_all: bool = false) -> void:
	var list: Array[Dictionary] = items(save, fullscreen, debug_all)
	if not list.is_empty():
		at = clampi(at, 0, list.size() - 1)
	var bottom := TOP + list.size() * (RHYTHM_ROW if osu_page else ROW)
	if osu_page:
		_draw_rhythm_page(gfx, g, list, bottom)
	else:
		var title := "REPLAY CHATS" if chats else ("COMMANDES" if controls else ("GRAPHISMES" if effects else "REGLAGES"))
		UI.backdrop(gfx, 0.88)
		if controls:
			UI.header(gfx, "settings", "SLOPBOX DEVKIT", UI.MINT)
			gfx.draw_text(title, 178, 6, UI.MINT, 1.5)
			UI.memory_strip(gfx, bottom + 36, UI.MINT, now)
			var key := SaveData.key_label(save.osu_key_pong)
			UI.panel(gfx, Rect2(102, 143, 94, 58), UI.MINT, at == 0)
			gfx.mid("TOUCHE ACTION", 149, 151, UI.MUTED)
			UI.button(gfx, Rect2(114, 165, 70, 24), "..." if binding_slot else key, UI.MINT, true, 2)
			UI.panel(gfx, Rect2(204, 143, 94, 58), UI.CYAN, at == 1)
			gfx.mid("CLIC SOURIS", 251, 151, UI.MUTED)
			gfx.mid("OUI" if save.click_smash else "NON", 251, 172, UI.CYAN, 2)
		else:
			UI.header(gfx, "settings", title, UI.CYAN)
		gfx.right("%02d / %02d" % [at + 1, list.size()], 388, 7, UI.CYAN)
		UI.panel(gfx, Rect2(64, TOP - 7, 272, bottom - TOP + 12), UI.CYAN)
		for i in list.size():
			_draw_row(gfx, list[i], TOP + i * ROW, i == at)
		UI.footer(gfx, "HAUT/BAS   CHOISIR     GAUCHE/DROITE   REGLER     ENTREE   VALIDER")
	gfx.mid("SOURIS : BOUGER  -  ESPACE OU CLIC : SMASH" if save.click_smash else "SOURIS : BOUGER  -  ESPACE : SMASH", 200.0, bottom + 10.0, "#7f8fc0")
	var cur_item: Dictionary = list[at] if not list.is_empty() else {}
	var cur_id: String = str(cur_item.get("id", ""))
	if binding_slot > 0:
		var prompt_s: String = "APPUIE SUR UNE TOUCHE (ECHAP : ANNULER)" if binding_slot == 3 else ("APPUIE SUR UNE TOUCHE POUR K1 (ECHAP : ANNULER)" if binding_slot == 1 else "APPUIE SUR UNE TOUCHE POUR K2 (ECHAP : ANNULER)")
		gfx.mid(prompt_s, 200.0, bottom + 19.0, ArcadeGfx.P["sun"])
	elif cur_id == "smash": # Intentional (owner): aiming and clicking at once is hard against the big ones
		gfx.mid("CONSEIL : GARDE LE CLAVIER CONTRE LES GROS BOSS", 200.0, bottom + 19.0, ArcadeGfx.P["sun"])
	elif cur_id == "key_pong":
		gfx.mid("PONG + MAPS CLASSIQUES (1 BOUTON)", 200.0, bottom + 19.0, ArcadeGfx.N["cy"])
	elif cur_id in ["key1", "key2"]:
		gfx.mid("MODE 2 TOUCHES UNIQUEMENT (ZERO CONFLIT)", 200.0, bottom + 19.0, ArcadeGfx.N["cy"])
	elif cur_id == "offset":
		gfx.mid("AJUSTE LA SYNCHRO MUSIQUE / NOTES", 200.0, bottom + 19.0, ArcadeGfx.N["cy"])
	elif not osu_page:
		gfx.mid("M   SON     F   PLEIN ECRAN", 200, bottom + 19, UI.MUTED)
	elif cur_item.has("adjust"):
		gfx.mid("GAUCHE / DROITE : REGLER  -  ECHAP : RETOUR", 200.0, bottom + 19.0, ArcadeGfx.N["cy"])
	else:
		gfx.mid("ECHAP : RETOUR  -  M : SON  -  F : PLEIN ECRAN", 200.0, bottom + 19.0, "#7f8fc0")

func _draw_row(gfx: ArcadeGfx, item: Dictionary, y: float, hot: bool) -> void:
	var accent := UI.PINK if item.id.ends_with("back") else UI.CYAN
	UI.row(gfx, Rect2(LEFT, y, RIGHT - LEFT, ROW - 2), accent, hot)
	gfx.draw_text(item.label, LEFT + 10, y + 4, "#ffffff" if hot else UI.TEXT)
	var value: String = item.value
	if not item.get("raw", false) and value in ["OUI", "NON"]:
		var enabled := value == "OUI"
		var tint := UI.MINT if enabled else UI.MUTED
		gfx.right(value, VALUE_X + 8, y + 4, tint)
		gfx.rect(VALUE_X + 16, y + 2, 22, 9, tint)
		gfx.rect(VALUE_X + (29 if enabled else 17), y + 3, 8, 7, UI.BAR)
	elif item.has("adjust"):
		if value.ends_with("%"):
			for n in 10:
				gfx.rect(VALUE_X - 37 + n * 5, y + 4, 4, 5, UI.CYAN if n * 10 < value.to_int() else UI.LINE)
			gfx.right(value, VALUE_X + 38, y + 4, "#ffffff")
		else:
			gfx.mid(value, VALUE_X, y + 4, UI.CYAN)
		gfx.draw_text("-", VALUE_X - 48, y + 4, UI.GOLD)
		gfx.draw_text("+", VALUE_X + 44, y + 4, UI.GOLD)
	else:
		if item.get("raw", false) and item.id not in ["controls", "key_pong"]:
			var scale := minf(1, 84.0 / maxf(1, gfx.raw_text_width(value)))
			gfx.draw_raw_text(value, VALUE_X - gfx.raw_text_width(value, scale) * 0.5, y + 4, UI.CYAN, scale)
		else:
			gfx.mid(value, VALUE_X, y + 4, UI.CYAN)
		gfx.draw_text(">", RIGHT - 11, y + 4, accent)

# Rhythm settings retain their original presentation and hit pitch.
func _draw_rhythm_page(gfx: ArcadeGfx, g: Canvas2D, list: Array[Dictionary], bottom: float) -> void:
	g.global_alpha = 0.0 if gfx.on_wall else 0.97
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, ArcadeGfx.H, "#05060f")
	g.global_alpha = 1.0
	gfx.frame(Rect2(LEFT - 8.0, 10.0, RIGHT - LEFT + 16.0, bottom - 4.0), ArcadeGfx.N["vi"], "#0a0f26")
	gfx.rect(LEFT - 7.0, 11.0, RIGHT - LEFT + 14.0, 2.0, ArcadeGfx.N["cy"])
	var title_s := "OSU!"
	gfx.mid(title_s, 200.0, 16.0, ArcadeGfx.N["cy"], 2.5, "#000000")
	gfx.rect(LEFT, TOP - 3.0, RIGHT - LEFT, 1.0, "#26305f")
	for i in range(list.size()):
		var it: Dictionary = list[i]
		var it_id: String = str(it["id"])
		var y: float = TOP + float(i) * RHYTHM_ROW
		var on: bool = i == at
		var is_back: bool = it_id.ends_with("back")
		var col: String = ("#ff6fbb" if is_back else "#ffffff") if on else ("#c77dff" if is_back else "#a9b6e0")
		if on:
			gfx.rect(LEFT, y, RIGHT - LEFT, 10.0, "#2b163c" if is_back else "#231a56")
			gfx.rect(LEFT, y, 2.0, 10.0, "#ff3fa4" if is_back else ArcadeGfx.N["mg"])
			gfx.draw_text(">", LEFT + 5.0, y + 3.0, "#ff3fa4" if is_back else ArcadeGfx.N["mg"])
		if str(it["value"]).is_empty():
			gfx.mid(it["label"], 200.0, y + 3.0, col)
			continue
		gfx.draw_text(it["label"], LEFT + 13.0, y + 3.0, col)
		var val_s: String = str(it["value"])
		var val_col: String = ArcadeGfx.P["sun"] if on else ("#3dffb0" if val_s == "OUI" else ("#ff6b8a" if val_s == "NON" else ArcadeGfx.N["cy"]))
		if bool(it.get("raw", false)):
			gfx.draw_raw_text(val_s, VALUE_X - gfx.raw_text_width(val_s) * 0.5, y + 3.0, val_col)
		else:
			gfx.mid(val_s, VALUE_X, y + 3.0, val_col)
		if it.has("adjust"):
			gfx.draw_text("-", VALUE_X - 40.0, y + 3.0, ArcadeGfx.P["sun"] if on else col)
			gfx.draw_text("+", VALUE_X + 36.0, y + 3.0, ArcadeGfx.P["sun"] if on else col)
