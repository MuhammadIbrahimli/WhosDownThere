extends "res://scripts/rooms/room_kit.gd"
# Everything off the main axis, laid out after the norms in docs/REAL_FACTS.md:
# emergency exit, filter room, first-aid post, control post, washroom, compartment 4, generator room.

const STALL := Color(0.46, 0.55, 0.4)
const YELLOW := Color(1.0, 0.74, 0.16)
const WATER := Color(0.2, 0.46, 0.28)


func _ready() -> void:
	_exit_shaft()
	_gallery()
	_filters()
	_first_aid()
	_control()
	_washroom()
	_compartment()
	_generator()


func _exit_shaft() -> void:
	# Head of the emergency exit: a low concrete booth with louvres, 0.9 by 1.3 m inside.
	_section("exit_shaft")
	var old := Props.surface("concrete_floor_damaged_01", {"tile": 0.33, "floor_y": 4.0, "damp": 0.9, "grime": 0.75, "tint": Color(0.6, 0.61, 0.59)})
	for side: int in [-1, 1]:
		_slab(Vector3(4.3 + side * 0.525, 4.12, 44.15), Vector3(0.15, 0.3, 1.6), old, true)
		_slab(Vector3(4.3 + side * 0.525, 5.13, 44.15), Vector3(0.15, 0.26, 1.6), old)
		for z: float in [43.52, 44.78]:
			_slab(Vector3(4.3 + side * 0.525, 4.63, z), Vector3(0.15, 0.76, 0.34), old)
		_solid(Vector3(4.3 + side * 0.525, 4.6, 44.15), Vector3(0.15, 1.3, 1.6))
		_louvre(Vector3(4.3 + side * 0.53, 4.62, 44.15), Vector3(side, 0, 0), 0.92)
	_slab(Vector3(4.3, 4.63, 43.42), Vector3(1.2, 1.26, 0.15), old, true)
	_slab(Vector3(4.3, 4.12, 44.88), Vector3(1.2, 0.3, 0.15), old)
	_slab(Vector3(4.3, 5.13, 44.88), Vector3(1.2, 0.26, 0.15), old)
	for side: int in [-1, 1]:
		_slab(Vector3(4.3 + side * 0.45, 4.63, 44.88), Vector3(0.3, 0.76, 0.15), old)
	_solid(Vector3(4.3, 4.63, 44.88), Vector3(1.2, 1.26, 0.15))
	_slab(Vector3(4.3, 5.32, 44.15), Vector3(1.44, 0.13, 1.86), Props.surface("dirty_concrete", {"tile": 0.4, "snow": 0.75, "damp": 0.0, "tint": Color(0.5, 0.5, 0.5)}), true)
	# The front grille rusted off its bolts and lies in the grass.
	var fallen := Node3D.new()
	_room.add_child(fallen)
	fallen.position = Vector3(5.35, 4.03, 45.0)
	fallen.rotation = Vector3(-PI / 2 + 0.06, 0.5, 0.0)
	_louvre(Vector3.ZERO, Vector3.BACK, 0.62, fallen)
	_decal("t_bolt", Vector3(3.69, 4.6, 43.9) + Vector3(0.0, 0.0, 0.0), 0.34, Vector3.LEFT, 0.05).position.x = 3.69
	# Shaft with iron rungs.
	var raw := concrete(Color(0.56, 0.56, 0.54))
	for side: int in [-1, 1]:
		_slab(Vector3(4.3 + side * 0.525, 2.0, 44.15), Vector3(0.15, 4.0, 1.6), raw, true)
	_slab(Vector3(4.3, 2.0, 44.88), Vector3(0.9, 4.0, 0.15), raw, true)
	_slab(Vector3(4.3, 2.68, 43.42), Vector3(0.9, 2.66, 0.15), raw, true)
	for i: int in 9:
		var y := 1.55 + i * 0.31
		for side: int in [-1, 1]:
			_pipe(Vector3(4.3 + side * 0.17, y, 43.5), Vector3(4.3 + side * 0.17, y, 43.63), 0.011, iron())
		_pipe(Vector3(4.12, y, 43.63), Vector3(4.48, y, 43.63), 0.011, iron())
	_rubble(Vector3(4.55, 0.02, 44.5), Vector2(0.14, 0.2), 30, 201)
	_litter(AABB(Vector3(3.95, 0, 43.7), Vector3(0.7, 0, 1.0)), 6, ["pack_chips", "news", "pack_seeds"], 202)
	_bottle(Vector3(4.6, 0, 44.65), true, Color(0.22, 0.45, 0.2, 0.5), 203)


