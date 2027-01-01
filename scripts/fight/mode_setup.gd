extends RefCounted

const Schedule = preload("boss_schedule.gd")

# Setup normal 5-level Pong match (arcade.js:302-308).
static func setup_normal(state: OverdriveFight, lv_index: int, opponent_id: String) -> void:
	state._reset_fight_metrics()
	state.s20_standalone = false
	state.boss = false
	state.run_mode = false
	state.pro = false
	state.beta = false
	state.extra_rush = false
	state.extra_stage = 0
	state.extra_maps_total = 1
	state.extra_switching = false
	state.level_idx = clampi(lv_index, 0, ArcadeGfx.LEVELS.size() - 1)
	var lv: Dictionary = ArcadeGfx.LEVELS[state.level_idx]
	state.level_name = str(lv["n"])
	state.level_col = str(lv["c"])
	state.calm = float(lv.get("calm", 170.0))
	state.bot = float(lv["bot"])
	state.cap = float(lv.get("cap", 380.0))
	state.spite = float(lv["spite"])
	state.miss = float(lv["miss"])
	state.step_gain = float(lv.get("step", 24.0))
	if opponent_id.is_empty():
		var pool: Array[Dictionary] = state.save_data.crew() if state.save_data != null else ArcadeGfx.AIS.slice(0, 20)
		state.ai_id = str(pool[state.rng.next_int(pool.size())]["id"])
	else:
		state.ai_id = opponent_id
	state.song_name = "pong"
	state.intro = 1.9
	state.me = 140.0
	state.them = 140.0
	state.score = [0, 0]
	state.rally = 0
	state.chain = 0
	state.row = 0
	state.pot.clear()
	state.cur_path.clear()
	state.map_after = false
	state.maps_played.clear()
	state.over = false
	state.outcome = ""
	state.handled = false
	state.paid_awarded = false
	state.hello = state._pick_joke("start", "PRET POUR UN ECHANGE ?")
	state.serve(1)
	state.wait = 3.0

static func uses_course_checkpoint(state: OverdriveFight) -> bool:
	return state.run_mode and not (state.extra_rush or state.pro or state.beta or state.tryout or state.trial or state.own_course)

# Setup full Overdrive / ProOverdrive / BetaFight run (overdrive.js:169-197).
static func setup_run(state: OverdriveFight, save: SaveData, is_pro: bool, beta_boss_id: String) -> void:
	state.s20_standalone = false
	state.save_data = save
	state.boss = true
	state.run_mode = true
	state.pro = is_pro
	state.beta = not beta_boss_id.is_empty()
	state.extra_rush = false
	state.extra_stage = 0
	state.extra_maps_total = 1
	state.extra_switching = false
	state.osu_play_mode = "predict_normal"
	state.mapper_save_tokens = SaveData.MAPPER_SAVE_TOKENS_PER_RUN
	state.max_hearts = OverdriveFight.LIVES
	state.hearts = state.max_hearts
	state.deaths = save.deaths if save != null else 0
	state.won_all = false
	state.outcome = ""
	state.suno_tk = state.extra_rng.next_int(MusicBank.SUNO_TUBES.size())

	if state.beta:
		state.order_ids = [beta_boss_id]
		state.from_round = 0
		state.beaten = 0
	else:
		# Intentional (owner, 2026-12-27): Mapperatorinator stands outside the Overdrive run pool — she carries Mode Extra Boss Rush alone.
		var crew_list: Array[Dictionary] = save.crew() if save != null else ArcadeGfx.AIS.slice(0, 20)
		state.order_ids.clear()
		for a in crew_list:
			var aid: String = str(a["id"])
			if aid == "mapper" and state.first_boss != "mapper":
				continue
			state.order_ids.append(aid)
		# Fisher-Yates shuffle
		for i in range(state.order_ids.size() - 1, 0, -1):
			var j: int = state.extra_rng.next_int(i + 1)
			var tmp: String = state.order_ids[i]
			state.order_ids[i] = state.order_ids[j]
			state.order_ids[j] = tmp
		# Resume saved stage checkpoint (normal Overdrive only).
		if not state.pro and not state.own_course and save != null and save.course_at > 0 and not save.course_order.is_empty():
			state.order_ids.clear()
			for item in save.course_order:
				if item == "mapper" and state.first_boss != "mapper":
					continue
				state.order_ids.append(item)
			state.from_round = clampi(save.course_at, 0, maxi(0, state.order_ids.size() - 1))
			state.beaten = state.from_round
		else:
			state.from_round = 0
			state.beaten = 0
		if not state.first_boss.is_empty():
			state.order_ids.erase(state.first_boss)
			state.order_ids.push_front(state.first_boss)
		state._free_last()
	state.enter_round(state.from_round)

