extends SceneTree
# A friend with a torch, own body and stride, seen through the player's eyes.


func _initialize() -> void:
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.host(true)
	main.get_node("Spawner").spawn([7, 1])
	main.get_node("Spawner").spawn([8, 3])
	await process_frame
	var me: CharacterBody3D = main.get_node("Players/1")
	var pal: CharacterBody3D = main.get_node("Players/7")
	var pal2: CharacterBody3D = main.get_node("Players/8")
	for p: CharacterBody3D in [me, pal, pal2]:
		p.set_physics_process(false)
		p.light_on = true
		p.get_node("Camera/Flashlight").visible = true
	var camera: Camera3D = me.get_node("Camera")
	me.position = Vector3(0.2, 0.02, 32.5)
	pal.position = Vector3(-0.55, 0.02, 30.6)
	pal2.position = Vector3(0.9, 0.02, 30.0)
	pal.get_node("Model").rotation.y = 0.5
	pal.get_node("Camera").rotation.y = 0.5
	pal2.get_node("Model").rotation.y = 2.9
	pal2.get_node("Camera").rotation.y = 2.9
	camera.rotation = Vector3(-0.12, 0.05, 0)
	await _shot("friends", 1.2)
	camera.rotation = Vector3(-1.05, 0, 0)
	await _shot("own_down", 1.0)
	camera.rotation = Vector3(0.02, 0, 0)
	await _shot("own_level", 0.8)
	for i: int in 50:
		pal.position += Vector3(-sin(0.5), 0, -cos(0.5)) * 2.2 / 60.0
		me.position.z -= 2.2 / 60.0
		camera.rotation = Vector3(-0.35, 0, 0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/friend_walk.png")
	print("fps ", Engine.get_frames_per_second())
	quit()


func _shot(id: String, wait: float) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/friend_%s.png" % id)
