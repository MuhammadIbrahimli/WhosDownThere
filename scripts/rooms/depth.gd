extends "res://scripts/rooms/room_kit.gd"
# The lower tier, 3.4 m down. Under water until the drainage pump runs:
# flight, corridor, compartment 7, the builders' cloakroom, a second exit that caved in.

const LEVEL := -3.4
const FLOOD := -1.35
const DRY := -3.375
const DRAIN_TIME := 42.0
var water_y := FLOOD
var _sheets: Array[MeshInstance3D] = []
var _barrier: CollisionShape3D
var _drops := GPUParticles3D.new()


func _ready() -> void:
	_stairs()
	_corridor()
	_hall()
	_cloakroom()
	Props.level = 0.0
	_water()
	set_process(false)


func _silt(pools: float = 1.0) -> Material:
	return Props.surface("concrete_floor_worn_001", {"tile": 0.4, "puddles": pools, "grime": 1.0, "floor_y": LEVEL, "tint": Color(0.5, 0.45, 0.36)})


func _drowned(dado: Color) -> Material:
	# Everything below the old water line wears the same brown skin.
	return Props.surface("worn_plaster_wall", {"tile": 0.42, "dado_top": 1.45, "paint_loss": 0.7, "damp": 1.0, "grime": 1.0, "floor_y": LEVEL, "tide": FLOOD, "tint": Color(0.74, 0.75, 0.7), "dado": dado})


func _stairs() -> void:
	_section("flight")
	const RUN := 7.0
	var angle := -atan(-LEVEL / RUN)
	var length := sqrt(RUN * RUN + LEVEL * LEVEL)
	_solid(Vector3(-8.5, LEVEL / 2, 1.0 - RUN / 2) + Vector3.DOWN.rotated(Vector3.RIGHT, angle) * 0.1, Vector3(1.9, 0.2, length), angle)
	var tread := Props.surface("damaged_concrete_floor", {"tile": 0.5, "floor_y": -20.0, "damp": 0.6, "grime": 0.9, "puddles": 0.35, "tint": Color(0.56, 0.55, 0.52)})
	for i: int in 20:
		_slab(Vector3(-8.5, -0.085 - i * 0.17, 1.0 - (i + 0.5) * 0.35), Vector3(1.8, 0.17, 0.37), tread, false, Vector3(0, sin(i * 9.0) * 0.004, 0))
	var side_wall := Props.surface("concrete_wall_008", {"tile": 0.36, "damp": 1.0, "grime": 0.5, "tide": FLOOD, "floor_y": LEVEL, "tint": Color(0.7, 0.7, 0.67)})
	for s: int in [-1, 1]:
		_slab(Vector3(-8.5 + s * 1.0, -0.2, -2.5), Vector3(0.2, 6.4, 7.0), side_wall, true)
		_slab(Vector3(-8.5 + s * 1.02, 1.5, 0.95), Vector3(0.24, 3.0, 0.14), side_wall)
		_pipe(Vector3(-8.5 + s * 0.84, 0.92, 1.0), Vector3(-8.5 + s * 0.84, LEVEL + 0.92, -6.0), 0.02, iron())
		for i: int in 6:
			_pipe(Vector3(-8.5 + s * 0.84, -i * 0.68 - 0.02, 1.0 - i * 1.4), Vector3(-8.5 + s * 0.84, 0.92 - i * 0.68, 1.0 - i * 1.4), 0.013, iron())
	_slab(Vector3(-8.5, 1.4, -2.5), Vector3(1.9, 0.2, length + 0.3), concrete(Color(0.6, 0.6, 0.58)), false, Vector3(angle, 0, 0))
	_solid(Vector3(-8.5, 1.4, -2.5), Vector3(1.9, 0.2, length + 0.3), angle)
	_decal("st_level2", Vector3(-9.39, 1.35, -0.1), 1.0, Vector3.RIGHT, 0.02)
	_decal("t_mrk", Vector3(-7.61, 0.9, -0.4), 0.55, Vector3.LEFT, 0.05)
	_rubble(Vector3(-9.2, 0.02, 0.9), Vector2(0.2, 0.1), 18, 601)
	_lamp(Vector3(-8.5, 2.0, -1.4), WARM, 1.1, 5.6, 0.7)


