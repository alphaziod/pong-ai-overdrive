extends RefCounted

const MAPS := [
	preload("res://core/cheats/maps/make_a_move.gd"),
	preload("res://core/cheats/maps/no_title.gd"),
	preload("res://core/cheats/maps/cyaegha.gd"),
	preload("res://core/cheats/maps/love_of_the_game.gd"),
	preload("res://core/cheats/maps/fuego.gd"),
	preload("res://core/cheats/maps/heart_attack.gd"),
	preload("res://core/cheats/maps/ischezayu.gd"),
	preload("res://core/cheats/maps/pika_girl.gd"),
	preload("res://core/cheats/maps/say_goodbye.gd"),
	preload("res://core/cheats/maps/seedy_try.gd"),
	preload("res://core/cheats/maps/angry_birds.gd"),
	preload("res://core/cheats/maps/dark_side.gd"),
	preload("res://core/cheats/maps/doku_ryuu.gd"),
	preload("res://core/cheats/maps/ghost_rule.gd"),
	preload("res://core/cheats/maps/marshmallow.gd"),
	preload("res://core/cheats/maps/cthugha.gd"),
	preload("res://core/cheats/maps/extra_mode.gd"),
	preload("res://core/cheats/maps/amen.gd"),
	preload("res://core/cheats/maps/trigger.gd"),
	preload("res://core/cheats/maps/s20_stage.gd"),
]

static func infos() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for script in MAPS:
		result.append(script.INFO)
	return result

static func create(key: String):
	for script in MAPS:
		if script.INFO.key == key:
			return script.new()
	push_error("Missing map behavior " + key)
	return MAPS[0].new()
