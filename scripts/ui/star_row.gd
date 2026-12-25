@tool
class_name StarRow
extends Control
## Draws three stars and fills the ones earned.

@export_range(0, 3) var earned := 0:
	set(value):
		earned = value
		queue_redraw()


func _draw() -> void:
	var radius := size.y / 2.0
	for i in 3:
		var center := Vector2(size.x / 2.0 + (i - 1) * radius * 2.3, radius)
		var points := PackedVector2Array()
		for p in 10:
			var length := radius if p % 2 == 0 else radius * 0.45
			points.append(center + Vector2.UP.rotated(p * TAU / 10.0) * length)
		draw_colored_polygon(points, Color("ffb52e") if i < earned else Color("d5d3df"))
