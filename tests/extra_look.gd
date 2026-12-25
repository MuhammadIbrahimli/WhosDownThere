extends SceneTree
# The extra one in real play, in a window: godot --path . --script res://tests/extra_look.gd  -> .godot/x_*.png
# Two boys walk the corridor, a third figure joins; then the heavy loads, the watch and the board.
var main: Node3D
var one: CharacterBody3D
var two: CharacterBody3D
var extra: Node


func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.host(true)
	await _wait(0.3)
	extra = main.get_node("Extra")
	var noise := main.get_node("NoiseSystem")
	noise.begin(3)
	noise.events.plan.pending.clear()
	extra.comes = true
	extra.due = 0.0
	extra.mark = extra.Mark.SILENT
	extra.reply = extra.Reply.NEXT
	extra.delay = 1.3
	extra._lean = 0.45
	main.get_node("Works").shut = 0
	main.get_node("Works")._share(true)
	main._spawner.spawn([2, 1])
	one = main.get_node("Players/1")
	two = main.get_node("Players/2")
	two.set_physics_process(false)
	main._play()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	one.position = Vector3(0.2, 0.03, 13)
	two.position = Vector3(-0.8, 0.03, 26.6)
	# He never comes while somebody looks at the place: the friend at the far end faces away.
	two.heading = PI
	two.get_node("Camera").rotation = Vector3(0, PI, 0)
	one.light_on = true
	await _wait(0.3)
	await _go(Vector3(0.3, 0, 23.6))
	print("here ", extra.here(), " at ", extra._goal[0], " who ", extra.who)
	# What a friend sees from the far end.
	var watcher := Camera3D.new()
	watcher.fov = 60
	root.add_child(watcher)
	watcher.position = Vector3(-0.7, 1.62, 27.2)
	watcher.look_at(Vector3(0.2, 1.1, 21))
	one.get_node("Model").show()
	var lamp := SpotLight3D.new()
	watcher.add_child(lamp)
	lamp.light_energy = 9
	lamp.spot_range = 16
	lamp.spot_angle = 27
	lamp.shadow_enabled = true
	lamp.light_projector = load("res://assets/decals/beam.png")
	watcher.make_current()
	one.get_node("Camera").rotation = Vector3(-0.1, PI, 0)
	await _wait(1.6)
	await _shot("friend")
	one.get_node("Camera").make_current()
	watcher.queue_free()
	# His own figure would stand in his torch.
	one.get_node("Model").hide()
	# Turning round.
	await _wait(1.0)
	_aim(extra._goal[0] + Vector3.UP * 1.35)
	await _wait(0.5)
	await _shot("turn")
	main.get_node("Boys").roll(1)
	await _wait(1.7)
	await _shot("roll")
	await _wait(3.4)
	await _shot("five")
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 6000 and not extra.aimed(one):
		_aim(extra._goal[0] + Vector3.UP * 1.3)
		Input.action_press("move_forward")
		await process_frame
	Input.action_release("move_forward")
	one.light_on = true
	extra.ask(one)
	print("asked ", extra.doubt)
	await _wait(0.8)
	await _shot("ask")
	await _wait(3.6)
	print("gone ", not extra.here())
	await _shot("after")
	var watch := main.get_node("watch")
	one.position = watch.position + Vector3(0.5, 0, 0.3)
	one.position.y = 0.03
	await _wait(1.0)
	_aim(watch.position)
	Input.action_press("crouch")
	await _wait(1.0)
	await _shot("watch")
	Input.action_release("crouch")
	# Loads: alone, then together.
	var haul := main.get_node("Haul")
	one.position = haul.loads.receiver.at + Vector3(-1.0, 0.03, 0.4)
	await _wait(0.6)
	_aim(haul.loads.receiver.at + Vector3.UP * 0.2)
	await _wait(0.4)
	await _shot("receiver")
	main.get_node("Things").power = true
	main.get_node("Things")._share()
	await _wait(2.6)
	print("grab ", haul.grab(one))
	two.position = haul.loads.receiver.at + Vector3(0.7, 0.03, 0.0)
	two.heading = PI / 2
	haul.loads.receiver.holders.append(2)
	haul._share()
	await _wait(1.0)
	_aim(two.position + Vector3.UP * 0.9)
	await _wait(0.4)
	await _shot("carry")
	# Both ways of carrying from the side.
	var side := Camera3D.new()
	root.add_child(side)
	var spot: Vector3 = haul.loads.receiver.at
	side.position = Vector3(8.0, 1.35, 15.0)
	side.look_at(Vector3(spot.x, 0.8, spot.z))
	side.make_current()
	one.get_node("Model").show()
	var bulb := OmniLight3D.new()
	side.add_child(bulb)
	bulb.light_energy = 1.5
	haul.release(1)
	await _wait(1.6)
	await _shot("drag")
	haul.loads.receiver.holders.append(1)
	haul._share()
	one.position = haul.loads.receiver.at + (haul.loads.receiver.at - two.position).normalized() * 0.6
	one.position.y = 0.03
	one.get_node("Camera").rotation.y = atan2(one.position.x - two.position.x, one.position.z - two.position.z)
	await _wait(1.6)
	print("pair ", one.position.distance_to(two.position), " load ", haul.loads.receiver.at)
	await _shot("pair")
	one.get_node("Model").hide()
	one.get_node("Camera").make_current()
	side.queue_free()
	haul.release(2)
	haul.release(1)
	one.position = Vector3(1.4, 0.03, 33.0)
	main.get_node("Works").taken = 0b10000011
	main.get_node("Works")._share()
	await _wait(0.8)
	_aim(Vector3(2.97, 1.5, 33.1))
	await _wait(0.4)
	await _shot("board")
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _aim(at: Vector3) -> void:
	one.get_node("Camera").look_at(at)


func _go(to: Vector3) -> void:
	var limit := Time.get_ticks_msec() + 14000
	while Vector2(to.x - one.position.x, to.z - one.position.z).length() > 0.2 and Time.get_ticks_msec() < limit:
		_aim(Vector3(to.x, one.get_node("Camera").global_position.y, to.z))
		Input.action_press("move_forward")
		await process_frame
	Input.action_release("move_forward")


func _shot(id: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/x_%s.png" % id)
