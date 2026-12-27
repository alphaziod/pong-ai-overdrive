class_name OverdriveFight
extends PongCore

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
var map_switched: bool = false # already switched map once in this fight
const CRASH_HITS: Array[float] = [0.0, 0.19, 0.43, 0.84, 1.25, 1.66, 2.07, 2.48, 2.925, 3.03, 3.13, 3.185]
var building: bool = false
var opening: bool = false
var intro_len: float = 3.0
var intro_beat: int = -1
var build_t: float = 0.0
var build_beat: int = -1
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
var god_mode: bool = false
var paid_awarded: bool = false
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
	if pro:
		return 6
	if beta:
		return 3
	if not run_mode:
		return 3
	var final_idx: int = maxi(1, order_ids.size() - 1)
	return roundi(float(boss_round) * 6.0 / float(final_idx))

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

func power() -> int:
	return get_rank() if not run_mode or CheatRegistry.is_locked(ai_id) else FURY_POWER[fury]

# How far his trick has hardened: 0 the player learns it, 4 infamous. Half his life gone: 3 at least.
func level() -> int:
	var l: int = fury if run_mode and not CheatRegistry.is_locked(ai_id) else roundi(float(get_rank()) * 4.0 / 6.0)
	return maxi(l, 3) if rage and l > 0 else l

func _calm_down() -> void:
	_stalled = false
	borrow_wait = 40.0 + extra_rng.next() * 10.0 if pro else 0.0
	if cheats.has("mapper"):
		cheats["mapper"].new_fight()
	fury = 3 if pro or beta else (2 if get_rank() > 3 else 1) # a single fight (beta) starts just under the top

func _rage_up(to: int) -> void:
	if not run_mode or CheatRegistry.is_locked(ai_id) or mini(to, FURY_POWER.size() - 1) <= fury:
		return
	fury = mini(to, FURY_POWER.size() - 1)
	shake = 0.5
	_event("fury", {"level": fury})

func is_cheat_active(cid: String) -> bool:
	if active_cheats.has(cid) and float(active_cheats[cid]) > 0.0:
		return true
	# Backward compatibility for tests that set `fight.active = 5.05` directly on OpenAI.
	return cid == ai_id and active > 0.0 and active_cheats.is_empty()

func active_cheat_ids() -> Array[String]:
	var ids: Array[String] = []
	for k in active_cheats:
		if float(active_cheats[k]) > 0.0:
			ids.append(str(k))
	if ids.is_empty() and active > 0.0:
		ids.append(ai_id)
	return ids

# Intentional (owner, 2026-12-26): every boss has 150 HP, Mapper and Suno too (200 for one evening: too long). Phase 2 when 75 are left, half of it (100 came too soon).
# The player went from 25 to 35: less than the boss (x1.4 against x1.6), the game stays hard.
const BOSS_HP: int = 150
const PLAYER_HP: int = 30
const PHASE_AT: int = 75
func limit(side: int) -> int:
	if not boss:
		return 9
	return PLAYER_HP if side == 1 else BOSS_HP

# The movement of the web version for normal Pong; human-reactive movement for bosses (PaddleBrain).
func think(dt: float, top: float, bottom: float) -> void:
	var high: float = maxf(top, top_y)
	var low: float = minf(bottom, low_y)
	eye = PaddleBrain.pick(self, high, low)
	if eye != null and not eye.has_miss:
		PaddleBrain.aim(self, eye)
	if boss:
		PaddleBrain.move(self, dt, high, low)
	else:
		super.think(dt, high, low)

# Intentional (owner): no pity. A boss that leads does not get slower nor sloppier.
func lead() -> float:
	return maxf(0.0, super.lead()) if boss else super.lead()

# Two leaks that killed bosses for free, however well they played (owner: Dark Souls hard).
# The LAG bonus froze them on the spot, and one goal after a long rally took up to 114 of the 125 life points they had.
# Intentional (Saya): a goal costs the player 1 life point, a smash 2, never more. The tricks are what gets hard.
const LAG_SPEED: float = 160.0
# Intentional (owner, 2026-12-26): the stack of a rally stops at 20 for every boss, Mapper too: what makes him hard is his tricks, not this.
const MOST_DAMAGE: int = 20
func _own_ramp() -> bool:
	return not boss or CheatRegistry.is_locked(ai_id) # normal Pong, Mapper, Suno

