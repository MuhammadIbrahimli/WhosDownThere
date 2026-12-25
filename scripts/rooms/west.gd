extends "res://scripts/rooms/room_kit.gd"
# The big western block: two crossings, a long gallery, the civil defence classroom, the sleeping
# compartment for two hundred, the gym lads made in the nineties, and the drainage pump room.

const WEST := -19.6
const INNER := -9.78
const BLUE := Color(0.24, 0.36, 0.45)
const OCHRE := Color(0.5, 0.42, 0.26)
const GREEN := Color(0.2, 0.34, 0.25)


func _ready() -> void:
	_crossings()
	_gallery()
	_class()
	_dorm()
	_gym()
	_pump_room()


func _crossings() -> void:
	# Two short ways through the solid ground between the blocks, so nobody has to walk back the same road.
	for data: Array in [["cross_north", 32.7, -3.0], ["cross_south", 9.49, -4.5]]:
		_section(data[0])
		var z: float = data[1]
		var tone := paintwork(GREEN, 1.45, 0.45)
		_floor(-7.4, data[2], z - 0.65, z + 0.65, 0.6)
		_wall_x(z - 0.74, -7.22, data[2] - 0.18, tone)
		_wall_x(z + 0.74, -7.22, data[2] - 0.18, tone)
		_doorway(Vector3(data[2] - 0.09, 0, z), true, 0.95, 2.0, 1.45, "", -1)
		_pipe(Vector3(-7.2, 2.7, z - 0.45), Vector3(data[2] - 0.2, 2.7, z - 0.45), 0.09, paint(Color(0.86, 0.88, 0.86), 0.2))
		_pipe(Vector3(-7.2, 2.45, z + 0.58), Vector3(data[2] - 0.2, 2.45, z + 0.58), 0.03, iron())
		_rubble(Vector3(-5.4, 0, z - 0.5), Vector2(1.4, 0.1), 40, int(z))
	_decal("n_west", Vector3(-3.0, 2.3, 32.7), 0.9, Vector3.RIGHT, 0.01)
	_decal("arrow_west", Vector3(-4.5, 2.3, 9.49), 1.05, Vector3.RIGHT, -0.015)


