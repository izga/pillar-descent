class_name FollowCamera
extends Camera3D
## Always looks at the rod, so the rod stays in the middle of the screen.
## Glides down as the ball falls, and swings around the rod when the ball
## drifts sideways.

@export var target: Node3D
## Swings with the camera, so the side in view is always lit.
@export var light: Node3D
@export_range(0.0, 60.0, 0.5) var pitch_degrees := 20.0
@export var distance := 15.5
## Metres below the ball that sit in the centre of the screen.
@export var look_below := 1.9
## Roughly how many seconds the camera trails the ball. Higher is softer.
@export_range(0.05, 1.0, 0.01) var side_time := 0.3
@export_range(0.05, 1.0, 0.01) var fall_time := 0.2

## x is the angle around the rod in radians, y is the height looked at.
var _focus := Vector2.ZERO
var _velocity := Vector2.ZERO
var _snapped_at := 0
var _light_angle := 0.0


func _ready() -> void:
	_light_angle = light.rotation.y
	snap()


## Jumps straight to the target, for example when a level starts.
func snap() -> void:
	_focus = _goal(target.global_position)
	_velocity = Vector2.ZERO
	_snapped_at = Engine.get_physics_frames()
	_place()


func _process(delta: float) -> void:
	# Just after a jump, the smoothed position still points to the old place.
	if Engine.get_physics_frames() <= _snapped_at + 1:
		_focus = _goal(target.global_position)
		_place()
		return
	var goal := _goal(target.get_global_transform_interpolated().origin)
	_follow(Vector2.AXIS_X, goal.x, side_time, delta)
	_follow(Vector2.AXIS_Y, goal.y, fall_time, delta)
	_place()


func _goal(ball: Vector3) -> Vector2:
	# The shortest way round, so passing behind the rod never spins the camera back.
	var angle := _focus.x + angle_difference(_focus.x, atan2(ball.x, ball.z))
	return Vector2(angle, ball.y - look_below)


## Critically damped spring: speeds up and slows down gently, never overshoots,
## and behaves the same at any frame rate.
func _follow(axis: int, goal: float, time: float, delta: float) -> void:
	var stiffness := 2.0 / time
	var decay := exp(-stiffness * delta)
	var offset := _focus[axis] - goal
	var change := (_velocity[axis] + stiffness * offset) * delta
	_focus[axis] = goal + (offset + change) * decay
	_velocity[axis] = (_velocity[axis] - stiffness * change) * decay


func _place() -> void:
	rotation = Vector3(-deg_to_rad(pitch_degrees), _focus.x, 0.0)
	light.rotation.y = _light_angle + _focus.x
	position = Vector3(0.0, _focus.y, 0.0) + basis.z * distance
