extends "res://scripts/rooms/room_kit.gd"
# Where the boys meet: a yard behind garages at the edge of five-storey blocks, November dusk.

const BUILDING = preload("res://scripts/rooms/building.gdshader")
const FENCE_Z := 52.0
var _fire: Flicker


func _ready() -> void:
	_section("camp")
	_grounds()
	_entrance()
	_garages()
	_fence()
	_meeting_place()
	_heating_main()
	_street()
	_houses()


static func asphalt(snow: float = 0.35) -> Material:
	return Props.surface("dirty_concrete", {"tile": 0.33, "floor_y": 4.0, "damp": 0.0, "grime": 0.7, "puddles": 0.85, "snow": snow, "tint": Color(0.34, 0.34, 0.36)})


static func soil(snow: float = 0.55) -> Material:
	return Props.surface("damaged_concrete_floor", {"tile": 0.6, "floor_y": 0.0, "damp": 0.0, "grime": 0.4, "snow": snow, "relief": 1.8, "tint": Color(0.2, 0.17, 0.12)})


func _grounds() -> void:
	# The asphalt is cut out around the shaft of the emergency exit.
	_slab(Vector3(-1.325, 3.88, 47), Vector3(10.35, 0.24, 10), asphalt(), true)
	_slab(Vector3(5.625, 3.88, 47), Vector3(1.75, 0.24, 10), asphalt(), true)
	_slab(Vector3(4.3, 3.88, 42.75), Vector3(0.9, 0.24, 1.5), asphalt(), true)
	_slab(Vector3(4.3, 3.88, 48.4), Vector3(0.9, 0.24, 7.2), asphalt(), true)
	# Earth mound over the shelter with dry grass on it.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bumps := FastNoiseLite.new()
	bumps.frequency = 0.16
	const N := 44
	for j: int in N + 1:
		for i: int in N + 1:
			var x := lerpf(-34, 34, i / float(N))
			var z := lerpf(42.05, 2, pow(j / float(N), 1.6))
			var rise := smoothstep(42.1, 39.0, z) * smoothstep(20, 29, z) * smoothstep(13, 6, absf(x))
			var y := 4.0 + 2.05 * rise + bumps.get_noise_2d(x, z) * 0.35 * smoothstep(42, 40, z)
			if z > 41.0:
				y = maxf(y, 5.7 * float(absf(x) < 6.6) + 4.0 * float(absf(x) >= 6.6)) if absf(x) > 1.75 else y
			tool.set_uv(Vector2(x, z))
			tool.add_vertex(Vector3(x, y, z))
	for j: int in N:
		for i: int in N:
			var x := lerpf(-34, 34, (i + 0.5) / N)
			var z := lerpf(42.05, 2, pow((j + 0.5) / N, 1.6))
			if absf(x) < 2.6 and z > 33.5:
				continue
			var q := j * (N + 1) + i
			for k: int in [q, q + N + 1, q + 1, q + 1, q + N + 1, q + N + 2]:
				tool.add_index(k)
	tool.generate_normals()
	var hill := MeshInstance3D.new()
	hill.mesh = tool.commit()
	hill.material_override = soil()
	_room.add_child(hill)
	_grass(Vector3(-4.2, 5.75, 40.6), Vector2(2.3, 1.0), 260, 4)
	_grass(Vector3(4.2, 5.75, 40.6), Vector2(2.3, 1.0), 260, 5)
	_grass(Vector3(-6.0, 4.0, 47), Vector2(0.4, 4.6), 180, 6)
	_grass(Vector3(0, 4.0, 51.7), Vector2(6.2, 0.25), 200, 7)