func _louvre(at: Vector3, face: Vector3, width: float, home: Node3D = null) -> void:
	var hub := Node3D.new()
	(home if home else _room).add_child(hub)
	hub.position = at
	hub.basis = Basis.looking_at(-face, Vector3.UP)
	for side: int in [-1, 1]:
		_slab(Vector3(side * width / 2, 0, 0), Vector3(0.035, 0.76, 0.05), iron(), false, Vector3.ZERO, hub)
		_slab(Vector3(0, side * 0.37, 0), Vector3(width, 0.035, 0.05), iron(), false, Vector3.ZERO, hub)
	for i: int in 8:
		_slab(Vector3(0, -0.3 + i * 0.086, 0), Vector3(width, 0.004, 0.075), iron(), false, Vector3(0.7, 0, 0), hub)


func _gallery() -> void:
	# The crawlway: 0.9 by 1.3 m, bare concrete, a dead cable along the wall.
	_section("gallery")
	var raw := concrete(Color(0.62, 0.62, 0.6))
	_slab(Vector3(4.3, -0.1, 38.95), Vector3(1.2, 0.2, 11.7), ground(1.0), true)
	_slab(Vector3(4.3, 1.4, 38.35), Vector3(1.2, 0.2, 10.3), raw, true)
	for side: int in [-1, 1]:
		_slab(Vector3(4.3 + side * 0.525, 0.65, 38.35), Vector3(0.15, 1.3, 10.3), raw, true)
		_rubble(Vector3(4.3 + side * 0.36, 0, 38.0), Vector2(0.08, 4.6), 70, 210 + side)
	for i: int in 5:
		# Joints between the precast sections let the damp through.
		_pipe(Vector3(4.71, 1.16, 34.6 + i * 2.0), Vector3(4.76, 1.16, 34.6 + i * 2.0), 0.02, iron())
	_cable([Vector3(4.71, 1.14, 33.3), Vector3(4.71, 1.14, 34.6), Vector3(4.71, 1.14, 36.6), Vector3(4.71, 1.14, 38.6), Vector3(4.71, 0.5, 39.6)], 0.012, 0.05)
	_decal("m_arrow", Vector3(3.86, 0.8, 41.6), 0.3, Vector3.RIGHT, 0.06)
	_decal("t_vint", Vector3(4.74, 0.72, 42.7), 0.5, Vector3.LEFT, -0.04)
	_litter(AABB(Vector3(3.95, 0, 33.6), Vector3(0.7, 0, 9.2)), 12, ["pack_chips", "blank", "pack_seeds", "news"], 212)
	_bottle(Vector3(4.6, 0, 36.9), true, Color(0.7, 0.8, 0.85, 0.35), 213)
	# A child's mitten-sized scrap of cloth would be too much; an old sledge rope is enough.
	_cable([Vector3(4.05, 0.02, 35.2), Vector3(4.25, 0.02, 35.6), Vector3(4.1, 0.02, 36.1)], 0.008, 0.0, Color(0.3, 0.26, 0.2))


func _drum_column(at: Vector3, count: int) -> void:
	# Absorber columns: steel drums strapped one over another, yellow by the rules.
	var skin := paint(YELLOW, 0.3)
	for i: int in count:
		var y := 0.06 + i * 0.62
		_pipe(at + Vector3.UP * y, at + Vector3.UP * (y + 0.56), 0.27, skin)
		for k: float in [0.01, 0.19, 0.37, 0.55]:
			_pipe(at + Vector3.UP * (y + k - 0.011), at + Vector3.UP * (y + k + 0.011), 0.282, skin)
		_pipe(at + Vector3.UP * (y + 0.55), at + Vector3.UP * (y + 0.63), 0.1, iron())
	_pipe(at + Vector3.UP * (0.06 + count * 0.62), Vector3(at.x, 2.45, at.z), 0.1, skin)