func _gallery() -> void:
	_section("gallery_west")
	var tone := paintwork(GREEN, 1.5, 0.5)
	_floor(-9.6, -7.4, 1.0, 33.5, 0.9)
	_wall_z(-7.31, 0.82, 33.68, tone, [[3.2, 0.95, 1.98], [9.49, 1.3, 2.4], [32.7, 1.3, 2.4]])
	_wall_z(-9.69, 0.82, 33.68, tone, [[6.0, 0.95, 1.98], [13.0, 0.95, 1.98], [20.2, 0.95, 1.98], [24.2, 0.95, 1.98], [30.8, 0.95, 1.98]])
	_wall_x(33.59, -9.78, -7.22, tone)
	# A hermetic partition halves the gallery; its leaf stands open since the last drill.
	_wall_x(17.0, -9.6, -7.4, tone, [[-8.5, 1.3, 2.1]], 0.24)
	for s: int in [-1, 1]:
		_slab(Vector3(-8.5 + s * 0.66, 1.05, 17.0), Vector3(0.09, 2.1, 0.34), grey_steel())
	_slab(Vector3(-8.5, 2.12, 17.0), Vector3(1.4, 0.08, 0.34), grey_steel())
	_slab(Vector3(-9.42, 1.05, 16.2), Vector3(0.1, 1.96, 1.24), grey_steel())
	for i: int in 4:
		_slab(Vector3(-9.35, 0.24 + i * 0.54, 16.2), Vector3(0.07, 0.07, 1.22), grey_steel())
	_wheel(Vector3(-9.34, 1.1, 16.1), 0.17, Vector3.RIGHT, iron())
	_solid(Vector3(-9.45, 1.05, 16.2), Vector3(0.2, 2.1, 1.26))
	# Lagged main, clean-air duct, cables: everything that feeds the compartments runs here.
	var wrap := Props.surface("worn_plaster_wall", {"tile": 1.4, "damp": 0.0, "grime": 0.4, "relief": 1.6, "tint": Color(0.62, 0.6, 0.54)})
	_pipe(Vector3(-9.2, 2.62, 1.1), Vector3(-9.2, 2.62, 33.4), 0.2, wrap)
	_pipe(Vector3(-7.72, 2.66, 1.1), Vector3(-7.72, 2.66, 33.4), 0.16, paint(Color(0.86, 0.88, 0.86), 0.25))
	_pipe(Vector3(-7.52, 2.36, 1.1), Vector3(-7.52, 2.36, 33.4), 0.045, paint(Color(0.2, 0.46, 0.28), 0.3))
	for i: int in 17:
		var z := 1.6 + i * 1.95
		_pipe(Vector3(-9.2, 2.62, z - 0.025), Vector3(-9.2, 2.62, z + 0.025), 0.215, iron())
		_pipe(Vector3(-7.72, 2.66, z - 0.02), Vector3(-7.72, 2.66, z + 0.02), 0.175, paint(Color(0.86, 0.88, 0.86), 0.25))
		if i % 2 == 0:
			_slab(Vector3(-8.5, 2.94, z + 0.4), Vector3(2.2, 0.12, 0.22), concrete(Color(0.66, 0.66, 0.65)))
	for z: float in [5.2, 12.1, 23.0, 28.6]:
		_pipe(Vector3(-9.2, 2.62, z), Vector3(-9.2, 2.62, z + 0.4), 0.203, iron())
	for i: int in 2:
		var y := 2.72 + i * 0.05
		_cable([Vector3(-8.7, y, 1.2), Vector3(-8.7, y, 8.0), Vector3(-8.7, y, 15.0), Vector3(-8.7, y, 22.0), Vector3(-8.7, y, 28.0), Vector3(-8.7, y, 33.2)], 0.011, 0.05 + i * 0.03)
	for data: Array in [[6.0, 0.95, 1.7, "n_6"], [13.0, 0.95, 1.35, "n_5"], [20.2, 0.95, 1.6, ""], [24.2, 0.95, 1.5, "n_class"], [30.8, 0.95, 1.75, ""]]:
		_doorway(Vector3(-9.69, 0, data[0]), true, 0.9, 1.95, data[2], data[3], -1)
	_doorway(Vector3(-7.31, 0, 3.2), true, 0.9, 1.95, -1.6, "n_pump")
	_decal("arrow_down", Vector3(-7.41, 1.95, 4.9), 0.95, Vector3.LEFT, 0.02)
	_decal("p_shelter", Vector3(-7.41, 1.62, 21.6), 0.54, Vector3.LEFT, 0.01)
	_decal("p_aid", Vector3(-7.41, 1.62, 22.3), 0.54, Vector3.LEFT, -0.015)
	_decal("p_mask", Vector3(-7.41, 1.62, 23.0), 0.54, Vector3.LEFT, 0.05)
	_decal("m_arrow", Vector3(-9.59, 1.3, 8.2), 0.34, Vector3.RIGHT, 0.05)
	_decal("scratch", Vector3(-7.41, 1.4, 14.2), 0.5, Vector3.LEFT, -0.03)
	# Benches where the queue for the compartments used to sit.
	for z: float in [26.4, 28.6]:
		_bench(Vector3(-7.62, 0, z), 1.7, 0.0)
	Props.put(_room, "old_tyre", Vector3(-7.62, 0.29, 7.2), PI / 2, 1.0).rotation.z = 0.2
	Props.put(_room, "cardboard_box_01", Vector3(-7.7, 0, 18.4), 0.2, 1.0)
	Props.put(_room, "metal_trash_can", Vector3(-7.72, 0, 24.9), 0.5, 0.75, "metal_trash_can_rust")
	_litter(AABB(Vector3(-9.3, 0, 1.6), Vector3(1.7, 0, 30.5)), 60, ["blank", "form", "news", "blank", "pack_chips", "pack_seeds"], 401)
	for s: int in [-1, 1]:
		_rubble(Vector3(-8.5 + s * 0.96, 0, 17.0), Vector2(0.12, 15.8), 170, 402 + s)
	_bottle(Vector3(-7.75, 0, 12.0), true, Color(0.25, 0.45, 0.2, 0.5), 404)
	_bottle(Vector3(-9.35, 0, 29.3), false, Color(0.32, 0.2, 0.06, 0.6), 405)
	_lamp(Vector3(-8.5, 2.86, 30.0), WARM, 1.6, 6.4, 0.3)
	_lamp(Vector3(-8.5, 2.86, 21.4), COLD, 1.5, 6.8, 0.8, true)
	_lamp(Vector3(-8.5, 2.86, 12.0), WARM, 1.5, 6.4, 0.2)
	_lamp(Vector3(-8.5, 2.86, 4.0), COLD, 1.3, 6.2, 1.2, true)


