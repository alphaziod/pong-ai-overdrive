extends RefCounted

const BORROW_MIN_SEC: float = 40.0
const BORROW_JITTER_SEC: float = 10.0
const WARNING_SEC: float = 0.9
const BASE_DURATION_SEC: float = 4.0
const SEC_PER_POWER: float = 0.35
const FIRST_ATTACK_DELAY_SEC: float = 0.05

# The initial round and a retry must arm the same attack window.
static func initial_rest_sec(state: OverdriveFight) -> float:
	return 1.2 if state.pro else (2.5 if state.dropped else 99.0)

static func get_rank(state: OverdriveFight) -> int:
	if state.pro:
		return 6
	if state.beta:
		return 3
	if not state.run_mode:
		return 3
	var final_idx: int = maxi(1, state.order_ids.size() - 1)
	return roundi(float(state.boss_round) * 6.0 / float(final_idx))

static func power(state: OverdriveFight) -> int:
	return state.get_rank() if not state.run_mode or CheatRegistry.is_locked(state.ai_id) else OverdriveFight.FURY_POWER[state.fury]

# How far his trick has hardened: 0 the player learns it, 4 infamous. Half his life gone: 3 at least.
static func level(state: OverdriveFight) -> int:
	var l: int = state.fury if state.run_mode and not CheatRegistry.is_locked(state.ai_id) else roundi(float(state.get_rank()) * 4.0 / 6.0)
	return maxi(l, 3) if state.rage and l > 0 else l

static func calm_down(state: OverdriveFight) -> void:
	state._stalled = false
	state._trick_streak = 0
	state.borrow_wait = BORROW_MIN_SEC + state.extra_rng.next() * BORROW_JITTER_SEC if state.pro else 0.0
	if state.cheats.has("mapper"):
		state.cheats["mapper"].new_fight()
	state.fury = 3 if state.pro or state.beta else (2 if state.get_rank() > 3 else 1) # a single fight (beta) starts just under the top

static func rage_up(state: OverdriveFight, to: int) -> void:
	if not state.run_mode or CheatRegistry.is_locked(state.ai_id) or mini(to, OverdriveFight.FURY_POWER.size() - 1) <= state.fury:
		return
	state.fury = mini(to, OverdriveFight.FURY_POWER.size() - 1)
	state.shake = 0.5
	state._event("fury", {"level": state.fury})

static func is_cheat_active(state: OverdriveFight, cid: String) -> bool:
	if state.active_cheats.has(cid) and float(state.active_cheats[cid]) > 0.0:
		return true
	# Backward compatibility for tests that set `fight.active = 5.05` directly on OpenAI.
	return cid == state.ai_id and state.active > 0.0 and state.active_cheats.is_empty()

static func active_cheat_ids(state: OverdriveFight) -> Array[String]:
	var ids: Array[String] = []
	for k in state.active_cheats:
		if float(state.active_cheats[k]) > 0.0:
			ids.append(str(k))
	if ids.is_empty() and state.active > 0.0:
		ids.append(state.ai_id)
	return ids

static func clear_all_cheats(state: OverdriveFight) -> void:
	for cid in state.cheats:
		state.cheats[cid].clear(state)
	state.active_cheats.clear()
	state.cheat_state.clear()
	for b in state.balls:
		b.meta.clear()
	state.fakes.clear()
	state.trio.clear()

static func current_gap(state: OverdriveFight) -> float:
	if not state.run_mode:
		return OverdriveFight.CHEAT_GAP
	var w: Dictionary = OverdriveFight.WALL[clampi(state.power(), 0, OverdriveFight.WALL.size() - 1)]
	return float(w["gap"]) * (0.85 if state.pro else 1.0) * (1.75 if state.ai_id == "longcat" else 1.0) * (1.0 if CheatRegistry.is_locked(state.ai_id) else pow(OverdriveFight.FURY_GAP, state.fury) * (OverdriveFight.CLIMB if state.fury < OverdriveFight.FURY_POWER.size() - 1 else 1.0))

# Intentional (owner, 2026-12-27): normal Overdrive is 1v1 pure boss cheat (no borrowed cheats); PRO is chaos mode with borrowed cheats.
static func phase(state: OverdriveFight) -> void:
	state.rage = true
	state.bot += 6.0
	state.cap += 8.0
	# V1-A11: a trick cut short by phase 2 counts as survived if no PV was lost during it.
	if state.active > 0.0 or not state.active_cheats.is_empty():
		state._note_trick_end(state.score[1] == state._trick_lost)
	for cid in state.active_cheats.keys():
		if state.cheats.has(cid):
			state.cheats[cid].stop(state)
	state.active_cheats.clear()
	state.active = 0.0
	state.soon = WARNING_SEC
	state.soon_ids = [state.ai_id]
	state.shake = 0.8
	state._rage_up(maxi(3, state.fury + 1))
	state.say("phase", 1.8)
	state._event("phase", {"x": 378.0, "y": state.them, "bot": state.bot, "cap": state.cap})

