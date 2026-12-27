extends SceneTree
# Bug hunt over the tricks: every boss alone, then with a borrowed trick, with a player who does anything
# (misses, smashes everywhere, takes every bonus, dies in the middle of a trick). It says nothing about the difficulty.
# BOSS and WITH pick one case, PART=i/n shares the work, else a short tour of everything.
# NIGHT=seconds and SEED: random pairs until the time is over, into the file OUT. It also counts what a hand cannot do ("DUR"):
# two things to catch at the same time in two places, or a ball that changes far away at the last moment.
const DT: float = 1.0 / 260.0
var found := {}
var case: String = "" # what to give to CASE to see it again
var hard := {} # "a+b niv n" -> [balls, last moment, two places at once]
var wanted: Array = [] # [time, height, what]

func want(who: String, clock: float, y: float, what: String, f: OverdriveFight) -> void:
	var row: Array = hard.get_or_add(who, [0, 0, 0, {}])
	for w in wanted:
		var dt: float = clock - float(w[0])
		var far: float = absf(y - float(w[1])) - 1.8 * f.half(0)
		if dt < 0.5 and far > 0.0 and far / maxf(dt, 0.02) > 900.0:
			row[2] += 1
			var pair: String = "%s puis %s" % [w[2], what]
			row[3][pair] = int(row[3].get(pair, 0)) + 1
	wanted = wanted.filter(func(w: Array) -> bool: return clock - float(w[0]) < 0.5)
	wanted.append([clock, y, what])

func note(key: String, detail: String) -> void:
	if not found.has(key):
		found[key] = [0, detail + " | " + case]
	found[key][0] += 1

static func land(b: PongBall, low: float, high: float) -> float:
	var h: float = high - low - 8.0
	var u: float = fposmod(b.y + b.vy * (b.x - 24.0) / maxf(1.0, absf(b.vx)) - low - 4.0, 2.0 * h)
	return low + 4.0 + (2.0 * h - u if u > h else u)