func _bench(at: Vector3, length: float, turn: float, tone := Color(0.66, 0.56, 0.44)) -> void:
	# Seats 0.45 m high, as the norms ask.
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation.y = turn
	for i: int in 3:
		_slab(Vector3(-0.13 + i * 0.13, 0.44, 0), Vector3(0.12, 0.03, length), planks(tone.darkened(0.06 * i)), false, Vector3.ZERO, hub)
	for s: int in [-1, 1]:
		_slab(Vector3(0, 0.21, s * (length / 2 - 0.15)), Vector3(0.36, 0.42, 0.04), steel(Color(0.5, 0.55, 0.5), 0.4), false, Vector3.ZERO, hub)
	var size := Vector3(0.4, 0.45, length) if absf(sin(turn)) < 0.5 else Vector3(length, 0.45, 0.4)
	_solid(at + Vector3.UP * 0.22, size)


# ---- compartment 1: classroom --------------------------------------------

func _class() -> void:
	_section("class")
	var tone := paintwork(BLUE, 1.45, 0.3)
	_floor(WEST, INNER, 22.4, 32.4, 0.25)
	_wall_z(WEST - 0.09, 22.22, 32.58, tone)
	_wall_x(22.31, WEST, INNER, tone)
	_wall_x(32.49, WEST, INNER, tone)
	# Load-bearing columns with a beam: spans this wide are never left without them.
	_columns([Vector3(-14.7, 0, 25.6), Vector3(-14.7, 0, 29.2)], 22.4, 32.4, tone)
	# Blackboard, chalk tray, teacher's table and the screen the filmstrips were shown on.
	_slab(Vector3(-19.55, 1.55, 25.4), Vector3(0.05, 1.15, 2.7), planks(Color(0.5, 0.36, 0.25)))
	_decal("chalkboard", Vector3(-19.52, 1.55, 25.4), 2.56, Vector3.RIGHT)
	_slab(Vector3(-19.47, 0.95, 25.4), Vector3(0.12, 0.025, 2.6), planks(Color(0.5, 0.36, 0.25)))
	_table(Vector3(-18.0, 0, 25.5), Vector2(0.7, 1.5), Color(0.72, 0.56, 0.4))
	_solid(Vector3(-18.0, 0.38, 25.5), Vector3(0.7, 0.76, 1.5))
	Props.put(_room, "SchoolChair_01", Vector3(-18.75, 0, 25.4), PI / 2 + 0.2, 0.95)
	# Four rows of school desks; some pushed aside, one on its back.
	for row: int in 4:
		for side: int in 2:
			if row == 2 and side == 1:
				continue
			var at := Vector3(-16.4 + row * 1.45 + 0.05 * sin(row * 4.0 + side), 0, 24.3 + side * 2.3 + 0.08 * cos(row * 3.0))
			if row > 0 and side == 0 and absf(at.x + 14.7) < 0.7:
				at.z -= 0.35
			_table(at, Vector2(0.5, 1.2), [Color(0.62, 0.5, 0.36), Color(0.5, 0.56, 0.48)][(row + side) % 2])
			_solid(at + Vector3.UP * 0.37, Vector3(0.5, 0.75, 1.2))
			for k: int in 2:
				if (row * 3 + side + k) % 5 == 0:
					continue
				Props.put(_room, "SchoolChair_01", at + Vector3(0.52, 0, -0.3 + k * 0.6), -PI / 2 + 0.25 * sin(row * 7.0 + k * 3.0 + side), 0.9)
	Props.put(_room, "SchoolChair_01", Vector3(-12.3, 0.3, 28.9), 0.6, 0.9).rotation = Vector3(-PI / 2, 0.6, 0)
	# The far half: benches in rows for those who would have sat here for two days.
	for i: int in 3:
		_bench(Vector3(-18.6 + i * 1.5, 0, 30.6), 2.6, 0.04 * sin(i * 2.0))
	# Tall cupboard with dummies' cloaks and training aids.
	_cupboard_shell(Vector3(-10.1, 0, 27.6))
	for data: Array in [["p_siren", 23.2], ["p_shelter", 24.0], ["p_mask", 24.8], ["p_aid", 25.6], ["p_vent", 26.4]]:
		_decal(data[0], Vector3(-11.4 - (data[1] - 23.2) * 1.02, 1.7, 22.41), 0.62, Vector3.BACK, 0.012 * sin(float(data[1]) * 9.0))
	_decal("p_rules", Vector3(-15.9, 1.65, 32.39), 0.6, Vector3.FORWARD, 0.03)
	_decal("st_class", Vector3(-12.7, 2.35, 32.39), 2.3, Vector3.FORWARD, 0.004)
	Props.put(_room, "medical_box", Vector3(-13.4, 0.75, 26.7), 0.8, 0.9)
	Props.put(_room, "book_encyclopedia_set_01", Vector3(-18.1, 0.755, 25.95), 0.5, 0.9, "book_encyclopedia_set_01_book03").rotation.z = PI / 2
	_litter(AABB(Vector3(-18.8, 0, 23.0), Vector3(8.4, 0, 8.6)), 60, ["blank", "form", "blank", "news", "note_list"], 411)
	_rubble(Vector3(-19.3, 0, 27.4), Vector2(0.2, 4.4), 70, 412)
	_rubble(Vector3(-11.6, 0, 31.8), Vector2(0.8, 0.3), 60, 413)
	_lamp(Vector3(-16.8, 2.88, 26.6), COLD, 1.9, 7.6, 0.3, true)
	_lamp(Vector3(-12.0, 2.88, 30.2), COLD, 1.4, 6.2, 1.3, true, false)