func _filters() -> void:
	_section("filters")
	var tone := paintwork(Color(0.42, 0.5, 0.44), 1.5, 0.45)
	_floor(1.98, 7.2, 23.9, 27.9, 0.5)
	_floor(3.3, 7.2, 27.9, 33.0, 0.7)
	_wall_x(23.81, 1.98, 7.2, tone)
	_wall_z(7.29, 23.72, 33.18, tone)
	_wall_z(3.24, 27.9, 33.0, tone, [], 0.12)
	_wall_x(27.96, 1.98, 3.3, tone, [], 0.12)
	# Tunnel mouth with its shutter thrown open.
	_slab(Vector3(3.53, 1.5, 33.09), Vector3(0.64, 3, 0.18), tone, true)
	_slab(Vector3(5.98, 1.5, 33.09), Vector3(2.46, 3, 0.18), tone, true)
	_slab(Vector3(4.3, 2.15, 33.09), Vector3(0.9, 1.7, 0.18), tone, true)
	var grey := grey_steel()
	for side: int in [-1, 1]:
		_slab(Vector3(4.3 + side * 0.47, 0.67, 33.05), Vector3(0.07, 1.34, 0.28), grey)
	_slab(Vector3(4.3, 1.33, 33.05), Vector3(1.0, 0.07, 0.28), grey)
	var leaf := Node3D.new()
	_room.add_child(leaf)
	leaf.position = Vector3(4.82, 0.68, 32.9)
	leaf.rotation.y = 0.16
	_slab(Vector3(0.45, 0, 0), Vector3(0.92, 1.3, 0.07), grey, false, Vector3.ZERO, leaf)
	for y: float in [-0.5, 0.0, 0.5]:
		_slab(Vector3(0.45, y, -0.05), Vector3(0.9, 0.07, 0.05), grey, false, Vector3.ZERO, leaf)
	_wheel(Vector3(0.5, 0.0, -0.06), 0.15, Vector3.FORWARD, iron(), leaf)
	_solid(Vector3(5.28, 0.68, 32.85), Vector3(0.95, 1.36, 0.16))
	_decal("n_exit", Vector3(4.3, 1.62, 32.99), 0.9, Vector3.FORWARD, 0.01)
	_decal("m_arrow", Vector3(3.6, 1.35, 32.99), 0.3, Vector3.FORWARD, 0.1)
	# Two rows of absorbers under one yellow header.
	for i: int in 5:
		var z := 28.55 + i * 0.68
		_drum_column(Vector3(6.75, 0, z), 3 if i != 3 else 2)
		_solid(Vector3(6.75, 1.0, z), Vector3(0.56, 2.0, 0.6))
	_pipe(Vector3(6.75, 2.52, 28.1), Vector3(6.75, 2.52, 31.7), 0.15, paint(YELLOW, 0.25))
	_pipe(Vector3(6.75, 2.52, 28.1), Vector3(5.0, 2.52, 28.1), 0.15, paint(YELLOW, 0.25))
	for spot: Array in [[Vector3(5.75, 0.28, 31.9), 0.7], [Vector3(6.05, 0.28, 32.45), 1.9]]:
		# Drums somebody rolled out for scrap and gave up on.
		var hub := Node3D.new()
		_room.add_child(hub)
		hub.position = spot[0]
		hub.rotation = Vector3(0, spot[1], PI / 2)
		_pipe(Vector3.DOWN * 0.28, Vector3.UP * 0.28, 0.27, paint(YELLOW, 0.42), hub)
		for k: float in [-0.27, -0.09, 0.09, 0.27]:
			_pipe(Vector3.UP * (k - 0.011), Vector3.UP * (k + 0.011), 0.282, paint(YELLOW, 0.42), hub)
	_solid(Vector3(5.9, 0.28, 32.2), Vector3(0.9, 0.56, 0.9))
	# White supply duct to the rooms, dust filters in the wall, valves.
	var white := paint(Color(0.86, 0.88, 0.86), 0.2)
	_pipe(Vector3(4.6, 2.55, 24.1), Vector3(4.6, 2.55, 27.6), 0.18, white)
	_pipe(Vector3(4.6, 2.55, 25.4), Vector3(2.0, 2.55, 25.4), 0.16, white)
	_pipe(Vector3(4.6, 1.3, 24.6), Vector3(4.6, 2.55, 24.6), 0.14, white)
	_wheel(Vector3(4.6, 1.75, 24.74), 0.13, Vector3.BACK, paint(Color(0.7, 0.1, 0.08)))
	for i: int in 3:
		var x := 5.5 + i * 0.56
		_slab(Vector3(x, 1.25, 23.93), Vector3(0.52, 0.52, 0.07), grey)
		_slab(Vector3(x, 1.25, 23.97), Vector3(0.44, 0.44, 0.01), Props.plain(Color(0.1, 0.09, 0.08), 0.95))
		for k: int in 6:
			_slab(Vector3(x, 1.06 + k * 0.076, 23.98), Vector3(0.44, 0.006, 0.006), iron())
	_slab(Vector3(5.6, 0.14, 24.55), Vector3(0.52, 0.52, 0.07), grey, false, Vector3(-1.2, 0.4, 0))
	_decal("st_fvu", Vector3(3.31, 1.95, 30.6), 0.5, Vector3.RIGHT)
	_decal("p_vent", Vector3(3.31, 1.6, 29.3), 0.56, Vector3.RIGHT, 0.02)
	_decal("n_fvk", Vector3(1.99, 2.25, 26.2), 0.5, Vector3.RIGHT)
	Props.put(_room, "worn_metal_rack", Vector3(3.68, 0, 28.6), PI / 2, 1.0)
	_solid(Vector3(3.65, 0.95, 28.6), Vector3(0.6, 1.9, 0.95))
	Props.put(_room, "old_gas_mask", Vector3(3.7, 1.36, 28.4), PI / 2, 0.8).rotation = Vector3(-PI / 2, PI / 2, 0)
	Props.put(_room, "metal_jerrycan_green", Vector3(3.68, 0.18, 28.75), 1.4, 0.8)
	Props.put(_room, "rubber_boots", Vector3(3.55, 0, 27.65), 2.2, 1.0, "rubber_boots_dirty_l")
	Props.put(_room, "rubber_boots", Vector3(3.8, 0, 27.6), 2.6, 1.0, "rubber_boots_dirt_r")
	_rubble(Vector3(5.6, 0, 24.3), Vector2(1.4, 0.3), 70, 221)
	_litter(AABB(Vector3(3.6, 0, 24.3), Vector3(2.9, 0, 8.2)), 26, ["blank", "form", "news", "blank"], 222)
	_lamp(Vector3(5.0, 2.9, 30.2), WARM, 1.9, 6.4, 0.4)
	_lamp(Vector3(3.4, 2.9, 26.2), COLD, 1.1, 5.0, 0.0, false, false)


