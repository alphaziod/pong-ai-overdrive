extends SceneTree
# V2-D08: impact readability budget (per-second limits, smash shake priority, options, hitstop clamp) and hero moment helpers.

var bad: int = 0

func _check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("FX BUDGET FAILED: " + what)

func _near(value: float, target: float, tol: float = 0.0001) -> bool:
	return absf(value - target) <= tol

func _test_constants() -> void:
	_check(FxBudget.MAX_FLASH_PER_SEC == 1, "1 flash per second max")
	_check(FxBudget.MAX_SHAKES_PER_SEC == 2, "2 normal shakes per second max")
	_check(FxBudget.MAX_HEAVY_SHAKES_PER_SEC == 1, "1 heavy priority shake per second max")
	_check(_near(FxBudget.HEAVY_SHAKE_MIN_POWER, 3.0, 1e-9), "heavy shake priority starts at power 3.0")
	_check(FxBudget.MAX_GLITCH_PER_SEC == 1, "1 glitch per second max")
	_check(_near(FxBudget.HITSTOP_MIN, 0.035, 1e-9), "hitstop min 35 ms")
	_check(_near(FxBudget.HITSTOP_MAX, 0.090, 1e-9), "hitstop max 90 ms")
	_check(FxBudget.HITSTOP_MIN < FxBudget.HITSTOP_MAX, "hitstop range is ordered")
	_check(_near(FxBudget.WINDOW, 1.0, 1e-9), "budget window is one second")
	_check(_near(FxBudget.SLIT_TIME, 0.15, 1e-9), "MiniMax slit lasts 0.15 s")
	_check(_near(FxBudget.PRESS_KICK_PX, 5.0, 1e-9), "Kimi press kick is 5 px")
	_check(FxBudget.PRESS_KICK_TIME > 0.0 and FxBudget.PRESS_KICK_TIME < 0.3, "Kimi press kick decays in under 0.3 s")
	_check(FxBudget.PRESS_SHADOW_ALPHA > 0.0 and FxBudget.PRESS_SHADOW_ALPHA <= 0.35, "Kimi shadow stays light")
	_check(FxBudget.PRESS_SHADOW_PX > 0.0 and FxBudget.PRESS_SHADOW_PX <= 16.0, "Kimi shadow stays at the edges")
	_check(_near(FxBudget.AXE_GLITCH, 0.2, 1e-9), "Claude refacto glitch lasts 0.2 s")
	_check(_near(FxBudget.PHASE_SLOW, 0.5, 1e-9), "phase 2 slow is 0.5 s")
	var fresh := FxBudget.new()
	_check(fresh.flash_pct == 100 and fresh.shake_pct == 100 and fresh.glitch_pct == 100, "options default to 100 %")
	_check(not fresh.reduce_motion and not fresh.light_mode and not fresh.phase_slowed(), "reduction, light and phase flags start off")

func _test_flash_budget() -> void:
	var b := FxBudget.new()
	_check(_near(b.request_flash(0.18), 0.18), "first flash of the second is granted")
	_check(b.request_flash(0.18) == 0.0, "second flash in the same second is refused")
	_check(b.request_flash(0.05) == 0.0, "any further flash is refused")
	b.update(0.5)
	_check(b.request_flash(0.18) == 0.0, "still refused halfway through the window")
	b.update(0.5)
	_check(_near(b.request_flash(0.18), 0.18), "granted again after one second")
	_check(b.request_flash(0.18) == 0.0, "and only once")
	# Sliding window: a denied call never extends it, and the window follows the clock.
	var s := FxBudget.new()
	s.update(0.9)
	_check(_near(s.request_flash(0.1), 0.1), "grant at t=0.9")
	s.update(0.5)
	_check(s.request_flash(0.1) == 0.0, "refused at t=1.4 (0.5 s after the grant)")
	s.update(0.49)
	_check(s.request_flash(0.1) == 0.0, "refused at t=1.89")
	s.update(0.02)
	_check(_near(s.request_flash(0.1), 0.1), "granted at t=1.91 (1.01 s after the grant)")
	# Float accumulation: 60 frames of 1/60 s must free the slot.
	var f := FxBudget.new()
	_check(f.request_flash(0.2) > 0.0, "flash granted")
	for i in range(60):
		f.update(1.0 / 60.0)
	_check(_near(f.request_flash(0.2), 0.2), "slot freed after 60 frames of 1/60 s")
	# Zero or negative amounts grant nothing and consume no slot.
	var z := FxBudget.new()
	_check(z.request_flash(0.0) == 0.0 and z.request_flash(-1.0) == 0.0, "zero or negative flash gives zero")
	_check(_near(z.request_flash(0.2), 0.2), "zero or negative request did not use the slot")

