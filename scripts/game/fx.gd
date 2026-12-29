class_name Fx
extends Node3D
## Particles: crumbs, coin sparks, confetti and the trail while on a roll.

var _trail := CPUParticles3D.new()
var _bought: Array = []
var _rolling := false


func _ready() -> void:
	_trail.mesh = _ball_mesh(0.11)
	_trail.material_override = _particle_material()
	_trail.local_coords = false
	_trail.amount = 28
	_trail.lifetime = 0.55
	_trail.direction = Vector3.UP
	_trail.spread = 25.0
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.8
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = 0.16
	_trail.scale_amount_curve = _shrink()
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	dress("trail", SaveGame.worn.trail)


func set_trail(on: bool) -> void:
	_rolling = on
	_refresh_trail()


## Shows a trail from the shop.
func dress(shelf: String, id: String) -> void:
	if shelf == "trail":
		_bought = Shop.find("trail", id).colors
		_refresh_trail()


func _refresh_trail() -> void:
	var colors: Array = Candy.SPRINKLES if _rolling else _bought
	_trail.emitting = not colors.is_empty()
	if not colors.is_empty():
		_trail.color_initial_ramp = _colors(colors)


func follow(point: Vector3) -> void:
	_trail.global_position = point


func crumbs(at: Vector3, colors: Array, count := 8, speed := 2.0, size := 0.06) -> void:
	_burst(at, colors, count, speed, size, 0.6, 9.0)


func confetti(at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		var camera := get_viewport().get_camera_3d()
		var out := camera.global_basis.x * side * 2.4
		_burst(at + out, Candy.SPRINKLES, 50, 8.5, 0.09, 2.2, 6.0, 28.0)


func _burst(at: Vector3, colors: Array, count: int, speed: float, size: float, life: float, pull: float, spread := 70.0) -> void:
	var burst := CPUParticles3D.new()
	burst.mesh = _ball_mesh(size)
	burst.material_override = _particle_material()
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.amount = count
	burst.lifetime = life
	burst.direction = Vector3.UP
	burst.spread = spread
	burst.gravity = Vector3.DOWN * pull
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.scale_amount_min = 0.5
	burst.scale_amount_max = 1.2
	burst.scale_amount_curve = _shrink()
	burst.color_initial_ramp = _colors(colors)
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


static func _ball_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


static func _particle_material() -> Material:
	return Candy.material(Color.WHITE, 0.2, 0.35)


static func _shrink() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(0.6, 0.8))
	curve.add_point(Vector2(1, 0))
	return curve


static func _colors(names: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in names.size():
		offsets.append(float(i) / names.size())
		colors.append(Color(names[i]))
	gradient.offsets = offsets
	gradient.colors = colors
	return gradient
