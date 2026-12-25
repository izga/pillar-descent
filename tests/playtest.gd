extends Node
## Plays every level automatically and checks the rules. Run from the project folder:
##   godot --headless --fixed-fps 60 res://tests/playtest.tscn

enum Bot { SOLVE, IDLE, SPIN, HAZARD }

const RUNS := 30
const TIMEOUT := 120.0

var main: Node3D
var failures := 0
var _result := ""
var _wait := 0.0
var _spin := 1.0
var _thumb_speed := 2.5


func _ready() -> void:
	# Never touch the player's real save.
	SaveGame.path = "user://playtest_save.json"
	SaveGame.best_scores = {}
	SaveGame.highest_level = 1
	SaveGame.coins = 0
	_test_score()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.ball.base_reached.connect(func() -> void: _result = "win")
	main.ball.run_failed.connect(func(reason: Ball.FailReason) -> void:
		_result = "hazard" if reason == Ball.FailReason.HAZARD else "stuck")

	var id := 1
	while main.loader.has_level(id):
		var level: LevelData = main.loader.load_level(id)
		_check(LevelRules.check(level).is_empty(), "level %d follows the level rules" % id)
		var has_hazard := level.layers.any(func(layer: LayerData) -> bool:
			return layer.pieces.any(func(p: PieceData) -> bool: return p.type == PieceData.Type.HAZARD))
		await _roll_off_slopes(id)
		for run in RUNS:
			await _play(id, Bot.SOLVE, run, ["win"])
		await _play(id, Bot.IDLE, 0, ["stuck"])
		if has_hazard:
			await _play(id, Bot.HAZARD, 0, ["hazard"])
		for run in RUNS:
			await _play(id, Bot.SPIN, run, ["win", "stuck", "hazard"])
		id += 1

	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(mini(failures, 1))


## The worked example from section 8 of the design document.
func _test_score() -> void:
	var score := RunScore.new()
	for i in 10:
		score.add_layer(i < 3)
	for i in 12:
		score.add_coin()
	score.add_completion()
	_check(score.total == 290, "score example gives 290")


## With the rod still, a ball dropped anywhere on a slope must roll off it.
func _roll_off_slopes(id: int) -> void:
	var layers: Array[LayerData] = main.loader.load_level(id).layers
	for index in layers.size():
		for piece in layers[index].pieces:
			if piece.type != PieceData.Type.SLOPE:
				continue
			for part: float in [0.2, 0.5, 0.8]:
				main.start_level(id)
				main.state = main.State.RUNNING
				await get_tree().physics_frame
				var ball: Ball = main.ball
				var offset := deg_to_rad(piece.width_degrees) * part
				var y := RodSpec.layer_y(index) + piece.surface_height(offset) + 0.5
				ball.global_position = RodSpec.lane_position(deg_to_rad(piece.start_degrees) + offset, y)
				ball.next_layer = index
				main.rod.set_active_layer(index)
				await get_tree().physics_frame
				ball.release()
				var time := 0.0
				while ball.next_layer == index and time < 4.0:
					await get_tree().physics_frame
					time += get_physics_process_delta_time()
				_check(ball.next_layer > index, "level %d layer %d: ball rolls off the slope from %d%% (%.1f s)" % [
					id, index + 1, int(part * 100.0), time])


func _play(id: int, bot: Bot, random_seed: int, expected: Array) -> void:
	seed(random_seed)
	_result = ""
	_wait = 0.0
	_thumb_speed = randf_range(0.8, 3.0)
	main.start_level(id)
	var time := 0.0
	var centred := true
	while _result == "" and time < TIMEOUT:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		time += delta
		_steer(bot, delta)
		centred = centred and _rod_is_centred() and _ball_is_centred()
	var ok: bool = _result in expected and main.ball.recoveries == 0
	_check(centred, "level %d %s #%d: camera keeps the rod centred and the ball in view" % [id, Bot.keys()[bot], random_seed])
	_check(ok, "level %d %s #%d: %s after %.1f s, layer %d, score %d, recoveries %d" % [
		id, Bot.keys()[bot], random_seed, _result, time, main.ball.next_layer, main.score.total, main.ball.recoveries])


func _rod_is_centred() -> bool:
	var axis := Vector3(0.0, main.ball.position.y, 0.0)
	var point: Vector2 = main.camera.unproject_position(axis)
	return absf(point.x / get_viewport().get_visible_rect().size.x - 0.5) < 0.001


## The ball must stay near the middle across, and in the upper half.
func _ball_is_centred() -> bool:
	var ball: Ball = main.ball
	var point: Vector2 = main.camera.unproject_position(ball.get_global_transform_interpolated().origin)
	var place := point / get_viewport().get_visible_rect().size
	return absf(place.x - 0.5) < 0.2 and place.y > 0.15 and place.y < 0.55


func _steer(bot: Bot, delta: float) -> void:
	var rod: Rod = main.rod
	var ball: Ball = main.ball
	if bot == Bot.IDLE or ball.next_layer >= main.level.layers.size():
		return
	var turn := 0.0
	if bot == Bot.SPIN:
		_wait -= delta
		if _wait <= 0.0:
			_wait = randf_range(0.1, 1.2)
			_spin = randf_range(-6.0, 6.0)
		turn = _spin * delta
	else:
		var ball_angle := atan2(ball.position.x, ball.position.z)
		var target := _nearest(main.level.layers[ball.next_layer], ball_angle - rod.angle, bot == Bot.HAZARD)
		if is_nan(target):
			target = _nearest(main.level.layers[ball.next_layer], ball_angle - rod.angle, false)
		turn = clampf(ball_angle - rod.angle - target, -_thumb_speed * delta, _thumb_speed * delta)
	rod.drag(turn / deg_to_rad(rod.degrees_per_screen) * rod.get_viewport().get_visible_rect().size.x)


## Unwrapped angle of the closest gap centre, or hazard centre. NAN if there is none.
func _nearest(layer: LayerData, from: float, hazard: bool) -> float:
	var pieces := layer.pieces.duplicate()
	pieces.sort_custom(func(a: PieceData, b: PieceData) -> bool: return a.start_degrees < b.start_degrees)
	var best := NAN
	for i in pieces.size():
		var piece: PieceData = pieces[i]
		var center := piece.start_degrees + piece.width_degrees / 2.0
		if not hazard:
			var end := piece.start_degrees + piece.width_degrees
			var next: float = pieces[(i + 1) % pieces.size()].start_degrees + (360.0 if i == pieces.size() - 1 else 0.0)
			if next - end < 1.0:
				continue
			center = (end + next) / 2.0
		elif piece.type != PieceData.Type.HAZARD:
			continue
		var candidate := from + angle_difference(from, deg_to_rad(center))
		if is_nan(best) or absf(candidate - from) < absf(best - from):
			best = candidate
	return best


func _check(ok: bool, message: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", message])
	if not ok:
		failures += 1
