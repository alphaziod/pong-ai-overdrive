class_name PongArenaRenderer
extends Node2D

# Direct port of the drawing code from reference-2:
# - Dashboard: renderer/main_menu.gd
# - Pong & Juice: maquette-arcade/arcade.js:126-156, 367-382
# - Overdrive & OpenAI cheats: maquette-arcade/overdrive.js:158-165, 265-315
# Uses Canvas2D + ArcadeGfx + Barres + Salles + EclatPipeline.

var game
var fight: OverdriveFight
var canvas: Canvas2D
var main_canvas: Canvas2D
var hud_canvas: Canvas2D
var pure_canvas: Canvas2D
var gfx: ArcadeGfx
var main_gfx: ArcadeGfx
var hud_gfx: ArcadeGfx
var barres: Barres
var salles: Salles

var hud_kick := 0.0
var recoil := Vector2.ZERO
var now: float = 0.0
var fx_rng := PongRNG.new(771)

# Interpolation state (Fix 2 - preserved untouched).
var interp_alpha: float = 1.0
var prev_balls: Dictionary = {}
var prev_me: float = 146.0
var prev_them: float = 146.0
var has_prev: bool = false
var prev_trio_active: bool = false
var prev_trio_t: float = 0.0

# Menu & Pause UI state (edition.js & arcade.js:534-547).
var menu_stars: Array[Array] = []
var menu_hot: String = ""
var menu_focus := "play"
var menu_tile := "play"
var menu_lift := {"play": 1.0}
var menu_cards := 0
var menu_refits: Array = []
var menu_map_ready := false
var menu_map_update := false
var menu_level: int = 4
var menu_top_level: int = 4
var menu_coins: int = 0
var menu_wins: int = 0
var menu_total_wins: int = Trophies.ACH.size()
var menu_seen_overdrive: bool = true
var menu_won_overdrive: bool = false
var menu_pro_won: bool = false
var menu_won_extra: bool = false
var menu_been: bool = false
var show_no_chat: bool = false # the box OVERDRIVE of PRESENTATION: straight to the scene
var menu_show_modal: bool = false
var menu_extra_modal: bool = false # Mode Extra submenu (expandable hub for special bosses)
var menu_extra_rules: bool = false # Rules & Accept/Refuse confirmation page before launching Mapperatorinator Boss Rush

func show_boxes() -> Dictionary:
	return preload("renderer/overlays.gd").show_boxes()

func extra_boxes() -> Dictionary:
	return preload("renderer/overlays.gd").extra_boxes()

func extra_rules_boxes() -> Dictionary:
	return preload("renderer/overlays.gd").extra_rules_boxes()
var menu_map_modal: bool = false # how to bring the map of Mapperatorinator
var menu_info_modal: bool = false
var menu_name_modal: bool = false
var menu_name_draft: String = ""
var menu_name_first: bool = false # first start: no way out without a name
var end_hot: String = "" # hovered button on Overdrive / Mode Extra Game Over page
var fail_hot: String = "" # hovered button on Mode Extra osu!-style phase Fail Menu

func fail_boxes() -> Dictionary:
	return preload("renderer/results.gd").fail_boxes(self)

func fail_zone(gx: float, gy: float) -> String:
	return preload("renderer/results.gd").fail_zone(self, gx, gy)

func end_boxes() -> Dictionary:
	return preload("renderer/results.gd").end_boxes(self)

func end_zone(gx: float, gy: float) -> String:
	return preload("renderer/results.gd").end_zone(self, gx, gy)

static func _wrap_lines(gfx_ref: ArcadeGfx, text: String, max_w: float, max_lines: int = 2) -> Array[String]:
	return preload("renderer/results.gd").wrap_lines(gfx_ref, text, max_w, max_lines)
const MAP_GET := Rect2(72.0, 154.0, 126.0, 20.0)
const MAP_PICK := Rect2(202.0, 154.0, 126.0, 20.0)
const NAME_OK := Rect2(110.0, 126.0, 180.0, 24.0)
const NAME_LANG := Rect2(110.0, 176.0, 180.0, 16.0)

func menu_boxes() -> Dictionary:
	return preload("renderer/menu_layout.gd").boxes(self)
var player_name: String = "USER"
var pause_open: bool = false
var pause_at: int = 0
var pause_count: float = 0.0
var pause_items: Array[String] = []
var volume_note_t: float = 0.0
var volume_note_text: String = ""

