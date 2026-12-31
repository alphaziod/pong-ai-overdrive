extends RefCounted

const MAPS := [
	preload("res://scripts/cheats/maps/make_a_move.gd"),
	preload("res://scripts/cheats/maps/no_title.gd"),
	preload("res://scripts/cheats/maps/cyaegha.gd"),
	preload("res://scripts/cheats/maps/love_of_the_game.gd"),
	preload("res://scripts/cheats/maps/fuego.gd"),
	preload("res://scripts/cheats/maps/heart_attack.gd"),
	preload("res://scripts/cheats/maps/ischezayu.gd"),
	preload("res://scripts/cheats/maps/pika_girl.gd"),
	preload("res://scripts/cheats/maps/say_goodbye.gd"),
	preload("res://scripts/cheats/maps/seedy_try.gd"),
	preload("res://scripts/cheats/maps/angry_birds.gd"),
	preload("res://scripts/cheats/maps/dark_side.gd"),
	preload("res://scripts/cheats/maps/doku_ryuu.gd"),
	preload("res://scripts/cheats/maps/ghost_rule.gd"),
	preload("res://scripts/cheats/maps/marshmallow.gd"),
	preload("res://scripts/cheats/maps/cthugha.gd"),
	preload("res://scripts/cheats/maps/extra_mode.gd"),
	preload("res://scripts/cheats/maps/amen.gd"),
	preload("res://scripts/cheats/maps/trigger.gd"),
	preload("res://scripts/cheats/maps/s20_stage.gd"),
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
