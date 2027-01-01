class_name ReworkRoster
extends RefCounted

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
	if SCENES.size()==2:
		for i in 2:
			out[SCENES.keys()[i]] = Rect2(9+i*195,74,187,115)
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
	view.canvas.global_alpha = 0.94
	gfx.rect(-28, 0, 456, 256, "#040617")
	view.canvas.global_alpha = 1.0
	gfx.mid("REFONTES", 200, 28, "#fff5db", 4)
	gfx.mid("BETA   /   DUEL LIBRE   /   SANS PROGRESSION", 200, 56, "#adbcdb")
	var rects := boxes()
	for id in SCENES:
		var ai := CheatRegistry.ai_info(id)
		var index := SCENES.keys().find(id) + 1
		var hot: bool = view.menu_hot == id
		var r: Rect2 = rects[id]
		if SCENES.size() != 2:
			gfx.button(r, "%02d  %s" % [index, str(ai.name).to_upper()], ai.col, hot, 1, "#171e39")
			continue
		var x := r.position.x
		var y := r.position.y
		var accent := "#ff475d" if id=="minimax" else "#4ed8ff"
		gfx.frame(r,"#ffffff" if hot else accent, "#141f33" if hot else "#090e1d")
		view.canvas.draw_image(COVERS[id],x+1,y+1,185,80)
		if id=="deepseek":
			view.canvas.draw_image(preload("res://bosses/deepseek/arena/fish.png"),x+22,y+6,143,71)
		else:
			var parts := preload("res://bosses/minimax/arena/parts.png")
			view.canvas.draw_image_region(parts,44,12,578,576,x+60,y+6,70,70)
		gfx.rect(x+1,y+80,185,1,accent)
		gfx.img(id,x+7,y+85,25)
		gfx.draw_text(str(ai.name).to_upper(),x+39,y+86,"#ffffff",2)
		gfx.draw_text(ROOMS[id],x+39,y+102,accent)
		gfx.right("%02d" % index,x+177,y+90,accent,2)
		if hot:
			gfx.rect(x,y+113,187,2,"#ffffff")
	gfx.button(rects.back, "ECHAP   RETOUR", "#9eb2de", view.menu_hot == "back", 1, "#10142b")
