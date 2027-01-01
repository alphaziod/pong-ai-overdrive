class_name OverdriveFight
extends PongCore

# ============================================================================
# DESIGN LAW (owner, 2026-12-29 — READ BEFORE TUNING ANY BOSS OR MODE):
# The game MUST stay HARD, INTENSE, and FAIR — NEVER easy mode, NEVER untankable!
# Difficulty must come from MECHANICS and SHARP, LOGICAL, READABLE BALL RETURNS,
# never from slow boring floaters and never from cheap sub-reaction RNG teleports.
# ============================================================================

# Direct port of Overdrive / ProOverdrive / BetaFight / normal Pong progression
# from reference-2/maquette-arcade/arcade.js & overdrive.js.

const DROP_TIME: float = 7.0 # drop of FM Growl Wobble, the default song
const CHEAT_DURATION: float = 5.05
const CHEAT_GAP: float = 6.5
const STAGE: int = 5
const LIVES: int = 3
const CHEH: float = 0.2

# overdrive.js:110-118 - WALL[0..6]
const WALL: Array[Dictionary] = [
	{"gap": 6.0},
	{"gap": 5.6},
	{"gap": 6.5},
	{"gap": 6.2},
	{"gap": 6.0},
	{"gap": 5.5},
	{"gap": 4.8},
]

var forced_variant: int = -1
var forced_revival: int = -1
var forced_borrow: String = ""
var run_mode: bool = false
var pro: bool = false
var beta: bool = false
var tryout: bool = false # TEST of the main menu: one boss for free, but the whole way of a real run (OVERDRIVE scene, card, choice of the map)
var trial: bool = false # started from the debug menu: it never touches the saved run
var level_idx: int = 4
var level_name: String = "MAX X20"
var level_col: String = "#ff2f4f"

var hallu: int = 0
var rage: bool = false
var dropped: bool = false
var song_name: String = "fmgrowl"
var drop_time: float = DROP_TIME
var song_time: float = 0.0
var song_heard_time: float = 0.0
var song_lag: float = 0.0 # how long a sound takes to come out of the speakers
var song_clock_live: bool = false
var active: float = 0.0
var soon: float = 0.0
var rest: float = 99.0
var active_cheats: Dictionary = {}
var soon_ids: Array[String] = []
var refit: ReworkRule
var cheats: Dictionary = {}
var cheat_state: Dictionary = {}

var hearts: int = 3
var max_hearts: int = 3
var outcome: String = ""
var won_all: bool = false
var revived: bool = false
var pause_left: float = 0.0
var rising: bool = false
var falling: bool = false
var ko_next: bool = false
var handled: bool = false
var aimbot: int = 0
var blink_y: float = 0.0
var blink_left: float = 0.0
var revert_available: bool = true
var stolen: float = 0.0
var shake: float = 0.0
var words: Array[Dictionary] = []
var fakes := OpenAIBalls.new()
var trio := OpenAITrio.new()
var extra_rng: PongRNG

