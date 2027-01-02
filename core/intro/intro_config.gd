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

# Master sequence duration (seconds) — genuine 3-act console boot sequence:
#   Act 1 (0.00 -> 3.00s): Pure centered SLOPBOX console logo splash + nostalgic startup chord.
#   Act 2 (3.05 -> 5.65s): Clean centered borderless console warning screen while Claude watches.
#   Act 3 (5.65 -> 11.95s): Claude builds dashboard live as chainsaw.ogg fades in smoothly to menu dB.
const SKIPPABLE: bool = false
const MENU_DROP_SEC: float = 14.39
# Duration (seconds) of the perceptual S-curve music fade-in triggered at BUILD_START_SEC.
# Finishes smoothly at 0.0 dB relative to the menu target before TOTAL_DURATION_SEC (zero jump at handoff).
const INTRO_MUSIC_FADE_SEC: float = 4.5
const TOTAL_DURATION_SEC: float = 11.95

# Act 1: Centered SLOPBOX console logo splash while Claude watches proudly from the lower-left corner.
const LOGO_IN_END_SEC: float = 0.75
const LOGO_OUT_START_SEC: float = 2.45
const LOGO_OUT_END_SEC: float = 3.00

# Act 2: Centered borderless console health/parody warning screen (cleanly read before build starts).
const WARNING_START_SEC: float = 3.05
const WARNING_IN_END_SEC: float = 3.50
const WARNING_OUT_START_SEC: float = 5.45
const WARNING_OUT_END_SEC: float = 5.85

# Simultaneous dashboard assembly: Claude watches from second 0 in the corner, then leaps in right as
# the warning fades out to assemble PONG + Top Bar + Arena + 4 console tile groups cleanly.
const WATCHING_POS_PX := Vector2(64.0, 206.0)
const WATCHING_SCALE: float = 0.54
const THINKING_END_SEC: float = WARNING_START_SEC
const BODY_CHARS_PER_STEP: int = 8
const BODY_STEP_INTERVAL_SEC: float = 0.01
const ASIDE_START_SEC: float = WARNING_START_SEC
const ASIDE_STEP_INTERVAL_SEC: float = 0.01
const TYPING_END_SEC: float = WARNING_START_SEC
const BUILD_START_SEC: float = 5.65
const TERMINAL_DOCK_START_SEC: float = WARNING_OUT_START_SEC
const TERMINAL_DOCK_END_SEC: float = WARNING_OUT_END_SEC
const HORIZON_FADE_START_SEC: float = 5.55
const HORIZON_FADE_END_SEC: float = 7.40

# Exact snap timestamps (seconds) for the 10 live dashboard build steps.
# Indices: 0..3 = P, O, N, G | 4 = AI OVERDRIVE + stamp + top HUD
#          5 = Preview arena frame | 6..9 = Ribbon groups (JOUER -> LORE IA)
const DROP_TIMES_SEC: Array[float] = [
	5.95, 6.25, 6.55, 6.85, # P, O, N, G placed live right after warning clears
	7.20,                   # Subtitle, stamp & top HUD sweep
	7.55,                   # Preview arena frame deployment
	7.85, 8.10, 8.35, 8.60, # Ribbon groups 0..3 rhythmic combo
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

# Live parody console BIOS headers displayed during Phase 1 & Phase 2.
const CLI_STATUS_THINKING: String = "VIBE-BOOT 4.8"
const CLI_STATUS_STREAM: String = "SLOP-CHECK"
const CLI_STATUS_PAID: String = "TOKEN-BILLING"
const CLI_STATUS_BUILD: String = "DASHBOARD-LOAD"

# Act 3: Claude stands right inside the live preview arena box as console mascot,
# while his speech bubble pops crisp (0.78) right beside his face without covering the ribbon tiles.
const PRESENTER_SCREEN_POS_PX := Vector2(218.0, 86.0)
const BUBBLE_SCREEN_POS_PX := Vector2(336.0, 96.0)
const BUBBLE_SCALE := 0.78
const PRESENTER_SCALE := 0.48
const PRESENTER_SETTLE_SEC: float = 8.90
const BUBBLE_IN_START_SEC: float = 8.85
const BUBBLE_IN_END_SEC: float = 9.07
const BUBBLE_READ_HOLD_SEC: float = 2.35
const BUBBLE_OUT_START_SEC: float = BUBBLE_IN_END_SEC + BUBBLE_READ_HOLD_SEC
const BUBBLE_OUT_END_SEC: float = BUBBLE_OUT_START_SEC + 0.20
const ARENA_CONTENT_IN_START_SEC: float = BUBBLE_OUT_START_SEC + 0.05
const ARENA_CONTENT_IN_END_SEC: float = TOTAL_DURATION_SEC - 0.12
const EXIT_START_SEC: float = BUBBLE_OUT_START_SEC + 0.16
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
const SKIP_HINT: String = "SLOPBOX OS  ·  DEMARRAGE CONSOLE  ·  NE PAS ETEINDRE"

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
