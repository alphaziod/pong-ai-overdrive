extends Node2D

# Crisp pixel-art Claude CLI disclaimer terminal rendered into the Screen SubViewport.
# Displays "Thinking..." for 0.5s, streams the parody disclaimer token-by-token,
# highlights the orange aside, and updates the prompt bar to match the active phase.
const Cfg = preload("intro_config.gd")

const COLOR_MINT := Color("3dffb0")
const COLOR_CYAN := Color("35e0ff")
const COLOR_ORANGE := Color("ff996b")
const COLOR_PINK := Color("ff4fa6")
const COLOR_BG := Color("0b1028")
const COLOR_HEADER := Color("191e4a")
const COLOR_ASIDE_BAR := Color("241332")

@onready var body: Label = $Body
@onready var aside: Label = $Aside

var typeface: Font = ThemeDB.fallback_font
var status_label: String = Cfg.CLI_STATUS_THINKING
var _cursor_on: bool = true

func configure(font: Font) -> void:
	typeface = font
	body.add_theme_font_override("font", font)
	aside.add_theme_font_override("font", font)
	queue_redraw()

func _ready() -> void:
	body.text = "Thinking..."
	body.visible_characters = -1
	aside.text = Cfg.DISCLAIMER_ASIDE
	aside.visible_characters = 0

func stream(time_sec: float) -> bool:
	var next_status: String = Cfg.CLI_STATUS_THINKING
	if time_sec >= Cfg.BUILD_START_SEC:
		next_status = Cfg.CLI_STATUS_BUILD
	elif time_sec >= Cfg.ASIDE_START_SEC:
		next_status = Cfg.CLI_STATUS_PAID
	elif time_sec >= Cfg.THINKING_END_SEC:
		next_status = Cfg.CLI_STATUS_STREAM

	var next_cursor: bool = int(floor(time_sec * 5.0)) % 2 == 0
	if next_status != status_label or next_cursor != _cursor_on:
		status_label = next_status
		_cursor_on = next_cursor
		queue_redraw()

	if time_sec < Cfg.THINKING_END_SEC:
		if body.text != "Thinking...":
			body.text = "Thinking..."
			body.visible_characters = -1
		aside.visible_characters = 0
		return false

	if body.text != Cfg.DISCLAIMER_BODY:
		body.text = Cfg.DISCLAIMER_BODY
		body.visible_characters = 0

	var before_total: int = maxi(0, body.visible_characters) + maxi(0, aside.visible_characters)
	var body_steps: int = 1 + int((time_sec - Cfg.THINKING_END_SEC) / Cfg.BODY_STEP_INTERVAL_SEC)
	body.visible_characters = mini(Cfg.DISCLAIMER_BODY.length(), Cfg.BODY_CHARS_PER_STEP * body_steps)
	if time_sec >= Cfg.ASIDE_START_SEC:
		var aside_steps: int = 1 + int((time_sec - Cfg.ASIDE_START_SEC) / Cfg.ASIDE_STEP_INTERVAL_SEC)
		aside.visible_characters = mini(Cfg.DISCLAIMER_ASIDE.length(), Cfg.BODY_CHARS_PER_STEP * aside_steps)
	else:
		aside.visible_characters = 0

	var after_total: int = body.visible_characters + aside.visible_characters
	return before_total != after_total

func _draw() -> void:
	# Hard pixel drop shadow + crisp neon frame matching the game's arcade UI boxes.
	draw_rect(Rect2(8, 8, 536, 236), Color("070618"))
	draw_rect(Rect2(0, 0, 536, 236), COLOR_CYAN)
	draw_rect(Rect2(4, 4, 528, 228), COLOR_BG)
	draw_rect(Rect2(4, 4, 528, 36), COLOR_HEADER)
	draw_rect(Rect2(4, 38, 528, 2), Color("2b4376"))
	draw_rect(Rect2(4, 184, 528, 48), COLOR_ASIDE_BAR)
	# Corner neon accent ticks.
	draw_rect(Rect2(0, 0, 52, 4), COLOR_MINT)
	draw_rect(Rect2(484, 232, 52, 4), COLOR_PINK)

	var cursor_str: String = "_" if _cursor_on else " "
	draw_string(typeface, Vector2(20, 30), "> CLAUDE CLI // " + status_label + cursor_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, COLOR_MINT)
	for i in 3:
		draw_rect(Rect2(472 + 18 * i, 16, 10, 10), [COLOR_MINT, COLOR_ORANGE, COLOR_PINK][i])
