extends "res://core/reworks/arena.gd"

const Fauna = preload("fauna.gd")
const Arm = preload("arm.gd")
const HYDRO_VENT_TEX := preload("hydro_vent.png")
const DEPTH_GAUGE_TEX := preload("depth_gauge.png")

# Single-variable configurable layout parameters for the Abyss trench props.
const VENT_XS_PX: Array[float] = [112.0, 232.0, 344.0]
const VENT_W_PX: float = 28.0
const VENT_H_PX: float = 22.0
const SONAR_CENTER_PX := Vector2(426.0, 100.0)
const SONAR_SIZE_PX: float = 24.0
const MAX_VENT_BUBBLES: int = 30

var sea := preload("../deepseek.gd").new()
var fish := Fauna.new()
var water := preload("current.gd").new()
var arms := [Arm.new(-1), Arm.new(1)]
var pressure := preload("pressure.gd").new()
var vent_bubbles: Array[Dictionary] = []
var rage_level := 0.0
var tracked_ball_norm := Vector2.ZERO

func _init() -> void:
	rules = sea

func _ready() -> void:
	setup(preload("../shaders/trench.gdshader"), true, preload("../shaders/immersion.gdshader"))
	# Wide profuse lantern radius so PointLight2D illuminates nearby reef/fish vividly and fades gently outward.
	lamp.texture_scale = 1.95
	surface.set_shader_parameter("canyon", preload("trench.png"))
	add_child(fish)
	move_child(fish, stage.get_index())
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(water)

func _spawn_vent_bubble(vx: float, boost: float = 1.0) -> void:
	if vent_bubbles.size() >= MAX_VENT_BUBBLES:
		vent_bubbles.pop_front()
	var h: float = fposmod(sin(vx * 7.9 + time * 29.1) * 43758.5, 1.0)
	vent_bubbles.append({
		"p": Vector2(vx + (h - 0.5) * 8.0, 182.0),
		"vy": -(22.0 + 28.0 * h) * boost,
		"r": 1.1 + 1.8 * h,
		"age": 0.0,
		"life": 1.1 + 0.8 * h,
	})

func event(kind: String, data: Dictionary) -> void:
	if kind == "spell" and data.get("cue") == "burst":
		var p := at(data.x, data.y)
		var axis := Vector2(data.velocity.x * PongArenaRenderer.WIDE, data.velocity.y).normalized()
		pressure.launch(p, axis)
		water.jet(p, axis)
		return
	super.event(kind, data)

func react(kind: String, p: Vector2, heavy: bool) -> void:
	water.spray(p, 42 if heavy else (18 if kind == "spell" else 9))
	if heavy:
		for vx in VENT_XS_PX:
			_spawn_vent_bubble(vx, 1.6)

func animate(f: OverdriveFight, dt: float) -> void:
	var target := f.balls[0].y if not f.balls.is_empty() else f.them
	fish.swim(time, dt, maxf(power, sea.dark), target)
	pressure.step(self, dt)
	water.step(f, dt, time)
	rage_level = move_toward(rage_level, 1.0 if f.rage else 0.0, dt * 2.2)
	var emit_period: float = 0.07 if sea.pressure_level > 0.2 else (0.14 if f.rage else 0.28)
	if not reduced and fposmod(time, emit_period) < dt:
		var vx: float = VENT_XS_PX[int(floor(time * (9.0 if sea.pressure_level > 0.2 else 4.3))) % VENT_XS_PX.size()]
		_spawn_vent_bubble(vx, 1.8 if sea.pressure_level > 0.2 else (1.3 if f.rage else 1.0))
	for i in range(vent_bubbles.size() - 1, -1, -1):
		var b_ent: Dictionary = vent_bubbles[i]
		b_ent.age += dt
		if b_ent.age >= b_ent.life:
			vent_bubbles.remove_at(i)
		else:
			b_ent.p.y += b_ent.vy * dt
			b_ent.p.x += sin(time * 4.5 + b_ent.p.y * 0.12) * 8.0 * dt
	lens.set_shader_parameter("motion", 0.0 if reduced else 1.0)
	lamp.position = fish.bulb
	lamp.energy = (1.0 - sea.dark) * (1.42 + 0.12 * sin(time * 2.7))
	var ball := Vector2(-500, -500)
	if not f.balls.is_empty() and f.hold <= 0:
		ball = at(f.balls[0].x, f.balls[0].y)
		tracked_ball_norm = Vector2(clampf((ball.x - 228.0) / 200.0, -0.8, 0.8), clampf((ball.y - 100.0) / 96.0, -0.8, 0.8))
	elif not sea.compressed.is_empty():
		var held: PongBall = sea.compressed[0].ball
		ball = at(held.x, held.y)
		tracked_ball_norm = Vector2(clampf((ball.x - 228.0) / 200.0, -0.8, 0.8), clampf((ball.y - 100.0) / 96.0, -0.8, 0.8))
	surface.set_shader_parameter("ball", ball)
	surface.set_shader_parameter("dark", sea.dark)
	surface.set_shader_parameter("rage", rage_level)
	surface.set_shader_parameter("high_pressure", sea.pressure_level)
	ambient.color = Color("9cb6d6").lerp(Color("122238"), sea.dark)
	surface.set_shader_parameter("lure", lamp.position)
	surface.set_shader_parameter("motion", 0.0 if reduced else 1.0)
	surface.set_shader_parameter("warning", 1.0 if f.soon > 0 else 0.0)
	var armed := sea.active and sea.attack == "flipper" and (sea.turn < sea.strokes or sea.flash > 0)
	for arm in arms:
		var tracking: bool = armed and arm.side == sea.arm
		arm.step(dt, armed, tracking, at(sea.tip.x, sea.tip.y), sea.flash / sea.SNAP_SEC)

