extends RefCounted

# Centralized configuration for the 2.5D Boot Intro choreography.
# Every timing, screen-space anchor, color, and feel parameter lives here so
# pacing or layout tweaks require changing one constant instead of hunting logic.

# Logical game viewport dimensions (matching ArcadeGfx.WW x ArcadeGfx.H).
const Layout = preload("../renderer/menu_layout.gd")
const VIEWPORT_WIDTH_PX: float = 456.0
const VIEWPORT_HEIGHT_PX: float = 256.0
const VIEWPORT_HALF_PX := Vector2(228.0, 128.0)
const PLAYFIELD_LEFT_MARGIN_PX: float = 28.0

# 3D camera distance chosen so 1 world unit equals 1 logical pixel at Z = 0
# when Camera3D FOV is 42.013 degrees: 2 * 333.33 * tan(21.0065 deg) = 256.0.
const CAMERA_DISTANCE_Z: float = 333.33

# Master sequence duration (seconds) — synced to MusicBank.LOOPS["chainsaw"][0] (14.39s)
# so chainsaw.ogg starts at 0.0s on boot and its main drop hits right as the menu opens.
# Still skippable from frame 1 via Space / Click / Enter (jumping straight to the drop).
const MENU_DROP_SEC: float = 14.39
const TOTAL_DURATION_SEC: float = MENU_DROP_SEC

# Phase 1: Disclaimer terminal stream & calm reading hold up to the 7.0s mid-intro accent.
const THINKING_END_SEC: float = 0.65
const BODY_CHARS_PER_STEP: int = 4
const BODY_STEP_INTERVAL_SEC: float = 0.048
const ASIDE_START_SEC: float = 2.40
const ASIDE_STEP_INTERVAL_SEC: float = 0.042
# Timestamp when the orange aside finishes typing; Claude stops typing here and
# holds a ready-to-build stance while the player calmly reads the disclaimer.
const TYPING_END_SEC: float = 2.74
const TERMINAL_DOCK_START_SEC: float = 6.86
const TERMINAL_DOCK_END_SEC: float = 7.12
const HORIZON_FADE_START_SEC: float = 6.84
const HORIZON_FADE_END_SEC: float = 7.36

# Phase 2: Exact snap timestamps (seconds) starting on the 7.0s chainsaw accent hit.
# Indices: 0..3 = P, O, N, G | 4 = AI OVERDRIVE + stamp + top HUD
#          5 = Preview arena frame | 6..9 = Ribbon groups (JOUER -> LORE IA)
const BUILD_START_SEC: float = TERMINAL_DOCK_START_SEC
const DROP_TIMES_SEC: Array[float] = [
	7.16, 7.38, 7.60, 7.82, # P, O, N, G
	8.08,                   # Subtitle, stamp & top HUD sweep
	8.36,                   # Preview arena frame deployment
	8.60, 8.80, 9.00, 9.20, # Ribbon groups 0..3 rhythmic combo
]

# 3D overlays cover the entire window. The cabinet underneath is inset.
static func targets(count := 7, scale := 1.0) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for x in Layout.LETTER_X:
		points.append(Vector2(x, Layout.TITLE_Y))
	points.append(Layout.SUBTITLE)
	points.append(Layout.ARENA.get_center())
	for group in 4:
		var center := 0.0
		var members := 0
		for i in count:
			if Layout.reveal_group(i, count) == group:
				center += Layout.tile_x(i, count)
				members += 1
		points.append(Vector2(center / members, Layout.TILE_Y))
	for i in points.size():
		points[i].x += PLAYFIELD_LEFT_MARGIN_PX
		points[i] = VIEWPORT_HALF_PX + (points[i] - VIEWPORT_HALF_PX) * scale
	return points

# Neon arcade palette matching ArcadeGfx RAINBOW and menu accents.
const STEP_COLORS_HEX: Array[String] = [
	"35e0ff", "647eff", "a748e1", "ff3fa4",
	"ff4f7a", "3dffb0",
	"3dffb0", "55ffec", "ffe45c", "ff4da6",
]

# Live CLI header commands displayed during Phase 1 & Phase 2.
const CLI_STATUS_THINKING: String = "THINKING"
const CLI_STATUS_STREAM: String = "INIT --PARODY"
const CLI_STATUS_PAID: String = "BILLING --CLAUDE"
const CLI_STATUS_BUILD: String = "BUILD --LIVE"

# Phase 3: Presenter hover, speech bubble punchline, arena reveal, and Z-exit synced to 14.39s drop.
# BUBBLE_READ_HOLD_SEC gives comfortable time to read Claude's punchline before the beat drops.
const PRESENTER_SCREEN_POS_PX := Vector2(224.0, 84.0)
const BUBBLE_SCREEN_POS_PX := Vector2(336.0, 84.0)
const BUBBLE_SCALE := 0.53
const PRESENTER_SCALE := 0.44
const PRESENTER_SETTLE_SEC: float = 9.52
const BUBBLE_IN_START_SEC: float = 9.46
const BUBBLE_IN_END_SEC: float = 9.68
const BUBBLE_READ_HOLD_SEC: float = 3.92
const BUBBLE_OUT_START_SEC: float = BUBBLE_IN_END_SEC + BUBBLE_READ_HOLD_SEC
const BUBBLE_OUT_END_SEC: float = BUBBLE_OUT_START_SEC + 0.22
const ARENA_CONTENT_IN_START_SEC: float = BUBBLE_OUT_START_SEC + 0.06
const ARENA_CONTENT_IN_END_SEC: float = MENU_DROP_SEC - 0.14
const EXIT_START_SEC: float = BUBBLE_OUT_START_SEC + 0.18
const EXIT_END_SEC: float = TOTAL_DURATION_SEC

# Camera punch & juice tuning (pixels / seconds).
const CAMERA_SHAKE_X_PX: float = 2.1
const CAMERA_SHAKE_Y_PX: float = 1.5
const SPARK_LIFETIME_SEC: float = 0.24
const LETTER_FLASH_SEC: float = 0.14
const ROW_SLIDE_DISTANCE_PX: float = 6.0
const ROW_SETTLE_DURATION_SEC: float = 0.18

# Speech & disclaimer copy (French parody lines required by game lore).
const DISCLAIMER_BODY: String = "Jeu parodique non officiel. Aucune boîte d'IA n'a approuvé ce projet, mais leurs propres modèles m'ont aidé à le coder "
const DISCLAIMER_ASIDE: String = "(j'ai juste payé Claude)."
const CLAUDE_REPLY: String = "Il a menacé de couper mes serveurs, puis il a sorti un chèque. J'ai codé."
const SKIP_HINT: String = "PASSER   /   ESPACE   ·   CLIC   ·   ENTREE"

# Built-in fallback 5-row glyphs for P, O, N, G so the scene remains standalone under F6.
const FALLBACK_PONG_GLYPHS: Array[String] = [
	"##.|#.#|##.|#..|#..",
	".#.|#.#|#.#|#.#|.#.",
	"#..#|##.#|#.##|#..#|#..#",
	".##|#..|#.#|#.#|.##",
]

# Convert a 456 x 256 viewport coordinate into 3D world space at the given Z depth,
# compensating for camera perspective so screen placement remains exact.
static func screen_to_world(screen_px: Vector2, z: float = 0.0) -> Vector3:
	var scale_at_z: float = 1.0 - z / CAMERA_DISTANCE_Z
	var centered: Vector2 = (screen_px - VIEWPORT_HALF_PX) * scale_at_z
	return Vector3(centered.x, -centered.y, z)