func _corridor() -> void:
	_section("corridor_low", LEVEL)
	var tone := _drowned(Color(0.2, 0.32, 0.27))
	_slab(Vector3(-8.5, -0.1, -13.0), Vector3(2.2, 0.2, 14.0), _silt(), true)
	_slab(Vector3(-8.5, 3.1, -13.0), Vector3(2.2, 0.2, 14.0), concrete(Color(0.6, 0.6, 0.57)), true)
	_wall_z(-7.31, -20.2, -5.9, tone, [[-12.4, 0.95, 1.98]])
	_wall_z(-9.69, -20.2, -5.9, tone, [[-15.2, 0.95, 1.98], [-8.6, 0.95, 1.98]])
	for s: int in [-1, 1]:
		_slab(Vector3(-8.5 + s * 1.0, 1.5, -6.02), Vector3(0.22, 3.0, 0.1), tone)
	var green := paint(Color(0.2, 0.46, 0.28), 0.65)
	_pipe(Vector3(-9.35, 2.6, -6.1), Vector3(-9.35, 2.6, -19.0), 0.11, green)
	_pipe(Vector3(-7.6, 2.72, -6.1), Vector3(-7.6, 2.72, -19.4), 0.05, iron())
	for i: int in 7:
		_slab(Vector3(-9.35, 2.85, -7.0 - i * 1.9), Vector3(0.03, 0.3, 0.05), iron())
		if i % 2 == 0:
			_slab(Vector3(-8.5, 2.94, -7.6 - i * 1.9), Vector3(2.2, 0.12, 0.22), concrete(Color(0.52, 0.52, 0.5)))
	_doorway(Vector3(-7.31, 0, -12.4), true, 0.9, 1.95, -1.5, "n_cloak")
	_doorway(Vector3(-9.69, 0, -8.6), true, 0.9, 1.95, 1.6, "n_7", -1)
	_doorway(Vector3(-9.69, 0, -15.2), true, 0.9, 1.95, 1.3, "", -1)
	# The second exit: the roof of its lock gave way and the ground came in.
	var earth := Props.surface("dirty_concrete", {"tile": 0.8, "damp": 0.0, "grime": 0.6, "relief": 1.6, "tint": Color(0.24, 0.17, 0.12)})
	_rng.seed = 610
	for i: int in 26:
		var size := _rng.randf_range(0.35, 0.95)
		var at := Vector3(-8.5 + _rng.randf_range(-0.95, 0.95), 0, -19.9 + _rng.randf_range(-0.2, 0.3))
		at.y = _rng.randf_range(0.0, 2.6)
		at.z += (2.6 - at.y) * 0.32
		_slab(at, Vector3(size, size * 0.7, size * 0.8), earth, false, Vector3(_rng.randf() * 3, _rng.randf() * 3, _rng.randf()))
	_rubble(Vector3(-8.5, 0, -18.6), Vector2(1.0, 0.8), 160, 611, earth)
	_solid(Vector3(-8.5, 1.5, -19.7), Vector3(2.2, 3.0, 1.0))
	for i: int in 9:
		# Roots found the gap long ago.
		var top := Vector3(-9.3 + i * 0.2, 3.0, -19.0 + 0.1 * sin(i * 3.0))
		_cable([top, top + Vector3(0.05 * sin(i * 2.0), -0.35 - 0.1 * (i % 3), 0.12), top + Vector3(0.1 * sin(i * 5.0), -0.8 - 0.22 * (i % 4), 0.1)], 0.006, 0.02, Color(0.12, 0.08, 0.05))
	_decal("n_exit", Vector3(-7.41, 1.95, -17.6), 0.8, Vector3.LEFT, 0.12)
	_decal("scratch_low", Vector3(-9.59, 1.15, -18.2), 0.8, Vector3.RIGHT, 0.0)
	_rubble(Vector3(-8.5, 0, -12.0), Vector2(1.0, 5.5), 160, 612, _silt(0.0))
	_lamp(Vector3(-8.5, 2.86, -10.6), WARM, 1.2, 6.2, 1.8)
	_lamp(Vector3(-8.5, 2.86, -17.0), COLD, 0.7, 4.6, 2.2, true, false)