# Intentional (Saya): the serve stays kind, then the ball takes its speed fast. After 3 exchanges it goes at 445, after 6 at 560.
# The top speed (700) does not change. Mapper and Suno follow their music, normal Pong its own levels.
const QUICK: float = 5.0 # 7, then 6: the start was still too slow (owner, 2026-12-26)
func pace() -> float:
	var slow: float = super.pace()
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

func stake() -> int:
	return mini(MOST_DAMAGE, super.stake()) if boss else super.stake()

func half(side: int) -> float:
	for cid in active_cheat_ids():
		if cheats.has(cid):
			var h: float = cheats[cid].paddle_half_override(self, side)
			if h > 0.0:
				return h
	return super.half(side)

func mouse(y: float, x: float = -9999.0) -> void:
	if stuck:
		if x > -9000.0:
			cur_pos = Vector2(x, y)
			has_cursor = true
			if cur_path.size() < 64:
				cur_path.append(cur_pos)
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
		if cur_path.size() < 64:
			cur_path.append(cur_pos)

func swing() -> void:
	if boss:
		for cid in active_cheat_ids():
			if cheats.has(cid) and cheats[cid].on_swing(self):
				return
	super.swing()

func mercy(value: int) -> int:
	if boss and cheats.has(ai_id):
		return cheats[ai_id].mercy_keep(self, value)
	return 0

func on_beat() -> bool:
	var has_daw: bool = cheats.has("suno") and cheats["suno"].has_method("has_daw") and bool(cheats["suno"].has_daw())
	return (ai_id == "mapper" or has_daw) and not falling and not over and pause_left <= 0.0

# Exact port of songClock(o, name, base) from reference-2/maquette-arcade/modeles.js:111-113
func song_clock(o: Dictionary, track_name: String, base: float) -> float:
	if song_clock_live and song_name == track_name:
		return song_heard_time
	return base + float(o.get("t", 0.0))

func emit_song_jump(track_name: String, from_sec: float = 0.0) -> void:
	_event("song_jump", {"song": track_name, "from": from_sec})

# Setup normal 5-level Pong match (arcade.js:302-308).
func setup_normal(lv_index: int, opponent_id: String = "") -> void:
	boss = false
	run_mode = false
	pro = false
	beta = false
	level_idx = clampi(lv_index, 0, ArcadeGfx.LEVELS.size() - 1)
	var lv: Dictionary = ArcadeGfx.LEVELS[level_idx]
	level_name = str(lv["n"])
	level_col = str(lv["c"])
	calm = float(lv.get("calm", 170.0))
	bot = float(lv["bot"])
	cap = float(lv.get("cap", 380.0))
	spite = float(lv["spite"])
	miss = float(lv["miss"])
	step_gain = float(lv.get("step", 24.0))
	if opponent_id.is_empty():
		var pool: Array[Dictionary] = save_data.crew() if save_data != null else ArcadeGfx.AIS.slice(0, 20)
		ai_id = str(pool[rng.next_int(pool.size())]["id"])
	else:
		ai_id = opponent_id
	song_name = "pong"
	intro = 1.9
	me = 140.0
	them = 140.0
	score = [0, 0]
	pot.clear()
	cur_path.clear()
	map_after = false
	map_switched = false
	over = false
	outcome = ""
	handled = false
	paid_awarded = false
	hello = _pick_joke("start", "PRET POUR UN ECHANGE ?")
	serve(1)
	wait = 3.0

# Setup full Overdrive / ProOverdrive / BetaFight run (overdrive.js:169-197).
func setup_run(save: SaveData, is_pro: bool = false, beta_boss_id: String = "") -> void:
	save_data = save
	boss = true
	run_mode = true
	pro = is_pro
	beta = not beta_boss_id.is_empty()
	max_hearts = LIVES
	hearts = max_hearts
	deaths = save.deaths if save != null else 0
	won_all = false
	outcome = ""
	suno_tk = extra_rng.next_int(MusicBank.SUNO_TUBES.size())

	if beta:
		order_ids = [beta_boss_id]
		from_round = 0
		beaten = 0
	else:
		var crew_list: Array[Dictionary] = save.crew() if save != null else ArcadeGfx.AIS.slice(0, 20)
		order_ids.clear()
		for a in crew_list:
			order_ids.append(str(a["id"]))
		# Fisher-Yates shuffle
		for i in range(order_ids.size() - 1, 0, -1):
			var j: int = extra_rng.next_int(i + 1)
			var tmp: String = order_ids[i]
			order_ids[i] = order_ids[j]
			order_ids[j] = tmp
		# Resume saved stage checkpoint (normal Overdrive only).
		if not pro and not own_course and save != null and save.course_at > 0 and not save.course_order.is_empty():
			order_ids = save.course_order.duplicate()
			from_round = save.course_at
			beaten = save.course_at
		else:
			from_round = 0
			beaten = 0
		if not first_boss.is_empty():
			order_ids.erase(first_boss)
			order_ids.push_front(first_boss)
		_free_last()
	enter_round(from_round)

