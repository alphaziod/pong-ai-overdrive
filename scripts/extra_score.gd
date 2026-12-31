class_name ExtraScore
extends RefCounted

# Standardized osu!lazer-inspired scoring architecture:
# - Every map (Regular 1-19, Deity Mode SYS_404, and Kobaryo B01) is capped at exactly 1,000,000 points
#   (20,000,000 max across the 20-map Extra Route), plus playable spinner bonuses ON TOP of the 1M cap.
# - Dedicated per-mode calculators match each mode's true gameplay:
#   1) Regular Maps 1-19 ("regular"): strict 50/50 split = 500,000 Pong + 500,000 RELAX.
#      Pong rewards accuracy, combo consistency, fast clear, and penalizes conceded goals/deaths.
#      RELAX rewards osu!lazer accuracy (250k) + triangular combo consistency (250k) over exact chart note count.
#   2) Deity Mode SYS_404 ("s20"): unified 1,000,000 osu!lazer calculator (500k accuracy + 500k combo/survival)
#      with ZERO time/speed penalty on the fixed 5:39 song, carrying seamlessly across Pong <-> 2-Key switches.
#   3) Kobaryo B01 ("b01"): full-Pong 1,000,000 duel calculator (500k accuracy + 500k combo/survival, 0 spinner bonus).

# --- Configurable standardized score caps & weights (single-variable tuning) ---
# Per-map maximum base score (points), matching osu!lazer standardized scoring.
const MAP_MAX_SCORE: int = 1000000
# Regular Maps 1-19 50/50 phase split (points): Pong phase + RELAX phase = MAP_MAX_SCORE.
const REGULAR_PONG_MAX: int = 500000
const REGULAR_RX_MAX: int = 500000
# Regular Pong clear-speed reference timings (seconds) & multiplier bounds for the duel-efficiency factor.
const FAST_PAR_SEC: float = 22.0
const SPEED_DECAY_SEC: float = 46.0
const SPEED_MAX: float = 1.80
const SPEED_MIN: float = 0.18
# Direct per-map point penalties on Pong errors (points lost when conceding goals or dying).
const PONG_GOAL_PENALTY_PTS: int = 35000
const PONG_DEATH_PENALTY_PTS: int = 90000
const RX_DEATH_PENALTY_PTS: int = 75000
# Expected total playable player objects in Stage 20 (646 manual 2-Key + ~255 Pong notes) for smooth live progress.
const S20_DEFAULT_EXPECTED_NOTES: int = 900
# Survival multiplier penalties per conceded goal / death on Deity Mode (s20) and Kobaryo (b01).
const S20_GOAL_PENALTY_FRAC: float = 0.06
const S20_DEATH_PENALTY_FRAC: float = 0.16
const B01_GOAL_PENALTY_FRAC: float = 0.08
const B01_DEATH_PENALTY_FRAC: float = 0.25

# --- Configurable playable spinner scoring parameters (classic osu! spinner rules, ON TOP of 1M cap) ---
# Base points awarded per full rotation up to clear (turn <= req_turns).
const SPINNER_BASE_PTS: int = 100
# One-time clear completion reward when reaching required clear rotations (never alters hit accuracy).
const SPINNER_CLEAR_PTS: int = 300
# Bonus points awarded per full bonus rotation past clear (turn > req_turns; classic osu! +1000).
const SPINNER_BONUS_PTS: int = 1000
# Anti-macro cap on counted bonus rotations per individual playable spinner.
const SPINNER_MAX_BONUS_TURNS: int = 40

# Legacy compatibility field retained for checkpoint serialization tests (stays 0 in standardized scoring).
var raw_score: int = 0
# Cumulative finalized scores of previously cleared maps (each 0..MAP_MAX_SCORE).
var completed_maps_score: int = 0
# Cumulative playable spinner bonus points & extra rotations earned across the run (added ON TOP of 1M/map).
var spinner_bonus_sum: int = 0
var spinner_bonus_turns: int = 0

# Active map calculator mode: "regular" (500k Pong + 500k RELAX), "s20" (1M Deity Mode), or "b01" (1M Kobaryo).
var map_kind: String = "regular"
var map_expected_notes: int = S20_DEFAULT_EXPECTED_NOTES

