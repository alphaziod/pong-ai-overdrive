extends RefCounted

const Layout = preload("menu_layout.gd")
const UI = preload("res://core/renderer/console_ui.gd")

const PAUSE_GLITCH_THRESHOLD: float = 0.72

static func show_boxes() -> Dictionary:
	var out: Dictionary = {}
	for i in range(ArcadeGfx.AIS.size()):
		out["show-" + str(ArcadeGfx.AIS[i]["id"])] = ArcadeGfx.cell(i % 6, 6, 58.0 + float(i / 6) * 40.0, 36.0, 1, 4.0, 20.0, 380.0)
	out["no-chat"] = ArcadeGfx.cell(4, 6, 178.0, 36.0, 2, 4.0, 20.0, 380.0) # the two free places after the 22 bosses
	return out

static func extra_boxes() -> Dictionary:
	return {
		"extra-mapper": Rect2(22.0, 62.0, 174.0, 68.0),
		"extra-ultime": Rect2(204.0, 62.0, 174.0, 68.0),
		"extra-b01": Rect2(22.0, 136.0, 174.0, 56.0),
		"extra-soon2": Rect2(204.0, 136.0, 174.0, 56.0),
		"extra-back": Rect2(140.0, 200.0, 120.0, 18.0),
	}

static func extra_rules_boxes() -> Dictionary:
	return {
		"extra-accept": Rect2(36.0, 190.0, 158.0, 26.0),
		"extra-refuse": Rect2(206.0, 190.0, 158.0, 26.0),
	}

