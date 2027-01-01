extends RefCounted

const Feedback = preload("feedback.gd")
# Keep the uniform array aligned with the shader, padding unused slots.
const RING_SLOTS: int = 8
const MAX_WORD_WIDTH_PX: float = 420.0

static func draw_hits(view: PongArenaRenderer) -> void:
	var live: bool = view._is_rallying()
	var g: Canvas2D = view.canvas
	# Rings (arcade.js:149)
	view.gfx.light(func() -> void:
		for q in view.rings:
			var t_val: float = maxf(0.0, float(q["t"]))
			g.global_alpha = t_val * (0.22 if live else 0.8)
			g.set_stroke(q["c"])
			g.line_width = 0.6 + 2.0 * t_val
			g.begin_path()
			g.arc(float(q["x"]), float(q["y"]), maxf(0.1, float(q["r"])), 0.0, 6.2832)
			g.stroke()
	)
	g.global_alpha = 1.0

	# Cracks (arcade.js:150)
	var veil: float = 0.16 if live else 1.0
	for q in view.cracks:
		var qt: float = minf(1.0, float(q["t"]))
		var col: String = q["c"]
		for seg in q["L"]:
			var x0: float = seg[0]
			var y0: float = seg[1]
			var u: float = seg[2]
			var v: float = seg[3]
			var n: int = maxi(1, int(ceilf(maxf(absf(u - x0), absf(v - y0)))))
			for i in range(n):
				var cx: float = ArcadeGfx.px(x0 + (u - x0) * float(i) / float(n))
				var cy: float = ArcadeGfx.px(y0 + (v - y0) * float(i) / float(n))
				g.global_alpha = qt * 0.9 * veil
				g.set_fill("#ffffff")
				g.fill_rect(cx, cy, 1.0, 1.0)
				g.global_alpha = qt * 0.45 * veil
				g.set_fill(col)
				g.fill_rect(cx + 1.0, cy + 1.0, 1.0, 1.0)
	g.global_alpha = 1.0

	# Debris (arcade.js:151)
	for b in view.bits:
		g.global_alpha = minf(1.0, float(b["t"]) * 2.5) * (0.6 if live else 1.0)
		view.gfx.rect(float(b["x"]), float(b["y"]), float(b["z"]), float(b["z"]), b["c"])
	g.global_alpha = 1.0

	# Sparks (arcade.js:75, 380)
	for p in view.particles:
		var sz: float = 2.0 if float(p["t"]) > 0.3 else 1.0
		view.gfx.rect(float(p["x"]), float(p["y"]), sz, sz, p["c"])

	# Outlined pop words (arcade.js:152)
	for w in view.pop_words:
		var a: float = float(w["a"])
		var base_s: float = float(w["s"])
		var s: float = base_s + 2.0 if a < 0.07 else (base_s + 1.0 if a < 0.13 else base_s)
		var wy: float = float(w["y"]) - ((a - 0.45) * 60.0 if a > 0.45 else 0.0)
		g.global_alpha = maxf(0.0, (Feedback.WORD_LIFETIME_SEC - a) / 0.35) if a > 0.5 else 0.95
		if live: # big letters on the floor
			g.global_alpha *= 0.3
			var big: float = base_s + 2.0
			while big > 1.0 and view.gfx.text_width(w["t"], big) > MAX_WORD_WIDTH_PX: # a long name never runs off the screen
				big -= 1.0
			view.gfx.mid(w["t"], 200.0, 146.0 - 2.5 * big, w["c"], big)
			continue
		for off in [[-1.0, 0.0], [1.0, 0.0], [0.0, -1.0], [0.0, 1.0]]:
			view.gfx.mid(w["t"], 200.0 + float(off[0]) * s * 0.7, wy + float(off[1]) * s * 0.7, ArcadeGfx.N["nv"], s)
		view.gfx.mid(w["t"], 201.0, wy + 1.0, w["c"], s)
		view.gfx.mid(w["t"], 200.0, wy, "#ffffff" if a < 0.1 else ArcadeGfx.lighter(w["c"], 1.25), s)
	g.global_alpha = 1.0