func _tiles(x0: float, x1: float, z: float, face: float, tone: Color) -> void:
	# Tiled dado with a few squares missing.
	_rng.seed = int(x0 * 10 + z * 7)
	var spots: Array[Transform3D] = []
	for row: int in 10:
		for i: int in int((x1 - x0) / 0.152):
			if _rng.randf() < 0.05 + 0.1 * float(row < 1):
				continue
			spots.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.006, 0.006), _rng.randf_range(-0.006, 0.006), 0)), Vector3(x0 + 0.076 + i * 0.152, 0.09 + row * 0.152, z + face * 0.006)))
	var pile := MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	var tile := BoxMesh.new()
	tile.size = Vector3(0.147, 0.147, 0.012)
	pile.mesh = tile
	pile.instance_count = spots.size()
	for i: int in spots.size():
		pile.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = pile
	node.material_override = Props.surface("dirty_concrete", {"tile": 0.7, "relief": 0.15, "gloss": 0.7, "damp": 0.6, "grime": 0.5, "tint": tone})
	_room.add_child(node)


func _first_aid() -> void:
	_section("first_aid")
	var tone := paintwork(Color(0.66, 0.72, 0.7), 1.6, 0.35)
	_floor(1.98, 6.4, 19.2, 23.72, 0.35)
	_wall_z(6.49, 19.1, 23.81, tone)
	_wall_x(23.66, 1.98, 6.4, tone, [], 0.12)
	_wall_x(19.1, 1.98, 6.4, tone)
	_tiles(2.0, 6.38, 23.6, -1.0, Color(0.78, 0.86, 0.88))
	_doorway(Vector3(1.89, 0, 22.35), true, 0.9, 1.95, -1.75, "n_med")
	# Iron beds, one bare, one with a striped mattress.
	for i: int in 2:
		Props.put(_room, "old_bed_frame", Vector3(5.85, 0, 20.4 + i * 2.2), 0.02 * i, 0.95)
		_solid(Vector3(5.85, 0.28, 20.4 + i * 2.2), Vector3(0.85, 0.56, 1.9))
	_slab(Vector3(5.86, 0.52, 20.42), Vector3(0.78, 0.09, 1.7), preload("res://scripts/rooms/bunks.gd")._ticking())
	Props.put(_room, "wooden_stool_01", Vector3(4.9, 0, 21.2), 0.7)
	_slab(Vector3(2.95, 0.74, 19.52), Vector3(1.2, 0.035, 0.55), paint(Color(0.8, 0.82, 0.8), 0.2))
	for x: float in [2.4, 3.5]:
		for z: float in [19.29, 19.75]:
			_pipe(Vector3(x, 0, z), Vector3(x, 0.72, z), 0.014, iron())
	_solid(Vector3(2.95, 0.38, 19.52), Vector3(1.2, 0.74, 0.55))
	Props.put(_room, "pot_enamel_01", Vector3(2.62, 0.76, 19.5), 0.6, 1.0, "pot_enamel_01_base")
	_decal("p_aid", Vector3(3.0, 1.75, 19.2), 0.56, Vector3.BACK, 0.02)
	_decal("p_mask", Vector3(3.7, 1.75, 19.2), 0.56, Vector3.BACK, -0.01)
	# Folding stretcher against the wall.
	for x: float in [4.35, 4.85]:
		_pipe(Vector3(x, 0.03, 19.45), Vector3(x, 1.95, 19.25), 0.02, planks(Color(0.8, 0.7, 0.55)))
	_slab(Vector3(4.6, 0.98, 19.36), Vector3(0.5, 1.5, 0.012), Props.surface("dirty_concrete", {"tile": 2.2, "relief": 0.3, "damp": 0.0, "grime": 0.6, "tint": Color(0.34, 0.36, 0.25)}), false, Vector3(-0.105, 0, 0))
	for i: int in 9:
		# Phials somebody shook out of the cabinet.
		var at := Vector3(3.2 + 0.35 * sin(i * 3.1), 0.012, 22.6 + 0.4 * cos(i * 1.7))
		_pipe(at, at + Vector3(cos(i * 2.0), 0, sin(i * 2.0)) * 0.05, 0.011, Props.plain(Color(0.42, 0.26, 0.1), 0.15))
	_litter(AABB(Vector3(2.3, 0, 19.9), Vector3(2.8, 0, 3.4)), 16, ["blank", "form", "blank"], 231)
	_rubble(Vector3(6.1, 0, 23.3), Vector2(0.2, 0.2), 24, 232)
	_lamp(Vector3(4.2, 2.9, 21.5), COLD, 1.8, 6.0, 0.7, true)