static func start_cheat(state: OverdriveFight) -> void:
	var ids := state.soon_ids.duplicate()
	if ids.is_empty():
		ids.append(state.ai_id)
	state.soon_ids.clear()
	state._trick_lost = state.score[1]
	var dur: float = BASE_DURATION_SEC + float(state.power()) * SEC_PER_POWER if state.run_mode else OverdriveFight.CHEAT_DURATION
	state.active = dur
	if state.pro and ids.size() > 1:
		state.borrow_wait = BORROW_MIN_SEC + state.extra_rng.next() * BORROW_JITTER_SEC
	for cid in ids:
		if state.pro and ids.size() > 1 and state.active_cheats.has(cid):
			state.active_cheats[cid] = maxf(state.active_cheats[cid], dur)
			continue # keep the boss attack already in flight
		state.active_cheats[cid] = dur
		if state.cheats.has(cid):
			state.cheats[cid].start(state)
		elif cid == "openai":
			state.hallu = state.forced_variant if state.forced_variant >= 0 else state.rng.next_int(2)
	state.aimbot = 1 if (state.refit == null and state.rage and state.power() > 1 and not CheatRegistry.is_locked(state.ai_id)) else 0
	state.shake = 0.45
	state._event("cheat_start", {"ids": ids, "variant": state.hallu, "duration": state.active, "aimbot": state.aimbot})

static func pick_cheat_ids(state: OverdriveFight, borrow: bool) -> Array[String]:
	var ids: Array[String] = [state.ai_id]
	if CheatRegistry.is_locked(state.ai_id):
		return ids
	if not state.forced_borrow.is_empty() and state.forced_borrow != state.ai_id:
		ids.append(state.forced_borrow)
		return ids
	if not state.pro or not borrow:
		return ids
	var candidates: Array[String] = []
	var ai_field: bool = CheatRegistry.is_field(state.ai_id)
	for cid in state.order_ids:
		if cid == state.ai_id or CheatRegistry.is_locked(cid):
			continue
		if CheatRegistry.is_field(cid) != ai_field and state.cheats.has(cid):
			candidates.append(cid)
	if not candidates.is_empty():
		ids.append(candidates[state.extra_rng.next_int(candidates.size())])
	return ids

static func cheats(state: OverdriveFight, dt: float) -> void:
	if state.pro and not CheatRegistry.is_locked(state.ai_id):
		state.borrow_wait -= dt
		if state.borrow_wait <= WARNING_SEC and state.soon_ids.size() < 2:
			var pair := state._pick_cheat_ids(true)
			if pair.size() == 2:
				state.soon_ids = pair
				state.soon = WARNING_SEC
				state._event("cheat_warning", {"delay": state.soon, "ids": pair.duplicate()})
			else:
				state.borrow_wait = BORROW_MIN_SEC
	if state.soon > 0.0:
		state.soon -= dt
		if state.soon <= 0.0:
			state.soon = 0.0
			state._start_cheat()
		return
	if state.active > 0.0 or not state.active_cheats.is_empty():
		var expired: Array[String] = []
		for cid in state.active_cheats.keys():
			state.active_cheats[cid] = float(state.active_cheats[cid]) - dt
			if float(state.active_cheats[cid]) <= 0.0:
				expired.append(str(cid))
		for cid in expired:
			state.active_cheats.erase(cid)
			if state.cheats.has(cid):
				state.cheats[cid].stop(state)
		if state.active > 0.0:
			state.active -= dt
			if state.active <= 0.0:
				state.active = 0.0
		if state.active <= 0.0 and state.active_cheats.is_empty():
			# Survived: harder. A goal gives one more try at the same level, but only one:
			# losing on purpose must not keep the boss easy (Saya).
			var survived: bool = state.score[1] == state._trick_lost
			state._note_trick_end(survived)
			state._stalled = not survived and not state._stalled
			if not state._stalled:
				state._rage_up(state.fury + 1)
			state.rest = state._current_gap()
			state._event("cheat_end")
		return
	state.rest -= dt
	if state.rest <= 0.0:
		state.soon_ids = state._pick_cheat_ids()
		state.soon = WARNING_SEC
		state._event("cheat_warning", {"delay": state.soon, "ids": state.soon_ids.duplicate()})

static func openai(state: OverdriveFight, dt: float) -> void:
	if state.aimbot > 0 and (state.active > 0.0 or not state.active_cheats.is_empty()):
		for ball in state.balls:
			if ball.vx > 0.0 and ball.x > 356.0 and ball.x < 378.0 and absf(ball.y - state.them) > state.half(1) + 2.0:
				state.aimbot -= 1
				state.blink_y = state.them
				state.blink_left = 0.4
				state.them = clampf(ball.y + state.rng.next_int(9) - 4.0, OverdriveFight.TOP + state.half(1), OverdriveFight.BOTTOM - state.half(1))
				state.speed = 0.0
				state.eye = null
				state.shake = 0.3
				state.say("aimbot", 0.8)
				state._event("aimbot", {"x": 382.0, "y": state.them, "from": state.blink_y})
				break
	for cid in state.active_cheat_ids():
		if state.cheats.has(cid):
			state.cheats[cid].step(state, dt)
	for cid in state.cheats:
		state.cheats[cid].always(state, dt)
	for ball in state.balls:
		ball.was = ball.vx

static func revert(state: OverdriveFight, dt: float) -> void:
	if state.revert_available and state.score[0] >= 40:
		state.revert_available = false
		state.stolen = 1.5
	if state.stolen > 0.0:
		state.stolen -= dt
		if state.stolen <= 0.0 and state.score[0] < state.limit(0):
			state.score[0] -= 20
			state.life[1] = 1.0 - float(state.score[0]) / float(state.limit(0))
			state.shake = 0.6
			state.say("revert", 1.8)
			state._event("revert", {"score": state.score[0], "x": 180.0, "y": 22.0})

# The last active override wins for this physics tick only.
static func apply_spite(state: OverdriveFight) -> void:
	for cid in state.active_cheat_ids():
		if state.cheats.has(cid):
			var sp: float = state.cheats[cid].spite_override(state)
			if sp >= 0.0:
				state.spite = sp