static func draw_juice(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	if not view._is_rallying():
		view._draw_hits()

	# Screen flash (arcade.js:153). Never in DeepSeek's night: it would blind the player.
	var by_night: bool = view.fight != null and view.fight.cheats.has("deepseek") and float(view.fight.cheats["deepseek"].dark) > 0.0
	if view.j_flash > 0.0 and not by_night:
		g.global_alpha = view.j_flash * (0.35 if view._is_rallying() else 1.0)
		view.gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, view.j_col)
		g.global_alpha = 1.0

	# The edges beat with the bass (arcade.js:155)
	var edges: float = view.j_beat if view.backdrop.is_empty() else view.j_glow
	if edges > 0.05 and not by_night and (view.fight == null or view.fight.refit == null):
		view.gfx.light(func() -> void:
			for i in range(5):
				var k: float = float(i) * 2.0
				g.global_alpha = edges * 0.09 * (5.0 - float(i)) / 5.0
				view.gfx.rect(0.0, k, ArcadeGfx.W, 2.0, ArcadeGfx.N["cy"])
				view.gfx.rect(0.0, ArcadeGfx.H - k - 2.0, ArcadeGfx.W, 2.0, ArcadeGfx.N["mg"])
				view.gfx.rect(k - ArcadeGfx.SIDE, 0.0, 2.0, ArcadeGfx.H, ArcadeGfx.N["cy"])
				view.gfx.rect(ArcadeGfx.W + ArcadeGfx.SIDE - k - 2.0, 0.0, 2.0, ArcadeGfx.H, ArcadeGfx.N["mg"])
		)
		g.global_alpha = 1.0

	# Impact frame (arcade.js:154)
	if view.j_frame > 0.0 and not by_night and not view._is_rallying():
		g.save()
		g.composite = "difference"
		view.gfx.rect(0.0, 0.0, ArcadeGfx.W, ArcadeGfx.H, "#6a6a6a")
		g.restore()

	# Horizontal glitch strips (arcade.js:155)
	if view.j_glitch > 0.0 and not view._mapper_targets() and not view.fx_budget.reduce_motion:
		var k: float = minf(0.25 if view._is_rallying() else 1.0, view.j_glitch * 4.0)
		var count: int = int(3.0 + k * 7.0)
		for i in range(count):
			var gy: float = float(view.fx_rng.next_int(int(ArcadeGfx.H) - 14))
			var gh: float = float(2 + view.fx_rng.next_int(12))
			var gd: float = roundf((view.fx_rng.next() - 0.5) * 34.0 * k)
			g.add_copy_strip(gy, gh, gd)
			if i % 3 == 0:
				g.global_alpha = 0.35 * k
				view.gfx.rect(0.0, gy, ArcadeGfx.W, 1.0, ArcadeGfx.N["mg"] if i % 2 != 0 else ArcadeGfx.N["cy"])
				g.global_alpha = 1.0

