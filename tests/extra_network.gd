extends SceneTree
# Host and client: both see the extra one in one place, the client finds him out, a wrong guess darkens only the asked, one load in four hands.
var main: Node3D
var role := ""
var valid := true


func _initialize() -> void:
	var host: bool = OS.get_cmdline_user_args().has("host")
	role = "host" if host else "client"
	# A broken script must not hang the run.
	create_timer(45.0).timeout.connect(func() -> void:
		print(role, " FAIL: out of time")
		quit(1))
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var players: Node3D = main.get_node("Players")
	var extra: Node = main.get_node("Extra")
	var haul: Node = main.get_node("Haul")
	var works: Node = main.get_node("Works")
	var buttons: VBoxContainer = main.get_node("SessionMenu/Panel/Content/Actions")
	if host:
		buttons.get_node("Host").pressed.emit()
		main.get_node("NoiseSystem").begin(1)
		main.get_node("NoiseSystem").events.plan.pending.clear()
		extra.due = 1e9
	else:
		buttons.get_node("Join").pressed.emit()
	if not await _until(func() -> bool: return players.get_child_count() == 2, 15.0):
		print("FAIL: players")
		quit(1)
		return
	await _wait(1.0)
	main.call("_play")
	var one: CharacterBody3D = players.get_child(0)
	var guest: CharacterBody3D = players.get_child(1)
	if host:
		works.shut = 0
		works._share(true)
		one.position = Vector3(0, 0.03, 6)
		guest.position = Vector3(0, 0.03, 22)
	await _wait(0.6)
	# The host puts him behind the guest; both must see the same place, double and missing tag.
	if host:
		extra._trails[guest.peer_id] = [[Vector3(0, 0, 16), 0.0, extra._clock - 9.0], [guest.position, 6.0, extra._clock]]
		extra.comes = true
		extra.mark = extra.Mark.SILENT
		one.heading = 0
		one.get_node("Camera").rotation = Vector3.ZERO
		extra.due = 0.0
	else:
		guest.get_node("Camera").rotation = Vector3(0, PI, 0)
	_tell("he is here", await _until(func() -> bool: return extra.here() and extra._figure and extra._figure.visible, 6.0))
	if host and not extra.here():
		print("host why: ", extra._trails, " watched ", extra.watched(Vector3(0, 0, 16.5)), " crew ", players.get_children().map(func(p: Node) -> Array: return [p.position, p.travelling, p.get_node("Camera").rotation]), " elapsed ", main.get_node("NoiseSystem").elapsed, " talk ", main.get_node("NoiseSystem").talk.speaker, " trip ", main.get_node("Expedition").finished)
	await _wait(1.0)
	_tell("same double %s" % extra._figure.position.snapped(Vector3.ONE * 0.1), extra.look == guest.slot and extra._figure.position.distance_to(guest.position) > 1.0 and works.taken & 0xFFF0 != 0)
	# The guest calls the roll, turns round, asks.
	if not host:
		guest._request_action.rpc_id(1, "roll")
	var heard := {}
	var limit := Time.get_ticks_msec() + 7000
	while Time.get_ticks_msec() < limit:
		var line: String = _captions()
		for key: String in ["BOY_CALL", "BOY_NUM_1", "BOY_NUM_2", "BOY_NUM_3"]:
			if line.contains(tr(key)):
				heard[key] = true
		await process_frame
	_tell("roll call %s" % [heard.keys()], heard.has("BOY_CALL") and heard.has("BOY_NUM_1") and heard.has("BOY_NUM_2"))
	if not host:
		guest._request_action.rpc_id(1, "flashlight")
		var camera: Camera3D = guest.get_node("Camera")
		await _until(func() -> bool:
			camera.look_at(extra._figure.position + Vector3.UP * 1.3)
			return guest.light_on, 2.0)
		await _wait(0.4)
		guest._request_action.rpc_id(1, "ask")
		await _until(func() -> bool:
			if extra.here():
				camera.look_at(extra._figure.position + Vector3.UP * 1.3)
			return not extra.here(), 5.0)
	_tell("found out", await _until(func() -> bool: return not extra.here(), 8.0))
	await _wait(0.8)
	_tell("watch on the floor, tag back", not main.get_node("watch").reserved and works.taken & 0xFFF0 == 0)
	if host:
		_tell("report", extra.outcome().extra == extra.Stage.GONE and extra.outcome().lost == 0)
		one.position = haul.loads.receiver.at + Vector3(-0.8, 0.03, 0.2)
		guest.position = haul.loads.receiver.at + Vector3(0.7, 0.03, -0.1)
	# Each looks at his handle and presses E himself.
	await _wait(1.2 if host else 2.4)
	var me: CharacterBody3D = one if host else guest
	me.get_node("Camera").look_at(haul.loads.receiver.at + Vector3.UP * 0.2)
	await _wait(0.5)
	if host:
		me._perform("interact")
	else:
		me._request_action.rpc_id(1, "interact")
	_tell("four hands", await _until(func() -> bool: return haul.loads.receiver.holders.size() == 2 and guest.get("_figure").grips.size() == 2 and one.get("_figure").grips.size() == 2, 5.0))
	await _wait(1.2)
	_tell("load in the air", haul.loads.receiver.node.position.y > 0.4 and one.position.distance_to(guest.position) < 1.3)
	print(role, " extra network ", "OK" if valid else "FAILED")
	if host:
		await _wait(2.0)
	quit(0 if valid else 1)


func _captions() -> String:
	return main.get_node("NoiseSystem/Presentation").get("_text").text


func _tell(what: String, good: bool) -> void:
	print(role, " ", what, ": ", "ok" if good else "FAIL")
	valid = valid and good


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(done: Callable, seconds: float) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < limit:
		if done.call():
			return true
		await process_frame
	return false
