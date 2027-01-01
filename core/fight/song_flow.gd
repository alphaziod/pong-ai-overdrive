extends RefCounted

const Schedule = preload("boss_schedule.gd")
const INTRO_FLOOR_SEC: float = 0.02
const REBOOT_HOLD_SEC: float = 0.35
const AUDIO_GRACE_SEC: float = 0.08
const TRAIL_SAMPLES: int = 40
const INTRO_CUES_SEC: Array = [[0.04, "power"], [0.32, "whoosh"], [0.94, "zap"], [1.36, "hit"], [1.80, "start"]]

# Why: locks all boss and sub-boss entrance, crash, build, revival, and mode-transition animations
# (including non-osu! bosses) against skipping or quitting to preserve game atmosphere and honor each boss.
static func is_animation_locked(state: OverdriveFight) -> bool:
	if state.building or state.rebooting or state.s20_crash or state.s20_intro or state.rising or state.await_song or state.intro > 0.0:
		return true
	if state.cheats.has("mapper"):
		var mc: MapperCheat = state.cheats["mapper"]
		if mc.mods.has("tape") or mc.mods.has("back"):
			return true
	return false

static func on_beat(state: OverdriveFight) -> bool:
	var has_daw: bool = state.cheats.has("suno") and state.cheats["suno"].has_method("has_daw") and bool(state.cheats["suno"].has_daw())
	return (state.ai_id == "mapper" or has_daw) and not state.falling and not state.over and state.pause_left <= 0.0

# Exact port of songClock(o, name, base) from reference-2/maquette-arcade/modeles.js:111-113
static func song_clock(state: OverdriveFight, o: Dictionary, track_name: String, base: float) -> float:
	if state.song_clock_live and state.song_name == track_name:
		return state.song_heard_time
	return base + float(o.get("t", 0.0))

static func emit_song_jump(state: OverdriveFight, track_name: String, from_sec: float) -> void:
	state._event("song_jump", {"song": track_name, "from": from_sec})

# A new song starts its own clock at once. Keeping the time of the previous song made the drop
# look already past: cheats during the build-up, no drop, and a wrong beat for Mapper and Suno.
static func load_song(state: OverdriveFight, track_name: String, from_sec: float, opens: bool) -> void:
	state.song_name = track_name
	state._song_loaded = true
	state.drop_time = MusicBank.cue(track_name)
	state.song_from = from_sec if from_sec >= 0.0 else (MusicBank.opening(track_name) if opens else MusicBank.entry(track_name))
	state.song_time = state.song_from
	state.song_heard_time = state.song_from
	state.dropped = false
	state.building = opens
	state.build_t = 0.0
	state.build_beat = -1
	state.rebooting = false
	state.reboot_t = 0.0
	state.sang = 7.0

# Soft glitchy reboot sequence for replaying after a Game Over (gentler than the full Bass Roar CrashScene).
static func start_soft_reboot(state: OverdriveFight) -> void:
	state._load_song(state.song_name, -1.0, false)
	state.building = false
	state.opening = false
	state.rebooting = true
	state.reboot_t = 0.0
	state.intro = 1.2
	state.intro_len = 2.0
	state.intro_beat = 2
	state.hold = 0.0

# Ultra-horror Big Overdrive crash followed by the cinematic Stage 20 boss-fight intro.
static func start_s20_crash(state: OverdriveFight, pong_cs: float) -> void:
	state.events.clear()
	state.s20_crash = true
	state.s20_intro = false
	state.s20_intro_t = 0.0
	state.s20_intro_cue = 0
	state.s20_intro_song_live = false
	state.s20_pong_cs_pending = pong_cs if pong_cs > 0.0 else MapperCheat.S20_CS
	state._load_song("roar", MusicBank.entry("roar"), true)
	state.intro = 1.0
	state.intro_len = 1.0
	state.opening = false
	state.hold = 0.0

# The boss has been presented and his map is chosen: the match starts at once, on the new song.
static func start_with_song(state: OverdriveFight) -> void:
	state._song_loaded = false
	state.await_song = false
	state.enter_round(state.boss_round)
	if state.building:
		state._load_song(state.song_name)
	state.intro = 0.0
	state.soon = Schedule.FIRST_ATTACK_DELAY_SEC # Intentional (owner): you serve, and his very first return is already a map
	state.soon_ids = [state.ai_id]

