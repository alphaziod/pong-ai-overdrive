class_name ModeLauncher
extends RefCounted

## Centralizes mode/match launch, restart/retry routing, MapSelect/MapLoader/MapResult
## flow, Stage 20 preload threading, OverdriveGate transitions, and F2 Debug launches.
## Crafted mode-specific entrances (Kobaryo B01, Deity SYS_404 crash/s20_intro,
## standard Overdrive Bass Roar + Smash card, MapSelect `back`) remain intact;
## unfinished/placeholder and fixed osu! restart transitions route through `TransitionOverlay`.

const TransitionOverlayScript = preload("res://core/routing/transition_overlay.gd")
const REFERENCE: String = "make-a-move" # Intentional (owner): Make a Move is the reference, always proposed first

var game: Node

func _init(p_game: Node) -> void:
	assert(p_game != null, "ModeLauncher requires a valid main game node")
	game = p_game

func next_seed(seed_override: int = -1) -> int:
	if seed_override >= 0:
		return seed_override
	if game.forced_seed >= 0:
		return game.forced_seed
	return int(game.rng_seed_gen.randi() & 0x7fffffff)

func end_test() -> void:
	if game._kept.is_empty():
		return
	game.trophies.fact = game._kept["fact"]
	game.save.stats = game._kept["stats"]
	game.trophies.off = game.debug_app
	game._kept = {}

# --- Unified Glitch Placeholder Transition Helpers ---

func trigger_blocking_glitch(route_name: String) -> void:
	game.music_bank.set_paused(true)
	game.sounds.play("move")
	game.transition.trigger(
		route_name,
		true,
		TransitionOverlayScript.GLITCH_PLACEHOLDER_DUR_SEC,
		Callable(self, "_on_blocking_glitch_complete")
	)

func _on_blocking_glitch_complete() -> void:
	game.music_bank.set_paused(false)
	var f: OverdriveFight = game.fight
	if f == null:
		return
	game.music_bank.play_song(f.song_name, f.song_from, true)
	game.clock = game.music_bank.clock
	if not f._s20_active():
		f.hold = maxf(f.hold, TransitionOverlayScript.GLITCH_POST_HOLD_SEC)
	game.sounds.play("start")

func consume_retry_transition() -> void:
	var f: OverdriveFight = game.fight
	if f == null or f.pending_retry_transition.is_empty():
		return
	if game.maps.open or game.loader.open or game.result.open:
		return
	var route: String = f.pending_retry_transition
	f.pending_retry_transition = ""
	match route:
		"s20_fail_retry":
			# TODO(transition-anim): [s20_fail_retry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			trigger_blocking_glitch("s20_fail_retry")
		"extra_fail_retry":
			# TODO(transition-anim): [extra_fail_retry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			trigger_blocking_glitch("extra_fail_retry")
		"mapper_fail_retry":
			# TODO(transition-anim): [mapper_fail_retry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			trigger_blocking_glitch("mapper_fail_retry")
		_:
			# TODO(transition-anim): [generic_fail_retry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			trigger_blocking_glitch(route)

func _setup_immediate_mapper_glitch(f: OverdriveFight, route_name: String) -> void:
	f._load_song(f.song_name, -1.0, false)
	f.building = false
	f.opening = false
	f.intro = 0.0
	f.intro_len = 0.0
	f.dropped = true
	f.await_song = false
	game._song_asked = "%d %d" % [f.get_instance_id(), f.boss_round]
	if f.cheats.has("mapper"):
		f.cheats["mapper"].start(f)
		f.cheats["mapper"]._pong_book_start(f)
	f.hold = TransitionOverlayScript.GLITCH_POST_HOLD_SEC
	begin_match(f.song_name, f.song_from)
	trigger_blocking_glitch(route_name)

# --- Stage 20 Preload Thread ---

func start_s20_preload() -> void:
	join_s20_preload()
	game._s20_warm_hits = false
	game._s20_preload_thread = Thread.new()
	game._s20_preload_thread.start(func() -> void:
		MapperCheat._ensure_data()
		MapPack.stream()
	)

func join_s20_preload(warm_now: bool = false) -> void:
	if game._s20_preload_thread != null:
		game._s20_preload_thread.wait_to_finish()
		game._s20_preload_thread = null
		game._s20_warm_hits = true
	if warm_now and game._s20_warm_hits:
		game._s20_warm_hits = false
		game.sounds.warm_hits()

func tick_s20_preload(force_finish: bool = false) -> void:
	if game._s20_preload_thread != null:
		if force_finish or not game._s20_preload_thread.is_alive():
			game._s20_preload_thread.wait_to_finish()
			game._s20_preload_thread = null
			game._s20_warm_hits = true
	if game._s20_warm_hits:
		if force_finish:
			game._s20_warm_hits = false
			game.sounds.warm_hits()
		elif game.sounds.warm_hits_step(4):
			game._s20_warm_hits = false

# --- Match & Mode Launchers ---

func start_fight(seed_override: int = -1) -> void:
	var f := OverdriveFight.new(next_seed(seed_override), true)
	f.save_data = game.save
	f.locale = game.locale
	f.god_mode = game.shop.dbg_god
	f.forced_variant = game.forced_variant
	f.forced_revival = game.forced_revival
	game.fight = f
	begin_match(f.song_name, 0.0)

