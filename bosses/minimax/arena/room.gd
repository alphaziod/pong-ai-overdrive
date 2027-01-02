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

	# Overhead rotating warning beacons (spin up during attacks & continuously in Phase 2 Rage).
	var beacon_glow: float = maxf(rage_level * 0.75, alarm_level)
	for bx in BEACON_XS_PX:
		stage.draw_texture_rect(BEACON_TEX, Rect2(bx - 10.0, 2.0, 20.0, 20.0), false)
		if beacon_glow > 0.05:
			var sweep: float = sin(time * (11.0 if rage_level > 0.5 else 7.0) + bx * 0.03)
			var cone_a: float = (0.14 + 0.16 * absf(sweep)) * beacon_glow
			var tip := Vector2(bx, 11.0)
			var cone := PackedVector2Array([tip, Vector2(bx + sweep * 64.0 - 24.0, 92.0), Vector2(bx + sweep * 64.0 + 24.0, 92.0)])
			stage.draw_colored_polygon(cone, Color(1.0, 0.14, 0.24, cone_a))
			stage.draw_circle(tip, 3.2 + 1.5 * absf(sweep), Color(2.0, 0.35, 0.42, 0.7 * beacon_glow))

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
		var p := at(butcher.jet.x, butcher.jet.y)
		var k := 1.0 - butcher.burn / butcher.BURN if butcher.burn > 0 else 0.0
		if butcher.burn > 0:
			var end := at(24, butcher.target)
			stage.draw_line(p, end, Color("500419"), 4.6)
			stage.draw_line(p, end, Color("ff1226"), 2.2)
			stage.draw_line(p, p.lerp(end, k), Color(2, 0.68, 0.52), 1.1)
			for i in 22:
				var u := fposmod(time * 3.2 + i * 0.137, 1)
				var drop := p.lerp(end, u) + Vector2(0, sin(i * 13.7) * (1 + 4 * u))
				stage.draw_line(drop, drop + Vector2(3.5, 0), Color("ee2438"), 0.8)
			# Diegetic rotating lock-on reticle on the player wall.
			var lock_r: float = 5.5 + (1.0 - k) * 4.5
			stage.draw_circle(end, lock_r, Color("ff505c"), false, 1.1)
			for c_i in 4:
				var ca: float = time * 4.5 + float(c_i) * PI * 0.5
				stage.draw_line(end + Vector2.from_angle(ca) * (lock_r - 2.0), end + Vector2.from_angle(ca) * (lock_r + 3.0), Color("ffd2d8"), 1.0)
		# Muzzle pressure shock-ring + core charge.
		stage.draw_circle(p, 5.5 + k * 3.5, Color("da0128"))
		stage.draw_circle(p, 3.6, Color(2, 0.74, 0.58))
		stage.draw_circle(p, 9.0 + k * 6.0, Color(1.0, 0.25, 0.35, 0.55 * (1.0 - k * 0.5)), false, 1.0)
		for j in 9:
			var dir := Vector2.from_angle(time * 3 + TAU * j / 9)
			stage.draw_line(p + dir * (8 + 3 * k), p + dir * (11 + 7 * maxf(0, butcher.charge) * 5), Color("ff5353"), 1)
