extends "res://core/reworks/arena.gd"

const Fauna = preload("fauna.gd")
var sea := preload("../deepseek.gd").new()
var fish := Vector2.ZERO
var extension := 0.0

func _init() -> void:
	rules = sea

func _ready() -> void:
	setup(preload("../shaders/trench.gdshader"), true)

func animate(_f: OverdriveFight, dt: float) -> void:
	fish = Vector2(238 + sin(time * 0.55)*23, 85 + cos(time * 0.87)*11)
	lamp.position = fish + Vector2(-47 - 4*sin(time*1.1), -17 + 5*sin(time*1.37))
	lamp.energy = (1.0-sea.dark)*1.42
	ambient.color = Color("99accc").lerp(Color("122238"), sea.dark)
	surface.set_shader_parameter("lure", lamp.position)
	extension = move_toward(extension, 1 if sea.active and sea.attack=="flipper" and (sea.turn == 0 or sea.flash>0) else 0, dt * 5)
	var pressure := 0.0
	if not sea.compressed.is_empty():
		var b: PongBall = sea.compressed[0].ball
		lens.set_shader_parameter("pinch", at(b.x,b.y))
		pressure = 1.0 - sea.compressed[0].left / sea.DELAY
	lens.set_shader_parameter("pressure", pressure)

func paint() -> void:
	Fauna.scenery(stage, time)
	Fauna.fish(stage, fish, lamp.position, time)
	if extension > 0:
		_tentacle()
	for hold in sea.compressed:
		var b: PongBall = hold.ball
		var k: float = hold.left / sea.DELAY
		var p := at(b.x,b.y)
		stage.draw_circle(p,4.0+16*k,Color("45b9e8"),false,1)
		stage.draw_circle(p,2+3*k,Color(1.2,2,2))
		for j in 24:
			var q := p+Vector2.from_angle(j*2.4+time*5)*(4+j*0.88*k)
			stage.draw_circle(q,0.6+(j%3)*0.46,Color("6addee"),false,0.7)

func _tentacle() -> void:
	var base := Vector2(370,100 + sea.arm*110)
	var tip := base.lerp(at(sea.tip.x,sea.tip.y),smoothstep(0,1,extension))
	var prev := base
	var suckers: Array[Vector3] = []
	var hot := sea.flash / 0.14
	for i in 39:
		var k := (i+1)/39.0
		var p := base.lerp(tip,k)
		p.x += sin(k*TAU - 0.4 + sin(time*4)*0.35)*sin(k*PI)*29*extension
		var w := lerpf(14,5,k)
		var normal := (p-prev).normalized().orthogonal()
		stage.draw_line(prev,p,Color("071529"),w*2+2)
		stage.draw_circle(p,w,Color("235479").lerp(Color("2dcce2"),hot))
		stage.draw_line(prev-normal*w*.75,p-normal*w*.75,Color("48adb9"),1.6)
		if i%3==0:
			var c := p+normal*w*.55
			suckers.append(Vector3(c.x,c.y,w))
		prev = p
	for dot in suckers:
		stage.draw_circle(Vector2(dot.x,dot.y),dot.z*.26,Color("79b7ca"))
		stage.draw_circle(Vector2(dot.x,dot.y),dot.z*.14,Color("17416a"))
	stage.draw_circle(tip,6,Color(0.2+hot,1+hot,1.3+hot))
	if hot>0:
		stage.draw_arc(tip,8+20*(1-hot),1.8,4.5,20,Color(0.21,1.6,2,hot),2)
