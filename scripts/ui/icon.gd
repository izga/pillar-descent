class_name Icon
extends Control
## Simple icons drawn with code, so they stay sharp on every screen.

@export var kind := "coin":
	set(value):
		kind = value
		queue_redraw()
@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()

var _unit := 1.0


static func make(icon_kind: String, pixels: float, tint := Color.WHITE) -> Icon:
	var icon := Icon.new()
	icon.kind = icon_kind
	icon.color = tint
	icon.custom_minimum_size = Vector2.ONE * pixels
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size_flags_horizontal = SIZE_SHRINK_CENTER
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	return icon


static func star_points(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in 10:
		points.append(center + Vector2.UP.rotated(p * TAU / 10.0) * (radius if p % 2 == 0 else radius * 0.52))
	return points


func _draw() -> void:
	# Coordinates below go from -1 to 1.
	_unit = minf(size.x, size.y) / 2.0
	match kind:
		"coin":
			_dot(Vector2(0, 0.06), 0.94, Color("c97a00"))
			_dot(Vector2(0, -0.04), 0.92, Color("ffb81c"))
			_dot(Vector2(0, -0.04), 0.66, Color("ffe066"))
			draw_colored_polygon(star_points(_at(Vector2(0, -0.02)), 0.46 * _unit), Color("ffb81c"))
		"play":
			_shape([Vector2(-0.5, -0.72), Vector2(0.78, 0.0), Vector2(-0.5, 0.72)])
		"pause":
			_bar(Vector2(-0.34, -0.5), Vector2(-0.34, 0.5), 0.34)
			_bar(Vector2(0.34, -0.5), Vector2(0.34, 0.5), 0.34)
		"left":
			_bar(Vector2(0.28, -0.56), Vector2(-0.3, 0.0), 0.28)
			_bar(Vector2(-0.3, 0.0), Vector2(0.28, 0.56), 0.28)
		"right":
			_bar(Vector2(-0.28, -0.56), Vector2(0.3, 0.0), 0.28)
			_bar(Vector2(0.3, 0.0), Vector2(-0.28, 0.56), 0.28)
		"close":
			_bar(Vector2(-0.48, -0.48), Vector2(0.48, 0.48), 0.28)
			_bar(Vector2(0.48, -0.48), Vector2(-0.48, 0.48), 0.28)
		"retry":
			_ring(Vector2.ZERO, 0.58, -0.7, 4.3, 0.26)
			_shape([Vector2(0.05, -0.62), Vector2(0.86, -0.72), Vector2(0.6, 0.06)])
		"home":
			_shape([Vector2(-0.85, 0.02), Vector2(0.0, -0.78), Vector2(0.85, 0.02)])
			_shape([Vector2(-0.56, -0.05), Vector2(0.56, -0.05), Vector2(0.56, 0.72), Vector2(-0.56, 0.72)])
			draw_rect(Rect2(_at(Vector2(-0.17, 0.25)), Vector2(0.34, 0.48) * _unit), Color(0, 0, 0, 0.35))
		"hat":
			_bar(Vector2(-0.68, 0.5), Vector2(0.68, 0.5), 0.26)
			_shape([Vector2(-0.46, -0.66), Vector2(0.46, -0.66), Vector2(0.4, 0.42), Vector2(-0.4, 0.42)])
			draw_rect(Rect2(_at(Vector2(-0.42, 0.06)), Vector2(0.84, 0.22) * _unit), Color("ff4f8b"))
		"levels":
			for x in 2:
				for y in 2:
					var at := Vector2(x - 0.5, y - 0.5) * 0.92
					_bar(at - Vector2(0.1, 0), at + Vector2(0.1, 0), 0.6)
		"gear":
			for i in 8:
				var out := Vector2.UP.rotated(i * TAU / 8.0)
				_bar(out * 0.5, out * 0.74, 0.28)
			_ring(Vector2.ZERO, 0.42, 0.0, TAU, 0.34)
		"lock":
			_ring(Vector2(0, -0.2), 0.36, PI, TAU, 0.2)
			_shape([Vector2(-0.58, -0.18), Vector2(0.58, -0.18), Vector2(0.58, 0.72), Vector2(-0.58, 0.72)])
		"star":
			draw_colored_polygon(star_points(_at(Vector2(0, 0.05)), 0.95 * _unit), color)
		"sound":
			_shape([Vector2(-0.8, -0.28), Vector2(-0.4, -0.28), Vector2(0.05, -0.66), Vector2(0.05, 0.66), Vector2(-0.4, 0.28), Vector2(-0.8, 0.28)])
			_ring(Vector2(0.05, 0), 0.4, -0.9, 0.9, 0.16)
			_ring(Vector2(0.05, 0), 0.74, -0.9, 0.9, 0.16)
		"music":
			_bar(Vector2(-0.25, 0.48), Vector2(-0.25, -0.6), 0.17)
			_bar(Vector2(0.58, 0.3), Vector2(0.58, -0.72), 0.17)
			_bar(Vector2(-0.25, -0.56), Vector2(0.58, -0.7), 0.26)
			_dot(Vector2(-0.44, 0.5), 0.27, color)
			_dot(Vector2(0.39, 0.34), 0.27, color)
		"vibration":
			_shape([Vector2(-0.34, -0.7), Vector2(0.34, -0.7), Vector2(0.34, 0.7), Vector2(-0.34, 0.7)])
			for s: float in [-1.0, 1.0]:
				_bar(Vector2(s * 0.6, -0.36), Vector2(s * 0.6, 0.36), 0.13)
				_bar(Vector2(s * 0.85, -0.2), Vector2(s * 0.85, 0.2), 0.13)


func _at(point: Vector2) -> Vector2:
	return size / 2.0 + point * _unit


func _dot(at: Vector2, radius: float, tint: Color) -> void:
	draw_circle(_at(at), radius * _unit, tint, true, -1.0, true)


func _ring(at: Vector2, radius: float, from: float, to: float, width: float) -> void:
	draw_arc(_at(at), radius * _unit, from, to, 32, color, width * _unit, true)


func _bar(from: Vector2, to: Vector2, width: float) -> void:
	draw_line(_at(from), _at(to), color, width * _unit, true)
	_dot(from, width / 2.0, color)
	_dot(to, width / 2.0, color)


## A filled polygon with round corners.
func _shape(points: Array) -> void:
	draw_colored_polygon(PackedVector2Array(points.map(_at)), color)
	for i in points.size():
		_bar(points[i], points[(i + 1) % points.size()], 0.14)