func _hall() -> void:
	_section("hall_low", LEVEL)
	var tone := _drowned(Color(0.34, 0.33, 0.27))
	_slab(Vector3(-14.69, -0.1, -12.0), Vector3(9.82, 0.2, 10.0), _silt(), true)
	_slab(Vector3(-14.69, 3.1, -12.0), Vector3(9.82, 0.2, 10.0), concrete(Color(0.6, 0.6, 0.57)), true)
	_wall_z(-19.69, -17.2, -6.8, tone)
	_wall_x(-17.09, -19.6, -9.78, tone)
	_wall_x(-6.91, -19.6, -9.78, tone)
	for z: float in [-14.0, -10.0]:
		_slab(Vector3(-14.7, 1.5, z), Vector3(0.4, 3.0, 0.4), tone, true)
	_slab(Vector3(-14.7, 2.88, -12.0), Vector3(0.34, 0.24, 10.0), concrete(Color(0.55, 0.55, 0.52)))
	# Water lifted the crates, carried them and set them down as it liked.
	_rng.seed = 620
	for data: Array in [[-18.6, -8.0, 0.3, 0.0], [-17.4, -7.8, 1.2, 0.1], [-18.3, -9.6, 0.8, 0.0], [-12.6, -16.2, 0.4, 0.0], [-11.4, -16.0, -0.3, 0.12], [-16.5, -15.9, 1.0, 0.0]]:
		var hub := Node3D.new()
		_room.add_child(hub)
		hub.position = Vector3(data[0], 0.24, data[1])
		hub.rotation = Vector3(data[3], data[2], data[3] * 0.6)
		var wood := planks(Color(0.34, 0.29, 0.22))
		for i: int in 3:
			_slab(Vector3(0, -0.15 + i * 0.15, 0.31), Vector3(1.0, 0.14, 0.02), wood, false, Vector3.ZERO, hub)
			_slab(Vector3(0, -0.15 + i * 0.15, -0.31), Vector3(1.0, 0.14, 0.02), wood, false, Vector3.ZERO, hub)
		_slab(Vector3(0, 0.0, 0), Vector3(0.98, 0.42, 0.58), wood, false, Vector3.ZERO, hub)
		_solid(Vector3(data[0], 0.24, data[1]), Vector3(1.0, 0.5, 0.8))
	# Rubber boat somebody crossed the lake in, and its paddle.
	var hull := Props.plain(Color(0.14, 0.17, 0.12), 0.55)
	var boat := Node3D.new()
	_room.add_child(boat)
	boat.position = Vector3(-12.2, 0.0, -9.0)
	boat.rotation.y = 0.5
	for s: int in [-1, 1]:
		_pipe(Vector3(s * 0.42, 0.16, -0.75), Vector3(s * 0.42, 0.13, 0.75), 0.15, hull, boat)
		_pipe(Vector3(s * 0.42, 0.16, -0.75), Vector3(0, 0.19, -1.12), 0.14, hull, boat)
		_pipe(Vector3(s * 0.42, 0.13, 0.75), Vector3(0, 0.12, 1.05), 0.13, hull, boat)
	_slab(Vector3(0, 0.05, 0), Vector3(0.8, 0.02, 1.7), hull, false, Vector3.ZERO, boat)
	_slab(Vector3(0, 0.2, 0.1), Vector3(0.85, 0.02, 0.2), planks(Color(0.5, 0.4, 0.3)), false, Vector3.ZERO, boat)
	_pipe(Vector3(0.2, 0.3, -0.7), Vector3(-0.35, 0.28, 0.9), 0.016, planks(Color(0.6, 0.48, 0.34)), boat)
	_slab(Vector3(-0.4, 0.28, 1.05), Vector3(0.16, 0.015, 0.36), planks(Color(0.6, 0.48, 0.34)), false, Vector3(0, -0.33, 0), boat)
	_solid(Vector3(-12.2, 0.15, -9.0), Vector3(1.3, 0.3, 1.9))
	# Racks toppled by the water; barrels with the bottoms rusted through.
	for data: Array in [[-17.8, -13.2, 0.2], [-18.0, -15.0, -0.1]]:
		var rack := Props.put(_room, "worn_metal_rack", Vector3(data[0], 0.3, data[1]), data[2], 1.0)
		rack.rotation = Vector3(-PI / 2 + 0.03, data[2], 0)
		_solid(Vector3(data[0], 0.3, data[1] - 0.6), Vector3(1.0, 0.6, 1.9))
	for data: Array in [[-10.5, -11.2, 0.0], [-10.4, -11.85, 0.4], [-13.2, -13.1, 1.0]]:
		var barrel := Props.put(_room, "Barrel_01", Vector3(data[0], 0.0, data[1]), data[2], 1.0)
		if data[2] > 0.9:
			barrel.position.y = 0.28
			barrel.rotation = Vector3(PI / 2, data[2], 0)
		_solid(Vector3(data[0], 0.4, data[1]), Vector3(0.56, 0.9, 0.56))
	_decal("st_builders", Vector3(-14.7, 1.95, -6.99), 2.6, Vector3.FORWARD, 0.0)
	_rubble(Vector3(-14.7, 0, -12.0), Vector2(4.6, 4.6), 240, 621, _silt(0.0))
	_lamp(Vector3(-12.2, 2.86, -12.0), WARM, 1.8, 7.0, 1.4)
	_lamp(Vector3(-17.4, 2.86, -10.4), COLD, 1.4, 5.6, 2.0, true, false)


