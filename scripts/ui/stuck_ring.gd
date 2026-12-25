class_name StuckRing
extends Control
## A ring around the ball that closes as the stuck time runs out.

@export var ring_color := Color("ff5a4f")

var target: Node3D
var _time_left := 1.0


func show_time(time_left: float) -> void:
	_time_left = time_left
	show()


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if target == null:
		return
	var camera := get_viewport().get_camera_3d()
	var world := target.get_global_transform_interpolated().origin
	var center := camera.unproject_position(world)
	var ball_size := center.distance_to(camera.unproject_position(world + Vector3.UP * RodSpec.BALL_RADIUS))
	var radius := ball_size * lerpf(1.35, 2.6, _time_left)
	draw_arc(center, radius, 0.0, TAU, 64, Color(ring_color, 0.3), 14.0, true)
	draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * _time_left, 64, ring_color, 14.0, true)
