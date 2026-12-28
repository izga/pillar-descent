class_name Candy
## Shared candy material, one per colour.

const SHADER := preload("res://shaders/candy.gdshader")
const SPRINKLES := ["ff5f8f", "ffd84d", "5fd4ff", "8be06a", "ffffff", "b98bff"]

static var _materials := {}


static func material(tint := Color.WHITE, gloss := 0.35, glow := 0.0) -> ShaderMaterial:
	var key := [tint, gloss, glow]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = SHADER
		made.set_shader_parameter("tint", tint)
		made.set_shader_parameter("gloss", gloss)
		made.set_shader_parameter("glow", glow)
		_materials[key] = made
	return _materials[key]
