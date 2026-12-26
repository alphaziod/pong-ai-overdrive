class_name SettingsMenu
extends RefCounted

# One settings screen, shared by the main menu and the pause.

const TOP: float = 54.0
const ROW: float = 14.0
const LEFT: float = 72.0 # inside ArcadeGfx.WINDOW
const RIGHT: float = 328.0
# The value sits here: a click on its left half lowers it, on its right half raises it.
const VALUE_X: float = 268.0

var open: bool = false
var at: int = 0
var from_menu: bool = true
var effects: bool = false # the page of the graphics

func show(in_menu: bool) -> void:
	open = true
	at = 0
	effects = false
	from_menu = in_menu

func hide() -> void:
	open = false

func turn(to_effects: bool) -> void:
	effects = to_effects
	at = 0 if to_effects else 5

func items(save: SaveData, fullscreen: bool) -> Array[Dictionary]:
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
			{"id": "effects_back", "label": "RETOUR", "value": ""},
		]
	var sign_txt: String = "+" if save.audio_offset_ms > 0 else ""
	var list: Array[Dictionary] = [
		{"id": "sound", "label": "SON", "value": "NON" if save.sound_off else "OUI"},
		{"id": "volume", "label": "VOLUME", "value": "%d %%" % roundi(save.sound_vol * 100.0), "adjust": true},
		{"id": "offset", "label": "DECALAGE SON", "value": "%s%d MS" % [sign_txt, save.audio_offset_ms], "adjust": true},
		{"id": "full", "label": "PLEIN ECRAN", "value": "OUI" if fullscreen else "NON"},
		{"id": "arena", "label": "TAILLE ARENE", "value": "%d %%" % save.arena_size, "adjust": true},
		{"id": "effects", "label": "GRAPHISMES", "value": save.graphics()},
		{"id": "smash", "label": "SMASH", "value": "ESPACE + CLIC" if save.click_smash else "ESPACE"},
		{"id": "lang", "label": "LANGUE", "value": "ENGLISH" if save.english else "FRANCAIS"},
	]
	list.append({"id": "voice", "label": "VOIX DE TETO", "value": {"ja": "JAPONAIS", "en": "ANGLAIS", "off": "COUPEE"}[save.voice]})
	if from_menu:
		list.append({"id": "name", "label": "PSEUDO", "value": save.player_name, "raw": true})
	list.append({"id": "credits", "label": "CREDITS  -  V" + GameUpdater.version(), "value": ""})
	list.append({"id": "back", "label": "RETOUR", "value": ""})
	return list

func row_at(gx: float, gy: float, count: int) -> int:
	if gx < LEFT or gx > RIGHT:
		return -1
	var i: int = int(floor((gy - TOP) / ROW))
	return i if i >= 0 and i < count else -1

func draw(gfx: ArcadeGfx, g: Canvas2D, save: SaveData, fullscreen: bool, now: float) -> void:
	var list: Array[Dictionary] = items(save, fullscreen)
	var bottom: float = TOP + float(list.size()) * ROW
	g.global_alpha = 0.0 if gfx.on_wall else 0.97
	gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.W + ArcadeGfx.SIDE * 2.0, ArcadeGfx.H, "#05060f")
	g.global_alpha = 1.0
	gfx.frame(Rect2(LEFT - 8.0, 16.0, RIGHT - LEFT + 16.0, bottom - 10.0), ArcadeGfx.N["vi"], "#0a0f26")
	gfx.mid("GRAPHISMES" if effects else "REGLAGES", 200.0, 27.0, ArcadeGfx.N["cy"], 3.0, "#000000")
	for i in range(list.size()):
		var it: Dictionary = list[i]
		var y: float = TOP + float(i) * ROW
		var on: bool = i == at
		var col: String = "#ffffff" if on else "#a9b6e0"
		if on:
			gfx.rect(LEFT, y, RIGHT - LEFT, ROW - 2.0, "#231a56")
			gfx.rect(LEFT, y, 2.0, ROW - 2.0, ArcadeGfx.N["mg"])
		if str(it["value"]).is_empty():
			gfx.mid(it["label"], 200.0, y + 5.0, col)
			continue
		gfx.draw_text(it["label"], LEFT + 12.0, y + 5.0, col)
		gfx.mid(it["value"], VALUE_X, y + 5.0, ArcadeGfx.P["sun"] if on else ArcadeGfx.N["cy"])
		if it.has("adjust"):
			gfx.draw_text("-", VALUE_X - 40.0, y + 5.0, col)
			gfx.draw_text("+", VALUE_X + 36.0, y + 5.0, col)
	gfx.mid("SOURIS : BOUGER  -  ESPACE OU CLIC : SMASH" if save.click_smash else "SOURIS : BOUGER  -  ESPACE : SMASH", 200.0, bottom + 14.0, "#7f8fc0")
	if not effects and str(list[at]["id"]) == "smash": # Intentional (owner): aiming and clicking at once is hard against the big ones
		gfx.mid("CONSEIL : GARDE ESPACE CONTRE LES GROS BOSS", 200.0, bottom + 24.0, ArcadeGfx.P["sun"])
	else:
		gfx.mid("P : PAUSE  -  M : SON  -  F : PLEIN ECRAN", 200.0, bottom + 24.0, "#7f8fc0")
