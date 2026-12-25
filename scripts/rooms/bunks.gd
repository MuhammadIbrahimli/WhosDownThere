extends "res://scripts/rooms/room_kit.gd"
# Compartment No. 3: plank bunks, water tanks, and what schoolboys left behind.


func _ready() -> void:
	_section("bunks_look")
	_slab(Vector3(0, -0.1, 0), Vector3(9, 0.2, 10), ground(0.4))
	_slab(Vector3(0, 3.1, 0), Vector3(9, 0.2, 10), concrete())
	_wall_x(-5.0, -4.5, 4.5, wall(1.45, 0.4), [[2.1, 1.0, 2.05]], 0.2)
	_slab(Vector3(0, 1.05, 0), Vector3(1.65, 2.1, 0.24), wall(1.45, 0.3))
	for side: int in [-1, 1]:
		_slab(Vector3(side * 4.5, 1.5, 0), Vector3(0.2, 3, 10), wall(1.45, 0.4))
		_pipe(Vector3(side * 4.25, 2.65, -4.9), Vector3(side * 4.25, 2.65, 4.9), 0.08, Props.surface("rusty_painted_metal", {"tile": 1.2, "rust": 0.3, "damp": 0.0, "tint": Color(0.2, 0.44, 0.27)}))
		for z: float in [-4.0, -1.3, 1.3, 4.0]:
			_slab(Vector3(side * 4.33, 2.65, z), Vector3(0.16, 0.03, 0.04), iron())
		for z: float in [-2.0, 2.0]:
			_bunk(side, z)
		_rubble(Vector3(side * 4.2, 0, 0), Vector2(0.25, 4.6), 60, 90 + side)
	for z: float in [-3.2, 0.0, 3.2]:
		_slab(Vector3(0, 2.92, z), Vector3(9, 0.16, 0.3), concrete(Color(0.66, 0.66, 0.65)))
	# Drinking water tanks in the far corners.
	var tank := Props.surface("rusty_painted_metal", {"tile": 0.8, "metallic": 0.2, "rust": 0.18, "damp": 0.0, "grime": 0.4, "tint": Color(0.72, 0.78, 0.78)})
	for x: float in [-3.95, -3.2, 3.95, 3.2]:
		_pipe(Vector3(x, 0.1, -4.5), Vector3(x, 1.95, -4.5), 0.33, tank)
		for y: float in [0.12, 1.02, 1.93]:
			_pipe(Vector3(x, y - 0.015, -4.5), Vector3(x, y + 0.015, -4.5), 0.342, tank)
		_solid(Vector3(x, 1.0, -4.5), Vector3(0.62, 2, 0.62))
		_pipe(Vector3(x, 1.95, -4.5), Vector3(x, 2.65, -4.5), 0.03, iron())
	_pipe(Vector3(-4.25, 2.65, -4.5), Vector3(4.25, 2.65, -4.5), 0.05, iron())
	_decal("st_water", Vector3(-2.9, 2.32, -4.9), 1.5, Vector3.BACK)
	_decal("p_rules", Vector3(-0.4, 1.5, 0.12), 0.5, Vector3.BACK, 0.02)
	_decal("form", Vector3(0.35, 1.2, 0.12), 0.24, Vector3.BACK, -0.05)
	_decal("scratch", Vector3(-4.39, 1.2, 0.0), 0.5, Vector3.RIGHT, 0.03)
	Props.put(_room, "SchoolChair_01", Vector3(-2.5, 0, 4.45), 2.6, 0.95)
	Props.put(_room, "wooden_stool_01", Vector3(2.65, 0, 0.1), 0.4)
	Props.put(_room, "old_gas_mask", Vector3(-3.6, 0.66, 1.4), 0.6, 1.0).rotation = Vector3(-PI / 2, 0.4, 0)
	_book_box(Vector3(2.6, 0, 4.45), 0.5)
	Props.put(_room, "clipboard", Vector3(2.65, 0.47, 0.1), 0.9, 0.9)
	Props.put(_room, "wooden_broom", Vector3(-4.28, 0.12, 0.6), 0.2).rotation = Vector3(0, PI / 2, 0.13)
	Props.put(_room, "metal_trash_can", Vector3(4.05, 0, 4.4), 0.4, 0.75, "metal_trash_can_rust")
	_solid(Vector3(4.05, 0.35, 4.4), Vector3(0.45, 0.7, 0.45))
	_litter(AABB(Vector3(-3.0, 0, -2.4), Vector3(6.0, 0, 7.0)), 34, ["blank", "form", "news", "blank", "pack_chips", "pack_seeds"], 101, 0.8)
	_bottle(Vector3(2.9, 0, -0.35), true, Color(0.2, 0.42, 0.18, 0.5), 21)
	_lamp(Vector3(0, 2.8, -2.5), WARM, 2.0, 7.8, 0.25)