# His first map is over and the other one is taken: the same match goes on (HP, hearts, stack, phase 2), on the new song.
static func next_song(state: OverdriveFight, advance_stage: bool) -> void:
	state.map_after = false
	state.extra_switching = false
	# Ensure swapping maps after a death or clear never carries a stale Smash boss-card intro.
	state.building = false
	state.opening = false
	state.intro = 0.0
	state.intro_len = 0.0
	# Intentional (owner, 2026-12-27): every map starts just before its first circle (arena rebuilds into entry), never in pre-song silence.
	var entry_s: float = MusicBank.entry(state.song_name)
	var floor_s: float = maxf(0.0, float(MapPack.info().get("g", 0.0)) - 0.15) if state.song_name == "move" and entry_s >= float(MapPack.info().get("g", 0.0)) - 0.25 else 0.0
	state._load_song(state.song_name, maxf(floor_s, entry_s - MapperCheat.BACK_FOR - MapperCheat.BACK_HOLD))
	state.cheats["mapper"].next_map(state)
	if advance_stage and state.ai_id == "mapper" and state.hearts < state.max_hearts:
		state.hearts += 1
		state.emit_word("+1 VIE", "#3dffb0", 3.0, 96.0)
		state.emit_sfx("power")
	if state.extra_rush:
		if advance_stage:
			var cl_bonus: int = state.extra_score.on_map_clear(state.extra_stage)
			if cl_bonus > 0:
				state.emit_word("+" + ExtraScore.fmt_score(cl_bonus), ArcadeGfx.P["sun"], 2.5, 118.0)
			state.extra_stage = mini(state.extra_stage + 1, maxi(0, state.extra_maps_total - 1))
		else:
			state.extra_score.on_map_retry()
		state.score[0] = state.extra_stage * OverdriveFight.EXTRA_STAGE_HP
		# Intentional (owner, 2026-12-29): like osu!, every new map starts with a fresh 100% player HP bar.
		state.score[1] = 0
		state._reset_extra_hp()
		state.life[0] = 1.0
		state.life[1] = clampf(1.0 - float(state.score[0]) / float(state.limit(0)), 0.0, 1.0)
		state.rage = true
		if state.balls.is_empty():
			state.serve(1)
			state.hold = 0.0

# The intro lasts until the drop is heard. If the sound card is stuck, the match starts anyway.
static func build(state: OverdriveFight, dt: float) -> void:
	if state.dropped or state.intro <= 0.0:
		state.building = false
		return
	state.build_t += dt
	if state.build_t > state.drop_time - state.song_from + 0.6:
		state.song_time = state.drop_time
	state.intro = maxf(state.intro, INTRO_FLOOR_SEC + dt)
	while state.build_beat + 1 < OverdriveFight.CRASH_HITS.size() and state.song_time - state.song_from >= OverdriveFight.CRASH_HITS[state.build_beat + 1]:
		state.build_beat += 1
		state._event("build_beat", {"beat": state.build_beat, "extra": state.extra_rush})

# The three landings of a boss entrance, then the end of the one that opens a run.
static func entrance(state: OverdriveFight) -> void:
	if state.opening:
		state.intro = minf(state.intro, state.drop_time + OverdriveFight.SHOW - state.song_time) # hit-stops must not push the match off the bar
	if state.await_song:
		state.intro = maxf(state.intro, OverdriveFight.CARD_UP)
	if state.intro <= 0.0:
		if state.opening:
			state.opening = false
			state.soon = Schedule.FIRST_ATTACK_DELAY_SEC
			state.soon_ids = [state.ai_id]
			state.sang = 7.0
			state.shake = 0.9
			state._event("opened", {})
		return
	if state.intro_beat < 2 and state.intro_len - state.intro >= float(state.intro_beat + 1) * OverdriveFight.SHOW / 8.0:
		state.intro_beat += 1
		state._event("entrance", {"beat": state.intro_beat})

# overdrive.js dropping(): the build-up plays once, and the drop starts the cheating on the beat.
static func dropping(state: OverdriveFight) -> void:
	if state.dropped or state.song_time < state.drop_time:
		return
	state.dropped = true
	state.shake = 0.9
	if state.building:
		state.building = false
		if state.s20_crash:
			state.s20_intro = true
			state.s20_intro_t = 0.0
			state.s20_intro_cue = 0
			state.s20_intro_song_live = false
			state.opening = false
			state.intro = OverdriveFight.S20_INTRO_LEN
			state.intro_len = OverdriveFight.S20_INTRO_LEN
			state.hold = 0.0
			state.emit_song_jump("__brake__", 0.0)
			state.intro_beat = 2 # The crash owns the impact. Suppress the standard card cue.
			state.emit_sfx("boom")
			state.emit_sfx("zap")
			return
		state.opening = true
		state.intro = OverdriveFight.SHOW
		state.intro_len = OverdriveFight.SHOW
		state.hold = 0.0
		return
	state.say("overdrive", 1.5)
	state._event("drop", {"song_time": state.song_time})
	if (state.pro or state.ai_id == "mapper") and (state.soon > 0.0 or not state.active_cheat_ids().is_empty()): # his map is not cut in the middle
		return
	if state.intro <= 0.0 and state.pause_left <= 0.0 and not state.over:
		state.soon = Schedule.FIRST_ATTACK_DELAY_SEC
		state.soon_ids = [state.ai_id]
	else:
		state.rest = 1.0

