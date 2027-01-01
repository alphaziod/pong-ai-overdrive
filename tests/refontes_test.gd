extends SceneTree

var bad := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		print("FAILED ",label)

func round_for(id: String, attack: String) -> OverdriveFight:
	var f := OverdriveFight.new(73,true)
	f.setup_run(SaveData.new(),false,id)
	f.refit = load("res://bosses/"+id+"/"+id+".gd").new()
	f.cheats[id] = f.refit
	f.refit.forced_attack = attack
	f.balls.clear()
	f._start_cheat()
	return f

func _init() -> void:
	var boxes := ReworkRoster.new().boxes()
	for id in ReworkRoster.SCENES:
		check(boxes.has(id), "playable card " + id)
		for other in boxes:
			if id != other:
				check(not boxes[id].intersects(boxes[other]), "distinct menu targets")
	var dt := FixedSteps.STEP
	var f := round_for("minimax","coupe")
	var b := f.make_ball(376,135,-470,60)
	b.paddle_side = 1
	f.balls.append(b)
	f.gift = {"kind":"fork","t":2,"x":190,"y":110}
	check(not f.can_take(b),"reserved Fork")
	for i in 55:
		f._openai(dt)
	check(f.balls.size()==2 and f.gift.is_empty(),"slice and pickup")
	check(f.balls.size()==2 and b.vx==-470 and f.balls[1].vx==-235 and f.balls[1].vy!=b.vy,"two real returns")
	for direction in [-1,1]:
		f = round_for("minimax","mur")
		b = f.make_ball(200-11*direction,146-68*direction,410*direction,34)
		f.balls.append(b)
		f._openai(dt)
		check(f.ball_hidden() and f.balls.is_empty() and b.trail.is_empty(),"no wall trail")
		for i in 27: f._openai(dt)
		check(not f.ball_hidden() and f.balls.has(b) and b.vx==410*direction and b.y==146+68*direction and b.vy!=34,"fast mirror")
	f = round_for("minimax","jet")
	b = f.make_ball(376,160,-440,10)
	f.balls.append(b)
	b.paddle_side = 1
	var ray := -1
	for tick in 201:
		f._openai(dt)
		for ev in f.take_events():
			if ev.data.get("cue")=="hiss": ray=tick
			if ev.data.get("cue")=="blast":
				check(tick-ray==104 and f.balls.has(b) and b.vx<=-640,"400 ms release")
				check(absf(b.y + b.vy * (b.x-24)/absf(b.vx) - f.refit.get("target"))<.01,"locked aim")
	check(ray>=0 and not f.ball_hidden(),"jet completed")
	f = round_for("deepseek","flipper")
	b = f.make_ball(24,118,450,42)
	f.balls.append(b)
	b.paddle_side = 0
	b.fresh = false
	f._openai(dt)
	check(f.ball_hidden() and f.balls.is_empty(),"compression")
	for i in 23: f._openai(dt)
	check(f.balls.has(b) and b.vx>450 and b.paddle_side==-1,"accelerated once")
	var snaps := 0
	for tick in 165:
		b.x += b.vx*dt
		b.y += b.vy*dt
		f._openai(dt)
		for ev in f.take_events():
			if ev.data.get("cue")=="snap": snaps+=1
	check(snaps==1 and b.vx<0 and not f.ball_hidden(), "single instant flipper")
	f = round_for("deepseek","lanterne")
	for i in 40: f._openai(dt)
	check(f.refit.dark==1,"blackout")
	for i in 900: f._openai(dt)
	check(f.refit.dark==0,"light returns")
	print("Refontes failures ", bad)
	quit(bad)