# Juice state matching J in arcade.js:126 and Sparks in arcade.js:70.
var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var cracks: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var lit_floor: bool = false # the arena is the lit floor of EclatPipeline, not a painted room
var backdrop: String = "" # the same light behind the menu ("menu"), the shop, the settings and the chat ("mur")
var lamp: Vector2 = Vector2(200.0, 120.0) # the mouse
var floor_hits: Array[Vector4] = [] # x, y, age, power
var _path: Array[Vector3] = [] # where the first ball was: x, y, moment
var told: String = "" # the hint of a cheat, for this frame
var told_col: String = "#ffffff"
var pop_words: Array[Dictionary] = []
var j_punch: float = 0.0
var j_tilt: float = 0.0
var j_flash: float = 0.0
var j_col: String = "#ffffff"
var j_glitch: float = 0.0
var j_frame: float = 0.0
var j_calm: float = 0.0
# arcade.js J.stop and J.slow: the game freezes on a hard hit, then slows down on a big moment.
var j_stop: float = 0.0
var j_slow: float = 0.0
var fx_budget: FxBudget = FxBudget.new() # V2-D08: effect budget, options and hitstop clamp
var squash_fx: BallSquash = BallSquash.new() # V2-D02: ball stretch and paddle flex (visual only)
var _blasts: Array = []
var _laugh_due: bool = false
var j_beat: float = 0.0
var j_glow: float = 0.0 # the bass, slowed down: the light of the menu and of the shop breathes with it
var crash_tex: Texture2D = null
var crash_from := Vector2(200.0, 146.0)
var show_mute_prompt: bool = false
# V2-B03: per-death recording state & attempt clock.
var death_broken_records: Array[String] = []
var death_record_count: int = 0
var death_attempt_at: float = 0.0
var death_attempt_clock: bool = false
var _death_recorded: int = -1

func _init() -> void:
	for _i in range(90):
		menu_stars.append([fx_rng.next() * ArcadeGfx.W, fx_rng.next() * ArcadeGfx.H, 1 + fx_rng.next_int(3)])

# Intentional (owner): the cursor of his skin keeps its own colours, so it is drawn over the light effects.
# Under a menu, or when a trick hides the picture, it goes back under them.
func skin_canvas() -> Canvas2D:
	var p: EclatPipeline = game.eclat if game != null else null
	if pure_canvas == null or p == null or pause_open or game.settings.open or game.shop.open or p.night_rect.visible or p.pixelate_rect.visible or p.phone_rect.visible or p.glitch_rect.visible:
		return canvas
	return pure_canvas

func attach_canvas(c: Canvas2D, hud_c: Canvas2D = null) -> void:
	main_canvas = c
	hud_canvas = hud_c if hud_c != null else c
	canvas = main_canvas
	main_gfx = ArcadeGfx.new(main_canvas)
	hud_gfx = ArcadeGfx.new(hud_canvas) if hud_canvas != main_canvas else main_gfx
	gfx = main_gfx
	barres = Barres.new(gfx)
	salles = Salles.new(gfx)

func reset_interpolation() -> void:
	prev_balls.clear()
	has_prev = false
	prev_trio_active = false
	prev_trio_t = 0.0
	interp_alpha = 1.0
	if fight != null:
		prev_me = fight.me
		prev_them = fight.them

func clear_juice() -> void:
	particles.clear()
	rings.clear()
	cracks.clear()
	bits.clear()
	pop_words.clear()
	j_punch = 0.0
	j_tilt = 0.0
	j_flash = 0.0
	j_glitch = 0.0
	j_frame = 0.0
	j_calm = 0.0
	j_stop = 0.0
	j_slow = 0.0
	_blasts.clear()
	squash_fx.clear()

func snapshot_before_step() -> void:
	if fight == null:
		return
	prev_balls.clear()
	for ball in fight.balls:
		prev_balls[ball.get_instance_id()] = Vector2(ball.x, ball.y)
	prev_me = fight.me
	prev_them = fight.them
	has_prev = true
	prev_trio_active = fight.trio.active()
	prev_trio_t = float(fight.trio.current["t"]) if prev_trio_active else 0.0