# Visual & progression fields (overdrive.js)
var life: Array[float] = [1.0, 1.0]
var gash: float = 0.0
var sang: float = 7.0
var end_t: float = 0.0
# Where the current song starts.
var song_from: float = 0.0
# Opening of a run (owner): the click makes the game crash and scream for the whole growl, the first boss walks in
# on the drop, and the match starts two bars later with the cheat already on.
const SHOW: float = 3.28
const CARD_UP: float = 0.32 # the card of the boss still covers everything
var await_song: bool = false # it stays up until the maps open
var map_after: bool = false # another map of Mapper waits after this one
var maps_played: Array[String] = [] # maps already finished via RELAX in this fight
# Number of remaining single-use save tokens for this Mapperatorinator run (spent inside MapSelect).
var mapper_save_tokens: int = SaveData.MAPPER_SAVE_TOKENS_PER_RUN
# Explicit osu! play mode separating raw demanding Boss maps from the 2 fluid 1/2-beat Predict variants:
# "boss" (uncompromised raw maps), "predict_boss" (1/2 fluid boss rush), "predict_normal" (1/2 fluid normal run).
var osu_play_mode: String = "boss"
# Mode Extra: dedicated Mapperatorinator Boss Rush (100 HP per map, up to 2000 HP for 20 maps, max speed from ball 1).
# Player uses an osu!-style 100 HP accuracy bar (300 heals, 100 light drain, miss heavy drain, gentle nerfed-regen RELAX).
const EXTRA_STAGE_HP: int = 100
const EXTRA_MAX_HP: int = 2000
const EXTRA_PLAYER_HP: int = 100
const B01_BOSS_HP: int = 100
const EXTRA_DRAIN_RATE: float = 4.2 # Mode Extra emotional-elevator passive drain (HP/s, never kills by itself)
var extra_rush: bool = false
var b01_mode: bool = false
var b01_hide_ball: bool = false
var s20_standalone := false
var s20_crash: bool = false
var s20_intro: bool = false
var s20_intro_t: float = 0.0
var s20_intro_cue: int = 0
var s20_intro_song_live: bool = false
var s20_pong_cs_pending: float = 4.5
const S20_INTRO_LEN: float = 2.25
const S20_INTRO_PRE_ROLL: float = 0.449 # exact silent pre-roll (n0.T 0.974s - AR 9.5 pre 0.525s)
var extra_stage: int = 0
var extra_maps_total: int = 1
var extra_switching: bool = false
var extra_hp: float = float(EXTRA_PLAYER_HP)
var _extra_hp_mirror: int = 0
var extra_hp_vis: float = 1.0 # smooth osu!-style animated player HP fraction (glides both down & up)
var extra_score: ExtraScore = ExtraScore.new()
const CRASH_HITS: Array[float] = [0.0, 0.19, 0.43, 0.84, 1.25, 1.66, 2.07, 2.48, 2.925, 3.03, 3.13, 3.185]
var building: bool = false
var opening: bool = false
var intro_len: float = 3.0
var intro_beat: int = -1
var build_t: float = 0.0
var build_beat: int = -1
var rebooting: bool = false
var reboot_t: float = 0.0
const REBOOT_LEN: float = 1.35
## Route key consumed by `ModeLauncher` after an osu!/Extra retry so `main.gd`
## triggers the unified glitch placeholder instead of the Smash boss card.
var pending_retry_transition: String = ""
var _song_loaded: bool = false
var boss_round: int = 2
var from_round: int = 0
var beaten: int = 2
var deaths: int = 0
var suno_tk: int = 0
var first_boss: String = "" # presentation mode: this one opens the run, the others stay random
var own_course: bool = false # debug app: a new run each time, the real saved run is neither read nor written
var talk: Dictionary = {}
var last_quote: String = "QUELLE BELLE LECON POUR NOUS DEUX."
var nix_quote: String = "ARCH LINUX APPROUVE."
var hello: String = "UNE SEULE BALLE EST VRAIE. PEUT-ETRE."
var order_ids: Array[String] = [
	"gemini", "minimax", "openai", "claude", "kimi", "deepseek", "grok",
	"mistral", "qwen", "llama", "glm", "internlm", "yi", "gemma",
	"longcat", "ernie", "doubao", "hunyuan", "nova", "rwkv",
]
var triche_pct: int = 15
var stage_saved_banner: int = 0
var save_data: SaveData = null
var locale: PongLocale = null
var sounds: PongSoundBoard = null # V3-C03: optional sound board hook for boss heartbeat
var god_mode: bool = false
var paid_awarded: bool = false
# Maximum unaccumulated OS mouse samples buffered per frame so 1000-8000 Hz mice never drop fast flicks.
const MAX_CURSOR_PATH_SAMPLES: int = 256
var cur_pos: Vector2 = Vector2(200.0, 146.0)
var cur_path: Array[Vector2] = []
var has_cursor: bool = false
var top_y: float = TOP # Kimi's press moves the walls
var low_y: float = BOTTOM
var freeze: float = 0.0 # the match waits (Claude turns the arena)
var stuck: bool = false # the player's paddle is frozen (Qwen's update)
var turned: float = 0.0 # 1: Claude is at the top, the player at the bottom
const TURN_WIDE: float = 1.3 # the arena stays as big as it can once turned
const TURN_LOW: float = 0.64 # Intentional (Saya): from the top to the bottom of the screen, the scores are on the right