func _columns(spots: Array, z0: float, z1: float, tone: Material) -> void:
	for at: Vector3 in spots:
		_slab(at + Vector3.UP * 1.5, Vector3(0.4, 3.0, 0.4), tone, true)
		for y: float in [0.05, 2.9]:
			_slab(at + Vector3.UP * y, Vector3(0.5, 0.1, 0.5), concrete(Color(0.66, 0.66, 0.65)))
	var x: float = spots[0].x
	_slab(Vector3(x, 2.88, (z0 + z1) / 2), Vector3(0.34, 0.24, z1 - z0), concrete(Color(0.7, 0.7, 0.69)))


func _table(at: Vector3, size: Vector2, tone: Color) -> void:
	_slab(at + Vector3.UP * 0.74, Vector3(size.x, 0.028, size.y), planks(tone))
	var leg := steel(Color(0.45, 0.5, 0.47), 0.4)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_slab(at + Vector3(sx * (size.x / 2 - 0.04), 0.36, sz * (size.y / 2 - 0.05)), Vector3(0.028, 0.73, 0.028), leg)
	for sz: int in [-1, 1]:
		_slab(at + Vector3(0, 0.2, sz * (size.y / 2 - 0.05)), Vector3(size.x - 0.08, 0.025, 0.025), leg)


