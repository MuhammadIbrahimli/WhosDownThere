extends SceneTree
# Host and two clients: one torch is not enough for three, two are; whoever was left below starts the next visit there.
# godot --headless --path . --script res://tests/extra_three.gd -- host | client (twice)
var main: Node3D
var role := ""
var valid := true


func _initialize() -> void:
	var host: bool = OS.get_cmdline_user_args().has("host")
	role = "host" if host else "client"
	create_timer(50.0).timeout.connect(func() -> void:
		print(role, " FAIL: out of time")
		quit(1))
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var players: Node3D = main.get_node("Players")
	var extra: Node = main.get_node("Extra")
	var buttons: VBoxContainer = main.get_node("SessionMenu/Panel/Content/Actions")
	if host:
		buttons.get_node("Host").pressed.emit()
		main.get_node("NoiseSystem").begin(1)
		main.get_node("NoiseSystem").events.plan.pending.clear()
		extra.due = 1e9
	else:
		buttons.get_node("Join").pressed.emit()
	_tell("three players", await _until(func() -> bool: return players.get_child_count() == 3, 20.0))
	await create_timer(1.0).timeout
	main.call("_play")
	var mine: CharacterBody3D = players.get_node(str(root.multiplayer.get_unique_id()))
	var order: Array = players.get_children()
	order.sort_custom(func(a: Node, b: Node) -> bool: return a.get("slot") < b.get("slot"))
	if host:
		main.get_node("Works").shut = 0
		main.get_node("Works")._share(true)
		order[0].position = Vector3(1.0, 0.03, 21.0)
		order[1].position = Vector3(0, 0.03, 22)
		order[2].position = Vector3(-0.9, 0.03, 21.2)
	# Everybody looks away until he has come.
	mine.get_node("Camera").rotation = Vector3(0, PI, 0)
	await create_timer(0.8).timeout
	if host:
		extra._trails[order[1].peer_id] = [[Vector3(0, 0, 15.5), 0.0, extra._clock - 9.0], [order[1].position, 6.5, extra._clock]]
		extra.comes = true
		extra.due = 0.0
	_tell("he is here", await _until(func() -> bool: return extra.here() and extra._figure and extra._figure.visible, 8.0))
	if not extra.here():
		quit(1)
		return
	await create_timer(0.8).timeout
	# First only the host shines and asks.
	if host:
		mine._perform("flashlight")
	var until := Time.get_ticks_msec() + 7000
	var asked := false
	while Time.get_ticks_msec() < until:
		_face(mine, extra)
		if host and not asked and extra.aimed(mine, 9.0) == -1:
			mine.position = extra._figure.position + (mine.position - extra._figure.position).normalized() * 1.8
			extra.ask(mine)
			asked = not extra.doubt.is_empty()
		await process_frame
	_tell("one torch is not enough", extra.here())
	# Then everybody does.
	if not host:
		mine._request_action.rpc_id(1, "flashlight")
	until = Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < until and extra.here():
		_face(mine, extra)
		if host:
			extra.ask(mine)
		await process_frame
	_tell("two torches are", not extra.here())
	await create_timer(1.0).timeout
	# A visit that ended with the wrong boy upstairs.
	var lost: int = order[1].peer_id
	if host:
		main._results.rpc({"items": {}, "total": 0, "wake": "", "crew": 3, "extra": 1, "look": 1, "lost": lost})
		await create_timer(1.0).timeout
		main._restart()
	var left: CharacterBody3D = players.get_node(str(lost))
	var words := tr("LOST_LEFT" if mine == left else "LOST_FETCH")
	_tell("told so", await _until(func() -> bool: return main.get_node("NoiseSystem/Presentation").get("_text").text == words, 8.0))
	await _until(func() -> bool: return left.position.distance_to(extra.FAR[0]) < 1.0, 2.0)
	_tell("left below %s" % left.position.snapped(Vector3.ONE * 0.1), left.position.y < 0.5 and left.position.distance_to(extra.FAR[0]) < 1.0 and order[0].position.y > 3.5 and order[2].position.y > 3.5)
	print(role, " three players ", "OK" if valid else "FAILED")
	await create_timer(4.0 if host else 2.0).timeout
	quit(0 if valid else 1)


func _face(mine: CharacterBody3D, extra: Node) -> void:
	if extra.here() and extra._figure:
		mine.get_node("Camera").look_at(extra._figure.position + Vector3.UP * 1.25)


func _tell(what: String, good: bool) -> void:
	print(role, " ", what, ": ", "ok" if good else "FAIL")
	valid = valid and good


func _until(done: Callable, seconds: float) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < limit:
		if done.call():
			return true
		await process_frame
	return false