# From the match to the picture. Decision (owner, 2026-12-26): the paddles stand at the edges of the screen, nothing empty
# behind them. The match keeps its 400 units (same times, same difficulty), the picture is wider.
# Claude's REFACTO also turns the arena by a quarter.
const WIDE: float = 1.18
var _in_field: bool = false # between field_on and field_off the canvas itself is widened

func field_on() -> void:
	if fight.turned > 0.0 or _in_field:
		return
	_in_field = true
	canvas.save()
	canvas.widen(200.0, WIDE)

func field_off() -> void:
	if not _in_field:
		return
	_in_field = false
	canvas.restore()

static func wide_x(x: float) -> float:
	return 200.0 + (x - 200.0) * WIDE

func at(x: float, y: float) -> Vector2:
	if fight == null or fight.turned <= 0.0:
		return Vector2(x if _in_field else wide_x(x), y)
	var t: float = smoothstep(0.0, 1.0, fight.turned)
	var d := Vector2((x - 200.0) * lerpf(WIDE, OverdriveFight.TURN_LOW, t), (y - 146.0) * lerpf(1.0, OverdriveFight.TURN_WIDE, t))
	return Vector2(200.0, lerpf(146.0, 128.0, t)) + d.rotated(-PI * 0.5 * t)

func ball_draw_pos(ball: PongBall) -> Vector2:
	var p: Vector2 = _ball_pos(ball)
	return at(p.x, p.y)

func _ball_pos(ball: PongBall) -> Vector2:
	var curr := Vector2(ball.x, ball.y)
	var id: int = ball.get_instance_id()
	if not prev_balls.has(id):
		return curr
	var prev: Vector2 = prev_balls[id]
	if prev.distance_to(curr) > 16.0:
		return curr
	return prev.lerp(curr, interp_alpha)

func fake_draw_pos(fake: Dictionary) -> Vector2:
	var curr := Vector2(float(fake["x"]), float(fake["y"]))
	if not fake.has("px"):
		return at(curr.x, curr.y)
	var prev := Vector2(float(fake["px"]), float(fake["py"]))
	if prev.distance_to(curr) <= 16.0:
		curr = prev.lerp(curr, interp_alpha)
	return at(curr.x, curr.y)

func player_draw_y() -> float:
	if not fight.auto or not has_prev or absf(fight.me - prev_me) > 12.0:
		return fight.me
	return lerpf(prev_me, fight.me, interp_alpha)

func boss_draw_y() -> float:
	if not has_prev or absf(fight.them - prev_them) > 12.0:
		return fight.them
	return lerpf(prev_them, fight.them, interp_alpha)

func _is_rallying() -> bool:
	return game != null and game.state == "fight" and fight != null and not fight.over and not fight.falling and fight.pause_left <= 0.0

func burst(x: float, y: float, color: Variant, amount: int = 10, vel: float = 70.0) -> void:
	preload("renderer/feedback.gd").burst(self, x, y, color, amount, vel)

func add_debris(x: float, y: float, col: String, n: int) -> void:
	preload("renderer/feedback.gd").add_debris(self, x, y, col, n)

func add_crack(x: float, y: float, col: String, p: int) -> void:
	preload("renderer/feedback.gd").add_crack(self, x, y, col, p)

func add_word(t: String, col: String = "#d6f8ff", s: float = 3.0, y: float = 78.0) -> void:
	preload("renderer/feedback.gd").add_word(self, t, col, s, y)

func floor_hit(x: float, y: float, power: float) -> void:
	preload("renderer/feedback.gd").floor_hit(self, x, y, power)

func bang(x: float, y: float, col: String, p: int = 1, impact: bool = false) -> void:
	preload("renderer/feedback.gd").bang(self, x, y, col, p, impact)

func game_delta(delta: float) -> float:
	return preload("renderer/feedback.gd").game_delta(self, delta)

func run_blasts() -> Array[String]:
	return preload("renderer/feedback.gd").run_blasts(self)

func step_visuals(dt: float) -> void:
	if game != null and game.state == "start":
		preload("renderer/menu_ribbon.gd").step(self, dt)
	hud_kick = maxf(0, hud_kick - dt)
	recoil *= exp(-dt * 31)
	preload("renderer/feedback.gd").step_visuals(self, dt)

func _process(dt: float) -> void:
	step_visuals(dt)
	if fight != null: # real time, also while a hit freezes the game (arcade.js frame)
		fight.shake = maxf(0.0, fight.shake - dt)