func start_normal_pong(level_idx: int = -1, seed_override: int = -1, opponent_id: String = "") -> void:
	end_test()
	var lv: int = level_idx if level_idx >= 0 else game.save.pong_level
	var f := OverdriveFight.new(next_seed(seed_override), false)
	f.save_data = game.save
	f.locale = game.locale
	f.god_mode = game.shop.dbg_god
	f.setup_normal(lv, opponent_id)
	game.save.stats["play"] = int(game.save.stats.get("play", 0)) + 1
	game.save.write_save()
	game.fight = f
	begin_match("pong", 0.0)
	# TODO(transition-anim): [normal_pong_start] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("normal_pong_start", false)

func start_overdrive_run(is_pro: bool = false, beta_boss_id: String = "", seed_override: int = -1, tryout: bool = false, soft_reboot: bool = false, use_glitch_placeholder: bool = false, refit := false) -> void:
	end_test()
	game.reworks.leave()
	if tryout:
		game._kept = {"fact": game.trophies.fact.duplicate(true), "stats": game.save.stats.duplicate(true)}
		game.trophies.off = true
	if MapPack.current != game.save.beatmap and MapPack.list().has(game.save.beatmap): # the last match ended on its second map
		use_map(game.save.beatmap)
	if beta_boss_id.is_empty() or tryout:
		if not (tryout and (soft_reboot or use_glitch_placeholder)):
			propose()
		game.maps.warm()
	var f := OverdriveFight.new(next_seed(seed_override), true)
	f.locale = game.locale
	f.god_mode = game.shop.dbg_god
	f.forced_variant = game.forced_variant
	f.forced_revival = game.forced_revival
	f.own_course = game.debug_app or not game.show_first.is_empty()
	f.first_boss = game.show_first
	f.tryout = tryout
	f.setup_run(game.save, is_pro, beta_boss_id)
	if refit:
		game.reworks.enter(game, f)
	game.fight = f
	if beta_boss_id.is_empty(): # a test changes nothing in the save, and the chat of level 5 still waits for him
		game.trophies.fact["red"] = true
		game.save.secret["seen"] = true
		game.save.write_save()
	if use_glitch_placeholder and f.ai_id == "mapper":
		_setup_immediate_mapper_glitch(f, "mapper_pause_restart")
		return
	if soft_reboot:
		f.start_soft_reboot()
	begin_match(f.song_name, f.song_from)

func open_overdrive(is_pro: bool = false, force_grok: int = -1) -> void:
	game.shop.hide()
	game.settings.hide()
	game.renderer.menu_extra_modal = false
	game.renderer.menu_extra_rules = false
	game.renderer.menu_show_modal = false
	game.gate.show(is_pro, game.save.player_name, force_grok)
	for sfx_k in game.gate.pending_sfx:
		game.sounds.play(sfx_k)
	game.gate.pending_sfx.clear()
	# TODO(transition-anim): [gate_enter] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("gate_enter", false)

func start_chat(end_chat: bool = false, force_skippable: bool = false, force_pro: Variant = null, force_first: bool = false) -> void:
	end_test()
	var first: bool = force_first or not bool(game.save.secret["seen"]) or not game.show_first.is_empty()
	var pro: bool = bool(force_pro) if force_pro is bool else (game.fight != null and game.fight.pro)
	var lock_chat: bool = not force_skippable and not game.debug_app
	game.paused = false
	game.renderer.pause_open = false
	game.fight = null
	game.renderer.fight = null
	if not end_chat and not lock_chat:
		game.save.secret["seen"] = true
		game.save.fresh_overdrive = false
		game.save.write_save()
	game.renderer.main_gfx.locale = game.locale
	game.chat = ChatScene.new(end_chat, game.renderer.main_gfx, game.save.player_name, game.save.crew().size(), game.save, first, pro, lock_chat)
	game.state = "chat"
	game.music_bank.preload_song("roar") # ready for the click
	game.music_bank.play_song("snake", 0.0, true)
	# TODO(transition-anim): [chat_enter] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("chat_enter", false)

func start_mapper_chat(lock_first: bool = false) -> void:
	end_test()
	game.paused = false
	game.renderer.pause_open = false
	game.renderer.menu_extra_modal = false
	game.renderer.menu_extra_rules = false
	game.fight = null
	game.renderer.fight = null
	game.renderer.main_gfx.locale = game.locale
	game.chat = ChatScene.new(false, game.renderer.main_gfx, game.save.player_name, game.save.crew().size(), game.save, true, false, lock_first, "mapper")
	game.state = "chat"
	game.music_bank.preload_song("roar")
	game.music_bank.play_song("snake", 0.0, true)
	# TODO(transition-anim): [chat_enter] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("chat_enter", false)

func start_final_boss_chat(lock_first: bool = false) -> void:
	end_test()
	join_s20_preload(false)
	game.paused = false
	game.renderer.pause_open = false
	game.renderer.menu_extra_modal = false
	game.renderer.menu_extra_rules = false
	game.fight = null
	game.renderer.fight = null
	game.renderer.main_gfx.locale = game.locale
	game.chat = ChatScene.new(false, game.renderer.main_gfx, game.save.player_name, game.save.crew().size(), game.save, true, false, lock_first, "final_boss")
	game.state = "chat"
	game.music_bank.preload_song("roar")
	game.music_bank.play_song("snake", 0.0, true)
	# TODO(transition-anim): [chat_enter] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("chat_enter", false)

