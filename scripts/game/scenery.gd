class_name Scenery
extends Node3D
## The sky and the sweets that float behind the tower. They slide past as the
## camera swings and sinks, which gives the picture depth.

const SPAN := 24.0

@export var sky: ColorRect

var _items: Array[Node3D] = []
var _angles: Array[float] = []
var _clouds: Array[Node3D] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 13:
		var item := Node3D.new()
		var kind := i % 4
		if kind < 2:
			_cloud(item, rng)
			_clouds.append(item)
		elif kind == 2:
			_donut(item, rng)
		else:
			_lollipop(item, rng)
		item.set_meta("height", SPAN * i / 13.0)
		item.set_meta("radius", rng.randf_range(7.0, 13.0))
		item.set_meta("turn", rng.randf_range(-0.4, 0.4))
		_angles.append((0.18 + rng.randf() * 0.28) * (1.0 if i % 2 else -1.0))
		add_child(item)
		_items.append(item)


func set_theme(theme: Dictionary) -> void:
	var bottom := TowerTheme.color(theme, "bottom")
	RenderingServer.global_shader_parameter_set("haze", bottom)
	var material: ShaderMaterial = sky.material
	for key: String in ["top", "bottom", "glow"]:
		material.set_shader_parameter(key, TowerTheme.color(theme, key))
	material.set_shader_parameter("stars", theme.stars)
	for cloud in _clouds:
		for puff: MeshInstance3D in cloud.get_children():
			puff.material_override = Candy.material(TowerTheme.color(theme, "cloud"), 0.0, 0.18)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var yaw := camera.global_rotation.y
	var time := Time.get_ticks_msec() / 1000.0
	var middle := camera.global_position.y - 8.0
	for i in _items.size():
		var item := _items[i]
		# Wraps just outside the picture, on both axes.
		var side := wrapf(_angles[i] - yaw * 0.6, -0.62, 0.62)
		var height := middle + wrapf(float(item.get_meta("height")) - middle * 0.55, -SPAN / 2.0, SPAN / 2.0)
		var angle := yaw + PI + side
		var radius: float = item.get_meta("radius")
		item.position = Vector3(sin(angle) * radius, height + sin(time * 0.7 + i) * 0.25, cos(angle) * radius)
		item.rotation = Vector3(0.0, yaw, float(item.get_meta("turn")) + sin(time * 0.5 + i) * 0.08)
	var size := get_viewport().get_visible_rect().size
	sky.material.set_shader_parameter("aspect", size.x / size.y)
	sky.material.set_shader_parameter("drift", Vector2(yaw * 1.2, -camera.global_position.y * 0.06))


func _add(item: Node3D, mesh: Mesh, color: Color, at := Vector3.ZERO, turn := Vector3.ZERO, scale := Vector3.ONE) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Candy.material(color, 0.3, 0.12)
	node.position = at
	node.rotation_degrees = turn
	node.scale = scale
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.add_child(node)


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	return mesh


func _cloud(item: Node3D, rng: RandomNumberGenerator) -> void:
	var size := rng.randf_range(0.6, 1.0)
	for puff: Array in [[0.0, 0.1, 0.9], [-0.95, -0.12, 0.62], [0.95, -0.1, 0.68], [-0.45, 0.3, 0.6], [0.5, 0.32, 0.55], [1.6, -0.25, 0.4]]:
		_add(item, _sphere(puff[2] * size), Color.WHITE, Vector3(puff[0], puff[1], 0.0) * size, Vector3.ZERO, Vector3(1, 0.85, 0.8))


func _donut(item: Node3D, rng: RandomNumberGenerator) -> void:
	var dough := TorusMesh.new()
	dough.inner_radius = 0.32
	dough.outer_radius = 1.0
	dough.rings = 32
	dough.ring_segments = 16
	var tilt := Vector3(66, 0, 0)
	_add(item, dough, Color("e6a75c"), Vector3.ZERO, tilt)
	_add(item, dough, Color(["ff7fb0", "8a4a2c", "8fe3ff"][rng.randi() % 3]), Vector3(0, 0.03, 0.07), tilt, Vector3(0.96, 1.02, 0.96))
	for i in 12:
		var a := i * TAU / 12.0 + rng.randf() * 0.3
		var r := rng.randf_range(0.5, 0.82)
		var up := Basis(Vector3.RIGHT, deg_to_rad(66.0))
		_add(item, _sphere(0.055), Color(Candy.SPRINKLES[i % 6]), up * Vector3(cos(a) * r, 0.36, sin(a) * r))


func _lollipop(item: Node3D, rng: RandomNumberGenerator) -> void:
	var colors: Array = [["ff5f8f", "ffffff"], ["5fd4ff", "ffffff"], ["ffd84d", "ff8a3d"]][rng.randi() % 3]
	for i in 4:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.8 - i * 0.2
		disc.bottom_radius = disc.top_radius
		disc.height = 0.2 + i * 0.05
		disc.radial_segments = 28
		disc.rings = 1
		_add(item, disc, Color(colors[i % 2]), Vector3.ZERO, Vector3(90, 0, 0))
	var stick := CylinderMesh.new()
	stick.top_radius = 0.06
	stick.bottom_radius = 0.06
	stick.height = 1.7
	_add(item, stick, Color("fff6e6"), Vector3(0, -1.5, 0))