# arcade.js frame(): the whole cabinet takes the hits. x, y = push in game pixels, z = zoom, w = turn.
# The input transform ignores shake. Keep the rendered targets on their judgement coordinates.
func _mapper_targets() -> bool:
	if fight == null or fight.ai_id != "mapper" or not fight.cheats.has("mapper"):
		return false
	if fight._s20_active() or fight.cheats.mapper.is_rx_active():
		return true
	for ball in fight.balls:
		if ball.meta.has("mapper_rail") or ball.meta.has("mapper_path"):
			return true
	return false

func box_move() -> Vector4:
	var boss: bool = fight != null and fight.boss
	var mc: MapperCheat = fight.cheats.get("mapper", null) as MapperCheat if fight != null else null
	if _mapper_targets():
		return Vector4(0.0, 0.0, 1.0, 0.0)
	var m: float = minf(1.0, (fight.shake if fight != null else 0.0) * 4.0) * (13.0 if boss else 10.0) / 4.43 # 4.43 CSS px per game pixel in full screen
	# Intentional (owner): the picture never moves with the bass on the menu, the shop and the pages. It made him sick.
	var zoom: float = j_beat * (0.013 if boss else 0.005) if backdrop.is_empty() and (game == null or game.save.fx_pulse) else 0.0
	if mc != null and backdrop.is_empty() and (game == null or game.save.fx_pulse):
		zoom += mc.kiai_level(fight) * 0.0045
	var k: float = float(game.save.fx_shake) / 100.0 if game != null else 1.0
	if fx_budget.reduce_motion:
		k = 0.0 # V2-D08: reduce motion removes every shake (budget, cheats, punch, tilt)
	return Vector4(((randf() - 0.5) * m + recoil.x) * k, ((randf() - 0.5) * m + recoil.y) * k, 1.0 + j_punch * 0.05 * k + zoom, deg_to_rad(j_tilt * 1.3) * k)

func event(ev: Dictionary) -> void:
	if fight != null:
		var d: Dictionary = ev.data
		if fight.refit != null and game.reworks.room != null:
			game.reworks.room.event(ev.kind, d)
		if ev.kind in ["goal", "heart_lost", "phase"] or d.get("smash", false) or d.get("major", false):
			hud_kick = 0.12
		if ev.kind == "goal" or d.get("smash", false) or d.get("major", false):
			recoil = Vector2((float(d.x) - 200) / 180, (float(d.y) - 146) / 160) * 2.4
	preload("renderer/feedback.gd").event(self, ev)

func _draw_menu() -> void:
	preload("renderer/main_menu.gd").draw(self)

func _tag_size(n: String) -> float:
	return preload("renderer/fight_hud.gd").tag_size(self, n)

func _draw_ladder(y: float) -> void:
	preload("renderer/results.gd").draw_ladder(self, y)

func _draw_verdict(t: String, c: String, k: float) -> void:
	preload("renderer/results.gd").draw_verdict(self, t, c, k)

# ---------- Death screen (V2-B03): cause of the last PV, almost summary, rematch prompt ----------
# Layout for the 456x256 window: the verdict plate covers y 46..246 and the title ends at y 134.
const DEATH_FADE: float = 0.6 # summary readable before the Space rematch (0.7 s) and the click retry (0.8 s)
const DEATH_HP_Y: float = 146.0
const DEATH_TRICKS_Y: float = 164.0
const DEATH_HEARTS_Y: float = 175.0
const DEATH_CAUSE_Y: float = 186.0
const DEATH_PROMPT_Y: float = 202.0
const DEATH_META_Y: float = 215.0
const DEATH_LADDER_Y: float = 228.0
const DEATH_HP_SCALE: float = 2.0
const DEATH_LINE_SCALE: float = 1.5
const DEATH_PROMPT_SCALE: float = 1.75
const DEATH_META_SCALE: float = 1.33
const DEATH_MAX_W: float = 392.0
const DEATH_TITLE_COL: String = "#c2182f"
const DEATH_HP_COL: String = "#ffe45c"
const DEATH_LINE_COL: String = "#eafcff"
const DEATH_HEARTS_COL: String = "#ff3fa4"
const DEATH_CAUSE_COL: String = "#d6f8ff"
const DEATH_PROMPT_COL: String = "#ffe45c"
const DEATH_META_COL: String = "#7f8fc0"

