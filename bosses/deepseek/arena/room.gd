extends "res://core/reworks/arena.gd"

const Fauna = preload("fauna.gd")
var sea := preload("../deepseek.gd").new()
var fish := Fauna.new()
var water := preload("current.gd").new()
var extension := 0.0

func _init() -> void:
	rules = sea

func _ready() -> void:
	setup(preload("../shaders/trench.gdshader"), true)

	surface.set_shader_parameter("canyon", preload("trench.png"))
	add_child(fish)
	move_child(fish,stage.get_index())
	stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage.add_child(water)

func react(kind: String, p: Vector2, heavy: bool) -> void:
	water.spray(p,42 if heavy else (18 if kind == "spell" else 9))

func animate(f: OverdriveFight, dt: float) -> void:
	var target := f.balls[0].y if not f.balls.is_empty() else f.them
	fish.swim(time,dt,maxf(power,sea.dark),target)
	water.step(f,dt,time)
	lamp.position = fish.bulb
	lamp.energy = (1.0-sea.dark)*(1.26+.1*sin(time*2.7))
	var ball := Vector2(-500,-500)
	if not f.balls.is_empty() and f.hold<=0:
		ball = at(f.balls[0].x,f.balls[0].y)
	elif not sea.compressed.is_empty():
		var held: PongBall = sea.compressed[0].ball
		ball = at(held.x,held.y)
	surface.set_shader_parameter("ball",ball)
	ambient.color = Color("c2d4eb").lerp(Color("122238"), sea.dark)
	surface.set_shader_parameter("lure", lamp.position)
	surface.set_shader_parameter("motion",0.0 if reduced else 1.0)
	surface.set_shader_parameter("warning",1.0 if f.soon > 0 else 0.0)
	extension = move_toward(extension, 1 if sea.active and sea.attack=="flipper" and (sea.turn == 0 or sea.flash>0) else 0, dt * 5)
	var pressure := 0.0
	if not sea.compressed.is_empty():
		var b: PongBall = sea.compressed[0].ball
		lens.set_shader_parameter("pinch", at(b.x,b.y))
		pressure = 1.0 - sea.compressed[0].left / sea.DELAY
	lens.set_shader_parameter("pressure", pressure)

func paint() -> void:
	fish.jellyfish(stage,time)
	fish.light_organ(stage,time,1.0-sea.dark)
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
	var base := Vector2(370,100 + sea.arm*118)
	var tip := base.lerp(at(sea.tip.x,sea.tip.y),smoothstep(0,1,extension))
	var hot := sea.flash / 0.14
	if tip.distance_to(base) < 1.0:
		return
	var curve := PackedVector2Array()
	for i in 49:
		var k := i/48.0
		var p := base.lerp(tip,k)
		p += (tip-base).normalized().orthogonal()*sin(k*TAU - 0.4 + sin(time*4)*0.35)*sin(k*PI)*minf(29,base.distance_to(tip)*0.18)
		curve.append(p)
	var ridges: Array[PackedVector2Array] = []
	for i in 7:
		ridges.append(PackedVector2Array())
	for i in curve.size():
		var normal := (tip-base).normalized().orthogonal()
		var width := lerpf(15,4.6,i/48.0)
		for j in 7:
			ridges[j].append(curve[i]+normal*(j-3)*width/3.0)
	var colors := [Color("07152e"),Color("18407b"),Color("3889b0"),Color("143a68"),Color("362d68"),Color("79528b")]
	for j in 6:
		var strip := ridges[j].duplicate()
		var other := ridges[j+1].duplicate()
		other.reverse()
		strip.append_array(other)
		stage.draw_colored_polygon(strip,colors[j].lerp(Color("23dfff"),hot*0.52))
	stage.draw_polyline(ridges[1],Color("79dcff"),0.65,true)
	for i in range(2,48,3):
		var r := lerpf(3.4,1.15,i/48.0)
		var c := ridges[5][i]
		stage.draw_circle(c,r,Color("221637"))
		stage.draw_arc(c,r*.78,0,TAU,12,Color("f6aeed"),r*.36,true)
		stage.draw_circle(ridges[2][i],r*.25,Color(0.1,1.1,1.5))
	stage.draw_circle(tip,4.8,Color(0.2+hot,1+hot,1.3+hot))
	if hot>0:
		stage.draw_arc(tip,8+20*(1-hot),1.8,4.5,20,Color(0.21,1.6,2,hot),2)
