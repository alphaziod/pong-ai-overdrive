extends RefCounted

# ArcadeGfx coordinates exclude the 28px side margins. Keep hit regions fixed
# while the art lifts so a stationary pointer cannot change its own selection.
# Keep pause geometry here to avoid a renderer dependency on MenuRouter.
const PAUSE_ROW_TOP_Y_PX: float = 90.0
const PAUSE_ROW_HEIGHT_PX: float = 20.0
const PAUSE_PANEL_MIN_X_PX: float = 72.0
const PAUSE_PANEL_MAX_X_PX: float = 328.0

const TITLE_Y := 65
const LETTER_X := [28, 62, 100, 134]
const SUBTITLE := Vector2(80, 98)
const ARENA := Rect2(168, 37, 220, 95)
const AUX := Rect2(16, 114, 128, 18)
const PROFILE := Rect2(12, 4, 108, 20)
const TOKENS := Rect2(124, 4, 66, 20)
const UPDATE := Rect2(194, 4, 108, 20)
const WINS := Rect2(306, 4, 54, 20)
const GEAR := Rect2(364, 4, 24, 20)
const SYSTEM := ["profile", "getmap", "show", "update", "wins", "settings"]
const PITCH := 54
const TILE_Y := 171
const TILE_SIZE := 46
const LABEL_Y := TILE_Y + 29
const DETAIL_Y := 222
const TOAST_Y := DETAIL_Y - 4
const LIFT_SEC := 0.14

static func ribbon(view: PongArenaRenderer) -> Array[String]:
	var modes: Array[String] = ["play"]
	if ReworkRoster.ENABLED or view.menu_won_overdrive or view.menu_seen_overdrive or not view.menu_been:
		modes.append("over" if view.menu_seen_overdrive or view.menu_won_overdrive else "locked")
	if ReworkRoster.ENABLED:
		modes.append("refit")
	elif view.menu_won_overdrive:
		modes.append("pro")
	modes.append_array(["extra", "shop", "album", "lore"])
	return modes

static func tile_x(index: int, count: int) -> float:
	return 200 + (index - (count - 1) * 0.5) * PITCH

static func reveal_group(index: int, count: int) -> int:
	# A shorter non-beta roster still uses all four beats.
	return 3 if index == count - 1 else (index + 1) / 2

static func boxes(view: PongArenaRenderer) -> Dictionary:
	var out := {"profile": PROFILE, "wins": WINS, "settings": GEAR}
	if view.game != null and view.game.updater != null and view.game.updater.visible():
		out.update = UPDATE
	if view.game != null and view.game.debug_mode:
		out.show = AUX
	elif view.menu_seen_overdrive or view.menu_won_overdrive or view.menu_been or view.menu_map_update:
		out.getmap = AUX
	if view.menu_tile == "play":
		for i in ArcadeGfx.LEVELS.size():
			out["level%d" % i] = ArcadeGfx.cell(i, ArcadeGfx.LEVELS.size(), ARENA.end.y - 17, 13, 1, 2, ARENA.position.x + 5, ARENA.end.x - 5)
	elif view.menu_tile != "locked":
		out.hero = ARENA
	var modes := ribbon(view)
	for i in modes.size():
		var x := tile_x(i, modes.size())
		out[modes[i]] = Rect2(x - 26, TILE_Y - 31, 52, 68)
	return out
