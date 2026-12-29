class_name Ball
extends RigidBody3D
## The ball. Physics moves it; this script keeps it on its lane and decides
## when a run is won, lost or stuck. The player never controls it directly.

signal layer_cleared(index: int, clean: bool)
signal base_reached
signal run_failed(reason: FailReason)
## Sent every physics step while the warning is active. Goes from 1 to 0.
signal stuck_warning(time_left: float)
signal stuck_cleared
## First touch after a fall. `speed` is how fast the ball was falling.
signal landed(speed: float, type: PieceData.Type)
signal bounced
## Passed a layer after a jelly bounce, or right beside spikes.
signal trick
signal close_call
## Left the low end of a slope at speed.
signal slid

enum FailReason { HAZARD, STUCK }

@export_group("Lane")
@export var max_roll_speed := 4.0
## Slows the ball on flat pieces. The ball has no friction, so a turning piece
## slides under it instead of carrying it, and the camera with it, along.
@export var flat_braking := 2.0
## Calms sideways drift in the air, so the ball falls almost straight down.
@export var air_braking := 3.0

@export_group("Slope")
## Slowest slide down a slope, measured on the slope itself. Turning the rod the
## wrong way brakes Plop to this speed. It can never carry him back up.
@export var slide_min_speed := 0.7
## Extra pull down a slope. Slopes are gentle, so plain gravity feels sluggish.
@export var slide_pull := 2.2
## Fastest slide. Turning with the slope reaches it sooner.
@export var slide_max_speed := 4.2
## Leaving a slope this fast counts as a smooth slide.
@export var smooth_slide_speed := 2.6
## Contact with a slope may flicker for this long.
@export var slide_grace_time := 0.08

@export_group("Fall")
## Pull while falling freely. On a piece, and after a bounce, the ball gets full
## gravity: it lands and rolls like something heavy but sinks slowly.
@export var fall_gravity := 6.0
## The fall eases towards this speed instead of hitting a hard limit.
@export var fall_speed := 4.5

@export_group("Pieces")
## Upward speed from a jelly. Keep the top of the jump below the next layer.
@export var jelly_speed := 4.7
## Clearing a layer this close to spikes is a close call. In degrees.
@export var close_call_degrees := 21.0

@export_group("Stuck rule")
@export var settled_speed := 0.15
## Moving this long above the settled speed resets the settled timer.
@export var moving_reset_time := 0.3
## Losing contact for less than this does not count as leaving the piece.
@export var contact_grace_time := 0.2
@export var warning_time := 2.0

var next_layer := 0
## Physics errors corrected in this run. Should stay at 0.
var recoveries := 0

var _rod: Rod
var _level: LevelData
var _running := false
var _clean := true
var _pushed := false
var _on_flat := false
var _touched_once := false
var _settled_time := 0.0
var _moving_time := 0.0
var _air_time := 0.0
var _progress_time := 0.0
var _warning := false
var _from_jelly := false
var _fall_speed := 0.0
var _airborne := 0.0
## The slope under Plop, or null, and how fast he slides down it.
var _slope: PieceData
var _slope_time := 0.0
var _slide_speed := 0.0
## The furthest down the slope he has been, as an angle on the rod.
var _slide_angle := 0.0
## Direction of the slope he just left, while he falls past its end. 0 if none.
var _leaving := 0.0

@onready var plop: Plop = $Plop


## Holds the ball above the rod, ready for release().
func prepare(rod: Rod, level: LevelData) -> void:
	_rod = rod
	_level = level
	_running = false
	freeze = true
	next_layer = 0
	recoveries = 0
	_clean = true
	_pushed = false
	_on_flat = false
	_touched_once = false
	_reset_timers()
	_from_jelly = false
	_fall_speed = 0.0
	_airborne = 0.0
	_slope = null
	_slide_speed = 0.0
	_leaving = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = Transform3D(Basis.IDENTITY, RodSpec.lane_position(0.0, RodSpec.DROP_HEIGHT))
	reset_physics_interpolation()
	plop.reset()


func is_running() -> bool:
	return _running


func is_airborne() -> bool:
	return _airborne > 0.12


## True while the stuck warning runs: Plop is about to fall asleep.
func is_sleepy() -> bool:
	return _warning


func is_sliding() -> bool:
	return _slope != null


func rod() -> Rod:
	return _rod


func release() -> void:
	freeze = false
	_running = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not _running:
		return
	_find_slope(state)
	_keep_on_lane(state)
	if state.get_contact_count() == 0:
		_soften_fall(state)
	var touching := _read_contacts(state)
	if not _running:
		return
	var y := state.transform.origin.y
	if _rod.is_inside_piece(state.transform.origin, deg_to_rad(6.0), 0.05) or y < RodSpec.layer_y(_level.layers.size()) - 0.5:
		_recover(state)
		return
	while next_layer < _level.layers.size() and y < _cleared_height(next_layer):
		_clear_layer()
	_update_stuck_timers(state, touching)


