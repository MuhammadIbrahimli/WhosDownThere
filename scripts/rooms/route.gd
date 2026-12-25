extends "res://scripts/rooms/room_kit.gd"
# The main axis: the bricked-up staircase, airlock, corridor and the civil defence store.


func _ready() -> void:
	_stairs()
	_entry()
	_corridor()
	_storage()


func _shell(width: float, start: float, end: float, pools: float, dado: float, loss: float, doors: Dictionary = {}) -> void:
	var depth := end - start
	var z := (start + end) / 2
	_slab(Vector3(0, -0.1, z), Vector3(width, 0.2, depth), ground(pools), true)
	_slab(Vector3(0, 3.1, z), Vector3(width, 0.2, depth), concrete(), true)
	for side: int in [-1, 1]:
		var x := side * (width * 0.5 + 0.09)
		_wall_z(x, start, end, wall(dado, loss), doors.get(side, []))
		_rubble(Vector3(side * (width * 0.5 - 0.14), 0, z), Vector2(0.16, depth * 0.48), int(depth * 9), int(z * 7) + side)


func _portal(z: float, width: float, plate: String) -> void:
	var panel := (width - 2.8) / 2
	for side: int in [-1, 1]:
		_slab(Vector3(side * (1.4 + panel / 2), 1.5, z), Vector3(panel, 3, 0.22), wall(), true)
		_slab(Vector3(side * 1.4, 1.17, z), Vector3(0.11, 2.34, 0.32), red_steel(), true)
		for y: float in [0.35, 1.95]:
			_pipe(Vector3(side * 1.4, y - 0.09, z + 0.2), Vector3(side * 1.4, y + 0.09, z + 0.2), 0.032, iron())
	_slab(Vector3(0, 2.67, z), Vector3(2.8, 0.66, 0.24), wall(), true)
	_slab(Vector3(0, 2.32, z), Vector3(2.9, 0.09, 0.32), red_steel())
	_slab(Vector3(0, 0.012, z), Vector3(2.8, 0.024, 0.32), iron())
	_decal(plate, Vector3(0, 2.63, z + 0.12), 1.35, Vector3.BACK, 0.012)
	_decal("arrow_exit", Vector3(0, 2.63, z - 0.12), 1.05, Vector3.FORWARD, -0.02)


