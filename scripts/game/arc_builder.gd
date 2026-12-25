class_name ArcBuilder
## Generates the mesh and collision for one piece, so no 3D models are needed yet.

const MESH_STEP := 5.0
const COLLISION_STEP := 15.0
## Slopes twist slightly, so they use finer wedges to stay smooth.
const SLOPE_COLLISION_STEP := 7.5


static func build_mesh(piece: PieceData) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var steps := ceili(piece.width_degrees / MESH_STEP)
	for i in steps:
		var a := _cross_section(piece, float(i) / steps)
		var b := _cross_section(piece, float(i + 1) / steps)
		for side in 4:
			var next := (side + 1) % 4
			_quad(surface, a[side], a[next], b[next], b[side])
	var first := _cross_section(piece, 0.0)
	var last := _cross_section(piece, 1.0)
	_quad(surface, first[3], first[2], first[1], first[0])
	_quad(surface, last[0], last[1], last[2], last[3])
	surface.generate_normals()
	return surface.commit()


static func build_shapes(piece: PieceData) -> Array[ConvexPolygonShape3D]:
	var shapes: Array[ConvexPolygonShape3D] = []
	var step := SLOPE_COLLISION_STEP if piece.type == PieceData.Type.SLOPE else COLLISION_STEP
	var steps := ceili(piece.width_degrees / step)
	for i in steps:
		var points := _cross_section(piece, float(i) / steps)
		points.append_array(_cross_section(piece, float(i + 1) / steps))
		var shape := ConvexPolygonShape3D.new()
		shape.points = points
		shapes.append(shape)
	return shapes


## Corners at a point along the piece: inner top, outer top, outer bottom, inner bottom.
static func _cross_section(piece: PieceData, along: float) -> PackedVector3Array:
	var offset := deg_to_rad(piece.width_degrees) * along
	var angle := deg_to_rad(piece.start_degrees) + offset
	var direction := Vector3(sin(angle), 0.0, cos(angle))
	var top := Vector3.UP * piece.surface_height(offset)
	var bottom := top + Vector3.DOWN * RodSpec.PLATFORM_THICKNESS
	# Start slightly inside the rod to avoid a visible seam.
	var inner := direction * (RodSpec.ROD_RADIUS - 0.05)
	var outer := direction * RodSpec.PLATFORM_RADIUS
	return PackedVector3Array([inner + top, outer + top, outer + bottom, inner + bottom])


static func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point: Vector3 in [a, c, b, a, d, c]:
		surface.add_vertex(point)
