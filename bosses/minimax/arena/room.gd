extends "res://core/reworks/arena.gd"

const Machinery = preload("machinery.gd")
const SLUICE_JAW_TEX := preload("sluice_jaw.png")
const BEACON_TEX := preload("beacon.png")
const GAUGE_TEX := preload("pressure_gauge.png")

# Single-variable configurable layout & visual feel parameters for the Slaughterhouse.
const BEACON_XS_PX: Array[float] = [92.0, 364.0]
const DRAIN_XS_PX: Array[float] = [134.0, 228.0, 322.0]
const GAUGE_CENTER_PX := Vector2(414.0, 100.0)
const GAUGE_SIZE_PX: float = 24.0
const SLUICE_JAW_W_PX: float = 24.0
const SLUICE_JAW_H_PX: float = 44.0
const MAX_STEAM_PUFFS: int = 24

var works := Machinery.new()
var stains: Array[Vector3] = []
var steam: Array[Dictionary] = []
var wall := 0.0
var rage_level := 0.0
var alarm_level := 0.0
var gauge_pressure := 0.15
var jet_burst_age := 1.0
var jet_burst_from := Vector2.ZERO
var jet_burst_to := Vector2.ZERO
var butcher := preload("../minimax.gd").new()

func _init() -> void:
	rules = butcher

func _ready() -> void:
	setup(preload("../shaders/tiles.gdshader"), false)
	surface.set_shader_parameter("factory", preload("factory.png"))
	surface.set_shader_parameter("iron", preload("iron_normal.png"))
	surface.set_shader_parameter("orm", preload("iron_orm.png"))

func _emit_steam(origin_x: float, origin_y: float, burst_n: int, spread_x: float = 18.0) -> void:
	for i in burst_n:
		if steam.size() >= MAX_STEAM_PUFFS:
			steam.pop_front()
		var s_hash: float = fposmod(sin(origin_x * 12.7 + time * 31.3 + float(i) * 5.9) * 43758.5, 1.0)
		steam.append({
			"p": Vector2(origin_x + (s_hash - 0.5) * spread_x, origin_y),
			"v": Vector2((s_hash - 0.5) * 14.0, -24.0 - 26.0 * fposmod(s_hash * 7.3, 1.0)),
			"age": 0.0,
			"life": 0.45 + 0.35 * s_hash,
		})

func react(kind: String, p: Vector2, heavy: bool) -> void:
	if heavy:
		works.strike(p.x)
		for gx in DRAIN_XS_PX:
			_emit_steam(gx, 189.0, 2, 22.0)
	if kind == "spell" and heavy and butcher.attack == "jet":
		# Distinguish the flash-step snap (burn still active) from the real spontaneous blood eruption (burn == 0).
		if butcher.burn <= 0.0001:
			jet_burst_age = 0.0
			jet_burst_from = p
			jet_burst_to = at(24.0, butcher.target)
			# Splatter permanent dark arterial blood across the entire kill corridor and goal net.
			for s_i in 6:
				var su: float = float(s_i) / 5.0
				var sp: Vector2 = jet_burst_from.lerp(jet_burst_to, su)
				if stains.size() >= 28:
					stains.pop_front()
				stains.append(Vector3(sp.x, sp.y + sin(float(s_i) * 4.3) * 8.0, 20.0 if s_i == 5 else 13.0))
	if kind != "paddle" or heavy:
		if stains.size() >= 28:
			stains.pop_front()
		stains.append(Vector3(p.x, p.y, 16 if heavy else 7))

