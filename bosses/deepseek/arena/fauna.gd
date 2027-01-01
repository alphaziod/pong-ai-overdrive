extends Polygon2D

# The skull and jaw pivot separately. The spine propagates a swimming beat
# towards the tail, with more flex at the caudal fin than at the gills.
const SKIN = preload("fish.png")
const WIDTH := 212.0
const COLS := 24
const ROWS := 10
var joints := PackedVector2Array()
var bulb := Vector2.ZERO
var eye := Vector2.ZERO
var gape := 0.0
var sway := 0.0

func _init() -> void:
	texture = SKIN
	var scales := ShaderMaterial.new()
	scales.shader = preload("../shaders/scales.gdshader")
	material = scales
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var coords := PackedVector2Array()
	var faces := []
	for i in COLS+1:
		for j in ROWS+1:
			var v := Vector2(float(i)/COLS,float(j)/ROWS)
			coords.append(v*SKIN.get_size())
			joints.append((v-Vector2(.5,.5))*Vector2(WIDTH, WIDTH*.5))
			if i<COLS and j<ROWS:
				var k := i*(ROWS+1)+j
				faces.append(PackedInt32Array([k,k+ROWS+1,k+ROWS+2,k+1]))
	polygon = joints
	polygons = faces
	uv = coords

func swim(t: float, dt: float, excitement: float, target: float) -> void:
	position = Vector2(247+19*sin(.47*t),103+8*sin(.84*t))
	gape = lerpf(gape,excitement,1-exp(-dt*12))
	sway = lerpf(sway,clampf((target-146)/100,-1,1),1-exp(-dt*2))
	rotation = -.064*sway+.021*sin(t*1.7)
	var spine := Vector2(-WIDTH*.5,0)
	var beat := 2.85*t
	for i in COLS+1:
		var u := float(i)/COLS
		var strain := smoothstep(.34,1,u)
		var heading := strain*(.52*sin(beat-6*u)+.18*sway)
		var axis := Vector2.from_angle(heading)
		for j in ROWS+1:
			var h := float(j)/ROWS-.5
			var local := Vector2(0,h*WIDTH*.5)
			if u<.19 and h>.09:
				local = (local-Vector2(36-u*WIDTH,8)).rotated(-.19*gape-.065*sin(t*2.7)) + Vector2(36-u*WIDTH,8)
			if u>.18 and u<.55 and absf(h)>.22:
				local.x += sin(beat-4*u)*5*(absf(h)-.22)*3
			joints[i*(ROWS+1)+j] = spine + local.rotated(heading)
		spine += axis*(WIDTH/COLS)
	polygon = joints
	bulb=transform*Vector2(-112+5*sin(1.7*t),-26+5*cos(1.3*t))
	eye=transform*Vector2(-81.4,-4.6)
	modulate=Color(.74,.87,1,.92)

func light_organ(stage: Node2D, t: float, intensity: float) -> void:
	var start := transform*Vector2(-60,-22)
	var a := start+Vector2(-12,-44+sin(t)*5)
	var b := bulb+Vector2(2,-32)
	var prev := start
	for j in range(1,21):
		var next := start.bezier_interpolate(a,b,bulb,j/20.)
		stage.draw_line(prev,next,Color("08283c"),2.6)
		stage.draw_line(prev,next,Color("60c5ce"),.75)
		prev=next
	stage.draw_circle(bulb,5.1,Color("092638"))
	stage.draw_circle(bulb,3.8,Color(.11,.78,1)*intensity)
	stage.draw_circle(bulb+Vector2(-.5,-.4),2.1,Color(.56,1.7,1.9)*intensity)
	stage.draw_circle(eye,1.25,Color(.18,1.6,1.8))

func jellyfish(stage: Node2D, t: float) -> void:
	const SCHOOL := [Vector3(76,84,.72),Vector3(93,99,.43),Vector3(65,111,.38),Vector3(353,45,.62),Vector3(370,56,.32)]
	for i in SCHOOL.size():
		var origin: Vector3 = SCHOOL[i]
		var phase := t*(.68+origin.z*.42)+i*1.78
		var drift := Vector2(sin(t*.4+i)*7,9*cos(phase*.66)+1.4*sin(phase*TAU))
		var pos := Vector2(origin.x,origin.y)+drift
		var size := Vector2(32,44)*origin.z
		var src := Rect2((floori(phase*8)%8)*32,0,32,44)
		stage.draw_texture_rect_region(preload("pelagia.png"),Rect2(pos-size*.5,size),src,Color(.74,.97,1.3,origin.z*.87))