func _grass(at: Vector3, spread: Vector2, amount: int, seed_value: int) -> void:
	_rng.seed = seed_value
	var blade := SurfaceTool.new()
	blade.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 7:
		var a := i * 0.9
		var base := Vector3(cos(a), 0, sin(a)) * 0.03
		var tip := Vector3(cos(a) * 0.16, 0.3 + 0.12 * sin(i * 4.0), sin(a) * 0.16)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.005
		for v: Vector3 in [base - side, base + side, tip]:
			blade.set_normal(Vector3(0, 0.8, 0.6))
			blade.add_vertex(v)
	var tufts := MultiMesh.new()
	tufts.transform_format = MultiMesh.TRANSFORM_3D
	tufts.mesh = blade.commit()
	tufts.instance_count = amount
	for i: int in amount:
		var size := _rng.randf_range(0.5, 1.25)
		tufts.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.6, 1.2), size)), at + Vector3(_rng.randf_range(-spread.x, spread.x), -0.02, _rng.randf_range(-spread.y, spread.y))))
	var node := MultiMeshInstance3D.new()
	node.multimesh = tufts
	var mat := Props.plain(Color(0.26, 0.2, 0.105), 0.95).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(node)


func _entrance() -> void:
	# Concrete head-house set into the mound.
	var old := Props.surface("concrete_floor_damaged_01", {"tile": 0.33, "floor_y": 4.0, "damp": 0.9, "grime": 0.7, "tint": Color(0.66, 0.67, 0.65)})
	for side: int in [-1, 1]:
		_slab(Vector3(side * 4.1, 4.9, 42), Vector3(4.8, 1.8, 0.25), old, true)
		_slab(Vector3(side * 1.65, 5.28, 42), Vector3(0.26, 2.56, 0.48), old, true)
		_slab(Vector3(side * 4.1, 5.83, 42), Vector3(4.9, 0.09, 0.4), Props.surface("dirty_concrete", {"tile": 0.4, "snow": 0.8, "damp": 0.0, "tint": Color(0.5, 0.5, 0.5)}))
		_slab(Vector3(side * 1.95, 6.2, 39.8), Vector3(0.22, 1.6, 4.3), old)
	_slab(Vector3(0, 6.7, 41.9), Vector3(3.7, 0.4, 0.82), old, true)
	_slab(Vector3(0, 6.95, 39.9), Vector3(4.3, 0.18, 4.9), Props.surface("dirty_concrete", {"tile": 0.4, "snow": 0.9, "damp": 0.0, "tint": Color(0.5, 0.5, 0.5)}))
	# The opening was walled up years ago; the old plate stayed on the lintel.
	_bricks(Vector3(0, 4.0, 42.0), Vector2(3.06, 2.52), Vector3.BACK, 401)
	_solid(Vector3(0, 5.3, 42.0), Vector3(3.1, 2.7, 0.2))
	for side: int in [-1, 1]:
		_slab(Vector3(side * 1.49, 5.25, 42.16), Vector3(0.09, 2.5, 0.12), grey_steel())
		for y: float in [4.5, 6.0]:
			_pipe(Vector3(side * 1.44, y - 0.09, 42.24), Vector3(side * 1.44, y + 0.09, 42.24), 0.035, iron())
	_decal("shelter", Vector3(-3.0, 5.0, 42.13), 0.62, Vector3.BACK, -0.02)
	_decal("t_soen", Vector3(-4.95, 4.75, 42.13), 1.5, Vector3.BACK, 0.03)
	_decal("t_mrk", Vector3(0.5, 4.75, 42.07), 0.7, Vector3.BACK, -0.05)
	_decal("t_vint", Vector3(3.0, 4.95, 42.13), 0.9, Vector3.BACK, 0.05)
	# Mushroom of the air intake on the mound.
	_pipe(Vector3(-4.6, 5.5, 39.6), Vector3(-4.6, 7.0, 39.6), 0.28, iron())
	_pipe(Vector3(-4.6, 7.0, 39.6), Vector3(-4.6, 7.14, 39.6), 0.48, iron())
	_rubble(Vector3(1.9, 4.0, 42.6), Vector2(0.4, 0.3), 50, 12)
	_rubble(Vector3(-2.2, 4.0, 42.5), Vector2(0.7, 0.25), 60, 13)