func _cloakroom() -> void:
	_section("cloakroom", LEVEL)
	var tone := _drowned(Color(0.42, 0.3, 0.2))
	_slab(Vector3(-4.41, -0.1, -13.6), Vector3(5.62, 0.2, 5.8), _silt(0.8), true)
	_slab(Vector3(-4.41, 3.1, -13.6), Vector3(5.62, 0.2, 5.8), concrete(Color(0.6, 0.6, 0.57)), true)
	_wall_z(-1.51, -16.7, -10.5, tone)
	_wall_x(-16.59, -7.22, -1.42, tone)
	_wall_x(-10.61, -7.22, -1.42, tone)
	# Seventeen iron hooks along the wall, a bench under them. Sixteen are empty.
	_slab(Vector3(-4.3, 1.72, -16.46), Vector3(5.2, 0.16, 0.03), planks(Color(0.32, 0.27, 0.2)))
	for i: int in 17:
		var x := -6.7 + i * 0.3
		_pipe(Vector3(x, 1.72, -16.44), Vector3(x, 1.7, -16.34), 0.008, iron())
		_pipe(Vector3(x, 1.7, -16.34), Vector3(x, 1.76, -16.32), 0.008, iron())
	_decal("hooks", Vector3(-4.3, 1.9, -16.49), 5.1, Vector3.BACK)
	for i: int in 2:
		_slab(Vector3(-4.3, 0.44, -16.12 + i * 0.16), Vector3(5.0, 0.03, 0.15), planks(Color(0.34, 0.28, 0.2)))
	for x: float in [-6.6, -4.3, -2.0]:
		_slab(Vector3(x, 0.21, -16.05), Vector3(0.05, 0.42, 0.32), iron())
	_solid(Vector3(-4.3, 0.22, -16.05), Vector3(5.0, 0.45, 0.34))
	_coat(Vector3(-1.9, 1.7, -16.3))
	Props.put(_room, "rubber_boots", Vector3(-1.98, 0, -15.72), PI + 0.1, 1.0, "rubber_boots_dirty_l")
	Props.put(_room, "rubber_boots", Vector3(-1.8, 0, -15.74), PI - 0.05, 1.0, "rubber_boots_dirt_r")
	Props.put(_room, "rusted_spade_01", Vector3(-1.72, 0.52, -13.4), 0, 1.0).rotation = Vector3(0, 0, -0.14)
	Props.put(_room, "wooden_bucket_01", Vector3(-6.7, 0, -11.1), 0.5, 0.9)
	_slab(Vector3(-4.6, 0.72, -13.3), Vector3(1.5, 0.05, 0.8), planks(Color(0.36, 0.3, 0.22)))
	for x: float in [-5.25, -3.95]:
		for z: float in [-13.62, -12.98]:
			_slab(Vector3(x, 0.35, z), Vector3(0.07, 0.7, 0.07), planks(Color(0.32, 0.27, 0.2)))
	_solid(Vector3(-4.6, 0.37, -13.3), Vector3(1.5, 0.75, 0.8))
	_rubble(Vector3(-4.4, 0, -13.6), Vector2(2.6, 2.6), 100, 631, _silt(0.0))
	_lamp(Vector3(-4.4, 2.86, -13.6), WARM, 1.2, 5.8, 0.9)


