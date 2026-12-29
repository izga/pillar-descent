extends Node
## Renders the app icon from the real character:
##   godot --path . res://tests/icon.tscn


func _ready() -> void:
	SaveGame.worn.hat = "cherry"
	var view := SubViewport.new()
	view.size = Vector2i(1024, 1024)
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, 25, 0)
	light.light_energy = 0.9
	view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("e8e4ff")
	world.environment.ambient_light_energy = 0.4
	view.add_child(world)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0.13, 3.0)
	camera.fov = 24.0
	view.add_child(camera)
	var ball: Ball = load("res://scenes/ball/ball.tscn").instantiate()
	view.add_child(ball)
	ball.plop.end(Plop.Mood.FALLING)
	await get_tree().create_timer(0.6).timeout
	ball.plop._blink = 5.0
	# Hands up, mid-fall.
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		ball.plop._limbs[i].position = Vector3(s * 0.39, 0.2, 0.1) if i < 2 else Vector3(s * 0.17, -0.31, 0.12)
	ball.plop.set_process(false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("/tmp/plop.png")
	get_tree().quit()