func _book_box(at: Vector3, turn: float) -> void:
	# An open carton with books standing spine up, all of them below the rim.
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation.y = turn
	var card := cardboard(1.15)
	_slab(Vector3(0, 0.004, 0), Vector3(0.44, 0.008, 0.3), card, false, Vector3.ZERO, hub)
	for s: int in [-1, 1]:
		_slab(Vector3(s * 0.218, 0.14, 0), Vector3(0.005, 0.28, 0.3), card, false, Vector3.ZERO, hub)
		_slab(Vector3(0, 0.14, s * 0.148), Vector3(0.44, 0.28, 0.005), card, false, Vector3.ZERO, hub)
		_slab(Vector3(s * 0.285, 0.255, 0), Vector3(0.15, 0.004, 0.3), card, false, Vector3(0, 0, -s * 0.42), hub)
		_slab(Vector3(0, 0.245, s * 0.21), Vector3(0.43, 0.004, 0.14), card, false, Vector3(s * 0.55, 0, 0), hub)
	_rng.seed = 44
	var x := -0.205
	var covers := [Color(0.42, 0.13, 0.1), Color(0.12, 0.2, 0.3), Color(0.2, 0.27, 0.16), Color(0.55, 0.42, 0.2), Color(0.3, 0.28, 0.26), Color(0.5, 0.2, 0.12)]
	while x < 0.18:
		var wide := _rng.randf_range(0.016, 0.042)
		var tall := _rng.randf_range(0.19, 0.225)
		if _rng.randf() > 0.12:
			_slab(Vector3(x + wide / 2, 0.01 + tall / 2, _rng.randf_range(-0.03, 0.03)), Vector3(wide - 0.002, tall, 0.2), Props.plain(covers[_rng.randi() % 6].darkened(_rng.randf() * 0.35), 0.8), false, Vector3(0, 0, _rng.randf_range(-0.05, 0.02)), hub)
			_slab(Vector3(x + wide / 2, 0.012 + tall / 2, _rng.randf_range(-0.03, 0.03)), Vector3(wide - 0.008, tall + 0.002, 0.19), Props.plain(Color(0.6, 0.54, 0.42), 0.95), false, Vector3.ZERO, hub)
		x += wide + 0.003


func _bunk(side: int, z: float) -> void:
	# Angle-iron frame, plank decks; some boards are gone, some mattresses stayed.
	var x := side * 3.78
	var frame := steel(Color(0.55, 0.6, 0.56), 0.45)
	for px: float in [-0.52, 0.52]:
		for pz: float in [-1.06, 1.06]:
			_slab(Vector3(x + px, 1.0, z + pz), Vector3(0.05, 2.0, 0.05), frame)
	_rng.seed = int(z * 10) + side * 3
	for deck: int in 2:
		var y := 0.4 + deck * 1.25
		for px: float in [-0.53, 0.53]:
			_slab(Vector3(x + px, y, z), Vector3(0.04, 0.09, 2.2), frame)
		for pz: float in [-1.07, 1.07]:
			_slab(Vector3(x, y, z + pz), Vector3(1.08, 0.09, 0.04), frame)
		for i: int in 8:
			if _rng.randf() < 0.1:
				continue
			_slab(Vector3(x, y + 0.045, z - 0.94 + i * 0.268), Vector3(1.04, 0.025, 0.245), planks(Color(0.62, 0.55, 0.46).darkened(_rng.randf() * 0.2)), false, Vector3(0, _rng.randf_range(-0.03, 0.03), 0))
		if _rng.randf() < 0.55:
			_mattress(Vector3(x + _rng.randf_range(-0.04, 0.04), y + 0.06, z + _rng.randf_range(-0.05, 0.1)), _rng.randf_range(-0.05, 0.05), _rng.randi())
	# Ladder rungs to the upper deck.
	for i: int in 3:
		_pipe(Vector3(x - side * 0.53, 0.72 + i * 0.3, z - 1.06), Vector3(x - side * 0.53, 0.72 + i * 0.3, z - 0.72), 0.012, frame)
	_slab(Vector3(x - side * 0.53, 1.05, z - 0.72), Vector3(0.03, 1.25, 0.03), frame)


func _mattress(at: Vector3, turn: float, seed_value: int) -> void:
	# Striped cotton mattress, lumpy with age.
	var lumps := FastNoiseLite.new()
	lumps.seed = seed_value
	lumps.frequency = 2.6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W := 14
	const L := 28
	for j: int in L + 1:
		for i: int in W + 1:
			var u := i / float(W) * 2.0 - 1.0
			var v := j / float(L) * 2.0 - 1.0
			var edge := (1.0 - pow(absf(u), 7.0)) * (1.0 - pow(absf(v), 12.0))
			var height := 0.09 * pow(maxf(edge, 0.0), 0.4) * (0.85 + 0.3 * lumps.get_noise_2d(u * 0.5, v))
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3(u * 0.45, height, v * 0.94))
	for j: int in L:
		for i: int in W:
			var q := j * (W + 1) + i
			for k: int in [q, q + 1, q + W + 1, q + 1, q + W + 2, q + W + 1]:
				tool.add_index(k)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _ticking()
	node.position = at
	node.rotation.y = turn
	_room.add_child(node)


static func _ticking() -> ShaderMaterial:
	if not Props._surfaces.has("ticking"):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/rooms/ticking.gdshader")
		Props._surfaces["ticking"] = mat
	return Props._surfaces["ticking"]