func fight_of(boss: String, other: String, lv: int, sd: int, gifts: bool, seconds: float) -> void:
	case = "%s,%s,%d,%d,%d" % [boss, other, lv, sd, int(gifts)]
	var f := OverdriveFight.new(sd, true)
	f.setup_run(null, false, boss)
	f.run_mode = true
	f.beta = false
	f.forced_revival = 0
	if not other.is_empty():
		f.forced_borrow = other
	var r := PongRNG.new(sd * 31 + lv)
	var who: String = "%s%s niv %d%s" % [boss, "+" + other if not other.is_empty() else "", lv, " bonus" if gifts else ""]
	var seen := {} # ball -> [landing, time of the last sudden change, how much]
	var idle: float = 0.0
	var on_for: float = 0.0
	var mistral_on: float = 0.0
	var plan: float = 0.0
	var plan_t: float = 0.0
	var clock: float = 0.0
	var marks := {}
	wanted.clear()
	for i in range(int(seconds / DT)):
		clock += DT
		f.fury = lv
		f.song_time += DT
		if gifts and f.gift.is_empty():
			f.wait = minf(f.wait, 0.4)
		if not gifts:
			f.wait = 5.0
		# the player: mostly on the ball, sometimes anywhere
		plan_t -= DT
		if plan_t <= 0.0:
			plan_t = 0.5 + r.next()
			plan = [0.0, 0.0, 0.0, 14.0, -14.0, 70.0][r.next_int(6)]
		var near: PongBall = f.nearest(0)
		if near != null:
			f.mouse(clampf(near.y + plan, 50.0, 242.0), 200.0)
			if near.x < 34.0 and r.next() < 0.03:
				f.swing()
		if r.next() < 0.002:
			f.swing()
		if r.next() < 0.00004: # dies in the middle of anything
			f.score[1] = f.limit(1) - 1
		var before: Array = f.score.duplicate()
		var bar_to: float = float(f.cheats["qwen"].bar.get("to", -1.0)) if f.cheats.has("qwen") else -1.0
		f.step(DT)
		if bar_to > 0.0 and f.cheats["qwen"].bar.is_empty():
			want(who, clock, bar_to, "mise a jour", f)
		for e in f.cheats["rwkv"].echo if f.cheats.has("rwkv") else []:
			if float(e["x"]) < 30.0 and not e.has("audit"):
				e["audit"] = true
				want(who, clock, float(e["y"]), "souvenir", f)
		var goals: int = f.take_events().filter(func(e: Dictionary) -> bool: return e["kind"] == "goal" and int(e["data"]["side"]) == 1).size()
		if f.falling:
			f.end_t = 1.0
			f.hearts = 3
			f.resume_after_death()
			seen.clear()
			idle = 0.0
			if f.stuck or f.turned > 0.0 or f.top_y != PongCore.TOP or f.low_y != PongCore.BOTTOM or f.freeze > 0.0 or f.ball_hidden() or f.balls.size() != 1:
				note("apres une mort, il reste un effet : " + who, "stuck %s tourne %.1f murs %.0f cachee %s balles %d" % [f.stuck, f.turned, f.top_y, f.ball_hidden(), f.balls.size()])
			continue
		if f.ko_next or f.rising or f.over or not f.outcome.is_empty():
			f.score = [0, 0]
			f.outcome = ""
			f.ko_next = false
			f.rising = false
			f.pause_left = 0.0
			f.over = false
			f.handled = false
			if f.balls.is_empty():
				f.serve(1)
			seen.clear()
			continue
		if f.score[1] - int(before[1]) > 2 * goals + 1:
			note("perd plus de 2 PV d'un coup : " + who, str(f.score[1] - int(before[1])))
		if f.score[0] > int(before[0]) and f.balls.size() >= 1 and f.rally > 0 and not gifts and f.score[0] - int(before[0]) > OverdriveFight.MOST_DAMAGE:
			note("le boss perd trop d'un coup : " + who, str(f.score[0] - int(before[0])))
		if f.intro > 0.0 or f.hold > 0.0 or f.pause_left > 0.0:
			continue
		if f.score[0] > 60: # stay in the fight
			f.score[0] = 60
		mistral_on = mistral_on + DT if f.is_cheat_active("mistral") else 0.0
		on_for = on_for + DT if not f.active_cheats.is_empty() else 0.0
		if on_for > 25.0 and not CheatRegistry.is_locked(boss):
			note("triche qui ne finit jamais : " + who, str(f.active_cheats))
			on_for = -999.0
		if f.balls.is_empty() and not f.ball_hidden():
			note("plus de balle du tout : " + who, "a %.1f s" % clock)
		idle += DT
		if idle > 9.0:
			note("balle bloquee plus de 7 s : " + who, "balles %d cachee %s attaque %s" % [f.balls.size(), f.ball_hidden(), str(f.cheats[boss].attack)])
			idle = 0.0
		if not gifts and f.balls.size() > (3 if boss == "suno" else 2 if "minimax" in [boss, other] or "ernie" in [boss, other] else 1): # the cut ball, the crash of two taxis, Suno
			note("balle en trop : " + who, "%d balles, triches %s" % [f.balls.size(), f.active_cheats.keys()])
		var now_seen := {}
		for b in f.balls:
			var id: int = b.get_instance_id()
			if not (is_finite(b.x) and is_finite(b.y) and is_finite(b.vx) and is_finite(b.vy)):
				note("balle folle (NaN) : " + who, "")
				b.x = 200.0; b.y = 146.0; b.vx = -300.0; b.vy = 0.0
			if b.y < 44.0 or b.y > 248.0 or b.x > 412.0:
				note("balle hors du terrain : " + who, "%.0f %.0f" % [b.x, b.y])
			if absf(b.vx) > 1.0 and absf(b.vx) < 60.0:
				note("balle presque arretee : " + who, "vx %.0f" % b.vx)
			if absf(b.vx) > (960.0 if ("mapper" in [boss, other] or "openai" in [boss, other]) else 790.0) or absf(b.vy) > 1500.0:
				note("balle trop rapide : " + who, "vx %.0f vy %.0f" % [b.vx, b.vy])
			var old: Array = seen.get(id, [])
			if not old.is_empty():
				var jump: float = Vector2(float(old[4]), float(old[5])).distance_to(Vector2(b.x, b.y))
				if jump > 45.0 and not ["glm", "doubao", "openai", "internlm", "mapper", "suno", "hunyuan"].any(func(c: String) -> bool: return c in [boss, other]):
					note("balle qui se teleporte : " + who, "%.0f px, triches %s" % [jump, f.active_cheats.keys()])
				# the two cats: a ball that is not a smash never goes through them
				if float(old[4]) < 318.0 and b.x >= 318.0 and b.vx > 0.0 and b.fire == 0 and f.is_cheat_active("longcat") and b.y > 246.0 - f.cheats["longcat"].h and f.cheats["longcat"].h > 14.0:
					note("LongCat laisse passer la balle : " + who, "y %.0f" % b.y)
				if b.vx > 0.0 or b.meta.has("ms_cat"):
					b.meta.erase("audit_right")
				if f.is_cheat_active("mistral") and b.vx < 0.0 and not bool(b.meta.get("ms_caught", false)):
					for c in f.cheats["mistral"].cats:
						if b.x > float(c["x"]) + 2.0:
							b.meta["audit_right"] = true # served behind the cat: not his ball
						if b.meta.has("audit_right") and float(old[4]) > float(c["x"]) - 8.0 and b.x <= float(c["x"]) - 8.0 and not f.balls.any(func(o: PongBall) -> bool: return o.meta.has("ms_cat")) and float(c["ko"]) < -0.5 and not b.meta.has("km_bend") and mistral_on > 1.0 and not f.cheats["mistral"]._has_ball(f, c):
							note("le chat de Mistral rate la balle : " + who, "balle %.0f chat %.0f, v %.0f, x %.0f > %.0f, chat %.0f, %s, retient %s, triches %s" % [b.y, c["y"], b.vx, old[4], b.x, c["x"], b.meta, f.balls.map(func(o: PongBall) -> String: return "%.0f:%s" % [o.x, o.meta.has("ms_cat")]), f.active_cheats])
			if b.vx >= 0.0 or b.x > 390.0:
				if not old.is_empty() and float(old[3]) < 0.0:
					idle = 0.0
				now_seen[id] = [0.0, clock, 0.0, b.vx, b.x, b.y]
				continue
			var to: float = land(b, f.top_y, f.low_y)
			var at: float = clock if old.is_empty() or float(old[3]) >= 0.0 else float(old[1])
			if at == clock and b.meta.has("mapper_told"): # a reverse slider shows the way back long before the ball leaves
				at -= float(b.meta["mapper_told"])
				b.meta.erase("mapper_told")
			var much: float = 0.0 if old.is_empty() or float(old[3]) >= 0.0 else float(old[2])
			if not old.is_empty() and float(old[3]) < 0.0 and absf(to - float(old[0])) > 24.0 and b.x > 26.0:
				at = clock
				if b.meta.has("mapper_told"): # the arrow showed this way before the shot
					at -= float(b.meta["mapper_told"])
					b.meta.erase("mapper_told")
				much = absf(to - float(old[0]))
			if not old.is_empty() and float(old[4]) > 26.0 and b.x <= 26.0:
				idle = 0.0
				want(who, clock, b.y, "balle", f)
				hard[who][0] += 1
				if clock - at < 0.38 and much > 70.0:
					hard[who][1] += 1
				if clock - at < 0.28 and not (f.stuck):
					note("change trop pres du joueur : " + who, "%.2f s avant l'arrivee, de %.0f px, triches %s" % [clock - at, much, f.active_cheats.keys()])
			now_seen[id] = [to, at, much, b.vx, b.x, b.y]
		seen = now_seen