func _test_shake_budget() -> void:
	var b := FxBudget.new()
	_check(_near(b.request_shake(1.0), 1.0), "first normal shake granted")
	_check(_near(b.request_shake(2.0), 2.0), "second normal shake granted")
	_check(b.request_shake(2.0) == 0.0, "third normal shake in the same second refused")
	b.update(0.5)
	_check(b.request_shake(1.0) == 0.0, "refused while both shakes are under one second old")
	b.update(0.5)
	_check(_near(b.request_shake(1.0), 1.0) and _near(b.request_shake(1.0), 1.0), "two shakes granted again after one second")
	_check(b.request_shake(1.0) == 0.0, "third refused again")
	# Partial sliding window: one of two slots frees earlier than the other.
	var s := FxBudget.new()
	s.request_shake(1.0)
	s.update(0.4)
	s.request_shake(1.0)
	_check(s.request_shake(1.0) == 0.0, "two slots used")
	s.update(0.7)
	_check(s.request_shake(1.0) > 0.0, "first grant expired, second still counts")
	_check(s.request_shake(1.0) == 0.0, "only one slot was free")
	var f := FxBudget.new()
	f.request_shake(1.0)
	f.request_shake(1.0)
	for i in range(60):
		f.update(1.0 / 60.0)
	_check(f.request_shake(1.0) > 0.0, "shake slots freed after 60 frames of 1/60 s")

func _test_smash_shake_priority() -> void:
	var b := FxBudget.new()
	# Two routine normal paddle taps exhaust the normal 2/s cap.
	_check(_near(b.request_shake(1.0), 1.0), "tap 1 uses normal slot 1")
	_check(_near(b.request_shake(1.0), 1.0), "tap 2 uses normal slot 2")
	_check(b.request_shake(1.0) == 0.0, "tap 3 is refused by normal cap")
	# Player smash (p=4 >= HEAVY_SHAKE_MIN_POWER) must NOT be starved by those 2 taps.
	_check(_near(b.request_shake(4.0), 4.0), "smash (p=4) claims the reserved heavy priority slot")
	# Heavy priority override is still bounded (max 1/s).
	_check(b.request_shake(4.0) == 0.0, "second heavy override in the same second is refused")
	_check(b.request_shake(3.0) == 0.0, "p=3 after heavy override exhausted is refused")
	b.update(1.0)
	# After 1 second, normal + heavy slots are both free again.
	_check(_near(b.request_shake(1.0), 1.0) and _near(b.request_shake(1.0), 1.0), "normal slots freed after 1 s")
	_check(_near(b.request_shake(4.0), 4.0), "heavy priority slot freed after 1 s")
	# reset_fight clears heavy slot as well.
	b.reset_fight()
	_check(_near(b.request_shake(1.0), 1.0) and _near(b.request_shake(1.0), 1.0) and _near(b.request_shake(4.0), 4.0), "reset_fight clears both normal and heavy shake slots")
	# reduce_motion / light_mode / 0 % still block heavy smash shake without consuming a slot.
	var r := FxBudget.new()
	r.request_shake(1.0)
	r.request_shake(1.0)
	r.reduce_motion = true
	_check(r.request_shake(4.0) == 0.0, "reduce_motion blocks heavy smash shake")
	r.reduce_motion = false
	r.light_mode = true
	_check(r.request_shake(4.0) == 0.0, "light_mode blocks heavy smash shake")
	r.light_mode = false
	_check(_near(r.request_shake(4.0), 4.0), "blocked heavy requests did not consume the heavy slot")

