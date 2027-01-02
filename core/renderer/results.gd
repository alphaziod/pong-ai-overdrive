extends RefCounted

const UI = preload("res://core/renderer/console_ui.gd")

const Outcome = preload("../fight/round_outcome.gd")
const FADE_PER_SEC: float = 0.9
const RESULT_MIN_SEC: float = 1.2

static func _result_alpha(elapsed_sec: float) -> float:
	return clampf(maxf(elapsed_sec, RESULT_MIN_SEC) * FADE_PER_SEC, 0.0, 1.0)

static func fail_boxes(view: PongArenaRenderer) -> Dictionary:
	if view.fight == null or not view.fight.extra_rush or not view.fight.falling:
		return {}
	var is_fb: bool = not MapPack.final_boss_key().is_empty() and MapPack.current == MapPack.final_boss_key()
	var can_map: bool = MapPack.playable_list().size() > 1 and not is_fb
	if can_map:
		return {
			"retry": Rect2(114.0, 114.0, 172.0, 24.0),
			"other_map": Rect2(114.0, 146.0, 172.0, 24.0),
			"quit": Rect2(114.0, 178.0, 172.0, 24.0),
		}
	return {
		"retry": Rect2(114.0, 126.0, 172.0, 26.0),
		"quit": Rect2(114.0, 162.0, 172.0, 26.0),
	}

static func fail_zone(view: PongArenaRenderer, gx: float, gy: float) -> String:
	return _zone(view.fail_boxes(), Vector2(gx, gy))

static func end_boxes(view: PongArenaRenderer) -> Dictionary:
	if view.fight == null or not view.fight.boss or view.fight.outcome != "lose":
		return {}
	var can_map: bool = (view.fight.extra_rush or view.fight.ai_id == "mapper") and MapPack.list().size() > 1
	if can_map:
		return {
			"retry": Rect2(38.0, 200.0, 106.0, 22.0),
			"other_map": Rect2(150.0, 200.0, 112.0, 22.0),
			"menu": Rect2(268.0, 200.0, 94.0, 22.0),
		}
	return {
		"retry": Rect2(64.0, 200.0, 136.0, 22.0),
		"menu": Rect2(212.0, 200.0, 124.0, 22.0),
	}

static func end_zone(view: PongArenaRenderer, gx: float, gy: float) -> String:
	return _zone(view.end_boxes(), Vector2(gx, gy))

static func _zone(boxes: Dictionary, pt: Vector2) -> String:
	for k in boxes:
		if (boxes[k] as Rect2).has_point(pt):
			return str(k)
	return ""

static func wrap_lines(gfx_ref: ArcadeGfx, text: String, max_w: float, max_lines: int) -> Array[String]:
	var words: PackedStringArray = text.split(" ", false)
	var lines: Array[String] = []
	var cur: String = ""
	for w in words:
		var cand: String = w if cur.is_empty() else (cur + " " + w)
		if gfx_ref.raw_text_width(cand) <= max_w or cur.is_empty():
			cur = cand
		else:
			lines.append(cur)
			cur = w
	if not cur.is_empty():
		lines.append(cur)
	if lines.size() > max_lines:
		lines = lines.slice(0, max_lines)
	return lines

static func draw_ladder(view: PongArenaRenderer, y: float) -> void:
	var g: Canvas2D = view.canvas
	var total: int = view.fight.order_ids.size()
	for i in range(total):
		var a_id: String = view.fight.order_ids[i]
		var x: float = 201.0 - float(total) * 9.0 + float(i) * 18.0
		var gone: bool = i < view.fight.beaten
		var here: bool = i == view.fight.boss_round and not gone
		view.gfx.rect(x - 1.0, y - 1.0, 17.0, 17.0, ArcadeGfx.P["red"] if here else (ArcadeGfx.P["ok"] if gone else ArcadeGfx.P["line"]))
		view.gfx.rect(x, y, 15.0, 15.0, ArcadeGfx.N["ink"])
		if i <= view.fight.boss_round:
			g.global_alpha = 0.35 if gone else 1.0
			view.gfx.img("mini-" + a_id, x + 1.0, y + 1.0)
			g.global_alpha = 1.0
		else:
			view.gfx.mid("?", x + 8.0, y + 5.0, ArcadeGfx.P["muted"])
		if gone:
			for q in range(2, 13):
				view.gfx.rect(x + float(q), y + float(q), 2.0, 1.0, ArcadeGfx.P["ok"])
				view.gfx.rect(x + 13.0 - float(q), y + float(q), 2.0, 1.0, ArcadeGfx.P["ok"])

# A fully expanded run includes two paid bosses. The entrance uses the original full width.
static func _result_ladder(view: PongArenaRenderer, y: float) -> void:
	var scale := minf(1, 360.0 / maxi(1, view.fight.order_ids.size() * 18))
	view.canvas.save()
	view.canvas.translateXY(200, y)
	view.canvas.scaleXY(scale, scale)
	view.canvas.translateXY(-200, -y)
	view._draw_ladder(y)
	view.canvas.restore()

