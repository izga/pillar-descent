class_name LayerView
extends Node3D
## Everything you see of one layer: slices, sprinkles, spikes, coins. The rod
## owns the collision, so nothing here can change how the ball moves.

signal coin_collected(at: Vector3)

const HAZARD_ICING := Color("e81e3f")
const JELLY := Color("7ee03c")
const BISCUIT := Color("d9964a")

var _views := {}
var _layer: LayerData
var _coin_scene: PackedScene


func build(index: int, layer: LayerData, theme: Dictionary, coin_scene: PackedScene) -> void:
	_layer = layer
	_coin_scene = coin_scene
	var rng := RandomNumberGenerator.new()
	rng.seed = index + 1
	var sponge := TowerTheme.color(theme, "sponge")
	var cream := TowerTheme.color(theme, "cream")
	for piece in layer.pieces:
		var icing := TowerTheme.color(theme, "icing", index)
		match piece.type:
			PieceData.Type.SLOPE:
				icing = TowerTheme.color(theme, "slope")
			PieceData.Type.HAZARD:
				icing = HAZARD_ICING
			PieceData.Type.BOUNCE:
				icing = JELLY
			PieceData.Type.CRUMBLE:
				icing = BISCUIT
		var body := Color("5a1026") if piece.type == PieceData.Type.HAZARD else sponge
		if piece.type == PieceData.Type.BOUNCE:
			body = JELLY.darkened(0.25)
		elif piece.type == PieceData.Type.CRUMBLE:
			body = BISCUIT.darkened(0.2)
		var view := MeshInstance3D.new()
		view.mesh = ArcBuilder.build_mesh(piece, icing, body, JELLY.lightened(0.4) if piece.type == PieceData.Type.BOUNCE else cream)
		view.material_override = Candy.material(Color.WHITE, 0.9 if piece.type in [PieceData.Type.HAZARD, PieceData.Type.BOUNCE] else 0.35)
		add_child(view)
		_views[piece] = view
		match piece.type:
			PieceData.Type.PLATFORM:
				_sprinkle(view, piece, rng)
			PieceData.Type.SLOPE:
				_arrows(view, piece)
			PieceData.Type.HAZARD:
				_spikes(view, piece)
				_angry_eyes(view, piece)
			PieceData.Type.BOUNCE:
				_rings(view, piece)
			PieceData.Type.CRUMBLE:
				_chips(view, piece, rng)
	reset_coins()


func reset_coins() -> void:
	for child in get_children():
		if child is Coin:
			child.queue_free()
	for degrees in _layer.coin_degrees:
		var coin: Coin = _coin_scene.instantiate()
		coin.position = RodSpec.lane_position(deg_to_rad(degrees), RodSpec.BALL_RADIUS + 0.1)
		coin.rotation.y = deg_to_rad(degrees)
		coin.collected.connect(coin_collected.emit)
		add_child(coin)


func hide_piece(piece: PieceData) -> void:
	_views[piece].hide()


func shake(piece: PieceData, time: float) -> void:
	var view: Node3D = _views[piece]
	var tween := create_tween()
	for i in 8:
		tween.tween_property(view, "position:y", -0.02 - 0.05 * i / 8.0 + 0.02 * (i % 2), time / 8.0)


func wobble(piece: PieceData) -> void:
	var view: Node3D = _views[piece]
	view.scale.y = 0.45
	create_tween().tween_property(view, "scale:y", 1.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func _at(angle: float, radius: float, y: float) -> Vector3:
	return Vector3(sin(angle) * radius, y, cos(angle) * radius)


static func _many(parent: Node3D, mesh: Mesh, material: Material, places: Array[Transform3D], colors: Array[Color] = []) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not colors.is_empty()
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
		if not colors.is_empty():
			multi.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _sprinkle(view: Node3D, piece: PieceData, rng: RandomNumberGenerator) -> void:
	var count := int(piece.width_degrees * 0.13)
	if count == 0 or piece.width_degrees < 10.0:
		return
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.026
	capsule.height = 0.13
	capsule.radial_segments = 6
	capsule.rings = 2
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in count:
		var angle := deg_to_rad(piece.start_degrees + rng.randf_range(3.0, piece.width_degrees - 3.0))
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0)
		places.append(Transform3D(turn, _at(angle, sqrt(rng.randf_range(1.2, 4.4)), 0.012)))
		colors.append(Color(Candy.SPRINKLES[rng.randi() % Candy.SPRINKLES.size()]))
	_many(view, capsule, Candy.material(), places, colors)