# Build uniform arrays for eclat.js:40-42.
static func fill_eclat_uniforms(view: PongArenaRenderer, pipeline: EclatPipeline) -> void:
	var r_arr: Array[Vector4] = []
	var start_r: int = maxi(0, view.rings.size() - RING_SLOTS)
	for i in range(RING_SLOTS):
		var idx: int = start_r + i
		if idx < view.rings.size():
			var o: Dictionary = view.rings[idx]
			r_arr.append(Vector4(float(o["x"]), float(o["y"]), float(o["r"]), maxf(0.0, float(o["t"])) * minf(9.0, float(o["max"]) * 0.11)))
		else:
			r_arr.append(Vector4.ZERO)
	var l_arr: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var c_arr: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var heat_val: float = 0.0
	var split_val: float = 0.0
	var own: bool = view.fight != null and view.fight.cheats.has("mapper") and bool(view.fight.cheats["mapper"].draws_ball(view.fight))
	if view.game != null and view.game.state == "fight" and view.fight != null:
		if not view.fight.over and view.fight.outcome.is_empty():
			for i in range(mini(3, view.fight.balls.size())):
				var b: PongBall = view.fight.balls[i]
				var pos: Vector2 = view.ball_draw_pos(b)
				l_arr[i] = Vector3(pos.x, pos.y, 0.95 if b.fire != 0 else 0.7)
				c_arr[i] = Vector3(1.0, 0.62, 0.2) if b.fire != 0 else Vector3(0.3, 0.85, 1.0)
				if own: # his cursor keeps its own pink: the light of the ball washed it out to white
					l_arr[i].z = 0.16
					c_arr[i] = Vector3(1.0, 0.3, 0.62)
		heat_val = 0.35 if view.fight.rage else 0.0
		split_val = minf(2.2, view.j_glitch * 6.0 + view.j_punch * 0.9)
		if view.fight.building and not view.game.light_mode:
			split_val += 5.0 * CrashScene.loud(view.fight.song_time - view.fight.song_from)
		elif view.fight.rebooting and not view.game.light_mode:
			split_val += 1.4
		elif view.fight.s20_intro:
			heat_val *= 1.0 - smoothstep(0.35, 1.15, view.fight.s20_intro_t)
			split_val *= 1.0 - smoothstep(0.80, 1.40, view.fight.s20_intro_t)
		var pix_on: bool = view.fight.boss and view.fight.is_cheat_active("internlm") and view.fight.cheats["internlm"].attack == "pixels" and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0
		var pix_k: float = LegacyInternLMCheat.block_size(view.fight)
		pipeline.set_pixelate(pix_on, pix_k)
		var sea: LegacyDeepSeekCheat = view.fight.cheats.get("deepseek", null) as LegacyDeepSeekCheat
		var in_dark: float = sea.night(view.fight) if sea != null and view.fight.boss and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0 else 0.0
		if view.fight.refit != null:
			in_dark = view.fight.refit.dark
			pipeline.set_night(in_dark, Vector2(-200,-200), 1, l_arr, 0.16, Vector2(view.fight.me, view.fight.them))
			split_val = minf(0.9, view.recoil.length() * 0.45) if not view.fx_budget.reduce_motion else 0.0
		else:
			pipeline.set_night(in_dark, view.at(sea.lamp().x, sea.lamp().y) if sea != null else Vector2.ZERO, sea.lamp_reach(view.fight) if sea != null else 90.0, l_arr, sea.ball_seen(view.fight) if sea != null else 0.36)
		for i in range(3): # the glow of the ball would light the whole arena
			l_arr[i].z *= 1.0 - (1.0 if view.fight.refit != null else 0.8) * in_dark
		var gemma_c: LegacyGemmaCheat = view.fight.cheats.get("gemma", null) as LegacyGemmaCheat
		var phone_on: bool = view.fight.boss and gemma_c != null and not gemma_c.phone.is_empty() and float(gemma_c.phone.get("k", 0.0)) > 0.0 and view.fight.outcome.is_empty() and not view.fight.over and view.fight.pause_left <= 0.0
		if phone_on:
			pipeline.set_phone(true, float(gemma_c.phone["k"]), float(gemma_c.phone["a"]))
		else:
			pipeline.set_phone(false)
	else:
		pipeline.set_pixelate(false, 10.0)
		pipeline.set_phone(false)
		pipeline.set_night(0.0, Vector2.ZERO, 90.0, l_arr)
	view._light_floor(pipeline)
	view._trace(pipeline)
	if view._mapper_targets() or (view.game != null and (view.game.maps.open or view.game.result.open)):
		r_arr.fill(Vector4.ZERO)
		heat_val = 0.0
		split_val = 0.0
	pipeline.update_uniforms(r_arr, l_arr, c_arr, heat_val, split_val, view.now)

# Skip lighting when a cheat masks or replaces the picture.
static func trace(view: PongArenaRenderer, pipeline: EclatPipeline) -> void:
	if not view.game.max_light or not view.lit_floor or not view.backdrop.is_empty() or pipeline.night_rect.visible or pipeline.pixelate_rect.visible or pipeline.phone_rect.visible:
		pipeline.set_rays(0.0)
		return
	var lamps := PackedVector4Array()
	if not view.fight.over and view.fight.outcome.is_empty() and view.fight.pause_left <= 0.0 and not (view.fight.cheats.has("mapper") and bool(view.fight.cheats["mapper"].draws_ball(view.fight))):
		for b in view.fight.balls:
			if lamps.size() < 4:
				var q: Vector2 = view.ball_draw_pos(b)
				lamps.append(Vector4(q.x + ArcadeGfx.SIDE, q.y, 1.0, 1.0 if b.fire != 0 else 0.0))
	while lamps.size() < 4:
		lamps.append(Vector4.ZERO)
	pipeline.set_rays(1.0, lamps)

