extends RefCounted

const BAR_DROP_PER_SEC: float = 0.28
const DAMAGE_RATE_PER_SEC: float = 8.5
const HEAL_RATE_PER_SEC: float = 7.5
const MIN_BAR_SPEED_PER_SEC: float = 0.14
const SMASH_HEAL_HP: float = 6.0

static func limit(state: OverdriveFight, side: int) -> int:
	if not state.boss:
		return 9
	if state.b01_mode:
		return OverdriveFight.EXTRA_PLAYER_HP if side == 1 else OverdriveFight.B01_BOSS_HP
	if state.extra_rush:
		return OverdriveFight.EXTRA_PLAYER_HP if side == 1 else mini(OverdriveFight.EXTRA_MAX_HP, maxi(1, state.extra_maps_total) * OverdriveFight.EXTRA_STAGE_HP)
	return OverdriveFight.PLAYER_HP if side == 1 else OverdriveFight.BOSS_HP

static func sync_extra_hp_from_score(state: OverdriveFight) -> void:
	if state.score[1] != state._extra_hp_mirror:
		state.extra_hp = clampf(float(state.limit(1) - state.score[1]), 0.0, float(state.limit(1)))
		state._extra_hp_mirror = state.score[1]

static func reset_extra_hp(state: OverdriveFight) -> void:
	state.extra_hp = float(OverdriveFight.EXTRA_PLAYER_HP)
	state._extra_hp_mirror = 0
	state.extra_hp_vis = 1.0

# Rounding fractional HP must never award the fatal point before a lethal event.
static func _mirror_nonfatal_hp(state: OverdriveFight) -> void:
	state.score[1] = clampi(roundi(float(state.limit(1)) - state.extra_hp), 0, state.limit(1) - 1)
	state._extra_hp_mirror = state.score[1]

static func extra_hp_drain(state: OverdriveFight, amount: float) -> void:
	if not state.extra_rush or state.over or amount <= 0.0 or state._lazer_pong():
		return
	if state.god_mode and not state.auto:
		return
	state._sync_extra_hp_from_score()
	state.extra_hp = maxf(0.0, state.extra_hp - amount)
	_mirror_nonfatal_hp(state)

# Mode Extra osu!-style 100 HP bar: positive delta heals quickly (300/FC/smash), negative drains (100 / miss / RELAX).
# Only real fatal errors (can_kill=true: miss or goal conceded) can kill at 0 HP; passive drain and 100s never kill.
static func extra_hp_delta(state: OverdriveFight, delta: float, can_kill: bool) -> bool:
	if not state.extra_rush or state.over:
		return false
	state._sync_extra_hp_from_score()
	if delta > 0.0:
		state.extra_hp = minf(float(state.limit(1)), state.extra_hp + delta)
		_mirror_nonfatal_hp(state)
		return false
	if delta < 0.0:
		if state.god_mode and not state.auto:
			return false
		state.extra_hp = maxf(0.0, state.extra_hp + delta)
		if can_kill and state.extra_hp <= 0.0:
			state.score[1] = state.limit(1)
			state._extra_hp_mirror = state.score[1]
			state.extra_hp_vis = 0.0
			state.over = true
			state.balls.clear()
			state._event("over", {"side": 1})
			return true
		_mirror_nonfatal_hp(state)
	return false

static func extra_stage_cap(state: OverdriveFight) -> int:
	if state.b01_mode:
		return state.limit(0)
	return mini(state.limit(0), (state.extra_stage + 1) * OverdriveFight.EXTRA_STAGE_HP)

static func s20_active(state: OverdriveFight) -> bool:
	return state.extra_rush and state.cheats.has("mapper") and not state.cheats["mapper"].s20.is_empty()

# Stage 20, or any Mode Extra map once MapperCheat.LAZER_HP_ALL_MAPS is on: Pong uses the lazer bar.
static func lazer_pong(state: OverdriveFight) -> bool:
	return state.extra_rush and state.cheats.has("mapper") and state.cheats["mapper"].lazer_pong()

