extends "res://core/reworks/arena.gd"

const Machinery = preload("machinery.gd")
var works := Machinery.new()
var stains: Array[Vector3] = []
var wall := 0.0
var butcher := preload("../minimax.gd").new()

func _init() -> void:
	rules = butcher

func _ready() -> void:
	setup(preload("../shaders/tiles.gdshader"), false)
	surface.set_shader_parameter("factory",preload("factory.png"))
	surface.set_shader_parameter("iron",preload("iron_normal.png"))
	surface.set_shader_parameter("orm",preload("iron_orm.png"))

func react(kind: String, p: Vector2, heavy: bool) -> void:
	if heavy:
		works.strike(p.x)
	if kind != "paddle" or heavy:
		if stains.size() >= 24:
			stains.pop_front()
		stains.append(Vector3(p.x,p.y,16 if heavy else 7))

func animate(f: OverdriveFight, dt: float) -> void:
	works.step(dt, time)
	wall = move_toward(wall, 1 if butcher.active and butcher.attack == "mur" else 0, dt * 10)
	surface.set_shader_parameter("wall", wall)
	surface.set_shader_parameter("burn", butcher.burn/butcher.BURN)
	if butcher.jet != null and butcher.burn>0:
		surface.set_shader_parameter("nozzle",at(butcher.jet.x,butcher.jet.y))
		surface.set_shader_parameter("target",at(24,butcher.target))
	for i in 2:
		var p := Vector2(-200,-200)
		if i < f.balls.size():
			var b := f.balls[i]
			p = at(b.x, b.y)
		surface.set_shader_parameter("ball" if i == 0 else "second", p)
	lamp.position = Vector2(220 + 160 * sin(time * 0.55), 30)
	lamp.energy = 0.86
	if power > 0.1:
		lamp.position = impact
		lamp.color = Color("ff3344")
		lamp.energy = 2.4 * power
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
	if butcher.active and butcher.attack == "coupe":
		var head := at(butcher.saw_at.x, butcher.saw_at.y) if butcher.reach > 0 else works.paddle
		works.saw(stage, head, time, minf(1, butcher.age * 6))
	if butcher.jet != null:
		var p := at(butcher.jet.x, butcher.jet.y)
		var k := 1.0 - butcher.burn / butcher.BURN if butcher.burn > 0 else 0.0
		if butcher.burn > 0:
			var end := at(24, butcher.target)
			stage.draw_line(p, end, Color("500419"), 4)
			stage.draw_line(p, end, Color("ff1226"), 2)
			stage.draw_line(p, p.lerp(end,k), Color(2,0.64,0.48), 0.9)
			for i in 22:
				var u := fposmod(time * 3.2 + i * 0.137, 1)
				var drop := p.lerp(end,u) + Vector2(0,sin(i*13.7) * (1+4*u))
				stage.draw_line(drop, drop+Vector2(3,0), Color("ee2438"), 0.7)
			stage.draw_circle(end, 4, Color("ff505c"), false, 1)
		stage.draw_circle(p, 5 + k*3, Color("da0128"))
		stage.draw_circle(p, 3.5, Color(2,0.74,0.58))
		for j in 9:
			var dir := Vector2.from_angle(time*3 + TAU*j/9)
			stage.draw_line(p+dir*(8+3*k), p+dir*(11+7*maxf(0,butcher.charge)*5), Color("ff5353"), 1)
