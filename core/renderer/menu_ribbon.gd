extends RefCounted

const Layout = preload("menu_layout.gd")
const Icons = preload("menu_icons.gd")
const LABEL := {
	"play": "JOUER", "over": "OVERDRIVE", "locked": "OVERDRIVE", "refit": "REFONTES",
	"pro": "FULL CHEAT", "extra": "MODE EXTRA", "shop": "BOUTIQUE", "album": "COLLECTION",
	"lore": "LORE IA", "settings": "REGLAGES", "profile": "PROFIL", "wins": "SUCCES",
	"show": "PRESENTATION", "getmap": "MAPPERATORINATOR", "update": "MISE A JOUR",
}
const KEY := {
	"over": "O", "refit": "P", "pro": "P", "extra": "E", "shop": "B", "album": "C",
	"lore": "H",
}
const TINT := {
	"play": "#3dffb0", "over": "#ff3fa4", "locked": "#91a6d8", "pro": "#ff4466",
	"refit": "#35e0ff", "extra": "#ff60b6", "shop": "#ffd23f", "album": "#35caff", "lore": "#bd8bff",
}

static func step(view: PongArenaRenderer, dt: float) -> void:
	# Keep intermediate lifts when reversing direction during rapid navigation.
	if TINT.has(view.menu_focus) and not view.menu_lift.has(view.menu_focus):
		view.menu_lift[view.menu_focus] = 0.0
	for id in view.menu_lift:
		view.menu_lift[id] = move_toward(view.menu_lift[id], 1.0 if view.menu_focus == id else 0.0, dt / Layout.LIFT_SEC)

static func draw(view: PongArenaRenderer, boxes: Dictionary, intro) -> void:
	var modes := Layout.ribbon(view)
	var g := view.canvas
	for i in modes.size():
		var id := modes[i]
		var x: float = boxes[id].get_center().x
		var group := Layout.reveal_group(i, modes.size())
		if intro != null:
			var scale: float = intro.row_scale(group)
			if scale <= 0.0:
				continue
			g.save()
			g.translateXY(x + intro.row_offset_x(group), Layout.TILE_Y)
			g.scaleXY(scale, scale)
			g.translateXY(-x, -Layout.TILE_Y)
		_tile(view, id, x)
		if intro != null:
			g.global_alpha = 0.45 * intro.row_flash(group)
			var side := Layout.TILE_SIZE
			view.gfx.rect(x - side / 2, Layout.TILE_Y - side / 2, side, side, "#ffffff")
			g.restore()
	if intro == null or intro.row_scale(3) > 0.0:
		g.save()
		if intro != null:
			g.global_alpha = clampf(intro.row_scale(3), 0.0, 1.0)
		_details(view)
		g.restore()

