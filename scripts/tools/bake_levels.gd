extends SceneTree
## Rewrites the baked levels from the generator. This replaces hand edits:
##   godot --headless --path . --script res://scripts/tools/bake_levels.gd

const COUNT := 30


func _init() -> void:
	for id in range(1, COUNT + 1):
		ResourceSaver.save(LevelGenerator.make(id), LevelLoader.PATH % id)
	print("Baked %d levels" % COUNT)
	quit()