static func _setup_mapper(state: OverdriveFight, save: SaveData, trial: bool) -> void:
	state.s20_standalone = false
	state.save_data = save
	state.boss = true
	state.run_mode = true
	state.pro = false
	state.beta = false
	state.tryout = false
	state.trial = trial
	state.extra_rush = true

static func _reset_mapper_round(state: OverdriveFight) -> void:
	state.won_all = false
	state.outcome = ""
	state.order_ids = ["mapper"]
	state.boss_round = 0
	state.from_round = 0
	state.beaten = 0

# Each Extra map starts at full speed and owns one stage of boss HP.
static func setup_extra(state: OverdriveFight, save: SaveData, mode_override: String) -> void:
	_setup_mapper(state, save, false)
	state.extra_stage = 0
	var chosen_mode: String = mode_override if not mode_override.is_empty() else (save.osu_mode if save != null else "boss")
	# Why: Extra Rush is a Boss mode; if saved preference is "predict_normal", keep Predict Boss or raw Boss cleanly aligned.
	state.osu_play_mode = chosen_mode if chosen_mode in ["boss", "predict_boss"] else "boss"
	state.mapper_save_tokens = SaveData.MAPPER_SAVE_TOKENS_PER_RUN
	var n_play: int = MapPack.playable_list().size()
	var has_fb: bool = not MapPack.final_boss_key().is_empty()
	state.extra_maps_total = clampi(n_play + (1 if has_fb else 0), 1, OverdriveFight.EXTRA_MAX_HP / OverdriveFight.EXTRA_STAGE_HP)
	state.extra_switching = false
	state._reset_extra_hp()
	state.extra_score.reset()
	state.extra_score.begin_map("regular")
	state.forced_revival = 0
	state.max_hearts = OverdriveFight.LIVES
	state.hearts = state.max_hearts
	state.deaths = save.deaths if save != null else 0
	_reset_mapper_round(state)
	state.enter_round(0)
	state.rage = true

# Standalone encrypted SR 12 Full-Pong duel powered by the real OverdriveFight + MapperCheat engine.
# Uses zero MapPack disk slots, zero RELAX transitions, 100 boss HP, 100 player HP, and osu! stake cap = 10.
static func setup_b01(state: OverdriveFight, save: SaveData) -> void:
	_setup_mapper(state, save, true)
	state.b01_mode = true
	state.b01_hide_ball = false
	state.extra_stage = 0
	state.extra_maps_total = 1
	state.extra_switching = false
	state.osu_play_mode = "boss"
	state._reset_extra_hp()
	state.extra_score.reset()
	state.extra_score.begin_map("b01")
	state.forced_revival = 0
	state.max_hearts = 1
	state.hearts = 1
	state.deaths = 0
	_reset_mapper_round(state)
	state.ai_id = "mapper"
	state.song_name = "move"
	state.dropped = true
	state.building = false
	state.opening = false
	state.intro = 0.0
	state.intro_len = 0.0
	state.hold = 0.0
	state.wait = INF
	state.rage = true
	state.soon = 0.0
	state.soon_ids.clear()
	state.active_cheats = {"mapper": 999.0}
	if state.cheats.has("mapper"):
		var mc: MapperCheat = state.cheats["mapper"]
		mc.new_fight()
		mc.s20 = {}
		mc.rx = {}
		mc.mods = {"n": 0, "t": 0.0, "luck": false, "jump": true, "res": {}}
		mc.start(state)

