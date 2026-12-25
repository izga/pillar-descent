class_name Rod
extends AnimatableBody3D
## Builds the layers of a level and turns the whole rod with a one-finger drag.

signal drag_started
signal coin_collected

@export_group("Controls")
## Rotation for a drag across the full screen width.
@export var degrees_per_screen := 180.0
@export var max_degrees_per_second := 360.0
@export var release_time := 0.15
## How tightly the rod follows the thumb. Higher is tighter.
@export var follow_rate := 35.0
## Arrow keys, for testing on a computer.
@export var keyboard_degrees_per_second := 180.0

@export_group("Scenes")
@export var coin_scene: PackedScene

@export_group("Materials")
@export var platform_material: Material
@export var slope_material: Material
@export var hazard_material: Material

## Current angle and speed, in radians and radians per second.
var angle := 0.0
var speed := 0.0
var input_enabled := true

var _level: LevelData
var _shapes_by_layer: Array[Array] = []
var _finger := -1
var _pending := 0.0
var _release_speed := 0.0

@onready var layers: Node3D = $Layers
@onready var rod_mesh: MeshInstance3D = $RodMesh


func build(level: LevelData) -> void:
	_level = level
	_clear()
	for i in level.layers.size():
		_build_layer(i, level.layers[i])
	var bottom := RodSpec.layer_y(level.layers.size())
	var top := 14.0
	var cylinder: CylinderMesh = rod_mesh.mesh
	cylinder.top_radius = RodSpec.ROD_RADIUS
	cylinder.bottom_radius = RodSpec.ROD_RADIUS
	cylinder.height = top - bottom
	rod_mesh.position.y = (top + bottom) / 2.0
	set_active_layer(0)


## Collision is only needed around the ball. `index` is the next layer to clear.
func set_active_layer(index: int) -> void:
	for i in _shapes_by_layer.size():
		var active := i >= index - 1 and i <= index + 2
		for shape: CollisionShape3D in _shapes_by_layer[i]:
			if shape.disabled == active:
				shape.set_deferred("disabled", not active)
		layers.get_child(i).visible = i >= index - 3


## Speed of the rod's surface along the ball's lane, in metres per second.
func lane_speed() -> float:
	return speed * RodSpec.LANE_RADIUS


func piece_type_of_shape(shape_index: int) -> PieceData.Type:
	var shape: Node = shape_owner_get_owner(shape_find_owner(shape_index))
	return shape.get_meta("piece_type")


## True if this world position is inside a solid piece. The margins shrink the
## piece: `edge` at its ends in radians, `depth` below its top in metres.
func is_inside_piece(point: Vector3, edge := 0.0, depth := 0.0) -> bool:
	var local_angle := atan2(point.x, point.z) - angle
	# A raised slope end can reach up towards the layer above, so check both.
	var nearest := floori(-point.y / RodSpec.LAYER_SPACING)
	for i: int in [nearest, nearest + 1]:
		if i < 0 or i >= _level.layers.size():
			continue
		for piece in _level.layers[i].pieces:
			var offset := fposmod(local_angle - deg_to_rad(piece.start_degrees), TAU)
			if offset < edge or offset > deg_to_rad(piece.width_degrees) - edge:
				continue
			var top := RodSpec.layer_y(i) + piece.surface_height(offset)
			if point.y < top - depth and point.y > top - RodSpec.PLATFORM_THICKNESS:
				return true
	return false


## Rotates as if a finger moved this many viewport pixels.
func drag(pixels: float) -> void:
	_pending += pixels / get_viewport().get_visible_rect().size.x * deg_to_rad(degrees_per_screen)


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
			_pending = 0.0
		elif not event.pressed and event.index == _finger:
			_release()
	elif event is InputEventScreenDrag and event.index == _finger:
		drag(event.relative.x)
		drag_started.emit()


func _physics_process(delta: float) -> void:
	var keys := Input.get_axis("ui_left", "ui_right") if input_enabled else 0.0
	if keys != 0.0:
		speed = keys * deg_to_rad(keyboard_degrees_per_second)
		_release_speed = absf(speed)
		drag_started.emit()
	elif _finger != -1 or _pending != 0.0:
		var limit := deg_to_rad(max_degrees_per_second)
		# Drop what the rod is too slow to follow. Saved up, it would keep the
		# rod turning the old way after the thumb changes direction.
		_pending = clampf(_pending, -limit / follow_rate, limit / follow_rate)
		speed = _pending * follow_rate
	else:
		speed = move_toward(speed, 0.0, _release_speed / release_time * delta)

	var step := speed * delta
	if _pending != 0.0:
		_pending = 0.0 if absf(_pending - step) < 0.0005 else _pending - step
	angle += step
	rotation.y = angle


func stop_input() -> void:
	input_enabled = false
	_release()


func _release() -> void:
	_finger = -1
	_pending = 0.0
	_release_speed = absf(speed)


func _clear() -> void:
	for shapes in _shapes_by_layer:
		for shape: CollisionShape3D in shapes:
			shape.free()
	_shapes_by_layer.clear()
	for layer in layers.get_children():
		layer.free()
	_finger = -1
	_pending = 0.0
	speed = 0.0
	angle = 0.0
	rotation.y = 0.0
	reset_physics_interpolation()


func _build_layer(index: int, layer: LayerData) -> void:
	var y := RodSpec.layer_y(index)
	var holder := Node3D.new()
	holder.position.y = y
	layers.add_child(holder)
	var shapes := []
	for piece in layer.pieces:
		var visual := MeshInstance3D.new()
		visual.mesh = ArcBuilder.build_mesh(piece)
		visual.material_override = _material_for(piece.type)
		holder.add_child(visual)
		if piece.type == PieceData.Type.HAZARD:
			_add_spikes(holder, piece)
		for shape in ArcBuilder.build_shapes(piece):
			var node := CollisionShape3D.new()
			node.shape = shape
			node.position.y = y
			node.set_meta("piece_type", piece.type)
			add_child(node)
			shapes.append(node)
	_shapes_by_layer.append(shapes)
	for degrees in layer.coin_degrees:
		var coin: Coin = coin_scene.instantiate()
		coin.position = RodSpec.lane_position(deg_to_rad(degrees), RodSpec.BALL_RADIUS + 0.1)
		coin.collected.connect(coin_collected.emit)
		holder.add_child(coin)


func _material_for(type: PieceData.Type) -> Material:
	match type:
		PieceData.Type.SLOPE:
			return slope_material
		PieceData.Type.HAZARD:
			return hazard_material
	return platform_material


## Spikes make hazards readable by shape, not only by colour.
func _add_spikes(holder: Node3D, piece: PieceData) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.13
	cone.height = 0.28
	cone.radial_segments = 8
	cone.rings = 1
	cone.material = hazard_material
	var count := maxi(1, floori(piece.width_degrees / 12.0))
	for i in count:
		var spike_angle := deg_to_rad(piece.start_degrees + piece.width_degrees * (i + 0.5) / count)
		for radius: float in [1.3, 1.65, 2.0]:
			var spike := MeshInstance3D.new()
			spike.mesh = cone
			spike.position = Vector3(sin(spike_angle) * radius, 0.14, cos(spike_angle) * radius)
			holder.add_child(spike)