# Global run hit & stat totals.
var h300: int = 0
var h100: int = 0
var hmiss: int = 0
var max_combo: int = 0
var map_time: float = 0.0
var total_time: float = 0.0
var deaths_taken: int = 0
var goals_taken: int = 0
var maps_cleared: int = 0
var last_clear_bonus: int = 0
var new_record: bool = false
var final_snapshot: Dictionary = {}

# Current-map Pong phase trackers (used for "regular" 500k Pong half, "s20", and "b01").
var pong_h300: int = 0
var pong_h100: int = 0
var pong_hmiss: int = 0
var pong_combo_cur: int = 0
var pong_combo_sum: int = 0
var pong_progress: float = 0.0
var pong_time: float = 0.0
var pong_goals_conceded: int = 0
var pong_deaths: int = 0

# Current-map RELAX phase trackers (used strictly for "regular" 500k RELAX half).
var rx_started: bool = false
var rx_total_notes: int = 0
var rx_h300: int = 0
var rx_h100: int = 0
var rx_hmiss: int = 0
var rx_combo_cur: int = 0
var rx_combo_sum: int = 0
var rx_deaths: int = 0

# Current-map unified combo tracker (used for "s20" and "b01" continuous 1M calculators).
var map_combo_cur: int = 0
var map_combo_sum: int = 0

func reset() -> void:
	raw_score = 0
	completed_maps_score = 0
	spinner_bonus_sum = 0
	spinner_bonus_turns = 0
	map_kind = "regular"
	map_expected_notes = S20_DEFAULT_EXPECTED_NOTES
	h300 = 0
	h100 = 0
	hmiss = 0
	max_combo = 0
	map_time = 0.0
	total_time = 0.0
	deaths_taken = 0
	goals_taken = 0
	maps_cleared = 0
	last_clear_bonus = 0
	new_record = false
	final_snapshot = {}
	_reset_map_counters()

func _reset_map_counters() -> void:
	map_time = 0.0
	pong_h300 = 0
	pong_h100 = 0
	pong_hmiss = 0
	pong_combo_cur = 0
	pong_combo_sum = 0
	pong_progress = 0.0
	pong_time = 0.0
	pong_goals_conceded = 0
	pong_deaths = 0
	rx_started = false
	rx_total_notes = 0
	rx_h300 = 0
	rx_h100 = 0
	rx_hmiss = 0
	rx_combo_cur = 0
	rx_combo_sum = 0
	rx_deaths = 0
	map_combo_cur = 0
	map_combo_sum = 0

# Switches active calculator for the upcoming map ("regular", "s20", or "b01") without erasing prior cleared maps.
func begin_map(kind: String = "regular", expected_notes: int = S20_DEFAULT_EXPECTED_NOTES, preserve_deaths: bool = false) -> void:
	var keep_pd: int = pong_deaths if preserve_deaths else 0
	var keep_rd: int = rx_deaths if preserve_deaths else 0
	map_kind = kind if kind in ["regular", "s20", "b01"] else "regular"
	map_expected_notes = maxi(1, expected_notes)
	_reset_map_counters()
	pong_deaths = keep_pd
	rx_deaths = keep_rd

# Resets the active map's attempt counters on retry/swap while keeping accrued death penalties on this stage.
func on_map_retry() -> void:
	var keep_pd: int = pong_deaths
	var keep_rd: int = rx_deaths
	_reset_map_counters()
	pong_deaths = keep_pd
	rx_deaths = keep_rd

# Locks in Pong phase completion on regular maps and opens the 500,000 RELAX pool over exact chart note count.
func begin_rx(total_notes: int) -> void:
	if map_kind != "regular":
		return
	pong_progress = 1.0
	rx_started = true
	rx_total_notes = maxi(1, total_notes)
	rx_h300 = 0
	rx_h100 = 0
	rx_hmiss = 0
	rx_combo_cur = 0
	rx_combo_sum = 0
	rx_deaths = 0

# Updates live Pong duel progress [0.0 .. 1.0] from boss HP damage in the current stage.
func set_pong_progress(frac: float) -> void:
	pong_progress = maxf(pong_progress, clampf(frac, 0.0, 1.0))