func _init(seed_value: int = 1, boss_fight: bool = true) -> void:
	cheats = CheatRegistry.create_all()
	extra_rng = PongRNG.new(seed_value * 7919 + 9001) # boss order, jokes, second cheat: new at every run
	super(seed_value, boss_fight, false)
	if not boss_fight:
		setup_normal(0, "openai")

func get_rank() -> int:
	return preload("fight/boss_schedule.gd").get_rank(self)

# Intentional (owner): the paddle is brutal from the first ball, the trick starts readable, then explodes.
# 2026-12-26: "the start is too simple, it does not get hard fast enough", for every boss: they all start one step higher.
# Every trick survived without a goal doubles it. It never goes back down during a fight.
# Mapper and Suno keep their own ramp.
const FURY_POWER: Array[int] = [0, 1, 3, 6, 6]
const FURY_GAP: float = 0.75
const CLIMB: float = 0.75 # until he is at the top, his tricks also follow each other faster (owner, 2026-12-26). The top itself does not change.
var fury: int = 0
var _trick_lost: int = 0
var _stalled: bool = false
# V1-A11: near-miss metrics for the death screen (tricks survived this fight and best streak without losing PV).
var tricks_survived: int = 0
var best_trick_streak: int = 0
var _trick_streak: int = 0

func _goal_cause(meta_cause: String, fire: bool) -> String:
	return DeathCause.resolve(meta_cause, active_cheat_ids(), fire)

func death_summary() -> Dictionary:
	return {
		"boss_hp_left": maxi(0, limit(0) - score[0]),
		"tricks_survived": tricks_survived,
		"best_trick_streak": best_trick_streak,
		"hearts_left": hearts,
	}

func _note_trick_end(survived: bool) -> void:
	if survived:
		tricks_survived += 1
		_trick_streak += 1
		if _trick_streak > best_trick_streak:
			best_trick_streak = _trick_streak
	else:
		_trick_streak = 0

func _reset_fight_metrics() -> void:
	death_causes.clear()
	tricks_survived = 0
	best_trick_streak = 0
	_trick_streak = 0

func power() -> int:
	return preload("fight/boss_schedule.gd").power(self)

func level() -> int:
	return preload("fight/boss_schedule.gd").level(self)

func _calm_down() -> void:
	preload("fight/boss_schedule.gd").calm_down(self)

func _rage_up(to: int) -> void:
	preload("fight/boss_schedule.gd").rage_up(self, to)

func is_cheat_active(cid: String) -> bool:
	return preload("fight/boss_schedule.gd").is_cheat_active(self, cid)

func active_cheat_ids() -> Array[String]:
	return preload("fight/boss_schedule.gd").active_cheat_ids(self)

# Shared boss health keeps the second phase at half HP.
const BOSS_HP: int = 150
const PLAYER_HP: int = 30
const PHASE_AT: int = 75
func limit(side: int) -> int:
	return preload("fight/extra_progress.gd").limit(self, side)

func uses_guard() -> bool:
	return not boss or (ai_id != "mapper" and not extra_rush and not b01_mode)

func goal_series(side: int) -> int:
	var series := super.goal_series(side)
	if side == 0 and boss and ai_id == "mapper" and cheats.has("mapper"):
		series = maxi(series, floori(float(cheats.mapper.osu.get("combo", 0)) / 6.0))
	return series

