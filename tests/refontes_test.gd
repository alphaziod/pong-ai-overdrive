extends SceneTree

const Sea = preload("res://bosses/deepseek/deepseek.gd")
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
	_pressure(dt)
	_lost_branch(dt)
	_volley(dt)
	_blackout(dt)
	print("Refontes failures ", bad)
	quit(bad)

func _pressure(dt: float) -> void:
	var f := round_for("deepseek","flipper")
	f.hold = 0
	var b := f.make_ball(24,118,450,42)
	f.balls.append(b)
	b.paddle_side = 0
	b.fresh = false
	f._openai(dt)
	check(f.ball_hidden() and f.balls.is_empty(),"compression")
	for i in 90: f._openai(dt)
	check(f.ball_hidden() and b.x == 24 and b.y == 118,"hold at impact for 350 ms")
	f._openai(dt)
	check(f.balls.has(b) and b.vx>450 and b.paddle_side==-1,"accelerated once")
	var bursts := 0
	for ev in f.take_events():
		if ev.data.get("cue")=="burst": bursts += 1
	check(bursts==1,"one shock wave")
	f._clear_all_cheats()
	check(not f.ball_hidden() and f.balls.has(b),"released ball survives reset")

func _volley(dt: float) -> void:
	for count in [2,3]:
		var f := round_for("deepseek","flipper")
		var sea := f.refit as Sea
		if count==3:
			sea.stop(f)
			f._start_cheat()
		f.hold = 0
		f.intro = 0
		f.building = false
		f.dropped = true
		var b := f.make_ball(24,118,450,42)
		f.balls.append(b)
		b.paddle_side = 0
		b.fresh = false
		f._openai(dt)
		var snaps := 0
		var prev_arm := 0.0
		var hits := 0
		for i in 1600:
			f.mouse(b.y)
			# Use the real motion, bounce and paddle collisions between the bat strikes.
			f.step(dt)
			for ev in f.take_events():
				if ev.kind=="paddle" and ev.data.side==0: hits+=1
				if ev.data.get("cue")!="snap": continue
				check(hits==snaps and b.vx<0 and f.balls.has(b),"one instant strike per player return")
				check(sea.arm!=prev_arm,"alternate bat")
				prev_arm = sea.arm
				snaps+=1
			if hits>=count and b.x>300 and b.vx>0: break
		check(snaps==count and hits>=count,"complete volley of %d"%count)

func _blackout(dt: float) -> void:
	var f := round_for("deepseek","lanterne")
	f.hold = 0
	for i in 40: f._openai(dt)
	check(f.refit.dark==0,"wait for boss contact")
	for side in [1,0,1,0]:
		var b := f.make_ball(376 if side else 24,136,-460 if side else 460,0)
		b.paddle_side = side
		f.balls.assign([b])
		f._openai(dt)
		for i in 92: f._openai(dt)
		check(f.refit.dark==(0.0 if f.refit.turn==3 else 1.0),"two returns in darkness")
	check(f.refit.turn==3 and f.refit.dark==0,"light returns after the second save")

func _lost_branch(dt: float) -> void:
	var f := round_for("deepseek","flipper")
	f.hold = 0
	var sea := f.refit as Sea
	sea.turn = 1
	sea.returning = f.make_ball(24,118,-600,10)
	f.balls.append(f.make_ball(200,118,300,0))
	f._openai(dt)
	check(not sea.active and sea.returning==null,"lost branch cannot stall flipper")