# Why: serialize full standardized ExtraScore state so save-token checkpoints resume with exact per-map and total scores.
func to_dict() -> Dictionary:
	return {
		"raw_score": raw_score,
		"completed_maps_score": completed_maps_score,
		"spinner_bonus_sum": spinner_bonus_sum,
		"spinner_bonus_turns": spinner_bonus_turns,
		"map_kind": map_kind,
		"map_expected_notes": map_expected_notes,
		"h300": h300,
		"h100": h100,
		"hmiss": hmiss,
		"max_combo": max_combo,
		"map_time": map_time,
		"total_time": total_time,
		"deaths_taken": deaths_taken,
		"goals_taken": goals_taken,
		"maps_cleared": maps_cleared,
		"last_clear_bonus": last_clear_bonus,
		"pong_h300": pong_h300,
		"pong_h100": pong_h100,
		"pong_hmiss": pong_hmiss,
		"pong_combo_cur": pong_combo_cur,
		"pong_combo_sum": pong_combo_sum,
		"pong_progress": pong_progress,
		"pong_time": pong_time,
		"pong_goals_conceded": pong_goals_conceded,
		"pong_deaths": pong_deaths,
		"rx_started": rx_started,
		"rx_total_notes": rx_total_notes,
		"rx_h300": rx_h300,
		"rx_h100": rx_h100,
		"rx_hmiss": rx_hmiss,
		"rx_combo_cur": rx_combo_cur,
		"rx_combo_sum": rx_combo_sum,
		"rx_deaths": rx_deaths,
		"map_combo_cur": map_combo_cur,
		"map_combo_sum": map_combo_sum,
	}

func from_dict(d: Dictionary) -> void:
	reset()
	raw_score = maxi(0, int(d.get("raw_score", 0)))
	completed_maps_score = maxi(0, int(d.get("completed_maps_score", 0)))
	spinner_bonus_sum = maxi(0, int(d.get("spinner_bonus_sum", 0)))
	spinner_bonus_turns = maxi(0, int(d.get("spinner_bonus_turns", 0)))
	map_kind = str(d.get("map_kind", "regular"))
	if map_kind not in ["regular", "s20", "b01"]:
		map_kind = "regular"
	map_expected_notes = maxi(1, int(d.get("map_expected_notes", S20_DEFAULT_EXPECTED_NOTES)))
	h300 = maxi(0, int(d.get("h300", 0)))
	h100 = maxi(0, int(d.get("h100", 0)))
	hmiss = maxi(0, int(d.get("hmiss", 0)))
	max_combo = maxi(0, int(d.get("max_combo", 0)))
	map_time = maxf(0.0, float(d.get("map_time", 0.0)))
	total_time = maxf(0.0, float(d.get("total_time", 0.0)))
	deaths_taken = maxi(0, int(d.get("deaths_taken", 0)))
	goals_taken = maxi(0, int(d.get("goals_taken", 0)))
	maps_cleared = maxi(0, int(d.get("maps_cleared", 0)))
	last_clear_bonus = maxi(0, int(d.get("last_clear_bonus", 0)))
	pong_h300 = maxi(0, int(d.get("pong_h300", 0)))
	pong_h100 = maxi(0, int(d.get("pong_h100", 0)))
	pong_hmiss = maxi(0, int(d.get("pong_hmiss", 0)))
	pong_combo_cur = maxi(0, int(d.get("pong_combo_cur", 0)))
	pong_combo_sum = maxi(0, int(d.get("pong_combo_sum", 0)))
	pong_progress = clampf(float(d.get("pong_progress", 0.0)), 0.0, 1.0)
	pong_time = maxf(0.0, float(d.get("pong_time", 0.0)))
	pong_goals_conceded = maxi(0, int(d.get("pong_goals_conceded", 0)))
	pong_deaths = maxi(0, int(d.get("pong_deaths", 0)))
	rx_started = bool(d.get("rx_started", false))
	rx_total_notes = maxi(0, int(d.get("rx_total_notes", 0)))
	rx_h300 = maxi(0, int(d.get("rx_h300", 0)))
	rx_h100 = maxi(0, int(d.get("rx_h100", 0)))
	rx_hmiss = maxi(0, int(d.get("rx_hmiss", 0)))
	rx_combo_cur = maxi(0, int(d.get("rx_combo_cur", 0)))
	rx_combo_sum = maxi(0, int(d.get("rx_combo_sum", 0)))
	rx_deaths = maxi(0, int(d.get("rx_deaths", 0)))
	map_combo_cur = maxi(0, int(d.get("map_combo_cur", 0)))
	map_combo_sum = maxi(0, int(d.get("map_combo_sum", 0)))

