extends "res://scripts/rooms/room_kit.gd"
# Machinery that can be used: drainage pump, filmstrip projector, alarm siren, time board, rack, punch bag.
# Only bodies and motion; rules and shared state live in works.gd.

const DEEP := -3.4
# Where the hand goes. Things that need a different place at each stage have two names.
const SPOTS := {
	"belt": Vector3(-6.2, 0.62, 4.1), "pump": Vector3(-6.5, 1.4, 5.62),
	"projector": Vector3(-13.6, 1.05, 30.6), "siren": Vector3(10.95, 1.0, 15.15),
	"board": Vector3(2.96, 1.32, 33.42), "rack": Vector3(7.18, 1.1, 15.66),
	"bag": Vector3(-12.6, 1.35, 4.0), "coat": Vector3(-1.9, -2.3, -16.2),
}
const FILM_HOME := Vector3(-13.1, 0.85, 31.0)
const TAG_HOME := Vector3(-2.35, -2.86, -16.05)
var belt: Node3D
var seventeenth: Node3D
var tags: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _picture: MeshInstance3D
var _glow: SpotLight3D
var _beam: MeshInstance3D
var _crank: Node3D
var _drum: Node3D
var _bag: Node3D
var _needles: Array[MeshInstance3D] = []
var _spin := 0.0
var _howl := 0.0


func _ready() -> void:
	_section("machines")
	_pump()
	_projector()
	_siren()
	_board()
	_rack_switch()
	_punch_bag()


func _hub(at: Vector3, home: Node3D = null) -> Node3D:
	var node := Node3D.new()
	(home if home else _room).add_child(node)
	node.position = at
	return node


func _pump() -> void:
	# Motor and centrifugal pump on one frame, joined by a flat belt.
	var green := paint(Color(0.24, 0.38, 0.32), 0.45)
	var gray := grey_steel()
	for x: float in [-6.0, -5.55]:
		_slab(Vector3(x, 0.09, 4.1), Vector3(0.08, 0.18, 1.5), iron())
	_solid(Vector3(-5.8, 0.4, 4.1), Vector3(0.75, 0.8, 1.5))
	# Motor: ribbed drum on feet, terminal box on top.
	_pipe(Vector3(-5.98, 0.44, 4.58), Vector3(-5.46, 0.44, 4.58), 0.19, green)
	for i: int in 10:
		_pipe(Vector3(-5.94 + i * 0.048, 0.44, 4.58), Vector3(-5.92 + i * 0.048, 0.44, 4.58), 0.215, green)
	_slab(Vector3(-5.72, 0.68, 4.58), Vector3(0.16, 0.1, 0.14), gray)
	_slab(Vector3(-5.72, 0.22, 4.58), Vector3(0.44, 0.08, 0.36), green)
	# Pump: flat casing, suction from the sump, discharge into the green main.
	_pipe(Vector3(-5.78, 0.46, 3.6), Vector3(-5.6, 0.46, 3.6), 0.27, paint(Color(0.2, 0.46, 0.28), 0.4))
	_pipe(Vector3(-5.98, 0.46, 3.6), Vector3(-5.78, 0.46, 3.6), 0.09, gray)
	_slab(Vector3(-5.72, 0.2, 3.6), Vector3(0.4, 0.06, 0.4), green)
	_pipe(Vector3(-5.6, 0.46, 3.6), Vector3(-5.2, 0.46, 3.6), 0.07, green)
	_pipe(Vector3(-5.2, 0.46, 3.6), Vector3(-5.0, 0.35, 3.6), 0.07, green)
	_pipe(Vector3(-5.69, 0.24, 3.6), Vector3(-6.3, 0.1, 2.0), 0.06, iron())
	for data: Array in [[4.58, 0.44, 0.1], [3.6, 0.46, 0.15]]:
		var wheel := _hub(Vector3(-6.14, data[1], data[0]))
		_pipe(Vector3(-0.045, 0, 0), Vector3(0.045, 0, 0), data[2], iron(), wheel)
		for i: int in 4:
			_slab(Vector3(-0.05, sin(i * PI / 2) * data[2] * 0.6, cos(i * PI / 2) * data[2] * 0.6), Vector3(0.01, 0.03, 0.03), Props.plain(Color(0.02, 0.02, 0.02)), false, Vector3.ZERO, wheel)
		_pipe(Vector3(0.0, 0, 0), Vector3(0.18, 0, 0), 0.02, iron(), wheel)
		_wheels.append(wheel)
	belt = _hub(Vector3(-6.14, 0, 0))
	var rubber := Props.plain(Color(0.05, 0.035, 0.025), 0.85)
	var top_a := Vector3(0, 0.54, 4.6)
	var top_b := Vector3(0, 0.61, 3.58)
	for pair: Array in [[top_a, top_b], [Vector3(0, 0.34, 4.6), Vector3(0, 0.31, 3.58)]]:
		var way: Vector3 = pair[1] - pair[0]
		_slab((pair[0] + pair[1]) / 2, Vector3(0.07, 0.006, way.length()), rubber, false, Vector3(atan2(way.y, -way.z), 0, 0), belt)
	for data: Array in [[4.58, 0.44, 0.104, 1.0], [3.6, 0.46, 0.154, -1.0]]:
		for i: int in 9:
			var a := (i + 0.5) * PI / 9 - PI / 2
			_slab(Vector3(0, data[1] + sin(a) * data[2], data[0] + cos(a) * data[2] * data[3]), Vector3(0.07, data[2] * 0.4, 0.006), rubber, false, Vector3(-a * data[3], 0, 0), belt)
	# Start and stop in one box, the cable goes to the motor.
	_slab(Vector3(-6.5, 1.4, 5.66), Vector3(0.16, 0.26, 0.08), gray)
	_pipe(Vector3(-6.5, 1.46, 5.62), Vector3(-6.5, 1.46, 5.6), 0.026, Props.plain(Color(0.03, 0.18, 0.05), 0.4))
	_pipe(Vector3(-6.5, 1.35, 5.62), Vector3(-6.5, 1.35, 5.595), 0.03, Props.plain(Color(0.3, 0.02, 0.015), 0.4))
	_cable([Vector3(-6.5, 1.27, 5.67), Vector3(-6.5, 0.1, 5.66), Vector3(-5.72, 0.05, 5.2), Vector3(-5.72, 0.72, 4.64)], 0.012, 0.03)
	_cable([Vector3(-6.5, 1.53, 5.67), Vector3(-6.5, 2.95, 5.67)], 0.012, 0.0)


