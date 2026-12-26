extends SceneTree
# What a player asked for: the click to smash, the details of the graphics, and an ERREUR 429 that is felt.
const DT: float = 1.0 / 240.0
var bad: int = 0
func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("OPTIONS FAILED: " + what)

func _init() -> void:
	var s := SaveData.new()
	check(s.graphics() == "NORMAL" and not s.click_smash and s.bubbles, "as before at the first start")
	s.change_effect("pulse", 0)
	check(s.graphics() == "PERSO" and not s.fx_pulse and s.fx_shake == 100 and s.fx_glow, "only the pulse is off")
	s.set_graphics("LEGER")
	check(s.light_mode and s.graphics() == "LEGER", "light")
	s.change_effect("glow", 0)
	check(not s.light_mode and s.fx_glow and not s.fx_floor and s.fx_shake == 0 and s.graphics() == "PERSO", "one detail from the light mode")
	s.change_effect("glow", 0)
	check(s.graphics() == "LEGER", "nothing left: light again")
	s.change_effect("rays", 0)
	check(s.max_light and s.fx_floor, "the rays bring the floor")
	s.change_effect("floor", 0)
	check(not s.max_light and s.graphics() == "LEGER", "no floor, no rays")
	s.set_graphics("MAX")
	check(s.max_light and s.graphics() == "MAX", "max")
	s.change_effect("shake", 1)
	check(s.fx_shake == 0, "100, 0, 50")
	s.change_effect("shake", 1)
	check(s.fx_shake == 50, "half")
	s.set_graphics("NORMAL")
	check(s.fx_shake == 100, "a preset puts everything back")
	# the AI takes an ERREUR 429
	var f := OverdriveFight.new(5, true)
	f.setup_run(null, false, "grok")
	f.intro = 0.0
	f.hold = 0.0
	f.mouse(80.0)
	check(f.me == 80.0, "the paddle is on the mouse")
	f.bonus({"kind": "lag"}, 0, f.balls[0])
	check(f.lag > 2.0 and f.stun <= 0.0, "taken by the player: the AI is slow")
	# taken by the AI, the ball comes from the middle at every speed: frozen, then just in time wherever it goes
	for speed in [170.0, 260.0, 400.0, 560.0, 700.0]:
		for start in [70.0, 146.0, 220.0]:
			for goes in [72.0, 146.0, 218.0]:
				f.end_stun()
				f.mouse(start)
				f.balls.clear()
				f.balls.append(PongBall.new(200.0, goes, -speed, 0.0))
				f.bonus({"kind": "lag"}, 1, f.balls[0])
				var frozen: float = 0.0
				f.step(DT)
				f.mouse(goes)
				while f.balls.size() == 1 and f.balls[0].x > 26.0 and f.balls[0].vx < 0.0:
					frozen += DT if f.stunned else 0.0
					if f.stunned:
						f.swing()
						check(f.strike <= 0.0, "no smash while frozen")
					f.step(DT)
				check(frozen > 0.05 or f.stun > 1.0, "it is felt now, or after the return of a ball that is too fast: %.2f s at %.0f" % [frozen, speed])
				check(absf(f.me - goes) < f.half(0) + 4.0 or f.balls[0].vx > 0.0, "it can be saved at %.0f from %.0f to %.0f: paddle at %.0f" % [speed, start, goes, f.me])
	f.end_stun()
	f.mouse(100.0)
	check(f.me == 100.0, "it is over")
	f.locale = PongLocale.new()
	f.locale.english = true
	check(f.locale.tr_str("!!  TAXI SANS CHAUFFEUR  !!") == "!!  DRIVERLESS TAXI  !!" and f.locale.tr_str("!!  GROK TRICHE  !!") == "!!  GROK CHEATS  !!" and f.locale.tr_str("!!  LE CHAT + PORTAILS  !!") == "!!  THE CAT + PORTALS  !!", "the big titles: %s, %s, %s" % [f.locale.tr_str("!!  TAXI SANS CHAUFFEUR  !!"), f.locale.tr_str("!!  GROK TRICHE  !!"), f.locale.tr_str("!!  LE CHAT + PORTAILS  !!")])
	print("OPTIONS OK" if bad == 0 else "OPTIONS FAILED: %d" % bad)
	quit(1 if bad else 0)