func _control() -> void:
	_section("control")
	var tone := paintwork(Color(0.28, 0.38, 0.46), 1.5, 0.35)
	_floor(1.98, 6.4, 14.2, 19.0, 0.25)
	_wall_z(6.49, 14.02, 19.1, tone, [[18.2, 0.95, 1.98]])
	_wall_x(14.11, 1.98, 6.4, tone)
	_doorway(Vector3(1.89, 0, 17.75), true, 0.9, 1.95, -1.35, "n_hq")
	_solid(Vector3(5.75, 0.4, 16.2), Vector3(0.92, 0.79, 2.0))
	Props.put(_room, "SchoolChair_01", Vector3(4.75, 0, 16.0), PI / 2 + 0.3, 0.95)
	Props.put(_room, "SchoolChair_01", Vector3(3.2, 0, 14.75), 0.4, 0.95)
	Props.put(_room, "metal_trash_can", Vector3(2.3, 0, 18.65), 0.3, 0.6, "metal_trash_can_rust")
	Props.put(_room, "worn_metal_rack", Vector3(2.75, 0, 14.55), 0, 1.0)
	_solid(Vector3(2.75, 0.95, 14.55), Vector3(0.95, 1.9, 0.6))
	for i: int in 6:
		Props.put(_room, "binder_notebook", Vector3(2.42 + i * 0.05, 0.92, 14.5), PI / 2, 1.0, "binder_notebook_closed").rotation.z = PI / 2
	Props.put(_room, "book_encyclopedia_set_01", Vector3(2.9, 1.36, 14.6), 0.2, 0.9, "book_encyclopedia_set_01_book05").rotation.z = PI / 2
	_slab(Vector3(6.38, 1.72, 16.2), Vector3(0.03, 1.02, 1.5), planks(Color(0.62, 0.5, 0.36)))
	_decal("map", Vector3(6.36, 1.72, 16.2), 1.36, Vector3.LEFT)
	_decal("p_siren", Vector3(4.1, 1.75, 14.21), 0.56, Vector3.BACK, 0.02)
	_decal("st_smoke", Vector3(5.4, 2.4, 14.21), 1.2, Vector3.BACK)
	_decal("form", Vector3(5.55, 0.795, 15.75), 0.2, Vector3.UP, 0.5)
	_decal("blank", Vector3(5.85, 0.796, 15.5), 0.2, Vector3.UP, -0.3)
	_litter(AABB(Vector3(2.6, 0, 15.1), Vector3(3.2, 0, 3.5)), 30, ["blank", "form", "blank", "news"], 241)
	_lamp(Vector3(4.2, 2.86, 16.5), WARM, 1.9, 6.0, 0.25)


