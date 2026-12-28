class_name LevelLoader
extends Node
## Loads res://levels/level_01.tres and so on. After the last baked level the
## generator takes over, so the tower never runs out.

const PATH := "res://levels/level_%02d.tres"

var _current: LevelData


func baked_count() -> int:
	var count := 0
	while ResourceLoader.exists(PATH % (count + 1)):
		count += 1
	return count


## Loading the same level twice returns the same object, so a retry is instant.
func load_level(id: int) -> LevelData:
	if _current and _current.id == id:
		return _current
	_current = load(PATH % id) if ResourceLoader.exists(PATH % id) else LevelGenerator.make(id)
	if OS.is_debug_build():
		for problem in LevelRules.check(_current):
			push_warning("Level %d - %s" % [id, problem])
	return _current
