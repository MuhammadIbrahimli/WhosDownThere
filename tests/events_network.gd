extends SceneTree

func _initialize() -> void:
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var host: bool = OS.get_cmdline_user_args().has("host")
	var role: String = "host" if host else "client"
	var players: Node3D = main.get_node("Players")
	var buttons: VBoxContainer = main.get_node("SessionMenu/Panel/Content/Actions")
	if host:
		buttons.get_node("Host").pressed.emit()
	else:
		buttons.get_node("Join").pressed.emit()
	for i: int in 900:
		if players.get_child_count() == 2:
			break
		await physics_frame
	if players.get_child_count() != 2:
		print("FAIL: players ", players.get_child_count())
		quit(1)
		return
	await process_frame
	TranslationServer.set_locale("ru" if host else "en")
	var noise := main.get_node("NoiseSystem")
	var events: Node = noise.events
	var caption: Label = noise.get_node("Presentation/Captions/Text")
	var valid := true
	if host:
		var seed_value := 0
		noise.begin(seed_value)
		events.plan.pending.assign([1, 2])
		await create_timer(0.7).timeout
	for mask: int in [1, 3]:
		if host:
			noise.elapsed += 125.0
			for player: CharacterBody3D in players.get_children():
				player.position = Vector3(0.0 if player.name == "1" else -0.7, 0, 27 if mask == 1 else 20.6)
		main.call("_play")
		root.get_camera_3d().rotation.x = -0.31 if mask == 3 else 0.0
		var limit := Time.get_ticks_msec() + 4000
		while events.occurred != mask and Time.get_ticks_msec() < limit:
			await physics_frame
		await create_timer(1.35).timeout
		var key := "EVENT_SLAM" if mask == 1 else "EVENT_CUP"
		print(role, " mask ", events.occurred, " caption ", caption.tr(caption.text), " seed ", noise.round_seed)
		valid = valid and events.occurred == mask and caption.text == key and caption.tr(key) != key
		valid = valid and is_zero_approx(events.props.hinge.rotation.y)
		if mask == 3:
			valid = valid and events.props.mug.position.is_equal_approx(events.props.FLOOR)
		if OS.get_cmdline_user_args().has("screens"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/event_%s_%d.png" % [role, mask])
		if host:
			await create_timer(0.55).timeout
	if host:
		main._next_round.rpc()
	await create_timer(1.25).timeout
	valid = valid and events.occurred == 0 and events.props.mug.position.is_equal_approx(events.props.TOP)
	if host:
		await create_timer(0.6).timeout
	main.call("_leave")
	await create_timer(0.35).timeout
	print(role, " events and reset ", valid)
	quit(0 if valid else 1)