func _washroom() -> void:
	# Lime-green cabins down one side, basins down the other; half the basins are on the floor.
	_section("washroom")
	var tone := paintwork(Color(0.45, 0.52, 0.42), 1.4, 0.5)
	_floor(-6.6, -1.98, 18.9, 23.6, 1.0)
	_wall_z(-6.69, 18.72, 23.78, tone)
	_wall_x(18.81, -6.6, -1.98, tone)
	_wall_x(23.69, -6.6, -1.98, tone)
	_doorway(Vector3(-1.89, 0, 21.6), true, 0.9, 1.95, 1.5, "n_wc", -1)
	var stall := paint(STALL, 0.2)
	for i: int in 6:
		var z := 19.0 + i * 0.9
		_slab(Vector3(-5.95, 1.05, z), Vector3(1.28, 1.7, 0.03), stall, true)
		_slab(Vector3(-5.3, 1.0, z), Vector3(0.05, 2.0, 0.05), stall)
		if i == 5:
			break
		# Doors: shut, ajar, or torn off and leaning.
		var leaf := Node3D.new()
		_room.add_child(leaf)
		leaf.position = Vector3(-5.29, 1.05, z + 0.05)
		var pose: Array = [[1.9, 0.0], [0.35, 0.0], [0.0, 0.0], [2.4, 0.0], [0.7, 0.0]][i]
		if i == 3:
			leaf.position = Vector3(-5.12, 0.82, z + 0.1)
			leaf.rotation = Vector3(0, 0.12, 0.28)
		else:
			leaf.rotation.y = pose[0]
		_slab(Vector3(0, 0, 0.4), Vector3(0.03, 1.6, 0.78), stall, false, Vector3.ZERO, leaf)
		if i == 2:
			_solid(Vector3(-5.29, 1.05, z + 0.45), Vector3(0.05, 1.7, 0.8))
		# Squat pan and its cistern pipe (black by the rules).
		_slab(Vector3(-6.05, 0.06, z + 0.45), Vector3(0.62, 0.12, 0.46), Props.plain(Color(0.62, 0.6, 0.54), 0.35))
		_slab(Vector3(-6.02, 0.125, z + 0.45), Vector3(0.34, 0.012, 0.16), Props.plain(Color(0.02, 0.018, 0.015), 0.4))
		_pipe(Vector3(-6.52, 0.1, z + 0.45), Vector3(-6.52, 1.9, z + 0.45), 0.022, paint(WATER))
	_pipe(Vector3(-6.45, 2.1, 18.95), Vector3(-6.45, 2.1, 23.55), 0.05, paint(WATER))
	_pipe(Vector3(-6.4, 0.12, 18.95), Vector3(-6.4, 0.12, 23.55), 0.07, Props.plain(Color(0.05, 0.05, 0.05), 0.5))
	var china := Props.plain(Color(0.72, 0.7, 0.64), 0.25)
	for i: int in 3:
		var x := -4.3 + i * 0.78
		if i == 1:
			_basin(Vector3(x + 0.2, 0.12, 22.95), Vector3(0.5, 0.6, 0.35), china)
		else:
			_basin(Vector3(x, 0.8, 23.36), Vector3.ZERO, china)
			_pipe(Vector3(x, 0, 23.5), Vector3(x, 0.72, 23.44), 0.022, Props.plain(Color(0.05, 0.05, 0.05), 0.5))
		_pipe(Vector3(x, 1.05, 23.58), Vector3(x, 1.05, 23.42), 0.012, iron())
	_pipe(Vector3(-4.7, 1.05, 23.57), Vector3(-2.1, 1.05, 23.57), 0.018, paint(WATER))
	# Only the plaster patches are left where the mirror was glued.
	for spot: Vector3 in [Vector3(-4.2, 1.85, 23.595), Vector3(-2.8, 1.85, 23.595), Vector3(-4.2, 1.4, 23.595), Vector3(-2.8, 1.4, 23.595)]:
		_slab(spot, Vector3(0.11, 0.09, 0.008), Props.plain(Color(0.55, 0.53, 0.47), 0.95))
	_rubble(Vector3(-3.4, 0, 22.8), Vector2(0.6, 0.4), 40, 251, china)
	Props.put(_room, "wooden_bucket_01", Vector3(-2.35, 0, 19.3), 0.3, 0.9)
	Props.put(_room, "wooden_broom", Vector3(-2.12, 0.12, 19.9), 0.2).rotation = Vector3(0, PI / 2, 0.12)
	_litter(AABB(Vector3(-5.0, 0, 19.2), Vector3(2.7, 0, 4.0)), 14, ["news", "blank", "pack_seeds"], 252)
	_lamp(Vector3(-3.8, 2.9, 21.2), COLD, 1.3, 5.6, 1.4)


func _basin(at: Vector3, turn: Vector3, china: Material) -> void:
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation = turn
	_slab(Vector3(0, -0.08, 0), Vector3(0.44, 0.03, 0.32), china, false, Vector3.ZERO, hub)
	for s: int in [-1, 1]:
		_slab(Vector3(s * 0.235, 0, 0), Vector3(0.035, 0.17, 0.38), china, false, Vector3.ZERO, hub)
		_slab(Vector3(0, 0, s * 0.175), Vector3(0.5, 0.17, 0.035), china, false, Vector3.ZERO, hub)
	_slab(Vector3(0, -0.06, 0), Vector3(0.06, 0.012, 0.06), Props.plain(Color(0.05, 0.04, 0.03), 0.4), false, Vector3.ZERO, hub)