func start_final_boss_fight(pong_cs: float = 0.0, with_crash: bool = false) -> void:
	var fb_key: String = MapPack.final_boss_key()
	if fb_key.is_empty():
		game.menu_router.note("SYS_404 MANQUANTE : RETELECHARGE LE .ZIP")
		return_to_menu()
		return
	end_test()
	join_s20_preload(false)
	MapperCheat.S20Health.set_s20_tier(game.shop.dbg_s20_hp if game.debug_app else 1)
	B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
	game.show_first = ""
	var can_unlock: bool = game.debug_app or bool(game.save.secret.get("final_chat", false))
	if not can_unlock or not MapPack.unlock_s20_vault(can_unlock):
		game.menu_router.note("SYS_404 VERROUILLEE")
		return_to_menu()
		return
	if not bool(game.save.secret.get("s20_played", false)):
		game.save.secret["s20_played"] = true
		game.save.write_save()
	MapPack.select(fb_key)
	map_picture()
	var f: OverdriveFight
	if game._pending_final_fight != null:
		f = game._pending_final_fight
		game._pending_final_fight = null
	else:
		f = OverdriveFight.new(next_seed(), true)
		f.locale = game.locale
		f.god_mode = game.shop.dbg_god
		f.own_course = game.debug_app
		f.setup_extra(game.save)
		f.s20_standalone = true
		f.extra_stage = maxi(0, f.extra_maps_total - 1)
		f.score = [f.extra_stage * OverdriveFight.EXTRA_STAGE_HP, 0]
		f.extra_hp_vis = 1.0
		f.life = [1.0, clampf(1.0 - float(f.score[0]) / float(f.limit(0)), 0.0, 1.0)]
	game.fight = f
	game._song_asked = "%d %d" % [f.get_instance_id(), f.boss_round]
	game._teto_round = "" # ensure Teto always announces OVERDRIVE even when resuming _pending_final_fight
	f.await_song = false
	var target_cs: float = pong_cs if pong_cs > 0.0 else MapperCheat.S20_CS
	if f.cheats.has("mapper"):
		f.cheats["mapper"].s20_pong_cs = target_cs
	if with_crash:
		f.start_s20_crash(target_cs)
		begin_match(f.song_name, f.song_from)
		start_s20_preload()
		return
	game.sounds.warm_hits()
	f._load_song("move", 0.0, false)
	if f.cheats.has("mapper"):
		f.cheats["mapper"].start_final_boss_song(f)
	begin_match("move", 0.0)
	# TODO(transition-anim): [s20_direct_entry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
	game.transition.trigger("s20_direct_entry", false)

func start_show(boss_id: String) -> void:
	if boss_id == "mapper" and not MapPack.ready():
		game.renderer.menu_map_modal = true
		return
	game.show_first = boss_id
	if game.renderer.show_no_chat: # Intentional (owner): the box OVERDRIVE, straight to the scene
		game.renderer.crash_from = preload("../renderer/menu_layout.gd").AUX.get_center()
		start_overdrive_run()
		return
	start_chat(false)

func start_test(from: String = "test") -> void:
	if not MapPack.ready():
		game._test_waits = true
		game.renderer.menu_map_modal = true
		return
	game.show_first = ""
	game.renderer.crash_from = game.renderer.menu_boxes().get(from, Rect2(200.0, 120.0, 0.0, 0.0)).get_center()
	start_overdrive_run(false, "mapper", -1, true)

func start_extra(seed_override: int = -1, keep_map: bool = false, soft_reboot: bool = false, use_glitch_placeholder: bool = false) -> void:
	if not MapPack.ready():
		game._extra_waits = true
		game.renderer.menu_map_modal = true
		return
	end_test()
	MapperCheat.S20Health.set_s20_tier(game.shop.dbg_s20_hp if game.debug_app else 1)
	B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
	game.show_first = ""
	if not keep_map:
		propose()
	game.maps.warm()
	var f := OverdriveFight.new(next_seed(seed_override), true)
	f.locale = game.locale
	f.god_mode = game.shop.dbg_god
	f.forced_variant = game.forced_variant
	f.own_course = game.debug_app
	f.setup_extra(game.save)
	game.fight = f
	if use_glitch_placeholder:
		_setup_immediate_mapper_glitch(f, "extra_pause_restart")
		return
	if soft_reboot:
		f.start_soft_reboot()
	if keep_map:
		game._song_asked = "%d %d" % [f.get_instance_id(), f.boss_round]
		f.await_song = false
	begin_match(f.song_name, f.song_from)

func open_b01_rules() -> void:
	B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
	game.renderer.menu_extra_modal = false
	game.renderer.clear_juice()
	game.bonus = game.Bonus.new()
	game.state = "challenge"
	game.sounds.play("move")

func start_debug_b01(direct: bool) -> void:
	if game.bonus != null:
		game.bonus.debug_force_leave(game)
	if game.fight != null:
		return_to_menu()
	B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
	game.renderer.menu_extra_modal = false
	game.renderer.clear_juice()
	game.bonus = game.Bonus.new()
	game.bonus.debug_bypass = true
	game.state = "challenge"
	if direct:
		game.bonus.debug_start_direct(game)
		if game.bonus.fight != null:
			game.bonus.fight.god_mode = game.shop.dbg_god
	else:
		game.sounds.play("move")
		# TODO(transition-anim): [debug_b01_pact_entry] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
		game.transition.trigger("debug_b01_pact_entry", false)

