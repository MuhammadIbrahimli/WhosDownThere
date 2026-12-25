extends SceneTree
# All finds side by side: godot --path . --script res://tests/loot_look.gd


func _initialize() -> void:
	root.size = Vector2i(1500, 620)
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	root.size = Vector2i(1500, 620)
	var i := 0
	for id: String in ["belt", "tag", "photo", "mask", "camera", "thermos", "tin"] if OS.get_cmdline_user_args().has("new") else ["case", "radio", "meter", "film", "recorder", "battery"]:
		var item := (load("res://scenes/items/case.tscn") as PackedScene).instantiate()
		item.definition = load("res://data/items/%s.tres" % id)
		item.position = Vector3((i - 2.8) * 0.42, 0.08, 0)
		world.add_child(item)
		item.set_physics_process(false)
		i += 1
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(6, 6)
	ground.material_override = load("res://scripts/rooms/room_kit.gd").ground(0.0)
	world.add_child(ground)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.5, 1.6, 1.4)
	lamp.light_energy = 4
	lamp.shadow_enabled = true
	world.add_child(lamp)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.1, 1.5)
	camera.fov = 55
	world.add_child(camera)
	camera.look_at(Vector3(0, 0.05, 0))
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/loot.png")
	quit()