# The last boss plays Liturgical Scrapyard: one that keeps its song trades places with another, not beaten yet.
# Intentional (owner): anyone can open a run, the first boss plays its own song.
func _free_last() -> void:
	var edge: int = order_ids.size() - 1
	if not CheatRegistry.keeps_song(order_ids[edge]):
		return
	for j in range(from_round if first_boss.is_empty() else 1, edge):
		if not CheatRegistry.keeps_song(order_ids[j]):
			var moved: String = order_ids[edge]
			order_ids[edge] = order_ids[j]
			order_ids[j] = moved
			return

# A new song starts its own clock at once. Keeping the time of the previous song made the drop
# look already past: cheats during the build-up, no drop, and a wrong beat for Mapper and Suno.
func _load_song(track_name: String, from_sec: float = -1.0, opens: bool = false) -> void:
	song_name = track_name
	_song_loaded = true
	drop_time = MusicBank.cue(track_name)
	song_from = from_sec if from_sec >= 0.0 else (MusicBank.opening(track_name) if opens else MusicBank.entry(track_name))
	song_time = song_from
	song_heard_time = song_from
	dropped = false
	building = opens
	build_t = 0.0
	build_beat = -1
	sang = 7.0

# The boss has been presented and his map is chosen: the match starts at once, on the new song.
func start_with_song() -> void:
	_song_loaded = false
	await_song = false
	enter_round(boss_round)
	if building:
		_load_song(song_name)
	intro = 0.0
	soon = 0.05 # Intentional (owner): you serve, and his very first return is already a map
	soon_ids = [ai_id]

# His first map is over and the other one is taken: the same match goes on (HP, hearts, stack, phase 2), on the new song.
func next_song() -> void:
	map_after = false
	map_switched = true
	# Intentional (owner, 2026-12-27): every map starts just before its first circle (arena rebuilds into entry), never in pre-song silence.
	var entry_s: float = MusicBank.entry(song_name)
	var floor_s: float = maxf(0.0, float(MapPack.info().get("g", 0.0)) - 0.15) if song_name == "move" and entry_s >= float(MapPack.info().get("g", 0.0)) - 0.25 else 0.0
	_load_song(song_name, maxf(floor_s, entry_s - MapperCheat.BACK_FOR - MapperCheat.BACK_HOLD))
	cheats["mapper"].next_map(self)

func enter_round(r: int) -> void:
	boss_round = clampi(r, 0, order_ids.size() - 1)
	ai_id = order_ids[boss_round]
	var rk: int = get_rank()
	var w: Dictionary = WALL[clampi(rk, 0, WALL.size() - 1)]
	calm = 235.0
	bot = 382.0 * (1.06 if pro else 1.0)
	cap = 415.0
	spite = 0.38
	miss = -5.0 - (2.0 if pro else 0.0)
	step_gain = 26.0
	var next_song: String = MusicBank.song_for_round(order_ids, boss_round, from_round, beta, suno_tk)
	var opens: bool = (not beta or tryout) and boss_round == from_round
	if next_song != song_name or not _song_loaded or building != opens:
		_load_song(next_song, -1.0, opens)
	score = [0, 0]
	life = [1.0, 1.0]
	pot.clear()
	cur_path.clear()
	map_after = false
	map_switched = false
	rage = false
	over = false
	handled = false
	falling = false
	rising = false
	ko_next = false
	pause_left = 0.0
	end_t = 0.0
	intro = drop_time - song_from if building else 3.0
	intro_len = 3.0
	intro_beat = -1
	opening = false
	_calm_down()
	_new_hello()
	big = [0.0, 0.0]
	hit = [0.0, 0.0]
	lag = 0.0
	end_stun()
	row = 0
	speed = 0.0
	rally = 0
	chain = 0
	me = 146.0
	them = 146.0
	talk = {}
	gift = {}
	eye = null
	wait = 4.0
	_clear_all_cheats()
	active = 0.0
	soon = 0.0
	soon_ids.clear()
	aimbot = 0
	revert_available = rk > 1 and not CheatRegistry.is_locked(ai_id)
	stolen = 0.0
	blink_left = 0.0
	revived = false
	dropped = song_time >= drop_time and not opening
	rest = 1.2 if pro else (2.5 if dropped else 99.0)
	triche_pct = 100 if pro else (boss_round + 1) * 5
	first = 1
	serve(first)
	_event("round_enter", {"round": boss_round, "ai_id": ai_id, "song": song_name, "from": song_from, "rank": rk, "gap": float(w["gap"])})