func debug_launch_boss(boss_id: String, soft_reboot: bool = false, use_glitch_placeholder: bool = false) -> void:
	if game.bonus != null:
		game.bonus.debug_force_leave(game)
	if boss_id == "mapper" and not MapPack.ready():
		game.shop.hide()
		game.renderer.menu_map_modal = true
		return
	game.show_first = boss_id if game.shop.dbg_show else ""
	if game.shop.dbg_show:
		start_chat(false)
		return
	if not game.shop.dbg_over:
		start_normal_pong(game.save.pong_level, -1, boss_id)
		return
	var f := OverdriveFight.new(next_seed(), true)
	f.locale = game.locale
	f.god_mode = game.shop.dbg_god
	f.trial = true
	f.setup_run(game.save, game.shop.dbg_pro, "")
	var idx: int = f.order_ids.find(boss_id)
	if idx >= 0:
		f.order_ids.remove_at(idx)
	var place: int = clampi(game.shop.dbg_place - 1, 0, f.order_ids.size())
	f.order_ids.insert(place, boss_id)
	f.from_round = -1
	f.beaten = place
	if game.shop.dbg_tube >= 0:
		f.suno_tk = game.shop.dbg_tube
	f.enter_round(place)
	if game.shop.dbg_fast:
		f.dropped = true
		f.rest = 0.6
	if game.shop.dbg_rage:
		f.score[0] = f.limit(0) - OverdriveFight.PHASE_AT
		f.life[1] = float(OverdriveFight.PHASE_AT) / float(f.limit(0))
	game.fight = f
	debug_choices()
	if use_glitch_placeholder and boss_id == "mapper":
		_setup_immediate_mapper_glitch(f, "debug_mapper_restart")
		return
	if soft_reboot:
		f.start_soft_reboot()
	begin_match(f.song_name, f.song_from)

func debug_choices() -> void:
	MapperCheat.S20Health.set_s20_tier(game.shop.dbg_s20_hp if game.debug_app else 1)
	B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
	if game.bonus != null and game.bonus.fight != null:
		game.bonus.fight.god_mode = game.shop.dbg_god
		game.bonus.fight.osu_stake_cap_override = game.shop.dbg_osu_stake if game.debug_app else 0
	var f: OverdriveFight = game.fight
	if f != null:
		f.god_mode = game.shop.dbg_god
		f.osu_stake_cap_override = game.shop.dbg_osu_stake if game.debug_app else 0
	if f != null and f.cheats.has("mapper"):
		f.cheats["mapper"].sync_s20_hp_tier()
	if f == null or not f.trial:
		return
	if f.cheats.has("mapper"):
		f.cheats["mapper"].only = game.shop.dbg_mapper_only
		f.cheats["mapper"].force = game.shop.dbg_mapper_force
	if f.cheats.has("suno"):
		f.cheats["suno"].force = game.shop.dbg_suno_force
	if f.cheats.has(f.ai_id):
		f.cheats[f.ai_id].forced_attack = game.shop.dbg_attack if game.shop.dbg_attack in f.cheats[f.ai_id].attacks() else ""
	if f.cheats.has("gemma"):
		f.cheats["gemma"].force_drop = game.shop.dbg_gemma_force
	if game.shop.dbg_trio_force >= 0:
		f.forced_variant = game.shop.dbg_trio_force
	if f.cheats.has("ernie"):
		f.cheats["ernie"].force_scene = game.shop.dbg_ernie_force
		f.cheats["ernie"].force_side = game.shop.dbg_ernie_side

func debug_match_action(act: String) -> void:
	var active_fight: OverdriveFight = game.bonus.fight if (game.bonus != null and game.bonus.fight != null) else game.fight
	if active_fight == null:
		return
	match act:
		"heal":
			if active_fight.extra_rush:
				active_fight.extra_hp = float(active_fight.limit(1))
				active_fight.score[1] = 0
				active_fight.extra_hp_vis = 1.0
				active_fight.life[0] = 1.0
				if active_fight.cheats.has("mapper"):
					var mc_h: MapperCheat = active_fight.cheats["mapper"]
					if not mc_h.s20.is_empty():
						mc_h.s20.manual["lazer_hp"] = 100.0
					if not mc_h.rx.is_empty() and bool(mc_h.rx.get("manual", false)):
						mc_h.rx["lazer_hp"] = 100.0
			else:
				active_fight.score[1] = 0
				active_fight.life[0] = 1.0
		"boss_1hp":
			active_fight.score[0] = maxi(0, active_fight.limit(0) - 1)
			active_fight.life[1] = 1.0 / float(maxi(1, active_fight.limit(0)))
		"restart":
			if game.bonus != null:
				game.bonus.debug_start_direct(game)
			else:
				restart_match(false)
		"phase":
			if active_fight.extra_rush:
				var cap_hp: int = active_fight.extra_stage_cap()
				active_fight.score[0] = cap_hp if cap_hp < active_fight.limit(0) else maxi(active_fight.score[0], active_fight.limit(0) - 5)
			else:
				active_fight.score[0] = maxi(active_fight.score[0], active_fight.limit(0) - OverdriveFight.PHASE_AT)
		"cheat":
			active_fight.dropped = true
			active_fight.active_cheats.clear()
			active_fight.soon = 0.3
			active_fight.soon_ids = [active_fight.ai_id]
		"win", "lose":
			var w: bool = act == "win"
			active_fight.falling = false
			active_fight.pause_left = 0.0
			active_fight.revived = true
			active_fight.intro = 0.0
			if active_fight.extra_rush and w:
				active_fight.extra_stage = maxi(0, active_fight.extra_maps_total - 1)
				active_fight.extra_switching = false
			active_fight.score = [active_fight.limit(0), 0] if w else [0, active_fight.limit(1)]
			if not w:
				active_fight.hearts = 1
				if active_fight.extra_rush:
					active_fight.extra_hp = 0.0
			active_fight.balls.clear()
			active_fight.over = true