func animate(f: OverdriveFight, dt: float) -> void:
	works.step(dt, time)
	var prev_wall: float = wall
	wall = move_toward(wall, 1.0 if butcher.active and butcher.attack == "mur" else 0.0, dt * 10.0)
	if prev_wall < 0.5 and wall >= 0.5:
		# Hydraulic blast doors lock in with a central steam vent burst.
		_emit_steam(228.0, 38.0, 4, 24.0)
		_emit_steam(228.0, 164.0, 4, 24.0)
	rage_level = move_toward(rage_level, 1.0 if f.rage else 0.0, dt * 2.4)
	alarm_level = move_toward(alarm_level, 1.0 if (f.soon > 0.0 or butcher.active) else 0.0, dt * 5.0)
	jet_burst_age = minf(1.0, jet_burst_age + dt * 2.2)
	var target_pressure: float = clampf(float(f.triche_pct) / 100.0 * 0.65 + (0.35 if f.rage else 0.0) + (0.35 if butcher.burn > 0.0 else 0.0), 0.08, 1.0)
	gauge_pressure = move_toward(gauge_pressure, target_pressure, dt * 2.5)
	if f.rage and not reduced and fposmod(time, 0.28) < dt:
		var gx: float = DRAIN_XS_PX[int(floor(time * 3.5)) % DRAIN_XS_PX.size()]
		_emit_steam(gx, 190.0, 1, 14.0)
	for i in range(steam.size() - 1, -1, -1):
		var puff: Dictionary = steam[i]
		puff.age += dt
		if puff.age >= puff.life:
			steam.remove_at(i)
		else:
			puff.p += puff.v * dt
	surface.set_shader_parameter("wall", wall)
	surface.set_shader_parameter("burn", butcher.burn / butcher.BURN)
	surface.set_shader_parameter("burst", 1.0 - jet_burst_age)
	surface.set_shader_parameter("rage", rage_level)
	surface.set_shader_parameter("alarm", alarm_level)
	if butcher.jet != null and butcher.burn > 0.0:
		surface.set_shader_parameter("nozzle", at(butcher.jet.x, butcher.jet.y))
		surface.set_shader_parameter("target", at(24, butcher.target))
	elif jet_burst_age < 1.0:
		surface.set_shader_parameter("nozzle", jet_burst_from)
		surface.set_shader_parameter("target", jet_burst_to)
	for i in 2:
		var p := Vector2(-200, -200)
		if i < f.balls.size():
			var b := f.balls[i]
			p = at(b.x, b.y)
		surface.set_shader_parameter("ball" if i == 0 else "second", p)
	lamp.position = Vector2(220 + 160 * sin(time * (1.2 if f.rage else 0.55)), 30)
	lamp.energy = 0.96 if f.rage else 0.86
	if power > 0.1:
		lamp.position = impact
		lamp.color = Color("ff3344")
		lamp.energy = 2.4 * power
	elif f.rage:
		lamp.color = Color("ff5c6b")
	else:
		lamp.color = Color("a4cfff")
	works.paddle = at(376, f.them)

