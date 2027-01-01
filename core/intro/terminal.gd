extends Node2D

const MESSAGE := "Jeu parodique non officiel. Aucune boîte d'IA n'a approuvé ce projet, mais leurs propres modèles m'ont aidé à le coder "
const ASIDE := "(j'ai juste payé Claude)."
const MINT := Color("58ffdf")
const ORANGE := Color("ff996b")

@onready var body: Label = $Body
@onready var aside: Label = $Aside

func _ready() -> void:
	body.text = "Thinking..."
	aside.text = ASIDE
	aside.visible_characters = 0

func stream(time: float) -> bool:
	if time < 0.5:
		return false
	if body.text != MESSAGE:
		body.visible_characters = 0
		body.text = MESSAGE
	var before := body.visible_characters + aside.visible_characters
	body.visible_characters = mini(MESSAGE.length(), 4 * (1 + int((time - 0.5) / 0.064)))
	if time >= 2.60:
		aside.visible_characters = mini(ASIDE.length(), 4 * (1 + int((time - 2.60) / 0.063)))
	return before != body.visible_characters + aside.visible_characters

func _draw() -> void:
	var shape := PackedVector2Array([Vector2(4, 32), Vector2(32, 4), Vector2(1076, 4),
		Vector2(1076, 350), Vector2(1050, 376), Vector2(4, 376), Vector2(4, 32)])
	draw_colored_polygon(shape, Color("090e23"))
	draw_polyline(shape, Color("385884"), 6)
	draw_polyline(shape.slice(0, 2), MINT, 7)
	draw_polyline(shape.slice(3, 5), Color("ff509c"), 7)
	draw_rect(Rect2(32, 1, 202, 7), MINT)
	draw_rect(Rect2(855, 372, 195, 7), Color("ff509c"))
	draw_line(Vector2(8, 78), Vector2(1073, 78), Color("233858"), 3)
	draw_string(ThemeDB.fallback_font, Vector2(46, 54), ">_   PONG   //   AI OVERDRIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, MINT)
	for i in 3:
		draw_rect(Rect2(960 + 28 * i, 34, 15, 15), [MINT, ORANGE, Color("ff509c")][i])
	for i in 9:
		draw_line(Vector2(900 + i * 15, 340), Vector2(914 + i * 15, 318), Color("375175"), 7)