func _cupboard_shell(at: Vector3) -> void:
	# Carcass only: the door that opens is made in things.gd.
	var wood := planks(Color(0.55, 0.42, 0.3))
	for s: int in [-1, 1]:
		_slab(at + Vector3(0, 0.95, s * 0.45), Vector3(0.48, 1.9, 0.03), wood)
	for y: float in [0.06, 0.62, 1.14, 1.88]:
		_slab(at + Vector3(0, y, 0), Vector3(0.48, 0.025, 0.9), wood)
	_slab(at + Vector3(0.23, 0.95, 0), Vector3(0.02, 1.9, 0.9), wood)
	_slab(at + Vector3(-0.235, 0.98, 0.225), Vector3(0.018, 1.8, 0.44), wood)
	_solid(at + Vector3(0.21, 0.95, 0), Vector3(0.06, 1.9, 0.92))
	_solid(at + Vector3(0, 1.13, 0), Vector3(0.44, 0.03, 0.88))
	_solid(at + Vector3(-0.235, 0.95, 0.225), Vector3(0.03, 1.8, 0.44))
	for s: int in [-1, 1]:
		_solid(at + Vector3(0, 0.95, s * 0.45), Vector3(0.48, 1.9, 0.04))
	for i: int in 5:
		_slab(at + Vector3(0.05, 0.745 + 0.005 * i, -0.3 + i * 0.07), Vector3(0.24, 0.22, 0.05), Props.plain([Color(0.3, 0.3, 0.2), Color(0.35, 0.2, 0.15)][i % 2], 0.9))
	Props.put(_room, "old_gas_mask", at + Vector3(0.0, 1.98, 0.1), 0.3, 1.0).rotation = Vector3(-PI / 2, 1.1, 0)


# ---- compartment 5: sleeping ---------------------------------------------

func _dorm() -> void:
	_section("dorm")
	var tone := paintwork(OCHRE, 1.45, 0.4)
	_floor(WEST, INNER, 11.2, 22.0, 0.55)
	_wall_z(WEST - 0.09, 11.02, 22.18, tone)
	_wall_x(11.11, WEST, INNER, tone)
	_wall_x(22.09, WEST, INNER, tone, [], 0.24)
	_columns([Vector3(-14.7, 0, 14.4), Vector3(-14.7, 0, 18.8)], 11.2, 22.0, tone)
	# Rows of iron racks with narrow aisles: a small labyrinth, three of them long robbed of boards.
	for row: int in 3:
		var z := 13.3 + row * 3.35
		for col: int in 4:
			if (row == 1 and col == 3) or (row == 2 and col == 1):
				continue
			var x := -18.55 + col * 2.1 + (0.35 if col > 1 else 0.0)
			_rack(Vector3(x, 0, z), row * 4 + col)
	# One rack came down.
	var fallen := Node3D.new()
	_room.add_child(fallen)
	fallen.position = Vector3(-16.4, 0.36, 20.35)
	fallen.rotation = Vector3(0, 0.35, 1.42)
	_rack_frame(fallen, 21)
	_solid(Vector3(-16.5, 0.45, 20.35), Vector3(1.9, 0.9, 1.9))
	for i: int in 3:
		# Drinking water in steel tanks along the end wall.
		_pipe(Vector3(-19.15, 0.1, 12.0 + i * 0.78 + 7.6), Vector3(-19.15, 1.95, 12.0 + i * 0.78 + 7.6), 0.33, paint(Color(0.2, 0.46, 0.28), 0.35))
		_solid(Vector3(-19.15, 1.0, 19.6 + i * 0.78), Vector3(0.66, 2.0, 0.66))
	_pipe(Vector3(-19.15, 2.1, 19.4), Vector3(-19.15, 2.1, 21.9), 0.035, paint(Color(0.2, 0.46, 0.28), 0.35))
	_decal("st_water", Vector3(-19.59, 2.42, 20.4), 1.4, Vector3.RIGHT)
	_decal("st_quiet", Vector3(-12.6, 2.3, 21.96), 1.8, Vector3.FORWARD, 0.006)
	_decal("form", Vector3(-10.9, 1.5, 11.21), 0.24, Vector3.BACK, 0.04)
	_decal("tally_small", Vector3(-19.58, 1.15, 16.7), 0.8, Vector3.RIGHT, 0.02)
	Props.put(_room, "wooden_stool_01", Vector3(-10.4, 0, 16.6), 0.5)
	Props.put(_room, "pot_enamel_01", Vector3(-10.4, 0.44, 16.6), 1.0, 1.0, "pot_enamel_01_base")
	Props.put(_room, "rubber_boots", Vector3(-13.35, 0, 15.0), 1.2, 1.0, "rubber_boots_dirty_l")
	Props.put(_room, "rubber_boots", Vector3(-13.2, 0, 15.2), 1.7, 1.0, "rubber_boots_dirt_r")
	Props.put(_room, "vintage_oil_lamp", Vector3(-18.4, 0.47, 16.9), 0.4, 0.5)
	_litter(AABB(Vector3(-18.8, 0, 11.8), Vector3(8.2, 0, 9.6)), 44, ["blank", "form", "blank", "news"], 421)
	_rubble(Vector3(-14.6, 0, 11.6), Vector2(4.4, 0.2), 80, 422)
	_rubble(Vector3(-16.4, 0, 20.4), Vector2(1.0, 0.8), 40, 423)
	_lamp(Vector3(-12.3, 2.86, 15.0), WARM, 1.5, 6.6, 0.3)
	_lamp(Vector3(-17.2, 2.86, 18.4), WARM, 1.3, 6.6, 1.6)


