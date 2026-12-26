extends SceneTree
# Owner, 2026-12-26: a smash does not cancel the tricks of the bosses every time, and the taxis leave after one ball.
const DT: float = 1.0 / 240.0
var bad: int = 0

func fight_of(id: String, fury: int, seed_val: int) -> OverdriveFight:
	var f := OverdriveFight.new(seed_val, true)
	f.setup_run(null, false, id)
	f.run_mode = true
	f.beta = false
	f.intro = 0.0
	f.hold = 0.0
	f.dropped = true
	f.building = false
	f.fury = fury
	f.wait = 99.0
	f.soon_ids.assign([id])
	f._start_cheat()
	return f

func _init() -> void:
	var words := {"mistral": "CHAT VIRE !", "yi": "FICELLE COUPEE", "ernie": "TAXI DETRUIT !", "longcat": ""}
	for id in words:
		for fury in [0, 4]:
			var wins: int = 0
			var tried: int = 0
			for n in range(150):
				var f: OverdriveFight = fight_of(id, fury, 3000 + n)
				for i in range(60):
					f.cheats[id].step(f, DT)
				f.take_events()
				var y: float = 200.0
				if id == "mistral":
					y = float(f.cheats[id].cats[0]["y"])
				elif id == "ernie":
					y = 60.0 + float(n % 12) * 15.0
				var b := PongBall.new(110.0, y, 640.0, 0.0)
				b.fire = 1
				f.balls.assign([b])
				var won: bool = false
				var no: bool = false
				for i in range(150):
					if id == "mistral" and b.vx > 0.0:
						b.y = float(f.cheats[id].cats[0]["y"])
					b.x += b.vx * DT
					f.cheats[id].step(f, DT)
					for e in f.take_events():
						if e["kind"] == "word":
							won = won or str(e["data"]["text"]) == words[id]
							no = no or str(e["data"]["text"]) == "MEME PAS MAL !"
					won = won or (id == "longcat" and b.meta.has("lc_over"))
					if won or no:
						break
				tried += 1 if won or no else 0
				wins += 1 if won else 0
			var part: float = float(wins) / maxf(1.0, float(tried))
			var ok: bool = tried > 40 and (part > 0.15 and part < 0.45 if fury == 0 else part > 0.02 and part < 0.2)
			bad += 0 if ok else 1
			print("SMASH %s %s fury %d: %d of %d" % ["ok" if ok else "ERROR", id, fury, wins, tried])
	for n in range(24): # the taxis swallow one ball, then they leave (owner)
		var f: OverdriveFight = fight_of("ernie", n % 5, 40 + n)
		var c: ErnieCheat = f.cheats["ernie"]
		var rides: int = 0
		var riding: bool = false
		var after: float = 0.0
		for i in range(240 * 25):
			f.fury = n % 5
			f.wait = 99.0
			f.score = [0, 0]
			var near: PongBall = f.nearest(0)
			if near != null:
				f.mouse(near.y)
			f.step(DT)
			f.take_events()
			if not c.ride.is_empty() and not riding:
				rides += 1
			riding = not c.ride.is_empty()
			if rides > 0 and not riding and not c.cabs.is_empty():
				after += DT
			if not f.is_cheat_active("ernie"):
				break
		if rides > 1 or after > 0.0:
			bad += 1
			print("SMASH ERROR taxis: %d rides, still there %.1f s after" % [rides, after])
	print("SMASH OK" if bad == 0 else "SMASH KO")
	quit(bad)
