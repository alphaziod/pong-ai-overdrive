extends SceneTree
# Presentation mode: chat first, then OVERDRIVE opens on the chosen boss. The real run is never touched.
func _init() -> void:
	var bad: int = 0
	var save := SaveData.new()
	save.course_at = 5
	for a in ArcadeGfx.AIS.slice(0, 20):
		save.course_order.append(str(a["id"]))
	for a in ArcadeGfx.AIS:
		for i in range(12):
			var f := OverdriveFight.new(i * 77 + 1, true)
			f.own_course = true
			f.first_boss = str(a["id"])
			f.setup_run(save)
			var seen: Dictionary = {}
			for id in f.order_ids:
				seen[id] = true
			if f.ai_id != a["id"] or f.boss_round != 0 or not f.building or seen.size() != f.order_ids.size() or f.order_ids.size() < save.crew().size() or CheatRegistry.keeps_song(f.order_ids[-1]):
				bad += 1
				printerr("PRESENTATION FAILED: %s -> %s" % [a["id"], f.order_ids])
	if save.course_at != 5:
		bad += 1
	print("PRESENTATION OK" if bad == 0 else "PRESENTATION FAILED: %d" % bad)
	quit(1 if bad else 0)
