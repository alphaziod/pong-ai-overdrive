class_name EntranceScene
extends RefCounted

const Arena = preload("renderer/entrance/arena.gd")
const Card = preload("renderer/entrance/card.gd")
const Cut = preload("renderer/entrance/cut.gd")
const REVEAL_SEC := 0.86
const CLOSE_SEC := 0.32
const IMPACT_SEC := 0.29
const KO_CLOSE_SEC := 0.46
const DOCK_SEC := 0.41
const HUD_FACE := Vector2(ArcadeGfx.W - 24, 20)

# Keep the entire card up for the map selector, including a late audio clock.
static func covers_arena(f: OverdriveFight) -> bool:
	return f.building or f.s20_intro or f.rebooting or f.await_song or f.intro > REVEAL_SEC

static func close_after_ko(view: PongArenaRenderer) -> void:
	var f := view.fight
	if f.ko_next and f.pause_left < KO_CLOSE_SEC:
		var col := Color(CheatRegistry.ai_info(f.ai_id).col)
		Cut.shutters(view.canvas, smoothstep(0.0, KO_CLOSE_SEC, f.pause_left), col, view.game.light_mode)

# Only read fight clocks. A slow frame, a pause or the song picker cannot leave
# a tween playing over the next boss. MapSelect supplies its own exit to land.
static func draw(view: PongArenaRenderer, f: OverdriveFight, leave := -1.0, land := Vector2.ZERO) -> void:
	var col := Color(CheatRegistry.ai_info(f.ai_id).col)
	var t := maxf(0.0, f.intro_len - f.intro)
	var light: bool = view.game.light_mode
	if leave >= 0.0 or f.await_song:
		var out := maxf(leave, 0.0)
		Card.draw(view, f, col, t, out)
		Card.portrait(view, t, out, land, 16.0)
		if t < IMPACT_SEC:
			Cut.shutters(view.canvas, smoothstep(0.0, IMPACT_SEC, t), col, light)
		return
	if f.intro > REVEAL_SEC:
		Card.draw(view, f, col, t, 0.0)
		if light:
			Card.portrait(view, t, 0.0, HUD_FACE, 28.0)
		Cut.shutters(view.canvas, smoothstep(REVEAL_SEC, REVEAL_SEC + CLOSE_SEC, f.intro), col, light)
	else:
		var room: Script = Salles.spec_for(f.ai_id).get("entrance", Arena)
		room.draw(view, 1.0 - clampf(f.intro / REVEAL_SEC, 0, 1), col)
	if not light and f.intro > DOCK_SEC:
		var dock := 1.0 - smoothstep(DOCK_SEC, REVEAL_SEC + CLOSE_SEC, f.intro)
		Card.portrait(view, t, dock, HUD_FACE, 28.0)
	if t < IMPACT_SEC:
		Cut.shutters(view.canvas, smoothstep(0.0, IMPACT_SEC, t), col, light)