## Remembers the slope Plop is on. Runs before the speed is changed.
func _find_slope(state: PhysicsDirectBodyState3D) -> void:
	_slope_time += state.step
	for i in state.get_contact_count():
		if state.get_contact_collider_object(i) != _rod or state.get_contact_local_normal(i).y < 0.7:
			continue
		var piece := _rod.piece_of_shape(state.get_contact_collider_shape(i))
		if piece.type == PieceData.Type.SLOPE:
			if piece != _slope:
				# On a roof he keeps to the side he is already going down.
				if _slope and _slope_time < slide_grace_time:
					continue
				_slope = piece
				_slide_speed = 0.0
				_slide_angle = _angle_on_rod(state)
			_slope_time = 0.0
			return
	if _slope and _slope_time >= slide_grace_time:
		if _slide_speed >= smooth_slide_speed and state.get_contact_count() == 0:
			slid.emit()
		_slope = null


## Speed along the lane while on a slope. Works on the slope's own surface, so
## the rod can turn either way and Plop still only ever moves down.
func _slide(state: PhysicsDirectBodyState3D, roll: float) -> float:
	var down := signf(_slope.slope_degrees)
	var tilt := deg_to_rad(absf(_slope.slope_degrees))
	var surface := _rod.lane_speed()
	var speed := (roll - surface) * down
	speed += (slide_pull - 1.0) * -state.total_gravity.y * sin(tilt) * cos(tilt) * state.step
	_slide_speed = clampf(speed, slide_min_speed, slide_max_speed)
	# Follow the surface down, so he neither hops nor digs in.
	state.linear_velocity.y = -_slide_speed * tan(tilt)
	return surface + _slide_speed * down


func _angle_on_rod(state: PhysicsDirectBodyState3D) -> float:
	return atan2(state.transform.origin.x, state.transform.origin.z) - _rod.angle


func _is_over(piece: PieceData) -> bool:
	return fposmod(_slide_angle - deg_to_rad(piece.start_degrees), TAU) < deg_to_rad(piece.width_degrees)


## Fixes the distance from the rod. The ball may roll all the way around it.
func _keep_on_lane(state: PhysicsDirectBodyState3D) -> void:
	var origin := state.transform.origin
	var angle := atan2(origin.x, origin.z)
	var tangent := Vector3(cos(angle), 0.0, -sin(angle))
	var radial := Vector3(sin(angle), 0.0, cos(angle))
	if _slope:
		# A quick flick moves the rod before Plop can react. Put him back where he
		# was on the slope, so not even the first moment carries him up.
		var down := signf(_slope.slope_degrees)
		var slipped := angle_difference(_slide_angle, _angle_on_rod(state)) * down
		if slipped < 0.0:
			angle -= slipped * down
			origin.y += slipped * RodSpec.LANE_RADIUS * tan(deg_to_rad(absf(_slope.slope_degrees)))
			tangent = Vector3(cos(angle), 0.0, -sin(angle))
			radial = Vector3(sin(angle), 0.0, cos(angle))
		else:
			_slide_angle = _angle_on_rod(state)
	var roll := state.linear_velocity.dot(tangent)
	if _on_flat and state.get_contact_count() > 0:
		roll *= exp(-flat_braking * state.step)
	elif state.get_contact_count() == 0:
		roll *= exp(-air_braking * state.step)
	# A turning slope drops the contact now and then. He is still sliding.
	var sliding := _slope != null and (_slope_time == 0.0 or _is_over(_slope))
	if sliding:
		roll = _slide(state, roll)
		_leaving = signf(_slope.slope_degrees)
	elif state.get_contact_count() > 0:
		_leaving = 0.0
	elif _leaving != 0.0:
		# Turned fast, the slope could sweep back under him. Stay ahead of it.
		var surface := _rod.lane_speed()
		roll = surface + maxf((roll - surface) * _leaving, slide_min_speed) * _leaving
	# A wall pushing the ball may exceed the limit, or it would cut into the ball.
	if not _pushed and _leaving == 0.0:
		roll = clampf(roll, -max_roll_speed, max_roll_speed)

	state.transform.origin = RodSpec.lane_position(angle, origin.y)
	state.linear_velocity = tangent * roll + Vector3.UP * state.linear_velocity.y
	# For the eye only: spin to match the speed.
	state.angular_velocity = -radial * roll / RodSpec.BALL_RADIUS


## Replaces part of the engine's gravity so the pull fades out near fall_speed.
func _soften_fall(state: PhysicsDirectBodyState3D) -> void:
	var falling := -state.linear_velocity.y
	if falling <= 0.0:
		return
	var pull := fall_gravity * (1.0 - pow(falling / fall_speed, 2.0))
	state.linear_velocity.y += (-state.total_gravity.y - pull) * state.step