func _compartment() -> void:
	# Compartment 4 is on no list. Bricked up, and the bricks lie on the wrong side.
	_section("compartment")
	var tone := paintwork(Color(0.4, 0.24, 0.17), 1.45, 0.3)
	_floor(-6.8, -1.98, 23.9, 27.8, 0.15, Color(0.7, 0.7, 0.68))
	_wall_z(-6.89, 23.72, 27.98, tone)
	_wall_x(23.84, -6.8, -1.98, tone, [], 0.12)
	_wall_x(27.8, -6.8, -1.98, tone)
	_wall_z(-2.41, 23.9, 27.71, tone, [[26.1, 1.1, 2.1]], 0.2)
	_bricks(Vector3(-2.41, 0, 26.1), Vector2(1.1, 2.1), Vector3.RIGHT, 260, Rect2(0.14, 0, 0.8, 1.16))
	_solid(Vector3(-2.41, 1.66, 26.1), Vector3(0.2, 0.9, 1.1))
	_solid(Vector3(-2.41, 1.0, 25.62), Vector3(0.2, 2.0, 0.14))
	_solid(Vector3(-2.41, 1.0, 26.6), Vector3(0.2, 2.0, 0.1))
	for s: int in [-1, 1]:
		_slab(Vector3(-2.1, 1.0, 26.1 + s * 0.5), Vector3(0.44, 2.05, 0.09), concrete(), true)
	_slab(Vector3(-2.1, 2.55, 26.1), Vector3(0.44, 0.95, 1.1), concrete(), true)
	_rng.seed = 262
	for i: int in 22:
		_slab(Vector3(_rng.randf_range(-2.3, -1.95), 0.035 + 0.066 * (i % 3), 26.1 + _rng.randf_range(-0.42, 0.42)), Vector3(0.25, 0.065, 0.12), Props.surface("dirty_concrete", {"tile": 0.9, "damp": 0.3, "grime": 0.55, "tint": Color(0.82, 0.78, 0.72)}), false, Vector3(_rng.randf_range(-0.1, 0.1), _rng.randf() * PI, _rng.randf_range(-0.12, 0.12)))
	_decal("tally", Vector3(-6.79, 1.55, 25.8), 2.3, Vector3.RIGHT)
	_decal("n_4", Vector3(-4.6, 2.2, 23.91), 0.4, Vector3.BACK)
	# A table for the one who calls the roll.
	_slab(Vector3(-6.2, 0.74, 25.8), Vector3(0.6, 0.035, 1.1), planks(Color(0.7, 0.58, 0.42)))
	for x: float in [-6.44, -5.96]:
		for z: float in [25.32, 26.28]:
			_slab(Vector3(x, 0.36, z), Vector3(0.05, 0.73, 0.05), planks(Color(0.6, 0.5, 0.38)))
	_solid(Vector3(-6.2, 0.36, 25.8), Vector3(0.6, 0.72, 1.1))
	Props.put(_room, "vintage_oil_lamp", Vector3(-6.3, 0.76, 25.42), 0.4, 0.6)
	_litter(AABB(Vector3(-6.0, 0, 24.2), Vector3(3.2, 0, 3.2)), 8, ["form", "blank"], 263)
	_lamp(Vector3(-4.7, 2.88, 25.8), WARM, 1.2, 5.4, 0.9)


func _generator() -> void:
	_section("generator")
	var tone := paintwork(Color(0.32, 0.36, 0.34), 1.5, 0.5)
	# The way in is a lock of its own: two doors with a pocket between them.
	_slab(Vector3(2.1, -0.1, -5.7), Vector3(1.4, 0.2, 1.3), ground(0.3), true)
	_slab(Vector3(2.1, 2.1, -5.7), Vector3(1.4, 0.2, 1.3), concrete(), true)
	for s: int in [-1, 1]:
		_slab(Vector3(2.1 + s * 0.6, 1.0, -5.7), Vector3(0.2, 2.1, 1.3), concrete(), true)
	_doorway(Vector3(2.1, 0, -5.02), false, 0.95, 2.0, 1.75, "n_des")
	_doorway(Vector3(2.1, 0, -6.4), false, 0.95, 2.0, 1.55, "", -1)
	_floor(-1.0, 5.4, -11.2, -6.3, 0.6, Color(0.55, 0.55, 0.54))
	_wall_x(-6.39, -1.0, 5.4, tone, [[2.1, 1.0, 2.0]])
	_wall_x(-11.29, -1.18, 5.58, tone)
	_wall_z(-1.09, -11.2, -6.3, tone)
	_wall_z(5.49, -11.2, -6.3, tone)
	# Diesel on its plinth: too heavy to steal, stripped of everything that unscrews.
	_slab(Vector3(1.6, 0.11, -9.2), Vector3(1.2, 0.22, 3.0), concrete(Color(0.5, 0.5, 0.49)), true)
	_diesel(Vector3(1.6, 0.22, -9.2))
	_solid(Vector3(1.6, 0.8, -9.2), Vector3(1.0, 1.2, 2.7))
	# Fuel tank, yellow; exhaust lagging; day tank valves.
	_pipe(Vector3(4.75, 1.75, -10.7), Vector3(4.75, 1.75, -9.0), 0.36, paint(YELLOW, 0.35))
	for z: float in [-10.4, -9.3]:
		_slab(Vector3(4.75, 0.7, z), Vector3(0.6, 1.4, 0.06), grey_steel())
	_solid(Vector3(4.75, 1.05, -9.85), Vector3(0.75, 2.1, 1.75))
	_pipe(Vector3(4.45, 1.5, -9.0), Vector3(2.0, 0.5, -8.6), 0.012, iron())
	Props.put(_room, "metal_jerrycan_green", Vector3(4.0, 0, -7.0), 0.8, 1.0)
	Props.put(_room, "metal_jerrycan_green", Vector3(4.42, 0.09, -6.85), 0.2, 1.0).rotation = Vector3(PI / 2, 0.3, 0)
	Props.put(_room, "Barrel_01", Vector3(4.95, 0, -7.5), 0.3, 1.0)
	_solid(Vector3(4.95, 0.45, -7.5), Vector3(0.56, 0.9, 0.56))
	Props.put(_room, "old_tyre", Vector3(-0.6, 0.29, -10.85), 0, 0.95).rotation.x = -0.2
	_decal("st_smoke", Vector3(5.39, 2.35, -8.2), 1.3, Vector3.LEFT)
	_decal("danger", Vector3(-0.99, 1.75, -9.6), 0.5, Vector3.RIGHT, -0.02)
	_litter(AABB(Vector3(-0.6, 0, -10.8), Vector3(5.4, 0, 4.0)), 24, ["blank", "form", "news"], 271)
	_rubble(Vector3(0.0, 0, -10.6), Vector2(0.7, 0.4), 60, 272)
	_lamp(Vector3(2.8, 2.88, -7.6), COLD, 1.9, 6.6, 0.4, true)


