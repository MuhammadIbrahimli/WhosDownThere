extends SceneTree
# The man on his bed: asleep, woken, talking; and the view while crouching. godot --path . --script res://tests/man_look.gd
const Plan = preload("res://scripts/encounters/encounter_plan.gd")
var main: Node3D
var player: CharacterBody3D
var camera: Camera3D


func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	TranslationServer.set_locale("ru")
	main.host(true)
	player = main.get_node("Players/1")
	camera = player.get_node("Camera")
	player.light_on = true
	var noise := main.get_node("NoiseSystem")
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	await _look("1sleep", Vector3(-0.35, 0, -2.3), Vector3(-0.2, 0.25, -3.7))
	await _look("2sleep_side", Vector3(1.6, 0, -2.6), Vector3(-0.3, 0.3, -3.7))
	player.position = Vector3(-0.35, 0, -2.3)
	_aim(noise.talk.face())
	print("begin ", noise.talk.begin(player), " ", noise.talk.line)
	await _look("3woken", Vector3(-0.35, 0, -2.3), Vector3(-0.2, 0.9, -3.7), 3.5)
	noise.talk.answer(1, noise.talk.turn, 0)
	await _look("4talk", Vector3(-0.35, 0, -2.3), Vector3(-0.2, 0.9, -3.7), 1.0)
	noise.begin(_seed_of(Plan.Mode.SIT))
	await _look("5sit", Vector3(0.9, 0, -2.0), Vector3(-0.2, 0.7, -3.7), 4.5)
	noise.begin(_seed_of(Plan.Mode.DOG_SLEEP))
	await _look("6dog", Vector3(-0.35, 0, -2.3), Vector3(-0.2, 0.25, -3.7))
	# Crouched, with the player's own physics running, standing and walking, level and looking down.
	await _look("6stand", Vector3(0.3, 0, 18), Vector3(0.3, 1.4, 10), 1.0, true)
	Input.action_press("crouch")
	await _look("7crouch", Vector3(0.3, 0, 18), Vector3(0.3, 1.0, 10), 1.2, true)
	Input.action_press("move_forward")
	await _look("8crouch_walk", Vector3(0.3, 0, 19), Vector3(0.3, 1.0, 10), 1.2, true)
	Input.action_release("move_forward")
	await _look("9crouch_down", Vector3(0.3, 0, 18), Vector3(0.3, 0.2, 16.9), 1.2, true)
	quit()


func _seed_of(mode: int) -> int:
	var value := 0
	while Plan.new(value).mode != mode:
		value += 1
	return value


func _aim(at: Vector3) -> void:
	var way := at - (player.position + Vector3.UP * camera.position.y)
	player.heading = atan2(-way.x, -way.z)
	player.rotation.y = 0
	camera.rotation = Vector3(atan2(way.y, Vector2(way.x, way.z).length()), player.heading, 0)


func _look(id: String, from: Vector3, at: Vector3, wait: float = 1.1, live: bool = false) -> void:
	main.call("_play")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.set_physics_process(live)
	player.position = from
	if not live:
		camera.position.y = 1.62
		player._eye = 1.62
		player.get_node("Camera/Flashlight").visible = true
	_aim(at)
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/man_%s.png" % id)