func _new_hello() -> void:
	hello = EntranceJokes.pick(ai_id, locale != null and locale.english, extra_rng, hello)

func coming(b: PongBall) -> bool:
	return b.vx < 0.0

# Intentional (owner): a boss does not take a bonus right in front of the player: FORK() gave 3 balls in 0.2 s.
func can_take(b: PongBall) -> bool:
	return not boss or b.vx > 0.0 or ball_left(b) > 0.45

func ball_left(b: PongBall) -> float:
	return (b.x - 24.0) / maxf(1.0, absf(b.vx))

func emit_sfx(snd_name: String, n: int = 0) -> void:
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
	score[1] = mini(limit(1) - 1, score[1] + 1)
	emit_word(text, ArcadeGfx.P["red"], 3.0, 100.0)

func _clear_all_cheats() -> void:
	for cid in cheats:
		cheats[cid].clear(self)
	active_cheats.clear()
	cheat_state.clear()
	for b in balls:
		b.meta.clear()
	fakes.clear()
	trio.clear()

func say(key: String, seconds: float = 1.3) -> void:
	words.append({"key": key, "left": seconds, "total": seconds})

func _current_gap() -> float:
	if not run_mode:
		return CHEAT_GAP
	var w: Dictionary = WALL[clampi(power(), 0, WALL.size() - 1)]
	return float(w["gap"]) * (0.85 if pro else 1.0) * (1.75 if ai_id == "longcat" else 1.0) * (1.0 if CheatRegistry.is_locked(ai_id) else pow(FURY_GAP, fury) * (CLIMB if fury < FURY_POWER.size() - 1 else 1.0))

# Intentional (owner, 2026-12-27): normal Overdrive is 1v1 pure boss cheat (no borrowed cheats); PRO is chaos mode with borrowed cheats.
func _phase() -> void:
	rage = true
	bot += 6.0
	cap += 8.0
	for cid in active_cheats.keys():
		if cheats.has(cid):
			cheats[cid].stop(self)
	active_cheats.clear()
	active = 0.0
	soon = 0.9
	soon_ids = [ai_id]
	shake = 0.8
	_rage_up(maxi(3, fury + 1))
	say("phase", 1.8)
	_event("phase", {"x": 378.0, "y": them, "bot": bot, "cap": cap})

func _start_cheat() -> void:
	var ids: Array[String] = soon_ids.duplicate() if not soon_ids.is_empty() else [ai_id]
	soon_ids.clear()
	_trick_lost = score[1]
	var dur: float = 4.0 + float(power()) * 0.35 if run_mode else CHEAT_DURATION
	active = dur
	if pro and ids.size() > 1:
		borrow_wait = 40.0 + extra_rng.next() * 10.0
	for cid in ids:
		if pro and ids.size() > 1 and active_cheats.has(cid):
			active_cheats[cid] = maxf(active_cheats[cid], dur)
			continue # keep the boss attack already in flight
		active_cheats[cid] = dur
		if cheats.has(cid):
			cheats[cid].start(self)
		elif cid == "openai":
			hallu = forced_variant if forced_variant >= 0 else rng.next_int(2)
	aimbot = 1 if (rage and power() > 1 and not CheatRegistry.is_locked(ai_id)) else 0
	shake = 0.45
	_event("cheat_start", {"ids": ids, "variant": hallu, "duration": active, "aimbot": aimbot})

