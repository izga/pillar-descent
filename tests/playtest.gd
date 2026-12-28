extends Node
## Plays every level automatically and checks the rules. Run from the project folder:
##   godot --headless --fixed-fps 60 res://tests/playtest.tscn

enum Bot { SOLVE, IDLE, SPIN, HAZARD, HUMAN }

## Runs per level and bot. "-- quick" after the scene makes it 6.
var runs := 20
const TIMEOUT := 120.0

var main: Node3D
var failures := 0
var _result := ""
var _wait := 0.0
var _spin := 1.0
var _thumb_speed := 2.5
var _centred := true
var _seen_layer := -1
var _aim_error := 0.0
var _hasty := 0.0


func _ready() -> void:
	if "quick" in OS.get_cmdline_user_args():
		runs = 6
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

	# Lines and sounds do not matter here.
	SaveGame.settings.sound = false
	SaveGame.settings.music = false
	Sound.refresh_music()
	if "measure" in OS.get_cmdline_user_args():
		for id in range(1, main.loader.baked_count() + 1):
			await _measure(id)
		get_tree().quit()
		return
	for id in range(1, main.loader.baked_count() + 1):
		var level: LevelData = main.loader.load_level(id)
		_check(LevelRules.check(level).is_empty(), "level %d follows the level rules" % id)
		var has_hazard := level.layers.any(func(layer: LayerData) -> bool:
			return layer.pieces.any(func(p: PieceData) -> bool: return p.type == PieceData.Type.HAZARD))
		await _roll_off_slopes(id)
		for run in runs:
			await _play(id, Bot.SOLVE, run, ["win"])
		await _play(id, Bot.IDLE, 0, ["stuck"])
		if has_hazard:
			# Easy levels fall past the spikes quickly, so aim more than once.
			var hits := 0
			for run in 8:
				await _run(id, Bot.HAZARD, run)
				hits += int(_result == "hazard")
			_check(hits > 0, "level %d HAZARD: spikes ended %d of 8 runs" % [id, hits])
		for run in runs:
			await _play(id, Bot.SPIN, run, ["win", "stuck", "hazard"])
		await _measure(id)
	for id: int in [31, 50, 100, 500]:
		_check(LevelRules.check(main.loader.load_level(id)).is_empty(), "made level %d follows the level rules" % id)
		await _play(id, Bot.SOLVE, 0, ["win"])

	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path))
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	get_tree().quit(mini(failures, 1))


## A clumsy player: sees the next layer late, aims a little off and sometimes
## overshoots. Shows how hard a level feels, so it reports and never fails.
func _measure(id: int) -> void:
	var wins := 0
	var length := 0.0
	var stars := [0, 0, 0, 0]
	var flow := 0
	var hazards := 0
	for run in runs * 2:
		var time := await _run(id, Bot.HUMAN, 1000 + run)
		flow += main.score.best_flow
		hazards += int(_result == "hazard")
		if _result == "win":
			wins += 1
			length += time
			stars[main.score.stars(main.level)] += 1
	var tries := runs * 2
	print("PLAY level %2d: layers %2d, wins %3d%%, spikes %3d%%, %4.1f s, best chain %.1f, stars 1/2/3: %d/%d/%d" % [id, main.level.layers.size(),
		wins * 100 / tries, hazards * 100 / tries, length / maxi(wins, 1), float(flow) / tries, stars[1], stars[2], stars[3]])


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
	var time := await _run(id, bot, random_seed)
	var ok: bool = _result in expected and main.ball.recoveries == 0
	_check(_centred, "level %d %s #%d: camera keeps the rod centred and the ball in view" % [id, Bot.keys()[bot], random_seed])
	_check(ok, "level %d %s #%d: %s after %.1f s, layer %d, score %d, recoveries %d" % [
		id, Bot.keys()[bot], random_seed, _result, time, main.ball.next_layer, main.score.total, main.ball.recoveries])


func _run(id: int, bot: Bot, random_seed: int) -> float:
	seed(random_seed)
	_result = ""
	_wait = 0.0
	_seen_layer = -1
	_thumb_speed = randf_range(0.8, 3.0)
	main.start_level(id)
	var time := 0.0
	_centred = true
	while _result == "" and time < TIMEOUT:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		time += delta
		_steer(bot, delta)
		if _result == "":
			_centred = _centred and _rod_is_centred() and _ball_is_centred()
	return time


func _rod_is_centred() -> bool:
	var axis := Vector3(0.0, main.ball.position.y, 0.0)
	var point: Vector2 = main.camera.unproject_position(axis)
	return absf(point.x / get_viewport().get_visible_rect().size.x - 0.5) < 0.001


## The ball must stay near the middle across, and in the upper half.
func _ball_is_centred() -> bool:
	var ball: Ball = main.ball
	var point: Vector2 = main.camera.unproject_position(ball.get_global_transform_interpolated().origin)
	var place := point / get_viewport().get_visible_rect().size
	return absf(place.x - 0.5) < 0.22 and place.y > 0.15 and place.y < 0.55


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
	elif bot == Bot.HUMAN:
		if _seen_layer != ball.next_layer:
			_seen_layer = ball.next_layer
			_wait = randf_range(0.12, 0.38)
			_aim_error = randfn(0.0, deg_to_rad(13.0))
			_thumb_speed = randf_range(1.8, 4.2)
			# One time in five he turns the obvious way before he sees the spikes.
			_hasty = randf_range(0.25, 0.6) if randf() < 0.2 else 0.0
		_wait -= delta
		if _wait > 0.0:
			return
		_hasty -= delta
		var off := (_way_out(ball.next_layer) if _hasty <= 0.0 else rod.angle_to_gap(ball.position, ball.next_layer)) + _aim_error
		# A second look after settling on the wrong spot.
		if absf(off) < 0.06:
			_aim_error *= 0.98
		turn = clampf(-off * 0.25, -_thumb_speed * delta, _thumb_speed * delta)
	else:
		var way := _way_to_hazard(ball.next_layer) if bot == Bot.HAZARD else _way_out(ball.next_layer)
		turn = clampf(-way, -_thumb_speed * delta, _thumb_speed * delta)
	rod.drag(turn / deg_to_rad(rod.degrees_per_screen) * rod.get_viewport().get_visible_rect().size.x)


## Radians from the ball to the closest gap that can be reached without spikes.
func _way_out(index: int) -> float:
	var from := _ball_angle()
	var spikes: Array[float] = []
	for piece: PieceData in main.level.layers[index].pieces:
		if piece.type == PieceData.Type.HAZARD:
			spikes.append(deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0))
	var best := INF
	var fallback := INF
	for center: float in main.rod.gap_centers(index):
		var near := angle_difference(from, center)
		for way: float in [near, near - TAU if near > 0.0 else near + TAU]:
			if absf(way) < absf(fallback):
				fallback = way
			var blocked := spikes.any(func(spike: float) -> bool:
				var ahead := fposmod((spike - from) * signf(way), TAU)
				return ahead < absf(way))
			if not blocked and absf(way) < absf(best):
				best = way
	return best if best != INF else fallback


func _way_to_hazard(index: int) -> float:
	for piece: PieceData in main.level.layers[index].pieces:
		if piece.type == PieceData.Type.HAZARD:
			return angle_difference(_ball_angle(), deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0))
	return _way_out(index)


func _ball_angle() -> float:
	return atan2(main.ball.position.x, main.ball.position.z) - main.rod.angle


func _check(ok: bool, message: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", message])
	if not ok:
		failures += 1