func goal_damage(side: int, fire_val: int, critical := false) -> int:
	if b01_mode and side == 1:
		return int(B01Hp.preset()["hp_goal"])
	if extra_rush and side == 1:
		return 0 if _lazer_pong() else 50 # Mode Extra: 50 HP per goal conceded; lazer bar: applied with the goal event
	var damage := super.goal_damage(side, fire_val, critical)
	if critical and boss:
		return mini(max_stake(), damage + ceili(damage * 0.25))
	return damage

func _sync_extra_hp_from_score() -> void:
	preload("fight/extra_progress.gd").sync_extra_hp_from_score(self)

func _reset_extra_hp() -> void:
	preload("fight/extra_progress.gd").reset_extra_hp(self)

func extra_hp_drain(amount: float) -> void:
	preload("fight/extra_progress.gd").extra_hp_drain(self, amount)

func extra_hp_delta(delta: float, can_kill: bool = true) -> bool:
	return preload("fight/extra_progress.gd").extra_hp_delta(self, delta, can_kill)

# Classic Pong and ordinary bosses share PaddleBrain human-reactive movement; Mapper keeps its map-sync movement.
func think(dt: float, top: float, bottom: float) -> void:
	if refit != null and refit.pinned:
		speed = 0.0
		return
	var high := maxf(top, top_y)
	var low := minf(bottom, low_y)
	if boss and ai_id == "mapper" and cheats.has("mapper"):
		cheats.mapper.move_ai(self, dt, high, low)
		return
	super.think(dt, high, low)

# Intentional (owner): no pity. A boss that leads does not get slower nor sloppier.
func lead() -> float:
	return maxf(0.0, super.lead()) if boss else super.lead()

# Two leaks that killed bosses for free, however well they played (owner: Dark Souls hard).
# The LAG bonus froze them on the spot, and one goal after a long rally took up to 114 of the 125 life points they had.
# Intentional (Saya): a goal costs the player 1 life point, a smash 2, never more. The tricks are what gets hard.
const LAG_SPEED: float = 160.0
# Intentional (owner, 2026-12-26): standard Overdrive boss rally stack cap is 20;
# osu! mode (Mapperatorinator / Extra / Bonus 01) caps boss rally damage stacks at 10.
const MOST_DAMAGE: int = 20
const OSU_MOST_DAMAGE: int = 10
# Debug-only runtime override for osu!/Extra max stake cap (0 = use OSU_MOST_DAMAGE = 10; set to 15 from F2 Debug for A/B testing).
var osu_stake_cap_override: int = 0
func _own_ramp() -> bool:
	return not boss or CheatRegistry.is_locked(ai_id) # normal Pong, Mapper, Suno

# Intentional (Saya): the serve stays kind, then the ball takes its speed fast. After 3 exchanges it goes at 445, after 6 at 560.
# The top speed (700) does not change. Mapper and Suno follow their music, normal Pong its own levels.
const QUICK: float = 5.0 # 7, then 6: the start was still too slow (owner, 2026-12-26)
func pace() -> float:
	var slow: float = super.pace()
	if _s20_active():
		var end: Dictionary = cheats["mapper"].s20.get("finish", {})
		if end.get("phase", "") == "rally":
			return maxf(80.0, float(end.get("speed", slow)))
	return slow if _own_ramp() else maxf(slow, 700.0 - (700.0 - calm) * exp(-float(rally) / QUICK))

# The ball of the bosses is faster than on the web: they aim as well as the web ones at the same exchange.
func felt(v: float) -> float:
	return v * super.pace() / maxf(1.0, pace())

func ball_hidden() -> bool:
	if trio.active():
		return true
	for cid in cheats:
		if cheats[cid].holds_ball():
			return true
	return false

func lag_speed() -> float:
	return super.lag_speed() if _own_ramp() and ai_id != "mapper" else LAG_SPEED

func max_stake() -> int:
	if ai_id == "mapper" or extra_rush:
		return osu_stake_cap_override if osu_stake_cap_override > 0 else OSU_MOST_DAMAGE
	return MOST_DAMAGE

