extends RefCounted

const WAVE_SEC := 0.53
var waves := PackedVector4Array()

func launch(p: Vector2, axis: Vector2) -> void:
	if waves.size() == 2:
		waves.remove_at(0)
	waves.append(Vector4(p.x,p.y,-0.001,axis.angle()))

func step(room: SubViewport, dt: float) -> void:
	var pulses := PackedVector4Array()
	for hold in room.sea.compressed:
		var b: PongBall = hold.ball
		var p: Vector2 = room.at(b.x,b.y)
		var k: float = 1.0-hold.left/room.sea.DELAY
		var axis := Vector2(b.vx*PongArenaRenderer.WIDE,b.vy).normalized()
		pulses.append(Vector4(p.x,p.y,maxf(.001,k),axis.angle()))
		room.water.boil(p,axis,k,dt)
	for i in range(waves.size()-1,-1,-1):
		var wave := waves[i]
		wave.z -= dt/WAVE_SEC
		if wave.z<=-1:
			waves.remove_at(i)
		else:
			waves[i]=wave
			pulses.append(wave)
	pulses.resize(2)
	room.lens.set_shader_parameter("pulses",pulses)