func death_save() -> SaveData:
	return preload("renderer/results.gd").death_save(self)

func death_action() -> String:
	return preload("renderer/results.gd").death_action(self)

func death_rematch_allowed() -> bool:
	return preload("renderer/results.gd").death_rematch_allowed(self)

func death_resume_boss() -> int:
	return preload("renderer/results.gd").death_resume_boss(self)

func death_cause_label(english: bool = false) -> String:
	return preload("renderer/results.gd").death_cause_label(self, english)

func death_record_tricks() -> int:
	return preload("renderer/results.gd").death_record_tricks(self)

func death_summary_lines(locale: PongLocale = null) -> Array[String]:
	return preload("renderer/results.gd").death_summary_lines(self, locale)

func death_prompt(locale: PongLocale = null) -> String:
	return preload("renderer/results.gd").death_prompt(self, locale)

func death_meta_line(locale: PongLocale = null) -> String:
	return preload("renderer/results.gd").death_meta_line(self, locale)

func death_seconds() -> float:
	return preload("renderer/results.gd").death_seconds(self)

func death_record(kind: String = "") -> bool:
	return preload("renderer/results.gd").death_record(self, kind)

func _draw_death_screen() -> void:
	preload("renderer/results.gd").draw_death_screen(self)

# overdrive.js:269-273

func _turn_canvas(g: Canvas2D) -> void:
	preload("renderer/fight_hud.gd").turn_canvas(self, g)

func _draw_turned_paddle(side: int, x: float, y: float, half: float, flash: float, lagged: bool) -> void:
	preload("renderer/fight_hud.gd").draw_turned_paddle(self, side, x, y, half, flash, lagged)

func _draw_turned_bars() -> void:
	preload("renderer/fight_hud.gd").draw_turned_bars(self)

# Intentional (Saya): once the field is turned the scores go to the right, so that it takes the whole height.
# Claude's side of the field is the top one, the player's the bottom one: the column follows.
const SIDE_X: float = 384.0

func _draw_side(face: String, ai_name: String, ai_col: String, mine: int, his: int) -> void:
	preload("renderer/fight_hud.gd").draw_side(self, face, ai_name, ai_col, mine, his)

func _draw_bars() -> void:
	preload("renderer/fight_hud.gd").draw_bars(self)

# Intentional (owner): nothing is written over the ball. Hints go in the top band of the field, where the ball never comes.
const BAND: float = 47.0

func tell(text: String, col: String) -> void:
	told = text
	told_col = col

func _draw_band(ids: Array[String]) -> void:
	preload("renderer/fight_hud.gd").draw_band(self, ids)

func _draw_purse() -> void:
	preload("renderer/fight_hud.gd").draw_purse(self)

func _draw_lifes() -> void:
	preload("renderer/fight_hud.gd").draw_lifes(self)

func _draw_extra_modal() -> void:
	preload("renderer/overlays.gd").draw_extra_modal(self)

func _draw_extra_rules() -> void:
	preload("renderer/overlays.gd").draw_extra_rules(self)

func _draw_hearts(left: float, y: float = 11.0) -> void:
	preload("renderer/extra_hud.gd").draw_hearts(self, left, y)

func _extra_arch_face() -> String:
	return preload("renderer/extra_hud.gd").extra_arch_face(self)

func _draw_slanted_bar(x: float, y: float, w: float, h: float, frac: float, fill_col: String, dot_col: String, lean: float = 4.0, halftone: bool = true) -> void:
	preload("renderer/extra_hud.gd").draw_slanted_bar(self, x, y, w, h, frac, fill_col, dot_col, lean, halftone)

func _draw_extra_hud(in_rx: bool) -> void:
	preload("renderer/extra_hud.gd").draw_extra_hud(self, in_rx)

func draw_extra_header(face: String, hearts: int, p_max: int, p_real_frac: float, p_vis: float, trail_fr: float) -> void:
	preload("renderer/extra_hud.gd").draw_extra_header(self, face, hearts, p_max, p_real_frac, p_vis, trail_fr)

func draw_s20_pong_hud_depart(u: float) -> void:
	preload("renderer/extra_hud.gd").draw_s20_pong_hud_depart(self, u)

func _draw_extra_bars() -> void:
	preload("renderer/extra_hud.gd").draw_extra_bars(self)