func _test_glitch_budget() -> void:
	var b := FxBudget.new()
	_check(_near(b.request_glitch(0.5), 0.5), "first glitch granted")
	_check(b.request_glitch(0.7) == 0.0, "second glitch in the same second refused")
	b.update(0.5)
	_check(b.request_glitch(0.5) == 0.0, "refused halfway through the window")
	b.update(0.5)
	_check(_near(b.request_glitch(0.2), 0.2), "granted again after one second")
	_check(b.request_glitch(0.2) == 0.0, "only one per second")
	var z := FxBudget.new()
	_check(z.request_glitch(0.0) == 0.0 and z.request_glitch(-0.3) == 0.0, "zero or negative glitch gives zero")
	_check(_near(z.request_glitch(0.3), 0.3), "zero or negative glitch did not use the slot")

func _test_kinds_independent() -> void:
	var b := FxBudget.new()
	_check(b.request_flash(0.2) > 0.0 and b.request_flash(0.2) == 0.0, "flash slot used")
	_check(b.request_shake(1.0) > 0.0 and b.request_shake(1.0) > 0.0, "shake budget untouched by a flash")
	_check(b.request_glitch(0.4) > 0.0, "glitch budget untouched by a flash and shakes")
	_check(b.request_glitch(0.4) == 0.0, "glitch slot now used")
	b.reset_fight()
	_check(_near(b.request_flash(0.2), 0.2), "reset_fight gives a fresh flash window")
	_check(_near(b.request_shake(1.0), 1.0) and _near(b.request_shake(1.0), 1.0), "reset_fight gives fresh shake slots")
	_check(_near(b.request_glitch(0.4), 0.4), "reset_fight gives a fresh glitch slot")

func _test_options_scaling() -> void:
	var save := SaveData.new()
	var b := FxBudget.new()
	b.sync_options(null, false)
	_check(b.flash_pct == 100 and b.shake_pct == 100 and b.glitch_pct == 100 and not b.reduce_motion and not b.light_mode, "null save gives the defaults")
	# v1.3.0 SaveData defines fx_shake; optional fx_flash/fx_glitch/reduce_motion default cleanly to 100/100/false.
	save.fx_shake = 50
	b.sync_options(save, false)
	_check(b.flash_pct == 100 and b.shake_pct == 50 and b.glitch_pct == 100 and not b.reduce_motion, "v1.3.0 SaveData syncs fx_shake and defaults missing fields")
	b.flash_pct = 50
	b.glitch_pct = 25
	_check(_near(b.request_flash(0.2), 0.1), "FLASH 50 % halves the granted flash")
	_check(_near(b.request_shake(2.0), 1.0), "SECOUSSES 50 % halves the granted shake")
	_check(_near(b.request_glitch(0.4), 0.1), "GLITCH 25 % quarters the granted glitch")
	# 0 % grants nothing and must not use the second's slot.
	var z := FxBudget.new()
	save.fx_shake = 0
	z.sync_options(save, false)
	z.flash_pct = 0
	z.glitch_pct = 0
	_check(z.request_flash(0.2) == 0.0 and z.request_shake(2.0) == 0.0 and z.request_glitch(0.4) == 0.0, "0 % grants nothing")
	save.fx_shake = 100
	z.sync_options(save, false)
	_check(_near(z.request_flash(0.2), 0.2), "0 % did not consume the flash slot")
	_check(_near(z.request_shake(2.0), 2.0), "0 % did not consume the shake slot")
	_check(_near(z.request_glitch(0.4), 0.4), "0 % did not consume the glitch slot")
	# Out-of-range values are clamped.
	var c := FxBudget.new()
	c.flash_pct = 250
	c.shake_pct = -40
	c.glitch_pct = 150
	_check(_near(c.request_flash(0.2), 0.2), "percent above 100 is clamped to nominal")
	_check(c.request_shake(1.0) == 0.0, "negative percent grants nothing")
	_check(_near(c.request_glitch(0.4), 0.4), "percent above 100 is clamped (glitch)")
	save.fx_shake = -10
	c.sync_options(save, false)
	_check(c.flash_pct == 100 and c.shake_pct == 0 and c.glitch_pct == 100, "save fx_shake is clamped on sync")