static func light_floor(view: PongArenaRenderer, pipeline: EclatPipeline) -> void:
	if view.fight != null and view.fight.refit != null:
		pipeline.set_floor("")
		return
	if not view.backdrop.is_empty():
		pipeline.set_floor(view.backdrop, null, Color("#a99cff"), true)
		pipeline.light_floor({
			"t": fmod(view.now, 600.0), "beat": view.j_glow, "rage": 0.0, "bars": Vector4(-999.0, 1.0, -999.0, 1.0),
			"balls": PackedVector4Array([Vector4(view.lamp.x, view.lamp.y, 0.9, 0.0), Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]),
			"turn_x": Vector3(1.0, 0.0, 0.0), "turn_y": Vector3(0.0, 1.0, 0.0),
		})
		return
	if not view.lit_floor:
		pipeline.set_floor("")
		view._path.clear()
		view.floor_hits.clear()
		return
	if view.fight.boss:
		pipeline.set_floor(view.fight.ai_id, view.gfx.get_img("bg-mapper" if view.fight.ai_id == "mapper" else view.fight.ai_id), Color(str(CheatRegistry.ai_info(view.fight.ai_id)["col"])), view.fight.turned > 0.0)
		if view.fight.ai_id == "suno": # one arena for each song
			pipeline.light_floor({"song": MusicBank.SUNO_OWN.find(view.fight.song_name)})
	else:
		pipeline.set_floor("think_%d" % (view.fight.level_idx + 1), null, Color(view.fight.level_col))
	var back: Transform2D = Transform2D.IDENTITY # from the picture to the pattern of the floor
	if view.fight.turned > 0.0:
		var t: float = smoothstep(0.0, 1.0, view.fight.turned)
		back = (Transform2D(0.0, Vector2(200.0, lerpf(146.0, 128.0, t))) * Transform2D(-PI * 0.5 * t, Vector2.ZERO) * Transform2D(Vector2(lerpf(1.0, OverdriveFight.TURN_LOW, t), 0.0), Vector2(0.0, lerpf(1.0, OverdriveFight.TURN_WIDE, t)), Vector2.ZERO) * Transform2D(0.0, Vector2(-200.0, -146.0))).affine_inverse()
	var lamps := PackedVector4Array()
	var trail := PackedVector4Array()
	var marks := PackedVector4Array()
	var live: bool = not view.fight.over and view.fight.outcome.is_empty() and view.fight.pause_left <= 0.0
	if live:
		for b in view.fight.balls:
			if lamps.size() < 4:
				var q: Vector2 = back * view.ball_draw_pos(b)
				lamps.append(Vector4(q.x, q.y, 1.25 if b.fire != 0 else 1.0, 1.0 if b.fire != 0 else 0.0))
	if not lamps.is_empty():
		view._path.append(Vector3(lamps[0].x, lamps[0].y, view.now))
	while view._path.size() > 1 and view.now - view._path[0].z > 0.7:
		view._path.pop_front()
	for i in range(4):
		var then: Vector4 = Vector4.ZERO
		for q in view._path:
			if view.now - q.z >= 0.15 * float(i + 1):
				then = Vector4(q.x, q.y, 1.0, 0.0)
			else:
				break
		trail.append(then)
	for h in view.floor_hits:
		var on: Vector2 = back * Vector2(h.x, h.y)
		marks.append(Vector4(on.x, on.y, h.z, h.w))
	while lamps.size() < 4:
		lamps.append(Vector4.ZERO)
	while marks.size() < 6:
		marks.append(Vector4(-999.0, -999.0, 99.0, 0.0))
	var mc_fl: MapperCheat = view.fight.cheats.get("mapper", null) as MapperCheat if view.fight.boss else null
	var floor_beat: float = maxf(view.j_beat, mc_fl.kiai_level(view.fight) * 0.62) if mc_fl != null else view.j_beat
	pipeline.light_floor({
		"t": fmod(view.now, 600.0), "beat": floor_beat, "rage": 1.0 if view.fight.rage else 0.0, "fury": clampf(float(view.fight.fury) / 4.0, 0.0, 1.0),
		"balls": lamps, "past": trail, "hits": marks,
		"bars": Vector4(view.player_draw_y(), view.fight.half(0), view.boss_draw_y(), view.fight.half(1)),
		"bars_x": Vector2((back * view.at(17.0, 146.0)).x, (back * view.at(382.0, 146.0)).x),
		"turn_x": Vector3(back.x.x, back.y.x, back.origin.x), "turn_y": Vector3(back.x.y, back.y.y, back.origin.y),
	})