func _rack(at: Vector3, number: int) -> void:
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation.y = 0.02 * sin(number * 5.0)
	_rack_frame(hub, number)
	# Kneeling height is free under the lower deck only at the ends; nobody crawls through.
	_solid(at + Vector3.UP * 0.95, Vector3(0.84, 1.9, 1.96))


func _rack_frame(hub: Node3D, number: int) -> void:
	# 0.55 m by 1.8 m a place, seats 0.45 m high, the upper deck at 1.4 m.
	var frame := steel(Color(0.5, 0.52, 0.42), 0.55)
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_slab(Vector3(sx * 0.38, 0.95, sz * 0.94), Vector3(0.045, 1.9, 0.045), frame, false, Vector3.ZERO, hub)
	_rng.seed = number * 31 + 5
	for deck: int in 2:
		var y := 0.42 + deck * 0.98
		for sx: int in [-1, 1]:
			_slab(Vector3(sx * 0.39, y, 0), Vector3(0.035, 0.07, 1.9), frame, false, Vector3.ZERO, hub)
		for sz: int in [-1, 1]:
			_slab(Vector3(0, y, sz * 0.95), Vector3(0.8, 0.07, 0.035), frame, false, Vector3.ZERO, hub)
		for i: int in 6:
			if _rng.randf() < 0.22:
				continue
			_slab(Vector3(0, y + 0.045, -0.78 + i * 0.312), Vector3(0.78, 0.022, 0.285), planks(Color(0.6, 0.52, 0.42).darkened(_rng.randf() * 0.25)), false, Vector3(0, _rng.randf_range(-0.04, 0.04), 0), hub)
		if _rng.randf() < 0.3:
			var roll := Vector3(0, y + 0.13, -0.68)
			_pipe(roll + Vector3.LEFT * 0.33, roll + Vector3.RIGHT * 0.33, 0.1, preload("res://scripts/rooms/bunks.gd")._ticking(), hub)


# ---- compartment 6: the gym ----------------------------------------------

