extends SceneTree
# People and dog as the player meets them. godot --path . --script res://tests/cast_look.gd -- <mode> [seconds]
const Plan = preload("res://scripts/encounters/encounter_plan.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := int(args[0]) if args.size() > 0 else 0
	var wait := float(args[1]) if args.size() > 1 else 4.0
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.host(true)
	var value := 0
	while Plan.new(value).mode != mode:
		value += 1
	main.get_node("NoiseSystem").begin(value)
	var player: CharacterBody3D = main.get_node("Players/1")
	player.set_physics_process(false)
	var camera: Camera3D = player.get_node("Camera")
	player.light_on = true
	player.get_node("Camera/Flashlight").visible = true
	if mode == 9:
		return
	player.position = Vector3(0, 0.02, 12.5)
	var stage: Node = main.get_node("NoiseSystem/Presentation")
	await create_timer(wait).timeout
	for i: int in 3:
		var who: Node3D = stage._dog if stage._dog.visible else stage._man
		var aim: Vector3 = who.global_position + Vector3.UP * (0.3 if stage._dog.visible else (0.35 if mode == 0 else 1.0))
		var away: float = 1.1 if stage._dog.visible else (1.5 if mode == 0 else 2.2)
		var from: Vector3 = aim + Vector3(0.3 if absf(aim.x) < 1 else -signf(aim.x) * 0.8, 0.0, 1).normalized() * away
		if mode == 4:
			# Behind the crates: look from the aisle, or the camera ends up in the wall.
			from = Vector3(0, 0, aim.z + 0.6)
		player.position = Vector3(from.x, 0.02, from.z)
		camera.position = Vector3.UP * 1.45
		camera.look_at(aim)
		player.pitch = camera.rotation.x
		await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/cast_%d_%d.png" % [mode, i])
	print("fps ", Engine.get_frames_per_second())
	quit()
