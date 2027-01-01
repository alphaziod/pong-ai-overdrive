extends SceneTree
class Board extends PongSoundBoard:
	var trace := []
	var tick := 0
	func play(kind:String,n:int=0,ducks:bool=true,pitch:float=1.0)->void:
		if kind in ["smash","boom","crush","smash_sub"]:trace.append([tick,kind])
func _init()->void:
	var board := Board.new()
	root.add_child(board)
	await process_frame
	board.muted=true
	var bad := 0
	var ids: Array = OverdriveFight.new().order_ids.duplicate()
	ids.append_array(["mapper","normal","beta","retry","pro","refit1","refit2","s20","b01"])
	for id in ids:
		var f:=OverdriveFight.new(73,true)
		if id=="s20":
			f.setup_extra(SaveData.new())
			f.start_s20_crash()
		elif id=="b01": f.setup_b01(SaveData.new())
		elif id=="normal": f.setup_normal(2)
		elif id=="beta": f.setup_run(SaveData.new(),false,"minimax")
		elif id in ["refit1", "refit2", "retry"]:
			var key := "minimax" if id == "refit1" else "deepseek"
			f.tryout = true
			f.setup_run(SaveData.new(),false,key)
			f.refit = load("res://bosses/"+key+"/"+key+".gd").new()
			f.cheats[key] = f.refit
			if id == "retry": f.start_soft_reboot()
		elif id=="mapper": f.setup_extra(SaveData.new())
		else:
			f.first_boss="minimax" if id == "pro" else id
			f.own_course=true
			f.setup_run(SaveData.new(), id == "pro")
		board.trace.clear()
		for i in 3000:
			board.tick=i
			f.song_time+=FixedSteps.STEP
			f.step()
			for e in f.take_events(): board.event(e)
			if id=="s20" and f.s20_intro_t>=1.55: break
			if id!="s20" and f.intro<=0 and not f.building and not f.opening: break
		print(id, " / ",f.ai_id, " ",board.trace)
		if board.trace.size() > 1 or (id not in ["normal","retry","b01"] and board.trace.is_empty()):
			bad += 1
	board.queue_free()
	await process_frame
	quit(bad)
