extends Node2D

# Full-bleed retro console BIOS boot typography rendered into the Screen SubViewport.
# Why: zero PC window borders, titlebars, or desktop chrome — floating console emblem,
# subtle luminous horizon line, and clean health/parody warning over the silk boot waves.
const Cfg = preload("intro_config.gd")

const COLOR_MINT := Color("3dffb0")
const COLOR_CYAN := Color("35e0ff")
const COLOR_ORANGE := Color("ff996b")
const COLOR_PINK := Color("ff4fa6")

@onready var body: Label = $Body
@onready var aside: Label = $Aside

var typeface: Font = ThemeDB.fallback_font
var status_label: String = Cfg.CLI_STATUS_THINKING
var _pulse: float = 0.0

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

	var next_pulse: float = 0.5 + 0.5 * sin(time_sec * 3.2)
	if next_status != status_label or absf(next_pulse - _pulse) > 0.08:
		status_label = next_status
		_pulse = next_pulse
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
	# Borderless console BIOS boot presentation (no PC window frame, no desktop buttons).
	# Subtle translucent dark veil purely behind the text for crisp readability over the waves.
	draw_rect(Rect2(0, 44, 536, 186), Color(0.024, 0.032, 0.095, 0.56))
	# Floating luminous console emblem & subtle rainbow light bar (zero window titlebar).
	var glow_a: float = 0.55 + 0.35 * _pulse
	draw_rect(Rect2(20, 14, 6, 20), Color(COLOR_MINT.r, COLOR_MINT.g, COLOR_MINT.b, glow_a))
	draw_circle(Vector2(37, 24), 5.0, Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, glow_a))
	draw_string(typeface, Vector2(54, 33), "SLOPBOX  ·  " + status_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("d8f8ff"))
	draw_rect(Rect2(16, 44, 170, 2), Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.85))
	draw_rect(Rect2(186, 44, 170, 2), Color(0.60, 0.42, 1.0, 0.85))
	draw_rect(Rect2(356, 44, 164, 2), Color(COLOR_PINK.r, COLOR_PINK.g, COLOR_PINK.b, 0.85))
	# Subtle underline highlight for the orange parody aside.
	draw_rect(Rect2(16, 186, 504, 1), Color(COLOR_ORANGE.r, COLOR_ORANGE.g, COLOR_ORANGE.b, 0.45))
