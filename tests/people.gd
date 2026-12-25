extends SceneTree
# Contact sheet of a character's clips: -- <name> [close]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var who: String = args[0]
	var close := args.has("close")
	root.size = Vector2i(1800, 1100)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	await process_frame
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.22, 0.24, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.45
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.6, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	var packed: PackedScene = load("res://assets/characters/%s.glb" % who)
	if close:
		cam.fov = 30
		for i: int in 3:
			var p: Node3D = packed.instantiate()
			world.add_child(p)
			p.position.x = i * 0.62
			p.rotation.y = [0.0, 0.8, 1.57][i]
			var anim: AnimationPlayer = p.find_children("*", "AnimationPlayer", true, false)[0]
			anim.play("idle" if anim.has_animation("idle") else anim.get_animation_list()[0])
		cam.position = Vector3(0.6, 1.62 if who != "dog" else 0.75, 2.0)
		if who == "dog":
			for p: Node in world.get_children():
				if p is Node3D and p.find_child("Coat", true, false):
					p.find_child("Coat", true, false).material_override = load("res://scripts/characters/dog_body.gd").coat()
					p.find_child("Jaw", true, false).material_override = load("res://scripts/characters/dog_body.gd").coat()
					p.find_child("Lids", true, false).hide()
			for i: int in 3:
				var a: AnimationPlayer = world.get_child(3 + i).find_children("*", "AnimationPlayer", true, false)[0]
				a.play(["idle", "lie_alert", "lay"][i])
		cam.look_at(Vector3(0.62, 1.5 if who != "dog" else 0.35, 0))
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var probe: Node3D = packed.instantiate()
		var ap: AnimationPlayer = probe.find_children("*", "AnimationPlayer", true, false)[0]
		var clips := ap.get_animation_list()
		var step := 2.15 if who != "dog" else 1.0
		probe.free()
		cam.size = (step) * clips.size()
		cam.position = Vector3(8.5 if step > 2 else 4.5, 0.95 * step / 2.15 - (clips.size() - 1) * step * 0.5, 0) + Vector3(0, 0, 20)
		for r: int in clips.size():
			for c: int in 9:
				var p: Node3D = packed.instantiate()
				world.add_child(p)
				p.position = Vector3(c * (2.2 if step > 2 else 1.2), -r * step, 0)
				p.rotation.y = 0.9 if step > 2 else 1.25
				if step < 2:
					p.find_child("Coat", true, false).material_override = load("res://scripts/characters/dog_body.gd").coat()
					p.find_child("Jaw", true, false).material_override = load("res://scripts/characters/dog_body.gd").coat()
				var anim: AnimationPlayer = p.find_children("*", "AnimationPlayer", true, false)[0]
				anim.play(clips[r])
				anim.seek(anim.get_animation(clips[r]).length * c / 8.0, true)
				anim.speed_scale = 0
			var floor_line := MeshInstance3D.new()
			floor_line.mesh = BoxMesh.new()
			floor_line.mesh.size = Vector3(22, 0.01, 0.01)
			floor_line.position = Vector3(8.5, -r * step, 1)
			world.add_child(floor_line)
			var t := Label3D.new()
			t.text = "%s %.1fs" % [clips[r], packed.instantiate().find_children("*", "AnimationPlayer", true, false)[0].get_animation(clips[r]).length]
			t.pixel_size = 0.009
			t.position = Vector3(-1.6, -r * step + 1.2, 1)
			world.add_child(t)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/people_%s%s.png" % [who, "_close" if close else ""])
	quit()