func _draw_kelp_margins() -> void:
	# Foreground parallax kelp silhouettes kept strictly in the outer 16 px margins (zero playfield clutter).
	var col := Color(0.03, 0.14, 0.22, 0.72 * (1.0 - sea.dark * 0.45))
	var tip_col := Color(0.18, 0.82, 0.96, 0.36 + 0.25 * sea.dark)
	for side_x in [6.0, 14.0, 442.0, 450.0]:
		var pts := PackedVector2Array()
		for seg in 8:
			var k: float = float(seg) / 7.0
			var sway: float = sin(time * 1.9 + side_x * 0.17 + k * 3.1) * (3.5 * k) * (0.0 if reduced else 1.0)
			pts.append(Vector2(side_x + sway, 200.0 - k * 54.0))
		stage.draw_polyline(pts, col, 2.8, true)
		stage.draw_circle(pts[-1], 1.4, tip_col)

func paint() -> void:
	# Seabed hydrothermal chimneys + rising translucent thermal bubble columns.
	for vx in VENT_XS_PX:
		stage.draw_texture_rect(HYDRO_VENT_TEX, Rect2(vx - VENT_W_PX * 0.5, 200.0 - VENT_H_PX, VENT_W_PX, VENT_H_PX), false)
		var mouth_a: float = 0.14 + 0.12 * sin(time * 3.2 + vx) + 0.14 * rage_level
		stage.draw_circle(Vector2(vx, 183.0), 2.8 + rage_level * 1.1, Color(0.28, 0.94, 1.0, mouth_a))
	for b_ent in vent_bubbles:
		var u: float = b_ent.age / b_ent.life
		var a: float = (1.0 - u) * (0.48 + 0.25 * sea.dark)
		stage.draw_circle(b_ent.p, b_ent.r, Color(0.55, 0.95, 1.0, a), false, 0.85)

	# Diegetic abyssal sonar dial on the right margin with rotating sweep & live ball ping.
	# Spins faster & flares cyan during High Pressure warning/active so the environment telegraphs it logically.
	var s_rect := Rect2(SONAR_CENTER_PX - Vector2.ONE * (SONAR_SIZE_PX * 0.5), Vector2.ONE * SONAR_SIZE_PX)
	stage.draw_texture_rect(DEPTH_GAUGE_TEX, s_rect, false)
	var sweep_ang: float = time * (9.0 if sea.pressure_level > 0.2 else (4.2 if rage_level > 0.5 else 2.2))
	stage.draw_line(SONAR_CENTER_PX, SONAR_CENTER_PX + Vector2.from_angle(sweep_ang) * 8.0, Color(0.32, 0.96, 1.0, 0.85), 1.1)
	stage.draw_circle(SONAR_CENTER_PX + tracked_ball_norm * 7.5, 1.5, Color(0.85, 1.0, 1.0, 0.9))
	if sea.pressure_level > 0.08:
		# Underwater pressure-bar gauge ring pulsing around the sonar dial + collapsing depth ticks on side walls.
		var ring_r: float = 13.0 + 3.0 * sin(time * 12.0)
		stage.draw_circle(SONAR_CENTER_PX, ring_r, Color(0.22, 0.92, 1.0, 0.55 * sea.pressure_level), false, 1.2)
		for side_x in [18.0, 438.0]:
			var dir_x: float = 1.0 if side_x < 228.0 else -1.0
			for ti in 5:
				var ty: float = 34.0 + float(ti) * 33.0
				var shift: float = 4.0 * sea.pressure_level * (0.6 + 0.4 * sin(time * 10.0 + float(ti)))
				stage.draw_line(Vector2(side_x, ty), Vector2(side_x + dir_x * (4.0 + shift), ty), Color(0.28, 0.94, 1.0, 0.52 * sea.pressure_level), 1.2)

	# Underwater cavitation afterimages (like MiniMax's blood dash, underwater!) during High Pressure compression.
	for hold in sea.compressed:
		var hb: PongBall = hold.ball
		var hp := at(hb.x, hb.y)
		var hk: float = clampf(1.0 - float(hold.left) / sea.DELAY, 0.0, 1.0)
		var dir := Vector2(hb.vx * PongArenaRenderer.WIDE, hb.vy).normalized()
		var dash_u: float = clampf(hk * 3.6, 0.0, 1.0)
		for gi in 5:
			var gu: float = float(gi + 1) / 5.0
			if gu > dash_u:
				continue
			var gp: Vector2 = hp + dir * (gu * 165.0)
			var ga: float = (0.14 + 0.24 * gu) * (1.0 - hk * 0.25)
			stage.draw_circle(gp, lerpf(3.2, 4.8, gu), Color(0.25, 0.92, 1.0, ga), false, 1.2)
			stage.draw_circle(gp, lerpf(1.8, 2.8, gu), Color(0.80, 0.98, 1.0, ga * 0.7))

	fish.jellyfish(stage, time)
	fish.light_organ(stage, time, 1.0 - sea.dark)
	for arm in arms:
		arm.draw(stage, time)
	water.wake(stage, time)
	_draw_kelp_margins()