static func draw_extra_modal(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	g.global_alpha = 0.93
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05040e")
	g.global_alpha = 1.0
	view.gfx.frame(Rect2(12.0, 28.0, 376.0, 198.0), "#ff2a9d", "#0b0718", 2.0)
	view.gfx.rect(14.0, 30.0, 372.0, 2.0, "#00eeff")
	view.gfx.mid("MODE EXTRA  -  BOSS SPECIAUX", 200.0, 39.0, "#00eeff", 1.8)
	var eboxes: Dictionary = view.extra_boxes()

	# Card 1: Mapperatorinator Boss Rush (100 PV / map, up to 2000 PV, MAX SPEED)
	var bm: Rect2 = eboxes["extra-mapper"]
	var hot_m: bool = view.menu_hot == "extra-mapper"
	var need_up: bool = MapPack.needs_update()
	var n_maps: int = clampi(MapPack.list().size(), 1, OverdriveFight.EXTRA_MAX_HP / OverdriveFight.EXTRA_STAGE_HP)
	var tot_hp: int = n_maps * OverdriveFight.EXTRA_STAGE_HP
	var m_col: String = "#00eeff" if hot_m else ("#ffe45c" if need_up else "#ff2a9d")
	view.gfx.frame(bm, m_col, "#2b0d2c" if hot_m else "#180a22", 2.0 if hot_m else 1.0)
	view.gfx.rect(bm.position.x + 2.0, bm.position.y + 2.0, 2.0, bm.size.y - 4.0, "#00eeff")
	view.gfx.img("mapper", bm.position.x + 9.0, bm.position.y + 8.0, 26.0)
	view.gfx.img("arch-hype", bm.position.x + 25.0, bm.position.y + 24.0, 14.0)
	view.gfx.draw_text("MAPPERATORINATOR", bm.position.x + 42.0, bm.position.y + 8.0, "#ffffff")
	view.gfx.draw_text("BOSS RUSH  -  VITESSE MAX", bm.position.x + 42.0, bm.position.y + 19.0, "#ff66ab")
	var eb: Dictionary = view.game.save.extra_best if (view.game != null and view.game.save != null) else {}
	var best_sc: int = int(eb.get("score", 0))
	if best_sc > 0:
		var bg: String = str(eb.get("grade", ""))
		var bacc: float = float(eb.get("acc", 0.0)) * 100.0
		view.gfx.draw_text("RECORD %s [%s] %.1f%%" % [ExtraScore.fmt_score(best_sc), bg if not bg.is_empty() else "?", bacc], bm.position.x + 42.0, bm.position.y + 30.0, ArcadeGfx.P["sun"])
	else:
		view.gfx.draw_text("%d PV  -  %d PV / MAP" % [tot_hp, OverdriveFight.EXTRA_STAGE_HP], bm.position.x + 42.0, bm.position.y + 30.0, "#00eeff")
	var m_stat: String = "VAINCU !  -  REJOUER" if view.menu_won_extra else ("MAJ .ZIP DISPO" if need_up else ("DEBLOQUER .ZIP" if not MapPack.ready() else "CLIC : LANCER"))
	var m_scol: String = ArcadeGfx.P["sun"] if (view.menu_won_extra or need_up) else ("#3dffb0" if MapPack.ready() else "#ff8a3d")
	view.gfx.mid(m_stat, bm.get_center().x, bm.position.y + 52.0, "#080a18" if hot_m else m_scol)

	# Card 2: Mode Ultime (unlocked after beating Mapperatorinator Boss Rush, coming soon)
	var bu: Rect2 = eboxes["extra-ultime"]
	var hot_u: bool = view.menu_hot == "extra-ultime"
	var u_col: String = (ArcadeGfx.P["sun"] if fposmod(view.now * 2.5, 2.0) < 1.0 else "#ff66ab") if view.menu_won_extra else "#3a2e55"
	view.gfx.frame(bu, u_col, "#2c1130" if (hot_u and view.menu_won_extra) else "#110a1e", 2.0 if view.menu_won_extra else 1.0)
	view.gfx.draw_text("MODE ULTIME", bu.position.x + 10.0, bu.position.y + 10.0, ArcadeGfx.P["sun"] if view.menu_won_extra else "#6a5f88", 1.5)
	if view.menu_won_extra:
		view.gfx.draw_text("POUR LES HARD GAMERS", bu.position.x + 10.0, bu.position.y + 28.0, "#ff77cc")
		view.gfx.mid("DEBLOQUE  -  BIENTOT", bu.get_center().x, bu.position.y + 50.0, "#00eeff")
	else:
		view.gfx.draw_text("VERROUILLE", bu.position.x + 10.0, bu.position.y + 28.0, "#6a5f88")
		view.gfx.draw_text("BATS MAPPERATORINATOR", bu.position.x + 10.0, bu.position.y + 42.0, "#8579a6")
		view.gfx.draw_text("EN MODE EXTRA", bu.position.x + 10.0, bu.position.y + 52.0, "#8579a6")

	var bonus_card: Rect2 = eboxes["extra-b01"]
	var unlocked: bool = view.game != null and view.game.Bonus.unlocked(view.game.save)
	var focus := view.menu_hot == "extra-b01" and unlocked
	var accent := "#ff3266" if unlocked else "#746684"
	view.gfx.frame(bonus_card,accent,"#23323c" if focus else "#111422",2 if focus else 1)
	view.gfx.draw_text(preload("res://core/bonus/partition.gd").ALIAS if unlocked else "???",32,145,accent,1.5)
	view.gfx.draw_text("???  //  ???" if unlocked else ("CLEAR SYS_404" if view.game != null and view.game.locale.english else "FINIR SYS_404"),32,163,"#e8e6e9" if unlocked else "#867997")
	view.gfx.draw_text(("2 KEYS" if view.game.locale.english else "2 TOUCHES") if unlocked else "VERROUILLE",32,177,accent)
	var bs: Rect2 = eboxes["extra-soon2"]
	view.gfx.frame(bs,"#4f4470" if view.menu_hot == "extra-soon2" else "#282040","#140e24" if view.menu_hot == "extra-soon2" else "#0d0918")
	view.gfx.mid("BOSS EXTRA #3",bs.get_center().x,bs.position.y+16,"#7c709e")
	view.gfx.mid("???  -  BIENTOT",bs.get_center().x,bs.position.y+32,"#50466e")

	# Back button
	var bb: Rect2 = eboxes["extra-back"]
	view.gfx.button(bb, "RETOUR", "#00eeff", view.menu_hot == "extra-back", 1.0, "#0a1628")

static func draw_extra_rules(view: PongArenaRenderer) -> void:
	# PC-terminal confirmation gate matching OverdriveGate's window language (traffic lights, command prompt,
	# Mapperatorinator avatar + prompt asking if you really want to launch Mode Extra, full rules card, OVERDRIVE/REFUSER).
	var g: Canvas2D = view.canvas
	g.global_alpha = 0.92
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#04060f")
	g.global_alpha = 1.0

	var win := Rect2(14.0, 10.0, 372.0, 236.0)
	view.gfx.frame(win, "#ff2a9d", "#070b1a")
	# Terminal title bar + traffic lights + blinking prompt cursor.
	view.gfx.rect(15.0, 11.0, 370.0, 15.0, "#190a24")
	view.gfx.rect(15.0, 26.0, 370.0, 1.0, "#ff2a9d")
	view.gfx.rect(22.0, 16.0, 5.0, 5.0, "#ff2f4f")
	view.gfx.rect(30.0, 16.0, 5.0, 5.0, "#ffd23f")
	view.gfx.rect(38.0, 16.0, 5.0, 5.0, "#3dffb0")
	var hdr: String = "ROOT@MAPPER:~# ./MAPPERATORINATOR.SH"
	view.gfx.draw_raw_text(hdr, 50.0, 16.0, "#00eeff")
	if fposmod(view.now * 3.0, 2.0) < 1.0:
		view.gfx.rect(52.0 + view.gfx.raw_text_width(hdr), 16.0, 4.0, 5.0, "#ffffff")

	# Mapperatorinator avatar + PC-terminal confirmation bubble (same rhythm as Claude's OverdriveGate).
	view.gfx.frame(Rect2(24.0, 31.0, 32.0, 32.0), "#ff66ab", "#120924")
	view.gfx.img("mapper", 27.0, 34.0, 26.0)
	view.gfx.frame(Rect2(62.0, 31.0, 314.0, 32.0), "#ff66ab", "#110922")
	view.gfx.draw_text("MAPPERATORINATOR  -  MODE EXTRA  -  OD %.1f" % MapperCheat.STD_OD, 70.0, 35.0, "#ff66ab")
	view.gfx.draw_text("PRET A LANCER LE VRAI MODE EXTRA BOSS RUSH ?", 70.0, 45.0, "#ffffff")
	view.gfx.draw_text("CONFIRME CI-DESSOUS POUR DEMARRER OU REFUSE.", 70.0, 54.0, "#00eeff")

	# Simple, direct rules card (no noisy raw stats dump — communicates core win/loss mechanics at a glance).
	view.gfx.frame(Rect2(24.0, 69.0, 352.0, 114.0), "#00eeff", "#0e0a22")
	var rules: Array = [
		["FULL COMBO : MARQUE PLUS FACILEMENT SUR LE BOSS", "#00eeff"],
		["FULL 300 : REMONTE TA BARRE DE PV TRES VITE", "#3dffb0"],
		["FULL 100 : DRAINE FORT TA BARRE DE PV", "#ffd23f"],
		["MISS OU BUT ENCAISSE : CONDITION DE DEFAITE (0 PV)", "#ff4f6d"],
		["CHAQUE MAP : PONG -> SPINNER -> RELAX -> SUIVANTE", "#ff77cc"],
		["SAUVEGARDE : 1 SEUL JETON PAR RUN (MENU DES MAPS)", "#ffe45c"],
		["FINIS LA RUN POUR DEBLOQUER LE SECRET", "#d6c8f0"],
	]
	for i in range(rules.size()):
		var ry: float = 75.0 + float(i) * 15.0
		view.gfx.rect(34.0, ry + 1.0, 3.0, 3.0, str(rules[i][1]))
		view.gfx.draw_text(str(rules[i][0]), 44.0, ry, str(rules[i][1]))

	var rboxes: Dictionary = view.extra_rules_boxes()
	ChatScene.draw_overdrive_button(view.gfx, g, rboxes["extra-accept"], view.now, view.menu_hot == "extra-accept", "", true)
	view.gfx.button(rboxes["extra-refuse"], "REFUSER", "#ff4f6d", view.menu_hot == "extra-refuse", 1.5, "#2e0c18")
	view.gfx.mid("CLIC OU ENTREE : LANCER LE VRAI MODE  -  ECHAP : RETOUR", 200.0, 229.0, "#8fa0d4")

static func draw_credits(view: PongArenaRenderer) -> void:
	UI.backdrop(view.gfx)
	UI.header(view.gfx, "settings", "CREDITS", UI.VIOLET)
	UI.panel(view.gfx, Rect2(36, 34, 328, 184), UI.VIOLET)
	UI.footer(view.gfx, "CLIC : RETOUR")
	# Avoid '&' or ';' here: ArcadeGfx.FONT_RAW only includes ASCII letters/digits/basic punctuation.
	var rows: Array = [
		[58.0, "DEV : CLAUDE OPUS 5.6 - GEMINI NEON", "#35e0ff"],
		[67.0, "GEMINI CARBON - GPT ASTRA", "#35e0ff"],
		[80.0, "SAYA : IDEES, REGLES ET CONNERIES DANS LE JEU", "#ffe45c"],
		[93.0, "IMAGES : GENEREES AVEC MINIMAX ET KIMI", "#ff6fbb"],
		[106.0, "MUSIQUE DU MENU : SUNO - CHAINSAW RIFF", "#3dffb0"],
		[115.0, "MUSIQUE DU JEU : OF FAR DIFFERENT NATURE (CC BY 4.0)", "#3dffb0"],
	]
	for r in rows:
		view.gfx.mid(str(r[1]), 200.0, float(r[0]), str(r[2]))
	view.gfx.rect(52.0, 128.0, 296.0, 1.0, "#26305f")
	var notice: Array[String] = [
		"PONG AI OVERDRIVE EST UN JEU PARODIQUE INDEPENDANT,",
		"SANS AFFILIATION, APPROBATION NI PARTENARIAT",
		"AVEC LES ENTREPRISES REPRESENTEES.", "",
		"LES MARQUES ET LOGOS APPARTIENNENT",
		"A LEURS PROPRIETAIRES RESPECTIFS.",
	]
	for i in range(notice.size()):
		if not notice[i].is_empty():
			view.gfx.mid(notice[i], 200.0, 136.0 + float(i) * 9.0, "#d5def5")
	UI.horizon(view.gfx, 202)

static func draw_pause(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	if view.pause_count > 0.0:
		view.gfx.mid(str(ceili(view.pause_count / 0.3)), 200.0, 122.0, ArcadeGfx.N["cy"], 8.0, "#000000")
		return
	if view.fight != null and view.fight.extra_rush:
		_draw_extra_pause(view, g)
		return
	var gfx := view.gfx
	var in_match: bool = view.game.state == "fight"
	var top := Layout.PAUSE_ROW_TOP_Y_PX
	var pitch := Layout.PAUSE_ROW_HEIGHT_PX
	UI.backdrop(gfx, 0.82)
	UI.panel(gfx, Rect2(64, 50, 272, 50 + view.pause_items.size() * pitch), UI.CYAN)
	UI.Icons.draw(g, "settings", Vector2(90, 69), 1.5)
	gfx.draw_text("PAUSE" if in_match else "MENU", 110, 62, "#ffffff", 3)
	gfx.right("%02d / %02d" % [view.pause_at + 1, view.pause_items.size()], 318, 67, UI.CYAN)
	for i in view.pause_items.size():
		var y := top + i * pitch
		var hot := i == view.pause_at
		var label: String = view.pause_items[i]
		var accent := UI.PINK if label.begins_with("SUR ?") else UI.CYAN
		UI.row(gfx, Rect2(Layout.PAUSE_PANEL_MIN_X_PX, y, Layout.PAUSE_PANEL_MAX_X_PX - Layout.PAUSE_PANEL_MIN_X_PX, pitch - 2), accent, hot)
		gfx.draw_text("%02d" % (i + 1), 81, y + 7, accent)
		gfx.mid(label, 200, y + 6, "#ffffff" if hot else UI.TEXT, 1.2)
	UI.footer(gfx, "HAUT/BAS   CHOISIR     ENTREE   VALIDER", UI.TEXT, "ECHAP   REPRENDRE" if in_match else "ECHAP   FERMER")

static func _draw_extra_pause(view: PongArenaRenderer, g: Canvas2D) -> void:
	var h: float = float(view.pause_items.size()) * 20.0 + 56.0
	var od_glitch: bool = view.game.state == "fight" and view.fight != null and view.fight.boss
	var gt: float = floor(view.now * 22.0)
	var gr: float = fposmod(sin(gt * 31.7) * 43758.5453, 1.0)
	var gx_off: float = (sin(gt * 47.3) * (2.2 if view.fight != null and view.fight.extra_rush else 1.3)) if (od_glitch and gr > PAUSE_GLITCH_THRESHOLD) else 0.0
	g.global_alpha = 0.78
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#05060f")
	g.global_alpha = 1.0
	if od_glitch and gr > PAUSE_GLITCH_THRESHOLD:
		g.global_alpha = 0.40
		view.gfx.rect(64.0 - gx_off, 50.0, 272.0, h, "#00eeff")
		view.gfx.rect(64.0 + gx_off, 50.0, 272.0, h, "#ff2f4f")
		g.global_alpha = 1.0
	var p_col: String = ("#ff2a9d" if (view.fight != null and view.fight.extra_rush) else ArcadeGfx.N["vi"]) if not (od_glitch and gr > 0.88) else "#ff2f4f"
	view.gfx.frame(Rect2(64.0 + gx_off * 0.4, 50.0, 272.0, h), p_col, "#0a0f26")
	view.gfx.rect(65.0 + gx_off * 0.4, 51.0, 270.0, 2.0, "#ff2a9d" if (view.fight != null and view.fight.extra_rush) else ArcadeGfx.N["cy"])
	if od_glitch and gr > 0.65:
		var sy: float = 54.0 + fposmod(gr * 137.0, maxf(10.0, h - 10.0))
		g.global_alpha = 0.22
		view.gfx.rect(66.0, sy, 268.0, 2.0, "#ff2f4f" if int(gt) % 2 == 0 else "#00eeff")
		g.global_alpha = 1.0
	var title_s: String = "PAUSE" if view.game.state == "fight" else "MENU"
	if od_glitch and gr > 0.70:
		g.global_alpha = 0.55
		view.gfx.mid(title_s, 200.0 - 1.5 + gx_off, 58.0, "#ff2f4f", 4.0)
		view.gfx.mid(title_s, 200.0 + 1.5 - gx_off, 58.0, "#00eeff", 4.0)
		g.global_alpha = 1.0
	view.gfx.mid(title_s, 200.0 + gx_off * 0.3, 58.0, ArcadeGfx.N["cy"], 4.0, "#000000")
	view.gfx.rect(72.0, 84.0, 256.0, 1.0, "#26305f")
	for i in range(view.pause_items.size()):
		var y: float = 90.0 + float(i) * 20.0
		var on: bool = i == view.pause_at
		var lbl: String = view.pause_items[i]
		var is_warn: bool = lbl.begins_with("SUR ?")
		if on:
			view.gfx.rect(72.0, y, 256.0, 18.0, "#330d1c" if is_warn else "#231a56")
			view.gfx.rect(72.0, y, 2.0, 18.0, "#ff4f6d" if is_warn else ArcadeGfx.N["mg"])
			if fposmod(view.now * 3.0, 2.0) < 1.4:
				view.gfx.draw_text(">", 80.0, y + 7.0, "#ff4f6d" if is_warn else ArcadeGfx.N["mg"])
		var txt_col: String = ("#ff6b8a" if is_warn else "#ffffff") if on else ("#c45a73" if is_warn else ArcadeGfx.P["muted"])
		view.gfx.mid(lbl, 200.0, y + 7.0, txt_col)
	var foot_s: String = "ECHAP : REPRENDRE  -  HAUT/BAS + ENTREE" if view.game.state == "fight" else "ECHAP : FERMER  -  HAUT/BAS + ENTREE"
	view.gfx.mid(foot_s, 200.0, 90.0 + float(view.pause_items.size()) * 20.0 + 5.0, "#7f8fc0")

# Keep the menu canvas until the last modal has been painted.
static func draw_modals(view: PongArenaRenderer, g: Canvas2D) -> void:
	if view.menu_show_modal:
		UI.backdrop(view.gfx)
		UI.header(view.gfx, "over", "PRESENTATION", UI.PINK)
		UI.panel(view.gfx, Rect2(12, 34, 376, 188), UI.PINK)
		UI.footer(view.gfx, "CLIC   CHOISIR")
		view.gfx.mid("PRESENTATION : CHOISIS LE BOSS", 200.0, 43.0, "#ff6fbb", 1.5)
		var picks: Dictionary = view.show_boxes()
		for a in ArcadeGfx.AIS:
			var pk: Rect2 = picks["show-" + str(a["id"])]
			var hot_p: bool = view.menu_hot == "show-" + str(a["id"])
			UI.panel(view.gfx, pk, a["col"], hot_p)
			view.gfx.img(str(a["id"]), roundf(pk.get_center().x - 10.0), pk.position.y + 4.0, 20.0)
			var nm: String = str(a["name"])
			view.gfx.mid(nm if nm.length() < 14 else nm.substr(0, 10), pk.get_center().x, pk.position.y + 28.0, "#ffffff" if hot_p else a["col"])
		var nc: Rect2 = picks["no-chat"]
		var tick := Rect2(nc.position.x + 10.0, nc.position.y + 11.0, 14.0 / PongArenaRenderer.WIDE, 14.0)
		view.gfx.frame(nc, "#ff3b4f", "#231a56" if view.menu_hot == "no-chat" else ArcadeGfx.N["ink"])
		view.gfx.frame(tick, "#ffffff", "#05060f")
		if view.show_no_chat:
			view.gfx.rect(tick.position.x + 3.0 / PongArenaRenderer.WIDE, tick.position.y + 3.0, 8.0 / PongArenaRenderer.WIDE, 8.0, "#ff3b4f")
		view.gfx.draw_text("OVERDRIVE", tick.end.x + 7.0, nc.position.y + 9.0, "#ffffff" if view.show_no_chat else "#ff3b4f")
		view.gfx.draw_text("SANS LE CHAT", tick.end.x + 7.0, nc.position.y + 20.0, ArcadeGfx.P["muted"])
	if view.menu_extra_rules:
		view._draw_extra_rules()
	elif view.menu_extra_modal:
		view._draw_extra_modal()
	if view.menu_map_modal:
		UI.backdrop(view.gfx)
		UI.header(view.gfx, "update", "MAPPERATORINATOR", UI.GOLD)
		UI.panel(view.gfx, Rect2(64, 47, 272, 152), UI.GOLD if MapPack.needs_update() else UI.PINK)
		UI.footer(view.gfx, "CLIC   CHOISIR")
		view.gfx.img("mapper", 74.0, 56.0, 28.0)
		view.gfx.mid("NOUVEAU .ZIP DISPO !" if MapPack.needs_update() else "DEBLOQUE MAPPERATORINATOR", 218.0, 65.0, "#ffe45c" if MapPack.needs_update() else "#ff66ab", 1.7)
		var steps: Array[String] = ["1. TELECHARGE LE .ZIP", "2. GLISSE-LE SUR LA FENETRE DU JEU", "3. LANCE LE BOSS ET JOUE"]
		for i in range(steps.size()):
			view.gfx.draw_text(steps[i], 104.0, 94.0 + float(i) * 17.0, "#ffffff")
		for b in [[PongArenaRenderer.MAP_GET, "map-get", "TELECHARGER LE .ZIP" if not MapPack.LINK.is_empty() else "LIEN BIENTOT", "#3dffb0" if not MapPack.LINK.is_empty() else "#6f7db8"], [PongArenaRenderer.MAP_PICK, "map-pick", "CHOISIR LE FICHIER", "#35e0ff"]]:
			var box: Rect2 = b[0]
			var on_m: bool = view.menu_hot == str(b[1])
			UI.button(view.gfx, box, b[2], b[3], on_m)
		view.gfx.mid("A FAIRE UNE SEULE FOIS", 200.0, 183.0, ArcadeGfx.P["muted"])
	if view.menu_name_modal:
		var gfx := view.gfx
		UI.backdrop(gfx)
		UI.header(gfx, "play", "PROFIL", UI.MINT)
		UI.panel(gfx, Rect2(74, 34, 252, 180), UI.CYAN)
		gfx.img(view.game.save.equipped_face, 111, 48, 34)
		gfx.draw_text("TON PSEUDO ?", 154, 59, "#ffffff", 2.5)
		UI.row(gfx, Rect2(110, 94, 180, 26), UI.CYAN, true)
		var draft := view.menu_name_draft
		if draft.is_empty():
			gfx.mid("PSEUDO", 200, 102, UI.MUTED, 2)
		else:
			gfx.draw_raw_text(draft, 200 - gfx.raw_text_width(draft, 2) * 0.5, 102, "#ffffff", 2)
		if fposmod(view.now, 1) < 0.5:
			var end_x := 200.0 if draft.is_empty() else 201 + gfx.raw_text_width(draft, 2) * 0.5
			gfx.rect(end_x, 114, 7, 2, UI.CYAN)
		UI.button(gfx, PongArenaRenderer.NAME_OK, "JOUER", UI.MINT, true, 2)
		gfx.mid("LAISSE VIDE POUR T'APPELER USER", 200, 160, UI.TEXT)
		UI.button(gfx, PongArenaRenderer.NAME_LANG, "FRANCAIS" if gfx.locale != null and gfx.locale.english else "ENGLISH", UI.GOLD)
		UI.footer(gfx, "ENTREE : VALIDER", UI.TEXT, "" if view.menu_name_first else "ECHAP   ANNULER")