# The last boss plays Liturgical Scrapyard: one that keeps its song trades places with another, not beaten yet.
# Intentional (owner): anyone can open a run, the first boss plays its own song.
static func free_last(state: OverdriveFight) -> void:
	var edge: int = state.order_ids.size() - 1
	if not CheatRegistry.keeps_song(state.order_ids[edge]):
		return
	for j in range(state.from_round if state.first_boss.is_empty() else 1, edge):
		if not CheatRegistry.keeps_song(state.order_ids[j]):
			var moved: String = state.order_ids[edge]
			state.order_ids[edge] = state.order_ids[j]
			state.order_ids[j] = moved
			return

static func enter_round(state: OverdriveFight, r: int) -> void:
	state._reset_fight_metrics()
	state.boss_round = clampi(r, 0, state.order_ids.size() - 1)
	state.ai_id = state.order_ids[state.boss_round]
	var rk: int = state.get_rank()
	var w: Dictionary = OverdriveFight.WALL[clampi(rk, 0, OverdriveFight.WALL.size() - 1)]
	state.calm = 235.0
	state.bot = 382.0 * (1.06 if state.pro else 1.0)
	state.cap = 415.0
	state.spite = 0.38
	state.miss = -5.0 - (2.0 if state.pro else 0.0)
	state.step_gain = 26.0
	var next_song: String = "move" if state.extra_rush else MusicBank.song_for_round(state.order_ids, state.boss_round, state.from_round, state.beta, state.suno_tk)
	var opens: bool = (not state.beta or state.tryout) and state.boss_round == state.from_round
	if next_song != state.song_name or not state._song_loaded or state.building != opens:
		state._load_song(next_song, -1.0, opens)
	state.score = [0, 0]
	state.life = [1.0, 1.0]
	state.pot.clear()
	state.cur_path.clear()
	state.map_after = false
	state.maps_played.clear()
	state.extra_stage = 0
	state.extra_switching = false
	state._reset_extra_hp()
	state.rage = state.extra_rush
	state.over = false
	state.handled = false
	state.falling = false
	state.rising = false
	state.ko_next = false
	state.pause_left = 0.0
	state.end_t = 0.0
	state.intro = state.drop_time - state.song_from if state.building else 3.0
	state.intro_len = 3.0
	state.intro_beat = -1
	state.opening = false
	state._calm_down()
	state._new_hello()
	state.big = [0.0, 0.0]
	state.hit = [0.0, 0.0]
	state.lag = 0.0
	state.end_stun()
	state.row = 0
	state.speed = 0.0
	state.rally = 0
	state.chain = 0
	state.me = 146.0
	state.them = 146.0
	state.talk = {}
	state.gift = {}
	state.eye = null
	state.wait = 4.0
	state._clear_all_cheats()
	state.active = 0.0
	state.soon = 0.0
	state.soon_ids.clear()
	state.aimbot = 0
	state.revert_available = rk > 1 and not CheatRegistry.is_locked(state.ai_id)
	state.stolen = 0.0
	state.blink_left = 0.0
	state.revived = false
	state.dropped = state.song_time >= state.drop_time and not state.opening
	state.rest = Schedule.initial_rest_sec(state)
	state.triche_pct = 100 if state.pro else (state.boss_round + 1) * 5
	state.first = 1
	state.serve(state.first)
	state._event("round_enter", {"round": state.boss_round, "ai_id": state.ai_id, "song": state.song_name, "from": state.song_from, "rank": rk, "gap": float(w["gap"])})
