extends "res://scripts/rooms/room_kit.gd"
# The eastern rooms: canteen with its serving hatch, food store, radio room. They close a loop
# storage — canteen — radio — control post — corridor.

const CREAM := Color(0.5, 0.5, 0.36)


func _ready() -> void:
	_canteen()
	_pantry()
	_link()
	_radio()


func _canteen() -> void:
	_section("canteen")
	var tone := paintwork(CREAM, 1.5, 0.35)
	_floor(4.5, 13.4, 5.0, 13.0, 0.45)
	_wall_x(4.91, 4.68, 13.58, tone)
	_wall_x(13.09, 4.68, 13.58, tone, [[9.0, 0.95, 1.98]])
	_wall_z(13.49, 4.82, 13.18, tone, [[7.0, 0.95, 1.98]])
	_doorway(Vector3(4.59, 0, 9.49), true, 0.95, 2.0, -1.5)
	_doorway(Vector3(9.0, 0, 13.09), false, 0.9, 1.95, 1.5, "", 1)
	_doorway(Vector3(13.49, 0, 7.0), true, 0.9, 1.95, -1.6, "n_store")
	# The serving hatch: a tiled wall, a counter, a shutter stuck halfway.
	_wall_x(9.9, 10.9, 13.4, tone, [], 0.12)
	_slab(Vector3(10.96, 1.5, 11.4), Vector3(0.12, 3.0, 3.0), tone)
	_solid(Vector3(10.96, 1.5, 10.2), Vector3(0.12, 3.0, 0.6))
	_solid(Vector3(10.96, 1.5, 11.7), Vector3(0.12, 3.0, 2.4))
	_slab(Vector3(10.78, 0.98, 11.4), Vector3(0.42, 0.04, 1.9), paint(Color(0.7, 0.72, 0.7), 0.25))
	_slab(Vector3(10.89, 1.5, 11.4), Vector3(0.03, 1.0, 1.7), Props.plain(Color(0.015, 0.015, 0.015), 0.95))
	for i: int in 7:
		_slab(Vector3(10.87, 1.42 + i * 0.09, 11.4), Vector3(0.02, 0.08, 1.7), grey_steel(), false, Vector3(0, 0, 0.12))
	_solid(Vector3(10.78, 0.5, 11.4), Vector3(0.4, 1.0, 1.9))
	_slab(Vector3(10.8, 0.48, 11.4), Vector3(0.3, 0.94, 1.8), paint(Color(0.62, 0.68, 0.64), 0.3))
	# Water boiler and the enamel that never left.
	var boiler := Props.plain(Color(0.46, 0.47, 0.46), 0.32, 0.8)
	_pipe(Vector3(12.95, 0.5, 12.5), Vector3(12.95, 1.55, 12.5), 0.24, boiler)
	_pipe(Vector3(12.95, 1.55, 12.5), Vector3(12.95, 1.62, 12.5), 0.2, boiler)
	for a: int in 3:
		_pipe(Vector3(12.95, 0, 12.5) + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.18, Vector3(12.95, 0.5, 12.5) + Vector3(cos(a * TAU / 3), 0, sin(a * TAU / 3)) * 0.18, 0.02, iron())
	# Long tables with benches. On one, seventeen bowls were set and never cleared.
	for data: Array in [[6.9, 6.6], [6.9, 11.6], [10.0, 7.0]]:
		_table(Vector3(data[0], 0, data[1]))
	for i: int in 17:
		var at := Vector3(5.72 + (i % 9) * 0.3, 0.765, 6.46 + 0.28 * float(i > 8))
		_pipe(at, at + Vector3.UP * 0.04, 0.062, Props.plain(Color(0.6, 0.62, 0.6), 0.35, 0.5))
		_pipe(at + Vector3.UP * 0.036, at + Vector3.UP * 0.042, 0.054, Props.plain(Color(0.06, 0.045, 0.03), 0.95))
	Props.put(_room, "pot_enamel_01", Vector3(10.0, 0.76, 6.8), 0.5, 1.6, "pot_enamel_01")
	Props.put(_room, "pot_enamel_01", Vector3(10.78, 1.0, 11.9), 1.9, 1.3, "pot_enamel_01_base")
	Props.put(_room, "russian_food_cans_01", Vector3(9.4, 0.76, 7.05), 0.4, 1.8)
	Props.put(_room, "SchoolChair_01", Vector3(12.6, 0, 5.5), 0.7, 0.95)
	_kitchen_cabinet(Vector3(12.0, 0, 5.24))
	_decal("menu", Vector3(5.6, 1.6, 12.99), 0.52, Vector3.FORWARD, 0.015)
	_decal("st_bread", Vector3(8.0, 2.35, 5.01), 2.4, Vector3.BACK, 0.004)
	_decal("p_rules", Vector3(7.2, 1.62, 12.99), 0.55, Vector3.FORWARD, -0.02)
	Props.put(_room, "trashbag", Vector3(5.1, 0, 5.5), 0.4, 0.9)
	Props.put(_room, "wooden_broom", Vector3(4.8, 0.12, 12.4), 0.2).rotation = Vector3(0, PI / 2, -0.12)
	_litter(AABB(Vector3(5.2, 0, 5.4), Vector3(7.6, 0, 7.0)), 36, ["blank", "form", "news", "pack_seeds"], 501)
	_rubble(Vector3(9.0, 0, 5.25), Vector2(4.0, 0.16), 70, 502)
	_lamp(Vector3(7.4, 2.88, 8.6), WARM, 2.0, 7.4, 0.35)
	_lamp(Vector3(11.6, 2.88, 7.8), COLD, 1.2, 5.6, 1.1, true, false)


