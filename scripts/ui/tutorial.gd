extends Control
## A thumb sliding left and right, shown until the first drag.

var _time := 0.0


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x / 2.0, size.y * 0.82)
	var reach := 230.0
	draw_line(center - Vector2(reach, 0), center + Vector2(reach, 0), Color(1, 1, 1, 0.55), 12.0, true)
	for side: float in [-1.0, 1.0]:
		var tip := center + Vector2(side * (reach + 45.0), 0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-side * 45, -32), tip + Vector2(-side * 45, 32)]), Color(1, 1, 1, 0.8))
	var thumb := center + Vector2(sin(_time * 2.2) * reach * 0.8, 0)
	draw_circle(thumb, 62.0, Color(0.2, 0.18, 0.32, 0.25))
	draw_circle(thumb, 52.0, Color.WHITE)