func _test_reduce_motion() -> void:
	var b := FxBudget.new()
	b.reduce_motion = true
	_check(b.request_shake(2.0) == 0.0, "reduce_motion removes shakes")
	_check(b.request_glitch(0.5) == 0.0, "reduce_motion removes glitch")
	_check(_near(b.request_flash(0.2), 0.2), "reduce_motion keeps the flash (FLASH option)")
	_check(_near(b.request_hitstop(0.06), 0.06), "reduce_motion keeps the hitstop")
	b.reduce_motion = false
	_check(_near(b.request_shake(2.0), 2.0), "shake slot was not consumed under reduce_motion")
	_check(_near(b.request_glitch(0.5), 0.5), "glitch slot was not consumed under reduce_motion")

func _test_hitstop() -> void:
	var b := FxBudget.new()
	_check(_near(b.request_hitstop(0.06), 0.06), "a 60 ms hitstop is granted as is")
	_check(_near(b.request_hitstop(0.01), FxBudget.HITSTOP_MIN), "below 35 ms is raised to HITSTOP_MIN")
	_check(_near(b.request_hitstop(0.2), FxBudget.HITSTOP_MAX), "above 90 ms is lowered to HITSTOP_MAX")
	_check(_near(b.request_hitstop(FxBudget.HITSTOP_MIN), FxBudget.HITSTOP_MIN), "35 ms is kept")
	_check(_near(b.request_hitstop(FxBudget.HITSTOP_MAX), FxBudget.HITSTOP_MAX), "90 ms is kept")
	_check(b.request_hitstop(0.0) == 0.0 and b.request_hitstop(-0.5) == 0.0, "zero or negative hitstop is refused")
	_check(b.request_hitstop(0.06, true) == 0.0 and b.request_hitstop(0.2, true) == 0.0, "never granted on the ball's trajectory")
	_check(_near(b.request_hitstop(0.05), 0.05), "not on the trajectory: granted")
	var ok: bool = true
	for s in [0.001, 0.02, 0.035, 0.05, 0.075, 0.09, 0.12, 0.15, 2.0]:
		var g: float = b.request_hitstop(float(s))
		ok = ok and g >= FxBudget.HITSTOP_MIN - 1e-9 and g <= FxBudget.HITSTOP_MAX + 1e-9
	_check(ok, "every positive hitstop stays within 35-90 ms")
	_check(_near(b.request_hitstop(0.044), 0.044) and _near(b.request_hitstop(0.044), 0.044), "hitstop is not counted by the per-second visual budgets")
	var c := FxBudget.new()
	c.request_flash(0.2)
	c.request_shake(1.0)
	c.request_shake(1.0)
	c.request_glitch(0.3)
	_check(_near(c.request_hitstop(0.06), 0.06), "hitstop still granted when every visual budget is used")

func _test_light_mode() -> void:
	var save := SaveData.new()
	var b := FxBudget.new()
	b.sync_options(save, true)
	_check(b.light_mode, "light mode is read from the caller")
	_check(b.request_flash(0.2) == 0.0, "light mode: no flash")
	_check(b.request_shake(2.0) == 0.0, "light mode: no shake")
	_check(b.request_glitch(0.5) == 0.0, "light mode: no glitch")
	_check(b.request_hitstop(0.06) == 0.0, "light mode: no hitstop")
	b.sync_options(save, false)
	_check(_near(b.request_flash(0.2), 0.2), "light mode did not consume the flash slot")
	_check(_near(b.request_shake(2.0), 2.0), "light mode did not consume the shake slot")
	_check(_near(b.request_glitch(0.5), 0.5), "light mode did not consume the glitch slot")
	_check(_near(b.request_hitstop(0.06), 0.06), "hitstop works again when light mode is off")
	var p := FxBudget.new()
	p.light_mode = true
	_check(_near(p.request_phase_slow(FxBudget.PHASE_SLOW), FxBudget.PHASE_SLOW), "phase 2 slow is kept in light mode (existing pacing)")
	p.light_mode = false

