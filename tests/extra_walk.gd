extends SceneTree
# A long walk with the extra one behind: he must not enter walls, fall behind, or stand inside anybody.
# godot --headless --path . --script res://tests/extra_walk.gd
const ROUTE := [Vector3(0, 0, 12), Vector3(0.6, 0, 26.3), Vector3(2.6, 0, 26.4), Vector3(3.3, 0, 27.1), Vector3(5.3, 0, 27.9), Vector3(5.3, 0, 30.0), Vector3(5.3, 0, 27.9), Vector3(3.3, 0, 27.1), Vector3(2.6, 0, 26.4), Vector3(0.6, 0, 26.3),
	Vector3(0.3, 0, 22.35), Vector3(3.4, 0, 22.35), Vector3(0.3, 0, 22.35), Vector3(0.3, 0, 17.75), Vector3(3.6, 0, 17.6), Vector3(0.3, 0, 17.75), Vector3(0, 0, 9.49), Vector3(5.6, 0, 9.3), Vector3(12.3, 0, 9.0), Vector3(12.6, 0, 7.0), Vector3(14.6, 0, 7.0),
	Vector3(12.6, 0, 7.0), Vector3(12.3, 0, 9.0), Vector3(9.0, 0, 12.2), Vector3(9.0, 0, 15.2), Vector3(7.6, 0, 18.0), Vector3(9.0, 0, 15.2), Vector3(9.0, 0, 12.2), Vector3(5.6, 0, 9.49), Vector3(0, 0, 9.49), Vector3(-5.6, 0, 9.49), Vector3(-8.5, 0, 9.49), Vector3(-8.5, 0, 6.0), Vector3(-11.0, 0, 6.0), Vector3(-8.5, 0, 6.0),
	Vector3(-8.5, 0, 13.0), Vector3(-10.6, 0, 13.0), Vector3(-10.6, 0, 20.2), Vector3(-8.5, 0, 20.2), Vector3(-8.5, 0, 24.2), Vector3(-10.7, 0, 24.2), Vector3(-10.9, 0, 30.8), Vector3(-8.5, 0, 30.8), Vector3(-8.5, 0, 9.49), Vector3(0, 0, 9.49)]
var main: Node3D
var extra: Node


func _initialize() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var player: CharacterBody3D = main.call("_make_player", [1, 0])
	main.get_node("Players").add_child(player)
	player.set_physics_process(false)
	extra = main.get_node("Extra")
	var noise := main.get_node("NoiseSystem")
	noise.set_physics_process(false)
	extra.set_physics_process(false)
	var works := main.get_node("Works")
	var bad := 0
	for value: int in [3, 8, 21]:
		noise.begin(value)
		# Doors ajar for the walker; each shuts right behind him, so the other one has to open it.
		works.shut = 0
		works._share(true)
		extra.comes = true
		extra.due = 0.0
		player.position = ROUTE[0]
		extra._trails.clear()
		for i: int in 3:
			await physics_frame
		var rng := RandomNumberGenerator.new()
		rng.seed = value
		var far := 0.0
		var inside := 0
		var touching := 0
		var ticks := 0
		var came := -1
		var jump := 0.0
		var last := Vector3.INF
		for point: Vector3 in ROUTE:
			var pause := rng.randi_range(0, 90)
			var guard := 0
			while guard < 900 and (Vector2(point.x - player.position.x, point.z - player.position.z).length() > 0.15 or pause > 0):
				var way := point - player.position
				var there := Vector2(way.x, way.z).length() <= 0.15
				pause -= 1 if there else 0
				guard += 1
				player._apply_input(Vector2.ZERO if there else Vector2.UP, player.heading + 0.02 if there else atan2(-way.x, -way.z), false, false)
				player._move(1.0 / 60.0)
				player.get_node("Camera").rotation.y = player.heading
				extra._physics_process(1.0 / 60.0)
				noise.elapsed += 1.0 / 60.0
				ticks += 1
				if not extra.here():
					continue
				if came < 0:
					came = ticks
				var at: Vector3 = extra._goal[0]
				if last != Vector3.INF:
					jump = maxf(jump, at.distance_to(last))
				last = at
				far = maxf(far, at.distance_to(player.position))
				touching += 1 if at.distance_to(player.position) < 0.5 else 0
				inside += 1 if _in_wall(at) else 0
			if guard >= 900:
				print("walker stuck near ", player.position, " -> ", point)
				bad += 1
				player.position = point
		print("seed %d: came after %.1f s, farthest %.1f m, in walls %d, inside the walker %d of %d ticks, longest step %.2f m" % [value, came / 60.0, far, inside, touching, ticks, jump])
		if came < 0 or far > 14.0 or inside > 0 or touching > ticks / 40 or jump > 0.25:
			bad += 1
	print("extra walk ", "OK" if not bad else "FAILED")
	quit(1 if bad else 0)


func _in_wall(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var body := CylinderShape3D.new()
	body.radius = 0.16
	body.height = 1.2
	query.shape = body
	query.collision_mask = 1
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.95)
	return not main.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