func stake() -> int:
	return mini(max_stake(), super.stake()) if boss else super.stake()

func half(side: int) -> float:
	for cid in active_cheat_ids():
		if cheats.has(cid):
			var h: float = cheats[cid].paddle_half_override(self, side)
			if h > 0.0:
				return h
	return super.half(side)

func _push_cursor_sample(pt: Vector2) -> void:
	if cur_path.size() < MAX_CURSOR_PATH_SAMPLES:
		cur_path.append(pt)
	else:
		cur_path[MAX_CURSOR_PATH_SAMPLES - 1] = pt

func mouse(y: float, x: float = -9999.0) -> void:
	# Keep spinner aim samples. During the scripted ending only the outro drives the paddle.
	if stuck or (_s20_active() and MapperCheat.S20.finale(cheats.mapper)):
		if x > -9000.0:
			cur_pos = Vector2(x, y)
			has_cursor = true
			_push_cursor_sample(cur_pos)
		return
	if turned > 0.0 and x > -9000.0: # smoothly blends from vertical (Y) to horizontal (X) during live rotation
		super.mouse(lerpf(y, 146.0 + (x - 200.0) / TURN_WIDE, smoothstep(0.0, 1.0, turned)))
	else:
		super.mouse(y)
	if not auto and (top_y > TOP or low_y < BOTTOM):
		me = clampf(me, top_y + half(0), low_y - half(0))
	if x > -9000.0:
		cur_pos = Vector2(x, y)
		has_cursor = true
		_push_cursor_sample(cur_pos)

func swing() -> void:
	if boss:
		for cid in active_cheat_ids():
			if cheats.has(cid) and cheats[cid].on_swing(self):
				return
	super.swing()

func extra_stage_cap() -> int:
	return preload("fight/extra_progress.gd").extra_stage_cap(self)

func is_animation_locked() -> bool:
	return preload("fight/song_flow.gd").is_animation_locked(self)

func _s20_active() -> bool:
	return preload("fight/extra_progress.gd").s20_active(self)

func _lazer_pong() -> bool:
	return preload("fight/extra_progress.gd").lazer_pong(self)

func mercy(value: int) -> int:
	return preload("fight/extra_progress.gd").mercy(self, value)

func on_beat() -> bool:
	return preload("fight/song_flow.gd").on_beat(self)

func song_clock(o: Dictionary, track_name: String, base: float) -> float:
	return preload("fight/song_flow.gd").song_clock(self, o, track_name, base)

func emit_song_jump(track_name: String, from_sec: float = 0.0) -> void:
	preload("fight/song_flow.gd").emit_song_jump(self, track_name, from_sec)

func setup_normal(lv_index: int, opponent_id: String = "") -> void:
	preload("fight/mode_setup.gd").setup_normal(self, lv_index, opponent_id)

func uses_course_checkpoint() -> bool:
	return preload("fight/mode_setup.gd").uses_course_checkpoint(self)

func setup_run(save: SaveData, is_pro: bool = false, beta_boss_id: String = "") -> void:
	preload("fight/mode_setup.gd").setup_run(self, save, is_pro, beta_boss_id)

func setup_extra(save: SaveData, mode_override: String = "") -> void:
	preload("fight/mode_setup.gd").setup_extra(self, save, mode_override)

func setup_b01(save: SaveData) -> void:
	preload("fight/mode_setup.gd").setup_b01(self, save)

func is_osu_boss_raw() -> bool:
	return osu_play_mode == "boss"

func is_osu_predict() -> bool:
	return osu_play_mode == "predict_normal" or osu_play_mode == "predict_boss"

func is_osu_predict_boss() -> bool:
	return osu_play_mode == "predict_boss"

func is_osu_predict_normal() -> bool:
	return osu_play_mode == "predict_normal"

func export_mapper_checkpoint(done_key: String) -> Dictionary:
	return preload("fight/extra_progress.gd").export_mapper_checkpoint(self, done_key)