func tick(dt: float) -> void:
	map_time += dt
	total_time += dt
	if not rx_started:
		pong_time += dt

static func accuracy(n300: int, n100: int, nmiss: int) -> float:
	var tot: int = n300 + n100 + nmiss
	if tot <= 0:
		return 1.0
	return (float(n300) + float(n100) * 0.30) / float(tot)

func global_acc() -> float:
	return accuracy(h300, h100, hmiss)

static func speed_mult(elapsed_sec: float) -> float:
	return clampf(SPEED_MAX * exp(-maxf(0.0, elapsed_sec - FAST_PAR_SEC) / SPEED_DECAY_SEC), SPEED_MIN, SPEED_MAX)

static func lives_mult(deaths: int) -> float:
	if deaths <= 0:
		return 1.35
	if deaths == 1:
		return 1.18
	if deaths == 2:
		return 1.05
	return maxf(0.60, 0.92 - float(deaths - 3) * 0.08)

func on_note(grade: int, combo: int, _stage: int, in_rx: bool = false) -> void:
	var is_reg_rx: bool = map_kind == "regular" and in_rx
	if grade == 300:
		h300 += 1
		max_combo = maxi(max_combo, combo)
		map_combo_cur = mini(map_combo_cur + 1, combo) if combo > 0 else (map_combo_cur + 1)
		map_combo_sum += map_combo_cur
		if is_reg_rx:
			rx_h300 += 1
			rx_combo_cur = mini(rx_combo_cur + 1, combo) if combo > 0 else (rx_combo_cur + 1)
			rx_combo_sum += rx_combo_cur
		else:
			pong_h300 += 1
			pong_combo_cur = mini(pong_combo_cur + 1, combo) if combo > 0 else (pong_combo_cur + 1)
			pong_combo_sum += pong_combo_cur
	elif grade == 100:
		h100 += 1
		max_combo = maxi(max_combo, combo)
		map_combo_cur = mini(map_combo_cur + 1, combo) if combo > 0 else (map_combo_cur + 1)
		map_combo_sum += map_combo_cur
		if is_reg_rx:
			rx_h100 += 1
			rx_combo_cur = mini(rx_combo_cur + 1, combo) if combo > 0 else (rx_combo_cur + 1)
			rx_combo_sum += rx_combo_cur
		else:
			pong_h100 += 1
			pong_combo_cur = mini(pong_combo_cur + 1, combo) if combo > 0 else (pong_combo_cur + 1)
			pong_combo_sum += pong_combo_cur
	else:
		hmiss += 1
		map_combo_cur = 0
		if is_reg_rx:
			rx_hmiss += 1
			rx_combo_cur = 0
		else:
			pong_hmiss += 1
			pong_combo_cur = 0

func on_boss_goal(_stage: int, _combo: int = 0, _smash: bool = false) -> void:
	# Boss goals advance live Pong progress smoothly when called outside step() (e.g. unit tests).
	if map_kind == "regular" or map_kind == "b01":
		pong_progress = clampf(maxf(pong_progress, pong_progress + 0.15), 0.0, 1.0)

func on_goal_conceded() -> void:
	goals_taken += 1
	pong_goals_conceded += 1
	pong_combo_cur = 0
	map_combo_cur = 0

func on_death() -> void:
	deaths_taken += 1
	map_combo_cur = 0
	if map_kind == "regular" and rx_started:
		rx_deaths += 1
		rx_combo_cur = 0
	else:
		pong_deaths += 1
		pong_combo_cur = 0

