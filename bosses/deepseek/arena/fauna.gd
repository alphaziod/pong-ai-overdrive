extends RefCounted

static func scenery(s: Node2D, t: float) -> void:
	for i in 12:
		var x := fposmod(59*i+t*6, 480)-12
		var y := 38 + sin(i*1.25+t*0.36)*20 + 81 * (i%2)
		var a := 1.6 + i%3
		var fin := 2+sin(t*5+i)
		s.draw_colored_polygon(PackedVector2Array([Vector2(x-5,y-fin),Vector2(x+2,y-a*.5),Vector2(x+6,y),Vector2(x+2,y+a*.5),Vector2(x-5,y+fin)]),Color("032035"))
	s.draw_set_transform(Vector2(369 + sin(t*.18)*4,166), -.29)
	s.draw_colored_polygon(PackedVector2Array([Vector2(-56,-10),Vector2(53,-10),Vector2(36,12),Vector2(-33,13)]),Color("061221"))
	for m in [-25,13]:
		s.draw_line(Vector2(m,-6),Vector2(m,-50),Color("12293c"),2)
		s.draw_line(Vector2(m-20,-35),Vector2(m+13,-35),Color("143447"),1.4)
		s.draw_line(Vector2(m,-49),Vector2(m+35,-10),Color("123348"),.8)
	for i in 8:
		s.draw_circle(Vector2(-35+i*10,-4),1.6,Color("174750"))
	s.draw_set_transform(Vector2.ZERO)
	for i in 30:
		var x := i*16.0+sin(t*.19)*7-9
		var h := 21.0 + sin(i*28)*8+absf(x-228)*.11
		s.draw_colored_polygon(PackedVector2Array([Vector2(x-22,205),Vector2(x-7,211-h),Vector2(x,200-h),Vector2(x+21,207)]),Color("051122"))
		s.draw_line(Vector2(x,200-h),Vector2(x-8,211-h),Color("113649"),1.5)
	for base in [39,78,309,416]:
		for i in 7:
			var p := Vector2(base,178)
			for j in 5:
				var q := p+Vector2((i-3)*1.32+sin(t*1.2+j+i)*1.6,-2-i%4)
				s.draw_line(p,q,Color("13858e"),2)
				p=q
			s.draw_circle(p,1.3,Color("3cc8bf"))
	for i in 100:
		var p := Vector2(fposmod(i*129.1 + sin(t*.32+i)*8,456), fposmod(i*51.92+t*(1+i%4),200))
		s.draw_circle(p,0.42+0.29*(i%3),Color(0.35,0.82,1,0.25+0.2*sin(i+t)))

static func fish(s: Node2D, pos: Vector2, light: Vector2, t: float) -> void:
	s.draw_set_transform(pos)
	var tail := sin(t*2.8)*6
	var fin := Color("124259")
	s.draw_colored_polygon(PackedVector2Array([Vector2(24,0),Vector2(59,tail-16),Vector2(54,tail),Vector2(61,tail+13)]),fin)
	for i in 7:
		s.draw_line(Vector2(34,0),Vector2(56,tail-12+i*4),Color("20667a"),.85)
	for i in 8:
		s.draw_line(Vector2(-15+5*i,-11),Vector2(-19+6*i,-24+sin(i*.7+t)*3),fin,3)
	var local := light-pos
	var spine := Vector2(-4,-12)
	for i in 16:
		var k := (i+1)/16.0
		var pt := Vector2(-4,-12).lerp(local,k)+Vector2(0,-sin(k*PI)*17)
		s.draw_line(spine,pt,Color("3d949e"),1.6)
		spine = pt
	s.draw_circle(local,6,Color("31b4be64"))
	s.draw_circle(local,3.3,Color(1.35,2.4,2.7))
	for j in 3:
		s.draw_set_transform(pos+Vector2(j, j*2),0,Vector2(1.65,1))
		s.draw_circle(Vector2.ZERO,21-j*1.8,[Color("174559"),Color("0a263f"),Color("0b1a2e")][j])
	s.draw_set_transform(pos)
	for j in 3:
		s.draw_arc(Vector2(2+j*4,2),9,4.4,7.85,10,Color("185066"),1.25)
	for j in 10:
		s.draw_circle(Vector2(-8+j*4, -14+.01*j*j*j),1,Color("309fa9"))
	s.draw_circle(Vector2(-18,-7),6,Color("020814"))
	s.draw_circle(Vector2(-19,-8),3.4,Color("49dbe2"))
	s.draw_circle(Vector2(-20,-8),1.7,Color("000717"))
	var gape := 9+sin(t*2)*2
	s.draw_colored_polygon(PackedVector2Array([Vector2(-33,-2),Vector2(-7,1),Vector2(-18,gape+4),Vector2(-31,gape)]),Color("020617"))
	for i in 6:
		var x := -32+i*4
		s.draw_line(Vector2(x,-2+i*.55),Vector2(x+1.6,1+i*.55+i%3),Color("88b2bb"),1.3)
		s.draw_line(Vector2(x+1,gape),Vector2(x+2,gape-3+i%2),Color("618394"),1)
	s.draw_set_transform(Vector2.ZERO)
