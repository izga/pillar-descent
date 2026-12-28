class_name ArcBuilder
## Generates the mesh and collision for one piece. Everything is a slice of cake:
## sponge, a stripe of cream, and icing that drips over the edge.

const MESH_STEP := 3.5
const COLLISION_STEP := 15.0
## Slopes twist slightly, so they use finer wedges to stay smooth.
const SLOPE_COLLISION_STEP := 7.5

const INNER := RodSpec.ROD_RADIUS - 0.05
const OUTER := RodSpec.PLATFORM_RADIUS
const THICK := RodSpec.PLATFORM_THICKNESS


## Collects triangles with explicit normals and colours.
class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add(point: Vector3, normal: Vector3, color: Color) -> void:
		points.append(point)
		normals.append(normal)
		colors.append(color)

	## Joins the last two rows of `size` vertices.
	func join(size: int) -> void:
		var b := points.size() - size
		var a := b - size
		for i in size - 1:
			indices.append_array([a + i, b + i, a + i + 1, b + i, b + i + 1, a + i + 1])

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


## `icing`, `sponge` and `cream` are the colours of the slice.
static func build_mesh(piece: PieceData, icing: Color, sponge: Color, cream: Color) -> ArrayMesh:
	var batch := Batch.new()
	var bare := piece.type == PieceData.Type.CRUMBLE
	# Each strip is a run along the outside of the slice: radius, height, colour.
	var strips: Array[Array] = [
		[[OUTER, -0.05, sponge], [OUTER, -0.13, sponge]],
		[[OUTER + 0.012, -0.13, cream], [OUTER + 0.012, -0.19, cream]],
		[[OUTER, -0.19, sponge], [OUTER, -THICK + 0.05, sponge], [OUTER - 0.05, -THICK, sponge.darkened(0.15)], [INNER, -THICK, sponge.darkened(0.3)]],
	]
	if bare:
		strips = [[[INNER, 0.0, icing], [OUTER - 0.09, 0.0, icing], [OUTER - 0.02, -0.03, icing], [OUTER, -0.09, icing], [OUTER, -0.17, sponge], [OUTER - 0.08, -0.22, sponge], [INNER, -0.22, sponge]]]
	var steps := maxi(2, ceili(piece.width_degrees / MESH_STEP))
	var width := deg_to_rad(piece.width_degrees)
	var start := deg_to_rad(piece.start_degrees)
	var grade := 0.0
	if piece.type == PieceData.Type.SLOPE:
		grade = -signf(piece.slope_degrees) * tan(deg_to_rad(absf(piece.slope_degrees)))
	for strip in strips:
		_strip(batch, strip, piece, start, width, steps, grade)
	if not bare:
		_icing(batch, icing, piece, start, width, steps, grade)
	_cap(batch, piece, start, 0.0, -1.0, icing, sponge, cream, bare)
	_cap(batch, piece, start, width, 1.0, icing, sponge, cream, bare)
	return batch.commit()


static func _strip(batch: Batch, strip: Array, piece: PieceData, start: float, width: float, steps: int, grade: float) -> void:
	for i in steps + 1:
		var offset := width * i / steps
		_row(batch, strip, start + offset, piece.surface_height(offset), grade)
		if i > 0:
			batch.join(strip.size())


static func _icing(batch: Batch, icing: Color, piece: PieceData, start: float, width: float, steps: int, grade: float) -> void:
	for i in steps + 1:
		var offset := width * i / steps
		var angle := start + offset
		# Long and short drips. Two waves that never line up look hand-made.
		var drip := 0.035 + 0.075 * pow(0.5 + 0.5 * sin(angle * 11.0), 2.0) + 0.04 * (0.5 + 0.5 * sin(angle * 17.0 + 1.3))
		var strip := [
			[INNER, 0.0, icing], [OUTER - 0.08, 0.0, icing], [OUTER + 0.01, -0.02, icing], [OUTER + 0.045, -0.065, icing],
			[OUTER + 0.045, -0.065 - drip, icing], [OUTER + 0.02, -0.095 - drip, icing.darkened(0.1)], [OUTER - 0.02, -0.095 - drip, icing.darkened(0.25)],
		]
		_row(batch, strip, angle, piece.surface_height(offset), grade)
		if i > 0:
			batch.join(strip.size())


static func _row(batch: Batch, strip: Array, angle: float, height: float, grade: float) -> void:
	var out := Vector3(sin(angle), 0.0, cos(angle))
	var along := Vector3(cos(angle), 0.0, -sin(angle))
	for i in strip.size():
		# Smooth normal: across the points before and after this one.
		var a: Array = strip[maxi(i - 1, 0)]
		var b: Array = strip[mini(i + 1, strip.size() - 1)]
		var edge := Vector2(b[0] - a[0], b[1] - a[1])
		var up := edge.x
		var normal := (out * -edge.y + Vector3.UP * up - along * grade * up).normalized()
		var p: Array = strip[i]
		batch.add(out * p[0] + Vector3.UP * (p[1] + height), normal, p[2])


## The cut end of the slice, showing the layers inside.
static func _cap(batch: Batch, piece: PieceData, start: float, offset: float, side: float, icing: Color, sponge: Color, cream: Color, bare: bool) -> void:
	var angle := start + offset
	var out := Vector3(sin(angle), 0.0, cos(angle))
	var normal := Vector3(cos(angle), 0.0, -sin(angle)) * side
	var height := Vector3.UP * piece.surface_height(offset)
	var bands := [[0.0, -0.075, icing], [-0.075, -0.14, sponge], [-0.14, -0.19, cream], [-0.19, -THICK, sponge]]
	if bare:
		bands = [[0.0, -0.22, sponge]]
	for band in bands:
		var from := batch.points.size()
		for corner: Array in [[INNER, band[0]], [OUTER, band[0]], [OUTER, band[1]], [INNER, band[1]]]:
			batch.add(out * corner[0] + Vector3.UP * corner[1] + height, normal, band[2])
		var order := [0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]
		for i: int in order:
			batch.indices.append(from + i)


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
	var bottom := top + Vector3.DOWN * THICK
	var inner := direction * INNER
	var outer := direction * OUTER
	return PackedVector3Array([inner + top, outer + top, outer + bottom, inner + bottom])