func _gym() -> void:
	# Nineties basement gym: welded benches, plates cut from scrap, carpet on the floor.
	_section("gym")
	var tone := paintwork(Color(0.42, 0.26, 0.2), 1.3, 0.35)
	_floor(WEST, INNER, 1.0, 10.8, 0.4)
	_wall_z(WEST - 0.09, 0.82, 10.98, tone)
	_wall_x(0.91, WEST, INNER, tone)
	_wall_x(10.89, WEST, INNER, tone)
	_columns([Vector3(-14.7, 0, 5.9)], 1.0, 10.8, tone)
	_slab(Vector3(-16.9, 0.008, 6.4), Vector3(2.6, 0.012, 3.6), Props.surface("dirty_concrete", {"tile": 1.8, "relief": 0.8, "damp": 0.3, "grime": 0.8, "tint": Color(0.36, 0.12, 0.1)}))
	var weld := steel(Color(0.32, 0.36, 0.42), 0.5)
	# Bench press with a bar on its stands.
	_slab(Vector3(-16.9, 0.45, 6.3), Vector3(0.32, 0.07, 1.25), Props.plain(Color(0.07, 0.05, 0.045), 0.55))
	for z: float in [5.8, 6.8]:
		_slab(Vector3(-16.9, 0.21, z), Vector3(0.3, 0.42, 0.05), weld)
	for s: int in [-1, 1]:
		_slab(Vector3(-16.9 + s * 0.55, 0.55, 5.72), Vector3(0.06, 1.1, 0.06), weld)
		_slab(Vector3(-16.9 + s * 0.55, 0.03, 5.72), Vector3(0.08, 0.05, 0.6), weld)
	_barbell(Vector3(-16.9, 1.13, 5.72), PI / 2, 2)
	_solid(Vector3(-16.9, 0.35, 6.25), Vector3(0.5, 0.7, 1.4))
	_solid(Vector3(-16.9, 0.6, 5.72), Vector3(1.9, 1.2, 0.3))
	_barbell(Vector3(-16.6, 0.2, 8.6), PI / 2 + 0.2, 1)
	# Pull-up bar between the column and the wall, wall bars, dumbbells from gas pipes.
	_pipe(Vector3(-14.7, 2.35, 5.7), Vector3(-14.7, 2.35, 1.05), 0.018, iron())
	for i: int in 9:
		_pipe(Vector3(-13.6, 0.35 + i * 0.26, 1.12), Vector3(-12.5, 0.35 + i * 0.26, 1.12), 0.017, planks(Color(0.8, 0.66, 0.5)))
	for x: float in [-13.62, -12.48]:
		_slab(Vector3(x, 1.3, 1.08), Vector3(0.05, 2.5, 0.14), planks(Color(0.7, 0.58, 0.44)))
	for i: int in 6:
		var at := Vector3(-18.95 + 0.05 * (i % 2), 0.075, 2.6 + i * 0.33)
		_pipe(at + Vector3.LEFT * 0.14, at + Vector3.RIGHT * 0.14, 0.014, iron())
		for s: int in [-1, 1]:
			_pipe(at + Vector3(s * 0.08, 0, 0), at + Vector3(s * 0.15, 0, 0), 0.055 + 0.004 * i, iron())
	for i: int in 5:
		# Plates leaning in a row, flame-cut and not quite round.
		_pipe(Vector3(-19.3 + i * 0.05, 0.2 - i * 0.012, 8.2), Vector3(-19.27 + i * 0.05, 0.2 - i * 0.012, 8.2), 0.2 - i * 0.02, iron())
	# Cracked mirror strip, posters, the rules by the door.
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.32, 0.35, 0.36)
	glass.metallic = 1.0
	glass.roughness = 0.08
	_slab(Vector3(-17.5, 1.45, 1.015), Vector3(1.5, 1.0, 0.012), glass)
	for i: int in 3:
		_slab(Vector3(-17.9 + i * 0.4, 1.45, 1.023), Vector3(0.004, 1.02, 0.002), Props.plain(Color(0.05, 0.05, 0.05)), false, Vector3(0, 0, 0.35 - i * 0.4))
	_decal("poster_gym", Vector3(-19.59, 1.65, 6.1), 0.85, Vector3.RIGHT, 0.02)
	_decal("poster_gym2", Vector3(-19.59, 1.6, 7.3), 0.7, Vector3.RIGHT, -0.03)
	_decal("t_vint", Vector3(-16.8, 1.6, 10.79), 1.0, Vector3.FORWARD, 0.03)
	Props.put(_room, "old_tyre", Vector3(-18.6, 0.09, 9.9), 0.2, 1.0).rotation.x = PI / 2
	Props.put(_room, "old_tyre", Vector3(-18.58, 0.26, 9.86), 0.9, 1.0).rotation.x = PI / 2
	Props.put(_room, "metal_trash_can", Vector3(-10.25, 0, 10.4), 0.2, 0.8, "metal_trash_can_rust")
	Props.put(_room, "wooden_stool_01", Vector3(-12.1, 0, 9.9), 0.9)
	_litter(AABB(Vector3(-18.9, 0, 1.5), Vector3(8.6, 0, 8.8)), 26, ["news", "blank", "pack_seeds"], 431)
	_rubble(Vector3(-14.6, 0, 10.5), Vector2(4.4, 0.18), 60, 432)
	_bottle(Vector3(-12.2, 0.44, 9.95), false, Color(0.7, 0.8, 0.85, 0.35), 433)
	_lamp(Vector3(-16.9, 2.88, 4.4), COLD, 1.7, 7.0, 0.5, true)
	_lamp(Vector3(-12.0, 2.86, 7.4), WARM, 1.2, 5.6, 0.2, false, false)


