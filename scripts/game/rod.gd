class_name Rod
extends AnimatableBody3D
## Builds the layers of a level and turns the whole rod with a one-finger drag.

signal drag_started
signal coin_collected(at: Vector3)
signal piece_broken(at: Vector3)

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

@export_group("Pieces")
## A biscuit holds the ball this long before it breaks.
@export var crumble_time := 0.4

## Current angle and speed, in radians and radians per second.
var angle := 0.0
var speed := 0.0
var input_enabled := true

var _level: LevelData
var _theme := {}
var _shapes_by_layer: Array[Array] = []
## Pieces broken in this run, and biscuits about to break with their time left.
var _broken := {}
var _cracking := {}
var _finger := -1
var _pending := 0.0
var _release_speed := 0.0

@onready var layers: Node3D = $Layers
@onready var rod_mesh: MeshInstance3D = $RodMesh


func build(level: LevelData) -> void:
	# A retry keeps the meshes, so it starts at once.
	var same := level == _level and _broken.is_empty()
	_level = level
	_theme = TowerTheme.for_level(level.id)
	_broken.clear()
	_cracking.clear()
	_reset_turn()
	if same:
		for layer: LayerView in layers.get_children():
			layer.reset_coins()
	else:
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
	var material: ShaderMaterial = cylinder.material
	material.set_shader_parameter("color_a", TowerTheme.color(_theme, "rod", 0))
	material.set_shader_parameter("color_b", TowerTheme.color(_theme, "rod", 1))
	set_active_layer(0)


## Collision is only needed around the ball. `index` is the next layer to clear.
func set_active_layer(index: int) -> void:
	for i in _shapes_by_layer.size():
		var active := i >= index - 1 and i <= index + 2
		for shape: CollisionShape3D in _shapes_by_layer[i]:
			var on: bool = active and not _broken.has(shape.get_meta("piece"))
			if shape.disabled == on:
				shape.set_deferred("disabled", not on)
		layers.get_child(i).visible = i >= index - 3 and i <= index + 7


## Speed of the rod's surface along the ball's lane, in metres per second.
func lane_speed() -> float:
	return speed * RodSpec.LANE_RADIUS


func piece_of_shape(shape_index: int) -> PieceData:
	var shape: Node = shape_owner_get_owner(shape_find_owner(shape_index))
	return shape.get_meta("piece")


## The jelly wobbles when the ball hits it.
func wobble(piece: PieceData) -> void:
	_view_of(piece).wobble(piece)


## Starts breaking a biscuit. It gives way after `crumble_time`.
func crack(piece: PieceData) -> void:
	if not _cracking.has(piece) and not _broken.has(piece):
		_cracking[piece] = crumble_time
		_view_of(piece).shake(piece, crumble_time)


## Where the closest way down is, as an angle to turn, seen from this position.
func angle_to_gap(point: Vector3, index: int) -> float:
	if index >= _level.layers.size():
		return 0.0
	var from := atan2(point.x, point.z) - angle
	var best := INF
	for center in gap_centers(index):
		var turn := angle_difference(from, center)
		if absf(turn) < absf(best):
			best = turn
	return best if best != INF else 0.0


## Middle of every gap in a layer, in radians around the rod.
func gap_centers(index: int) -> Array[float]:
	var pieces := _level.layers[index].pieces.filter(func(p: PieceData) -> bool: return not _broken.has(p))
	pieces.sort_custom(func(a: PieceData, b: PieceData) -> bool: return a.start_degrees < b.start_degrees)
	var centers: Array[float] = []
	for i in pieces.size():
		var end: float = pieces[i].start_degrees + pieces[i].width_degrees
		var next: float = pieces[(i + 1) % pieces.size()].start_degrees + (360.0 if i == pieces.size() - 1 else 0.0)
		if next - end > 1.0:
			centers.append(deg_to_rad((end + next) / 2.0))
	# Without a gap, the biscuits are the way down.
	if centers.is_empty():
		for piece: PieceData in pieces:
			if piece.type == PieceData.Type.CRUMBLE:
				centers.append(deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0))
	return centers


## Degrees between this position and the nearest spikes in a layer.
func degrees_to_hazard(point: Vector3, index: int) -> float:
	var at := rad_to_deg(atan2(point.x, point.z) - angle)
	var best := 360.0
	for piece in _level.layers[index].pieces:
		if piece.type == PieceData.Type.HAZARD:
			var half := piece.width_degrees / 2.0
			var off := absf(wrapf(at - piece.start_degrees - half, -180.0, 180.0))
			best = minf(best, off - half)
	return best


func _view_of(piece: PieceData) -> LayerView:
	for i in _level.layers.size():
		if piece in _level.layers[i].pieces:
			return layers.get_child(i)
	return null


func _update_cracks(delta: float) -> void:
	for piece: PieceData in _cracking.keys():
		_cracking[piece] -= delta
		if _cracking[piece] > 0.0:
			continue
		_cracking.erase(piece)
		_broken[piece] = true
		for shapes in _shapes_by_layer:
			for shape: CollisionShape3D in shapes:
				if shape.get_meta("piece") == piece:
					shape.set_deferred("disabled", true)
		var view := _view_of(piece)
		view.hide_piece(piece)
		var middle := deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0) + angle
		piece_broken.emit(RodSpec.lane_position(middle, view.position.y))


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
			if _broken.has(piece):
				continue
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
	_update_cracks(delta)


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


func _reset_turn() -> void:
	_finger = -1
	_pending = 0.0
	speed = 0.0
	angle = 0.0
	rotation.y = 0.0
	reset_physics_interpolation()


func _build_layer(index: int, layer: LayerData) -> void:
	var y := RodSpec.layer_y(index)
	var view := LayerView.new()
	view.position.y = y
	layers.add_child(view)
	view.build(index, layer, _theme, coin_scene)
	view.coin_collected.connect(coin_collected.emit)
	var shapes := []
	for piece in layer.pieces:
		for shape in ArcBuilder.build_shapes(piece):
			var node := CollisionShape3D.new()
			node.shape = shape
			node.position.y = y
			node.set_meta("piece", piece)
			add_child(node)
			shapes.append(node)
	_shapes_by_layer.append(shapes)
