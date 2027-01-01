extends RefCounted

const PARTS := preload("parts.png")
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
	for i in HOOKS.size():
		var length: float = HOOKS[i].y - 19
		s.draw_set_transform(Vector2(HOOKS[i].x,18), -angle[i])
		for j in range(0, int(length), 5):
			var w := 1.4 if j%2==0 else .6
			s.draw_rect(Rect2(-w,j,w*2,7),Color("0b0911"),false,1.85)
			s.draw_rect(Rect2(-w,j,w*2,6),Color("695461"),false,.82)
			s.draw_line(Vector2(-w,j),Vector2(-w,j+2),Color("b8bfcc"),.55)
		s.draw_texture_rect_region(PARTS,Rect2(-8,length,16,32),Rect2(805,1,293,586))
	s.draw_set_transform(Vector2.ZERO)
	for x in [35,421]:
		for y in [45,155]:
			var p := Vector2(x,y)
			s.draw_texture_rect_region(PARTS,Rect2(p-Vector2(24,22),Vector2(48,49)),Rect2(42,625,583,595))
			var sign_x := signf(228-x)
			s.draw_set_transform(p,t*sign_x*3.3)
			s.draw_texture_rect_region(PARTS,Rect2(-20,-20,40,40),Rect2(44,12,578,576))
			s.draw_set_transform(Vector2.ZERO)
			for j in 7:
				var u := fposmod(t*2.7 + 0.12*j + x*.43 + y*.13,1)
				var v := Vector2(sign_x*(8+j*4),10*sin(j*4.)+u*12)
				var q := p + Vector2(sign_x*16,10) + v*u
				if u < 0.72:
					s.draw_line(q,q+v*.14,Color(2.,.84,.32,1.-u),.65)

func saw(s: Node2D, at: Vector2, t: float, scale: float) -> void:
	var axis := (at-paddle).normalized().orthogonal()
	for side: int in [-1,1]:
		var a := paddle + axis*side*3
		var b := at + axis*side*3
		s.draw_line(a,b,Color("1c1219"),5)
		s.draw_line(a,b,Color("a45556"),2)
		s.draw_line(a,b,Color("ffb099"),.55)
	s.draw_set_transform(at, sin(t*37)*0.025, Vector2(scale,scale))
	s.draw_texture_rect_region(PARTS,Rect2(-8,-27,16,54),Rect2(848,589,187,664))
	for j in 13:
		var y := -23+fposmod(j*3.6 + t*85,46)
		s.draw_line(Vector2(-6,y), Vector2(-9,y+2),Color(1.7,.78,.46),1.25)
	s.draw_line(Vector2(0,-17),Vector2(0,17),Color("eb1028"),1.4)
	s.draw_set_transform(Vector2.ZERO)
