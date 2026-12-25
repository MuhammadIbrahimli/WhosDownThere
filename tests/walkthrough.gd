extends SceneTree
# One whole visit through real key presses, in a window: godot --path . --script res://tests/walkthrough.gd
# Down the shaft, the man (wake, talk, pause menu, bye), a box, light, blue door, out and the summary.
const Plan = preload("res://scripts/encounters/encounter_plan.gd")
var main: Node3D
var player: CharacterBody3D
var camera: Camera3D
var bad := 0


func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	Engine.time_scale = 3.0
	main.host(true)
	await _wait(0.5)
	var noise := main.get_node("NoiseSystem")
	var things := main.get_node("Things")
	var spots: Dictionary = things.SPOTS
	var trip := main.get_node("Expedition")
	var talk: Node = noise.talk
	var value := 0
	while Plan.new(value).mode != Plan.Mode.HUMAN_SLEEP:
		value += 1
	noise.begin(value)
	# One door on the way is shut on purpose, the rest stand open.
	var works := main.get_node("Works")
	works.shut = 1 << 2
	works._share(true)
	player = main.get_node("Players/1")
	camera = player.get_node("Camera")
	main._play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _press("flashlight")
	await _go([Vector3(4.3, 4, 46.3)])
	_aim(spots.mouth[0])
	await _press("interact")
	await _wait(1.2)
	await _shot("shaft")
	await _until(func() -> bool: return not player.travelling and player.position.y < 0.2, 12)
	_note("climbed down", player.position.y < 0.2)
	Input.action_press("crouch")
	await _go([Vector3(4.3, 0, 36), Vector3(4.3, 0, 32.4)])
	Input.action_release("crouch")
	Input.action_press("sprint")
	await _go([Vector3(5.3, 0, 31.2), Vector3(5.3, 0, 27.9), Vector3(3.3, 0, 27.1), Vector3(2.6, 0, 26.4), Vector3(0.6, 0, 26.3), Vector3(0.9, 0, 17.75)])
	Input.action_release("sprint")
	var leaf: Node3D = works._doors[2].leaf
	_aim(leaf.to_global(Vector3(0.76, 1.05, 0)))
	await _wait(0.3)
	await _shot("shut")
	await _press("interact")
	await _wait(1.5)
	_note("shut door opens with E", works.shut == 0)
	await _go([Vector3(3.6, 0, 17.6), Vector3(4.75, 0, 16.9)])
	_aim(Vector3(6.38, 1.6, 16.2))
	await _wait(0.3)
	await _press("interact")
	await _wait(0.6)
	await _shot("plan")
	_note("plan on the wall", main.get_node("Notes").is_open())
	await _press("interact")
	await _wait(0.4)
	await _go([Vector3(3.6, 0, 17.6), Vector3(0.6, 0, 17.75)])
	await _press("map")
	await _wait(0.3)
	_note("plan with M", main.get_node("Notes").is_open())
	await _press("map")
	Input.action_press("sprint")
	await _go([Vector3(0, 0, 12), Vector3(0, 0, 5.5), Vector3(0, 0, 3), Vector3(1.7, 0, 1.0), Vector3(1.7, 0, -1.2)])
	Input.action_release("sprint")
	await _go([Vector3(-0.3, 0, -2.1)])
	await _wait(0.6)
	var woke_early: bool = talk.awake()
	_aim(talk.face())
	await _wait(0.2)
	await _press("interact")
	await _wait(3.0)
	_note("man speaks with E (was awake %s): %s" % [woke_early, talk.line], talk.speaker == 1)
	var speech: AudioStreamPlayer3D = noise.get_node("Presentation")._speech
	_note("his voice is heard", speech.playing and speech.stream.get_length() > 1)
	await _press("reply_1")
	await _wait(1.0)
	_note("answer: " + talk.line, talk.turn > 1)
	await _press("pause")
	await _wait(4.0)
	await _shot("paused")
	_note("menu open", main.get_node("SessionMenu").visible)
	main._play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await _wait(0.5)
	_note("man still there after the menu", talk.speaker == 1 and noise.get_node("Presentation")._man.visible)
	await _press("reply_%d" % (talk.options().find("ASK_BYE") + 1))
	await _wait(0.5)
	_note("goodbye: " + talk.line, not talk.speaker)
	# Walk right over him.
	await _wait(4.0)
	Input.action_press("crouch")
	await _wait(0.5)
	_aim(Vector3(-0.1, 0.2, -3.8))
	Input.action_press("move_forward")
	await _until(func() -> bool: return talk.line == "TALK_STEPPED", 4)
	Input.action_release("move_forward")
	_note("stepped on him: " + talk.line, talk.line == "TALK_STEPPED")
	await _shot("stepped")
	Input.action_release("crouch")
	# The toolbox in the generator room, then a thing out of it.
	await _go([Vector3(-0.3, 0, -1.4), Vector3(2.35, 0, -1.2), Vector3(2.35, 0, -3.6), Vector3(2.1, 0, -5.7), Vector3(2.0, 0, -7.2), Vector3(0.4, 0, -7.4)])
	_aim(spots.toolbox[0])
	await _press("interact")
	await _wait(0.8)
	_note("toolbox open", things.opened.has("toolbox"))
	await _shot("toolbox")
	var found: Node3D = main.get_node(String(things.contents.toolbox)) if things.contents.has("toolbox") else null
	if found:
		_aim(found.position)
		await _press("interact")
		await _wait(0.4)
		_note("took " + found.name, found.holder_id == 1)
	# The two fuses and the wheel are handed over: finding each is covered by run_tests.
	for id: String in ["fuse_a", "fuse_b", "wheel"]:
		if main.get_node(id).holder_id == 0:
			main.get_node(id).carry(player)
	_aim(spots.panel[0])
	for i: int in 3:
		await _wait(1.4 * Engine.time_scale)
		await _press("interact")
	await _wait(1.5)
	_note("light", things.power)
	await _shot("light")
	await _press("backpack")
	await _wait(0.3)
	_note("backpack", main.get_node("Backpack").visible)
	await _press("backpack")
	main.get_node("belt").carry(player)
	Input.action_press("sprint")
	await _go([Vector3(2.0, 0, -7.2), Vector3(2.1, 0, -5.7), Vector3(2.35, 0, -3.6), Vector3(2.35, 0, -1.2), Vector3(1.7, 0, 1.0), Vector3(0, 0, 3), Vector3(0, 0, 9.49), Vector3(-5.6, 0, 9.49), Vector3(-8.5, 0, 9.4), Vector3(-8.5, 0, 3.2), Vector3(-6.7, 0, 3.1)])
	Input.action_release("sprint")
	_aim(works.machines.SPOTS.belt)
	await _wait(0.4)
	await _press("interact")
	await _wait(0.6)
	_note("belt fitted", works.belt_on)
	await _go([Vector3(-6.5, 0, 4.6)])
	_aim(works.machines.SPOTS.pump)
	await _wait(0.4)
	await _press("interact")
	await _wait(3.0)
	_note("pump runs", works.drained and works._engine.playing)
	await _shot("pump")
	Input.action_press("sprint")
	await _go([Vector3(-6.7, 0, 3.1), Vector3(-8.5, 0, 3.2), Vector3(-8.5, 0, 9.49), Vector3(0, 0, 9.49), Vector3(0, 0, 12), Vector3(0.3, 0, 17.75), Vector3(0.2, 0, 26.1), Vector3(-0.8, 0, 26.1)])
	Input.action_release("sprint")
	_aim(spots.door4[0])
	for i: int in 2:
		await _wait(1.6 * Engine.time_scale)
		await _press("interact")
	await _wait(2.0)
	_note("blue door", things.door_open)
	await _shot("door")
	Input.action_press("sprint")
	await _go([Vector3(0.6, 0, 26.3), Vector3(2.6, 0, 26.4), Vector3(3.3, 0, 27.1), Vector3(5.3, 0, 27.9), Vector3(5.3, 0, 31.2), Vector3(4.3, 0, 32.4)])
	Input.action_release("sprint")
	Input.action_press("crouch")
	await _go([Vector3(4.3, 0, 44.1)])
	Input.action_release("crouch")
	await _press("interact")
	await _until(func() -> bool: return not player.travelling and player.position.y > 3.9, 12)
	_note("climbed out", player.position.y > 3.9)
	await _go([Vector3(1.2, 4, 48.4)])
	await _wait(0.5)
	_note("can finish", trip.can_finish())
	await _shot("camp")
	await _press("interact")
	await _wait(1.5)
	_note("summary", trip.finished)
	await _shot("summary")
	print("walkthrough ", "OK" if bad == 0 else "FAILED: %d" % bad)
	quit(bad)


func _note(what: String, good: bool) -> void:
	print("ok   " if good else "FAIL ", what)
	if not good:
		bad += 1


func _press(action: String) -> void:
	for down: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)
		await physics_frame
		await physics_frame
		await process_frame


func _aim(at: Vector3) -> void:
	var way := at - camera.global_position
	camera.rotation = Vector3(atan2(way.y, Vector2(way.x, way.z).length()), atan2(-way.x, -way.z), 0)


func _go(points: Array) -> void:
	Input.action_press("move_forward")
	for point: Vector3 in points:
		var ticks := 0
		while Vector2(point.x - player.position.x, point.z - player.position.z).length() > 0.2:
			var way := point - player.position
			camera.rotation = Vector3(-0.08, atan2(-way.x, -way.z), 0)
			await physics_frame
			ticks += 1
			if ticks > 420:
				_note("stuck at %s going to %s" % [player.position, point], false)
				Input.action_release("move_forward")
				quit(1)
				return
	Input.action_release("move_forward")


func _until(done: Callable, seconds: float) -> void:
	var limit := Time.get_ticks_msec() + seconds * 1000.0
	while not done.call() and Time.get_ticks_msec() < limit:
		await physics_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/walk_%s.png" % id)
