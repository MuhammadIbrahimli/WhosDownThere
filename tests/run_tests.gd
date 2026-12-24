extends SceneTree


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main/main.tscn")
	var main: Node3D = scene.instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame
	if root.get_camera_3d() == null:
		_fail("Missing active camera")
		return
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for x: float in [-2.0, 2.0]:
		var path := PhysicsRayQueryParameters3D.create(Vector3(x, 1, 4), Vector3(x, 1, -3))
		if not space.intersect_ray(path).is_empty():
			_fail("Blocked approach at x = %s" % x)
			return
	var floor_ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 3), Vector3(0, -1, 3))
	if space.intersect_ray(floor_ray).is_empty():
		_fail("Missing floor collision")
		return
	print("PASS: camera, two approaches, floor collision")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