func _night(all: Array, field: Array, free: Array) -> void:
	var stop: int = Time.get_ticks_msec() + int(OS.get_environment("NIGHT")) * 1000
	var sd: int = int(OS.get_environment("SEED")) * 1000003
	var r := PongRNG.new(sd + 11)
	var n: int = 0
	while Time.get_ticks_msec() < stop:
		n += 1
		var a: String = field[r.next_int(field.size())]
		var b: String = free[r.next_int(free.size())]
		if r.next() < 0.5:
			var c: String = a
			a = b
			b = c
		if OS.has_environment("BOSS"):
			a = OS.get_environment("BOSS")
			b = OS.get_environment("WITH")
		elif r.next() < 0.2:
			a = all[r.next_int(all.size())]
			b = ""
		fight_of(a, b, r.next_int(5), (sd + n * 7919) % 2000000011, r.next() < 0.25, 60.0)
		if n % 20 == 0 or Time.get_ticks_msec() >= stop:
			var out := FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
			out.store_string(JSON.stringify({"fights": n, "found": found, "hard": hard}))
			out.close()
	quit(0)

func _init() -> void:
	var all: Array = CheatRegistry.create_all().keys()
	if not MapPack.ready(): # nothing to play without its map
		all.erase("mapper")
	var cases: Array = []
	var field: Array = all.filter(func(c: String) -> bool: return CheatRegistry.is_field(c) and not CheatRegistry.is_locked(c))
	var free: Array = all.filter(func(c: String) -> bool: return not CheatRegistry.is_field(c) and not CheatRegistry.is_locked(c))
	if OS.has_environment("CASE"): # boss,other,level,seed,gifts
		var c: PackedStringArray = OS.get_environment("CASE").split(",")
		fight_of(c[0], c[1], int(c[2]), int(c[3]), c[4] == "1", 60.0)
		for k in found:
			print("BUG %s | %d fois | %s" % [k, found[k][0], found[k][1]])
		quit(0)
		return
	if OS.has_environment("NIGHT"):
		_night(all, field, free)
		return
	var full: bool = OS.has_environment("PART")
	for lv in ([0, 2, 4] if full else [4]):
		for c in all:
			cases.append([c, "", lv, false])
			cases.append([c, "", lv, true])
	for a in field:
		for b in free:
			if full:
				cases.append([a, b, 4, false])
				cases.append([b, a, 1, true])
			elif (field.find(a) + free.find(b)) % 11 == 0:
				cases.append([a, b, 4, true])
	if OS.has_environment("BOSS"):
		cases = cases.filter(func(c: Array) -> bool: return c[0] == OS.get_environment("BOSS") and (not OS.has_environment("WITH") or c[1] == OS.get_environment("WITH")))
	var part: PackedStringArray = (OS.get_environment("PART") if full else "0/1").split("/")
	for i in range(cases.size()):
		if i % int(part[1]) == int(part[0]):
			fight_of(cases[i][0], cases[i][1], cases[i][2], 7 + i, cases[i][3], 60.0 if full else 25.0)
	for k in found:
		print("BUG %s | %d fois | %s" % [k, found[k][0], found[k][1]])
	print("AUDIT OK: %d fights" % int(ceil(cases.size() / float(part[1]))) if found.is_empty() else "AUDIT ERROR: %d bugs" % found.size())
	quit(0 if found.is_empty() else 1)
