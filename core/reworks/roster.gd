class_name ReworkRoster
extends RefCounted

const ENABLED := true
const SCENES := {
	"minimax": preload("res://bosses/minimax/minimax.tscn"),
	"deepseek": preload("res://bosses/deepseek/deepseek.tscn"),
}
const ROOMS := {"minimax": "ABATTOIR", "deepseek": "ABYSSES"}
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
	var cols := 2 if SCENES.size() <= 10 else 4
	var width := 344.0 / cols
	var i := 0
	for id in SCENES:
		out[id] = Rect2(31 + (i % cols) * width, 86 + floori(float(i) / cols) * 22, width - 6, 19)
		i += 1
	return out

func draw(view: PongArenaRenderer) -> void:
	var gfx := view.gfx
	view.canvas.global_alpha = 0.94
	gfx.rect(-28, 0, 456, 256, "#040617")
	view.canvas.global_alpha = 1.0
	gfx.frame(Rect2(18, 30, 364, 199), "#48577e", "#0b1025")
	gfx.mid("REFONTES", 200, 43, "#fff5db", 3)
	gfx.mid("BETA   /   DUEL LIBRE   /   SANS PROGRESSION", 200, 69, "#adbcdb")
	var rects := boxes()
	if SCENES.size() == 2:
		for j in 2:
			var id: String = SCENES.keys()[j]
			var center := 114 + j * 172
			gfx.img(id, center - 24, 116, 48)
			gfx.mid(ROOMS.get(id, ""), center, 176, "#b2cbde")
	for id in SCENES:
		var ai := CheatRegistry.ai_info(id)
		var index := SCENES.keys().find(id) + 1
		gfx.button(rects[id], "%02d  %s" % [index, str(ai.name).to_upper()], ai.col, view.menu_hot == id, 1, "#171e39")
	gfx.button(rects.back, "ECHAP   RETOUR", "#9eb2de", view.menu_hot == "back", 1, "#10142b")