func _garages() -> void:
	# A row of steel garages closes the yard on the right.
	_solid(Vector3(6.5, 5.3, 47), Vector3(0.2, 2.6, 10))
	var paints := [Color(0.42, 0.5, 0.42), Color(0.62, 0.36, 0.26), Color(0.36, 0.45, 0.56)]
	for i: int in 3:
		var z := 43.95 + i * 3.3
		var body := Props.surface("rusty_painted_metal", {"tile": 0.45, "metallic": 0.2, "rust": 0.36, "floor_y": 4.0, "damp": 0.5, "grime": 0.7, "tint": paints[i]})
		_slab(Vector3(9.15, 5.2, z), Vector3(5.4, 2.4, 3.2), body)
		_slab(Vector3(9.1, 6.46, z), Vector3(5.7, 0.1, 3.36), Props.surface("dirty_concrete", {"tile": 0.4, "snow": 0.95, "damp": 0.0, "tint": Color(0.28, 0.28, 0.3)}), false, Vector3(0, 0, 0.035))
		for leaf: int in [-1, 1]:
			_slab(Vector3(6.43, 5.12, z + leaf * 0.66), Vector3(0.05, 2.02, 1.26), body)
			for y: float in [4.2, 5.1, 6.05]:
				_slab(Vector3(6.39, y, z + leaf * 0.66), Vector3(0.05, 0.05, 1.26), body)
			_slab(Vector3(6.39, 5.12, z + leaf * 1.27), Vector3(0.05, 2.02, 0.05), body)
			for y: float in [4.5, 5.8]:
				_pipe(Vector3(6.38, y - 0.08, z + leaf * 1.3), Vector3(6.38, y + 0.08, z + leaf * 1.3), 0.025, iron())
		_slab(Vector3(6.37, 5.05, z), Vector3(0.06, 0.09, 0.22), iron())
		_pipe(Vector3(6.33, 4.95, z), Vector3(6.33, 5.01, z), 0.035, Props.plain(Color(0.28, 0.24, 0.12), 0.4, 0.7))
		_decal("garage_" + str([14, 17, 21][i]), Vector3(6.4, 5.55, z + 0.6), 0.42, Vector3.LEFT, 0.02)
	_decal("advert", Vector3(6.39, 5.3, 44.55), 0.22, Vector3.LEFT, 0.06)
	_decal("t_bolt", Vector3(6.38, 4.75, 50.3), 0.7, Vector3.LEFT, 0.03)


func _fence() -> void:
	# The diamond-faced concrete fence known from every industrial edge of town.
	_solid(Vector3(0, 5.3, FENCE_Z), Vector3(13, 2.6, 0.18))
	_solid(Vector3(-6.5, 5.3, 47), Vector3(0.2, 2.6, 10))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 6
	const ROWS := 4
	for r: int in ROWS:
		for c: int in COLS:
			var w := 2.7 / COLS
			var h := 1.9 / ROWS
			var mid := Vector3(-1.35 + (c + 0.5) * w, -0.95 + (r + 0.5) * h, 0.13)
			var ring := [mid + Vector3(-w / 2, 0, -0.09), mid + Vector3(0, -h / 2, -0.09), mid + Vector3(w / 2, 0, -0.09), mid + Vector3(0, h / 2, -0.09)]
			for k: int in 4:
				var a: Vector3 = ring[k]
				var b: Vector3 = ring[(k + 1) % 4]
				tool.set_normal((b - a).cross(mid - a).normalized())
				for v: Vector3 in [a, mid, b]:
					tool.add_vertex(v)
	var diamonds := tool.commit()
	var gray := Props.surface("concrete_wall_008", {"tile": 0.5, "floor_y": 4.0, "damp": 0.9, "grime": 0.8, "tint": Color(0.6, 0.61, 0.6)})
	for i: int in 9:
		var side := i >= 5
		var at := Vector3(-6.0 + i * 3.0, 5.25, FENCE_Z) if not side else Vector3(-6.5, 5.25, 50.5 - (i - 5) * 3.0)
		var turn := PI if not side else PI / 2
		var lean := 0.03 * sin(i * 4.0)
		_slab(at, Vector3(2.96, 2.5, 0.1), gray, false, Vector3(lean, turn, 0))
		var face := MeshInstance3D.new()
		face.mesh = diamonds
		face.material_override = gray
		face.position = at
		face.rotation = Vector3(lean, turn, 0)
		_room.add_child(face)
		_slab(at + Vector3(1.5, 0, 0).rotated(Vector3.UP, turn), Vector3(0.2, 2.7, 0.2), gray)
	_decal("t_soen", Vector3(-3.2, 5.2, FENCE_Z - 0.2), 2.0, Vector3.FORWARD, 0.02)
	# Barbed wire is long gone; brackets stay.
	for i: int in 5:
		_pipe(Vector3(-4.5 + i * 3, 6.5, FENCE_Z), Vector3(-4.5 + i * 3, 6.85, FENCE_Z - 0.2), 0.014, iron())