static func draw_verdict(view: PongArenaRenderer, t: String, c: String, k: float) -> void:
	var gfx := view.gfx
	UI.backdrop(gfx, 0.93 * k)
	view.canvas.global_alpha = k
	UI.panel(gfx, Rect2(12, 45, 376, 179), c)
	UI.Icons.draw(view.canvas, "over" if view.fight.falling else "wins", Vector2(200, 76), 3)
	var size := minf(5, 350 / maxf(1, gfx.text_width(t)))
	gfx.mid(t, 200, 109, c, size, UI.NAVY)
	UI.horizon(gfx, 139)
	view.canvas.global_alpha = 1.0

# ---------- Death screen (V2-B03): cause of the last PV, almost summary, rematch prompt ----------

static func _tr(locale: PongLocale, s: String) -> String:
	return locale.tr_str(s) if locale != null else s

static func death_save(view: PongArenaRenderer) -> SaveData:
	if view.fight != null and view.fight.save_data != null:
		return view.fight.save_data
	if view.game != null:
		var s: Variant = view.game.get("save")
		if s is SaveData:
			return s as SaveData
	return null

# What the death screen offers: "rematch" with hearts left, "checkpoint" at 0 hearts (run lost),
# "menu" for a beta boss or a boss test, "" when it is not a death screen. Never "rematch" at 0 hearts (owner rule).
static func death_action(view: PongArenaRenderer) -> String:
	var f: OverdriveFight = view.fight
	if f == null or not f.boss or f.auto:
		return ""
	if f.falling and f.hearts > 0:
		return "rematch"
	if f.falling or f.outcome == "lose":
		return "menu" if (f.beta or not f.run_mode) else "checkpoint"
	return ""

static func death_rematch_allowed(view: PongArenaRenderer) -> bool:
	return death_action(view) == "rematch"

# Boss number the existing saved-course resume opens (setup_run resumes at save.course_at).
static func death_resume_boss(view: PongArenaRenderer) -> int:
	if death_action(view) != "checkpoint" or view.fight.pro or view.fight.own_course:
		return 1
	var s: SaveData = death_save(view)
	if s == null or s.course_at <= 0 or s.course_order.is_empty():
		return 1
	return clampi(s.course_at + 1, 1, s.course_order.size())

static func death_cause_label(view: PongArenaRenderer, english: bool = false) -> String:
	var id: String = view.fight.last_death_cause() if view.fight != null else ""
	return DeathCause.label(id, english)

# Best tricks survived against this boss (the record after death_record()).
static func death_record_tricks(view: PongArenaRenderer) -> int:
	var tricks: int = int(view.fight.death_summary().get("tricks_survived", 0)) if view.fight != null else 0
	var s: SaveData = death_save(view)
	if view.fight != null and s != null and s.records.get(view.fight.ai_id) is Dictionary:
		return maxi(tricks, int((s.records[view.fight.ai_id] as Dictionary).get("best_tricks", 0)))
	return tricks

# FR literals; a locale translates them (the renderer's gfx also does it through tr_str when drawing).
static func death_summary_lines(view: PongArenaRenderer, locale: PongLocale = null) -> Array[String]:
	var s: Dictionary = view.fight.death_summary() if view.fight != null else {"boss_hp_left": 0, "tricks_survived": 0, "hearts_left": 0}
	var hp: int = int(s.get("boss_hp_left", 0))
	var tricks: int = int(s.get("tricks_survived", 0))
	var hearts: int = int(s.get("hearts_left", 0))
	# Resolve English cause label using either explicit locale or the renderer's active locale so EN never mixes FR cause names.
	var effective_locale: PongLocale = locale if locale != null else (view.gfx.locale if view.gfx != null else null)
	var is_en: bool = effective_locale != null and effective_locale.english
	var tricks_line: String = ("TU AS SURVECU A %d TRICHE (RECORD : %d)" if tricks == 1 else "TU AS SURVECU A %d TRICHES (RECORD : %d)") % [tricks, death_record_tricks(view)]
	var hearts_line: String = "1 COEUR RESTANT" if hearts == 1 else "%d COEURS RESTANTS" % hearts
	var out: Array[String] = [
		"BOSS A %d PV PRES" % hp,
		tricks_line,
		hearts_line,
		"CAUSE : %s  -  1 PV" % death_cause_label(view, is_en),
	]
	if locale != null:
		for i in range(out.size()):
			out[i] = locale.tr_str(out[i])
	return out

static func death_prompt(view: PongArenaRenderer, locale: PongLocale = null) -> String:
	var line: String = ""
	match death_action(view):
		"rematch":
			line = "ESPACE : REJOUER CE BOSS  -  ECHAP : MENU"
		"checkpoint":
			line = "ESPACE : REPRISE AU BOSS %d  -  ECHAP : MENU" % death_resume_boss(view)
		"menu":
			line = "ESPACE : RETOUR AU MENU  -  ECHAP : MENU"
	return _tr(locale, line)

static func death_meta_line(view: PongArenaRenderer, locale: PongLocale = null) -> String:
	if view.fight == null:
		return ""
	return _tr(locale, "MORT N %d  -  BOSS %d / %d" % [view.fight.deaths, view.fight.boss_round + 1, view.fight.order_ids.size()])

