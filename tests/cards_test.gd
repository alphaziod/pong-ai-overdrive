extends SceneTree

# End-to-end verification for the 732-card catalog, 4-tier rarity system (UP/UR/R/C),
# 4 categories (OS/TECH/SOFT/AI), '<Name>-chan' naming, CardFx rarity visual filters,
# LRU texture cap, unified single booster pack, scrollable/filterable Album, Reveal, and Zoom.

const AlbumView = preload("res://core/shop/album_view.gd")
const CardFx = preload("res://core/shop/card_fx.gd")

const EXPECTED_CARD_COUNT: int = 732
const EXPECTED_UP_COUNT: int = 91
const EXPECTED_UR_COUNT: int = 241
const EXPECTED_R_COUNT: int = 200
const EXPECTED_C_COUNT: int = 200

const LEGACY_IDS: Array[String] = [
	"arch-ultra", "arch-rare", "azure-claudia-ultra", "fedora-ultra",
	"firefox-ultra", "windows-7-nanami-ultra", "windows-8-yu-et-ai-ultra", "windows-95-ultra",
]

# Representative cards from the Batch NEW expansion across every tier and card kind.
const NEW_BATCH_SAMPLE_IDS: Array[String] = [
	"kubernetes-chan-commune",
	"arduino-ultra",
	"cachyos-rare",
	"osu-commune",
	"ai-codex-ultra",
	"ai-codex-fantasy-ultra",
	"up-duo-codex-claude-code",
	"up-duo-codex-fantasy-claude-grimoire",
]

var bad: int = 0

func check(ok: bool, what: String) -> void:
	if not ok:
		bad += 1
		printerr("CARDS FAILED: " + what)