## Returns true if the ball touches the rod. Also handles hazards and the base.
func _read_contacts(state: PhysicsDirectBodyState3D) -> bool:
	var origin := state.transform.origin
	var angle := atan2(origin.x, origin.z)
	var tangent := Vector3(cos(angle), 0.0, -sin(angle))
	var touching := false
	_pushed = false
	_on_flat = false
	var type := PieceData.Type.PLATFORM
	for i in state.get_contact_count():
		if state.get_contact_collider_object(i) != _rod:
			_finish()
			base_reached.emit()
			return true
		touching = true
		var piece := _rod.piece_of_shape(state.get_contact_collider_shape(i))
		var on_top := state.get_contact_local_normal(i).y > 0.7
		if piece.type == PieceData.Type.HAZARD:
			_fail(FailReason.HAZARD)
			return true
		if piece.type == PieceData.Type.CRUMBLE:
			_rod.crack(piece)
			type = piece.type
		elif piece.type == PieceData.Type.BOUNCE and on_top:
			type = piece.type
			_rod.wobble(piece)
		else:
			# Biscuits do not break a flow chain. Everything else does.
			_clean = false
		# The gentlest slope is 10 degrees, a normal of 0.985.
		if state.get_contact_local_normal(i).y > 0.99:
			_on_flat = true
		var sideways := (state.get_contact_collider_position(i) - origin).dot(tangent)
		if absf(sideways) > RodSpec.BALL_RADIUS * 0.6:
			_pushed = true
	if not touching:
		_airborne += state.step
		_fall_speed = maxf(0.0, -state.linear_velocity.y)
		return false
	_touched_once = true
	if _airborne > 0.12:
		landed.emit(_fall_speed, type)
	_airborne = 0.0
	_from_jelly = type == PieceData.Type.BOUNCE
	if _from_jelly:
		_clean = false
		state.linear_velocity.y = jelly_speed
		bounced.emit()
	return true


func _cleared_height(index: int) -> float:
	return RodSpec.layer_y(index) - RodSpec.PLATFORM_THICKNESS - RodSpec.BALL_RADIUS


func _clear_layer() -> void:
	var index := next_layer
	next_layer += 1
	_leaving = 0.0
	_reset_timers()
	_rod.set_active_layer(next_layer)
	layer_cleared.emit(index, _clean)
	if _from_jelly:
		trick.emit()
	if _rod.degrees_to_hazard(global_position, index) < close_call_degrees:
		close_call.emit()
	_from_jelly = false
	_clean = true


func _update_stuck_timers(state: PhysicsDirectBodyState3D, touching: bool) -> void:
	if not _touched_once:
		return
	var step := state.step
	_progress_time += step
	_air_time = 0.0 if touching else _air_time + step

	# Measured against the rod, so a ball carried by the turning rod is settled.
	var origin := state.transform.origin
	var tangent := Vector3(origin.z, 0.0, -origin.x).normalized()
	var relative := state.linear_velocity - tangent * _rod.lane_speed()
	if _air_time >= contact_grace_time:
		_settled_time = 0.0
		_moving_time = 0.0
	elif relative.length() < settled_speed:
		_settled_time += step
		_moving_time = 0.0
	else:
		_moving_time += step
		if _moving_time >= moving_reset_time:
			_settled_time = 0.0

	var left := minf(_level.settled_limit - _settled_time, _level.progress_limit - _progress_time)
	if left <= 0.0:
		_fail(FailReason.STUCK)
	elif left <= warning_time:
		_warning = true
		stuck_warning.emit(left / warning_time)
	else:
		_end_warning()


func _reset_timers() -> void:
	_settled_time = 0.0
	_moving_time = 0.0
	_air_time = 0.0
	_progress_time = 0.0
	_end_warning()


func _end_warning() -> void:
	if not _warning:
		return
	_warning = false
	stuck_cleared.emit()


## Safeguard for physics errors: back to the last cleared layer, no penalty.
func _recover(state: PhysicsDirectBodyState3D) -> void:
	recoveries += 1
	push_warning("Ball returned to layer %d after a physics error" % next_layer)
	var y := RodSpec.DROP_HEIGHT if next_layer == 0 else _cleared_height(next_layer - 1)
	var angle := atan2(state.transform.origin.x, state.transform.origin.z)
	state.transform.origin = RodSpec.lane_position(angle, y - 0.05)
	state.linear_velocity = Vector3.ZERO
	state.angular_velocity = Vector3.ZERO
	_reset_timers()
	reset_physics_interpolation.call_deferred()


func _fail(reason: FailReason) -> void:
	_finish()
	run_failed.emit(reason)


func _finish() -> void:
	_running = false
	_end_warning()
	set_deferred("freeze", true)
