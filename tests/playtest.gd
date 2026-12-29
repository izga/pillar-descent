extends Node
## Plays every level automatically and checks the rules. Run from the project folder:
##   godot --headless --fixed-fps 60 res://tests/playtest.tscn

enum Bot { SOLVE, IDLE, SPIN, HAZARD, HUMAN }

## Runs per level and bot. "-- quick" after the scene makes it 6
## and skips the win rates.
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
## While hopping over spikes: where to come down, around the rod.
var _hop := NAN
var _hop_layer := -1
var _hop_done := false
## Upward speed at which he starts turning.
var _hop_at := 0.0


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
	await _turn_against_slopes()
	# Level 1 is still the test slope.
	main.loader._current = null
	main.level = null
	_test_levels()
	_test_shop()
	if "rules" in OS.get_cmdline_user_args():
		print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
		get_tree().quit(mini(failures, 1))
		return
	if "calibrate" in OS.get_cmdline_user_args():
		await _calibrate()
		get_tree().quit()
		return
	if "measure" in OS.get_cmdline_user_args():
		var picked := Array(OS.get_cmdline_user_args()).filter(func(arg: String) -> bool: return arg.is_valid_int())
		for id in range(1, main.loader.baked_count() + 1):
			if picked.is_empty() or str(id) in picked:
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
		if "quick" not in OS.get_cmdline_user_args():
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
	print("PLAY level %2d: layers %2d, target %3d%%, wins %3d%%, spikes %3d%%, %4.1f s, best chain %.1f, stars 1/2/3: %d/%d/%d" % [id, main.level.layers.size(), roundi(LevelMath.target_win(id) * 100.0),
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


## Turning the rod, either way and at any speed, never moves Plop up a slope.
func _turn_against_slopes() -> void:
	for tilt: float in [12.0, 18.0, -12.0, -18.0]:
		for spin: float in [-6.0, -3.0, -1.0, 1.0, 3.0, 6.0]:
			var layer := LayerData.new()
			layer.pieces.append(PieceData.make(PieceData.Type.SLOPE, 315.0, 90.0, tilt))
			var level := LevelData.new()
			level.id = 1
			level.layers.append(layer)
			main.loader._current = level
			main.level = null
			main.start_level(1)
			main.state = main.State.RUNNING
			var ball: Ball = main.ball
			var down := signf(tilt)
			ball.global_position = RodSpec.lane_position(deg_to_rad(-20.0 * down), 1.2)
			await get_tree().physics_frame
			ball.release()
			var time := 0.0
			var last := -INF
			var climbed := 0.0
			var slid := false
			while ball.next_layer == 0 and time < 5.0 and ball.is_running():
				if ball.is_sliding():
					slid = true
					main.rod.drag(spin * get_physics_process_delta_time() / deg_to_rad(main.rod.degrees_per_screen) * get_viewport().get_visible_rect().size.x)
					var at := rad_to_deg(wrapf(_ball_angle(), -PI, PI)) * down
					climbed = maxf(climbed, last - at)
					last = maxf(last, at)
				await get_tree().physics_frame
				time += get_physics_process_delta_time()
			_check(slid and climbed < 0.5 and ball.next_layer == 1 and ball.recoveries == 0, "slope %d, rod %.0f rad/s: climbed %.2f degrees, off after %.1f s" % [tilt, spin, climbed, time])


## Promises of the par sheet, for made and endless levels.
func _test_levels() -> void:
	var before := []
	var broken := PackedStringArray()
	var started := Time.get_ticks_msec()
	for id in range(1, 301):
		var level := LevelGenerator.make(id)
		var cards := level.layers.map(func(l: LayerData) -> int: return LevelMath.NAMES.find(l.card))
		if not LevelRules.check(level).is_empty():
			broken.append("%d breaks a level rule" % id)
		if id > 1:
			if absf(LevelMath.target_win(id) - LevelMath.target_win(id - 1)) < 0.015:
				broken.append("%d is as hard as the one before" % id)
			if id > 4 and LevelMath.lead(id) == LevelMath.lead(id - 1):
				broken.append("%d has the same lead as the one before" % id)
			if id > 4 and LevelMath.difference(cards, before) < 0.15:
				broken.append("%d is too similar to the one before (%.2f)" % [id, LevelMath.difference(cards, before)])
		if level.layers.size() < 10:
			broken.append("%d is too short" % id)
		if id >= 10:
			var off := absf(LevelMath.predicted_win(cards, LevelMath.heat(id)) - LevelMath.target_win(id))
			if off > 0.06:
				broken.append("%d misses its target by %.2f" % [id, off])
		before = cards
	print("300 levels made in %d ms" % (Time.get_ticks_msec() - started))
	_check(broken.is_empty(), "300 levels keep the promises: %s" % ", ".join(broken))


func _test_shop() -> void:
	SaveGame.coins = 100000
	for shelf in Shop.SHELVES:
		for item in Shop.items(shelf):
			if item.price > 0:
				_check(SaveGame.buy(shelf, item.id), "buy %s %s" % [shelf, item.id])
		_check(SaveGame.claim_full_shelf(shelf) and not SaveGame.claim_full_shelf(shelf), "full %s shelf pays once" % shelf)
	SaveGame.load_file()
	_check(Shop.next_goal().is_empty() and SaveGame.owns("trail", "fire"), "purchases survive a restart")
	var file := FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string('{"version": 2, "coins": 7, "hats": ["none", "duck"], "hat": "duck", "highest_level": 3}')
	file.close()
	SaveGame.load_file()
	_check(SaveGame.worn.hat == "duck" and SaveGame.owns("hat", "duck") and SaveGame.coins == 7, "a save from version 0.2.1 keeps its hats")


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
	_hop = NAN
	_hop_layer = -1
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
	elif bot != Bot.HAZARD and _caged(ball.next_layer):
		var way := _hop_way(ball, bot == Bot.HUMAN)
		var fastest := _thumb_speed if bot == Bot.HUMAN else 4.2
		turn = clampf(-way, -fastest * delta, fastest * delta)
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


## True if spikes block both ways, so only jelly helps.
func _caged(index: int) -> bool:
	return main.level.layers[index].card == "hop"


## Waits on the jelly, then turns the spikes past while Plop is in the air.
func _hop_way(ball: Ball, clumsy: bool) -> float:
	var pieces: Array = main.level.layers[ball.next_layer].pieces
	var from := _ball_angle()
	if _hop_layer != ball.next_layer:
		_hop_layer = ball.next_layer
		_hop = NAN
		_hop_done = false
		# A clumsy thumb jumps too early or too late, and not always fast enough.
		_hop_at = clampf(randfn(3.0, 1.8), -2.0, 4.5) if clumsy else 4.5
		if clumsy:
			_thumb_speed = randf_range(1.8, 4.2)
	if not is_nan(_hop):
		# Over the spikes: the hole is right ahead.
		if absf(angle_difference(from, _hop)) < deg_to_rad(6.0) or _hop_done:
			_hop_done = true
			return main.rod.angle_to_gap(ball.position, ball.next_layer)
		return angle_difference(from, _hop)
	var jelly: PieceData = pieces.filter(func(p: PieceData) -> bool: return p.type == PieceData.Type.BOUNCE)[0]
	var middle := deg_to_rad(jelly.start_degrees + jelly.width_degrees / 2.0)
	var way := angle_difference(from, middle)
	# Over the spikes that touch the jelly.
	var half_wall := 0.0
	var best := INF
	for piece: PieceData in pieces:
		if piece.type != PieceData.Type.HAZARD:
			continue
		var spike := deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0)
		var beyond := angle_difference(middle, spike)
		if absf(beyond) < absf(best):
			best = beyond
			half_wall = deg_to_rad(piece.width_degrees / 2.0)
	# Aim past the far end of the spikes, onto the ledge or straight into the hole.
	var aim := middle + best + signf(best) * (deg_to_rad(24.0) + half_wall)
	if absf(ball.linear_velocity.y - _hop_at + 0.5) < 0.5 and absf(way) < deg_to_rad(jelly.width_degrees / 2.0):
		_hop = aim + (randfn(0.0, deg_to_rad(9.0)) if clumsy else 0.0)
		return angle_difference(from, _hop)
	return way


## Measures the risk of every card at heat 0, 0.5 and 1. The costs go into
## LevelMath.COST. Levels here hold one card, with a rest in between.
func _calibrate() -> void:
	var only := OS.get_cmdline_user_args()
	for card: LevelMath.Card in LevelMath.Card.values():
		if only.size() > 1 and LevelMath.NAMES[card] not in only:
			continue
		for heat: float in [0.0, 0.5, 1.0]:
			var faced := 0
			var failed := 0
			var time := 0.0
			for run in 40:
				var rng := RandomNumberGenerator.new()
				rng.seed = run
				var cards := []
				for i in 8:
					cards.append_array([LevelMath.Card.TURN, card])
				main.loader._current = LevelGenerator.build(40, cards, heat, rng)
				main.level = null
				time += await _run(40, Bot.HUMAN, run)
				faced += mini(ball_layer(), 16) / 2 + ball_layer() % 2 if _result != "win" else 8
				if _result != "win" and main.level.layers[ball_layer()].card == LevelMath.NAMES[card]:
					failed += 1
			var p := float(failed) / maxi(faced, 1)
			print("CARD %-5s heat %.1f: faced %3d, failed %3d, cost %.1f" % [LevelMath.NAMES[card], heat, faced, failed, -100.0 * log(1.0 - minf(p, 0.99))])


func ball_layer() -> int:
	return mini(main.ball.next_layer, main.level.layers.size() - 1)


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