static func mercy(state: OverdriveFight, value: int) -> int:
	if state._s20_active():
		return 1 # Survival until the end of the song decides the final point.
	if state.extra_rush:
		var stage_cap: int = state.extra_stage_cap()
		if stage_cap < state.limit(0):
			return state.limit(0) - stage_cap # strict lock: a 75-HP phase can never drop below its floor
		return 0
	if state.boss and state.cheats.has(state.ai_id):
		return state.cheats[state.ai_id].mercy_keep(state, value)
	return 0

# Why: captures the exact live Mapperatorinator run state so spending the save token in MapSelect is lossless.
static func export_mapper_checkpoint(state: OverdriveFight, done_key: String) -> Dictionary:
	var mc_combo: int = int(state.cheats["mapper"].osu.get("combo", 0)) if state.cheats.has("mapper") else 0
	var mc_hits: Array = state.cheats["mapper"].extra_hits.duplicate() if state.cheats.has("mapper") else [0, 0, 0]
	var mc_max: int = int(state.cheats["mapper"].extra_max_combo) if state.cheats.has("mapper") else 0
	return {
		"stage": state.extra_stage,
		"maps_played": state.maps_played.duplicate(),
		"done": done_key,
		"score0": state.score[0],
		"hearts": state.hearts,
		"extra_hp": state.extra_hp,
		"combo": mc_combo,
		"extra_hits": mc_hits,
		"extra_max_combo": mc_max,
		"mode": state.osu_play_mode,
		"extra_rush": state.extra_rush,
		"extra_score": state.extra_score.to_dict(),
		"saved_at": int(Time.get_unix_time_from_system()),
	}

# Why: restores a previously saved Mapperatorinator run checkpoint and marks its single-use save token as already consumed.
static func restore_mapper_checkpoint(state: OverdriveFight, cp: Dictionary) -> void:
	state.extra_stage = clampi(int(cp.get("stage", 0)), 0, maxi(0, state.extra_maps_total - 1))
	state.maps_played.clear()
	for mk in cp.get("maps_played", []):
		state.maps_played.append(str(mk))
	state.score[0] = clampi(int(cp.get("score0", state.extra_stage * OverdriveFight.EXTRA_STAGE_HP)), 0, maxi(0, state.limit(0) - 1))
	state.hearts = clampi(int(cp.get("hearts", OverdriveFight.LIVES)), 1, state.max_hearts)
	state.extra_hp = clampf(float(cp.get("extra_hp", float(OverdriveFight.EXTRA_PLAYER_HP))), 1.0, float(OverdriveFight.EXTRA_PLAYER_HP))
	_mirror_nonfatal_hp(state)
	state.extra_hp_vis = state.extra_hp / float(state.limit(1))
	state.life = [state.extra_hp_vis, clampf(1.0 - float(state.score[0]) / float(state.limit(0)), 0.0, 1.0)]
	var saved_mode: String = str(cp.get("mode", "boss"))
	if saved_mode in SaveData.VALID_OSU_MODES:
		state.osu_play_mode = saved_mode
	if cp.get("extra_score") is Dictionary:
		state.extra_score.from_dict(cp["extra_score"])
	if state.cheats.has("mapper"):
		var mc: MapperCheat = state.cheats["mapper"]
		mc.osu["combo"] = maxi(0, int(cp.get("combo", 0)))
		var eh: Array = cp.get("extra_hits", [0, 0, 0])
		if eh.size() == 3:
			mc.extra_hits = [int(eh[0]), int(eh[1]), int(eh[2])]
		mc.extra_max_combo = maxi(0, int(cp.get("extra_max_combo", 0)))
	# Single-use token: a restored run cannot mint an infinite chain of fresh save tokens.
	state.mapper_save_tokens = 0