func _meeting_place() -> void:
	# Pallet table with the evening's supplies, seats, and a drum with embers.
	_solid(Vector3(-2.9, 4.4, 44.5), Vector3(1.3, 0.8, 1.0))
	Props.put(_room, "wooden_military_crate", Vector3(-2.9, 4.0, 44.5), 0.08, 1.05)
	for i: int in 5:
		_slab(Vector3(-2.9, 4.51, 44.1 + i * 0.2), Vector3(1.35, 0.022, 0.17), planks(Color(0.7, 0.62, 0.5)), false, Vector3(0, sin(i * 5.0) * 0.02, 0))
	_decal("note_list", Vector3(-2.6, 4.525, 44.62), 0.2, Vector3.UP, 0.3)
	_decal("pack_chips", Vector3(-3.25, 4.527, 44.4), 0.17, Vector3.UP, -0.5)
	Props.put(_room, "modified_thermos", Vector3(-2.45, 4.525, 44.3), 0.5, 0.9)
	Props.put(_room, "cassette_player", Vector3(-3.35, 4.54, 44.75), 0.9, 1.0)
	_bottle(Vector3(-2.95, 4.525, 44.22), false, Color(0.75, 0.42, 0.1, 0.55), 3)
	Props.put(_room, "old_tyre", Vector3(-1.75, 4.1, 45.6), 0.4, 1.0).rotation.x = PI / 2
	Props.put(_room, "old_tyre", Vector3(-1.75, 4.28, 45.62), 1.4, 1.0).rotation.x = PI / 2
	Props.put(_room, "old_tyre", Vector3(-4.35, 4.1, 45.4), 0.9, 1.05).rotation.x = PI / 2
	Props.put(_room, "wooden_crate_02", Vector3(-4.75, 4.0, 44.0), 0.15, 0.95)
	_solid(Vector3(-4.75, 4.2, 44.0), Vector3(0.55, 0.45, 1.1))
	# Fire drum.
	Props.put(_room, "Barrel_01", Vector3(-3.15, 4.0, 46.6), 0.7, 0.95)
	_solid(Vector3(-3.15, 4.42, 46.6), Vector3(0.52, 0.84, 0.52))
	_embers(Vector3(-3.15, 4.83, 46.6))
	# Scrap on the right: slabs, tyres, bin bags, a child's sledge of planks.
	_solid(Vector3(4.6, 4.3, 50.6), Vector3(2.4, 0.6, 1.5))
	for i: int in 3:
		_slab(Vector3(4.6 + i * 0.08, 4.13 + i * 0.2, 50.6 + i * 0.05), Vector3(2.4, 0.17, 1.35), concrete(Color(0.55, 0.55, 0.53)), false, Vector3(0, i * 0.07, 0.01))
	Props.put(_room, "rusted_spade_01", Vector3(3.3, 4.55, 50.2), 0.3).rotation = Vector3(0, 0.4, 0.25)
	Props.put(_room, "metal_trash_can", Vector3(5.75, 4.0, 47.7), 0.9, 0.95, "metal_trash_can_rust")
	Props.put(_room, "trashbag", Vector3(5.6, 4.0, 48.5), 0.3, 1.1)
	Props.put(_room, "trashbag", Vector3(5.1, 4.0, 48.15), 2.1, 0.9)
	_solid(Vector3(5.65, 4.4, 47.95), Vector3(0.8, 0.8, 1.3))
	_litter(AABB(Vector3(-5.4, 4.0, 43.0), Vector3(11, 0, 8)), 26, ["pack_chips", "pack_seeds", "news", "blank", "pack_noodle"], 41, 1.0)
	_bottle(Vector3(4.2, 4.0, 45.7), true, Color(0.2, 0.42, 0.18, 0.5), 15)


