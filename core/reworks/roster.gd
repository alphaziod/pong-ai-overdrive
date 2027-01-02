class_name ReworkRoster
extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

const ENABLED := true
const SCENES := {
	"minimax": preload("res://bosses/minimax/minimax.tscn"),
	"deepseek": preload("res://bosses/deepseek/deepseek.tscn"),
}
const ROOMS := {"minimax": "ABATTOIR", "deepseek": "ABYSSES"}
const COVERS := {
	"minimax": preload("res://bosses/minimax/arena/factory.png"),
	"deepseek": preload("res://bosses/deepseek/arena/trench.png"),
}
var opened := false
var room

func enter(game: Node, f: OverdriveFight) -> void:
	leave()
	room = SCENES[f.ai_id].instantiate()
	f.refit = room.rules
	f.save_data = null # Practice deaths must not increment the campaign counter.
	f.cheats[f.ai_id] = f.refit
	game.sounds.mix.load_room(f.ai_id)
	game.add_child(room)

func leave() -> void:
	opened = false
	if room != null:
		room.queue_free()
		room = null

func boxes() -> Dictionary:
	var out := {"back": Rect2(126, 201, 148, 18)}
	if SCENES.size() == 2:
		for i in 2:
			out[SCENES.keys()[i]] = Rect2(12 + i * 192, 74, 184, 115)
		return out
	var cols := 2 if SCENES.size() <= 10 else 4
	var width := 344.0 / cols
	var i := 0
	for id in SCENES:
		out[id] = Rect2(31 + (i % cols) * width, 86 + floori(float(i) / cols) * 22, width - 6, 19)
		i += 1
	return out

func draw(view: PongArenaRenderer) -> void:
	var gfx := view.gfx
	UI.backdrop(gfx)
	UI.header(gfx, "refit", "REFONTES", UI.CYAN)
	gfx.right("BETA", 388, 6, UI.GOLD, 1.5)
	gfx.mid("BETA   /   DUEL LIBRE   /   SANS PROGRESSION", 200, 42, UI.TEXT, 1.5)
	UI.footer(gfx, "1 / 2   DUEL" if SCENES.size() == 2 else "CLIC   CHOISIR", UI.TEXT, "CLIC   CHOISIR")
	var rects := boxes()
	for id in SCENES:
		var ai := CheatRegistry.ai_info(id)
		var index := SCENES.keys().find(id) + 1
		var hot: bool = view.menu_hot == id
		var r: Rect2 = rects[id]
		if SCENES.size() != 2:
			UI.button(gfx, r, "%02d  %s" % [index, str(ai.name).to_upper()], ai.col, hot)
			continue
		var x := r.position.x
		var y := r.position.y
		var accent := "#ff475d" if id == "minimax" else UI.CYAN
		UI.panel(gfx, r, accent, hot)
		view.canvas.draw_image(COVERS[id], x + 2, y + 2, r.size.x - 4, 78)
		var lift := sin(view.now * 2 + index) * 2
		if id == "deepseek":
			view.canvas.draw_image(preload("res://bosses/deepseek/arena/fish.png"), x + 21, y + 6 + lift, 143, 71)
		else:
			var parts := preload("res://bosses/minimax/arena/parts.png")
			view.canvas.draw_image_region(parts, 44, 12, 578, 576, x + 57, y + 6 + lift, 70, 70)
		gfx.rect(x + 2, y + 80, r.size.x - 4, 1, accent)
		gfx.img(id, x + 7, y + 85, 25)
		gfx.draw_text(str(ai.name).to_upper(), x + 39, y + 86, "#ffffff", 2)
		gfx.draw_text(ROOMS[id], x + 39, y + 102, accent)
		gfx.right("%02d" % index, r.end.x - 10, y + 90, accent, 2)
		if hot:
			gfx.rect(x, y + 113, r.size.x, 2, "#ffffff")
	UI.button(gfx, rects.back, "ECHAP   RETOUR", UI.CYAN, view.menu_hot == "back")
