extends SceneTree
# Menu pages at the current window size: godot --path . --script res://tests/menu_look.gd -- [WxH]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(1280, 720)
	if not args.is_empty():
		size = Vector2i(int(args[0].get_slice("x", 0)), int(args[0].get_slice("x", 1)))
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	DisplayServer.window_set_size(size)
	var menu: CanvasLayer = main.get_node("SessionMenu")
	menu.get_node("Panel").hide()
	menu.intro.open()
	await _shot("intro", 1.6)
	menu.intro.hide()
	menu.get_node("Panel").show()
	await _shot("main", 0.3)
	menu.open_settings()
	for page: String in menu.options.PAGES:
		menu.options.show_page(page)
		await _shot(page.to_lower(), 0.3)
	menu.options.close()
	main.host(true)
	await _shot("play", 0.6)
	main.call("_pause_input")
	await _shot("pause", 0.3)
	main.call("_play")
	var player: Node3D = main.get_node("Players/1")
	player.set_physics_process(false)
	player.position = Vector3(-1.2, 0.02, 25.3)
	player.get_node("Camera").rotation = Vector3(-0.1, PI / 2, 0)
	await _shot("note_hint", 0.5)
	main.get_node("Notes").show_note("NOTE_KNOCK")
	await _shot("note", 0.2)
	main.get_node("Notes").close()
	for id: String in ["Case", "radio", "meter", "journal", "wheel", "fuse_a", "badge"]:
		var item: Node = main.get_node(id)
		item.reserved = false
		item.carry(player)
		item.slot = main.get_node("Expedition").inventory(1).size()
	main.get_node("Backpack").toggle(main.get_node("Expedition"), 1)
	await _shot("bag", 0.8)
	main.get_node("Backpack").close()
	main.get_node("Summary").present({"items": {"LOOT_CASE": 450, "LOOT_RADIO": 850}, "total": 1300, "wake": "", "crew": 2, "power": true, "door": true}, true)
	await _shot("summary", 0.3)
	quit()


func _shot(id: String, wait: float) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/menu_%s.png" % id)