func _embers(at: Vector3) -> void:
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.15
	way.direction = Vector3.UP
	way.spread = 9
	way.initial_velocity_min = 0.35
	way.initial_velocity_max = 0.8
	way.gravity = Vector3(0, 0.5, 0)
	way.scale_min = 0.6
	way.scale_max = 1.3
	var fade := CurveTexture.new()
	fade.curve = Curve.new()
	fade.curve.add_point(Vector2(0, 0.35))
	fade.curve.add_point(Vector2(0.25, 1))
	fade.curve.add_point(Vector2(1, 0))
	way.scale_curve = fade
	var fire := GPUParticles3D.new()
	fire.amount = 34
	fire.lifetime = 0.75
	fire.process_material = way
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.34)
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://scripts/rooms/flame.gdshader")
	quad.material = flame
	fire.draw_pass_1 = quad
	fire.position = at
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(fire)
	_fire = Flicker.new()
	_fire.light_color = Color(1, 0.58, 0.27)
	_fire.light_energy = 3.2
	_fire.omni_range = 7.5
	_fire.position = at + Vector3.UP * 0.35
	_fire.shadow_enabled = true
	_fire.shadow_bias = 0.08
	_fire.distance_fade_enabled = true
	_fire.distance_fade_begin = 20
	_room.add_child(_fire)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_fire.light_energy = 1.9 + 0.55 * sin(t * 9.0) * sin(t * 5.3) + 0.3 * sin(t * 23.0)


func _heating_main() -> void:
	# Foil-wrapped heating pipes on concrete rests cross behind the fence.
	var foil := Props.surface("worn_plaster_wall", {"tile": 1.1, "metallic": 0.55, "relief": 2.2, "damp": 0.0, "grime": 0.2, "floor_y": 0.0, "tint": Color(0.72, 0.74, 0.76)})
	for i: int in 2:
		_pipe(Vector3(-12, 7.1, 53.6 + i * 0.75), Vector3(14, 7.1, 53.6 + i * 0.75), 0.3, foil)
	for i: int in 5:
		_slab(Vector3(-9 + i * 5, 5.4, 54), Vector3(0.35, 2.9, 1.5), concrete(Color(0.5, 0.5, 0.5)))


func _street() -> void:
	# Concrete lamp post with a sodium head, wires and bare birches.
	var post := concrete(Color(0.55, 0.55, 0.54))
	_pipe(Vector3(6.2, 4.0, 51.4), Vector3(6.2, 10.6, 51.4), 0.11, post)
	_solid(Vector3(6.2, 5.3, 51.4), Vector3(0.3, 2.6, 0.3))
	_pipe(Vector3(6.2, 10.4, 51.4), Vector3(4.9, 10.9, 50.4), 0.03, iron())
	var shade := Props.plain(Color(1, 0.8, 0.55), 0.5).duplicate() as StandardMaterial3D
	shade.emission_enabled = true
	shade.emission = Color(1, 0.74, 0.45)
	shade.emission_energy_multiplier = 5
	_slab(Vector3(4.75, 10.88, 50.3), Vector3(0.5, 0.09, 0.22), Props.plain(Color(0.2, 0.2, 0.2)))
	_slab(Vector3(4.75, 10.82, 50.3), Vector3(0.36, 0.03, 0.16), shade)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(4.75, 10.7, 50.3)
	lamp.rotation = Vector3(-PI / 2 + 0.42, 0.35, 0)
	lamp.light_color = Color(1, 0.76, 0.5)
	lamp.light_energy = 5.5
	lamp.spot_range = 19
	lamp.spot_angle = 62
	lamp.spot_attenuation = 0.8
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.05
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 26
	_room.add_child(lamp)
	_cable([Vector3(6.2, 10.3, 51.4), Vector3(-9, 10.6, 41), Vector3(-26, 11, 38)], 0.012, 0.35)
	_cable([Vector3(6.2, 10.1, 51.4), Vector3(16, 10.3, 56)], 0.012, 0.35)
	for spot: Array in [[-7.6, 41.0, 1], [-5.6, 38.2, 2], [6.9, 39.4, 3], [8.6, 36.5, 4], [-9.2, 46.0, 5], [2.9, 35.5, 6], [-3.4, 54.6, 7], [5.4, 55.8, 8]]:
		_birch(Vector3(spot[0], 3.9 if absf(spot[0]) > 7 or spot[1] > 50 else 5.4, spot[1]), spot[2])


