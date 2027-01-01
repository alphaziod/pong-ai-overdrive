extends RefCounted

const HOOKS := [Vector2(68,47),Vector2(133,74),Vector2(179,33),Vector2(302,48),Vector2(358,81),Vector2(398,32)]
var angle := PackedFloat32Array([0.,0.,0.,0.,0.,0.])
var velocity := angle.duplicate()
var paddle := Vector2.ZERO

func strike(x: float) -> void:
	for i in HOOKS.size():
		velocity[i] += clampf((HOOKS[i].x - x) / 82, -1.6, 1.6)

func step(dt: float, t: float) -> void:
	for i in HOOKS.size():
		velocity[i] += (sin(t*1.5+i)*0.45 - angle[i]*900/HOOKS[i].y - velocity[i]*1.8)*dt
		angle[i] = clampf(angle[i]+velocity[i]*dt, -0.5, 0.5)

func draw(s: Node2D, t: float) -> void:
	for x in [15, 189, 361]:
		s.draw_rect(Rect2(x,2,70,3), Color("2a2630"))
		s.draw_rect(Rect2(x+2,3,66,1), Color(0.66,1.24,1.8))
	for x in [91, 272, 383]:
		s.draw_rect(Rect2(x,161,29,18),Color("0c0b10"))
		for i in 9:
			s.draw_line(Vector2(x+2+3*i,162),Vector2(x+2+3*i,178),Color("443037"),1.4)
	for i in HOOKS.size():
		var length: float = HOOKS[i].y
		s.draw_set_transform(Vector2(HOOKS[i].x,0), -angle[i])
		for j in range(0, int(length), 4):
			s.draw_rect(Rect2(-1,j,3,6),Color("100e16"),false,1.35)
			s.draw_line(Vector2(-1,j),Vector2(-1,j+3),Color("6b5962"),0.85)
		s.draw_line(Vector2(0,length),Vector2(0,length+6),Color("95808a"),2)
		s.draw_arc(Vector2(-5,length+6),5,0,3.8,12,Color("240c14"),3.8)
		s.draw_arc(Vector2(-5,length+6),5,0,3.8,12,Color("9e7475"),1.25)
		s.draw_set_transform(Vector2.ZERO)
	for x in [17,439]:
		for y in [27,171]:
			var p := Vector2(x,y)
			s.draw_rect(Rect2(p-Vector2(19,5),Vector2(38,10)),Color("140f12"))
			s.draw_line(p-Vector2(18,3),p+Vector2(18,-3),Color("60494c"),1)
			s.draw_circle(p,11,Color("766270"))
			for j in 18:
				var d := Vector2.from_angle(t*8 + j*TAU/18)
				s.draw_line(p+10*d,p+13*d.rotated(.16),Color("aa8c84"),2)
			s.draw_circle(p,8,Color("382531"))
			s.draw_circle(p,3,Color("ae3845"))
			for j in 5:
				var u := fposmod(t*2.7 + 0.12*j + x,1)
				var q := p + Vector2(signf(228-x)*(11+u*(8+j*4)),10*u*sin(j*4.)+u*u*7)
				if u < 0.72:
					s.draw_line(q,q+Vector2(2,1),Color(1.8,0.67,0.24),0.7)

func saw(s: Node2D, at: Vector2, t: float, scale: float) -> void:
	s.draw_line(paddle, at, Color("772637"), 4)
	s.draw_set_transform(at, sin(t*37)*0.025, Vector2(scale,scale))
	s.draw_line(Vector2(0,-24),Vector2(0,24),Color("180e17"),11)
	s.draw_line(Vector2(0,-23),Vector2(0,23),Color("b26660"),7)
	for j in 13:
		var y := -25+fposmod(j*4 + t*85,52)
		s.draw_line(Vector2(-3,y), Vector2(-8,y+2),Color("ffe1b9"),2)
	s.draw_line(Vector2(0,-17),Vector2(0,17),Color("bd0922"),3)
	s.draw_set_transform(Vector2.ZERO)