func debug_open_screen(name: String) -> void:
	if game.bonus != null and name not in ["b01_direct", "b01_pact"]:
		game.bonus.debug_force_leave(game)
	match name:
		"chat_plot": start_chat(false, true, false, true)
		"chat_after": start_chat(true, true, false)
		"chat_pro": start_chat(true, true, true)
		"chat_mapper": start_mapper_chat(false)
		"chat_final": start_final_boss_chat(false)
		"final_boss_route":
			# Real Deity Mode route: uses the exact crash intro + preload pipeline when dbg_s20_crash is ON.
			game._pending_final_fight = null
			game.renderer.crash_from = Vector2(200.0, 128.0)
			start_final_boss_fight(game.shop.dbg_s20_cs, game.shop.dbg_s20_crash)
		"final_boss", "final_boss_425", "final_boss_45":
			game._pending_final_fight = null
			# Legacy direct CS entries retained for automated debug_test.gd parity.
			start_final_boss_fight(ShopOverlay.DEBUG_S20_CS[name])
		"b01_direct":
			start_debug_b01(true)
		"b01_pact":
			start_debug_b01(false)
		"gate_claude":
			return_to_menu()
			open_overdrive(game.shop.dbg_pro, 0)
		"gate_grok":
			return_to_menu()
			open_overdrive(game.shop.dbg_pro, 1)
		"extra":
			game.renderer.crash_from = Vector2(200.0, 128.0)
			start_extra()
		"reset_chats":
			game.save.secret["seen"] = false
			game.save.secret["mapper_chat"] = false
			game.save.secret["final_chat"] = false
			game.save.secret["s20_played"] = false
			game.save.secret["after_chat"] = false
			game.save.secret["after_pro_chat"] = false
			game.save.write_save()
			game.menu_router.note("CHATS REINITIALISES")
		"menu": return_to_menu()
		"maps": open_maps()

func begin_match(song_key: String, from_sec: float) -> void:
	if song_key == "move":
		game.sounds.warm_hits()
	game.paused = false
	game.pause_count = 0.0
	game.renderer.pause_open = false
	game.renderer.fight = game.fight
	if game.fight != null: # V3-C03: wire sound board for boss heartbeat
		game.fight.sounds = game.sounds
	game.renderer.clear_juice()
	game.renderer.reset_interpolation()
	game.fixed = FixedSteps.new()
	game.state = "fight"
	if game.sounds != null: # V3-C06: enter combat voice/reverb staging (Teto radio, Bruits carve, arena reverb)
		game.sounds.set_combat(true, game.fight.ai_id if game.fight != null and game.fight.boss else "")
	game.music_bank.set_offset_ms(float(game.save.audio_offset_ms))
	if game.fight.building:
		game.music_bank.play_opening(song_key, from_sec)
	else:
		game.music_bank.play_song(song_key, from_sec, true)
	game.clock = game.music_bank.clock
	if game.fight.building:
		game.renderer.crash_tex = game._screen_copy() # after the music: the growl must not wait for it
	elif game.fight.rebooting:
		game.renderer.crash_tex = game._screen_copy()
		game.sounds.play("crush")
	else:
		game.sounds.play("start")

func pay_fight_coins() -> void:
	var f: OverdriveFight = game.fight
	if f == null or f.paid_awarded:
		return
	f.paid_awarded = true
	var earned: int = ShopOverlay.gain_for_fight(f)
	if earned > 0:
		game.save.coins += earned
		game.save.write_save()
		game.sounds.play("toast")

func return_to_menu() -> void:
	game.reworks.leave()
	var had_active_screen: bool = game.state != "start" or game.bonus != null or game.chat != null or game.fight != null or game.maps.open or game.loader.open or game.result.open
	game.transition.cancel()
	join_s20_preload(false)
	if game.loader.open or game.result.open or game.maps.open:
		game.loader.open = false
		game.result.open = false
		game.maps.hide()
		game.maps_in_run = false
		game.music_bank.loader_fade = 1.0
		game.music_bank.set_paused(false)
	end_test()
	var f: OverdriveFight = game.fight
	if f != null and not f.over and not f.auto and f.score[0] < f.score[1]:
		game.trophies.fact["quit"] = true
	pay_fight_coins()
	game.show_first = ""
	game.paused = false
	game.pause_count = 0.0
	game.renderer.pause_open = false
	game.gate.hide()
	game._end_pick_mode = ""
	game._pending_final_fight = null
	MapPack.lock_s20_vault()
	game.state = "start"
	if game.sounds != null: # V3-C06: restore clear menu voice and baseline Bruits/Teto buses
		game.sounds.set_combat(false)
	game.chat = null
	game.fight = null
	game.renderer.fight = null
	game.renderer.clear_juice()
	game.menu_router.sync_menu_ui()
	game.music_bank.set_paused(false)
	game.music_bank.play_song("chainsaw")
	if had_active_screen:
		# TODO(transition-anim): [return_to_menu] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
		game.transition.trigger("return_to_menu", false)

# --- Restart / Retry / Game Over / Result Flow ---

func restart_from_gameover(from_pos: Vector2 = Vector2(200.0, 210.0)) -> void:
	if game.fight == null:
		return
	game.renderer.crash_from = from_pos
	game.renderer.end_hot = ""
	restart_match(true)