func _test_phase_slow() -> void:
	var b := FxBudget.new()
	_check(b.request_phase_slow(0.0) == 0.0 and not b.phase_slowed(), "a non-positive phase slow is ignored")
	_check(_near(b.request_phase_slow(FxBudget.PHASE_SLOW), FxBudget.PHASE_SLOW), "phase 2 slow is granted once")
	_check(b.phase_slowed(), "phase slow is flagged")
	_check(b.request_phase_slow(FxBudget.PHASE_SLOW) == 0.0, "second phase 2 slow in the fight is refused")
	_check(b.request_phase_slow(0.9) == 0.0, "no other phase slow either")
	_check(_near(b.request_flash(0.2), 0.2), "the other effects are not affected by the phase lock")
	b.reset_fight()
	_check(not b.phase_slowed(), "a new fight resets the phase lock")
	_check(_near(b.request_phase_slow(FxBudget.PHASE_SLOW), FxBudget.PHASE_SLOW), "next fight gets its one slow again")

func _test_at_ball_contact() -> void:
	var a := PongBall.new(100.0, 100.0, 0.0, 0.0)
	var b := PongBall.new(300.0, 200.0, 0.0, 0.0)
	var balls: Array[PongBall] = [a, b]
	_check(FxBudget.at_ball(100.0, 100.0, balls), "bang on a ball is a contact")
	_check(FxBudget.at_ball(110.0, 112.0, balls), "bang next to a ball is a contact")
	_check(FxBudget.at_ball(100.0 + FxBudget.CONTACT_PX, 100.0, balls), "contact tolerance edge is accepted")
	_check(not FxBudget.at_ball(100.0 + FxBudget.CONTACT_PX + 1.0, 100.0, balls), "too far on x is free flight")
	_check(not FxBudget.at_ball(100.0, 100.0 - FxBudget.CONTACT_PX - 1.0, balls), "too far on y is free flight")
	_check(FxBudget.at_ball(300.0, 210.0, balls), "second ball contact")
	_check(not FxBudget.at_ball(200.0, 150.0, balls), "bang away from the balls is free flight")
	_check(not FxBudget.at_ball(100.0, 100.0, []), "no ball, no contact")
	var weird: Array = [null, a]
	_check(FxBudget.at_ball(100.0, 100.0, weird), "null entries are skipped")

