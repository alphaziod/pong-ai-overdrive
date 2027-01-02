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
		# Sudden arterial blood-detonation wake right when the real ball erupts along the afterimage path.
		jet_burst_age = 0.0
		jet_burst_from = p
		jet_burst_to = at(24.0, butcher.target)
	if kind != "paddle" or heavy:
		if stains.size() >= 24:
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
	jet_burst_age = minf(1.0, jet_burst_age + dt * 3.4)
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
	surface.set_shader_parameter("rage", rage_level)
	surface.set_shader_parameter("alarm", alarm_level)
	if butcher.jet != null and butcher.burn > 0.0:
		surface.set_shader_parameter("nozzle", at(butcher.jet.x, butcher.jet.y))
		surface.set_shader_parameter("target", at(24, butcher.target))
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
		# Pure blood flash-step afterimage (ZERO laser beam, ZERO fire/orange):
		# First ~90ms a phantom blood-ball dashes instantly to the goal line, leaving suspended
		# crimson ghost-balls + arterial droplets, then the real ball bursts violently behind it.
		var p := at(butcher.jet.x, butcher.jet.y)
		var k := 1.0 - butcher.burn / butcher.BURN if butcher.burn > 0 else 0.0
		if butcher.burn > 0:
			var end := at(24, butcher.target)
			var dash_u: float = clampf(k * 4.2, 0.0, 1.0)
			# 7 translucent crimson ghost-ball afterimages suspended along the light-speed dash.
			for g_i in 7:
				var gu: float = float(g_i + 1) / 7.0
				if gu > dash_u:
					continue
				var gp: Vector2 = p.lerp(end, gu)
				var ghost_fade: float = (0.16 + 0.34 * gu) * (1.0 - 0.35 * maxf(0.0, k - 0.25))
				var gr: float = lerpf(3.4, 5.2, gu)
				stage.draw_circle(gp, gr + 1.5, Color(0.42, 0.01, 0.04, ghost_fade * 0.65))
				stage.draw_circle(gp, gr, Color(0.86, 0.04, 0.12, ghost_fade))
				stage.draw_circle(gp - Vector2(1.0, 1.0), gr * 0.38, Color(1.0, 0.72, 0.78, ghost_fade * 0.75))
			# Suspended arterial blood mist & droplets curling off the phantom wake.
			for d_i in 18:
				var du: float = fposmod(float(d_i) * 0.058 + 0.03, 1.0)
				if du > dash_u:
					continue
				var spread: float = sin(float(d_i) * 19.3) * (3.0 + 7.0 * k)
				var dp: Vector2 = p.lerp(end, du) + Vector2(cos(float(d_i) * 7.1) * 3.0, spread + k * 4.0)
				stage.draw_circle(dp, 1.0 + fposmod(float(d_i) * 0.37, 1.4), Color(0.76, 0.02, 0.08, 0.68 * (1.0 - k * 0.3)))
			# Phantom impact ripple shivering on the player's goal line before the real ball arrives.
			if dash_u >= 0.96:
				var pulse_r: float = 5.0 + 5.0 * sin(time * 24.0) * 0.5 + 3.0 * k
				stage.draw_circle(end, pulse_r, Color(0.95, 0.06, 0.16, 0.72), false, 1.2)
				stage.draw_circle(end, 3.2, Color(0.55, 0.01, 0.06, 0.55))
		# Pressurized blood core swelling right before eruption from MiniMax's paddle.
		stage.draw_circle(p, 5.2 + k * 4.0, Color("8f0218"))
		stage.draw_circle(p, 3.4 + k * 1.4, Color("e60b2c"))
		stage.draw_circle(p, 2.0, Color("ffd6de"))
		stage.draw_circle(p, 8.0 + k * 6.5, Color(0.88, 0.03, 0.12, 0.58 * (1.0 - k * 0.35)), false, 1.1)
		for j in 8:
			var dir := Vector2.from_angle(time * 4.0 + TAU * j / 8.0)
			var pull: float = 12.0 * (1.0 - k) + 4.0
			stage.draw_line(p + dir * (4.0 + pull * 0.3), p + dir * (6.0 + pull), Color("b80622"), 1.1)
	if jet_burst_age < 1.0:
		# Sudden violent pressurized blood burst along the corridor right as the real ball shoots.
		var bf: float = 1.0 - jet_burst_age
		stage.draw_circle(jet_burst_from, 6.0 + jet_burst_age * 28.0, Color(0.92, 0.04, 0.14, bf * 0.75), false, 2.0)
		for s_i in 10:
			var su: float = float(s_i) / 9.0
			var sp: Vector2 = jet_burst_from.lerp(jet_burst_to, su) + Vector2(0.0, sin(float(s_i) * 11.7) * (5.0 + jet_burst_age * 10.0))
			stage.draw_circle(sp, (2.2 + 2.0 * bf) * (1.0 - su * 0.3), Color(0.74, 0.02, 0.08, bf * 0.65))