func draw_extra_stats(title: String, t_str: String, combo: int, live_sc: int, live_acc: float) -> void:
	preload("renderer/extra_hud.gd").draw_extra_stats(self, title, t_str, combo, live_sc, live_acc)

func draw_extra_progress(total: int, current: int, done_frac: float) -> void:
	preload("renderer/extra_hud.gd").draw_extra_progress(self, total, current, done_frac)

func _draw_extra_fail_menu() -> void:
	preload("renderer/results.gd").draw_extra_fail_menu(self)

func _draw_extra_end() -> void:
	preload("renderer/results.gd").draw_extra_end(self)

func _draw_overdrive_gameover(ai_name: String, ai_col: String) -> void:
	preload("renderer/results.gd").draw_overdrive_gameover(self, ai_name, ai_col)

func _is_real(b: PongBall) -> bool:
	return preload("renderer/playfield.gd").is_real(self, b)

func _mark_real(at: Vector2) -> void:
	preload("renderer/playfield.gd").mark_real(self, at)

func _draw_trio() -> void:
	preload("renderer/playfield.gd").draw_trio(self)

# What the AI says. It is under the paddles and the balls, and it fades when a ball comes near (a player could not see through it).
var _bubble_a: float = 0.0
func _draw_bubble(g: Canvas2D, top_bar: bool) -> void:
	preload("renderer/fight_hud.gd").draw_bubble(self, g, top_bar)

func _draw_top_hud(in_rx: bool) -> void:
	preload("renderer/fight_hud.gd").draw_top_hud(self, in_rx)

# The field, cheat passes and HUD share canvas state. Keep layer switches in one place.
func _draw_fight() -> void:
	const Field = preload("renderer/playfield.gd")
	const Results = preload("renderer/results.gd")
	var g: Canvas2D = canvas
	gfx.in_pong = true
	var glow_on: bool = game.save.fx_glow and not game.light_mode
	var ai_info: Dictionary = CheatRegistry.ai_info(fight.ai_id)
	var ai_name: String = str(ai_info["name"])
	var ai_col: String = str(ai_info["col"])
	Field.draw_room(self, g)

	# Top faces, names, scores (arcade.js:372-374)
	var eq_face: String = game.save.equipped_face if (game != null and game.save != null) else "arch-app"
	var face_key: String = eq_face
	if eq_face == "arch-app" and fight.over:
		face_key = "arch-hype" if fight.outcome == "win" else "arch-panik"
	var top_bar: bool = fight.turned < 0.5 # then it leaves by the top, and _draw_side comes from the right
	var in_rx: bool = fight.cheats.has("mapper") and bool(fight.cheats["mapper"].is_rx_active()) # osu! takes the whole screen
	var s20_pong: bool = (fight._s20_active() or fight.b01_mode) and not in_rx
	if not s20_pong:
		_draw_top_hud(in_rx)

	Field.draw_pickup(self, g)

	told = ""
	if _is_rallying():
		_draw_hits()

	Field.draw_speed_lines(self, g)
	var own_ball: bool = fight.cheats.has("mapper") and bool(fight.cheats["mapper"].draws_ball(fight))
	Field.draw_trails(self, g, own_ball)

	_draw_bubble(g, top_bar)
	Field.draw_players(self, g, ai_col, glow_on, own_ball)
	if not fight.boss:
		Results.draw_normal(self, ai_name, ai_col)
		return
	Field.draw_decoys(self, g, own_ball)

	# Active cheat custom draws + always-on lingering draws (e.g. grok hips/stuck)
	g.solid = true
	for cid in fight.active_cheat_ids():
		if fight.cheats.has(cid):
			fight.cheats[cid].draw(fight, self, now)
	for cid in fight.cheats:
		fight.cheats[cid].draw_always(fight, self, now)
	g.solid = false
	field_off()
	g.global_alpha = 1.0
	if s20_pong:
		_draw_top_hud(false)

	# Switch to HUD canvas above post-field effects (internlm pixelate / gemma phone)
	canvas = hud_canvas
	gfx = hud_gfx
	barres.gfx = hud_gfx
	barres.g = hud_canvas
	g = canvas
	for cid in fight.active_cheat_ids():
		if fight.cheats.has(cid):
			field_on()
			fight.cheats[cid].draw_post_field(fight, self, now)
			field_off()
	for cid in fight.cheats:
		if fight.cheats[cid].wide():
			field_on()
		fight.cheats[cid].draw_post_always(fight, self, now)
		field_off()
	g.global_alpha = 1.0

	preload("renderer/fight_hud.gd").draw_warnings(self, g, top_bar)

	# Intro mist & ladder (overdrive.js:310)
	if fight.intro > 0.0:
		if not fight.auto:
			EntranceScene.draw(self, fight, now)
	elif top_bar and not in_rx and not fight.extra_rush:
		g.save()
		g.translateXY(0.0, -60.0 * smoothstep(0.0, 0.5, fight.turned))
		_draw_lifes()
		g.restore()
	elif not top_bar and not fight.extra_rush:
		var left_t: int = (fight.limit(1) - fight.score[1]) if fight.boss else fight.score[0]
		var right_t: int = (fight.limit(0) - fight.score[0]) if fight.boss else fight.score[1]
		_draw_side(face_key, ai_name, ai_col, left_t, right_t)

	Results.draw_outcome(self, ai_name, ai_col)