func _projector() -> void:
	# Stand with the school projector, a cloth screen between the wall and the front bench.
	for sx: int in [-1, 1]:
		for sz: int in [-1, 1]:
			_slab(Vector3(-13.45 + sx * 0.32, 0.36, 30.72 + sz * 0.42), Vector3(0.035, 0.72, 0.035), planks())
	_slab(Vector3(-13.45, 0.74, 30.72), Vector3(0.75, 0.04, 0.95), planks())
	_solid(Vector3(-13.45, 0.38, 30.72), Vector3(0.75, 0.76, 0.95))
	Props.put(_room, "filmstrip_projector_8mm", Vector3(-13.55, 0.76, 30.55), -PI / 2, 1.0)
	_slab(Vector3(-19.5, 1.62, 30.55), Vector3(0.015, 1.72, 2.26), Props.plain(Color(0.42, 0.41, 0.38), 0.95))
	for y: float in [0.76, 2.5]:
		_pipe(Vector3(-19.49, y, 29.36), Vector3(-19.49, y, 31.74), 0.02, planks())
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.albedo_color = Color(0.85, 0.82, 0.74)
	var plane := QuadMesh.new()
	plane.size = Vector2(2.1, 1.575)
	_picture = MeshInstance3D.new()
	_picture.mesh = plane
	_picture.material_override = paper
	_picture.position = Vector3(-19.485, 1.62, 30.55)
	_picture.rotation.y = PI / 2
	_room.add_child(_picture)
	# Light that comes back from the cloth, and dust in the beam.
	_glow = SpotLight3D.new()
	_glow.position = Vector3(-19.3, 1.6, 30.55)
	_glow.rotation.y = -PI / 2
	_glow.light_color = Color(1.0, 0.85, 0.6)
	_glow.light_energy = 1.3
	_glow.spot_range = 7.0
	_glow.spot_angle = 75.0
	_room.add_child(_glow)
	var haze := ShaderMaterial.new()
	haze.shader = Shader.new()
	haze.shader.code = "shader_type spatial;render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;void fragment(){float f=clamp(dot(normalize(NORMAL),VIEW),0.0,1.0);ALBEDO=vec3(1.0,0.85,0.6)*0.035*f*(1.0-UV.y*0.55);}"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.03
	cone.bottom_radius = 1.05
	cone.height = 5.55
	cone.cap_top = false
	cone.cap_bottom = false
	_beam = MeshInstance3D.new()
	_beam.mesh = cone
	_beam.material_override = haze
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(-16.7, 1.31, 30.55)
	_beam.rotation.z = -PI / 2 - 0.1
	_room.add_child(_beam)