func restart_match(retry: bool) -> void:
	var f: OverdriveFight = game.fight
	if f == null:
		return
	if not f.boss:
		start_normal_pong(f.level_idx, -1, f.ai_id)
	elif f.s20_standalone:
		start_final_boss_fight(f.cheats.mapper.s20_pong_cs, true)
	elif f.extra_rush:
		var keep_regular_map: bool = MapPack.current != MapPack.final_boss_key()
		if retry:
			# Game Over retry keeps soft_reboot (CrashScene.draw_reboot), while ensuring a route final resets to regular maps.
			start_extra(-1, keep_regular_map, true, false)
		else:
			# Pause -> Restart resets stage to 0 and enters live gameplay via unified glitch placeholder (never Smash Pong card).
			# TODO(transition-anim): [extra_pause_restart] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			start_extra(-1, keep_regular_map, false, true)
	elif f.trial:
		if not retry and f.ai_id == "mapper":
			# TODO(transition-anim): [debug_mapper_restart] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			debug_launch_boss(f.ai_id, false, true)
		else:
			debug_launch_boss(f.ai_id, retry, false)
	else:
		if not retry and f.uses_course_checkpoint():
			game.save.clear_course()
		if not retry and f.ai_id == "mapper":
			# TODO(transition-anim): [mapper_pause_restart] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
			start_overdrive_run(f.pro, f.ai_id if f.beta else "", -1, f.tryout, false, true)
		else:
			start_overdrive_run(f.pro, f.ai_id if f.beta else "", -1, f.tryout, retry, false, f.refit != null)

func swap_after_loss() -> void:
	var f: OverdriveFight = game.fight
	f.end_t = 1.0
	f.resume_after_death()
	f.pending_retry_transition = "" # MapSelect handles its own transition after swapping maps
	game.maps_in_run = true
	game.renderer.clear_juice()
	game.maps.show_next("", f.maps_played)
	sync_map_select_ui()
	maps_picked()

func result_done(act: String = "play") -> void:
	if not game.result.open or game.result.age < 0.4:
		return
	var was_failed: bool = game.result.failed
	var was_next: bool = game.result.next
	game.result.open = false
	game.result.hot = ""
	game.music_bank.set_paused(false)
	var f: OverdriveFight = game.fight
	if was_failed:
		if act == "other" and MapPack.list().size() > 1:
			if f != null and f.falling:
				swap_after_loss()
			elif f != null:
				open_end_map_select()
		else:
			if f != null and f.falling:
				f.end_t = 1.0
				f.resume_after_death()
				consume_retry_transition()
			elif f != null and game.state == "end":
				restart_from_gameover(Vector2(114.0, 225.0))
		return
	if was_next:
		next_map()

func open_end_map_select() -> void:
	if game.fight == null:
		return
	game.renderer.end_hot = ""
	game._end_pick_mode = "extra" if game.fight.extra_rush else "mapper"
	game.maps_in_run = true
	game.maps.show()
	sync_map_select_ui()
	maps_picked()

func action(by_click: bool = false, key: int = KEY_SPACE) -> void:
	if game.state == "chat" and game.chat != null:
		game.chat.push(false)
	elif game.state == "fight":
		var f: OverdriveFight = game.fight
		if f.falling:
			# V2-B03: Space = fast rematch (same boss, card skipped, <= 1.5 s); click keeps the existing 0.8 s retry.
			if by_click or not f.has_method("rematch") or not f.rematch():
				f.resume_after_death()
			consume_retry_transition()
		elif f.is_animation_locked() or game.transition.blocks_gameplay():
			pass
		elif not by_click or game.save.click_smash:
			game._sync_live_fight_clock()
			var tap_key: int = MOUSE_BUTTON_LEFT if by_click else key
			if f.cheats.has("mapper"):
				f.cheats.mapper.press_pong_key(tap_key)
			f.swing()
			game._flush_instant_fight_sfx()
	elif game.state == "end":
		var f_end: OverdriveFight = game.fight
		if f_end != null and not f_end.boss:
			if game.save.waiting_overdrive():
				start_chat(false)
			else:
				start_normal_pong()
		elif f_end != null and f_end.outcome == "lose":
			if f_end.end_t >= 0.45:
				restart_from_gameover(Vector2(200.0, 210.0))
		elif f_end != null and f_end.extra_rush:
			return_to_menu()
		elif f_end != null and f_end.won_all and not f_end.beta and not f_end.pro:
			start_chat(true)
		elif f_end != null and f_end.beta:
			return_to_menu()
		else:
			game.renderer.crash_from = Vector2(200.0, 210.0)
			start_overdrive_run(f_end.pro if f_end != null else false)
	else:
		start_normal_pong()

func step_level(by: int) -> void:
	game.save.set_level(game.save.pong_level + by)
	game.sounds.play("move")
	if game.state == "fight" and game.fight != null:
		game.fight.setup_normal(game.save.pong_level, game.fight.ai_id)

# --- MapSelect / MapLoader Orchestration ---

func loading() -> void:
	game.sounds.warm_hits()
	game.maps.open = false # keep done until the new map starts
	game.loader.show(MapPack.info(), game.maps._tex(MapPack.current), game.music_bank.sample_time())
	floor_now()

func map_picture() -> void: # each layer of the picture keeps its own images
	if not game.maps.floors.has(MapPack.current):
		if MapperCheat.behavior.final_boss:
			game.maps.floors[MapPack.current] = MapPack.floor_art(MapPack.current)
		else:
			game.maps.warm()
	for layer in [game.renderer.main_gfx, game.renderer.hud_gfx]:
		layer.imgs["bg-mapper"] = game.maps.floors.get(MapPack.current)
		if MapPack.current == "sys-404":
			layer.imgs["s20-bg"] = game.maps._tex(MapPack.current)
			layer.imgs["s20-bg-alt"] = MapPack.alt_art(MapPack.current)

func use_map(key: String) -> void:
	MapPack.select(key)
	game._floor_late = not game.maps.covers() # the arena that still shows keeps its own picture
	if not game._floor_late:
		map_picture()
	if not game.maps.continuing: # the second map of a match is not player's choice
		game.save.beatmap = MapPack.current
		game.save.write_save()

func floor_now() -> void:
	if game._floor_late:
		game._floor_late = false
		map_picture()
		game.renderer.clear_juice() # nothing runs under the maps: the last glitch of the match would stay on them

