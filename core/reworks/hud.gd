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

const PADDLE_MINIMAX_TEX := preload("res://bosses/minimax/arena/paddle_minimax.png")
const PADDLE_DEEPSEEK_TEX := preload("res://bosses/deepseek/arena/paddle_deepseek.png")
const BOSS_PADDLE_W_PX: float = 14.0
const BOSS_PADDLE_PAD_Y_PX: float = 2.0

static func paddle(view: PongArenaRenderer, x: float, y: float, half: float, side: int, flash: float) -> void:
	var gfx := view.gfx
	var g := view.canvas
	var h: float = half * 2.0
	var top_y: float = y - half
	if side == 0:
		# Why: preserve the player's own equipped custom paddle in Reworks so player identity carries over.
		if view.barres != null and view.game != null and view.game.save != null:
			view.barres.draw_player(view.game.save.equipped_bar, x, top_y, h, view.now)
			if flash > 0.0:
				g.global_alpha = clampf(flash * 2.5, 0.0, 0.85)
				gfx.pill(x - 1.0, top_y - 1.0, 10.0, h + 2.0, "#efffff")
				g.global_alpha = 1.0
			return
		var c := "#4df4cc"
		gfx.pill(x - 1.0, top_y - 1.0, 10.0, h + 2.0, "#020614")
		gfx.pill(x, top_y, 8.0, h, c)
		gfx.pill(x + 6.0, top_y + 2.0, 2.0, h - 4.0, "#ffffff")
		return

	# Boss signature custom paddles (Clipen vector-baked RGBA + live state-reactive glow).
	var ai_id: String = view.fight.ai_id
	var rule: ReworkRule = view.fight.refit
	var t: float = view.now
	var rage_k: float = 1.0 if view.fight.rage else 0.0
	var active_k: float = 1.0 if (rule != null and rule.active) else 0.0
	var pulse: float = 0.5 + 0.5 * sin(t * (10.0 if (rage_k > 0.5 or active_k > 0.5) else 4.5))

	if ai_id == "minimax":
		# Industrial hydraulic cleaver-saw paddle: blade teeth align flush with strike face x.
		var draw_x: float = x - 3.0
		var draw_y: float = top_y - BOSS_PADDLE_PAD_Y_PX
		var draw_h: float = h + BOSS_PADDLE_PAD_Y_PX * 2.0
		g.global_alpha = 0.28 + 0.30 * pulse * maxf(rage_k, active_k) + clampf(flash * 0.8, 0.0, 0.5)
		gfx.pill(draw_x - 1.5, draw_y - 1.5, BOSS_PADDLE_W_PX + 3.0, draw_h + 3.0, "#ff2545")
		g.global_alpha = 1.0
		g.image_smoothing = true
		g.draw_image(PADDLE_MINIMAX_TEX, draw_x, draw_y, BOSS_PADDLE_W_PX, draw_h)
		g.image_smoothing = false
		# Animated crimson reactor core + saw-edge metallic gleam during attacks / hits.
		g.global_alpha = 0.45 + 0.45 * pulse
		gfx.pill(x + 3.4, top_y + h * 0.24, 2.0, h * 0.52, "#ff6b7a" if flash <= 0.0 else "#ffffff")
		if active_k > 0.5 or flash > 0.0:
			var gleam_y: float = top_y + fposmod(t * 74.0, maxf(8.0, h - 8.0))
			gfx.rect(x - 1.5, gleam_y, 3.0, 5.0, "#fff0f3")
		g.global_alpha = 1.0
	elif ai_id == "deepseek":
		# Abyssal bathyscaphe & angler-eye paddle: stays eerily legible even during blackout.
		var draw_x: float = x - 1.0
		var draw_y: float = top_y - BOSS_PADDLE_PAD_Y_PX
		var draw_h: float = h + BOSS_PADDLE_PAD_Y_PX * 2.0
		var bio_boost: float = 0.32 + 0.35 * pulse + (0.28 * rule.dark if rule != null else 0.0)
		g.global_alpha = clampf(bio_boost + flash * 0.7, 0.0, 0.9)
		gfx.pill(draw_x - 1.5, draw_y - 1.5, BOSS_PADDLE_W_PX + 2.5, draw_h + 3.0, "#35e4ff")
		g.global_alpha = 1.0
		g.image_smoothing = true
		g.draw_image(PADDLE_DEEPSEEK_TEX, draw_x, draw_y, BOSS_PADDLE_W_PX, draw_h)
		g.image_smoothing = false
		# Pulsing bioluminescent angler-eye & hydro-rim beacon.
		g.global_alpha = 0.55 + 0.45 * pulse
		gfx.oval(x + 5.8, y, 2.1, 2.9, 0.0, "#ffffff" if flash > 0.0 else "#6ef4ff")
		if flash > 0.0 or (rule != null and rule.dark > 0.1):
			gfx.pill(x + 0.4, top_y + 3.0, 1.6, h - 6.0, "#d8ffff")
		g.global_alpha = 1.0
	else:
		var c := view.fight.refit.tint
		gfx.pill(x - 1.0, top_y - 1.0, 10.0, h + 2.0, "#020614")
		gfx.pill(x, top_y, 8.0, h, c)
		gfx.pill(x, top_y + 2.0, 2.0, h - 4.0, "#ffffff")