# These sequences own the tick, including the frame that ends the handoff.
static func advance_intro(state: OverdriveFight, dt: float) -> bool:
	if state.rebooting:
		state.reboot_t += dt
		if state.reboot_t >= OverdriveFight.REBOOT_LEN:
			state.rebooting = false
			state.intro = 0.0
			state.intro_len = 0.0
			state.intro_beat = 2
			state.hold = REBOOT_HOLD_SEC
			if state.ai_id == "mapper":
				state.soon = Schedule.FIRST_ATTACK_DELAY_SEC
				state.soon_ids = [state.ai_id]
		return true
	if state.s20_intro:
		state.s20_intro_t += dt
		state.intro = maxf(INTRO_FLOOR_SEC, OverdriveFight.S20_INTRO_LEN - state.s20_intro_t)
		while state.s20_intro_cue < INTRO_CUES_SEC.size() and state.s20_intro_t >= float(INTRO_CUES_SEC[state.s20_intro_cue][0]):
			state.emit_sfx(str(INTRO_CUES_SEC[state.s20_intro_cue][1]))
			state.s20_intro_cue += 1
		# Start song.wav at 0.0s during Stage E->F (the 0.449s silent pre-roll) so audio riser and AR 9.5 ring hit together at Point F.
		if not state.s20_intro_song_live and state.s20_intro_t >= OverdriveFight.S20_INTRO_LEN - OverdriveFight.S20_INTRO_PRE_ROLL:
			state.s20_intro_song_live = true
			_start_final_song(state)
			state.intro = maxf(INTRO_FLOOR_SEC, OverdriveFight.S20_INTRO_LEN - state.s20_intro_t)
			state.intro_len = OverdriveFight.S20_INTRO_LEN
		var handoff_c: float = OverdriveFight.S20_INTRO_PRE_ROLL
		var cur_c: float = handoff_c
		if state.s20_intro_song_live and state.cheats.has("mapper"):
			var mc_i: MapperCheat = state.cheats["mapper"]
			if not mc_i.rx.get("N", []).is_empty():
				handoff_c = maxf(0.0, float(mc_i.rx["N"][0]["T"]) - (1.2 - 0.15 * (MapperCheat.AR - 5.0)))
			cur_c = state.song_heard_time if state.song_clock_live else maxf(0.0, state.s20_intro_t - (OverdriveFight.S20_INTRO_LEN - handoff_c))
			if not mc_i.s20.is_empty():
				mc_i.s20["time"] = cur_c
			if not mc_i.rx.is_empty():
				mc_i.rx["c"] = cur_c
				var cur_aim_i: Vector2 = MapperCheat.aim_at(state)
				var tr_i: Array = mc_i.rx["trail"]
				tr_i.push_front(cur_aim_i)
				if tr_i.size() > TRAIL_SAMPLES:
					tr_i.resize(TRAIL_SAMPLES)
				mc_i.rx["prev_aim"] = cur_aim_i
		if state.s20_intro_t >= OverdriveFight.S20_INTRO_LEN and (not state.song_clock_live or cur_c >= handoff_c or state.s20_intro_t >= OverdriveFight.S20_INTRO_LEN + AUDIO_GRACE_SEC):
			if not state.s20_intro_song_live:
				_start_final_song(state)
			state.s20_intro = false
			state.s20_crash = false
			state.s20_intro_song_live = false
			state.intro = 0.0
			state.intro_len = 0.0
			state.hold = 0.0
		return true
	return false

static func _start_final_song(state: OverdriveFight) -> void:
	state._load_song("move", 0.0, false)
	state.emit_song_jump("move", 0.0)
	if state.cheats.has("mapper"):
		var mapper: MapperCheat = state.cheats["mapper"]
		mapper.s20_pong_cs = state.s20_pong_cs_pending
		mapper.start_final_boss_song(state)