static func death_seconds(view: PongArenaRenderer) -> float:
	return maxf(0.0, view.now - view.death_attempt_at) if view.death_attempt_clock else 0.0

# One record_result per lost heart ("heart_lost" or "lose"); trial, tryout and debug runs never write records.
static func death_record(view: PongArenaRenderer, _kind: String = "") -> bool:
	var f: OverdriveFight = view.fight
	if f == null or not f.boss or f.auto or not f.run_mode or view._death_recorded == f.deaths:
		return false
	if f.trial or f.tryout or f.own_course:
		return false
	var s: SaveData = death_save(view)
	if s == null:
		return false
	view._death_recorded = f.deaths
	var summary: Dictionary = f.death_summary()
	view.death_broken_records = s.record_result(f.ai_id, int(summary.get("boss_hp_left", 0)), int(summary.get("tricks_survived", 0)), death_seconds(view), false)
	view.death_record_count += 1
	return true

static func draw_death_screen(view: PongArenaRenderer) -> void:
	var lines: Array[String] = death_summary_lines(view)
	var cols: Array[String] = [PongArenaRenderer.DEATH_HP_COL, PongArenaRenderer.DEATH_LINE_COL, PongArenaRenderer.DEATH_HEARTS_COL, PongArenaRenderer.DEATH_CAUSE_COL]
	var ys: Array[float] = [PongArenaRenderer.DEATH_HP_Y, PongArenaRenderer.DEATH_TRICKS_Y, PongArenaRenderer.DEATH_HEARTS_Y, PongArenaRenderer.DEATH_CAUSE_Y]
	var scales: Array[float] = [PongArenaRenderer.DEATH_HP_SCALE, PongArenaRenderer.DEATH_LINE_SCALE, PongArenaRenderer.DEATH_LINE_SCALE, PongArenaRenderer.DEATH_LINE_SCALE]
	for i in range(lines.size()):
		view.gfx.mid(lines[i], 200.0, ys[i], cols[i], scales[i], "#000000")
	var prompt: String = death_prompt(view)
	if not prompt.is_empty():
		view.gfx.mid(prompt, 200.0, PongArenaRenderer.DEATH_PROMPT_Y, PongArenaRenderer.DEATH_PROMPT_COL, PongArenaRenderer.DEATH_PROMPT_SCALE, "#000000")
	view.gfx.mid(death_meta_line(view), 200.0, PongArenaRenderer.DEATH_META_Y, PongArenaRenderer.DEATH_META_COL, PongArenaRenderer.DEATH_META_SCALE)
	_result_ladder(view, PongArenaRenderer.DEATH_LADDER_Y)

