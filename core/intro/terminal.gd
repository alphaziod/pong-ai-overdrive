extends Node2D

# Genuine 2-stage centered console BIOS boot screen (Act 1: SLOPBOX Logo Splash,
# Act 2: Clean centered borderless console Health & Parody Warning).
# Zero PC windows, zero borders, zero tilted monitors, zero typewriter cursor.
const Cfg = preload("intro_config.gd")
const CONSOLE_LOGO := preload("res://assets/img/logo/slopbox_boot.png")

const COLOR_CYAN := Color("35e0ff")
const COLOR_PINK := Color("ff4fa6")

@onready var body: Label = $Body
@onready var aside: Label = $Aside

var typeface: Font = ThemeDB.fallback_font
var logo_alpha: float = 0.0
var logo_scale_k: float = 0.94
var warn_alpha: float = 0.0

func configure(font: Font) -> void:
	typeface = font
	body.add_theme_font_override("font", font)
	aside.add_theme_font_override("font", font)
	body.text = Cfg.DISCLAIMER_BODY
	body.visible_characters = -1
	aside.text = Cfg.DISCLAIMER_ASIDE
	aside.visible_characters = -1
	queue_redraw()

func _ready() -> void:
	body.text = Cfg.DISCLAIMER_BODY
	body.visible_characters = -1
	aside.text = Cfg.DISCLAIMER_ASIDE
	aside.visible_characters = -1
	body.modulate.a = 0.0
	aside.modulate.a = 0.0

func stream(time_sec: float) -> bool:
	# Act 1 (0.00 -> 3.00s): Pure centered SLOPBOX console logo splash.
	var l_in: float = smoothstep(0.05, Cfg.LOGO_IN_END_SEC, time_sec)
	var l_out: float = 1.0 - smoothstep(Cfg.LOGO_OUT_START_SEC, Cfg.LOGO_OUT_END_SEC, time_sec)
	logo_alpha = l_in * l_out
	logo_scale_k = lerpf(0.93, 1.01, smoothstep(0.0, Cfg.LOGO_OUT_END_SEC, time_sec))

	# Act 2 (3.05 -> 6.40s): Clean centered borderless console health/parody warning.
	var w_in: float = smoothstep(Cfg.WARNING_START_SEC, Cfg.WARNING_IN_END_SEC, time_sec)
	var w_out: float = 1.0 - smoothstep(Cfg.WARNING_OUT_START_SEC, Cfg.WARNING_OUT_END_SEC, time_sec)
	warn_alpha = w_in * w_out

	body.visible = warn_alpha > 0.005
	aside.visible = warn_alpha > 0.005
	body.modulate.a = warn_alpha
	aside.modulate.a = warn_alpha
	queue_redraw()
	return false

func _draw() -> void:
	# Act 1: Pure centered SLOPBOX console logo splash with subtle horizontal light bloom.
	if logo_alpha > 0.005:
		var w: float = 476.0 * logo_scale_k
		var h: float = 192.0 * logo_scale_k
		var rect := Rect2((544.0 - w) * 0.5, (244.0 - h) * 0.5, w, h)
		draw_rect(Rect2(44.0, 120.0, 456.0, 2.0), Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.25 * logo_alpha))
		draw_texture_rect(CONSOLE_LOGO, rect, false, Color(1.0, 1.0, 1.0, logo_alpha))

	# Act 2: Pure borderless centered console warning header (no window box, no desktop chrome).
	if warn_alpha > 0.005:
		var hdr_col := Color(0.62, 0.88, 1.0, 0.92 * warn_alpha)
		draw_string(typeface, Vector2(0.0, 38.0), "AVERTISSEMENT  ·  SLOPBOX OS", HORIZONTAL_ALIGNMENT_CENTER, 544.0, 20, hdr_col)
		draw_rect(Rect2(112.0, 48.0, 160.0, 2.0), Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.72 * warn_alpha))
		draw_rect(Rect2(272.0, 48.0, 160.0, 2.0), Color(COLOR_PINK.r, COLOR_PINK.g, COLOR_PINK.b, 0.72 * warn_alpha))
