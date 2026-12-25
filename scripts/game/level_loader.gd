class_name LevelLoader
extends Node
## Loads res://levels/level_01.tres, level_02.tres and so on.

const PATH := "res://levels/level_%02d.tres"


func has_level(id: int) -> bool:
	return ResourceLoader.exists(PATH % id)


func load_level(id: int) -> LevelData:
	var level: LevelData = load(PATH % id)
	if OS.is_debug_build():
		for problem in LevelRules.check(level):
			push_warning("Level %d - %s" % [id, problem])
	return level
