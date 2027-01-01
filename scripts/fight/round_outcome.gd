extends RefCounted

const Schedule = preload("boss_schedule.gd")
const REVIVAL_SEC: float = 3.4
const KNOCKOUT_SEC: float = 2.8
const HEART_LOSS_SEC: float = 1.0

static func new_hello(state: OverdriveFight) -> void:
	state.hello = EntranceJokes.pick(state.ai_id, state.locale != null and state.locale.english, state.extra_rng, state.hello)

static func pick_joke(state: OverdriveFight, when: String, fallback: String, who_override: String) -> String:
	var loc: PongLocale = state.locale if state.locale != null else PongLocale.new()
	var bags: Dictionary = state.save_data.joke_bags if state.save_data != null else {}
	var who: String = who_override if not who_override.is_empty() else state.ai_id
	var j: String = loc.pick_joke(who, when, bags, state.extra_rng)
	return j if not j.is_empty() else fallback

static func speak(state: OverdriveFight, when: String) -> void:
	if state.over or state.intro > 0.0:
		return
	var line: String = state._pick_joke(when)
	if not line.is_empty():
		state.talk = {"t": line, "left": 2.4}

static func finish_over(state: OverdriveFight) -> void:
	state.handled = true
	state.active = 0.0
	state.soon = 0.0
	state.soon_ids.clear()
	state._clear_all_cheats()
	var won_now: bool = state.score[0] >= state.limit(0)
	state.last_quote = state._pick_joke("lose" if won_now else "win", state.last_quote)
	state.nix_quote = state._pick_joke("win" if won_now else "lose", state.nix_quote, "linux")
	if state.b01_mode:
		state.outcome = "win" if won_now else "lose"
		return
	if not state.boss:
		var won_normal: bool = state.score[0] >= state.limit(0)
		state.outcome = "win" if won_normal else "lose"
		if state.save_data != null:
			if state.score[0] > state.save_data.best_pong:
				state.save_data.best_pong = state.score[0]
			if won_normal:
				state.save_data.earned_level(state.level_idx)
				if state.save_data.open_level(state.level_idx + 1):
					state._event("level_unlocked", {"level": state.level_idx + 1})
				state.save_data.set_level(state.level_idx + 1)
			else:
				state.save_data.write_save()
		state._event(state.outcome)
		return

	if state.score[0] >= state.limit(0):
		_boss_defeated(state)
	else:
		_player_defeated(state)

static func _boss_defeated(state: OverdriveFight) -> void:
	var rises: bool = not state.extra_rush and (state.forced_revival == 1 or (state.forced_revival != 0 and not state.revived and state.extra_rng.next() < OverdriveFight.CHEH))
	if not state.revived and rises:
		state.revived = true
		state.over = false
		state.rising = true
		state.pause_left = REVIVAL_SEC
		state.say("get_up", REVIVAL_SEC)
		state._event("revive_pending")
	elif state.run_mode and state.boss_round < state.order_ids.size() - 1:
		state.beaten += 1
		state.stage_saved_banner = 0
		if state.beaten % OverdriveFight.STAGE == 0:
			state.hearts = state.max_hearts
			state.stage_saved_banner = state.beaten / OverdriveFight.STAGE
			if state.uses_course_checkpoint() and state.save_data != null:
				state.save_data.save_course(state.order_ids, state.beaten)
		state.over = false
		state.ko_next = true
		state.pause_left = KNOCKOUT_SEC
		state._event("boss_ko", {"beaten": state.beaten, "stage": state.stage_saved_banner})
	else:
		state.beaten = state.boss_round + 1
		state.won_all = true
		state.outcome = "win"
		state.end_t = 0.0
		if state.extra_rush:
			var win_res: Dictionary = state.extra_score.finalize(true, state.hearts, state.extra_stage)
			if state.save_data != null and not state.own_course:
				state.save_data.secret["extra"] = true
				if not MapPack.current.is_empty() and MapPack.current == MapPack.final_boss_key():
					state.save_data.secret["sys_404_clear"] = true
				state.extra_score.new_record = state.save_data.record_extra(win_res)
				state.save_data.write_save()
		elif state.run_mode and not state.beta and not state.trial and state.save_data != null:
			if not state.own_course:
				if state.uses_course_checkpoint():
					state.save_data.clear_course()
				state.save_data.secret["pro" if state.pro else "won"] = true # a win in the debug app does not open PRO in his real game
			state.save_data.write_save()
		state._event("win")

static func _player_defeated(state: OverdriveFight) -> void:
	state.hearts -= 1
	state.deaths += 1
	if state.extra_rush:
		state.extra_score.on_death()
		if state.cheats.has("mapper"):
			state.cheats["mapper"].osu["combo"] = 0
	if state.save_data != null:
		state.save_data.deaths = state.deaths
	if state.hearts > 0:
		state.over = false
		state.falling = true
		state.pause_left = HEART_LOSS_SEC
		state.end_t = 0.0
		state.say("heart_lost", HEART_LOSS_SEC)
		if state.save_data != null:
			state.save_data.write_save()
		state._event("heart_lost", {"hearts": state.hearts})
	else:
		state.outcome = "lose"
		state.end_t = 0.0
		state.last_quote = state._pick_joke("gameover", state.last_quote)
		if state.extra_rush:
			var lose_res: Dictionary = state.extra_score.finalize(false, 0, state.extra_stage)
			if state.save_data != null and not state.own_course:
				state.extra_score.new_record = state.save_data.record_extra(lose_res)
		if state.uses_course_checkpoint() and state.save_data != null:
			state.save_data.clear_course()
		state._event("lose")

