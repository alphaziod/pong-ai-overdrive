extends RefCounted

var side: float
var base: Vector2
var end: Vector2
var extension := 0.0
var intensity := 0.0
var hot := 0.0

func _init(direction: float) -> void:
	side = direction
	base = Vector2(370,100+side*118)
	end = base

func step(dt: float, armed: bool, tracking: bool, target: Vector2, snap: float) -> void:
	extension = move_toward(extension,1 if armed else 0,dt*6)
	intensity = move_toward(intensity,1 if tracking else 0,dt*9)
	hot = snap if tracking else 0.0
	var folded := Vector2(351,100+side*65)
	end = target if tracking else end.lerp(folded,1-exp(-dt*13))

func draw(stage: Node2D,time: float) -> void:
	var tip := base.lerp(end,smoothstep(0,1,extension))
	if tip.distance_to(base)<1.0:
		return
	var curve := PackedVector2Array()
	for i in 49:
		var k := i/48.0
		var p := base.lerp(tip,k)
		p += (tip-base).normalized().orthogonal()*sin(k*TAU - 0.4 + sin(time*4)*0.35)*sin(k*PI)*minf(29,base.distance_to(tip)*0.18)
		curve.append(p)
	var normal := (tip-base).normalized().orthogonal()
	var ridges: Array[PackedVector2Array] = []
	for i in 7:
		ridges.append(PackedVector2Array())
	for i in curve.size():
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
	stage.draw_circle(tip,4.8,Color("3d75a7").lerp(Color(.2+hot,1+hot,1.3+hot),intensity))
	if hot>0:
		stage.draw_arc(tip,8+20*(1-hot),1.8,4.5,20,Color(0.21,1.6,2,hot),2)
