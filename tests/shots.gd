extends Node
## Takes pictures of the game while a bot plays. For checking the look:
##   godot --path . res://tests/shots.tscn -- <level> <seconds> <every> [win|fail|stuck|home|hats|levels|settings|pause] [hat]

var main: Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var id := int(args[0]) if args.size() > 0 else 1
	var seconds := float(args[1]) if args.size() > 1 else 6.0
	var every := float(args[2]) if args.size() > 2 else 1.0
	var mode := args[3] if args.size() > 3 else "win"
	SaveGame.path = "user://shots_save.json"
	SaveGame.highest_level = id
	SaveGame.coins = 260
	SaveGame.owned.hat = ["none", "party", "cherry"]
	SaveGame.worn.hat = args[4] if args.size() > 4 else "none"
	for i in range(1, id):
		SaveGame.stars[str(i)] = 1 + i % 3
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	match mode:
		"hats": main.hud._open_wardrobe()
		"levels": main.hud._open_levels()
		"settings": main.hud._open_settings()
		"home": pass
		_: main._leave_home()
	if mode == "hats":
		for shelf in Shop.SHELVES:
			main.hud._show_shelf(shelf)
			for i in Shop.items(shelf).size():
				main.hud._item_index = i
				main.hud._show_item()
				await get_tree().create_timer(0.5).timeout
				await _shot("%s_%02d" % [shelf, i])
		get_tree().quit()
		return
	var time := 0.0
	var next := 0.0
	var number := 0
	while time < seconds:
		await get_tree().physics_frame
		var delta := get_physics_process_delta_time()
		time += delta
		if main.state == main.State.RUNNING and mode in ["win", "fail", "pause"]:
			_steer(delta, mode == "fail")
		if mode == "pause" and time > 2.0 and not get_tree().paused:
			main.hud._open_pause()
		if time >= next:
			next += every
			_shot("%s_%02d" % [mode, number])
			number += 1
	get_tree().quit()


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	print("draw calls %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % shot_name)


func _steer(delta: float, to_hazard: bool) -> void:
	var ball: Ball = main.ball
	var rod: Rod = main.rod
	var index := ball.next_layer
	if index >= main.level.layers.size():
		return
	var turn := rod.angle_to_gap(ball.position, index)
	if to_hazard:
		for piece: PieceData in main.level.layers[index].pieces:
			if piece.type == PieceData.Type.HAZARD:
				turn = angle_difference(atan2(ball.position.x, ball.position.z) - rod.angle, deg_to_rad(piece.start_degrees + piece.width_degrees / 2.0))
	turn = clampf(-turn, -2.6 * delta, 2.6 * delta)
	rod.drag(turn / deg_to_rad(rod.degrees_per_screen) * get_viewport().get_visible_rect().size.x)
