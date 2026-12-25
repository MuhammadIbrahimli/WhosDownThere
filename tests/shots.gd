extends SceneTree
# Renders review frames: godot --path . --script res://tests/shots.gd -- <prefix> [seed mode, "p" after it = light on, boxes and door 4 open] [only names]
const Plan = preload("res://scripts/encounters/encounter_plan.gd")
const VIEWS := {
	"camp": [Vector3(1.6, 5.7, 50.5), Vector3(1.2, 5.0, 42), false],
	"exit": [Vector3(3.0, 5.5, 47.4), Vector3(4.4, 4.5, 44.2), true],
	"gallery": [Vector3(4.3, 1.05, 43.3), Vector3(4.3, 0.75, 34), true],
	"filters": [Vector3(4.2, 1.62, 32.2), Vector3(5.6, 1.1, 26), true],
	"filters_b": [Vector3(5.6, 1.62, 24.9), Vector3(4.6, 1.1, 33), true],
	"entry": [Vector3(0.6, 1.62, 28.8), Vector3(-0.4, 1.9, 40), true],
	"stairs": [Vector3(0.4, 4.4, 38.4), Vector3(0, 5.0, 42), true],
	"corridor": [Vector3(0.4, 1.62, 27.4), Vector3(-0.1, 1.35, 14), true],
	"corridor_b": [Vector3(-0.2, 1.62, 15.4), Vector3(0.4, 1.4, 28), true],
	"first_aid": [Vector3(2.4, 1.62, 22.9), Vector3(4.6, 0.9, 19.4), true],
	"control": [Vector3(2.5, 1.62, 18.3), Vector3(5.6, 1.1, 14.6), true],
	"washroom": [Vector3(-2.4, 1.62, 20.4), Vector3(-5.8, 0.9, 22.6), true],
	"door4": [Vector3(0.9, 1.62, 27.2), Vector3(-1.9, 1.2, 25.9), true],
	"compartment": [Vector3(-3.0, 1.62, 27.0), Vector3(-6.6, 1.3, 25.4), true],
	"storage": [Vector3(0.8, 1.62, 13.4), Vector3(-1.2, 1.2, 5), true],
	"bunks": [Vector3(-1.2, 1.62, 4.2), Vector3(1.6, 0.9, -4), true],
	"rest": [Vector3(0.3, 1.45, -1.2), Vector3(0, 0.35, -3.7), true],
	"generator": [Vector3(3.3, 1.62, -6.9), Vector3(1.0, 0.8, -10), true],
	"west_a": [Vector3(-8.3, 1.62, 32.6), Vector3(-8.6, 1.3, 20), true],
	"west_b": [Vector3(-8.6, 1.62, 3.0), Vector3(-8.4, 1.3, 14), true],
	"class": [Vector3(-10.6, 1.62, 23.4), Vector3(-18.5, 1.1, 27.4), true],
	"class_b": [Vector3(-18.9, 1.62, 31.8), Vector3(-11.0, 1.0, 24), true],
	"dorm": [Vector3(-10.4, 1.62, 21.2), Vector3(-17, 1.0, 14), true],
	"dorm_b": [Vector3(-19.0, 1.62, 11.7), Vector3(-12, 1.0, 19), true],
	"gym": [Vector3(-10.5, 1.62, 9.8), Vector3(-18, 0.9, 4), true],
	"gym_b": [Vector3(-19.0, 1.62, 3.6), Vector3(-12, 1.0, 6), true],
	"pump": [Vector3(-7.0, 1.62, 5.2), Vector3(-5.2, 0.6, 1.8), true],
	"flight": [Vector3(-8.5, 1.62, 2.6), Vector3(-8.5, -1.6, -4), true],
	"low": [Vector3(-8.4, -1.78, -6.6), Vector3(-8.5, -2.4, -18), true],
	"hall": [Vector3(-10.3, -1.78, -8.0), Vector3(-17, -2.8, -14), true],
	"cloak": [Vector3(-6.6, -1.78, -11.4), Vector3(-3.0, -2.2, -16.4), true],
	"canteen": [Vector3(5.2, 1.62, 9.4), Vector3(11, 0.9, 7.6), true],
	"canteen_b": [Vector3(12.6, 1.62, 6.2), Vector3(5.6, 0.8, 11.6), true],
	"pantry": [Vector3(14.1, 1.62, 7.2), Vector3(18, 0.9, 7), true],
	"radio": [Vector3(7.7, 1.62, 14.8), Vector3(10.6, 1.0, 18.6), true],
	"radio_b": [Vector3(11.0, 1.62, 18.0), Vector3(7, 1.0, 15), true],
	"cross": [Vector3(-2.4, 1.62, 32.4), Vector3(-8, 1.2, 32.8), true],
	"board": [Vector3(1.6, 1.62, 32.9), Vector3(2.98, 1.6, 33.0), true],
	"film": [Vector3(-11.6, 1.62, 31.2), Vector3(-19.4, 1.4, 30.4), false],
	"locker": [Vector3(-11.7, 1.55, 2.4), Vector3(-10.1, 0.9, 2.0), true],
	"cupboard": [Vector3(-11.6, 1.6, 26.6), Vector3(-10.1, 1.0, 27.6), true],
	"bag": [Vector3(-10.9, 1.4, 15.7), Vector3(-11.6, 0.1, 16.9), true],
	"ration": [Vector3(14.2, 1.55, 6.8), Vector3(15.1, 0.1, 5.5), true],
	"buffet": [Vector3(11.6, 1.45, 6.4), Vector3(11.9, 0.4, 5.3), true],
	"signals": [Vector3(7.7, 1.5, 17.4), Vector3(8.1, 0.1, 18.55), true],
	"siren": [Vector3(9.8, 1.6, 16.0), Vector3(10.95, 0.8, 15.0), true],
	"desk": [Vector3(10.0, 1.6, 17.6), Vector3(10.1, 0.7, 18.6), true],
	"table17": [Vector3(-5.2, -1.8, -12.2), Vector3(-4.6, -2.7, -13.3), true],
	"hooks": [Vector3(-3.0, -1.8, -14.6), Vector3(-2.0, -2.2, -16.4), true],
	"bag6": [Vector3(-11.2, 1.6, 5.4), Vector3(-12.6, 1.5, 4.0), true],
	"plan": [Vector3(5.1, 1.62, 16.2), Vector3(6.38, 1.62, 16.2), true],
	"generator_b": [Vector3(0.0, 1.62, -7.2), Vector3(4.6, 1.1, -10.2), true],
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var prefix: String = args[0] if args.size() > 0 else "shot"
	var mode := int(args[1]) if args.size() > 1 else 0
	var only := args.slice(2)
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.call("host")
	var value := 0
	while Plan.new(value).mode != mode:
		value += 1
	main.get_node("NoiseSystem").begin(value)
	if args.size() > 1 and args[1].ends_with("p"):
		var things := main.get_node("Things")
		for id: String in things.BOXES:
			things.opened[id] = true
		things.fuses = 2
		things.power = true
		things.door_open = true
		var works := main.get_node("Works")
		works.belt_on = true
		works.drained = true
		works.frame = 3
		works.rack_on = true
		works.shut = 0
		works._share(true)
		things._share()
	if main.get_node("Works").shut:
		main.get_node("Works").shut = 0
		main.get_node("Works")._share(true)
	var player: CharacterBody3D = main.get_node("Players/1")
	player.set_physics_process(false)
	var camera: Camera3D = player.get_node("Camera")
	for view: String in VIEWS:
		if not only.is_empty() and view not in only:
			continue
		var data: Array = VIEWS[view]
		player.position = data[0] - Vector3.UP * 1.62
		camera.position = Vector3.UP * 1.62
		camera.look_at(data[1])
		player.get_node("Camera/Flashlight").visible = data[2]
		await create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/%s_%s.png" % [prefix, view])
	print("fps ", Engine.get_frames_per_second())
	quit(0)