func _siren() -> void:
	# Hand siren on a tripod: slotted drum, gear box, crank.
	var red := paint(Color(0.5, 0.09, 0.06), 0.35)
	var top := Vector3(10.95, 1.0, 15.0)
	for i: int in 3:
		var a := i * TAU / 3 + 0.5
		_pipe(top + Vector3(cos(a) * 0.05, -0.1, sin(a) * 0.05), Vector3(top.x + cos(a) * 0.38, 0.0, top.z + sin(a) * 0.38), 0.016, iron())
	_solid(top - Vector3.UP * 0.4, Vector3(0.45, 1.2, 0.45))
	_pipe(top + Vector3(0, 0, -0.32), top + Vector3(0, 0, -0.02), 0.15, red)
	_pipe(top + Vector3(0, 0, -0.38), top + Vector3(0, 0, -0.32), 0.17, red)
	_drum = _hub(top + Vector3(0, 0, -0.385))
	for i: int in 8:
		_slab(Vector3(cos(i * TAU / 8) * 0.1, sin(i * TAU / 8) * 0.1, 0), Vector3(0.07, 0.022, 0.01), Props.plain(Color(0.015, 0.015, 0.015)), false, Vector3(0, 0, i * TAU / 8), _drum)
	_slab(top + Vector3(0, 0, 0.04), Vector3(0.17, 0.2, 0.12), grey_steel())
	_crank = _hub(top + Vector3(0, 0, 0.12))
	_slab(Vector3(0, 0.1, 0), Vector3(0.03, 0.24, 0.014), iron(), false, Vector3.ZERO, _crank)
	_pipe(Vector3(0, 0.21, 0), Vector3(0, 0.21, 0.13), 0.017, planks(), _crank)


static func tag_model(home: Node3D, at: Vector3, face: Basis, number: int) -> Node3D:
	# Stamped brass disc of the plant's time board, 38 mm with a hole.
	var hub := Node3D.new()
	home.add_child(hub)
	hub.position = at
	hub.basis = face
	var mesh := MeshInstance3D.new()
	mesh.mesh = _rods[1]
	mesh.scale = Vector3(0.021, 0.002, 0.021)
	mesh.rotation.x = PI / 2
	mesh.material_override = Props.plain(Color(0.55, 0.43, 0.2) if number != 17 else Color(0.62, 0.48, 0.23), 0.5, 0.45)
	hub.add_child(mesh)
	if number == 17:
		var seal := Sprite3D.new()
		seal.texture = load("res://assets/decals/tag17.png")
		seal.pixel_size = 0.042 / 256
		seal.shaded = true
		seal.position.z = 0.0016
		hub.add_child(seal)
	return hub


