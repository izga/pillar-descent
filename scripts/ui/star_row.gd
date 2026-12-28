class_name StarRow
extends Control
## Draws three stars and fills the ones earned.

signal star_landed(index: int)

@export_range(0, 3) var earned := 0:
	set(value):
		earned = value
		_sizes = [1.0, 1.0, 1.0]
		queue_redraw()

var _sizes := [1.0, 1.0, 1.0]


## Slams the stars in one by one.
func reveal(count: int, delay := 0.35) -> void:
	earned = count
	_sizes = [0.0, 0.0, 0.0]
	queue_redraw()
	var tween := create_tween()
	tween.tween_interval(delay)
	for i in count:
		tween.tween_callback(star_landed.emit.bind(i))
		tween.tween_method(func(value: float) -> void:
			_sizes[i] = value
			queue_redraw(), 2.0, 1.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_interval(0.12)


func _draw() -> void:
	var radius := size.y / 2.0
	for i in 3:
		var lift := radius * 0.14 if i == 1 else 0.0
		var center := Vector2(size.x / 2.0 + (i - 1) * radius * 2.05, radius - lift)
		_star(center, radius, Color("dccfe3"), Color("dccfe3"))
		if i < earned and _sizes[i] > 0.0:
			_star(center, radius * _sizes[i], Color("e88a00"), Color("ffc93c"))


func _star(center: Vector2, radius: float, edge: Color, fill: Color) -> void:
	var points := Icon.star_points(center, radius * 0.86)
	points.append(points[0])
	draw_colored_polygon(points.slice(0, 10), edge)
	draw_polyline(points, edge, radius * 0.22, true)
	for i in 10:
		draw_circle(points[i], radius * 0.11, edge)
	draw_colored_polygon(Icon.star_points(center - Vector2(0, radius * 0.04), radius * 0.76), fill)