func map_waits() -> bool:
	var f: OverdriveFight = game.fight
	if f.extra_rush:
		return f.extra_stage < f.extra_maps_total - 1 and (MapPack.playable_list().size() > 1 or not MapPack.final_boss_key().is_empty())
	return f.ai_id == "mapper" and f.song_name == "move" and MapPack.playable_list().size() > 1

func next_map() -> void:
	var f: OverdriveFight = game.fight
	if not f.maps_played.has(MapPack.current):
		f.maps_played.append(MapPack.current)
	# Stage 19 -> Stage 20 (Final Boss Song: Stage 20): trigger the Map 20 Final Boss Chat automatically!
	var fb_key: String = MapPack.final_boss_key()
	if f != null and f.extra_rush and not fb_key.is_empty() and f.extra_stage == f.extra_maps_total - 2:
		if f.hearts < f.max_hearts:
			f.hearts += 1
		f.extra_score.on_map_clear(f.extra_stage)
		f.extra_stage = f.extra_maps_total - 1
		f.score[0] = f.extra_stage * OverdriveFight.EXTRA_STAGE_HP
		f.score[1] = 0
		f.extra_hp_vis = 1.0
		f.life = [1.0, clampf(1.0 - float(f.score[0]) / float(f.limit(0)), 0.0, 1.0)]
		game._pending_final_fight = f
		start_final_boss_chat(not bool(game.save.secret.get("final_chat", false)) and not game.debug_app)
		return
	game.maps_in_run = true
	game.maps.show_next(MapPack.current, f.maps_played)
	sync_map_select_ui()
	maps_picked()

func propose(key: String = REFERENCE) -> void:
	if key != MapPack.current and MapPack.playable_list().has(key):
		use_map(key)

func open_maps(key: String = REFERENCE) -> void:
	if game.state != "start":
		return_to_menu()
	game.shop.hide()
	game._shop_was = false
	game.maps_in_run = false
	propose(key)
	game.maps.show(bool(game.save.secret.get("final_chat", false)))
	sync_map_select_ui()
	maps_picked()

func ask_song(delta: float) -> void:
	var f: OverdriveFight = game.fight
	if f == null or f.ai_id != "mapper" or f.song_name != "move" or (f.beta and not f.tryout) or f.trial or f.over:
		return
	var here: String = "%d %d" % [f.get_instance_id(), f.boss_round]
	if here != game._song_asked:
		game._song_asked = here
		game._song_wait = 0.0
		f.await_song = MapPack.ready()
	if not f.await_song or f.building:
		return
	var bar: int = floori((f.song_time - f.drop_time) / (4.0 * float(MapPack.info()["beat"])) + 0.0001)
	if f.intro > OverdriveFight.CARD_UP:
		game._song_bar = bar
		return
	game._song_wait += delta
	if bar == game._song_bar and game._song_wait < 1.6: # a stuck sound card does not hold the run
		return
	f.await_song = false
	game.maps_in_run = true
	if MapPack.list().size() == 1:
		loading()
		return
	game.maps.show()
	game.maps.from_card = true
	sync_map_select_ui()

func song_picked() -> void:
	var from_menu: bool = not game.maps_in_run
	game.maps_in_run = false
	floor_now()
	var second: bool = game.maps.continuing
	var pick_mode: String = game._end_pick_mode
	game._end_pick_mode = ""
	var cleared: bool = not game.maps.done.is_empty()
	game.maps.hide()
	if not pick_mode.is_empty():
		game.renderer.crash_from = Vector2(200.0, 210.0)
		if pick_mode == "extra":
			start_extra(-1, true, true)
		else:
			start_overdrive_run(false, "mapper", -1, game.fight.tryout, true)
		return
	if from_menu:
		if game.save.osu_mode in ["boss", "predict_boss"]:
			start_extra(-1, true)
		else:
			start_overdrive_run(false, "mapper")
			game.fight.osu_play_mode = "predict_normal"
		var f0: OverdriveFight = game.fight
		f0.intro = 0.0
		f0.building = false
		f0.soon = 0.0
		f0.soon_ids.clear()
		f0.cheats["mapper"].first_map(f0)
		f0.take_events()
		game.renderer.reset_interpolation()
		return
	var f: OverdriveFight = game.fight
	if second:
		f.next_song(cleared)
	else:
		f.start_with_song()
		f.soon = 0.0
		f.soon_ids.clear()
		f.cheats["mapper"].first_map(f)
	f.take_events()
	game.renderer.reset_interpolation()
	game.music_bank.play_song(f.song_name, f.song_from, true)
	game.clock = game.music_bank.clock

func leave_maps(after: Callable) -> void:
	var beat: float = float(MapPack.info()["beat"])
	var at: float = game.music_bank.sample_time() - MusicBank.cue("move") + 0.4
	game.maps.leave(after, 0.4 + ceilf(at / beat) * beat - at)

func close_maps() -> void:
	if game.maps.final_only and game.maps_in_run:
		return
	if game.maps_in_run and game.maps.on_final():
		game.maps.refresh()
		maps_picked()
		return
	if game.maps_in_run:
		leave_maps(Callable(self, "loading"))
	else:
		game.maps.leave(Callable(self, "maps_closed"))

func maps_closed() -> void:
	game.maps.hide()
	game.music_bank.play_song("chainsaw")
	game.sounds.play("move")

func maps_picked() -> void:
	if game.maps.maps.is_empty():
		return
	if game.maps.on_final():
		if game.music_bank.current_song == "move":
			game.music_bank.stop_song()
		return
	use_map(game.maps.maps[game.maps.at])
	game.music_bank.play_song("move", MusicBank.cue("move"), true)

