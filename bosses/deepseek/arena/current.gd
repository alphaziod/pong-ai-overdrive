extends MultiMeshInstance2D

const MAX := 720
var trails: Array[PackedVector2Array] = []
var boiling := 0.0
var state := PackedVector4Array()
var air := PackedVector2Array()
var slot := 0
var last := Vector2(146,146)
var rng := RandomNumberGenerator.new()
var gap := 0.0

func _init() -> void:
	rng.seed=417
	var quad := QuadMesh.new()
	quad.size=Vector2.ONE
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_2D
	multimesh.use_colors=true
	multimesh.mesh=quad
	multimesh.instance_count=MAX
	multimesh.visible_instance_count=0
	var mat := ShaderMaterial.new()
	mat.shader=preload("../shaders/bubbles.gdshader")
	material=mat
	state.resize(MAX)
	air.resize(MAX)
	for i in 116:
		emit(Vector2(rng.randf_range(0,456),rng.randf_range(0,205)),Vector2.ZERO,3.8,8)

func emit(p: Vector2, v: Vector2, size: float, life: float) -> void:
	state[slot]=Vector4(p.x,p.y,v.x,v.y)
	air[slot]=Vector2(size*rng.randf_range(.42,1.48),life)
	slot=(slot+1)%MAX

func spray(p: Vector2, count: int) -> void:
	for i in count:
		var v := Vector2.from_angle(rng.randf_range(-1.36,1.36))*rng.randf_range(23,232)
		if p.x>228: v.x*=-1
		emit(p,v,rng.randf_range(1.1,4.6),rng.randf_range(.26,.85))

func step(f: OverdriveFight, dt: float, t: float) -> void:
	if dt<=0: return
	trails.clear()
	for b in f.balls:
		if b.trail.is_empty() or f.hold>0: continue
		var path := PackedVector2Array([Vector2(PongArenaRenderer.wide_x(b.x)+28,b.y-46)])
		for point in b.trail:
			path.append(Vector2(PongArenaRenderer.wide_x(point.x)+28,point.y-46))
		trails.append(path)
	var y := Vector2(f.me,f.them)
	for i in 2:
		var n := mini(12,int(absf(last[i]-y[i])/2))
		for j in n:
			var side := 1 if i==0 else -1
			var p := Vector2(228-side*211,lerpf(last[i],y[i],rng.randf())-46)
			emit(p,Vector2(side*rng.randf_range(8,38),rng.randf_range(-22,12)),2.35,.55)
	last=y
	gap-=dt
	if gap<=0:
		gap=.012
		for b in f.balls:
			if f.hold>0: break
			var p := Vector2(PongArenaRenderer.wide_x(b.x)+28,b.y-46)
			for i in 2:
				emit(p+Vector2(0,rng.randf_range(-5,5)),Vector2(-b.vx*.085,rng.randf_range(-18,20)),3.6,.52)
		if rng.randf()<.33:
			emit(Vector2(rng.randf_range(0,456),201),Vector2.ZERO,rng.randf_range(1.7,6.6),10)
	var count := 0
	for i in MAX:
		if air[i].y<=0: continue
		var p := state[i]
		var d := air[i].x
		p.z*=exp(-dt*3)
		p.w=lerpf(p.w,-12-6*d,1-exp(-dt*2))
		p.x+=dt*(p.z+9*sin(t*2.3+i)+6*cos(p.y*.023+t))
		p.y+=dt*p.w
		state[i]=p
		air[i].y-=dt
		if p.y < -4:
			air[i].y=0
			continue
		var alpha := minf(1,air[i].y*4)*(.38 if air[i].y>1 else .8)
		multimesh.set_instance_transform_2d(count,Transform2D(Vector2(d,0),Vector2(0,d*.92),Vector2(p.x,p.y)))
		multimesh.set_instance_color(count,Color(1,1,1,maxf(alpha,0)))
		count+=1
	multimesh.visible_instance_count=count

func boil(p: Vector2, axis: Vector2, k: float, dt: float) -> void:
	boiling += (155+245*k)*dt
	while boiling >= 1:
		boiling -= 1
		var spoke := axis.rotated(rng.randf_range(-2.2,2.2))
		var radius := rng.randf_range(8,29-10*k)
		emit(p+spoke*radius,-spoke*radius*4+spoke.orthogonal()*39,rng.randf_range(2,7),.26)

func jet(p: Vector2, axis: Vector2) -> void:
	for i in 138:
		var radial := axis.rotated(rng.randf_range(-1.43,1.43))
		var v := radial*rng.randf_range(75,340)
		if i<82:
			v = axis.rotated(rng.randf_range(-.19,.19))*rng.randf_range(240,680)
		emit(p+radial*rng.randf_range(1,13),v,rng.randf_range(1.8,7.2),rng.randf_range(.28,.92))

func wake(stage: Node2D, t: float) -> void:
	for path in trails:
		var dir := (path[0]-path[1]).normalized().orthogonal()
		for lane in range(-2,3):
			var points := PackedVector2Array()
			var colors := PackedColorArray()
			for i in path.size():
				var k := float(i)/path.size()
				var swell := sin(13.*k-t*12.+lane)*k*2.4
				points.append(path[i]+dir*(lane*(1.1+3.1*k)+swell))
				colors.append(Color(.32,1.26,1.52,(1.-k)*(.94 if lane==0 else .46)))
			stage.draw_polyline_colors(points,colors,4.4 if lane==0 else 1.05,true)