func _init() -> void:
	if OS.get_environment("XDG_DATA_HOME").is_empty() and OS.get_environment("CI").is_empty():
		print("CARDS FAILED: no XDG_DATA_HOME, refusing to touch real save")
		quit(1)
		return

	var g: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	await process_frame
	g.renderer.menu_name_modal = false
	var gfx: ArcadeGfx = g.renderer.hud_gfx

	# 1. Catalog integrity: 732 unique cards, 4 rarities, 4 categories, '-chan' names, every .webp present, legacy IDs preserved.
	var list: Array[Dictionary] = ShopOverlay.cartes()
	check(list.size() == EXPECTED_CARD_COUNT, "%d cards in cartes.json (got %d)" % [EXPECTED_CARD_COUNT, list.size()])
	var seen: Dictionary = {}
	var by_r: Dictionary = {}
	var by_c: Dictionary = {}
	for c in list:
		var cid: String = str(c.get("id", ""))
		var nom: String = str(c.get("nom", ""))
		var rar: String = str(c.get("rarete", ""))
		var cat: String = str(c.get("cat", ""))
		check(not cid.is_empty() and not seen.has(cid), "unique card id: " + cid)
		seen[cid] = true
		check(nom.ends_with("-chan"), "card name ends with -chan: %s (%s)" % [nom, cid])
		check(rar in ["prismatic", "ultra", "rare", "commune"], "valid rarity %s for %s" % [rar, cid])
		check(cat in ["os", "tech", "soft", "ai"], "valid category %s for %s" % [cat, cid])
		check(FileAccess.file_exists("res://assets/img/cartes/%s.webp" % cid) or ResourceLoader.exists("res://assets/img/cartes/%s.webp" % cid), "webp exists for %s" % cid)
		by_r[rar] = int(by_r.get(rar, 0)) + 1
		by_c[cat] = int(by_c.get(cat, 0)) + 1
	for lid in LEGACY_IDS:
		check(seen.has(lid), "legacy card ID preserved for save compat: " + lid)
	for nid in NEW_BATCH_SAMPLE_IDS:
		check(seen.has(nid), "new batch card ID present: " + nid)
		check(CardFx.get_card_tex(nid) != null, "new batch card texture loads: " + nid)
	check(int(by_r.get("prismatic", 0)) == EXPECTED_UP_COUNT, "%d UP cards (got %d)" % [EXPECTED_UP_COUNT, int(by_r.get("prismatic", 0))])
	check(int(by_r.get("ultra", 0)) == EXPECTED_UR_COUNT, "%d UR cards (got %d)" % [EXPECTED_UR_COUNT, int(by_r.get("ultra", 0))])
	check(int(by_r.get("rare", 0)) == EXPECTED_R_COUNT, "%d R cards (got %d)" % [EXPECTED_R_COUNT, int(by_r.get("rare", 0))])
	check(int(by_r.get("commune", 0)) == EXPECTED_C_COUNT, "%d C cards (got %d)" % [EXPECTED_C_COUNT, int(by_r.get("commune", 0))])
	for cat_k in ["os", "tech", "soft", "ai"]:
		check(int(by_c.get(cat_k, 0)) > 0, "category %s populated (%d)" % [cat_k, int(by_c.get(cat_k, 0))])

	# 2. Drop-rate sanity across 2000 draws from the single unified pack: C > R > UR > UP, all 4 tiers drop.
	var sim_counts: Dictionary = {"prismatic": 0, "ultra": 0, "rare": 0, "commune": 0}
	var sim_cats: Dictionary = {"os": 0, "tech": 0, "soft": 0, "ai": 0}
	for _i in range(2000):
		var picked: Dictionary = g.shop.pick_item(list)
		sim_counts[str(picked["rarete"])] += 1
		sim_cats[str(picked["cat"])] += 1
	check(sim_counts["prismatic"] >= 25 and sim_counts["prismatic"] <= 110, "UP drop rate ~3%% (got %d/2000)" % sim_counts["prismatic"])
	check(sim_counts["commune"] > sim_counts["rare"] and sim_counts["rare"] > sim_counts["ultra"] and sim_counts["ultra"] > sim_counts["prismatic"],
		"drop order C > R > UR > UP (%s)" % str(sim_counts))
	for ck in ["os", "tech", "soft", "ai"]:
		check(sim_cats[ck] > 50, "unified pack drops %s cards (%d/2000)" % [ck, sim_cats[ck]])

	# 3. Real Album E2E: unlock one card per rarity, test category & rarity filter clicks, scroll, zoom, and LRU cache cap.
	var samples: Dictionary = {}
	for c in list:
		var r: String = str(c["rarete"])
		if not samples.has(r):
			samples[r] = c
			g.save.own[str(c["id"])] = 2
	g.shop.show("album", g.save, g.trophies)
	g.renderer.render_frame()
	check(g.shop._scroll_max > 18000.0, "732-card album scrolls (scroll_max=%.1f)" % g.shop._scroll_max)
	for z in g.shop._zones:
		check(float(z["x"]) >= 12.0 and float(z["x"]) + float(z["w"]) <= 388.0, "album zone in 12..388 grid: %s" % str(z))

	# Test each category filter and each rarity filter via real clicks + render frames.
	for cat_k in ["os", "tech", "soft", "ai", "all"]:
		g.shop._run_action("album_cat", cat_k, g)
		g.renderer.render_frame()
		var expected_n: int = list.size() if cat_k == "all" else int(by_c[cat_k])
		check(AlbumView.filtered_cards(list, g.shop.album_cat, g.shop.album_rar).size() == expected_n, "cat filter %s -> %d" % [cat_k, expected_n])
	for rar_k in ["prismatic", "ultra", "rare", "commune", "all"]:
		g.shop._run_action("album_rar", rar_k, g)
		g.renderer.render_frame()
		var expected_r: int = list.size() if rar_k == "all" else int(by_r[rar_k])
		check(AlbumView.filtered_cards(list, g.shop.album_cat, g.shop.album_rar).size() == expected_r, "rarity filter %s -> %d" % [rar_k, expected_r])

	# Zoom every rarity tier (C, R, UR, UP) in both FR and EN to prove CardFx renders cleanly across all 4 filters.
	for lang in [false, true]:
		g.locale.english = lang
		for rar_k in ["commune", "rare", "ultra", "prismatic"]:
			g.shop.zoomed_card = samples[rar_k]
			g.renderer.render_frame()
			check(is_equal_approx(g.renderer.hud_canvas.global_alpha, 1.0), "alpha restored after zoom %s (en=%s)" % [rar_k, str(lang)])
	g.shop.zoomed_card = {}
	g.locale.english = false

	# 4. Real Booster Buy + Flip Reveal E2E with live CardFx rendering.
	g.save.coins = ShopOverlay.BOOSTER_COST * 2
	var pulled: Array[Dictionary] = g.shop.buy_pack(g.save, g.trophies, "cards", g.sounds)
	check(pulled.size() == 2 and g.shop.tab == "reveal", "buying unified cards booster opens reveal with 2 cards")
	g.renderer.render_frame()
	for entry in pulled:
		g.shop._flip_card(entry, g)
	g.renderer.render_frame()
	# Also force a prismatic reveal render to verify UP reveal FX directly.
	var forced_reveal: Array[Dictionary] = [{"c": samples["prismatic"], "n": 1, "back": 0, "flipped": true}, {"c": samples["ultra"], "n": 2, "back": 1200, "flipped": true}]
	g.shop.reveal_cards = forced_reveal
	g.renderer.render_frame()
	check(is_equal_approx(g.renderer.hud_canvas.global_alpha, 1.0), "alpha restored after UP/UR reveal render")

	# 5. LRU texture cache cap: loading 100 distinct cards never exceeds CARD_TEX_CACHE_MAX (72).
	for i in range(100):
		CardFx.get_card_tex(str(list[i]["id"]))
	check(CardFx._tex_cache.size() <= CardFx.CARD_TEX_CACHE_MAX, "card texture cache capped <= %d (got %d)" % [CardFx.CARD_TEX_CACHE_MAX, CardFx._tex_cache.size()])

	print("CARDS TEST OK (%d cards, UP=%d UR=%d R=%d C=%d, filters+fx+reveal+zoom+LRU)" % [list.size(), by_r["prismatic"], by_r["ultra"], by_r["rare"], by_r["commune"]] if bad == 0 else "CARDS TEST FAILED: %d" % bad)
	quit(1 if bad > 0 else 0)