func _stairs() -> void:
	_section("stairs")
	# The walkable surface follows the edges of the concrete treads.
	const ANGLE := -0.463647609
	_solid(Vector3(0, 2, 38) + Vector3.DOWN.rotated(Vector3.RIGHT, ANGLE) * 0.1, Vector3(3.4, 0.2, sqrt(80)), ANGLE)
	var tread := Props.surface("damaged_concrete_floor", {"tile": 0.5, "floor_y": -20.0, "damp": 0.5, "grime": 0.9, "puddles": 0.25, "tint": Color(0.62, 0.61, 0.59)})
	for i: int in 24:
		_slab(Vector3(0, i / 6.0, 34 + (i + 0.5) / 3.0), Vector3(3.4, 0.18, 0.35), tread, false, Vector3(0, sin(i * 9.0) * 0.004, sin(i * 5.0) * 0.004))
	var side_wall := Props.surface("concrete_floor_damaged_01", {"tile": 0.33, "floor_y": -1.0, "damp": 0.9, "grime": 0.2, "tint": Color(0.62, 0.63, 0.62)})
	for side: int in [-1, 1]:
		_slab(Vector3(1.8 * side, 3.3, 38), Vector3(0.2, 6.6, 8), side_wall, true)
		_pipe(Vector3(1.56 * side, 0.95, 34), Vector3(1.56 * side, 4.95, 42), 0.021, iron())
		for i: int in 6:
			_pipe(Vector3(1.56 * side, i * 0.8, 34 + i * 1.6), Vector3(1.56 * side, 0.95 + i * 0.8, 34 + i * 1.6), 0.014, iron())
		_rubble(Vector3(side * 1.45, 0.02, 34.3), Vector2(0.2, 0.3), 26, 40 + side)
	_slab(Vector3(0, 5.4, 34), Vector3(3.6, 4.8, 0.24), side_wall, true)
	# Sloping concrete roof follows the flight.
	_slab(Vector3(0, 5.3, 37.6), Vector3(3.5, 0.2, 8.6), concrete(Color(0.6, 0.6, 0.6)), false, Vector3(ANGLE * 0.72, 0, 0))
	_solid(Vector3(0, 4.78, 36), Vector3(3.5, 0.42, 0.45))
	# The way out ends in masonry: the head of the stairs was walled up from the yard.
	_bricks(Vector3(0, 4.0, 41.72), Vector2(3.5, 2.75), Vector3.FORWARD, 301)
	_solid(Vector3(0, 5.3, 41.8), Vector3(3.6, 2.8, 0.3))
	_rubble(Vector3(0.5, 4.0, 41.4), Vector2(0.8, 0.2), 60, 302)
	_lamp(Vector3(0.9, 3.35, 35.6), WARM, 1.5, 6.0, 0.5)
	# This is where companies used to come while the door still opened: tags thin out below.
	_decal("t_vint", Vector3(-1.7, 4.7, 39.4), 1.25, Vector3.RIGHT, 0.05)
	_decal("t_bolt", Vector3(-1.7, 3.5, 37.6), 0.6, Vector3.RIGHT, -0.06)
	_decal("t_soen", Vector3(1.7, 4.55, 39.0), 1.4, Vector3.LEFT, -0.04)
	_decal("t_mrk", Vector3(1.7, 3.1, 36.8), 0.7, Vector3.LEFT, 0.03)
	for i: int in 9:
		_litter(AABB(Vector3(-1.5, i * 0.5 + 0.09, 34.17 + i), Vector3(3, 0, 0.12)), 2, ["pack_chips", "pack_seeds", "blank", "news"], 60 + i)
	for i: int in 5:
		_bottle(Vector3(-1.35 + 0.1 * (i % 2), 0.26 + i, 34.45 + i * 2.0), i % 2 == 0, [Color(0.25, 0.5, 0.2, 0.5), Color(0.35, 0.22, 0.07, 0.6)][i % 2], 2 + i)


func _blast_door(x: float, side: int) -> void:
	# Ribbed rust-red leaf folded back against the wall.
	_solid(Vector3(x, 1.15, 30.5), Vector3(0.15, 2.3, 2.6))
	var skin := red_steel()
	_slab(Vector3(x + side * 0.02, 1.17, 30.5), Vector3(0.07, 2.22, 2.6), skin)
	for i: int in 5:
		_slab(Vector3(x - side * 0.05, 0.13 + i * 0.52, 30.5), Vector3(0.09, 0.09, 2.6), skin)
	for i: int in 6:
		_slab(Vector3(x - side * 0.05, 1.17, 29.24 + i * 0.504), Vector3(0.09, 2.2, 0.08), skin)
	for y: float in [0.62, 1.68]:
		# Wedge latches with long levers.
		_pipe(Vector3(x - side * 0.1, y, 31.0), Vector3(x - side * 0.18, y, 31.0), 0.035, iron())
		_pipe(Vector3(x - side * 0.17, y, 31.0), Vector3(x - side * 0.17, y - 0.12, 30.62), 0.014, iron())
	for y: float in [0.3, 2.0]:
		_pipe(Vector3(x, y - 0.13, 31.86), Vector3(x, y + 0.13, 31.86), 0.045, iron())
	_wheel(Vector3(x - side * 0.09, 1.15, 30.24), 0.17, Vector3(-side, 0, 0), iron())


