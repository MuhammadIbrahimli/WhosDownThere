extends SceneTree
# Host and client: closed doors reach a late joiner, a client opens one, cranks the siren, pump and tag match, gear follows its owner.
const Progress = preload("res://scripts/systems/progress.gd")


func _initialize() -> void:
	var host: bool = OS.get_cmdline_user_args().has("host")
	var role: String = "host" if host else "client"
	Progress.open()
	Progress.gear = 0 if host else 6
	var main: Node3D = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var players: Node3D = main.get_node("Players")
	var works: Node = main.get_node("Works")
	var buttons: VBoxContainer = main.get_node("SessionMenu/Panel/Content/Actions")
	if host:
		buttons.get_node("Host").pressed.emit()
		main.get_node("NoiseSystem").begin(1)
		works.shut = 5
		works._share(true)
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
	await create_timer(1.0).timeout
	main.call("_play")
	var valid := _tell(role, "doors on arrival", works.shut == 5 and is_zero_approx(works._doors[0].leaf.rotation.y))
	var guest: CharacterBody3D = players.get_child(1)
	valid = _tell(role, "gear", guest.gear == 6 and players.get_child(0).gear == 0 and main.get_node("Expedition").capacity(guest.peer_id) == 12) and valid
	if host:
		guest.position = works._doors[0].hub.global_position + Vector3(-0.9, 0, 0)
	await create_timer(0.5).timeout
	if not host:
		guest.get_node("Camera").look_at(works._doors[0].leaf.to_global(Vector3(0.76, 1.05, 0)))
		await create_timer(0.4).timeout
		guest._request_action.rpc_id(1, "interact")
	await create_timer(1.3).timeout
	valid = _tell(role, "client opened a door", works.shut == 4 and absf(works._doors[0].leaf.rotation.y) > 1.0) and valid
	if host:
		main.get_node("Things")._state.rpc({}, 2, true, false, false)
		works.belt_on = true
		works.drained = true
		works.tag_back = true
		works.frame = 7
		works._share()
	# The guest sees it a moment later: wait for the sign itself, not for a guessed second.
	var limit := Time.get_ticks_msec() + 4000
	while not works.drained and Time.get_ticks_msec() < limit:
		await process_frame
	await create_timer(0.2).timeout
	valid = _tell(role, "pump, board and film", works.drained and works._engine.playing and works.machines.seventeenth.visible and works.machines._picture.visible) and valid
	if host:
		await create_timer(2.0).timeout
		main._next_round.rpc()
	limit = Time.get_ticks_msec() + 6000
	while works.drained and Time.get_ticks_msec() < limit:
		await process_frame
	await create_timer(0.2).timeout
	valid = _tell(role, "next round", not works.drained and not works.tag_back and works.frame == -1 and main.get_node("Depth").flooded()) and valid
	if host:
		await create_timer(1.5).timeout
	main.call("_leave")
	await create_timer(0.4).timeout
	print(role, " works ", valid)
	quit(0 if valid else 1)


func _tell(role: String, what: String, good: bool) -> bool:
	print(role, " ", what, " ", good)
	return good