# Keep the fractional HP source separate from the rounded score used by Pong.
static func update_bars(state: OverdriveFight, dt: float) -> void:
	for s in range(2):
		var v: float = 1.0 - float(state.score[1 - s]) / float(state.limit(1 - s))
		state.life[s] += clampf(v - state.life[s], -BAR_DROP_PER_SEC * dt, 1.0)
	if state.extra_rush:
		var hp_target: float = clampf(1.0 - float(state.score[1]) / float(state.limit(1)), 0.0, 1.0)
		if not state._lazer_pong():
			state._sync_extra_hp_from_score()
			hp_target = clampf(state.extra_hp / float(state.limit(1)), 0.0, 1.0)
		var hp_rate: float = DAMAGE_RATE_PER_SEC if hp_target < state.extra_hp_vis else HEAL_RATE_PER_SEC
		var blended: float = lerpf(state.extra_hp_vis, hp_target, 1.0 - exp(-dt * hp_rate))
		state.extra_hp_vis = move_toward(state.extra_hp_vis, hp_target, maxf(absf(blended - state.extra_hp_vis), MIN_BAR_SPEED_PER_SEC * dt))

# Score progress is sampled before the current physics tick.
static func track_progress(state: OverdriveFight, dt: float) -> void:
	state.extra_score.tick(dt)
	if state.b01_mode:
		state.extra_score.set_pong_progress(float(state.score[0]) / float(maxi(1, OverdriveFight.B01_BOSS_HP)))
	elif not state._s20_active():
		state.extra_score.set_pong_progress(float(state.score[0] - state.extra_stage * OverdriveFight.EXTRA_STAGE_HP) / float(OverdriveFight.EXTRA_STAGE_HP))

# Stage 20 can retain events over multiple ticks. Apply each goal or paddle hit once.
static func resolve_events(state: OverdriveFight) -> void:
	if state.god_mode and not state.auto and not state.over:
		state.score[1] = 0
		state.extra_hp = float(OverdriveFight.EXTRA_PLAYER_HP)
		state._extra_hp_mirror = 0
	for ev in state.events:
		var ek: String = str(ev["kind"])
		if ek in ["goal", "paddle"] and state._s20_active():
			if ev.get("processed", false):
				continue
			ev["processed"] = true
		if ek == "talk":
			state._speak(str(ev["data"].get("when", "hit")))
		elif ek == "paddle":
			if state.extra_rush and int(ev["data"].get("side", 1)) == 0 and bool(ev["data"].get("smash", false)):
				if state._lazer_pong():
					state.cheats["mapper"].pong_smash_hp(state)
				else:
					var sm_heal: float = float(B01Hp.preset()["hp_smash"]) if state.b01_mode else SMASH_HEAL_HP
					state.extra_hp_delta(sm_heal, false) # Mode Extra / b01: landing a smash heals HP
		elif ek == "goal":
			var g_side: int = int(ev["data"].get("side", 0))
			state._speak("point" if g_side == 1 else "lost")
			if g_side == 1 and state._lazer_pong():
				state.cheats["mapper"].pong_goal_hp(state)
			if state.extra_rush:
				if state.cheats.has("mapper"):
					# Reset Hybrid Pressure + PRD guard cleanly on every goal (player or boss) so each rally starts fresh.
					var mc_reset: MapperCheat = state.cheats["mapper"]
					mc_reset.osu["goal_pressure"] = 0.0
					mc_reset.osu["fc_streak"] = 0
				if g_side == 0:
					var cur_c: int = int(state.cheats["mapper"].osu.get("combo", 0)) if state.cheats.has("mapper") else 0
					state.extra_score.on_boss_goal(state.extra_stage, cur_c, bool(ev["data"].get("fire", false)))
				else:
					if state.cheats.has("mapper"):
						var mc_g: MapperCheat = state.cheats["mapper"]
						var old_c: int = int(mc_g.osu.get("combo", 0))
						mc_g.osu["combo"] = 0
						if old_c > 2:
							state.emit_word("COMBO CASSE", "#ff3b4f", 3.0, 96.0)
							state.emit_sfx("osu_break", 120)
					state.extra_score.on_goal_conceded()
			if state.boss and g_side == 0:
				for cid in state.active_cheat_ids():
					if state.cheats.has(cid) and state.cheats[cid].outplayed(state):
						state.feat("m-" + cid)