func paint() -> void:
	for spot in stains:
		var p := Vector2(spot.x, spot.y)
		for j in 14:
			var dir := Vector2.from_angle(spot.x + j * 2.4)
			var radius := spot.z * (0.46 if j < 5 else 0.13) * (1.0 - j * 0.046)
			stage.draw_circle(p + dir * spot.z * j * 0.136, radius, Color("97031bc6"))
	works.draw(stage, time)

	# Overhead rotating warning beacons (soft volumetric cone is rendered in tiles.gdshader
	# with smooth distance/angle feathering — no hard polygon cutoff or eye-blasting HDR flare).
	var beacon_glow: float = maxf(rage_level * 0.75, alarm_level)
	for bx in BEACON_XS_PX:
		stage.draw_texture_rect(BEACON_TEX, Rect2(bx - 10.0, 2.0, 20.0, 20.0), false)
		if beacon_glow > 0.05:
			var pulse: float = 0.5 + 0.5 * sin(time * (6.5 if rage_level > 0.5 else 4.2) + bx * 0.04)
			stage.draw_circle(Vector2(bx, 11.0), 3.0, Color(1.0, 0.26, 0.34, (0.18 + 0.16 * pulse) * beacon_glow))

	# Diegetic industrial pressure gauge mounted on the right steel pillar.
	var g_rect := Rect2(GAUGE_CENTER_PX - Vector2.ONE * (GAUGE_SIZE_PX * 0.5), Vector2.ONE * GAUGE_SIZE_PX)
	stage.draw_texture_rect(GAUGE_TEX, g_rect, false)
	var jitter: float = sin(time * 38.0) * 0.08 * rage_level if not reduced else 0.0
	var needle_ang: float = lerpf(2.35, 0.55, gauge_pressure) + jitter
	stage.draw_line(GAUGE_CENTER_PX, GAUGE_CENTER_PX + Vector2.from_angle(needle_ang) * 7.5, Color("ffeff2"), 1.3)

	# Hydraulic sluice crusher jaws framing the central 'mur' transfer curtain.
	if wall > 0.01:
		var slide: float = smoothstep(0.0, 1.0, wall)
		var top_y: float = lerpf(-SLUICE_JAW_H_PX, -2.0, slide)
		stage.draw_texture_rect(SLUICE_JAW_TEX, Rect2(228.0 - SLUICE_JAW_W_PX * 0.5, top_y, SLUICE_JAW_W_PX, SLUICE_JAW_H_PX), false)
		stage.draw_set_transform(Vector2(228.0, lerpf(200.0 + SLUICE_JAW_H_PX, 202.0, slide)), PI)
		stage.draw_texture_rect(SLUICE_JAW_TEX, Rect2(-SLUICE_JAW_W_PX * 0.5, 0.0, SLUICE_JAW_W_PX, SLUICE_JAW_H_PX), false)
		stage.draw_set_transform(Vector2.ZERO)

	# Rising floor-grate steam plumes.
	for puff in steam:
		var u: float = puff.age / puff.life
		var alpha: float = (1.0 - u) * 0.24
		stage.draw_circle(puff.p, 3.0 + u * 7.5, Color(0.86, 0.78, 0.82, alpha))

	if butcher.active and butcher.attack == "coupe":
		var head := at(butcher.saw_at.x, butcher.saw_at.y) if butcher.reach > 0 else works.paddle
		works.saw(stage, head, time, minf(1, butcher.age * 6))
	if butcher.jet != null:
		# Phase 1: Pure visceral BLOOD FLASH-STEP AFTERIMAGE (zero laser light, zero fire).
		# In the first 50 ms a solid dark-crimson phantom ball dashes at light speed to the net,
		# leaving 6 opaque blood-silhouette afterimages + dripping arterial clots suspended in mid-air
		# and a phantom blood bite shivering on the goal line before the real ball violently erupts.
		var p := at(butcher.jet.x, butcher.jet.y)
		var k := 1.0 - butcher.burn / butcher.BURN if butcher.burn > 0 else 0.0
		if butcher.burn > 0:
			var end := at(24, butcher.target)
			var dir_n: Vector2 = (end - p).normalized()
			var perp: Vector2 = Vector2(-dir_n.y, dir_n.x)
			var dash_u: float = clampf(k * 5.2, 0.0, 1.0)
			# 6 crisp, opaque dark-blood ball afterimages frozen in mid-air that fracture & drip downward.
			for g_i in 6:
				var gu: float = float(g_i + 1) / 6.0
				if gu > dash_u:
					continue
				var drop_y: float = k * k * (7.0 + float(g_i) * 1.4)
				var gp: Vector2 = p.lerp(end, gu) + Vector2(0.0, drop_y)
				var alpha: float = (0.58 + 0.36 * gu) * (1.0 - 0.28 * maxf(0.0, k - 0.30))
				var gr: float = lerpf(4.2, 6.2, gu)
				# Stretched horizontal blood-speed smear tail behind each frozen silhouette.
				var tail := PackedVector2Array([
					gp + perp * (gr * 0.72),
					gp - perp * (gr * 0.72),
					gp - dir_n * (14.0 + gu * 12.0),
				])
				stage.draw_colored_polygon(tail, Color(0.44, 0.01, 0.05, alpha * 0.78))
				# Heavy dark venous silhouette + deep arterial rim (no bright pink light!).
				stage.draw_circle(gp, gr + 1.2, Color(0.16, 0.0, 0.02, alpha))
				stage.draw_circle(gp, gr, Color(0.68, 0.02, 0.08, alpha))
				stage.draw_circle(gp + dir_n * 1.2, gr * 0.52, Color(0.24, 0.0, 0.03, alpha))
				# Dripping arterial blood threads hanging straight down from each frozen afterimage.
				var drip_len: float = 4.0 + k * 14.0 + fposmod(float(g_i) * 3.7, 5.0)
				stage.draw_line(gp + Vector2(0.0, gr * 0.6), gp + Vector2(0.0, gr + drip_len), Color(0.54, 0.01, 0.06, alpha * 0.85), 1.6)
				stage.draw_circle(gp + Vector2(0.0, gr + drip_len), 1.5, Color(0.72, 0.02, 0.08, alpha))
			# Suspended dark arterial clots & ragged blood whip suspended in the wake.
			for d_i in 20:
				var du: float = fposmod(float(d_i) * 0.049 + 0.02, 1.0)
				if du > dash_u:
					continue
				var spread: float = sin(float(d_i) * 19.3) * (4.0 + 9.0 * k)
				var dp: Vector2 = p.lerp(end, du) + perp * spread + Vector2(0.0, k * k * 12.0)
				stage.draw_circle(dp, 1.4 + fposmod(float(d_i) * 0.53, 2.0), Color(0.58, 0.01, 0.06, 0.88 * (1.0 - k * 0.25)))
			# Phantom blood bite slamming & dripping on the player's goal line the instant dash reaches the net.
			if dash_u >= 0.94:
				var impact_k: float = clampf((k - 0.18) * 3.0, 0.0, 1.0)
				stage.draw_circle(end, 6.5 + impact_k * 4.5, Color(0.28, 0.0, 0.03, 0.85))
				stage.draw_circle(end, 4.4, Color(0.78, 0.02, 0.09, 0.92))
				for claw in 5:
					var ang: float = -1.1 + float(claw) * 0.55
					var cdir: Vector2 = Vector2.from_angle(ang)
					stage.draw_line(end, end + cdir * (10.0 + impact_k * 12.0), Color(0.66, 0.01, 0.07, 0.90), 2.2)
				# Vertical blood streaks running down the player's net.
				for st_i in 3:
					var sx: float = end.x + float(st_i - 1) * 3.5
					stage.draw_line(Vector2(sx, end.y), Vector2(sx, end.y + 8.0 + k * 24.0), Color(0.52, 0.01, 0.05, 0.88), 1.8)
		# Coiled pressurized blood clot gripping the real ball at MiniMax's paddle right before eruption.
		stage.draw_circle(p, 7.0 + k * 5.0, Color(0.22, 0.0, 0.03, 0.94))
		stage.draw_circle(p, 4.8 + k * 2.4, Color(0.78, 0.02, 0.10, 0.98))
		stage.draw_circle(p, 2.2, Color(0.12, 0.0, 0.02, 1.0))
		for j in 8:
			var vdir := Vector2.from_angle(time * 7.0 + TAU * j / 8.0)
			var pull: float = 14.0 * (1.0 - k) + 5.0
			stage.draw_line(p + vdir * 4.0, p + vdir * (6.0 + pull), Color(0.62, 0.01, 0.07, 0.92), 1.8)

	# Phase 2a: Spontaneous violent arterial BLOOD ERUPTION tearing open the afterimage corridor & net!
	if jet_burst_age < 1.0:
		var bf: float = 1.0 - jet_burst_age
		var bdir: Vector2 = (jet_burst_to - jet_burst_from).normalized()
		var bperp: Vector2 = Vector2(-bdir.y, bdir.x)
		var wave_front: float = clampf(jet_burst_age * 4.8, 0.0, 1.0)
		# Explosive dark-crimson blowout ring at MiniMax's launch point.
		stage.draw_circle(jet_burst_from, 7.0 + jet_burst_age * 36.0, Color(0.58, 0.01, 0.06, bf * 0.85), false, 2.8 * bf)
		stage.draw_circle(jet_burst_from, 4.0 + jet_burst_age * 16.0, Color(0.20, 0.0, 0.02, bf * 0.72))
		# Jagged torn arterial blood-shards erupting backward-outward along the trajectory (no flat circles on sticks).
		for s_i in 22:
			var su: float = float(s_i) / 21.0
			if su > wave_front:
				continue
			var local_age: float = clampf((wave_front - su) * 1.5, 0.0, 1.0)
			var side_s: float = 1.0 if s_i % 2 == 0 else -1.0
			var h_val: float = fposmod(sin(float(s_i) * 17.3 + 2.1) * 43758.5, 1.0)
			var base_p: Vector2 = jet_burst_from.lerp(jet_burst_to, su)
			var reach_s: float = (8.0 + local_age * (16.0 + h_val * 24.0)) * side_s
			var tip: Vector2 = base_p + bperp * reach_s - bdir * (8.0 + h_val * 14.0) + Vector2(0.0, jet_burst_age * jet_burst_age * 14.0)
			var root_w: float = (2.6 + 2.2 * h_val) * bf
			var shard := PackedVector2Array([
				base_p + bdir * root_w,
				base_p - bdir * root_w,
				tip,
			])
			stage.draw_colored_polygon(shard, Color(0.54 + 0.24 * h_val, 0.01, 0.06, bf * 0.90))
			# Tiny scattered crimson droplets flying off each torn shard tip.
			stage.draw_circle(tip + (tip - base_p).normalized() * (3.0 + local_age * 6.0), 1.0 + h_val * 1.3, Color(0.72, 0.02, 0.08, bf * 0.85))
		# Giant blood jaws chewing into the player's goal net when the detonation wave slams the left wall.
		if wave_front >= 0.88:
			var net_bf: float = bf
			stage.draw_circle(jet_burst_to, 9.0 + jet_burst_age * 24.0, Color(0.68, 0.01, 0.07, net_bf * 0.88), false, 2.6 * net_bf)
			stage.draw_circle(jet_burst_to, 6.0 * net_bf + 2.5, Color(0.22, 0.0, 0.02, net_bf * 0.92))
			for fang in 7:
				var fang_ang: float = -1.35 + float(fang) * 0.45
				var fdir: Vector2 = Vector2.from_angle(fang_ang)
				var fperp: Vector2 = Vector2(-fdir.y, fdir.x)
				var flen: float = 14.0 + jet_burst_age * 26.0
				var spike := PackedVector2Array([
					jet_burst_to + fperp * (2.6 * net_bf),
					jet_burst_to - fperp * (2.6 * net_bf),
					jet_burst_to + fdir * flen,
				])
				stage.draw_colored_polygon(spike, Color(0.74, 0.02, 0.08, net_bf * 0.94))

	# Phase 2b: Ferocious live blood-comet jaws wrapped directly around the speeding jet ball as it devours the court.
	if butcher.jet_live != null:
		var bp: Vector2 = at(butcher.jet_live.x, butcher.jet_live.y)
		var bvel: Vector2 = Vector2(butcher.jet_live.vx, butcher.jet_live.vy).normalized()
		var bside: Vector2 = Vector2(-bvel.y, bvel.x)
		var wedge := PackedVector2Array([
			bp + bvel * 9.0,
			bp - bvel * 16.0 + bside * 10.5,
			bp - bvel * 34.0,
			bp - bvel * 16.0 - bside * 10.5,
		])
		stage.draw_colored_polygon(wedge, Color(0.20, 0.0, 0.02, 0.95))
		var inner_wedge := PackedVector2Array([
			bp + bvel * 7.0,
			bp - bvel * 12.0 + bside * 6.8,
			bp - bvel * 26.0,
			bp - bvel * 12.0 - bside * 6.8,
		])
		stage.draw_colored_polygon(inner_wedge, Color(0.82, 0.02, 0.10, 0.96))
		stage.draw_circle(bp, 4.4, Color(0.14, 0.0, 0.02, 1.0))
		stage.draw_circle(bp + bvel * 1.4, 2.4, Color(0.95, 0.12, 0.20, 1.0))
		for tr_i in 6:
			var tu: float = float(tr_i + 1) * 6.5
			var jitter_s: float = sin(time * 42.0 + float(tr_i) * 3.1) * (3.0 + float(tr_i) * 1.4)
			var tp: Vector2 = bp - bvel * tu + bside * jitter_s
			stage.draw_circle(tp, maxf(1.4, 4.2 - float(tr_i) * 0.45), Color(0.66, 0.01, 0.07, 0.90))