func _barbell(at: Vector3, turn: float, plates: int) -> void:
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation.y = turn
	_pipe(Vector3(0, 0, -0.95), Vector3(0, 0, 0.95), 0.014, iron(), hub)
	for s: int in [-1, 1]:
		for i: int in plates:
			_pipe(Vector3(0, 0, s * (0.7 + i * 0.05)), Vector3(0, 0, s * (0.735 + i * 0.05)), 0.2 - i * 0.04, iron(), hub)


# ---- drainage pumps ------------------------------------------------------

func _pump_room() -> void:
	# Drainage station: the pump itself, its belt and its switch live in machines.gd.
	_section("pump_room")
	var tone := paintwork(Color(0.3, 0.36, 0.38), 1.5, 0.55)
	_floor(-7.22, -4.78, 0.9, 5.7, 1.0, Color(0.6, 0.6, 0.59))
	_wall_z(-4.72, 0.72, 5.88, tone, [], 0.12)
	_wall_x(0.81, -7.22, -4.66, tone)
	_wall_x(5.79, -7.22, -4.66, tone)
	var green := paint(Color(0.2, 0.46, 0.28), 0.4)
	_pipe(Vector3(-5.0, 0.35, 1.0), Vector3(-5.0, 0.35, 5.6), 0.1, green)
	for z: float in [1.6, 2.9]:
		_pipe(Vector3(-5.0, 0.35, z), Vector3(-5.0, 2.7, z), 0.08, green)
		_wheel(Vector3(-5.05, 1.3, z), 0.14, Vector3.LEFT, paint(Color(0.6, 0.1, 0.07)))
		for y: float in [0.8, 1.9]:
			_pipe(Vector3(-5.0, y - 0.02, z), Vector3(-5.0, y + 0.02, z), 0.125, green)
	_pipe(Vector3(-5.0, 2.7, 1.0), Vector3(-5.0, 2.7, 5.6), 0.08, green)
	# Hatch over the sump: bars, and black water under them.
	_slab(Vector3(-6.6, 0.006, 1.6), Vector3(0.9, 0.01, 0.9), Props.plain(Color(0.006, 0.009, 0.009), 0.05))
	for i: int in 9:
		_slab(Vector3(-7.0 + i * 0.1, 0.016, 1.6), Vector3(0.02, 0.016, 0.94), iron())
	for s: int in [-1, 1]:
		_slab(Vector3(-6.6, 0.018, 1.6 + s * 0.47), Vector3(0.98, 0.02, 0.05), iron())
		_slab(Vector3(-6.6 + s * 0.48, 0.018, 1.6), Vector3(0.05, 0.02, 0.98), iron())
	Props.put(_room, "wooden_bucket_01", Vector3(-5.35, 0, 5.3), 0.4, 0.9)
	Props.put(_room, "rubber_boots", Vector3(-5.7, 0, 5.45), 0.2, 1.0, "rubber_boots_dirty_l")
	Props.put(_room, "rubber_boots", Vector3(-5.88, 0, 5.42), -0.1, 1.0, "rubber_boots_dirt_r")
	_decal("st_drain", Vector3(-4.79, 2.25, 4.6), 1.1, Vector3.LEFT, 0.01)
	_litter(AABB(Vector3(-6.9, 0, 2.4), Vector3(1.6, 0, 2.8)), 10, ["blank", "form"], 441)
	_lamp(Vector3(-6.1, 2.86, 3.2), WARM, 1.5, 5.0, 0.4)