# Intentional (owner, 2026-12-27): the trick of another AI is a rare surprise, every 40 to 50 s at the most.
var borrow_wait: float = 40.0
func _pick_cheat_ids(borrow := false) -> Array[String]:
	var ids: Array[String] = [ai_id]
	if CheatRegistry.is_locked(ai_id):
		return ids
	if not forced_borrow.is_empty() and forced_borrow != ai_id:
		ids.append(forced_borrow)
		return ids
	if not pro or not borrow:
		return ids
	var candidates: Array[String] = []
	var ai_field: bool = CheatRegistry.is_field(ai_id)
	for cid in order_ids:
		if cid == ai_id or CheatRegistry.is_locked(cid):
			continue
		if CheatRegistry.is_field(cid) != ai_field and cheats.has(cid):
			candidates.append(cid)
	if not candidates.is_empty():
		ids.append(candidates[extra_rng.next_int(candidates.size())])
	return ids

func _cheats(dt: float) -> void:
	if pro and not CheatRegistry.is_locked(ai_id):
		borrow_wait -= dt
		if borrow_wait <= 0.9 and soon_ids.size() < 2:
			var pair := _pick_cheat_ids(true)
			if pair.size() == 2:
				soon_ids = pair
				soon = 0.9
				_event("cheat_warning", {"delay": soon, "ids": pair.duplicate()})
			else:
				borrow_wait = 40.0
	if soon > 0.0:
		soon -= dt
		if soon <= 0.0:
			soon = 0.0
			_start_cheat()
		return
	if active > 0.0 or not active_cheats.is_empty():
		var expired: Array[String] = []
		for cid in active_cheats.keys():
			active_cheats[cid] = float(active_cheats[cid]) - dt
			if float(active_cheats[cid]) <= 0.0:
				expired.append(str(cid))
		for cid in expired:
			active_cheats.erase(cid)
			if cheats.has(cid):
				cheats[cid].stop(self)
		if active > 0.0:
			active -= dt
			if active <= 0.0:
				active = 0.0
		if active <= 0.0 and active_cheats.is_empty():
			# Survived: harder. A goal gives one more try at the same level, but only one:
			# losing on purpose must not keep the boss easy (Saya).
			_stalled = score[1] != _trick_lost and not _stalled
			if not _stalled:
				_rage_up(fury + 1)
			rest = _current_gap()
			_event("cheat_end")
		return
	rest -= dt
	if rest <= 0.0:
		soon_ids = _pick_cheat_ids()
		soon = 0.9
		_event("cheat_warning", {"delay": soon, "ids": soon_ids.duplicate()})

func _openai(dt: float) -> void:
	if aimbot > 0 and (active > 0.0 or not active_cheats.is_empty()):
		for ball in balls:
			if ball.vx > 0.0 and ball.x > 356.0 and ball.x < 378.0 and absf(ball.y - them) > half(1) + 2.0:
				aimbot -= 1
				blink_y = them
				blink_left = 0.4
				them = clampf(ball.y + rng.next_int(9) - 4.0, TOP + half(1), BOTTOM - half(1))
				speed = 0.0
				eye = null
				shake = 0.3
				say("aimbot", 0.8)
				_event("aimbot", {"x": 382.0, "y": them, "from": blink_y})
				break
	for cid in active_cheat_ids():
		if cheats.has(cid):
			cheats[cid].step(self, dt)
	for cid in cheats:
		cheats[cid].always(self, dt)
	for ball in balls:
		ball.was = ball.vx

func _revert(dt: float) -> void:
	if revert_available and score[0] >= 40:
		revert_available = false
		stolen = 1.5
	if stolen > 0.0:
		stolen -= dt
		if stolen <= 0.0 and score[0] < limit(0):
			score[0] -= 20
			life[1] = 1.0 - float(score[0]) / float(limit(0))
			shake = 0.6
			say("revert", 1.8)
			_event("revert", {"score": score[0], "x": 180.0, "y": 22.0})

func _pick_joke(when: String, fallback: String = "", who_override: String = "") -> String:
	var loc: PongLocale = locale if locale != null else PongLocale.new()
	var bags: Dictionary = save_data.joke_bags if save_data != null else {}
	var who: String = who_override if not who_override.is_empty() else ai_id
	var j: String = loc.pick_joke(who, when, bags, extra_rng)
	return j if not j.is_empty() else fallback