# Why: single source of truth for all playable osu! spinners (19 RELAX transitions, 7 SYS_404 transitions,
# and manual chart spinners) while excluding non-playable animated spinners (e.g. B01 opening vortex).
# Awards classic osu! base (+100/turn), clear (+300), and bonus (+1000/extra turn) ON TOP of the 1M/map cap.
func on_spinner_turn(turn: int, req_turns: int) -> Dictionary:
	var need: int = maxi(1, req_turns)
	if turn <= 0:
		return {"pts": 0, "bonus": false, "cleared": false}
	if turn < need:
		spinner_bonus_sum += SPINNER_BASE_PTS
		return {"pts": SPINNER_BASE_PTS, "bonus": false, "cleared": false}
	if turn == need:
		var clear_pts: int = SPINNER_BASE_PTS + SPINNER_CLEAR_PTS
		spinner_bonus_sum += clear_pts
		return {"pts": clear_pts, "bonus": false, "cleared": true}
	var extra_turn: int = turn - need
	if extra_turn > SPINNER_MAX_BONUS_TURNS:
		return {"pts": 0, "bonus": false, "cleared": false}
	spinner_bonus_sum += SPINNER_BONUS_PTS
	spinner_bonus_turns += 1
	return {"pts": SPINNER_BONUS_PTS, "bonus": true, "cleared": false}

# Computes the standardized Pong half (0 .. 500,000) for regular Maps 1-19.
func current_pong_score(cleared: bool = false) -> int:
	var p_done: int = pong_h300 + pong_h100 + pong_hmiss
	if p_done <= 0 and pong_progress <= 0.0:
		return 0
	var prog: float = 1.0 if (cleared or rx_started) else clampf(maxf(pong_progress, float(p_done) / 25.0), 0.0, 1.0)
	var p_acc: float = accuracy(pong_h300, pong_h100, pong_hmiss)
	var max_tri: int = maxi(1, p_done * (p_done + 1) / 2)
	var combo_k: float = clampf(float(pong_combo_sum) / float(max_tri), 0.0, 1.0) if p_done > 0 else 1.0
	var speed_k: float = clampf(speed_mult(pong_time) / SPEED_MAX, 0.25, 1.0)
	# Why: multiplicative accuracy^2 weighting mirrors osu!lazer so clean SS FCs hit 500,000 while sloppy slow runs drop sharply.
	var perf: float = pow(p_acc, 2.0) * (0.35 + 0.35 * combo_k + 0.30 * speed_k)
	var penalties: int = pong_goals_conceded * PONG_GOAL_PENALTY_PTS + pong_deaths * PONG_DEATH_PENALTY_PTS
	return clampi(roundi(float(REGULAR_PONG_MAX) * prog * perf) - penalties, 0, REGULAR_PONG_MAX)

# Computes the standardized RELAX half (0 .. 500,000) for regular Maps 1-19 (exact osu!lazer acc + combo formula).
func current_rx_score() -> int:
	var r_done: int = rx_h300 + rx_h100 + rx_hmiss
	if not rx_started or r_done <= 0:
		return 0
	var total_n: int = maxi(rx_total_notes, r_done)
	var prog: float = clampf(float(r_done) / float(total_n), 0.0, 1.0)
	var r_acc: float = accuracy(rx_h300, rx_h100, rx_hmiss)
	var max_tri: int = maxi(1, total_n * (total_n + 1) / 2)
	var acc_pts: float = float(REGULAR_RX_MAX) * 0.5 * prog * pow(r_acc, 2.0)
	var combo_pts: float = float(REGULAR_RX_MAX) * 0.5 * clampf(float(rx_combo_sum) / float(max_tri), 0.0, 1.0)
	return clampi(roundi(acc_pts + combo_pts) - rx_deaths * RX_DEATH_PENALTY_PTS, 0, REGULAR_RX_MAX)

