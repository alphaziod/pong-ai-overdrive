extends RefCounted

# Centralized configuration for the 2.5D Boot Intro choreography.
# Every timing, screen-space anchor, color, and feel parameter lives here so
# pacing or layout tweaks require changing one constant instead of hunting logic.

# Logical game viewport dimensions (matching ArcadeGfx.WW x ArcadeGfx.H).
const VIEWPORT_WIDTH_PX: float = 456.0
const VIEWPORT_HEIGHT_PX: float = 256.0
const VIEWPORT_HALF_PX := Vector2(228.0, 128.0)
const PLAYFIELD_LEFT_MARGIN_PX: float = 28.0

# 3D camera distance chosen so 1 world unit equals 1 logical pixel at Z = 0
# when Camera3D FOV is 42.013 degrees: 2 * 333.33 * tan(21.0065 deg) = 256.0.
const CAMERA_DISTANCE_Z: float = 333.33

# Master sequence duration (seconds) — comfortable ~9.7s arc with generous reading holds,
# still skippable from frame 1 via Space / Click / Enter.
const TOTAL_DURATION_SEC: float = 9.70

# Phase 1: Disclaimer terminal stream & reading hold (seconds).
# Why: shifts build start by DISCLAIMER_HOLD_SHIFT_SEC (+1.60s vs original 2.52s) so the
# player has ~1.9s of calm reading time after the orange aside finishes typing.
const THINKING_END_SEC: float = 0.50
const BODY_CHARS_PER_STEP: int = 4
const BODY_STEP_INTERVAL_SEC: float = 0.045
const ASIDE_START_SEC: float = 1.98
const ASIDE_STEP_INTERVAL_SEC: float = 0.040
# Timestamp when the orange aside finishes typing; Claude stops typing here and
# enters a ready-to-build stance during the reading hold before docking the terminal.
const TYPING_END_SEC: float = 2.26
const DISCLAIMER_HOLD_SHIFT_SEC: float = 1.60
const TERMINAL_DOCK_START_SEC: float = 2.52 + DISCLAIMER_HOLD_SHIFT_SEC
const TERMINAL_DOCK_END_SEC: float = 2.76 + DISCLAIMER_HOLD_SHIFT_SEC
const HORIZON_FADE_START_SEC: float = 2.50 + DISCLAIMER_HOLD_SHIFT_SEC
const HORIZON_FADE_END_SEC: float = 2.96 + DISCLAIMER_HOLD_SHIFT_SEC

# Phase 2: Exact snap timestamps (seconds) for the 10 live menu build steps.
# Indices: 0..3 = P, O, N, G | 4 = AI OVERDRIVE + stamp + top HUD
#          5 = Preview arena frame | 6..9 = Menu rows (JOUER -> MODE EXTRA)
const BUILD_START_SEC: float = TERMINAL_DOCK_START_SEC
const DROP_TIMES_SEC: Array[float] = [
	4.38, 4.58, 4.78, 4.98, # P, O, N, G
	5.22,                   # Subtitle, stamp & top HUD sweep
	5.46,                   # Preview arena frame deployment
	5.66, 5.82, 5.98, 6.14, # Menu rows 0..3 rhythmic combo
]

# Exact target centers in 456 x 256 viewport coordinates (playfield X + 28px margin).
const TARGET_SCREEN_POS_PX: Array[Vector2] = [
	Vector2(174.0, 41.0),  # P center
	Vector2(208.0, 41.0),  # O center
	Vector2(246.0, 41.0),  # N center
	Vector2(276.0, 41.0),  # G center
	Vector2(342.0, 56.0),  # Stamp / Subtitle / Top HUD trigger point
	Vector2(228.0, 126.0), # Preview arena center
	Vector2(228.0, 180.0), # Row 0: JOUER
	Vector2(228.0, 201.5), # Row 1: OVERDRIVE / REFONTES
	Vector2(228.0, 220.5), # Row 2: BOUTIQUE / COLLECTION / LORE / REGLAGES
	Vector2(228.0, 239.5), # Row 3: MODE EXTRA
]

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

# Phase 3: Presenter hover, speech bubble punchline, arena reveal, and Z-exit (seconds).
# BUBBLE_READ_HOLD_SEC controls how long Claude's 76-char punchline stays fully visible.
const PRESENTER_SCREEN_POS_PX := Vector2(92.0, 128.0)
const BUBBLE_SCREEN_POS_PX := Vector2(262.0, 128.0)
const PRESENTER_SETTLE_SEC: float = 6.38
const BUBBLE_IN_START_SEC: float = 6.32
const BUBBLE_IN_END_SEC: float = 6.50
const BUBBLE_READ_HOLD_SEC: float = 2.60
const BUBBLE_OUT_START_SEC: float = BUBBLE_IN_END_SEC + BUBBLE_READ_HOLD_SEC
const BUBBLE_OUT_END_SEC: float = BUBBLE_OUT_START_SEC + 0.18
const ARENA_CONTENT_IN_START_SEC: float = BUBBLE_OUT_START_SEC + 0.02
const ARENA_CONTENT_IN_END_SEC: float = BUBBLE_OUT_START_SEC + 0.38
const EXIT_START_SEC: float = BUBBLE_OUT_START_SEC + 0.10
const EXIT_END_SEC: float = TOTAL_DURATION_SEC

# Camera punch & juice tuning (pixels / seconds).
const CAMERA_SHAKE_X_PX: float = 2.1
const CAMERA_SHAKE_Y_PX: float = 1.5
const SPARK_LIFETIME_SEC: float = 0.24
const LETTER_FLASH_SEC: float = 0.14
const ROW_SLIDE_DISTANCE_PX: float = 26.0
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