func _speak(when: String) -> void:
	if over or intro > 0.0:
		return
	var line: String = _pick_joke(when)
	if not line.is_empty():
		talk = {"t": line, "left": 2.4}

func _finish_over() -> void:
	handled = true
	active = 0.0
	soon = 0.0
	soon_ids.clear()
	_clear_all_cheats()
	var won_now: bool = score[0] >= limit(0)
	last_quote = _pick_joke("lose" if won_now else "win", last_quote)
	nix_quote = _pick_joke("win" if won_now else "lose", nix_quote, "linux")
	if not boss:
		var won_normal: bool = score[0] >= limit(0)
		outcome = "win" if won_normal else "lose"
		if save_data != null:
			if score[0] > save_data.best_pong:
				save_data.best_pong = score[0]
			if won_normal:
				save_data.earned_level(level_idx)
				if save_data.open_level(level_idx + 1):
					_event("level_unlocked", {"level": level_idx + 1})
				save_data.set_level(level_idx + 1)
			else:
				save_data.write_save()
		_event(outcome)
		return

	if score[0] >= limit(0):
		var rises: bool = forced_revival == 1 or (forced_revival != 0 and not revived and extra_rng.next() < CHEH)
		if not revived and rises:
			revived = true
			over = false
			rising = true
			pause_left = 3.4
			say("get_up", 3.4)
			_event("revive_pending")
		elif run_mode and boss_round < order_ids.size() - 1:
			beaten += 1
			stage_saved_banner = 0
			if beaten % STAGE == 0:
				hearts = max_hearts
				stage_saved_banner = beaten / STAGE
				if not pro and not beta and not trial and not own_course and save_data != null:
					save_data.save_course(order_ids, beaten)
			over = false
			ko_next = true
			pause_left = 2.8
			_event("boss_ko", {"beaten": beaten, "stage": stage_saved_banner})
		else:
			beaten = boss_round + 1
			won_all = true
			outcome = "win"
			end_t = 0.0
			if run_mode and not beta and not trial and save_data != null:
				if not own_course:
					save_data.clear_course()
					save_data.secret["pro" if pro else "won"] = true # a win in the debug app does not open PRO in his real game
				save_data.write_save()
			_event("win")
	else:
		hearts -= 1
		deaths += 1
		if save_data != null:
			save_data.deaths = deaths
		if hearts > 0:
			over = false
			falling = true
			pause_left = 1.0
			end_t = 0.0
			say("heart_lost", 1.0)
			if save_data != null:
				save_data.write_save()
			_event("heart_lost", {"hearts": hearts})
		else:
			outcome = "lose"
			end_t = 0.0
			if run_mode and not beta and not trial and not own_course and save_data != null:
				save_data.clear_course()
			_event("lose")

func _rise() -> void:
	rising = false
	handled = false
	score[0] = roundi(float(limit(0)) * 0.7) # Intentional (owner, 2026-12-26): the player keeps the HP they had, or the revival does not matter
	life[1] = 0.3
	pot.clear()
	balls.clear()
	rally = 0
	chain = 0
	gift = {}
	eye = null
	revert_available = false
	stolen = 0.0
	rest = 1.2
	me = 146.0
	them = 146.0
	first = 1
	serve(first)
	hold = 0.8
	_event("revived", {"score": score[0]})

# overdrive.js retry(): the same boss comes back after a click, never by itself.
func resume_after_death() -> void:
	if falling and end_t >= 0.8:
		_retry()

func _retry() -> void:
	falling = false
	handled = false
	over = false
	if ai_id == "suno":
		suno_tk += 1
		var next_song: String = MusicBank.song_for_round(order_ids, boss_round, from_round, beta, suno_tk)
		if next_song != song_name:
			_load_song(next_song, 0.0)
			emit_song_jump(song_name, 0.0)
	score = [0, 0]
	life = [1.0, 1.0]
	end_t = 0.0
	talk = {}
	pot.clear()
	cur_path.clear()
	map_after = false
	map_switched = false
	rage = false
	revived = false
	bot = 382.0 * (1.06 if pro else 1.0)
	cap = 415.0
	revert_available = get_rank() > 1 and not CheatRegistry.is_locked(ai_id)
	stolen = 0.0
	aimbot = 0
	_clear_all_cheats()
	active = 0.0
	soon = 0.0
	soon_ids.clear()
	dropped = song_time >= drop_time
	rest = 1.2 if pro else (2.5 if dropped else 99.0)
	if ai_id == "mapper":
		soon = 0.05
		soon_ids = [ai_id]
	me = 146.0
	them = 146.0
	speed = 0.0
	rally = 0
	chain = 0
	row = 0
	gift = {}
	eye = null
	wait = 4.0
	hit = [0.0, 0.0]
	big = [0.0, 0.0]
	first = 1
	serve(first)
	intro = 1.8 # the short version: boss and name are already there
	intro_len = 3.0
	intro_beat = 2
	_calm_down()
	_new_hello()
	_event("retry", {"hearts": hearts})

