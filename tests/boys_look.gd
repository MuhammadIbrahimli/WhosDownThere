extends SceneTree
# Four classmates: heads and whole figures at rest -> .godot/boys.png, .godot/boys_head.png, .godot/man.png


func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.32, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.45
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.6, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var boys: Array[Node3D] = []
	for i: int in 8:
		var boy: Node3D = load("res://scripts/player/schoolboy.gd").new()
		world.add_child(boy)
		boy.setup(i % 4, false)
		if i < 4:
			boy.play(["idle", "warm", "straps", "idle"][i])
			boy.get("_torch").hide()
		boy.position = Vector3((i - 3.5) * 0.52, 0, 0)
		boy.rotation.y = 0.15 if i < 4 else 1.2
		boys.append(boy)
		if i > 3:
			boy.animate(0.016, false, 0.0, true)
	for data: Array in [["boys", 2.2, 0.95], ["boys_head", 0.75, 1.53]]:
		cam.size = data[1]
		cam.position = Vector3(0, data[2], 10)
		if data[0] == "boys_head":
			for i: int in 8:
				boys[i].position.x = (i % 4 - 1.5) * 0.31 if i < 4 else 50.0
				boys[i].rotation.y = 0.35
		for i: int in 40:
			for boy: Node3D in boys.slice(4):
				boy.animate(0.016, false, 0.0, true)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/%s.png" % data[0])
	quit()