## Chevrons that point down the slide.
func _arrows(view: Node3D, piece: PieceData) -> void:
	var batch := ArcBuilder.Batch.new()
	var way := signf(piece.slope_degrees)
	var count := maxi(2, int(piece.width_degrees / 24.0))
	var arm := 0.09
	for i in count:
		var middle := piece.width_degrees * (i + 0.5) / count
		for s: float in [-1.0, 1.0]:
			var from := batch.points.size()
			for corner: Array in [[0.0, arm], [0.0, -arm], [0.32, arm], [0.32, -arm]]:
				# Radius decides how far back the arm sweeps.
				var radius: float = RodSpec.LANE_RADIUS + s * corner[0]
				var offset : float = deg_to_rad(middle) + way * (0.13 - corner[0] * 0.55 + corner[1]) / 1.0
				offset = clampf(offset, 0.0, deg_to_rad(piece.width_degrees))
				batch.add(_at(deg_to_rad(piece.start_degrees) + offset, radius, piece.surface_height(offset) + 0.012), Vector3.UP, Color(1, 1, 1))
			batch.indices.append_array([from, from + 1, from + 2, from + 2, from + 1, from + 3, from, from + 2, from + 1, from + 2, from + 3, from + 1])
	var node := MeshInstance3D.new()
	node.mesh = batch.commit()
	node.material_override = Candy.material(Color.WHITE, 0.0, 0.25)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(node)


## Spikes make hazards readable by shape, not only by colour.
func _spikes(view: Node3D, piece: PieceData) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.13
	cone.height = 0.36
	cone.radial_segments = 10
	cone.rings = 1
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	var count := maxi(2, roundi(piece.width_degrees / 10.0))
	for i in count:
		var angle := deg_to_rad(piece.start_degrees + piece.width_degrees * (i + 0.5) / count)
		for row in 3:
			places.append(Transform3D(Basis.IDENTITY, _at(angle, [1.27, 1.65, 2.03][row], 0.17)))
			colors.append(Color("ff3b52") if (i + row) % 2 else Color("ffd9a8"))
	_many(view, cone, Candy.material(Color.WHITE, 0.9), places, colors)


func _angry_eyes(view: Node3D, piece: PieceData) -> void:
	var middle := deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0)
	var ball := SphereMesh.new()
	ball.radius = 0.1
	ball.height = 0.2
	ball.radial_segments = 16
	ball.rings = 8
	var brow := BoxMesh.new()
	brow.size = Vector3(0.24, 0.055, 0.06)
	var whites: Array[Transform3D] = []
	var darks: Array[Transform3D] = []
	var brows: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		var angle := middle + s * 0.062
		whites.append(Transform3D(Basis.IDENTITY, _at(angle, 2.22, -0.13)))
		darks.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.5), _at(angle - s * 0.012, 2.3, -0.14)))
		brows.append(Transform3D(Basis(Vector3.UP, angle) * Basis(Vector3.BACK, s * 0.42), _at(angle, 2.3, -0.045)))
	_many(view, ball, Candy.material(Color.WHITE, 0.6, 0.15), whites)
	_many(view, ball, Candy.material(Color("1a0a18")), darks)
	_many(view, brow, Candy.material(Color("3a0716")), brows)


## Rings mark a jelly, the only piece that throws the ball up.
func _rings(view: Node3D, piece: PieceData) -> void:
	var middle := deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0)
	for radius: float in [0.2, 0.42]:
		var ring := TorusMesh.new()
		ring.inner_radius = radius - 0.045
		ring.outer_radius = radius + 0.045
		ring.ring_segments = 8
		ring.rings = 28
		_many(view, ring, Candy.material(Color("f4ffd6"), 0.4, 0.3), [Transform3D(Basis.from_scale(Vector3(1, 0.5, 1)), _at(middle, RodSpec.LANE_RADIUS, 0.012))] as Array[Transform3D])


func _chips(view: Node3D, piece: PieceData, rng: RandomNumberGenerator) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	ball.radial_segments = 10
	ball.rings = 5
	var places: Array[Transform3D] = []
	for i in int(piece.width_degrees / 5.0):
		var angle := deg_to_rad(piece.start_degrees + rng.randf_range(4.0, piece.width_degrees - 4.0))
		places.append(Transform3D(Basis.from_scale(Vector3(1, 0.55, 1) * rng.randf_range(0.7, 1.2)), _at(angle, rng.randf_range(1.15, 2.1), 0.0)))
	_many(view, ball, Candy.material(Color("4a2415"), 0.6), places)
	# Cracks: thin dark lines from the lane outwards.
	var crack := BoxMesh.new()
	crack.size = Vector3(0.028, 0.01, 0.34)
	var cracks: Array[Transform3D] = []
	var middle := deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0)
	for arm in 3:
		var at := _at(middle, 1.6, 0.006)
		var turn := middle + arm * TAU / 3.0 + 0.3
		for part in 3:
			var bend := turn + (0.5 if part % 2 else -0.5)
			var step := Vector3(sin(bend), 0, cos(bend)) * 0.3
			cracks.append(Transform3D(Basis(Vector3.UP, bend), at + step / 2.0))
			at += step
			if Vector2(at.x, at.z).length() > 2.1 or Vector2(at.x, at.z).length() < 1.1:
				break
	_many(view, crack, Candy.material(Color("6b3a1a"), 0.0), cracks)