static func draw_extra_fail_menu(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	var k: float = clampf(view.fight.end_t * 1.4, 0.0, 1.0)
	g.global_alpha = 0.84 * k
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#12030b")
	g.global_alpha = k
	# Tilted osu!-style fail banner
	MapSelect._lean(g, 36.0, 34.0, 328.0, 62.0, "#1c091f", 10.0)
	MapSelect._lean(g, 36.0, 34.0, 328.0, 3.0, "#ff2f4f", 10.0)
	MapSelect._lean(g, 36.0, 93.0, 328.0, 2.0, "#ff66ab", 10.0)
	view.gfx.mid("ECHEC", 200.0, 44.0, "#ff2f4f", 4.0, "#090208")
	var life_w: String = "VIES RESTANTES" if view.fight.hearts > 1 else "DERNIERE VIE"
	view.gfx.mid("%s : %d / %d   -   MAP %d / %d" % [life_w, view.fight.hearts, view.fight.max_hearts, mini(view.fight.extra_stage + 1, view.fight.extra_maps_total), view.fight.extra_maps_total], 200.0, 77.0, "#ffd1e6")

	var fboxes: Dictionary = view.fail_boxes()
	if fboxes.has("retry"):
		var r: Rect2 = fboxes["retry"]
		var on: bool = view.fail_hot == "retry"
		MapSelect._lean(g, r.position.x - 4.0, r.position.y, r.size.x, r.size.y, "#ffffff" if on else "#00eeff", 7.0)
		view.gfx.mid("RECOMMENCER", r.get_center().x, r.position.y + r.size.y * 0.5 - 4.5, "#0b0713", 1.7)
	if fboxes.has("other_map"):
		var r2: Rect2 = fboxes["other_map"]
		var on2: bool = view.fail_hot == "other_map"
		MapSelect._lean(g, r2.position.x - 4.0, r2.position.y, r2.size.x, r2.size.y, "#ffffff" if on2 else MapSelect.PINK, 7.0)
		view.gfx.mid("AUTRE MAP", r2.get_center().x, r2.position.y + r2.size.y * 0.5 - 4.5, "#0b0713" if on2 else "#ffffff", 1.7)
	if fboxes.has("quit"):
		var r3: Rect2 = fboxes["quit"]
		var on3: bool = view.fail_hot == "quit"
		MapSelect._lean(g, r3.position.x - 4.0, r3.position.y, r3.size.x, r3.size.y, "#ffffff" if on3 else "#ff2f4f", 7.0)
		view.gfx.mid("QUITTER", r3.get_center().x, r3.position.y + r3.size.y * 0.5 - 4.5, "#0b0713" if on3 else "#ffffff", 1.7)
	view.gfx.mid("CLIC OU ESPACE : RECOMMENCER   -   ECHAP : QUITTER", 200.0, 218.0, "#a892b8")
	g.global_alpha = 1.0

static func draw_extra_end(view: PongArenaRenderer) -> void:
	var g: Canvas2D = view.canvas
	var won: bool = view.fight.outcome == "win"
	var k: float = _result_alpha(view.fight.end_t)
	if won:
		_draw_extra_win(view, g, k)
	else:
		_draw_extra_loss(view, g, k)
	g.global_alpha = 1.0

static func _draw_extra_win(view: PongArenaRenderer, g: Canvas2D, k: float) -> void:
	var snap: Dictionary = view.fight.extra_score.final_snapshot if not view.fight.extra_score.final_snapshot.is_empty() else view.fight.extra_score.finalize(true, view.fight.hearts, view.fight.extra_stage)
	var win_sc: int = int(snap.get("score", 0))
	var win_acc: float = float(snap.get("acc", 1.0))
	var win_gr: String = str(snap.get("grade", "S"))
	var win_t: float = float(snap.get("time", 0.0))
	var win_hits: Array = snap.get("hits", [0, 0, 0])
	var win_max: int = int(snap.get("max", 0))
	var win_deaths: int = int(snap.get("deaths", 0))
	var gr_col: String = ArcadeGfx.P["sun"] if win_gr in ["SS", "S"] else ("#3dffb0" if win_gr == "A" else ("#7fb8ff" if win_gr == "B" else "#ff66ab"))
	g.global_alpha = 0.88 * k
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#090410")
	g.global_alpha = k
	MapSelect._lean(g, 18.0, 18.0, 364.0, 220.0, "#170924", 10.0)
	MapSelect._lean(g, 18.0, 18.0, 364.0, 3.0, "#ff0088", 10.0)
	MapSelect._lean(g, 18.0, 235.0, 364.0, 3.0, "#00eeff", 10.0)
	view.gfx.draw_text("MODE EXTRA VAINCU !", 34.0, 28.0, "#00eeff", 2.0)
	if view.fight.extra_score.new_record:
		view.gfx.right("NOUVEAU RECORD !", 368.0, 31.0, ArcadeGfx.P["sun"], 1.3)
	else:
		view.gfx.right(view.player_name, 368.0, 31.0, "#ff2a9d", 1.5)

	# Left: osu! Grade ring + Arch-chan love badge
	MapLoader.ring(g, 74.0, 108.0, 42.0, 1.0, "#381c44", 5.0)
	MapLoader.ring(g, 74.0, 108.0, 42.0, win_acc * MapSelect._out(clampf(view.fight.end_t / 0.65, 0.0, 1.0)), gr_col, 5.0)
	view.gfx.mid(win_gr, 74.0, 86.0 if win_gr.length() == 1 else 91.0, gr_col, 7.0 if win_gr.length() == 1 else 5.0, "#120418")
	view.gfx.img("arch-love", 94.0, 128.0, 24.0)
	view.gfx.mid("TEMPS  " + ExtraScore.fmt_time(win_t), 74.0, 162.0, "#00eeff")
	view.gfx.mid("%s : %d  -  %d %s" % [view.gfx.tr_str("MORTS"), win_deaths, view.fight.hearts, view.gfx.tr_str("VIES")], 74.0, 174.0, "#ffd1e6")

	# Right: giant flex SCORE + global acc + 300/100/miss
	MapSelect._lean(g, 132.0, 56.0, 236.0, 40.0, "#240d34", 8.0)
	MapSelect._lean(g, 132.0, 56.0, 236.0, 2.0, ArcadeGfx.P["sun"], 8.0)
	view.gfx.draw_text("SCORE", 144.0, 62.0, "#ffd1e6")
	view.gfx.draw_raw_text(ExtraScore.fmt_score(win_sc), 144.0, 72.0, ArcadeGfx.P["sun"] if win_sc >= 1000000 else "#ffffff", 2.5)

	MapSelect._lean(g, 132.0, 102.0, 236.0, 62.0, "#1f0d2e", 8.0)
	view.gfx.draw_text("PRECISION", 144.0, 108.0, "#decedf")
	view.gfx.draw_text("%.1f %%" % (win_acc * 100.0), 144.0, 118.0, "#ffffff", 2.0)
	view.gfx.draw_text("COMBO MAX", 244.0, 108.0, "#decedf")
	view.gfx.draw_text("%dX" % win_max, 244.0, 118.0, "#00eeff", 2.0)
	view.gfx.rect(144.0, 136.0, 212.0, 1.0, "#594156")
	for i in range(3):
		var hx: float = 148.0 + float(i) * 72.0
		view.gfx.draw_text(["300", "100", "RATES"][i], hx, 141.0, ["#91ddff", "#a9e677", "#ff8e9b"][i])
		view.gfx.draw_text(str(win_hits[i]), hx, 150.0, "#ffffff", 1.4)

	MapSelect._lean(g, 132.0, 170.0, 236.0, 32.0, "#2d0b33", 6.0)
	MapSelect._lean(g, 132.0, 170.0, 236.0, 2.0, ArcadeGfx.P["sun"], 6.0)
	view.gfx.draw_text("MODE OSU ULTIME DEBLOQUE !", 142.0, 177.0, ArcadeGfx.P["sun"])
	view.gfx.draw_text("POUR LES HARD GAMERS (BIENTOT)", 142.0, 189.0, "#ff77cc")
	view.gfx.mid("ESPACE : RETOUR AU MENU", 200.0, 216.0, "#00eeff")

static func _draw_extra_loss(view: PongArenaRenderer, g: Canvas2D, k: float) -> void:
	# Dedicated osu!-style Lose Result Screen: map artwork, giant F + 0 PP, score, global acc, 300/100/miss + Mapperatorinator mocking you!
	var pic: Texture2D = view.game.maps._tex(MapPack.current) if view.game != null and view.game.maps != null else null
	g.global_alpha = 0.94 * k
	view.gfx.rect(-ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, ArcadeGfx.H, "#090410")
	if pic != null:
		g.image_smoothing = true
		g.global_alpha = 0.30 * k
		g.draw_image(pic, -ArcadeGfx.SIDE, 0.0, ArcadeGfx.WW, 256.0)
		g.image_smoothing = false
	g.global_alpha = k

	var minfo: Dictionary = MapPack.info()
	var snap_l: Dictionary = view.fight.extra_score.final_snapshot if not view.fight.extra_score.final_snapshot.is_empty() else view.fight.extra_score.finalize(false, 0, view.fight.extra_stage)
	var hits: Array = snap_l.get("hits", [0, 0, 0])
	var acc_v: float = float(snap_l.get("acc", 0.0))
	var max_c: int = int(snap_l.get("max", 0))
	var run_sc: int = int(snap_l.get("score", 0))
	var run_t: float = float(snap_l.get("time", 0.0))

	# Top osu!-style header banner
	MapSelect._lean(g, -48.0, 6.0, 456.0, 50.0, "#211529f0", 12.0)
	MapSelect._lean(g, -48.0, 6.0, 456.0, 2.5, "#ff2f4f", 12.0)
	view.gfx.draw_raw_text(MapSelect._cut(view.gfx, str(minfo.get("title", "BEATMAP")), 305.0, 2), -8.0, 13.0, "#ffffff", 2.0)
	view.gfx.right("NOUVEAU RECORD !" if view.fight.extra_score.new_record else "ECHEC  //  MODE EXTRA", 392.0, 16.0, ArcadeGfx.P["sun"] if view.fight.extra_score.new_record else "#ff2f4f", 1.2)
	view.gfx.draw_raw_text(MapSelect._cut(view.gfx, str(minfo.get("artist", "")), 255.0), -8.0, 30.0, "#dfd2eb")
	view.gfx.right("SCORE " + ExtraScore.fmt_score(run_sc), 392.0, 30.0, ArcadeGfx.P["sun"] if run_sc >= 1000000 else "#ffffff", 1.3)
	var diff_s := "[" + MapSelect._cut(view.gfx, str(minfo.get("diff", "EXTRA")), 160.0) + "]"
	view.gfx.draw_raw_text(diff_s, -8.0, 42.0, "#ff2f4f")
	var by_s := view.gfx.tr_str("MAP PAR") + " " + str(minfo.get("mapper", ""))
	view.gfx.draw_raw_text(MapSelect._cut(view.gfx, by_s, 150.0), view.gfx.raw_text_width(diff_s) + 6.0, 42.0, "#dfd2eb")
	view.gfx.right("TEMPS " + ExtraScore.fmt_time(run_t), 392.0, 42.0, "#00eeff")

	# Left column: osu! crimson ring + giant F + bold 0 PP badge!
	MapLoader.ring(g, 66.0, 114.0, 44.0, 1.0, "#492434", 5.0)
	MapLoader.ring(g, 66.0, 114.0, 44.0, maxf(0.06, acc_v) * MapSelect._out(clampf(view.fight.end_t / 0.65, 0.0, 1.0)), "#ff2f4f", 5.0)
	view.gfx.mid("F", 66.0, 91.0, "#ff2f4f", 7.5, "#1a040c")
	MapSelect._lean(g, 18.0, 164.0, 96.0, 26.0, "#2a0a18f0", 7.0)
	MapSelect._lean(g, 18.0, 164.0, 96.0, 2.0, "#ff2f4f", 7.0)
	view.gfx.mid("0 PP", 66.0, 171.0, "#ffffff", 2.0, "#4a0818")

	# Right top card: osu! precision / max combo / map progress + 300 / 100 / miss
	MapSelect._lean(g, 130.0, 64.0, 262.0, 66.0, "#211529f0", 10.0)
	view.gfx.draw_text("PRECISION", 144.0, 71.0, "#decedf")
	view.gfx.draw_text("%.1f %%" % (acc_v * 100.0), 144.0, 81.0, "#ffffff", 2.0)
	view.gfx.draw_text("COMBO MAX", 242.0, 71.0, "#decedf")
	view.gfx.draw_text("%dX" % max_c, 242.0, 81.0, "#ffffff", 2.0)
	view.gfx.draw_text("MAP", 332.0, 71.0, "#decedf")
	view.gfx.draw_text("%d/%d" % [mini(view.fight.extra_stage + 1, view.fight.extra_maps_total), view.fight.extra_maps_total], 332.0, 81.0, "#ff66ab", 2.0)
	view.gfx.rect(142.0, 100.0, 238.0, 1.0, "#594156")
	for i in range(3):
		var hx: float = 148.0 + float(i) * 80.0
		view.gfx.draw_text(["300", "100", "RATES"][i], hx, 106.0, ["#91ddff", "#a9e677", "#ff8e9b"][i])
		view.gfx.draw_text(str(hits[i]), hx, 115.0, "#ffffff", 1.5)

	# Right middle card: Mapperatorinator popping in to mock you!
	MapSelect._lean(g, 130.0, 136.0, 262.0, 56.0, "#290c26f2", 8.0)
	MapSelect._lean(g, 130.0, 136.0, 262.0, 2.0, "#ff66ab", 8.0)
	var mcx: float = 158.0
	var mcy: float = 164.0 + sin(view.now * 9.0) * 2.2
	g.set_fill("#120518")
	g.begin_path()
	g.arc(mcx, mcy, 19.0, 0.0, TAU)
	g.fill()
	view.gfx.img("mapper", mcx - 15.0, mcy - 15.0, 30.0)
	g.set_stroke("#ff2f4f")
	g.line_width = 2.0
	g.begin_path()
	g.arc(mcx, mcy, 19.0, 0.0, TAU)
	g.stroke()
	view.gfx.img("arch-ko", 171.0, 171.0, 14.0)
	view.gfx.draw_text("MAPPERATORINATOR", 190.0, 143.0, "#ff66ab", 1.2)
	var q_lines: Array[String] = PongArenaRenderer._wrap_lines(view.gfx, "\"" + view.fight.last_quote + "\"", 194.0, 2)
	for li in range(q_lines.size()):
		view.gfx.draw_raw_text(q_lines[li], 190.0, 157.0 + float(li) * 12.0, "#ffffff")

	# Bottom osu!-style tilted action buttons: player decides afterwards to relaunch or quit!
	var eboxes: Dictionary = view.end_boxes()
	if eboxes.has("retry"):
		var r1: Rect2 = eboxes["retry"]
		var h1: bool = view.end_hot == "retry"
		MapSelect._lean(g, r1.position.x - 3.0, r1.position.y, r1.size.x, r1.size.y, "#ffffff" if h1 else "#00eeff", 6.0)
		view.gfx.mid("REJOUER", r1.get_center().x, r1.position.y + 7.0, "#0b0713", 1.4)
	if eboxes.has("other_map"):
		var r2: Rect2 = eboxes["other_map"]
		var h2: bool = view.end_hot == "other_map"
		MapSelect._lean(g, r2.position.x - 3.0, r2.position.y, r2.size.x, r2.size.y, "#ffffff" if h2 else MapSelect.PINK, 6.0)
		view.gfx.mid("AUTRE MAP", r2.get_center().x, r2.position.y + 7.0, "#0b0713" if h2 else "#ffffff", 1.4)
	if eboxes.has("menu"):
		var r3: Rect2 = eboxes["menu"]
		var h3: bool = view.end_hot == "menu"
		MapSelect._lean(g, r3.position.x - 3.0, r3.position.y, r3.size.x, r3.size.y, "#ffffff" if h3 else "#ff2f4f", 6.0)
		view.gfx.mid("MENU", r3.get_center().x, r3.position.y + 7.0, "#0b0713" if h3 else "#ffffff", 1.4)
	view.gfx.mid("ESPACE : REJOUER  -  ECHAP : MENU", 200.0, 232.0, "#a892b8")

static func draw_overdrive_gameover(view: PongArenaRenderer, ai_name: String, ai_col: String) -> void:
	var g: Canvas2D = view.canvas
	var k: float = _result_alpha(view.fight.end_t)
	UI.backdrop(view.gfx)
	g.global_alpha = k
	UI.panel(view.gfx, Rect2(12, 24, 376, 208), UI.PINK)
	UI.Icons.draw(g, "over", Vector2(52, 45), 1.5)
	view.gfx.draw_text("GAME OVER", 72, 38, UI.PINK, 3)
	var mode_lbl: String = "REFONTES" if view.fight.refit != null else "MODE TEST" if view.fight.beta else ("OVERDRIVE FULL CHEAT" if view.fight.pro else "OVERDRIVE")
	view.gfx.right(mode_lbl, 358.0, 42.0, ArcadeGfx.P["sun"] if view.fight.pro else ai_col, 1.3)

	# Mocking boss portrait + player KO badge
	var mcx: float = 76.0
	var mcy: float = 104.0 + sin(view.now * 8.5) * 2.5
	g.set_fill("#0b0510")
	g.begin_path()
	g.arc(mcx, mcy, 24.0, 0.0, TAU)
	g.fill()
	view.gfx.img(view.fight.ai_id, mcx - 18.0, mcy - 18.0, 36.0)
	g.set_stroke(ai_col)
	g.line_width = 2.2
	g.begin_path()
	g.arc(mcx, mcy, 24.0, 0.0, TAU)
	g.stroke()
	view.gfx.img("arch-ko", 94.0, 114.0, 18.0)

	# Boss roast bubble (5 custom roasts per AI!)
	view.gfx.draw_text(ai_name, 122.0, 74.0, ai_col, 1.5)
	UI.panel(view.gfx, Rect2(120, 90, 242, 42), ai_col)
	var q_lines: Array[String] = PongArenaRenderer._wrap_lines(view.gfx, "\"" + view.fight.last_quote + "\"", 226.0, 2)
	for li in range(q_lines.size()):
		view.gfx.draw_raw_text(q_lines[li], 128.0, 99.0 + float(li) * 14.0, "#ffffff")

	# Run stats + near-miss cause/tricks summary (V1-A11/V2-B03) + boss ladder
	var boss_hp_left: int = maxi(0, view.fight.limit(0) - view.fight.score[0])
	var is_en_go: bool = view.gfx != null and view.gfx.locale != null and view.gfx.locale.english
	var tricks_go: int = int(view.fight.death_summary().get("tricks_survived", 0))
	view.gfx.draw_text("BOSS %d / %d  -  PV BOSS : %d  -  MORT N %d" % [view.fight.boss_round + 1, view.fight.order_ids.size(), boss_hp_left, view.fight.deaths], 122.0, 138.0, ArcadeGfx.P["text"])
	view.gfx.draw_text("CAUSE : %s  -  1 PV" % death_cause_label(view, is_en_go), 122.0, 150.0, PongArenaRenderer.DEATH_CAUSE_COL)
	_result_ladder(view, 164.0)
	var tricks_lbl: String = ("TU AS SURVECU A %d TRICHE (RECORD : %d)" if tricks_go == 1 else "TU AS SURVECU A %d TRICHES (RECORD : %d)") % [tricks_go, death_record_tricks(view)]
	view.gfx.mid(tricks_lbl, 200.0, 184.0, PongArenaRenderer.DEATH_LINE_COL)

	var eboxes: Dictionary = view.end_boxes()
	if eboxes.has("retry"):
		UI.button(view.gfx, eboxes["retry"], "REJOUER", "#3dffb0", view.end_hot == "retry", 1.3)
	if eboxes.has("other_map"):
		UI.button(view.gfx, eboxes["other_map"], "AUTRE MAP", "#ff66ab", view.end_hot == "other_map", 1.3)
	if eboxes.has("menu"):
		UI.button(view.gfx, eboxes["menu"], "MENU", "#ff5263", view.end_hot == "menu", 1.3)
	g.global_alpha = 1.0

static func draw_normal(view: PongArenaRenderer, ai_name: String, ai_col: String) -> void:
	# Intro box (arcade.js:381 + overdrive.js:278)
	if view.fight.intro > 0.0 and not view.fight.auto:
		view.gfx.rect(0.0, 92.0, ArcadeGfx.W, 92.0, "#080a18ee")
		view.gfx.rect(0.0, 92.0, ArcadeGfx.W, 1.0, ai_col)
		view.gfx.rect(0.0, 183.0, ArcadeGfx.W, 1.0, ai_col)
		view.gfx.mid(view.fight.hello, 200.0, 169.0, ArcadeGfx.P["text"])
		view.gfx.img(view.game.save.equipped_face if view.game != null and view.game.save != null else "arch-app", 78.0, 108.0, 40.0)
		view.gfx.nick_draw(view.player_name, 98.0 - view.gfx.text_width(view.player_name) * 0.5, 153.0, 1.0, view.now)
		view.gfx.mid("VS", 200.0, 112.0, ArcadeGfx.P["acc"], 5.0, ArcadeGfx.P["dark"])
		var top_lv: int = view.menu_top_level
		for q in range(5):
			view.gfx.rect(174.0 + float(q) * 11.0, 143.0, 9.0, 5.0, view.fight.level_col if q <= view.fight.level_idx else ArcadeGfx.P["line"])
			if q > top_lv:
				view.gfx.rect(175.0 + float(q) * 11.0, 144.0, 7.0, 3.0, "#080a18")
		if view.fight.level_idx == top_lv and top_lv < ArcadeGfx.LEVELS.size() - 1:
			view.gfx.mid("GAGNE POUR DEBLOQUER LE %d" % (top_lv + 2), 200.0, 161.0, ArcadeGfx.P["muted"])
		view.gfx.mid("%d - %s" % [view.fight.level_idx + 1, view.fight.level_name], 200.0, 153.0, view.fight.level_col)
		view.gfx.img(view.fight.ai_id, 284.0, 108.0, 40.0)
		view.gfx.mid(ai_name, 304.0, 153.0, ai_col)

	if view.fight.over:
		var won_n: bool = view.fight.outcome == "win"
		var sub_n: String = "ESPACE : MESSAGES SECRETS DEBLOQUES !" if (view.fight.save_data != null and view.fight.save_data.waiting_overdrive()) else ("ESPACE : ENCORE UN  -  NIVEAU %d : %s" % [view.fight.level_idx + 1, view.fight.level_name])
		var gfx := view.gfx
		var tint := UI.MINT if won_n else UI.PINK
		UI.backdrop(gfx, 0.9)
		UI.header(gfx, "play", "PONG", tint)
		gfx.right(view.fight.level_name, 388, 6, view.fight.level_col)
		UI.panel(gfx, Rect2(36, 34, 328, 184), tint)
		var title := "TU GAGNES !" if won_n else ai_name + gfx.tr_str(" GAGNE !")
		gfx.mid(title, 200, 52, tint, minf(4, 300 / gfx.text_width(title)))
		gfx.img(view.game.save.equipped_face, 77, 89, 42)
		gfx.img(view.fight.ai_id, 281, 89, 42)
		gfx.mid("%d - %d" % [view.fight.score[0], view.fight.score[1]], 200, 100, "#ffffff", 4)
		gfx.draw_raw_text(view.player_name, 98 - gfx.raw_text_width(view.player_name) * 0.5, 137, UI.CYAN)
		gfx.mid(ai_name, 302, 137, ai_col)
		gfx.rect(50, 153, 300, 1, UI.LINE)
		_quote(gfx, view.fight.last_quote, 165, ai_col)
		_quote(gfx, view.fight.nix_quote, 191, UI.TEXT)
		UI.footer(gfx, sub_n, UI.TEXT, "ECHAP   MENU")

static func _quote(gfx: ArcadeGfx, text: String, y: float, col: String) -> void:
	var lines := wrap_lines(gfx, gfx.tr_str(text), 300, 3)
	for line in lines:
		gfx.draw_raw_text(line, 200 - gfx.raw_text_width(line) * 0.5, y, col)
		y += 8

static func draw_outcome(view: PongArenaRenderer, ai_name: String, ai_col: String) -> void:
	# End / Fallen / Revival / KO-Next screens (overdrive.js:311-315)
	if view.fight.extra_rush and not view.fight.b01_mode and (view.fight.outcome == "win" or view.fight.outcome == "lose"):
		view._draw_extra_end()
	elif view.fight.extra_rush and not view.fight.b01_mode and view.fight.falling:
		view._draw_extra_fail_menu()
	elif view.fight.falling:
		var k: float = clampf(view.fight.end_t / PongArenaRenderer.DEATH_FADE, 0.0, 1.0)
		view._draw_verdict("TU ES MORT", PongArenaRenderer.DEATH_TITLE_COL, k)
		if k >= 1.0:
			view._draw_death_screen()
	elif view.fight.rising and view.fight.pause_left < 1.7:
		UI.backdrop(view.gfx)
		UI.panel(view.gfx, Rect2(12, 44, 376, 185), UI.PINK)
		var z: float = float(5 + int(floor(fposmod(view.now * 9.0, 2.0))))
		view.gfx.mid("HAHAHA", 200.0 + float(view.fx_rng.next_int(5) - 2), 66.0 + float(view.fx_rng.next_int(3)), "#ff2f4f", z, "#000000")
		view.gfx.mid("CHEH !", 200.0 + float(view.fx_rng.next_int(5) - 2), 112.0 + float(view.fx_rng.next_int(3)), "#ffffff", z + 1.0, "#000000")
		view.gfx.img(view.fight.ai_id, 180.0 + float(view.fx_rng.next_int(5) - 2), 158.0 + absf(sin(view.now * 16.0)) * -7.0, 40.0)
		view.gfx.mid(ai_name + view.gfx.tr_str(" A RELANCE SA SESSION"), 200.0, 210.0, ArcadeGfx.P["sun"])
	elif (view.fight.ko_next or view.fight.rising) and view.fight.pause_left > 0.0: # Intentional (owner): a boss about to get up shows the same victory first
		view._draw_verdict("IA VAINCUE", ArcadeGfx.P["sun"], clampf((Outcome.KNOCKOUT_SEC - view.fight.pause_left) * 1.6, 0.0, 1.0))
		_quote(view.gfx, ai_name + " : \"" + view.fight.last_quote + "\"", 145, UI.TEXT)
		if view.fight.ko_next:
			_result_ladder(view, 176.0)
		if view.fight.ko_next and view.fight.stage_saved_banner > 0 and not view.fight.pro:
			view.gfx.plate("PALIER %d SAUVE  -  %d VIES" % [view.fight.stage_saved_banner, OverdriveFight.LIVES], 200.0, 204.0, ArcadeGfx.P["ok"])
	elif view.fight.outcome == "win":
		var k: float = _result_alpha(view.fight.end_t)
		var win_title: String = ("FULL CHEAT VAINCU" if view.fight.pro else "ANTI-CHEAT VAINCU") if view.fight.run_mode else "IA VAINCUE"
		view._draw_verdict(win_title, ArcadeGfx.P["sun"], k)
		_quote(view.gfx, ai_name + " : \"" + view.fight.last_quote + "\"", 145, UI.TEXT)
		_result_ladder(view, 176.0)
		UI.footer(view.gfx, "ESPACE   CONTINUER", UI.TEXT, "ECHAP   MENU")
	elif view.fight.outcome == "lose":
		view._draw_overdrive_gameover(ai_name, ai_col)