func _diesel(at: Vector3) -> void:
	# A six-cylinder block, radiator with fan and the generator drum on one frame.
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	var green := paint(Color(0.36, 0.46, 0.38), 0.5)
	var bare := iron()
	for s: int in [-1, 1]:
		_slab(Vector3(s * 0.3, 0.06, 0), Vector3(0.09, 0.12, 2.7), bare, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0.42, 0.2), Vector3(0.44, 0.6, 1.25), green, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0.17, 0.2), Vector3(0.34, 0.16, 1.15), bare, false, Vector3.ZERO, hub)
	for i: int in 6:
		var z := -0.3 + i * 0.2
		_slab(Vector3(0, 0.79, z), Vector3(0.36, 0.14, 0.17), bare, false, Vector3.ZERO, hub)
		_pipe(Vector3(-0.2, 0.74, z), Vector3(-0.31, 0.7, z), 0.03, bare, hub)
		_pipe(Vector3(0.1, 0.86, z), Vector3(0.27, 0.62, z), 0.006, Props.plain(Color(0.5, 0.42, 0.2), 0.4, 0.8), hub)
	_pipe(Vector3(-0.33, 0.7, -0.38), Vector3(-0.33, 0.7, 0.78), 0.055, bare, hub)
	_pipe(Vector3(-0.33, 0.7, -0.3), Vector3(-0.33, 2.2, -0.3), 0.05, bare, hub)
	_pipe(Vector3(-0.33, 2.2, -0.3), Vector3(-2.5, 2.45, -0.3), 0.05, bare, hub)
	_slab(Vector3(0.28, 0.5, 0.25), Vector3(0.12, 0.2, 0.55), bare, false, Vector3.ZERO, hub)
	_pipe(Vector3(0, 0.45, -0.45), Vector3(0, 0.45, -1.2), 0.3, green, hub)
	for z: float in [-0.5, -0.82, -1.15]:
		_pipe(Vector3(0, 0.45, z - 0.02), Vector3(0, 0.45, z + 0.02), 0.32, bare, hub)
	_slab(Vector3(0, 0.62, 1.12), Vector3(0.82, 0.9, 0.12), paint(Color(0.42, 0.6, 0.5), 0.4), false, Vector3.ZERO, hub)
	_pipe(Vector3(0, 0.62, 1.17), Vector3(0, 0.62, 1.2), 0.34, Props.plain(Color(0.02, 0.02, 0.02), 0.9), hub)
	_pipe(Vector3(0, 0.62, 1.18), Vector3(0, 0.62, 1.25), 0.06, bare, hub)
	for i: int in 6:
		var a := i * PI / 3
		_slab(Vector3(cos(a) * 0.18, 0.62 + sin(a) * 0.18, 1.225), Vector3(0.24, 0.1, 0.006), bare, false, Vector3(0, 0, a) + Vector3(0.4, 0, 0) * 0.0, hub)
	for i: int in 3:
		var ring := TorusMesh.new()
		ring.outer_radius = 0.345 - i * 0.09
		ring.inner_radius = ring.outer_radius - 0.008
		var node := MeshInstance3D.new()
		node.mesh = ring
		node.material_override = bare
		node.position = Vector3(0, 0.62, 1.26)
		node.rotation.x = PI / 2
		hub.add_child(node)
	for s: int in [-1, 1]:
		_cable([at + Vector3(s * 0.1, 0.7, -1.0), at + Vector3(s * 0.5, 0.05, -1.4), at + Vector3(-2.0, 0.02, -1.5 + s * 0.1)], 0.014, 0.06)