func _table(at: Vector3) -> void:
	_slab(at + Vector3.UP * 0.74, Vector3(2.9, 0.03, 0.72), Props.surface("dirty_concrete", {"tile": 0.8, "relief": 0.1, "gloss": 0.5, "damp": 0.0, "grime": 0.7, "tint": Color(0.42, 0.52, 0.5)}))
	for s: int in [-1, 1]:
		_slab(at + Vector3(s * 1.25, 0.36, 0), Vector3(0.04, 0.72, 0.6), steel(Color(0.5, 0.55, 0.5), 0.4))
		_slab(at + Vector3(0, 0.44, s * 0.62), Vector3(2.7, 0.03, 0.28), planks(Color(0.66, 0.56, 0.42)))
		for k: int in [-1, 1]:
			_slab(at + Vector3(k * 1.1, 0.21, s * 0.62), Vector3(0.04, 0.42, 0.24), steel(Color(0.5, 0.55, 0.5), 0.4))
	_solid(at + Vector3.UP * 0.37, Vector3(2.9, 0.75, 0.72))
	for s: int in [-1, 1]:
		_solid(at + Vector3(0, 0.22, s * 0.62), Vector3(2.7, 0.45, 0.28))


func _kitchen_cabinet(at: Vector3) -> void:
	# Low cabinet; the leaf that opens belongs to things.gd.
	var cream := paint(Color(0.78, 0.76, 0.66), 0.25)
	for s: int in [-1, 1]:
		_slab(at + Vector3(s * 0.5, 0.42, 0), Vector3(0.025, 0.84, 0.46), cream)
	for y: float in [0.08, 0.45, 0.84]:
		_slab(at + Vector3(0, y, 0), Vector3(1.02, 0.025, 0.46), cream)
	_slab(at + Vector3(0, 0.42, -0.22), Vector3(1.0, 0.84, 0.015), cream)
	_slab(at + Vector3(0.25, 0.43, 0.225), Vector3(0.48, 0.74, 0.018), cream)
	_solid(at + Vector3(0, 0.42, -0.2), Vector3(1.02, 0.84, 0.06))
	_solid(at + Vector3(0.27, 0.42, 0.0), Vector3(0.48, 0.84, 0.46))
	_solid(at + Vector3(0, 0.86, 0), Vector3(1.02, 0.04, 0.46))
	Props.put(_room, "pot_enamel_01", at + Vector3(-0.2, 0.86, 0), 0.9, 1.2, "pot_enamel_01_base")
	Props.put(_room, "can_rusted", at + Vector3(0.3, 0.86, 0.05), 0.4, 0.8)


func _pantry() -> void:
	# Food store: shelves no higher than two metres, by the norms.
	_section("pantry")
	var tone := paintwork(Color(0.6, 0.6, 0.55), 1.2, 0.3)
	_floor(13.58, 18.2, 5.0, 9.6, 0.3)
	_wall_x(4.91, 13.4, 18.2, tone)
	_wall_x(9.69, 13.4, 18.2, tone)
	_wall_z(18.29, 4.82, 9.78, tone)
	for data: Array in [[17.8, 5.9], [17.8, 7.0], [17.8, 8.1], [15.0, 9.25], [16.1, 9.25]]:
		var along: bool = data[0] > 17.0
		Props.put(_room, "worn_metal_rack", Vector3(data[0], 0, data[1]), -PI / 2 if along else PI, 1.0)
		_solid(Vector3(data[0], 0.95, data[1]), Vector3(0.6, 1.9, 0.95) if along else Vector3(0.95, 1.9, 0.6))
	_rng.seed = 55
	for i: int in 34:
		# Tins by the row; those that swelled were swept to the floor.
		var shelf: float = [0.2, 0.93, 1.37][i % 3]
		var z := 5.6 + (i / 3) * 0.25
		_pipe(Vector3(17.7, shelf, z), Vector3(17.7, shelf + 0.075, z), 0.05, Props.plain([Color(0.42, 0.4, 0.34), Color(0.36, 0.16, 0.1), Color(0.24, 0.3, 0.34)][_rng.randi() % 3], 0.45, 0.55))
	for i: int in 9:
		var at := Vector3(16.6 + _rng.randf_range(-0.5, 0.6), 0.05, 6.4 + _rng.randf_range(-0.8, 1.6))
		_pipe(at + Vector3.LEFT * 0.04, at + Vector3.RIGHT * 0.04, 0.05, iron())
	Props.put(_room, "cardboard_box_01", Vector3(14.1, 0, 8.9), 0.3, 1.1)
	Props.put(_room, "cardboard_box_01", Vector3(14.1, 0.37, 8.95), 0.5, 1.0)
	_decal("st_ration", Vector3(15.6, 2.3, 5.01), 1.6, Vector3.BACK, 0.01)
	_litter(AABB(Vector3(14.1, 0, 5.9), Vector3(3.2, 0, 3.0)), 12, ["form", "blank"], 511)
	_lamp(Vector3(15.9, 2.86, 7.2), WARM, 1.4, 5.2, 0.5)