# Computes the active map's standardized score (strictly 0 .. 1,000,000) using the mode-specific calculator.
func current_map_score(cleared: bool = false) -> int:
	if map_kind == "regular":
		return clampi(current_pong_score(cleared) + current_rx_score(), 0, MAP_MAX_SCORE)
	var total_done: int = pong_h300 + pong_h100 + pong_hmiss + rx_h300 + rx_h100 + rx_hmiss
	if total_done <= 0 and pong_progress <= 0.0:
		return 0
	var m_acc: float = accuracy(pong_h300 + rx_h300, pong_h100 + rx_h100, pong_hmiss + rx_hmiss)
	var max_tri_done: int = maxi(1, total_done * (total_done + 1) / 2)
	var combo_ratio: float = clampf(float(map_combo_sum) / float(max_tri_done), 0.0, 1.0) if total_done > 0 else 1.0
	if map_kind == "s20":
		# Deity Mode (SYS_404): fixed 5:39 song -> ZERO time penalty; pure accuracy + combo + survival out of 1,000,000.
		var exp_n: int = maxi(map_expected_notes, total_done)
		var prog_s20: float = 1.0 if cleared else clampf(float(total_done) / float(maxi(1, exp_n)), 0.0, 1.0)
		var surv_s20: float = clampf(1.0 - float(pong_goals_conceded) * S20_GOAL_PENALTY_FRAC - float(pong_deaths + rx_deaths) * S20_DEATH_PENALTY_FRAC, 0.35, 1.0)
		var acc_s20: float = float(MAP_MAX_SCORE) * 0.5 * prog_s20 * pow(m_acc, 2.0)
		var cmb_s20: float = float(MAP_MAX_SCORE) * 0.5 * prog_s20 * combo_ratio * surv_s20
		return clampi(roundi(acc_s20 + cmb_s20), 0, MAP_MAX_SCORE)
	# Kobaryo B01: full-Pong 1,000,000 duel calculator (accuracy + combo + zero-goal survival).
	var prog_b01: float = 1.0 if cleared else clampf(pong_progress, 0.0, 1.0)
	var surv_b01: float = clampf(1.0 - float(pong_goals_conceded) * B01_GOAL_PENALTY_FRAC - float(pong_deaths) * B01_DEATH_PENALTY_FRAC, 0.30, 1.0)
	var acc_b01: float = float(MAP_MAX_SCORE) * 0.5 * prog_b01 * pow(m_acc, 2.0)
	var cmb_b01: float = float(MAP_MAX_SCORE) * 0.5 * prog_b01 * combo_ratio * surv_b01
	return clampi(roundi(acc_b01 + cmb_b01), 0, MAP_MAX_SCORE)

# Locks the finished map's standardized score (0..1,000,000) into completed_maps_score and resets map counters.
func on_map_clear(_stage: int) -> int:
	var earned: int = current_map_score(true)
	completed_maps_score += earned
	last_clear_bonus = earned
	maps_cleared += 1
	_reset_map_counters()
	return earned

func compute_score(won: bool, _hearts_left: int) -> int:
	return maxi(0, completed_maps_score + current_map_score(won) + spinner_bonus_sum + raw_score)

func compute_grade(won: bool) -> String:
	if not won:
		return "F"
	var acc: float = global_acc()
	if acc >= 0.995 and hmiss == 0 and deaths_taken == 0:
		return "SS"
	if acc >= 0.94:
		return "S"
	if acc >= 0.86:
		return "A"
	if acc >= 0.76:
		return "B"
	if acc >= 0.64:
		return "C"
	return "D"

func finalize(won: bool, hearts_left: int, final_stage: int) -> Dictionary:
	if not final_snapshot.is_empty():
		return final_snapshot
	var has_activity: bool = (pong_h300 + pong_h100 + pong_hmiss + rx_h300 + rx_h100 + rx_hmiss > 0) or pong_progress > 0.0
	if won and has_activity:
		on_map_clear(final_stage)
	var sc: int = compute_score(won, hearts_left)
	var gr: String = compute_grade(won)
	final_snapshot = {
		"score": sc,
		"acc": global_acc(),
		"time": total_time,
		"grade": gr,
		"maps": maps_cleared,
		"deaths": deaths_taken,
		"hearts": hearts_left,
		"hits": [h300, h100, hmiss],
		"max": max_combo,
		"spinner_bonus": spinner_bonus_sum,
		"spinner_turns": spinner_bonus_turns,
		"won": won,
	}
	return final_snapshot

static func fmt_score(n: int) -> String:
	var s: String = str(maxi(0, n))
	var out: String = ""
	var rem: int = s.length() % 3
	if rem > 0:
		out = s.left(rem)
	var i: int = rem
	while i < s.length():
		if not out.is_empty():
			out += " "
		out += s.substr(i, 3)
		i += 3
	return out

static func fmt_time(sec: float) -> String:
	var total: int = maxi(0, int(floor(sec)))
	var mins: int = total / 60
	var rem_s: int = total % 60
	return "%d:%02d" % [mins, rem_s]
