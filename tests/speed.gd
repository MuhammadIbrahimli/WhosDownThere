extends SceneTree
# Frame rate by quality preset without v-sync: godot --path . --script res://tests/speed.gd -- [power]
const VIEWS := {"yard": [Vector3(1.6, 4.05, 50.5), Vector3(0, 5.2, 42)], "corridor": [Vector3(0.4, 0.02, 27.4), Vector3(0, 1.3, 14)], "storage": [Vector3(0.8, 0.02, 13.4), Vector3(-1.2, 1.2, 5)], "gallery": [Vector3(-8.3, 0.02, 32.6), Vector3(-8.6, 1.3, 12)], "class": [Vector3(-10.6, 0.02, 23.4), Vector3(-18.5, 1.1, 27.4)], "canteen": [Vector3(5.2, 0.02, 9.4), Vector3(11, 0.9, 7.6)], "hall": [Vector3(-10.9, -3.38, -8.6), Vector3(-17, -2.8, -14)], "bunks": [Vector3(1.8, 0.02, 4.2), Vector3(-0.6, 0.9, -4)]}


func _initialize() -> void:
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.host(true)
	var settings := root.get_node("Settings")
	var player: CharacterBody3D = main.get_node("Players/1")
	player.set_physics_process(false)
	player.light_on = true
	player.get_node("Camera/Flashlight").visible = true
	settings.vsync = false
	print("window ", root.size)
	if OS.get_cmdline_user_args().has("power"):
		main.get_node("Things")._state({}, 2, true, false, false)
		main.get_node("Depth").set_drained(true, true)
	for quality: int in 3:
		settings.quality = quality
		settings.apply()
		for view: String in VIEWS:
			player.position = VIEWS[view][0]
			player.get_node("Camera").look_at(VIEWS[view][1])
			await create_timer(0.5).timeout
			var from := Time.get_ticks_usec()
			for i: int in 70:
				await process_frame
			print("quality %d %s: %d fps" % [quality, view, roundi(70e6 / (Time.get_ticks_usec() - from))])
	quit()
