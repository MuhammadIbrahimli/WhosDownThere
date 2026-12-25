extends Node3D
# Shared vocabulary of the rooms: slabs, pipes, lamps, signs, litter.

const Props = preload("res://scripts/rooms/props.gd")
const Flicker = preload("res://scripts/rooms/flicker.gd")
const COLD := Color("cfe4f2")
const WARM := Color("ffbf7d")
static var _decals: Dictionary[String, StandardMaterial3D] = {}
# One cube and two rods serve every slab and pipe, so the renderer draws equal finishes in one go.
static var _cube := _unit_cube()
static var _rods := [_unit_rod(8), _unit_rod(20)]
var _room: StaticBody3D
var _rng := RandomNumberGenerator.new()


static func _unit_cube() -> BoxMesh:
	return BoxMesh.new()


static func _unit_rod(sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 1.0
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


func _section(id: String, level: float = 0.0) -> void:
	# level: height of this floor; finishes made afterwards get their damp and dado from it.
	_room = StaticBody3D.new()
	_room.name = id
	_room.position.y = level
	Props.level = level
	add_child(_room)


static func wall(dado: float = 1.45, loss: float = 0.35) -> Material:
	return Props.surface("worn_plaster_wall", {"tile": 0.42, "dado_top": dado, "paint_loss": loss, "damp": 0.75, "grime": 0.7, "tint": Color(0.86, 0.87, 0.84), "dado": Color(0.12, 0.27, 0.19)})


static func concrete(tint := Color(0.8, 0.8, 0.79)) -> Material:
	return Props.surface("concrete_wall_008", {"tile": 0.36, "damp": 0.8, "grime": 0.6, "tint": tint})


static func ground(pools: float = 0.55) -> Material:
	return Props.surface("concrete_floor_worn_001", {"tile": 0.4, "puddles": pools, "grime": 0.6, "tint": Color(0.86, 0.85, 0.82)})


static func steel(tint := Color(0.52, 0.6, 0.53), rust: float = 0.45) -> Material:
	return Props.surface("green_metal_rust", {"tile": 0.8, "metallic": 0.35, "rust": rust, "damp": 0.0, "grime": 0.2, "tint": tint})


static func red_steel() -> Material:
	return Props.surface("rusty_painted_metal", {"tile": 0.7, "metallic": 0.25, "rust": 0.3, "damp": 0.2, "grime": 0.3, "tint": Color(0.6, 0.3, 0.22)})


static func grey_steel() -> Material:
	# Hermetic doors and shutters are grey by the rules, water is green, air before the filters yellow.
	return paint(Color(0.5, 0.54, 0.53), 0.34)


static func paint(tint: Color, rust: float = 0.28) -> Material:
	# Smooth sheet steel under old enamel.
	return Props.surface("dirty_concrete", {"tile": 0.7, "bleach": 1.0, "relief": 0.12, "metallic": 0.15, "gloss": 0.25, "rust": rust, "damp": 0.0, "grime": 0.45, "tint": tint.darkened(0.12)})


static func cardboard(tone: float = 1.0) -> Material:
	return Props.surface("weathered_planks", {"tile": 2.6, "relief": 0.12, "damp": 0.0, "grime": 0.5, "tint": Color(0.5 * tone, 0.38 * tone, 0.26 * tone)})


static func iron() -> Material:
	return Props.surface("rusty_metal_02", {"tile": 1.1, "metallic": 0.5, "damp": 0.0, "grime": 0.1, "tint": Color(0.7, 0.66, 0.62)})


static func planks(tint := Color(1, 0.94, 0.84)) -> Material:
	return Props.surface("weathered_planks", {"tile": 0.75, "damp": 0.0, "grime": 0.35, "turned": true, "tint": tint * Color(0.66, 0.55, 0.42)})


func _solid(at: Vector3, size: Vector3, angle: float = 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	node.rotation.x = angle
	_room.add_child(node)


func _slab(at: Vector3, size: Vector3, finish: Material, solid: bool = false, turn := Vector3.ZERO, home: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _cube
	node.material_override = finish
	node.position = at
	node.rotation = turn
	node.scale = size
	(home if home else _room).add_child(node)
	if solid:
		_solid(at, size)
	if minf(size.x, size.z) > 0.09 and maxf(size.x, size.z) > 1.6 and size.y > 1.5 and turn == Vector3.ZERO and not home:
		_shade(at, size)
	return node


func _shade(at: Vector3, size: Vector3) -> void:
	# Walls hide the rooms behind them from the renderer.
	var box := BoxOccluder3D.new()
	box.size = size - Vector3(0.04, 0.0, 0.04)
	var node := OccluderInstance3D.new()
	node.occluder = box
	node.position = at
	_room.add_child(node)


func _wall_z(x: float, from: float, to: float, finish: Material, gaps: Array = [], thick: float = 0.18) -> void:
	# A wall along Z; gaps are [centre, width, height].
	var at := from
	for gap: Array in gaps:
		var near: float = gap[0] - gap[1] / 2
		var far: float = gap[0] + gap[1] / 2
		_slab(Vector3(x, 1.5, (at + near) / 2), Vector3(thick, 3, near - at), finish, true)
		_slab(Vector3(x, (3.0 + gap[2]) / 2, gap[0]), Vector3(thick, 3.0 - gap[2], gap[1]), finish, true)
		at = far
	_slab(Vector3(x, 1.5, (at + to) / 2), Vector3(thick, 3, to - at), finish, true)


func _wall_x(z: float, from: float, to: float, finish: Material, gaps: Array = [], thick: float = 0.18) -> void:
	var at := from
	for gap: Array in gaps:
		var near: float = gap[0] - gap[1] / 2
		var far: float = gap[0] + gap[1] / 2
		_slab(Vector3((at + near) / 2, 1.5, z), Vector3(near - at, 3, thick), finish, true)
		_slab(Vector3(gap[0], (3.0 + gap[2]) / 2, z), Vector3(gap[1], 3.0 - gap[2], thick), finish, true)
		at = far
	_slab(Vector3((at + to) / 2, 1.5, z), Vector3(to - at, 3, thick), finish, true)


func _doorway(at: Vector3, along_z: bool, width: float, height: float, swing: float, plate: String = "", side: int = 1) -> void:
	# Steel frame with a grey leaf left ajar on its hinges.
	var frame := grey_steel()
	var hub := Node3D.new()
	_room.add_child(hub)
	hub.position = at
	hub.rotation.y = PI / 2 if along_z else 0.0
	for s: int in [-1, 1]:
		_slab(Vector3(s * (width / 2 + 0.02), height / 2, 0), Vector3(0.07, height, 0.25), frame, false, Vector3.ZERO, hub)
	_slab(Vector3(0, height + 0.02, 0), Vector3(width + 0.11, 0.07, 0.25), frame, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0.012, 0), Vector3(width, 0.024, 0.25), iron(), false, Vector3.ZERO, hub)
	if absf(swing) > 0.01:
		var leaf := Node3D.new()
		hub.add_child(leaf)
		# The leaf hangs on the side it opens to; side only says where the plate looks.
		leaf.position = Vector3(-width / 2 + 0.02, 0, -0.13 * signf(swing))
		leaf.rotation.y = swing
		_slab(Vector3(width / 2, height / 2, 0), Vector3(width - 0.03, height - 0.05, 0.045), frame, false, Vector3.ZERO, leaf)
		for y: float in [0.25, height / 2, height - 0.25]:
			_slab(Vector3(width / 2, y, 0.035), Vector3(width - 0.08, 0.06, 0.03), frame, false, Vector3.ZERO, leaf)
		_pipe(Vector3(width - 0.14, height / 2, -0.09), Vector3(width - 0.14, height / 2 - 0.2, -0.09), 0.012, iron(), leaf)
		# doors.gd finds the leaf here and lets people open and shut it.
		leaf.set_meta("open", swing)
		leaf.set_meta("size", Vector2(width, height))
		leaf.add_to_group("doors")
	if not plate.is_empty():
		var face := Vector3(-1 if side > 0 else 1, 0, 0) if along_z else Vector3(0, 0, -1 if side > 0 else 1)
		_decal(plate, at + Vector3.UP * (height + 0.22) + face * 0.095, 0.85, face, 0.01)


func _bricks(at: Vector3, size: Vector2, face: Vector3, seed_value: int, hole: Rect2 = Rect2()) -> void:
	# Hasty masonry of sand-lime bricks; hole is measured from the lower left corner.
	_rng.seed = seed_value
	var spots: Array[Transform3D] = []
	var turn := Basis.looking_at(-face, Vector3.UP)
	var rows := int(size.y / 0.077)
	for row: int in rows:
		var shift := 0.13 if row % 2 else 0.0
		var x := -shift
		while x < size.x:
			var centre := Vector2(x + 0.125, (row + 0.5) * 0.077)
			x += 0.262
			if centre.x < 0.03 or centre.x > size.x - 0.03:
				continue
			var ragged := hole.grow(_rng.randf_range(-0.05, 0.07))
			if hole.size.x > 0 and ragged.has_point(centre):
				continue
			var wide := minf(0.25, 2.0 * minf(centre.x, size.x - centre.x) + 0.02)
			var place := Vector3(centre.x - size.x / 2, centre.y, _rng.randf_range(-0.012, 0.016))
			spots.append(Transform3D(turn * Basis.from_euler(Vector3(0, _rng.randf_range(-0.02, 0.02), _rng.randf_range(-0.012, 0.012))) * Basis.from_scale(Vector3(wide, 0.065, 0.12)), at + turn * place))
	var pile := MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.mesh = BoxMesh.new()
	pile.instance_count = spots.size()
	for i: int in spots.size():
		pile.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = pile
	node.material_override = Props.surface("dirty_concrete", {"tile": 0.9, "damp": 0.3, "grime": 0.55, "floor_y": at.y, "tint": Color(0.82, 0.78, 0.72)})
	_room.add_child(node)
	# Mortar squeezed behind the bricks.
	var back := concrete(Color(0.5, 0.49, 0.47))
	if hole.size.x > 0:
		var strips := [Rect2(0, 0, hole.position.x, size.y), Rect2(hole.end.x, 0, size.x - hole.end.x, size.y), Rect2(hole.position.x, hole.end.y, hole.size.x, size.y - hole.end.y)]
		for strip: Rect2 in strips:
			if strip.size.x > 0.01 and strip.size.y > 0.01:
				var mid := strip.get_center()
				_slab(at + turn * Vector3(mid.x - size.x / 2, mid.y, 0), Vector3(strip.size.x, strip.size.y, 0.07), back, false, turn.get_euler())
	else:
		_slab(at + turn * Vector3(0, size.y / 2, 0), Vector3(size.x, size.y, 0.07), back, false, turn.get_euler())


func _pipe(from: Vector3, to: Vector3, radius: float, finish: Material, home: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _rods[1 if radius > 0.05 else 0]
	node.material_override = finish
	node.position = (from + to) / 2
	var way := (to - from).normalized()
	if absf(way.dot(Vector3.UP)) < 0.999:
		node.basis = Basis(Quaternion(Vector3.UP, way))
	node.basis = node.basis * Basis.from_scale(Vector3(radius, from.distance_to(to), radius))
	(home if home else _room).add_child(node)
	return node


func _cable(points: Array, radius: float, sag: float, tint := Color(0.03, 0.03, 0.032)) -> void:
	# A loose wire hanging between fixings.
	for i: int in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var last := a
		for k: int in range(1, 9):
			var t := k / 8.0
			var at := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
			_pipe(last, at, radius, Props.plain(tint, 0.6)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			last = at


func _wheel(at: Vector3, radius: float, face: Vector3, finish: Material, home: Node3D = null) -> void:
	# Hand wheel of a hermetic door.
	var hub := Node3D.new()
	(home if home else _room).add_child(hub)
	hub.position = at
	hub.basis = Basis(Quaternion(Vector3.UP, face))
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.outer_radius = radius
	torus.inner_radius = radius * 0.86
	rim.mesh = torus
	rim.material_override = finish
	rim.position.y = 0.08
	hub.add_child(rim)
	for i: int in 3:
		var way := Vector3(cos(i * PI / 3 + 0.3), 0, sin(i * PI / 3 + 0.3)) * radius * 0.93
		_pipe(-way + Vector3.UP * 0.08, way + Vector3.UP * 0.08, 0.011, finish, hub)
	_pipe(Vector3.ZERO, Vector3.UP * 0.1, 0.032, finish, hub)


func _decal(id: String, at: Vector3, width: float, face: Vector3, roll: float = 0.0, glow: float = 0.0) -> MeshInstance3D:
	# A printed or painted sheet a few millimetres off its wall.
	if not _decals.has(id):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/decals/%s.png" % id)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.9
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_decals[id] = mat
	var texture := _decals[id].albedo_texture
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * texture.get_height() / texture.get_width())
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = _decals[id]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up := Vector3.UP if absf(face.y) < 0.9 else Vector3.FORWARD
	node.basis = Basis.looking_at(-face, up) * Basis(Vector3.BACK, roll)
	node.position = at + face * 0.006
	node.sorting_offset = glow
	_room.add_child(node)
	return node


func _lamp(at: Vector3, tint: Color, power: float, reach: float, nervous: float = 0.0, tube: bool = false, shadow: bool = true) -> OmniLight3D:
	# tube = office fluorescent, otherwise a caged bulkhead bulb.
	var glow := StandardMaterial3D.new()
	glow.albedo_color = tint
	glow.emission_enabled = true
	glow.emission = tint
	glow.emission_energy_multiplier = 3.0
	var parts: Array[Node3D] = []
	if tube:
		_slab(at + Vector3.UP * 0.05, Vector3(0.16, 0.06, 1.26), Props.plain(Color(0.5, 0.5, 0.47), 0.6))
		for side: float in [-0.04, 0.04]:
			parts.append(_pipe(at + Vector3(side, 0, -0.59), at + Vector3(side, 0, 0.59), 0.013, glow))
	else:
		_pipe(at + Vector3.UP * 0.16, at + Vector3.UP * 0.06, 0.075, Props.plain(Color(0.12, 0.12, 0.12), 0.5, 0.4))
		var bulb := MeshInstance3D.new()
		var ball := CapsuleMesh.new()
		ball.radius = 0.045
		ball.height = 0.15
		bulb.mesh = ball
		bulb.material_override = glow
		bulb.position = at
		_room.add_child(bulb)
		parts.append(bulb)
		for i: int in 5:
			var way := Vector3(cos(i * TAU / 5), 0, sin(i * TAU / 5)) * 0.075
			_pipe(at + way + Vector3.UP * 0.07, at + way * 0.9 + Vector3.DOWN * 0.09, 0.004, Props.plain(Color(0.16, 0.16, 0.16), 0.5, 0.6))
	for part: Node3D in parts:
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := Flicker.new()
	light.nervous = nervous
	light.add_to_group("mains")
	light.glow = glow
	light.light_color = tint
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.25
	light.light_size = 0.06
	light.position = at + Vector3.DOWN * 0.13
	light.shadow_enabled = shadow
	light.shadow_bias = 0.06
	light.distance_fade_enabled = true
	light.distance_fade_begin = 17
	light.distance_fade_shadow = 13
	light.distance_fade_length = 6
	_room.add_child(light)
	return light


func _litter(area: AABB, amount: int, ids: Array, seed_value: int, keep: float = 0.0) -> void:
	amount = ceili(amount * 0.5)
	# Flat scraps on the floor; keep leaves the middle of the way mostly clear.
	_rng.seed = seed_value
	for i: int in amount:
		var x := _rng.randf_range(area.position.x, area.end.x)
		if absf(x) < keep and _rng.randf() < 0.8:
			x = signf(x) * _rng.randf_range(keep, maxf(absf(area.position.x), keep))
		var at := Vector3(x, area.position.y + 0.002 + 0.0011 * (i % 9), _rng.randf_range(area.position.z, area.end.z))
		var id: String = ids[_rng.randi() % ids.size()]
		var width := _rng.randf_range(0.17, 0.24) if id in ["news", "form", "blank"] else _rng.randf_range(0.1, 0.16)
		var sheet := _decal(id, at, width, Vector3.UP)
		sheet.basis = Basis(Vector3.UP, _rng.randf_range(0, TAU)) * sheet.basis * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05))


func _rubble(at: Vector3, spread: Vector2, amount: int, seed_value: int, finish: Material = null) -> void:
	_rng.seed = seed_value
	var mesh := BoxMesh.new()
	var chips := MultiMesh.new()
	chips.transform_format = MultiMesh.TRANSFORM_3D
	chips.mesh = mesh
	chips.instance_count = amount
	for i: int in amount:
		var size := pow(_rng.randf(), 3.0) * 0.13 + 0.012
		var turn := Basis.from_euler(Vector3(_rng.randf() * 0.7, _rng.randf() * TAU, _rng.randf() * 0.7)) * Basis.from_scale(Vector3(1, _rng.randf_range(0.35, 0.8), _rng.randf_range(0.5, 1)) * size)
		var away := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf())
		chips.set_instance_transform(i, Transform3D(turn, at + Vector3(away.x * spread.x, size * 0.2, away.y * spread.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = chips
	node.material_override = finish if finish else Props.surface("dirty_concrete", {"tile": 1.3, "damp": 0.0, "grime": 0.3})
	_room.add_child(node)


func _bottle(at: Vector3, lying: bool, tint: Color, seed_value: int) -> void:
	# A plastic lemonade or beer bottle.
	_rng.seed = seed_value
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [Vector2(0.001, 0), Vector2(0.04, 0.002), Vector2(0.043, 0.03), Vector2(0.04, 0.1), Vector2(0.043, 0.17), Vector2(0.03, 0.22), Vector2(0.014, 0.25), Vector2(0.014, 0.275), Vector2(0.001, 0.276)]
	for i: int in profile.size():
		for k: int in 13:
			var a := k * TAU / 12
			tool.set_uv(Vector2(k / 12.0, i / 8.0))
			tool.add_vertex(Vector3(cos(a) * profile[i].x, profile[i].y, sin(a) * profile[i].x))
	for i: int in profile.size() - 1:
		for k: int in 12:
			var q := i * 13 + k
			for v: int in [q, q + 1, q + 13, q + 1, q + 14, q + 13]:
				tool.add_index(v)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.18
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.position = at + (Vector3.UP * 0.043 if lying else Vector3.ZERO)
	node.rotation = Vector3(PI / 2 if lying else 0.0, 0, 0)
	node.rotate_y(_rng.randf() * TAU)
	_room.add_child(node)


func _floor(x0: float, x1: float, z0: float, z1: float, pools: float, ceiling := Color(0.8, 0.8, 0.79), height: float = 3.0) -> void:
	var mid := Vector3((x0 + x1) / 2, 0, (z0 + z1) / 2)
	_slab(mid + Vector3.DOWN * 0.1, Vector3(x1 - x0, 0.2, z1 - z0), ground(pools), true)
	_slab(mid + Vector3.UP * (height + 0.1), Vector3(x1 - x0, 0.2, z1 - z0), concrete(ceiling), true)


static func paintwork(dado: Color, top: float = 1.5, loss: float = 0.4) -> Material:
	return Props.surface("worn_plaster_wall", {"tile": 0.42, "dado_top": top, "paint_loss": loss, "damp": 0.8, "grime": 0.75, "tint": Color(0.86, 0.87, 0.85), "dado": dado})