# The intro lasts until the drop is heard. If the sound card is stuck, the match starts anyway.
func _build(dt: float) -> void:
	if dropped or intro <= 0.0:
		building = false
		return
	build_t += dt
	if build_t > drop_time - song_from + 0.6:
		song_time = drop_time
	intro = maxf(intro, 0.02 + dt)
	while build_beat + 1 < CRASH_HITS.size() and song_time - song_from >= CRASH_HITS[build_beat + 1]:
		build_beat += 1
		_event("build_beat", {"beat": build_beat})

# The three landings of a boss entrance, then the end of the one that opens a run.
func _entrance() -> void:
	if opening:
		intro = minf(intro, drop_time + SHOW - song_time) # hit-stops must not push the match off the bar
	if await_song:
		intro = maxf(intro, CARD_UP)
	if intro <= 0.0:
		if opening:
			opening = false
			soon = 0.05
			soon_ids = [ai_id]
			sang = 7.0
			shake = 0.9
			_event("opened", {})
		return
	if intro_beat < 2 and intro_len - intro >= float(intro_beat + 1) * SHOW / 8.0:
		intro_beat += 1
		_event("entrance", {"beat": intro_beat})

# overdrive.js dropping(): the build-up plays once, and the drop starts the cheating on the beat.
func _dropping() -> void:
	if dropped or song_time < drop_time:
		return
	dropped = true
	shake = 0.9
	if building:
		building = false
		opening = true
		intro = SHOW
		intro_len = SHOW
		hold = 0.0
		return
	say("overdrive", 1.5)
	_event("drop", {"song_time": song_time})
	if (pro or ai_id == "mapper") and (soon > 0.0 or not active_cheat_ids().is_empty()): # his map is not cut in the middle
		return
	if intro <= 0.0 and pause_left <= 0.0 and not over:
		soon = 0.05
		soon_ids = [ai_id]
	else:
		rest = 1.0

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
		for s in range(2):
			var v: float = 1.0 - float(score[1 - s]) / float(limit(1 - s))
			life[s] += clampf(v - life[s], -0.28 * dt, 1.0)
		var active_count: int = active_cheat_ids().size()
		var base_pct: int = 100 if pro else (boss_round + 1) * 5
		triche_pct = base_pct + (active_count * 200 + int(fmod(ticks * 17.0, 99.0)) if active_count > 0 else 0)
	for i in range(words.size() - 1, -1, -1):
		words[i]["left"] = float(words[i]["left"]) - dt
		if float(words[i]["left"]) <= 0.0:
			words.remove_at(i)
	blink_left = maxf(0.0, blink_left - dt)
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
	var live: bool = not over and intro <= 0.0 and hold <= 0.0
	if boss and live:
		_cheats(dt)
	var saved_spite: float = spite
	if boss and live:
		for cid in active_cheat_ids():
			if cheats.has(cid):
				var sp: float = cheats[cid].spite_override(self)
				if sp >= 0.0:
					spite = sp
	if live and freeze > 0.0:
		freeze -= dt
	else:
		super.step(dt)
	spite = saved_spite
	if god_mode and not auto and not over:
		score[1] = 0
	for ev in events:
		var ek: String = str(ev["kind"])
		if ek == "talk":
			_speak(str(ev["data"].get("when", "hit")))
		elif ek == "goal":
			_speak("point" if int(ev["data"].get("side", 0)) == 1 else "lost")
			if boss and int(ev["data"].get("side", 1)) == 0:
				for cid in active_cheat_ids():
					if cheats.has(cid) and cheats[cid].outplayed(self):
						feat("m-" + cid)
	if boss:
		_carried_feats()
	if boss and not over and live:
		_openai(dt)
		_revert(dt)
	if over and not handled:
		_finish_over()