func restore_mapper_checkpoint(cp: Dictionary) -> void:
	preload("fight/extra_progress.gd").restore_mapper_checkpoint(self, cp)

func _free_last() -> void:
	preload("fight/mode_setup.gd").free_last(self)

func _load_song(track_name: String, from_sec: float = -1.0, opens: bool = false) -> void:
	preload("fight/song_flow.gd").load_song(self, track_name, from_sec, opens)

func start_soft_reboot() -> void:
	preload("fight/song_flow.gd").start_soft_reboot(self)

func start_s20_crash(pong_cs: float = 4.5) -> void:
	preload("fight/song_flow.gd").start_s20_crash(self, pong_cs)

func start_with_song() -> void:
	preload("fight/song_flow.gd").start_with_song(self)

func next_song(advance_stage: bool = true) -> void:
	preload("fight/song_flow.gd").next_song(self, advance_stage)

func enter_round(r: int) -> void:
	preload("fight/mode_setup.gd").enter_round(self, r)

func _new_hello() -> void:
	preload("fight/round_outcome.gd").new_hello(self)

func coming(b: PongBall) -> bool:
	return b.vx < 0.0

# Intentional (owner): a boss does not take a bonus right in front of the player.
func can_take(b: PongBall) -> bool:
	if refit != null and refit.reserves_gift(gift):
		return false
	return not boss or b.vx > 0.0 or ball_left(b) > 0.45

func ball_left(b: PongBall) -> float:
	return (b.x - 24.0) / maxf(1.0, absf(b.vx))

func emit_sfx(snd_name: String, n: int = 0) -> void:
	if snd_name == "osu_hit" and _s20_active():
		return
	_event("sfx", {"name": snd_name, "n": n})

func emit_word(text: String, col: String, z: float = 3.0, y: float = 90.0) -> void:
	_event("word", {"text": text, "col": col, "z": z, "y": y})

# The player outplayed the trick of an AI: a trophy. A ball can carry it too, meta "feat": the player only has to send it back.
func feat(ach: String) -> void:
	if not auto:
		_event("feat", {"id": ach})

func _carried_feats() -> void:
	for b in balls:
		if b.vx > 0.0 and b.meta.has("feat"):
			feat(str(b.meta["feat"]))
			b.meta.erase("feat")

func emit_bang(x: float, y: float, col: String, power: int = 1) -> void:
	_event("bang", {"x": x, "y": y, "col": col, "power": power})

func emit_glitch(amount: float) -> void:
	_event("glitch", {"amount": amount})

func sting(text: String) -> void:
	var before: int = score[1]
	score[1] = mini(limit(1) - 1, score[1] + 1)
	if score[1] > before:
		_record_pv_lost(DeathCause.resolve("", active_cheat_ids(), false), score[1] - before)
	emit_word(text, ArcadeGfx.P["red"], 3.0, 100.0)

func _clear_all_cheats() -> void:
	preload("fight/boss_schedule.gd").clear_all_cheats(self)

func say(key: String, seconds: float = 1.3) -> void:
	words.append({"key": key, "left": seconds, "total": seconds})

func _current_gap() -> float:
	return preload("fight/boss_schedule.gd").current_gap(self)

func _phase() -> void:
	preload("fight/boss_schedule.gd").phase(self)

func _start_cheat() -> void:
	preload("fight/boss_schedule.gd").start_cheat(self)

# Intentional (owner, 2026-12-27): the trick of another AI is a rare surprise, every 40 to 50 s at the most.
var borrow_wait: float = 40.0
func _pick_cheat_ids(borrow := false) -> Array[String]:
	return preload("fight/boss_schedule.gd").pick_cheat_ids(self, borrow)

func _cheats(dt: float) -> void:
	preload("fight/boss_schedule.gd").cheats(self, dt)

func _openai(dt: float) -> void:
	preload("fight/boss_schedule.gd").openai(self, dt)