static func _tile(view: PongArenaRenderer, id: String, x: float) -> void:
	var g := view.canvas
	var gfx := view.gfx
	var hot := view.menu_focus == id
	var tint := Color(TINT[id])
	var lift := smoothstep(0.0, 1.0, view.menu_lift.get(id, 0.0))
	var half := Layout.TILE_SIZE * 0.5 + roundf(3 * lift)
	var center := Vector2(x, Layout.TILE_Y - roundf(4 * lift))
	var box := Rect2(center - Vector2.ONE * half, Vector2.ONE * half * 2)
	var left := box.position.x
	var top := box.position.y
	var width := box.size.x
	var base := Color("080c24")
	if hot:
		g.save()
		g.global_alpha = 0.12 + 0.04 * sin(view.now * 4)
		gfx.rect(left - 3, top - 3, width + 6, width + 6, tint)
		g.restore()
	gfx.frame(box, "#f0ffff" if hot else base.lerp(tint, 0.54), base.lerp(tint, 0.28 if hot else 0.12), 2 if hot else 1)
	# Stepped two-tone diagonal and a reflected rim give each cartridge depth.
	for i in 10:
		var w := floorf((width - 6) * (10 - i) / 10.0)
		gfx.rect(left + 3, top + 3 + i * 4, w, 4, base.lerp(tint, 0.41 if hot else 0.21))
	gfx.rect(left + 3, box.end.y - 4, width - 6, 1, tint)
	Icons.draw(g, id, center + Vector2(0, 2), 2.0 + lift * 0.25)
	if KEY.has(id):
		gfx.draw_text(KEY[id], left + 4, top + 4, "#ffffff")
	if id == "refit":
		gfx.right("BETA", box.end.x - 4, top + 4, "#ffffff")
	elif id == "shop" and view.menu_coins >= ShopOverlay.BOOSTER_COST:
		gfx.stamp(box.end.x - 7, top + 7, 3.5 + sin(view.now * 5), "#3dffb0")
		gfx.stamp(box.end.x - 7, top + 7, 1, "#ffffff")
	elif id == "extra" or (id == "over" and view.menu_won_overdrive) or (id == "pro" and view.menu_pro_won):
		var won := id != "extra" or view.menu_won_extra
		var badge := "OK" if view.menu_map_ready and not view.menu_map_update else "ZIP"
		gfx.right("++" if won else badge, box.end.x - 4, top + 4, "#3dffb0" if won else "#ffffff")
	elif id == "album":
		gfx.rect(left + 3, box.end.y - 4, width - 6, 1, "#32568a")
		gfx.rect(left + 3, box.end.y - 4, floorf((width - 6) * view.menu_cards / maxi(1, ShopOverlay.cartes().size())), 1, tint)
	gfx.mid(LABEL[id], x, Layout.LABEL_Y, "#ffffff" if hot else ("#91a6d8" if id == "locked" else "#d2defc"), 1.0, "#080c24")
	if hot:
		gfx.rect(x - 12, Layout.LABEL_Y + 8, 24, 1, tint)

static func _description(view: PongArenaRenderer, id: String) -> String:
	match id:
		"play": return "PONG CLASSIQUE"
		"locked": return "BATS LE NIVEAU MAX X20..."
		"over": return "OVERDRIVE VAINCU" if view.menu_won_overdrive else "BOSS RUSH"
		"refit": return "BETA  /  %d BOSS" % view.menu_refits.size()
		"pro": return "OVERDRIVE FULL CHEAT"
		"extra": return "ULTIME DEBLOQUE !" if view.menu_won_extra else "BOSS SPECIAUX"
		"shop": return "BOOSTER  /  %d TOKENS" % ShopOverlay.BOOSTER_COST
		"album": return "%d / %d CARTES" % [view.menu_cards, ShopOverlay.cartes().size()]
		"lore": return "%d DOSSIERS IA" % ArcadeGfx.AIS.size()
		"settings": return "SON / IMAGE / COMMANDES"
		"profile": return "MODIFIER LE PSEUDO"
		"wins": return "%d / %d" % [view.menu_wins, view.menu_total_wins]
		"show": return "CHOISIR LE BOSS"
		"getmap": return "NOUVEAU .ZIP DISPO" if view.menu_map_update else ("LANCER" if view.menu_map_ready else "DEBLOQUER")
		"update": return view.game.updater.label(view.game.save.english)
	return ""

static func _details(view: PongArenaRenderer) -> void:
	var gfx := view.gfx
	var id := view.menu_focus
	var tint: String = TINT.get(id, "#35e0ff")
	var y := Layout.DETAIL_Y
	gfx.rect(12, y - 4, 3, 14, tint)
	gfx.draw_text(LABEL[id], 21, y - 2, "#ffffff", 2)
	if not view.game.trophies.toasts.is_empty():
		return
	gfx.right(_description(view, id), 388, y, tint, 1.5)
	gfx.rect(12, 236, 376, 1, "#293866")
	gfx.draw_text("VERROUILLE" if id == "locked" else "ENTREE   CHOISIR", 12, 243, "#d2defc")
	gfx.mid("Q / D   NIVEAU" if view.menu_tile == "play" else "GAUCHE / DROITE", 200, 243, "#a9b6e0")
	gfx.right("F2 : DEBUG" if view.game.debug_mode else "ECHAP   MENU", 388, 243, "#a9b6e0")