func sync_map_select_ui() -> void:
	var f: OverdriveFight = game.fight
	var at_run_start: bool = f != null and f.extra_stage == 0 and f.maps_played.is_empty() and not game.maps.continuing
	if at_run_start and game.save.has_mapper_save():
		game.maps.token_mode = "load"
		game.maps.token_count = 1
	elif game.maps_in_run and f != null and f.ai_id == "mapper":
		if f.mapper_save_tokens > 0:
			game.maps.token_mode = "save"
			game.maps.token_count = f.mapper_save_tokens
		else:
			game.maps.token_mode = "saved"
			game.maps.token_count = 0
	elif game.save.has_mapper_save():
		game.maps.token_mode = "load"
		game.maps.token_count = 1
	else:
		game.maps.token_mode = "none"
		game.maps.token_count = 0

func use_mapper_save_token() -> void:
	if game.maps.final_only:
		return
	var f: OverdriveFight = game.fight
	if game.maps.token_mode == "save" and f != null and f.ai_id == "mapper" and f.mapper_save_tokens > 0:
		f.mapper_save_tokens -= 1
		game.save.save_mapper_checkpoint(f.export_mapper_checkpoint(game.maps.done))
		sync_map_select_ui()
		game.sounds.play("power")
		game.menu_router.note("JETON UTILISE : RUN SAUVEGARDEE")
	elif game.maps.token_mode == "load" and game.save.has_mapper_save():
		var cp: Dictionary = game.save.mapper_run_save.duplicate(true)
		var mode_str: String = str(cp.get("mode", "boss"))
		game.save.clear_mapper_save()
		game._end_pick_mode = ""
		game.maps.hide()
		end_test()
		MapperCheat.S20Health.set_s20_tier(game.shop.dbg_s20_hp if game.debug_app else 1)
		B01Hp.set_tier(game.shop.dbg_b01_hp if game.debug_app else 0)
		game.show_first = ""
		game.maps.warm()
		var restored := OverdriveFight.new(next_seed(), true)
		restored.locale = game.locale
		restored.god_mode = game.shop.dbg_god
		restored.forced_variant = game.forced_variant
		restored.own_course = game.debug_app
		if bool(cp.get("extra_rush", true)):
			restored.setup_extra(game.save, mode_str)
		else:
			restored.setup_run(game.save, false, "mapper")
			restored.osu_play_mode = mode_str
		restored.restore_mapper_checkpoint(cp)
		game.fight = restored
		game.renderer.fight = restored
		game.state = "fight"
		game._song_asked = "%d %d" % [restored.get_instance_id(), restored.boss_round]
		restored.await_song = false
		game.maps_in_run = true
		game.maps.show_next(str(cp.get("done", "")), restored.maps_played)
		sync_map_select_ui()
		maps_picked()
		game.sounds.play("start")
		game.menu_router.note("CHECKPOINT MAPPERATOR CHARGE")
		# TODO(transition-anim): [checkpoint_load] Replace glitch placeholder with dedicated animation (e.g. Kobaryo-style reset shutter or Deity crash intro).
		game.transition.trigger("checkpoint_load", false)
	else:
		game.sounds.play("couac")
		game.menu_router.note("JETON DISPO PENDANT UNE RUN MAPPERATOR" if game.maps.token_mode == "none" else "JETON DEJA UTILISE SUR CETTE RUN")

func maps_do(z: String) -> void:
	if not game.maps.open or game.maps.leaving >= 0.0:
		return
	match z:
		"pin":
			if not game.maps.final_key.is_empty():
				maps_move(game.maps.maps.size() - 1 - game.maps.at)
		"back":
			close_maps()
		"save_token":
			if not game.maps.final_only:
				use_mapper_save_token()
		"random":
			var count: int = game.maps.maps.size() - int(not game.maps.final_key.is_empty())
			if not game.maps.continuing and count > 0:
				var target: int = randi_range(0, count - 1) if game.maps.on_final() else (game.maps.at + randi_range(1, maxi(1, count - 1))) % count
				maps_move(target - game.maps.at)
		"play":
			if game.maps.maps.is_empty():
				return
			if game.maps.is_locked(game.maps.maps[game.maps.at]):
				game.sounds.play("couac")
				return
			if game.maps.on_final():
				if game.maps.age < 0.40 or not (bool(game.save.secret.get("final_chat", false)) or game.debug_app):
					return
				game.renderer.crash_from = game.maps._card_box(game.maps.at).get_center()
				game.maps.hide()
				game.maps_in_run = false
				game._floor_late = false
				start_final_boss_fight(game._final_cs, true)
				return
			game.sounds.play("start")
			leave_maps(Callable(self, "loading"))
		_:
			if z.begins_with("map"):
				var i: int = int(z.trim_prefix("map"))
				if game.maps.is_locked(game.maps.maps[i]) and game.maps.maps[i] != game.maps.final_key:
					game.sounds.play("couac")
				elif i == game.maps.at:
					maps_do("play")
				elif game.maps.move(i - game.maps.at):
					game.sounds.play("move")
					maps_picked()

func maps_move(by: int) -> void:
	if game.maps.leaving < 0.0 and game.maps.move(by):
		game.sounds.play("move")
		maps_picked()

func maps_key(key: int) -> void:
	if key == KEY_ESCAPE:
		close_maps()
	elif key in [KEY_UP, KEY_LEFT, KEY_W, KEY_Z]:
		maps_move(-1)
	elif key in [KEY_DOWN, KEY_RIGHT, KEY_S]:
		maps_move(1)
	elif key == KEY_F2:
		maps_do("random")
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		maps_do("play")