static func rise(state: OverdriveFight) -> void:
	state.rising = false
	state.handled = false
	state.score[0] = roundi(float(state.limit(0)) * 0.7) # Intentional (owner, 2026-12-26): the player keeps the HP they had, or the revival does not matter
	state.life[1] = 0.3
	state.pot.clear()
	state.balls.clear()
	state.rally = 0
	state.chain = 0
	state.gift = {}
	state.eye = null
	state.revert_available = false
	state.stolen = 0.0
	state.rest = 1.2
	state.me = 146.0
	state.them = 146.0
	state.first = 1
	state.serve(state.first)
	state.hold = 0.8
	state._event("revived", {"score": state.score[0]})

# overdrive.js retry(): the same boss comes back after a click, never by itself.
static func resume_after_death(state: OverdriveFight) -> void:
	if state.falling and state.end_t >= 0.8:
		state._retry()

# V2-B03: fast Space rematch (same boss, card skipped, <= 1.5 s) ONLY when hearts remain (never at 0 hearts).
static func rematch(state: OverdriveFight) -> bool:
	if not state.falling or state.hearts <= 0 or state.end_t < OverdriveFight.REMATCH_DELAY or state.extra_rush:
		return false
	state._retry(true)
	return true

static func retry(state: OverdriveFight, fast: bool = false) -> void:
	state._reset_fight_metrics()
	state.falling = false
	state.handled = false
	state.over = false
	if fast:
		state.pause_left = 0.0
	if state.ai_id == "suno":
		state.suno_tk += 1
		var next_song: String = "move" if state.extra_rush else MusicBank.song_for_round(state.order_ids, state.boss_round, state.from_round, state.beta, state.suno_tk)
		if next_song != state.song_name:
			state._load_song(next_song, 0.0)
			state.emit_song_jump(state.song_name, 0.0)
	if state.extra_rush:
		state.score = [state.extra_stage * OverdriveFight.EXTRA_STAGE_HP, 0]
		state.life = [1.0, clampf(1.0 - float(state.score[0]) / float(state.limit(0)), 0.0, 1.0)]
		state._reset_extra_hp()
		state.extra_score.on_map_retry()
	else:
		state.score = [0, 0]
		state.life = [1.0, 1.0]
	state.end_t = 0.0
	state.talk = {}
	state.pot.clear()
	state.cur_path.clear()
	state.map_after = false
	if not state.extra_rush:
		state.maps_played.clear()
		state.extra_stage = 0
	state.extra_switching = false
	state._reset_extra_hp()
	state.rage = state.extra_rush
	state.revived = false
	state.bot = 382.0 * (1.06 if state.pro else 1.0)
	state.cap = 415.0
	state.revert_available = state.get_rank() > 1 and not CheatRegistry.is_locked(state.ai_id)
	state.stolen = 0.0
	state.aimbot = 0
	state._clear_all_cheats()
	state.active = 0.0
	state.soon = Schedule.FIRST_ATTACK_DELAY_SEC if state.extra_rush else 0.0
	state.soon_ids.clear()
	if state.extra_rush:
		state.soon_ids.assign(["mapper"])
	state.dropped = state.song_time >= state.drop_time
	state.rest = Schedule.initial_rest_sec(state)
	if state.ai_id == "mapper":
		state.soon = Schedule.FIRST_ATTACK_DELAY_SEC
		state.soon_ids = [state.ai_id]
	state.me = 146.0
	state.them = 146.0
	state.speed = 0.0
	state.rally = 0
	state.chain = 0
	state.row = 0
	state.gift = {}
	state.eye = null
	state.wait = 4.0
	state.hit = [0.0, 0.0]
	state.big = [0.0, 0.0]
	state.first = 1
	state.serve(state.first)
	state._calm_down()
	var is_osu_route: bool = state.extra_rush or state.ai_id == "mapper"
	if is_osu_route:
		# osu!/Extra retries must never fall back to the Smash-style Pong boss card;
		# ModeLauncher consumes `pending_retry_transition` to run the unified glitch placeholder.
		state.building = false
		state.opening = false
		state.intro = 0.0
		state.intro_len = 0.0
		state.intro_beat = 2
		if state.extra_rush and not MapPack.final_boss_key().is_empty() and MapPack.current == MapPack.final_boss_key():
			state.pending_retry_transition = "s20_fail_retry"
			state._load_song("move", 0.0, false)
			state.emit_song_jump("move", 0.0)
			if state.cheats.has("mapper"):
				state.cheats["mapper"].start_final_boss_song(state)
		else:
			state.pending_retry_transition = "extra_fail_retry" if state.extra_rush else "mapper_fail_retry"
			state._load_song(state.song_name, -1.0, false)
		state.dropped = true
	else:
		state.intro = 0.0 if fast else 1.8 # the short version: boss and name are already there; fast rematch skips it
		state.intro_len = 3.0
		state.intro_beat = 2
		state._new_hello()
	state._event("retry", {"hearts": state.hearts, "osu_route": is_osu_route, "fast": fast})