func _entry() -> void:
	_section("entry")
	_shell(6, 28, 34, 0.7, 1.45, 0.5, {-1: [[32.7, 1.0, 2.05]]})
	_portal(34, 6, "entry")
	_portal(28, 6, "corridor")
	_lamp(Vector3(0, 2.9, 31.4), WARM, 2.3, 6.2, 0.35)
	for side: int in [-1, 1]:
		_blast_door(side * 2.68, side)
	# Drain gratings.
	for side: int in [-1, 1]:
		_slab(Vector3(side * 1.13, 0.004, 31.0), Vector3(0.47, 0.008, 4.2), Props.plain(Color(0.012, 0.012, 0.013), 0.4))
		for i: int in 34:
			_slab(Vector3(side * 1.13, 0.012, 28.95 + i * 0.123), Vector3(0.47, 0.012, 0.022), iron()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# White duct of the clean air line and the overpressure valve.
	var white := paint(Color(0.86, 0.88, 0.86), 0.2)
	_pipe(Vector3(2.62, 2.62, 28.12), Vector3(2.62, 2.62, 33.88), 0.17, white)
	for i: int in 5:
		_pipe(Vector3(2.62, 2.62, 28.6 + i * 1.2), Vector3(2.62, 2.62, 28.63 + i * 1.2), 0.185, white)
	Props.put(_room, "wooden_crate_02", Vector3(2.55, 0, 33.0), 0.12, 0.95)
	_solid(Vector3(2.55, 0.22, 33.0), Vector3(0.6, 0.45, 1.2))
	_decal("st_fill", Vector3(-1.95, 2.52, 28.11), 1.0, Vector3.BACK)
	_decal("form", Vector3(-1.9, 1.55, 28.11), 0.24, Vector3.BACK, 0.05)
	_decal("t_mrk", Vector3(2.2, 1.55, 28.11), 0.6, Vector3.BACK, 0.06)
	_decal("arrow_seats", Vector3(-2.0, 2.0, 33.89), 0.95, Vector3.FORWARD, 0.03)
	Props.put(_room, "metal_trash_can", Vector3(-1.95, 0, 33.6), 0.6, 0.8, "metal_trash_can_rust")
	Props.put(_room, "rubber_boots", Vector3(2.7, 0, 32.1), 1.4, 1.0, "rubber_boots_dirty_l")
	Props.put(_room, "rubber_boots", Vector3(2.45, 0.05, 32.0), 0.4, 1.0, "rubber_boots_dirt_r").rotation.z = 1.5
	Props.put(_room, "power_box_01", Vector3(-2.94, 1.5, 28.55), PI / 2, 1.1)
	_cable([Vector3(-2.93, 1.78, 28.55), Vector3(-2.93, 2.9, 28.6)], 0.012, 0.0)
	_cable([Vector3(-2.93, 2.9, 28.6), Vector3(-1.2, 2.93, 30), Vector3(0, 2.96, 31.4)], 0.011, 0.07)
	_solid(Vector3(-1.95, 0.4, 33.6), Vector3(0.5, 0.8, 0.5))
	_litter(AABB(Vector3(-2.7, 0, 28.4), Vector3(5.2, 0, 5.2)), 26, ["blank", "form", "news", "pack_chips", "pack_seeds", "note_list"], 11, 1.2)
	_bottle(Vector3(-2.1, 0, 28.5), false, Color(0.32, 0.2, 0.06, 0.6), 5)
	_bottle(Vector3(-1.85, 0, 28.62), true, Color(0.2, 0.42, 0.18, 0.5), 6)


func _corridor() -> void:
	_section("corridor")
	_shell(3.6, 14, 28, 1.0, 1.5, 0.45, {-1: [[21.6, 0.95, 1.98], [26.1, 1.0, 2.05]], 1: [[17.75, 0.95, 1.98], [22.35, 0.95, 1.98], [26.2, 0.95, 1.98]]})
	# Lagged heating main on the left; red fire line and small water pipes on the right.
	var wrap := Props.surface("worn_plaster_wall", {"tile": 1.4, "damp": 0.0, "grime": 0.4, "relief": 1.6, "tint": Color(0.62, 0.6, 0.54)})
	_pipe(Vector3(-1.29, 2.61, 14.1), Vector3(-1.29, 2.61, 27.9), 0.23, wrap)
	_pipe(Vector3(1.55, 2.44, 14.1), Vector3(1.55, 2.44, 27.9), 0.07, Props.surface("rusty_painted_metal", {"tile": 1.2, "rust": 0.35, "damp": 0.0, "tint": Color(0.62, 0.17, 0.13)}))
	_pipe(Vector3(1.6, 2.2, 14.1), Vector3(1.6, 2.2, 27.9), 0.035, iron())
	_pipe(Vector3(1.6, 2.08, 14.1), Vector3(1.6, 2.08, 27.9), 0.024, iron())
	for i: int in 8:
		var z := 14.3 + i * 1.9
		_pipe(Vector3(-1.29, 2.61, z - 0.03), Vector3(-1.29, 2.61, z + 0.03), 0.247, iron())
		_slab(Vector3(-1.29, 2.92, z), Vector3(0.03, 0.18, 0.05), iron())
		_slab(Vector3(1.68, 2.28, z), Vector3(0.22, 0.045, 0.045), iron())
		_slab(Vector3(1.77, 2.28, z), Vector3(0.03, 0.46, 0.05), iron())
		if i % 2 == 0:
			_slab(Vector3(0, 2.94, z + 0.6), Vector3(3.6, 0.12, 0.22), concrete(Color(0.66, 0.66, 0.65)))
	for z: float in [18.9, 23.6]:
		# Torn lagging shows the steel underneath.
		_pipe(Vector3(-1.29, 2.61, z), Vector3(-1.29, 2.61, z + 0.34), 0.233, iron())
	_wheel(Vector3(1.55, 2.44, 21.8), 0.1, Vector3.LEFT, Props.plain(Color(0.42, 0.05, 0.04), 0.6))
	for i: int in 3:
		var y := 2.72 + i * 0.045
		_cable([Vector3(1.74, y, 14.1), Vector3(1.74, y, 17.2), Vector3(1.74, y, 20.6), Vector3(1.74, y, 23.9), Vector3(1.74, y, 27.9)], 0.011, 0.035 + i * 0.02)
	_cable([Vector3(0.3, 2.97, 16.5), Vector3(0.5, 2.2, 17.4)], 0.009, 0.05)
	# Creaking duckboards across the wet patch.
	for i: int in 6:
		_slab(Vector3(-0.35, 0.03, 19.7 + 0.26 * i), Vector3(1.7 - 0.12 * (i % 3), 0.03, 0.2), planks(Color(0.62, 0.56, 0.47)), false, Vector3(0.012 * sin(i * 3.0), sin(i * 2.0) * 0.045, 0.008 * cos(i * 5.0)))
	for x: float in [-1.0, 0.25]:
		_slab(Vector3(x, 0.01, 20.35), Vector3(0.08, 0.02, 1.7), planks(Color(0.45, 0.4, 0.33)))
	_doorway(Vector3(1.89, 0, 26.2), true, 0.9, 1.95, -1.9, "", -1)
	# Posters hang where people waited, in one row at eye level.
	var set_: Array = ["p_siren", "p_shelter", "p_mask", "p_rules"]
	for i: int in set_.size():
		_decal(set_[i], Vector3(1.79, 1.62, 19.0 + i * 0.66), 0.54, Vector3.LEFT, [0.0, 0.012, -0.01, 0.07][i])
	_decal("n_fvk", Vector3(1.79, 2.24, 26.2), 0.5, Vector3.LEFT)
	_decal("m_arrow", Vector3(-1.79, 1.25, 23.6), 0.34, Vector3.RIGHT, 0.08)
	_decal("scratch", Vector3(-1.79, 1.5, 19.2), 0.5, Vector3.RIGHT, 0.02)
	# Sockets and a dead telephone line; the hydrant cabinet itself lives in things.gd.
	Props.put(_room, "power_box_01", Vector3(-1.74, 1.6, 22.6), PI / 2, 0.8)
	_cable([Vector3(-1.75, 1.8, 22.6), Vector3(-1.75, 2.5, 22.6)], 0.01, 0.0)
	Props.put(_room, "cardboard_box_01", Vector3(1.5, 0, 23.2), 0.35, 1.0)
	Props.put(_room, "cardboard_box_01", Vector3(1.48, 0.0, 23.72), 1.9, 0.9)
	Props.put(_room, "trashbag", Vector3(1.46, 0, 18.75), 0.4, 0.8)
	Props.put(_room, "old_tyre", Vector3(-1.62, 0.31, 24.75), 0, 1.0).rotation = Vector3(0, PI / 2, 0.2)
	Props.put(_room, "wooden_bucket_01", Vector3(-1.5, 0, 16.2), 0.8, 0.85)
	Props.put(_room, "old_gas_mask", Vector3(1.34, 0.07, 15.2), 0.7, 1.0).rotation = Vector3(-PI / 2, 0.8, 0)
	_litter(AABB(Vector3(-1.6, 0, 14.4), Vector3(3.2, 0, 13.2)), 52, ["blank", "form", "news", "blank", "pack_chips", "pack_seeds", "pack_noodle"], 23, 0.7)
	_bottle(Vector3(1.5, 0, 26.9), false, Color(0.3, 0.19, 0.06, 0.6), 8)
	_bottle(Vector3(1.38, 0, 27.15), true, Color(0.7, 0.8, 0.85, 0.35), 9)
	_rubble(Vector3(-1.35, 0, 27.2), Vector2(0.35, 0.5), 70, 31)
	_lamp(Vector3(0.28, 2.86, 25.7), COLD, 1.5, 7.0, 1.0, true)
	_lamp(Vector3(0, 2.86, 15.9), WARM, 1.15, 5.8, 0.3)


func _crate(center: Vector3, turn: float, tone: Color, label: String, side: int) -> void:
	# Pine box of gas masks with steel straps.
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = center
	hub.rotation.y = turn
	var wood := planks(tone)
	_slab(Vector3.ZERO, Vector3(1.5, 0.62, 1.24), Props.plain(Color(0.03, 0.025, 0.02)), false, Vector3.ZERO, hub)
	for i: int in 3:
		var y := -0.225 + i * 0.225
		_slab(Vector3(0, y, 0.64), Vector3(1.56, 0.215, 0.03), wood, false, Vector3.ZERO, hub)
		_slab(Vector3(0, y, -0.64), Vector3(1.56, 0.215, 0.03), wood, false, Vector3.ZERO, hub)
		_slab(Vector3(0.77, y, 0), Vector3(0.03, 0.215, 1.26), wood, false, Vector3.ZERO, hub)
		_slab(Vector3(-0.77, y, 0), Vector3(0.03, 0.215, 1.26), wood, false, Vector3.ZERO, hub)
	for i: int in 5:
		_slab(Vector3(0, 0.335, -0.52 + i * 0.26), Vector3(1.58, 0.024, 0.25), wood, false, Vector3.ZERO, hub)
	for z: float in [-0.42, 0.42]:
		_slab(Vector3(0, 0, z), Vector3(1.6, 0.7, 0.085), planks(tone.lightened(0.1)), false, Vector3.ZERO, hub)
		_slab(Vector3(0, 0, z), Vector3(1.612, 0.712, 0.03), iron(), false, Vector3.ZERO, hub)
	if not label.is_empty():
		var mark := _decal(label, Vector3.ZERO, 0.66, Vector3(-side, 0, 0))
		mark.reparent(hub, false)
		mark.position = Vector3(-side * 0.803, 0.0, 0.0)


func _storage() -> void:
	_section("storage")
	_shell(9, 5, 14, 0.75, 1.45, 0.3, {-1: [[9.49, 1.0, 2.05]], 1: [[9.49, 1.0, 2.05]]})
	_portal(14, 9, "storage")
	_portal(5, 9, "bunks")
	for side: int in [-1, 1]:
		for i: int in [0, 1, 3, 4]:
			# The middle stack was cleared away: here are the doors to the two wings.
			var x := 3.32 * side
			var z := 6.55 + 1.47 * i
			var height := 1 + (i + side + 3) % 3
			_solid(Vector3(x, height * 0.36, z), Vector3(1.66, 0.72 * height, 1.38))
			for j: int in height:
				_crate(Vector3(x, 0.36 + 0.72 * j, z), sin(i * 7.0 + j * 3.0) * 0.025, Color(1.0, 0.98, 0.92).darkened(0.1 * ((i + j) % 4)), ["st_crate", "", "st_crate2"][(i + j) % 3], side)
			var top := 0.72 * height
			match [side, i]:
				[-1, 0]:
					Props.put(_room, "old_gas_mask", Vector3(x + 0.2, top + 0.09, z), 1.2, 1.0).rotation = Vector3(-PI / 2, 1.3, 0)
				[-1, 1]:
					Props.put(_room, "binder_notebook", Vector3(x + 0.3, top, z), 0.6, 1.0, "binder_notebook_closed")
				[-1, 3]:
					Props.put(_room, "metal_jerrycan_green", Vector3(x + 0.35, top, z - 0.2), 0.5, 1.0)
				[1, 0]:
					Props.put(_room, "medical_box", Vector3(x - 0.3, top, z), -1.4, 1.0)
				[1, 1]:
					Props.put(_room, "cardboard_box_01", Vector3(x - 0.2, top, z), 0.3, 1.1)
				[1, 3]:
					Props.put(_room, "old_military_crate", Vector3(x - 0.2, top, z), -PI / 2, 1.0, "old_military_crate")
	# Ventilation: a long galvanised duct with grilles, water main under the ceiling.
	var zinc := Props.plain(Color(0.4, 0.41, 0.41), 0.4, 0.7)
	for i: int in 5:
		Props.put(_room, "modular_airduct_rectangular_01", Vector3(1.75, 2.44, 5.98 + i * 1.8), 0, 1.0, "modular_airduct_rectangular_01_tripple_01")
	for z: float in [6.4, 9.6, 12.7]:
		_slab(Vector3(1.75, 2.72, z), Vector3(0.75, 0.035, 0.05), iron())
		for side: float in [-0.36, 0.36]:
			_slab(Vector3(1.75 + side, 2.86, z), Vector3(0.02, 0.3, 0.03), iron())
	_pipe(Vector3(-1.55, 2.8, 5.1), Vector3(-1.55, 2.8, 13.9), 0.085, Props.surface("rusty_painted_metal", {"tile": 1.2, "rust": 0.3, "damp": 0.0, "tint": Color(0.2, 0.44, 0.27)}))
	_pipe(Vector3(-1.85, 2.84, 5.1), Vector3(-1.85, 2.84, 13.9), 0.045, zinc)
	for z: float in [6.2, 9.0, 12.0]:
		_slab(Vector3(-1.7, 2.9, z), Vector3(0.6, 0.03, 0.05), iron())
	_decal("arrow_east", Vector3(4.49, 2.32, 9.49), 1.05, Vector3.LEFT)
	_decal("st_smoke", Vector3(4.49, 2.45, 11.8), 1.9, Vector3.LEFT)
	_decal("st_p6", Vector3(-1.9, 1.85, 13.88), 0.32, Vector3.FORWARD)
	_decal("st_p7", Vector3(1.95, 1.85, 13.88), 0.32, Vector3.FORWARD)
	_decal("m_arrow", Vector3(-2.2, 1.35, 5.12), 0.34, Vector3.BACK, -0.05)
	_litter(AABB(Vector3(-2.3, 0, 5.4), Vector3(4.6, 0, 8.2)), 40, ["blank", "form", "news", "blank", "pack_seeds"], 77, 1.4)
	_rubble(Vector3(-2.2, 0, 12.9), Vector2(0.5, 0.5), 60, 71)
	for spot: Vector3 in [Vector3(-2.28, 0, 7.6), Vector3(2.32, 0, 9.9)]:
		# Pulled boards from an opened box.
		for i: int in 3:
			_slab(spot + Vector3(0.05 * i, 0.012 + 0.02 * i, 0.12 * i), Vector3(0.1, 0.018, 0.9), planks(Color(0.9, 0.76, 0.58)), false, Vector3(0, 0.3 * i - 0.4, 0.02))
	_lamp(Vector3(-0.72, 2.9, 9.8), COLD, 2.0, 7.8, 0.5, true)
	_lamp(Vector3(0, 2.86, 6.2), WARM, 0.6, 4.2, 0.0, false, false)
