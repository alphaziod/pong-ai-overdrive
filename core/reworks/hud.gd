extends RefCounted

# Keep all threat information outside the 200 px playfield.
static func draw(view: PongArenaRenderer) -> void:
	var g := view.canvas
	var gfx := view.gfx
	var f := view.fight
	var rule := f.refit
	var cool := rule.id() == "deepseek"
	var hue := rule.tint
	var glass := "#0b2538" if cool else "#311720"
	var ink := "#030c18" if cool else "#10090f"
	var left := "#4df4cc"
	var alarm := f.soon > 0
	var status := "TRICHE %d %%" % f.triche_pct
	if alarm:
		status = "!!  " + CheatRegistry.meta_for(f.ai_id)["n"] + "  !!"
	elif rule.active:
		status = rule.hack()[0]
	var hit := view.hud_kick > 0.0
	g.save()
	gfx.rect(-28,0,456,46,ink)
	gfx.rect(-28,246,456,10,ink)
	for side in 2:
		var col := left if side==0 else hue
		var inward := 1 if side==0 else -1
		g.save()
		g.translateXY(-28 if side==0 else 428,0)
		g.scaleXY(inward,1)
		MapSelect._lean(g,-22,0,174,42,glass,17)
		MapSelect._lean(g,-16,1,166,40,ink,17)
		MapSelect._lean(g,-8,0,47,43,glass,14)
		MapSelect._lean(g,41,2,1,39,col,13)
		for j in 3:
			MapSelect._lean(g,154+j*4,32,2,9,glass if j>0 else col,3)
		gfx.rect(0,44,456/2,1,glass)
		gfx.rect(0,44,39,1,col)
		var hp := 1.0-float(f.score[1-side])/f.limit(1-side)
		MapSelect._lean(g,48,31,101,6,glass,2)
		if hp>0:
			MapSelect._lean(g,49,32,99*hp,4,col,1)
			MapSelect._lean(g,50,32,99*hp,1,"#eaffff" if hit else "#b1d0d5",0)
		for i in range(1,6):
			MapSelect._lean(g,49+16.5*i,32,1,4,ink,1)
		gfx.rect(0,246,228,1,glass)
		for i in 12:
			gfx.rect(5+i*4,249,2,4 if i%4==0 else 2,col if i%4==0 else glass)
		g.restore()
	if hit and view.hud_kick>.08 and not view.fx_budget.reduce_motion:
		g.translateXY(0,1)
	gfx.img(view.game.save.equipped_face,-21,3,36)
	gfx.img(f.ai_id,385,5,32)
	var n := MapSelect._cut(gfx,view.player_name,96,view._tag_size(view.player_name))
	gfx.nick_draw(n,30,8,view._tag_size(view.player_name),0,ink)
	view._draw_hearts(30,21)
	gfx.right(str(CheatRegistry.ai_info(f.ai_id).name),370,8,hue,2)
	gfx.right(status,370,22,"#ffcf68" if alarm else "#b8d3df")
	gfx.right(str(f.limit(1)-f.score[1]),178,10,"#e2fff9",4)
	gfx.draw_text(str(f.limit(0)-f.score[0]),222,10,"#fff4ee",4)
	gfx.mid("VS",200,9,hue,1.5)
	gfx.mid("-%d" % f.stake() if f.stake()>0 else "-",200,25,"#ffe293",2)
	gfx.draw_text("ESPACE : SMASH",30,249,"#a4bfce")
	if view.game.save.bubbles and not f.talk.is_empty():
		gfx.mid(MapSelect._cut(gfx,str(f.talk["t"]),208),200,249,"#d4e5e9")
	gfx.right("PHASE 2" if f.rage else ReworkRoster.ROOMS.get(f.ai_id,""),370,249,hue)
	if rule.dark>0:
		g.global_alpha = 0.72*rule.dark
		gfx.rect(-28,0,456,46,"#010617")
		gfx.rect(-28,246,456,10,"#010617")
	g.restore()

static func paddle(view: PongArenaRenderer, x: float, y: float, half: float, side: int, flash: float) -> void:
	var gfx := view.gfx
	var c := "#4df4cc" if side==0 else view.fight.refit.tint
	var steel := "#193856" if view.fight.ai_id=="deepseek" else "#502338"
	var rail := x+6 if side==0 else x
	gfx.pill(x-1,y-half-1,10,2*half+2,"#020614")
	gfx.pill(x,y-half,8,2*half,c)
	gfx.pill(x+1.1,y-half+1,5.8,2*half-2,steel)
	gfx.pill(rail,y-half+2,2,2*half-4,"#ffffff")
	var mid := x+3 if side==0 else x+5
	gfx.pill(mid-1,y-half+3,2,half*2-6,"#efffff" if flash>0 else c)
	for sign_y in [-1,1]:
		var cap: float = y+sign_y*(half-4)
		gfx.rect(x,cap,8,1,"#081328")
		gfx.rect(x+2,cap+sign_y*2,4,1,"#ffffff")
	gfx.oval(mid,y,2.4,3.8,0,"#061323")
	gfx.oval(mid,y,1.35,2.6,0,c)