func _birch(at: Vector3, seed_value: int) -> void:
	_rng.seed = seed_value * 71
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_branch(tool, Vector3.ZERO, Vector3(_rng.randf_range(-0.06, 0.06), 1, _rng.randf_range(-0.06, 0.06)).normalized(), _rng.randf_range(5.5, 7.5), 0.1, 0)
	tool.generate_normals()
	var tree := MeshInstance3D.new()
	tree.mesh = tool.commit()
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://scripts/rooms/birch.gdshader")
	tree.material_override = bark
	tree.position = at
	_room.add_child(tree)


func _branch(tool: SurfaceTool, from: Vector3, way: Vector3, length: float, girth: float, depth: int) -> void:
	var steps := 7 if depth == 0 else 4
	var at := from
	var sides := 7 if depth == 0 else 3
	for s: int in steps:
		var t := s / float(steps)
		var next := at + way * length / steps
		var r0 := girth * (1.0 - t * 0.85)
		var r1 := girth * (1.0 - (t + 1.0 / steps) * 0.85)
		var u := way.cross(Vector3(0.3, 0.1, 1)).normalized()
		var v := way.cross(u)
		for k: int in sides:
			var a := k * TAU / sides
			var b := (k + 1) * TAU / sides
			var p := u * cos(a) + v * sin(a)
			var q := u * cos(b) + v * sin(b)
			for point: Vector3 in [at + p * r0, at + q * r0, next + p * r1, at + q * r0, next + q * r1, next + p * r1]:
				tool.set_uv(Vector2(depth, point.y))
				tool.add_vertex(point)
		if depth < 3 and (depth > 0 or s > 1):
			for i: int in 2 if depth < 2 else 1:
				var turn := _rng.randf() * TAU
				var side := u * cos(turn) + v * sin(turn)
				var droop := Vector3.DOWN * (0.25 * depth)
				_branch(tool, next, (way * 0.75 + side * _rng.randf_range(0.5, 0.9) + droop).normalized(), length * _rng.randf_range(0.2, 0.36) if depth == 0 else length * _rng.randf_range(0.4, 0.6), r1 * 0.45 + 0.002, depth + 1)
		way = (way + Vector3(_rng.randf_range(-0.1, 0.1), -0.05 * depth, _rng.randf_range(-0.1, 0.1))).normalized()
		at = next


func _houses() -> void:
	for data: Array in [[Vector3(-20, 11, 12), Vector3(46, 15, 12), 0.05, 1.0], [Vector3(24, 11, 20), Vector3(12, 15, 44), -0.04, 2.0], [Vector3(-36, 11, 44), Vector3(12, 15, 40), 0.03, 3.0], [Vector3(6, 16, -20), Vector3(26, 26, 14), 0.1, 4.0], [Vector3(10, 11, 78), Vector3(58, 15, 12), 0.02, 5.0]]:
		var mat := ShaderMaterial.new()
		mat.shader = BUILDING
		mat.set_shader_parameter("seed", data[3])
		mat.set_shader_parameter("base", data[0].y - data[1].y / 2)
		var house := _slab(data[0], data[1], mat, false, Vector3(0, data[2], 0))
		house.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_slab(data[0] + Vector3.UP * (data[1].y / 2 + 0.2), Vector3(data[1].x + 0.6, 0.4, data[1].z + 0.6), Props.plain(Color(0.05, 0.05, 0.055)), false, Vector3(0, data[2], 0))
