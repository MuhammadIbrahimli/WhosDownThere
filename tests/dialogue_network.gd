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
	var talk: Node = noise.talk
	var local: CharacterBody3D = players.get_node(str(root.multiplayer.get_unique_id()))
	if host:
		var seed_value := 0
		var plan := preload("res://scripts/encounters/encounter_plan.gd")
		while plan.new(seed_value).mode != plan.Mode.SIT:
			seed_value += 1
		noise.begin(seed_value)
		for player: CharacterBody3D in players.get_children():
			player.position = Vector3(0.5 if player == local else -0.35, 0, -2.1)
	await create_timer(1.0).timeout
	main.call("_play")
	var camera: Camera3D = local.get_node("Camera")
	camera.look_at(talk.face())
	await create_timer(0.4).timeout
	if not host:
		local._request_action.rpc_id(1, "interact")
	var valid := true
	# The client leads the talk to the bread; the host only listens and may not answer for him.
	var heard: Array[String] = []
	var limit := Time.get_ticks_msec() + 24000
	while talk.line != "TALK_BYE" and Time.get_ticks_msec() < limit:
		await create_timer(0.35).timeout
		main.call("_play")
		if talk.line.is_empty() or (not heard.is_empty() and heard.back() == talk.line):
			continue
		heard.append(talk.line)
		valid = valid and talk.tr(talk.line) != talk.line
		if OS.get_cmdline_user_args().has("screens"):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/%s_%s.png" % [role, talk.line])
		if host:
			talk.answer(1, talk.turn, 0)
		elif not talk.options().is_empty():
			var choices: Array = talk.options()
			var choice := maxi(choices.find("ASK_FOOD"), 0)
			if heard.has("TALK_TRADED"):
				choice = choices.find("ASK_BYE")
			var input := InputEventAction.new()
			input.action = "reply_%d" % (choice + 1)
			input.pressed = true
			main.call("_unhandled_input", input)
	print(role, " ", heard)
	valid = valid and heard.front() == "TALK_HELLO" and heard.has("TALK_TRADED") and heard.back() == "TALK_BYE"
	valid = valid and main.get_node("battery").holder_id == players.get_child(1).peer_id
	print(role, " bread ", valid)
	# Light comes on for both; the client puts the battery down from his backpack.
	var things := main.get_node("Things")
	await create_timer(0.5).timeout
	if host:
		things.fuses = 2
		things.power = true
		things.opened["suitcase"] = true
		things._share()
	else:
		await create_timer(0.4).timeout
		main._take_out.rpc_id(1, 0)
	await create_timer(1.1).timeout
	valid = valid and things.power and things.fuses == 2 and things.opened.has("suitcase") and main.get_node("battery").holder_id == 0 and main.get_node("battery").visible
	print(role, " light and backpack ", valid)
	if host:
		await create_timer(0.9).timeout
	main.call("_leave")
	await create_timer(0.5).timeout
	print(role, " dialogue ", valid)
	quit(0 if valid else 1)
