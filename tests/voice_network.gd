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
	var chat: Node = main.get_node("VoiceChat")
	var output: AudioStreamPlayer3D = chat._outputs.values()[0]
	var mic := root.get_node("MicService")
	var pcm := preload("res://scripts/audio/voice_pcm.gd").new()
	var samples := PackedVector2Array()
	for i: int in 1440:
		samples.append(Vector2.ONE * sin(TAU * i / 48.0) * 0.1)
	var packet: PackedByteArray = pcm.encode(samples, 48000)[0]
	TranslationServer.set_locale("ru" if host else "en")
	var heard := false
	var valid := true
	for i: int in 65:
		main.call("_play")
		mic.voice_packet.emit(packet)
		await create_timer(0.03).timeout
		if output.playing and output.volume_db > -10.0:
			heard = true
	print(role, " voice received ", heard, " dB ", output.volume_db)
	main.call("_pause_input")
	output._button.pressed.emit()
	await process_frame
	valid = heard and output.muted and not output.playing
	print(role, " mute ", output._button.text)
	output.receive(packet)
	valid = valid and not output.playing
	output._button.pressed.emit()
	output.receive(packet)
	valid = valid and output.playing
	var listener := Camera3D.new()
	main.add_child(listener)
	listener.make_current()
	listener.global_position = Vector3(-2, 1, 3)
	output.global_position = Vector3(-2, 1, -3)
	output._physics_process(0.0)
	var far := output.volume_db
	listener.global_position.x = 0
	output.global_position = Vector3(0, 1, -3)
	output._physics_process(0.0)
	print(role, " 6 m dB ", far, " with wall ", output.volume_db)
	valid = valid and far < -8 and output.volume_db < far - 10
	chat.set_finished(true)
	valid = valid and not output.playing
	# Either window may render slower, so neither leaves while the other still listens.
	await create_timer(1.5).timeout
	main.call("_leave")
	await create_timer(0.5).timeout
	valid = valid and chat._outputs.is_empty()
	print(role, " mute, unmute, end, leave ", valid)
	quit(0 if valid else 1)