func _board() -> void:
	# Sixteen tags are back on their hooks since 1962. One hook is empty.
	const WIDE := 1.3
	var tall := WIDE * 660 / 1024
	var centre := Vector3(2.975, 1.62, 33.0)
	_slab(centre + Vector3.RIGHT * 0.005, Vector3(0.02, tall + 0.03, WIDE + 0.03), planks(Color(0.3, 0.22, 0.15)))
	_decal("board", centre + Vector3.LEFT * 0.008, WIDE, Vector3.LEFT)
	var face := Basis(Vector3.UP, -PI / 2)
	for i: int in 17:
		var px := 100.0 + (i % 6) * 165.0
		var py := 170.0 + (i / 6) * 160.0 + 31.0
		var hook := centre + Vector3(-0.02, (0.5 - py / 660) * tall, (px / 1024 - 0.5) * WIDE)
		_pipe(hook + Vector3.RIGHT * 0.02, hook + Vector3.LEFT * 0.012, 0.0025, iron())
		var tag := tag_model(_room, hook + Vector3(-0.004, -0.017, 0), face * Basis(Vector3.BACK, 0.12 * sin(i * 7.0)), i + 1)
		tags.append(tag)
		if i == 16:
			seventeenth = tag


func _rack_switch() -> void:
	# Pilot lamps of the broadcasting rack.
	for i: int in 2:
		for row: int in 3:
			for s: int in [-1, 1]:
				_needles.append(_slab(Vector3(7.163, 0.74 + row * 0.48, 15.3 + i * 0.72 + s * 0.13), Vector3(0.002, 0.075, 0.075), StandardMaterial3D.new()))


func _punch_bag() -> void:
	_bag = _hub(Vector3(-12.6, 2.94, 4.0))
	var hide := Props.surface("dirty_concrete", {"tile": 2.2, "relief": 0.4, "damp": 0.0, "grime": 0.6, "gloss": 0.3, "tint": Color(0.2, 0.11, 0.07)})
	_pipe(Vector3(0, -2.14, 0), Vector3(0, -1.08, 0), 0.17, hide, _bag)
	_pipe(Vector3(0, -1.09, 0), Vector3(0, -1.04, 0), 0.15, hide, _bag)
	for y: float in [-1.35, -1.85]:
		_pipe(Vector3(0, y - 0.03, 0), Vector3(0, y + 0.03, 0), 0.174, Props.plain(Color(0.3, 0.29, 0.26), 0.7), _bag)
	for i: int in 3:
		var a := i * TAU / 3
		_pipe(Vector3(cos(a) * 0.13, -1.05, sin(a) * 0.13), Vector3(0, -0.6, 0), 0.006, iron(), _bag)
	_pipe(Vector3(0, -0.62, 0), Vector3.ZERO, 0.009, iron(), _bag)
	_solid(Vector3(-12.6, 1.35, 4.0), Vector3(0.24, 1.1, 0.24))


# ---- motion --------------------------------------------------------------

func show_slide(number: int) -> void:
	# 0 is the empty white frame of a lit projector, below that it is dark.
	var lit := number >= 0
	_picture.visible = lit
	_glow.visible = lit
	_beam.visible = lit
	var paper: StandardMaterial3D = _picture.material_override
	paper.albedo_texture = load("res://assets/decals/slide_%d.png" % number) if number > 0 else null
	paper.albedo_color = Color.WHITE if number > 0 else Color(0.85, 0.82, 0.74)
	_glow.light_energy = 1.3 if number < 6 else (0.25 if number == 6 else 0.8)


func show_rack(on: bool) -> void:
	for lamp: MeshInstance3D in _needles:
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.72, 0.7, 0.6)
		glass.emission_enabled = on
		glass.emission = Color(1.0, 0.72, 0.3)
		glass.emission_energy_multiplier = 0.9
		lamp.material_override = glass


func run_pump(on: bool) -> void:
	_spin = 1.0 if on else 0.0


func howl(seconds: float) -> void:
	_howl = seconds


func push_bag() -> void:
	var swing := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var size := 0.26
	for i: int in 9:
		swing.tween_property(_bag, "rotation:x", size * (-1 if i % 2 else 1), 0.8 if i else 0.4)
		size *= 0.72
	swing.tween_property(_bag, "rotation:x", 0.0, 0.8)


func _process(delta: float) -> void:
	if _spin > 0:
		_wheels[0].rotation.x += delta * 31.0
		_wheels[1].rotation.x += delta * 20.7
		belt.position.y = randf_range(-0.002, 0.002)
	if _howl > 0:
		_howl -= delta
		var pace := clampf(_howl, 0.0, 1.0) * 9.0
		_crank.rotation.z -= pace * delta
		_drum.rotation.z += pace * 6.0 * delta