func _test_hero_curves() -> void:
	_check(_near(FxBudget.slit_alpha(0.0), 1.0), "slit is full at the cut")
	_check(_near(FxBudget.slit_alpha(-0.1), 1.0), "negative age is clamped to full")
	_check(_near(FxBudget.slit_alpha(FxBudget.SLIT_TIME * 0.5), 0.25), "slit fades out with ease-out")
	_check(FxBudget.slit_alpha(FxBudget.SLIT_TIME) == 0.0 and FxBudget.slit_alpha(0.3) == 0.0, "slit is gone after 0.15 s")
	var slit_ok: bool = true
	var prev_slit: float = 1.0
	for i in range(101):
		var a: float = FxBudget.SLIT_TIME * 1.4 * float(i) / 100.0
		var v: float = FxBudget.slit_alpha(a)
		slit_ok = slit_ok and v >= 0.0 and v <= 1.0 and v <= prev_slit + 1e-6
		prev_slit = v
	_check(slit_ok, "slit alpha stays in [0, 1] and never grows back")
	_check(_near(FxBudget.press_kick(0.0), FxBudget.PRESS_KICK_PX), "press kick peaks at the slam")
	_check(FxBudget.press_kick(-1.0) == 0.0 and FxBudget.press_kick(FxBudget.PRESS_KICK_TIME) == 0.0 and FxBudget.press_kick(0.5) == 0.0, "press kick is zero outside its window")
	_check(_near(FxBudget.press_kick(FxBudget.PRESS_KICK_TIME * 0.5), -0.25 * FxBudget.PRESS_KICK_PX, 0.001), "press kick rebounds to a quarter amplitude at mid-time")
	_check(_near(FxBudget.press_kick(FxBudget.PRESS_KICK_TIME * 0.75), 0.0, 0.001), "press kick is back to zero at three quarters")
	var kick_ok: bool = true
	for i in range(101):
		var age: float = FxBudget.PRESS_KICK_TIME * 1.2 * float(i) / 100.0
		kick_ok = kick_ok and absf(FxBudget.press_kick(age)) <= FxBudget.PRESS_KICK_PX + 1e-6
	_check(kick_ok, "press kick never exceeds 5 px")
	_check(FxBudget.press_shadow(-1.0) == 0.0 and FxBudget.press_shadow(0.0) == 0.0, "no press, no shadow")
	_check(_near(FxBudget.press_shadow(1.0), FxBudget.PRESS_SHADOW_ALPHA), "closed press gives the full shadow")
	_check(_near(FxBudget.press_shadow(5.0), FxBudget.PRESS_SHADOW_ALPHA), "shadow is clamped")
	var shade_ok: bool = true
	var prev_shade: float = 0.0
	for i in range(101):
		var p: float = float(i) / 100.0
		var v2: float = FxBudget.press_shadow(p)
		shade_ok = shade_ok and v2 >= prev_shade - 1e-9 and v2 <= 0.35
		prev_shade = v2
	_check(shade_ok, "shadow grows with the press and stays light")

func _test_hero_words_and_locale() -> void:
	_check(FxBudget.COUPE_WORD == "DECOUPE", "MiniMax cut word")
	_check(FxBudget.AXE_WORD == "AXE = X", "Claude refacto word")
	_check(FxBudget.HEARTBEAT_SFX == "boss_heartbeat", "DeepSeek lantern heartbeat chip")
	_check(FxBudget.PRESS_SFX == "kim_press", "Kimi press chip")
	_check(PongSoundBoard.PREBUILD_KINDS.has(FxBudget.HEARTBEAT_SFX), "boss_heartbeat is a sound board chip")
	_check(PongSoundBoard.PREBUILD_KINDS.has(FxBudget.PRESS_SFX), "kim_press is a sound board chip")
	_check(ResourceLoader.exists("res://assets/sfx/prebuild/boss_heartbeat.wav"), "boss_heartbeat file exists")
	_check(ResourceLoader.exists("res://assets/sfx/prebuild/kim_press.wav"), "kim_press file exists")
	var loc := PongLocale.new()
	loc.english = false
	_check(loc.tr_str(FxBudget.COUPE_WORD) == "DECOUPE", "FR keeps DECOUPE")
	_check(loc.tr_str(FxBudget.AXE_WORD) == "AXE = X", "FR keeps AXE = X")
	loc.english = true
	_check(loc.tr_str(FxBudget.COUPE_WORD) == "CUT IN TWO", "EN translates DECOUPE")
	_check(loc.tr_str(FxBudget.AXE_WORD) == "AXIS = X", "EN translates AXE = X")
	_check(PongLocale._en_dict.has(FxBudget.AXE_WORD), "AXE = X is in the EN dictionary")
	_check(PongLocale._en_dict.has(FxBudget.COUPE_WORD), "DECOUPE is in the EN dictionary")

func _init() -> void:
	_test_constants()
	_test_flash_budget()
	_test_shake_budget()
	_test_smash_shake_priority()
	_test_glitch_budget()
	_test_kinds_independent()
	_test_options_scaling()
	_test_reduce_motion()
	_test_hitstop()
	_test_light_mode()
	_test_phase_slow()
	_test_at_ball_contact()
	_test_hero_curves()
	_test_hero_words_and_locale()
	print("FX BUDGET OK" if bad == 0 else "FX BUDGET FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
