class_name SpeechBubble
extends Control
## What Plop says, in a balloon that follows him.

var target: Node3D

var _label := Kit.label("", 46, Kit.INK)
var _style := Kit.box(Color.WHITE, 40, 0)
var _tween: Tween
var _pop := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_label)
	hide()


func say(text: String, seconds := 1.5) -> void:
	_label.text = text
	_label.reset_size()
	size = _label.get_minimum_size() + Vector2(64, 40)
	_label.position = Vector2(32, 20)
	show()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_pop", 1.0, 0.25).from(0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(seconds)
	_tween.tween_property(self, "_pop", 0.0, 0.12)
	_tween.tween_callback(hide)


func _process(_delta: float) -> void:
	if not visible or target == null:
		return
	var camera := get_viewport().get_camera_3d()
	var at := camera.unproject_position(target.global_position + camera.global_basis.x * 0.42)
	var screen := get_viewport().get_visible_rect().size
	# Below the popups and beside the ball, on the right.
	position = Vector2(clampf(at.x + 56.0, 24.0, screen.x - size.x - 24.0), at.y + 34.0)
	pivot_offset = at + Vector2(6, 0) - position
	scale = Vector2.ONE * _pop
	queue_redraw()


func _draw() -> void:
	var tip := pivot_offset
	var root := Vector2(clampf(tip.x + 50.0, 50.0, size.x - 50.0), 6.0)
	draw_colored_polygon(PackedVector2Array([root - Vector2(26, 0), root + Vector2(26, 0), tip]), Color.WHITE)
	draw_style_box(_style, Rect2(Vector2.ZERO, size))
