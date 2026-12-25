extends SceneTree
# Contact sheet of imported props with their real sizes.
func _initialize() -> void:
	root.size = Vector2i(1600, 1300)
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	var names := DirAccess.get_directories_at("res://assets/models")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.3, 0.32, 0.35)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 7.6
	cam.position = Vector3(4.2, -3.3, 20)
	world.add_child(cam)
	var i := 0
	for n: String in names:
		var file := ""
		for f: String in DirAccess.get_files_at("res://assets/models/" + n):
			if f.ends_with(".gltf") or f.ends_with(".glb"): file = f
		if file.is_empty(): continue
		var scene: Node3D = load("res://assets/models/%s/%s" % [n, file]).instantiate()
		world.add_child(scene)
		var box := AABB()
		var first := true
		var parts := PackedStringArray()
		for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var b := m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
			parts.append("%s %s@%s" % [m.name, b.size.snapped(Vector3.ONE * 0.01), b.get_center().snapped(Vector3.ONE * 0.01)])
		print(n, " size", box.size.snapped(Vector3.ONE * 0.01), " min", box.position.snapped(Vector3.ONE * 0.01), " | ", ("; ".join(parts) if parts.size() < 14 else str(parts.size()) + ": " + "; ".join(parts.slice(0, 14))))
		var s := 0.72 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		var pivot := Node3D.new()
		world.add_child(pivot)
		scene.reparent(pivot)
		scene.position -= box.get_center()
		pivot.scale = Vector3.ONE * s
		pivot.rotation = Vector3(0.45, 0.6, 0)
		pivot.position = Vector3(i % 10, -(i / 10) * 1.12, 0)
		var t := Label3D.new()
		t.text = n
		t.pixel_size = 0.0028
		t.position = Vector3(i % 10, -(i / 10) * 1.12 - 0.5, 1)
		world.add_child(t)
		i += 1
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/catalog.png")
	quit()