func _revert(dt: float) -> void:
	preload("fight/boss_schedule.gd").revert(self, dt)

func _pick_joke(when: String, fallback: String = "", who_override: String = "") -> String:
	return preload("fight/round_outcome.gd").pick_joke(self, when, fallback, who_override)

func _speak(when: String) -> void:
	preload("fight/round_outcome.gd").speak(self, when)

func _finish_over() -> void:
	preload("fight/round_outcome.gd").finish_over(self)

func _rise() -> void:
	preload("fight/round_outcome.gd").rise(self)

# V2-B03: fast Space rematch delay (seconds) on the boss death screen when hearts > 0.
const REMATCH_DELAY: float = 0.7

func resume_after_death() -> void:
	preload("fight/round_outcome.gd").resume_after_death(self)

func rematch() -> bool:
	return preload("fight/round_outcome.gd").rematch(self)

func _retry(fast: bool = false) -> void:
	preload("fight/round_outcome.gd").retry(self, fast)

func _build(dt: float) -> void:
	preload("fight/song_flow.gd").build(self, dt)

func _entrance() -> void:
	preload("fight/song_flow.gd").entrance(self)

func _dropping() -> void:
	preload("fight/song_flow.gd").dropping(self)

func step(dt: float = 1.0 / 260.0) -> void:
	if not outcome.is_empty():
		end_t += dt
		return
	end_t += dt if (over or falling) else 0.0
	gash = maxf(0.0, gash - dt)
	sang = maxf(0.0, sang - dt)
	if not talk.is_empty():
		talk["left"] = float(talk["left"]) - dt
		if float(talk["left"]) <= 0.0:
			talk = {}
	if boss:
		preload("fight/extra_progress.gd").update_bars(self, dt)
		var active_count: int = active_cheat_ids().size()
		var base_pct: int = 100 if pro else (boss_round + 1) * 5
		triche_pct = base_pct + (active_count * 200 + int(fmod(ticks * 17.0, 99.0)) if active_count > 0 else 0)
	for i in range(words.size() - 1, -1, -1):
		words[i]["left"] = float(words[i]["left"]) - dt
		if float(words[i]["left"]) <= 0.0:
			words.remove_at(i)
	blink_left = maxf(0.0, blink_left - dt)
	if preload("fight/song_flow.gd").advance_intro(self, dt):
		return
	if building:
		_build(dt)
	if boss:
		_dropping()
		if not building:
			_entrance()
	if falling:
		pause_left = maxf(0.0, pause_left - dt)
		return
	if pause_left > 0.0:
		pause_left -= dt
		if pause_left <= 0.0:
			if rising:
				_rise()
			elif ko_next:
				enter_round(boss_round + 1)
		return
	if boss:
		if not rage and not over and freeze <= 0.0 and (turned <= 0.0 or turned >= 1.0) and score[0] >= limit(0) - PHASE_AT: # never in the middle of an arena that turns or builds itself
			_phase()
	# S20's chart, hitsounds and RX boundaries keep running during a normal serve.
	var live: bool = not over and intro <= 0.0 and (hold <= 0.0 or _s20_active())
	if boss and live:
		if extra_rush and not over and not falling:
			preload("fight/extra_progress.gd").track_progress(self, dt)
		_cheats(dt)
	var saved_spite: float = spite
	if boss and live:
		preload("fight/boss_schedule.gd").apply_spite(self)
	if live and freeze > 0.0:
		freeze -= dt
	else:
		super.step(dt * cheats["mapper"].s20_rate() if _s20_active() else dt)
	spite = saved_spite
	preload("fight/extra_progress.gd").resolve_events(self)
	if boss:
		_carried_feats()
	if boss and not over and live:
		_openai(dt)
		_revert(dt)
	if over and not handled:
		_finish_over()
	if sounds != null: # V3-C03: heartbeat when the boss is at 5 HP or less
		sounds.heartbeat(limit(0) - score[0], boss and live and not over and not falling and not ko_next and outcome.is_empty())