func _coat(at: Vector3) -> void:
	# Quilted work jacket, still wet, on the seventeenth hook.
	var cloth := Props.surface("dirty_concrete", {"tile": 2.0, "relief": 0.7, "damp": 0.0, "grime": 0.4, "gloss": 0.35, "floor_y": LEVEL, "tint": Color(0.085, 0.09, 0.075)})
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 16
	const SIDES := 20
	for j: int in ROWS + 1:
		var t := j / float(ROWS)
		var wide := lerpf(0.035, 0.2, smoothstep(0.0, 0.2, t)) + 0.035 * t + 0.008 * sin(t * 34.0)
		var deep := lerpf(0.03, 0.075, smoothstep(0.0, 0.25, t)) + 0.02 * t + 0.006 * sin(t * 34.0)
		for i: int in SIDES + 1:
			var a := i * TAU / SIDES
			var fold := 1.0 + 0.09 * sin(a * 5.0 + t * 3.0) * t
			tool.set_uv(Vector2(i / float(SIDES), t))
			tool.add_vertex(Vector3(cos(a) * wide * fold, -t * 0.86, sin(a) * deep * fold))
	for j: int in ROWS:
		for i: int in SIDES:
			var q := j * (SIDES + 1) + i
			for k: int in [q, q + 1, q + SIDES + 1, q + 1, q + SIDES + 2, q + SIDES + 1]:
				tool.add_index(k)
	tool.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = tool.commit()
	body.material_override = cloth
	body.position = at + Vector3(0, 0, 0.02)
	_room.add_child(body)
	for s: int in [-1, 1]:
		_pipe(at + Vector3(s * 0.17, -0.12, 0.02), at + Vector3(s * 0.25, -0.42, 0.05), 0.058, cloth)
		_pipe(at + Vector3(s * 0.25, -0.4, 0.05), at + Vector3(s * 0.24, -0.72, 0.07), 0.05, cloth)


# ---- water ---------------------------------------------------------------

func _water() -> void:
	_section("water")
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://scripts/rooms/water.gdshader")
	for data: Array in [[Vector2(-8.5, -2.5), Vector2(1.8, 7.0)], [Vector2(-8.5, -13.0), Vector2(2.2, 14.0)], [Vector2(-14.69, -12.0), Vector2(9.9, 10.0)], [Vector2(-4.41, -13.6), Vector2(5.8, 5.9)]]:
		var plane := PlaneMesh.new()
		plane.size = data[1]
		var node := MeshInstance3D.new()
		node.mesh = plane
		node.material_override = skin
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(data[0].x, FLOOD, data[0].y)
		_room.add_child(node)
		_sheets.append(node)
	_barrier = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 5.0, 0.4)
	_barrier.shape = shape
	_barrier.position = Vector3(-8.5, 0.0, -1.75)
	_room.add_child(_barrier)


func flooded() -> bool:
	return water_y > DRY + 0.15


func set_drained(on: bool, at_once: bool) -> void:
	# The host's pump runs, everyone's water goes down by the same clock.
	if at_once:
		water_y = DRY if on else FLOOD
		set_process(false)
		_show()
	elif on and flooded():
		set_process(true)


func _process(delta: float) -> void:
	water_y = move_toward(water_y, DRY, (FLOOD - DRY) / DRAIN_TIME * delta)
	_show()
	if water_y <= DRY:
		set_process(false)


func _show() -> void:
	for sheet: MeshInstance3D in _sheets:
		sheet.position.y = water_y
	if _barrier:
		_barrier.set_deferred("disabled", not flooded())