func _draw_hits() -> void:
	preload("renderer/lighting.gd").draw_hits(self)

func _draw_juice() -> void:
	preload("renderer/lighting.gd").draw_juice(self)

# The crash or a boss entrance has the whole screen.
func on_stage() -> bool:
	return game.state == "fight" and fight != null and fight.boss and not fight.auto and (fight.building or fight.s20_intro or fight.rebooting or fight.intro > 0.3) # until the drop is heard: the arena must not show before the card of the boss

# Renders the real OverdriveFight + MapperCheat Full-Pong arena for standalone encrypted bonus duels
# so every visual system (exact CS, sliders, hit/miss pops, sparks, UR bar, combo, Kiai, shake, particles) is 100% native.
func draw_bonus_fight(b, show_ball: bool = true) -> void:
	var prev_fight: OverdriveFight = fight
	fight = b.fight
	if fight == null:
		fight = prev_fight
		return
	fight.b01_hide_ball = not show_ball
	if b.data != null and b.data.background != null:
		main_gfx.imgs["bg-mapper"] = b.data.background
		if hud_gfx != null:
			hud_gfx.imgs["bg-mapper"] = b.data.background
	_draw_fight()
	fight.b01_hide_ball = false
	fight = prev_fight

func render_frame() -> void:
	if main_canvas == null or game == null:
		return
	var nick_id: String = game.save.equipped_nick if game.save != null else "vert"
	main_gfx.locale = game.locale
	main_gfx.nick_style = nick_id
	if hud_gfx != null:
		hud_gfx.locale = game.locale
		hud_gfx.nick_style = nick_id
	canvas = main_canvas
	gfx = main_gfx
	barres.gfx = main_gfx
	barres.g = main_canvas
	salles.gfx = main_gfx
	salles.g = main_canvas
	main_canvas.begin_frame()
	if hud_canvas != main_canvas:
		hud_canvas.begin_frame()
		hud_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	if pure_canvas != null:
		pure_canvas.begin_frame()
		pure_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	# arcade.js:559 - g.setTransform(K, 0, 0, K, SIDE * K, 0); rect(0, 0, W, H, "#05060f");
	main_canvas.setTransform(1.0, 0.0, 0.0, 1.0, ArcadeGfx.SIDE, 0.0)
	lit_floor = game.state == "fight" and fight != null and game.save.fx_floor and not game.light_mode and not on_stage()
	var page: bool = game.settings.open or (game.shop != null and game.shop.open)
	backdrop = ""
	if game.bonus != null:
		game.bonus.view.draw(game.bonus, self)
		if game.shop != null and game.shop.open:
			game.shop.draw(hud_gfx, hud_canvas, barres, game.save, game.trophies, now, game.bonus.fight)
		if game.transition != null and game.transition.active:
			game.transition.draw(hud_gfx, hud_canvas, game.light_mode)
		return
	if game.save.fx_floor and not game.light_mode:
		if page or game.state == "chat":
			backdrop = "mur"
		elif game.state == "start" or fight == null:
			backdrop = "menu"
	main_gfx.on_wall = backdrop == "mur"
	if hud_gfx != null:
		hud_gfx.on_wall = main_gfx.on_wall
	if not backdrop.is_empty():
		pass # the wall or the city is already there
	elif lit_floor:
		if fight.turned <= 0.0: # turned, the field takes the whole height
			gfx.rect(0.0, 0.0, ArcadeGfx.W, 46.0, "#05060f")
			gfx.rect(0.0, 246.0, ArcadeGfx.W, 10.0, "#05060f")
	else:
		gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#05060f")
	var result_visible: bool = game.result.open or (game.maps.open and not game.maps.done.is_empty() and not game.maps.covers() and not game.result.score.is_empty())
	if backdrop == "mur" and page: # nothing shows through any more
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.state == "chat" and game.chat != null:
		game.chat.draw(gfx, main_canvas, now, fx_rng)
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.state == "start" or fight == null:
		_draw_menu()
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif game.loader.open or result_visible or (game.maps.open and game.maps.covers()): # the song is picked in the middle of a run: the maps are drawn over everything, below
		if result_visible:
			fight.cheats["mapper"]._draw_back(gfx, canvas, 0.0, 0)
			canvas.copy_strips.clear() # the broken floor must not displace the result above it
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
	elif on_stage(): # nothing of the match shows under it, so it is not drawn
		canvas = hud_canvas
		gfx = hud_gfx
		barres.gfx = hud_gfx
		barres.g = hud_canvas
		if fight.building:
			CrashScene.draw(self, fight)
		elif fight.s20_intro:
			CrashScene.draw_s20_intro(self, fight, now)
		elif fight.rebooting:
			CrashScene.draw_reboot(self, fight)
		else:
			EntranceScene.draw(self, fight, now)
	else:
		_draw_fight()
		if game.maps.open: # the end of the first map, while the maps come in over it
			canvas = hud_canvas
			gfx = hud_gfx
			barres.gfx = hud_gfx
			barres.g = hud_canvas
	if backdrop != "mur" and not result_visible and not game.loader.open:
		_draw_juice()
	if pause_open and not (backdrop == "mur" and page):
		_draw_pause()
	if game.settings.open:
		game.settings.draw(gfx, canvas, game.save, game.is_fullscreen(), now, game.debug_mode)
	if game.gate.open:
		game.gate.draw(hud_gfx, hud_canvas, now)
	if menu_info_modal:
		_draw_credits()
	if result_visible:
		game.result.draw(hud_gfx, hud_canvas)
	if game.loader.open:
		game.loader.draw(hud_gfx, hud_canvas, game.light_mode)
	elif game.maps.open:
		game.maps.draw(gfx, canvas, j_glow, func(k: float, land: Vector2) -> void: EntranceScene.draw(self, fight, now, k, land))
	elif game.maps.veil > 0.0 and not game.result.open:
		game.maps.draw_picture(canvas, gfx, MapSelect._ease(game.maps.veil))
	if game.shop != null and game.shop.open:
		game.shop.draw(hud_gfx, hud_canvas, barres, game.save, game.trophies, now, fight, lamp)
	if game.trophies != null and not on_stage():
		# Keep notifications away from the top controls and the shop tabs.
		var toast_y := 210.0 if game.shop != null and game.shop.open else 4.0
		if game.state == "start" and not page:
			toast_y = preload("renderer/menu_layout.gd").TOAST_Y
		game.trophies.draw_toasts(hud_gfx, hud_canvas, toast_y)
	if volume_note_t > 0.0 and not volume_note_text.is_empty():
		gfx.plate(volume_note_text, 200.0, 14.0, ArcadeGfx.N["cy"])
	if show_mute_prompt:
		gfx.plate("CLIQUE POUR LE SON", 200.0, 52.0 if game.state == "fight" else 194.0, ArcadeGfx.P["sun"])
	if game.transition != null and game.transition.active:
		game.transition.draw(hud_gfx, hud_canvas, game.light_mode)
	if game.mobile_input != null:
		game.mobile_input.draw_overlay(hud_gfx, hud_canvas, game)

func _draw_credits() -> void:
	preload("renderer/overlays.gd").draw_credits(self)

func _draw_pause() -> void:
	preload("renderer/overlays.gd").draw_pause(self)

func fill_eclat_uniforms(pipeline: EclatPipeline) -> void:
	preload("renderer/lighting.gd").fill_eclat_uniforms(self, pipeline)

func _trace(pipeline: EclatPipeline) -> void:
	preload("renderer/lighting.gd").trace(self, pipeline)

func _light_floor(pipeline: EclatPipeline) -> void:
	preload("renderer/lighting.gd").light_floor(self, pipeline)