func _link() -> void:
	_section("link_east")
	var tone := paintwork(CREAM, 1.5, 0.5)
	_floor(8.4, 9.6, 13.0, 14.2, 0.8)
	_wall_z(8.31, 13.18, 14.02, tone)
	_wall_z(9.69, 13.18, 14.02, tone)


func _radio() -> void:
	# Radio room: alarm siren, wire broadcasting rack, a table for the operator on duty.
	_section("radio")
	var tone := paintwork(Color(0.3, 0.42, 0.4), 1.5, 0.3)
	_floor(6.58, 11.6, 14.2, 19.0, 0.2)
	_wall_x(14.11, 6.4, 11.78, tone, [[9.0, 0.95, 1.98]])
	_wall_x(19.09, 6.4, 11.78, tone)
	_wall_z(11.69, 14.02, 19.18, tone)
	_doorway(Vector3(9.0, 0, 14.11), false, 0.9, 1.95, -1.4, "", -1)
	_doorway(Vector3(6.49, 0, 18.2), true, 0.9, 1.95, -1.5, "n_radio")
	# Acoustic boards on the far wall, one torn off.
	for i: int in 9:
		if i == 5:
			continue
		_slab(Vector3(11.58, 1.55, 14.5 + i * 0.52), Vector3(0.03, 2.1, 0.5), Props.surface("dirty_concrete", {"tile": 3.2, "relief": 1.4, "damp": 0.4, "grime": 0.6, "tint": Color(0.56, 0.5, 0.4)}))
	_slab(Vector3(11.2, 0.5, 17.2), Vector3(0.03, 1.1, 0.5), Props.surface("dirty_concrete", {"tile": 3.2, "relief": 1.4, "damp": 0.4, "grime": 0.6, "tint": Color(0.56, 0.5, 0.4)}), false, Vector3(0, 0.2, 0.5))
	# Operator's table with a receiver and headphones hook.
	_slab(Vector3(10.0, 0.75, 18.6), Vector3(2.4, 0.04, 0.75), planks(Color(0.62, 0.48, 0.34)))
	for x: float in [8.9, 11.1]:
		_slab(Vector3(x, 0.37, 18.6), Vector3(0.05, 0.74, 0.68), planks(Color(0.55, 0.42, 0.3)))
	_solid(Vector3(10.0, 0.39, 18.6), Vector3(2.4, 0.78, 0.75))
	Props.put(_room, "SchoolChair_01", Vector3(9.7, 0, 17.85), PI + 0.3, 0.95)
	Props.put(_room, "vintage_telephone_wall_clock", Vector3(10.0, 1.7, 18.99), PI, 0.9)
	# Broadcasting rack: grey steel, meters and rows of switches.
	var grey := grey_steel()
	for i: int in 2:
		var z := 15.3 + i * 0.72
		_slab(Vector3(6.88, 0.95, z), Vector3(0.5, 1.9, 0.68), grey, true)
		for row: int in 3:
			_slab(Vector3(7.14, 0.62 + row * 0.48, z), Vector3(0.02, 0.42, 0.6), Props.plain(Color(0.13, 0.15, 0.14), 0.5))
			for k: int in 5:
				_pipe(Vector3(7.14, 0.55 + row * 0.48, z - 0.22 + k * 0.11), Vector3(7.18, 0.57 + row * 0.48, z - 0.22 + k * 0.11), 0.012, Props.plain(Color(0.5, 0.49, 0.45), 0.3))
			for s: int in [-1, 1]:
				_pipe(Vector3(7.14, 0.74 + row * 0.48, z + s * 0.13), Vector3(7.16, 0.74 + row * 0.48, z + s * 0.13), 0.055, Props.plain(Color(0.72, 0.7, 0.6), 0.3))
	_decal("p_siren", Vector3(8.0, 1.75, 14.21), 0.6, Vector3.BACK, 0.01)
	_decal("st_signal", Vector3(10.6, 2.35, 14.21), 1.5, Vector3.BACK, 0.005)
	for i: int in 3:
		_cable([Vector3(6.9, 1.9, 15.3 + i * 0.3), Vector3(7.4, 2.9, 16.0 + i * 0.4), Vector3(9.6, 2.95, 18.0 + i * 0.2), Vector3(10.2 + i * 0.2, 0.8, 18.9)], 0.008, 0.12)
	_litter(AABB(Vector3(7.5, 0, 14.6), Vector3(3.6, 0, 3.2)), 22, ["form", "blank", "blank"], 521)
	_lamp(Vector3(9.0, 2.88, 16.6), COLD, 1.7, 6.0, 0.6, true)
