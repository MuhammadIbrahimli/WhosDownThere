extends "res://scripts/rooms/room_kit.gd"
# Everything in the shelter that answers the E key. The host decides, state goes to everyone as one packet.

const Soundscape = preload("res://scripts/audio/soundscape.gd")
const Item = preload("res://scripts/items/case.gd")
const Boxes = preload("res://scripts/rooms/boxes.gd")
const BOXES := ["suitcase", "cabinet", "drawer", "crate", "hydrant", "toolbox", "locker", "cupboard", "bag", "ration", "buffet", "signals"]
const HIDDEN := ["fuse_a", "fuse_b", "wheel", "belt", "dosimeter", "badge", "camera", "thermos", "tin"]
const REACH := 2.1
# Where the hand goes and where a hidden item appears.
const SPOTS := {
	"mouth": [Vector3(4.3, 4.62, 44.95)], "rungs": [Vector3(4.3, 1.75, 43.66)],
	"suitcase": [Vector3(3.72, 0.16, 0.1), Vector3(3.72, 0.17, 0.06)],
	"cabinet": [Vector3(4.6, 1.5, 23.4), Vector3(4.6, 1.42, 23.46)],
	"drawer": [Vector3(5.2, 0.68, 15.48), Vector3(5.06, 0.66, 15.48)],
	"crate": [Vector3(2.12, 0.36, 12.6), Vector3(2.12, 0.2, 12.6)],
	"hydrant": [Vector3(1.6, 1.2, 16.5), Vector3(1.63, 1.05, 16.5)],
	"toolbox": [Vector3(-0.6, 0.24, -8.1), Vector3(-0.6, 0.2, -8.1)],
	"locker": [Vector3(-10.42, 1.15, 2.2), Vector3(-10.1, 1.06, 2.2)],
	"cupboard": [Vector3(-10.42, 1.3, 27.38), Vector3(-10.14, 1.25, 27.4)],
	"bag": [Vector3(-11.6, 0.16, 16.95), Vector3(-11.6, 0.17, 16.95)],
	"ration": [Vector3(15.1, 0.4, 5.55), Vector3(15.1, 0.2, 5.5)],
	"buffet": [Vector3(11.74, 0.55, 5.52), Vector3(11.74, 0.56, 5.3)],
	"signals": [Vector3(8.1, 0.24, 18.55), Vector3(8.1, 0.2, 18.55)],
	"panel": [Vector3(-0.72, 1.35, -7.35)], "door4": [Vector3(-1.72, 1.1, 26.1)],
	"phone": [Vector3(5.55, 0.86, 16.75)], "fan": [Vector3(3.95, 1.05, 24.35)], "tap": [Vector3(-3.52, 1.0, 23.3)],
}
const PLACES := {"suitcase": "TALK_AT_SUITCASE", "cabinet": "TALK_AT_CABINET", "drawer": "TALK_AT_DRAWER", "crate": "TALK_AT_CRATE", "hydrant": "TALK_AT_HYDRANT", "toolbox": "TALK_AT_TOOLBOX",
	"locker": "TALK_AT_LOCKER", "cupboard": "TALK_AT_CUPBOARD", "bag": "TALK_AT_BAG", "ration": "TALK_AT_RATION", "buffet": "TALK_AT_BUFFET", "signals": "TALK_AT_SIGNALS"}

var contents: Dictionary = {}
var opened: Dictionary = {}
var fuses := 0
var power := false
var wheel_on := false
var door_open := false
var score := 0.0
var _hinges: Dictionary = {}
var _trays: Dictionary = {}
var _fuse_models: Array[Node3D] = []
var _busy: Dictionary = {}
var _knocks := 0
var _answer := -1.0
var _bulb: MeshInstance3D
var _hum := AudioStreamPlayer3D.new()
var _door_shape: CollisionShape3D
@onready var _trip: Node = $"../Expedition"


func _ready() -> void:
	_section("things")
	_suitcase()
	_cabinet()
	_desk()
	_crates()
	_hydrant()
	_panel()
	_blue_door()
	_phone()
	_crank_fan()
	Boxes.build(self)
	for id: String in BOXES:
		var at: Vector3 = SPOTS[id][1]
		var tray := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.44, 0.03, 0.3)
		tray.shape = shape
		tray.position = at - Vector3.UP * 0.1
		tray.disabled = true
		_room.add_child(tray)
		_trays[id] = tray
	_hum.stream = Soundscape._looped(preload("res://assets/sfx/lamp.wav"))
	_hum.bus = &"World"
	_hum.volume_db = -14
	_hum.pitch_scale = 0.5
	_hum.max_distance = 12
	add_child(_hum)
	_hum.position = SPOTS.panel[0]
	_apply(true)


# ---- models --------------------------------------------------------------

func _hinge(at: Vector3, home: Node3D = null) -> Node3D:
	var node := Node3D.new()
	(home if home else _room).add_child(node)
	node.position = at
	return node


func _suitcase() -> void:
	var hub := _hinge(Vector3(3.72, 0.0, -0.16))
	hub.rotation.y = -0.35
	var bottom := Props.put(hub, "vintage_suitcase", Vector3(0, 0.068, 0), 0, 1.5, "vintage_suitcase_02_bottom")
	bottom.rotation = Vector3(PI / 2, 0, 0)
	var lid := _hinge(Vector3(0, 0.135, 0), hub)
	Props.put(lid, "vintage_suitcase", Vector3(0, 0.052, 0), 0, 1.5, "vintage_suitcase_02_top").rotation = Vector3(PI / 2, 0, 0)
	# Checked lining and what is left of somebody's evacuation luggage.
	var cloth := Props.surface("dirty_concrete", {"tile": 2.4, "relief": 0.3, "damp": 0.0, "grime": 0.5, "tint": Color(0.36, 0.34, 0.3)})
	_slab(Vector3(-0.14, 0.05, 0.28), Vector3(0.24, 0.05, 0.36), cloth, false, Vector3(0, 0.1, 0), hub)
	_slab(Vector3(-0.13, 0.085, 0.24), Vector3(0.2, 0.025, 0.2), Props.plain(Color(0.4, 0.22, 0.2), 0.95), false, Vector3(0, -0.2, 0), hub)
	_hinges["suitcase"] = [lid, "x", 0.0, -1.95]
	_solid(Vector3(3.72, 0.06, 0.08), Vector3(0.66, 0.12, 0.52))


func _cabinet() -> void:
	var white := paint(Color(0.88, 0.9, 0.88), 0.18)
	var hub := _hinge(Vector3(4.6, 1.52, 23.5))
	for s: int in [-1, 1]:
		_slab(Vector3(s * 0.24, 0, 0), Vector3(0.02, 0.62, 0.2), white, false, Vector3.ZERO, hub)
		_slab(Vector3(0, s * 0.3, 0), Vector3(0.5, 0.02, 0.2), white, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0, 0.09), Vector3(0.48, 0.6, 0.01), white, false, Vector3.ZERO, hub)
	_slab(Vector3(0, -0.02, 0.0), Vector3(0.46, 0.012, 0.17), white, false, Vector3.ZERO, hub)
	for i: int in 5:
		var at := Vector3(-0.18 + i * 0.075, 0.03, 0.02 + 0.03 * (i % 2))
		_pipe(at, at + Vector3.UP * (0.07 + 0.02 * (i % 3)), 0.019, Props.plain([Color(0.4, 0.23, 0.08), Color(0.2, 0.32, 0.26), Color(0.5, 0.5, 0.46)][i % 3], 0.2), hub)
	var door := _hinge(Vector3(-0.24, 0, -0.105), hub)
	_slab(Vector3(0.24, 0, 0), Vector3(0.49, 0.61, 0.016), white, false, Vector3.ZERO, door)
	_slab(Vector3(0.24, 0.03, -0.01), Vector3(0.06, 0.2, 0.004), Props.plain(Color(0.5, 0.06, 0.05), 0.6), false, Vector3.ZERO, door)
	_slab(Vector3(0.24, 0.03, -0.01), Vector3(0.2, 0.06, 0.004), Props.plain(Color(0.5, 0.06, 0.05), 0.6), false, Vector3.ZERO, door)
	_pipe(Vector3(0.44, -0.03, -0.02), Vector3(0.44, 0.03, -0.02), 0.008, iron(), door)
	_hinges["cabinet"] = [door, "y", 0.0, 1.9]


func _desk() -> void:
	var desk := Props.put(_room, "metal_office_desk", Vector3(5.75, 0, 16.2), -PI / 2, 1.0)
	_hinges["drawer"] = [desk.find_child("metal_office_desk_drawer_04", true, false), "slide", 0.0, 0.46]


func _crates() -> void:
	var box := Props.put(_room, "wooden_military_crate", Vector3(2.12, 0, 12.6), -PI / 2 + 0.05, 1.0)
	_hinges["crate"] = [box.find_child("wooden_military_crate_lid", true, false), "x", 0.0, -1.8]
	_solid(Vector3(1.88, 0.2, 12.6), Vector3(0.04, 0.4, 1.2))
	_solid(Vector3(2.36, 0.2, 12.6), Vector3(0.04, 0.4, 1.2))
	for s: int in [-1, 1]:
		_solid(Vector3(2.12, 0.2, 12.6 + s * 0.6), Vector3(0.5, 0.4, 0.04))
	# Tool crate of the generator crew.
	var hub := _hinge(Vector3(-0.6, 0, -8.1))
	hub.rotation.y = PI / 2
	Props.put(hub, "old_military_crate", Vector3.ZERO, 0, 1.0, "old_military_crate_a")
	var lid := _hinge(Vector3(0, 0.25, -0.22), hub)
	Props.put(lid, "old_military_crate", Vector3(0, 0, 0.22), 0, 1.0, "old_military_crate_lid_a")
	_hinges["toolbox"] = [lid, "x", 0.0, -1.85]
	for i: int in 4:
		_pipe(Vector3(-0.25 + i * 0.05, 0.05, -0.12), Vector3(-0.2 + i * 0.03, 0.06 + 0.01 * i, 0.1), 0.01 + 0.002 * i, iron(), hub)
	for s: int in [-1, 1]:
		_solid(Vector3(-0.6 + s * 0.22, 0.13, -8.1), Vector3(0.03, 0.26, 0.8))
		_solid(Vector3(-0.6, 0.13, -8.1 + s * 0.4), Vector3(0.45, 0.26, 0.03))


func _hydrant() -> void:
	# Red fire cabinet with a flat hose on its reel.
	var red := paint(Color(0.62, 0.1, 0.07), 0.3)
	var hub := _hinge(Vector3(1.7, 1.2, 16.5))
	for s: int in [-1, 1]:
		_slab(Vector3(0, 0, s * 0.3), Vector3(0.2, 0.66, 0.02), red, false, Vector3.ZERO, hub)
		_slab(Vector3(0, s * 0.32, 0), Vector3(0.2, 0.02, 0.6), red, false, Vector3.ZERO, hub)
	_slab(Vector3(0.09, 0, 0), Vector3(0.01, 0.64, 0.6), red, false, Vector3.ZERO, hub)
	_pipe(Vector3(-0.02, 0.1, 0.12), Vector3(0.06, 0.1, 0.12), 0.15, Props.plain(Color(0.42, 0.38, 0.3), 0.95), hub)
	_pipe(Vector3(-0.03, 0.1, 0.12), Vector3(0.07, 0.1, 0.12), 0.05, iron(), hub)
	_wheel(Vector3(-0.02, 0.2, -0.18), 0.05, Vector3.LEFT, iron(), hub)
	var door := _hinge(Vector3(-0.105, 0, 0.3), hub)
	_slab(Vector3(0, 0, -0.3), Vector3(0.016, 0.65, 0.61), red, false, Vector3.ZERO, door)
	var mark := _decal("st_hydrant", Vector3.ZERO, 0.3, Vector3.LEFT)
	mark.reparent(door, false)
	mark.position = Vector3(-0.012, 0.1, -0.3)
	_pipe(Vector3(-0.02, -0.03, -0.55), Vector3(-0.02, 0.03, -0.55), 0.008, iron(), door)
	_hinges["hydrant"] = [door, "y", 0.0, 1.95]


static func fuse_model(home: Node3D, at: Vector3, upright: bool = true) -> Node3D:
	# Porcelain link with knife contacts, the common industrial kind.
	var hub := Node3D.new()
	home.add_child(hub)
	hub.position = at
	if not upright:
		hub.rotation.z = PI / 2
	for data: Array in [[Vector3(0, 0, 0), Vector3(0.045, 0.085, 0.045), Color(0.86, 0.85, 0.8), 0.25, 0.0], [Vector3(0, 0.046, 0), Vector3(0.05, 0.008, 0.05), Color(0.35, 0.34, 0.32), 0.5, 0.8], [Vector3(0, -0.046, 0), Vector3(0.05, 0.008, 0.05), Color(0.35, 0.34, 0.32), 0.5, 0.8], [Vector3(0, 0.07, 0), Vector3(0.026, 0.045, 0.006), Color(0.6, 0.36, 0.2), 0.35, 0.9], [Vector3(0, -0.07, 0), Vector3(0.026, 0.045, 0.006), Color(0.6, 0.36, 0.2), 0.35, 0.9]]:
		var part := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = data[1]
		part.mesh = mesh
		part.position = data[0]
		part.material_override = Props.plain(data[2], data[3], data[4])
		hub.add_child(part)
	return hub


func _panel() -> void:
	# Main switchboard: knife switch on the right, three fuse seats, one still in place.
	var grey := grey_steel()
	var hub := _hinge(Vector3(-0.86, 1.35, -7.35))
	hub.rotation.y = PI / 2
	for s: int in [-1, 1]:
		_slab(Vector3(s * 0.42, 0, 0), Vector3(0.03, 1.1, 0.26), grey, false, Vector3.ZERO, hub)
		_slab(Vector3(0, s * 0.54, 0), Vector3(0.87, 0.03, 0.26), grey, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0, -0.11), Vector3(0.84, 1.08, 0.02), Props.plain(Color(0.09, 0.09, 0.085), 0.7), false, Vector3.ZERO, hub)
	var leaf := _hinge(Vector3(-0.43, 0, 0.13), hub)
	leaf.rotation.y = -1.9
	_slab(Vector3(0.43, 0, 0), Vector3(0.86, 1.1, 0.02), grey, false, Vector3.ZERO, leaf)
	var brass := Props.plain(Color(0.55, 0.38, 0.2), 0.4, 0.9)
	for i: int in 3:
		var x := -0.28 + i * 0.13
		for s: int in [-1, 1]:
			_slab(Vector3(x, 0.12 + s * 0.075, -0.07), Vector3(0.05, 0.035, 0.05), brass, false, Vector3.ZERO, hub)
		var fuse := fuse_model(hub, Vector3(x, 0.12, -0.05))
		if i > 0:
			_fuse_models.append(fuse)
		_pipe(Vector3(x, 0.24, -0.08), Vector3(x, 0.52, -0.08), 0.009, Props.plain(Color(0.03, 0.03, 0.03), 0.6), hub)
		_pipe(Vector3(x, 0.0, -0.08), Vector3(x, -0.5, -0.08), 0.009, Props.plain(Color(0.03, 0.03, 0.03), 0.6), hub)
	_slab(Vector3(0.23, 0.1, -0.09), Vector3(0.24, 0.42, 0.03), Props.plain(Color(0.12, 0.05, 0.03), 0.5), false, Vector3.ZERO, hub)
	var lever := _hinge(Vector3(0.23, -0.05, -0.05), hub)
	for s: int in [-1, 0, 1]:
		_slab(Vector3(s * 0.07, 0.14, 0), Vector3(0.018, 0.28, 0.008), brass, false, Vector3.ZERO, lever)
	_slab(Vector3(0, 0.29, 0), Vector3(0.2, 0.03, 0.03), Props.plain(Color(0.04, 0.04, 0.04), 0.35), false, Vector3.ZERO, lever)
	_hinges["switch"] = [lever, "x", 1.15, 0.0]
	_bulb = _slab(Vector3(0.23, 0.42, -0.06), Vector3(0.035, 0.035, 0.02), StandardMaterial3D.new(), false, Vector3.ZERO, hub)
	_solid(Vector3(-0.88, 1.35, -7.35), Vector3(0.24, 1.1, 0.86))


func _blue_door() -> void:
	# Blue leaf of compartment 4: the only door here painted against the rules.
	var blue := paint(Color(0.1, 0.27, 0.46), 0.42)
	var frame := grey_steel()
	for s: int in [-1, 1]:
		_slab(Vector3(-1.84, 1.02, 26.1 + s * 0.5), Vector3(0.16, 2.06, 0.08), frame)
	_slab(Vector3(-1.84, 2.05, 26.1), Vector3(0.16, 0.08, 1.08), frame)
	var leaf := _hinge(Vector3(-1.77, 0, 26.56))
	_slab(Vector3(0, 1.02, -0.46), Vector3(0.06, 1.98, 0.92), blue, false, Vector3.ZERO, leaf)
	for y: float in [0.12, 1.92]:
		_slab(Vector3(0.035, y, -0.46), Vector3(0.03, 0.07, 0.9), blue, false, Vector3.ZERO, leaf)
	for z: float in [-0.06, -0.86]:
		_slab(Vector3(0.035, 1.02, z), Vector3(0.03, 1.86, 0.07), blue, false, Vector3.ZERO, leaf)
	_pipe(Vector3(0.03, 1.1, -0.46), Vector3(0.1, 1.1, -0.46), 0.03, iron(), leaf)
	_slab(Vector3(0.05, 1.1, -0.46), Vector3(0.02, 0.04, 0.84), iron(), false, Vector3.ZERO, leaf)
	var wheel := _hinge(Vector3(0.11, 1.1, -0.46), leaf)
	_wheel(Vector3.ZERO, 0.16, Vector3.RIGHT, iron(), wheel)
	_hinges["wheel"] = [wheel, "x", 0.0, 9.0]
	_hinges["door4"] = [leaf, "y", 0.0, -2.0]
	for y: float in [0.35, 1.7]:
		_pipe(Vector3(-1.76, y - 0.07, 26.58), Vector3(-1.76, y + 0.07, 26.58), 0.03, iron())
	_door_shape = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 2.0, 0.94)
	_door_shape.shape = shape
	_door_shape.position = Vector3(-1.8, 1.0, 26.1)
	_room.add_child(_door_shape)
	# Seventeen mugs along the wall of the compartment.
	for i: int in 17:
		var at := Vector3(-3.05 - i * 0.185, 0.0, 24.12 + 0.02 * sin(i * 5.0))
		var tin := Props.plain(Color(0.62, 0.62, 0.6) if i < 16 else Color(0.16, 0.15, 0.14), 0.4, 0.6)
		_pipe(at + Vector3.UP * 0.32, at + Vector3.UP * 0.41, 0.042, tin)
		_pipe(at + Vector3.UP * 0.405, at + Vector3.UP * 0.411, 0.036, Props.plain(Color(0.02, 0.018, 0.015), 0.9))
	_slab(Vector3(-4.52, 0.29, 24.12), Vector3(3.3, 0.04, 0.32), planks(Color(0.6, 0.5, 0.38)))
	for x: float in [-3.1, -4.5, -5.95]:
		_slab(Vector3(x, 0.14, 24.12), Vector3(0.05, 0.28, 0.28), planks(Color(0.5, 0.42, 0.32)))
	_solid(Vector3(-4.52, 0.2, 24.12), Vector3(3.3, 0.4, 0.32))


func _phone() -> void:
	# Bakelite desk set of the control post.
	var shell := Props.plain(Color(0.025, 0.025, 0.027), 0.22)
	var hub := _hinge(Vector3(5.62, 0.79, 16.75))
	hub.rotation.y = -PI / 2 + 0.2
	_slab(Vector3(0, 0.035, 0), Vector3(0.2, 0.07, 0.2), shell, false, Vector3.ZERO, hub)
	_slab(Vector3(0, 0.085, -0.03), Vector3(0.15, 0.05, 0.12), shell, false, Vector3(0.12, 0, 0), hub)
	_pipe(Vector3(0, 0.075, 0.07), Vector3(0, 0.082, 0.072), 0.045, Props.plain(Color(0.5, 0.49, 0.45), 0.4), hub)
	var tube := _hinge(Vector3(0, 0.13, -0.03), hub)
	_pipe(Vector3(-0.09, 0.012, 0), Vector3(0.09, 0.012, 0), 0.014, shell, tube)
	for s: int in [-1, 1]:
		_pipe(Vector3(s * 0.095, 0.012, 0), Vector3(s * 0.095, -0.025, 0), 0.028, shell, tube)
	_hinges["phone"] = [tube, "y_up", 0.0, 0.32]
	_cable([Vector3(5.72, 0.8, 16.85), Vector3(6.1, 0.8, 17.1), Vector3(6.38, 0.4, 17.15)], 0.006, 0.02)


func _crank_fan() -> void:
	# Hand-driven fan of the filter room: turn it and the duct breathes.
	var green := paint(Color(0.36, 0.46, 0.4), 0.3)
	var hub := _hinge(Vector3(3.95, 0, 24.3))
	_slab(Vector3(0, 0.3, 0), Vector3(0.4, 0.6, 0.3), grey_steel(), false, Vector3.ZERO, hub)
	_pipe(Vector3(0, 0.95, -0.14), Vector3(0, 0.95, 0.1), 0.32, green, hub)
	_pipe(Vector3(0, 0.95, 0.09), Vector3(0, 0.95, 0.13), 0.12, iron(), hub)
	_pipe(Vector3(0.22, 1.1, -0.02), Vector3(0.62, 1.3, -0.02), 0.13, green, hub)
	var crank := _hinge(Vector3(0, 0.95, 0.16), hub)
	_slab(Vector3(0, 0.11, 0), Vector3(0.03, 0.26, 0.015), iron(), false, Vector3.ZERO, crank)
	_pipe(Vector3(0, 0.23, 0), Vector3(0, 0.23, 0.12), 0.015, planks(), crank)
	_hinges["fan"] = [crank, "z", 0.0, TAU * 3]
	_solid(Vector3(3.95, 0.63, 24.25), Vector3(0.6, 1.26, 0.4))


# ---- rules ---------------------------------------------------------------

func begin(round_seed: int) -> void:
	# Host: what lies where this time.
	reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = round_seed ^ 0x51f3
	var order: Array = BOXES.duplicate()
	for i: int in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: String = order[i]
		order[i] = order[j]
		order[j] = keep
	for i: int in HIDDEN.size():
		contents[order[i]] = HIDDEN[i]
	_knocks = 0
	_share()


func reset() -> void:
	contents = {}
	opened = {}
	fuses = 0
	power = false
	wheel_on = false
	door_open = false
	_answer = -1
	_busy.clear()
	_apply(true)


func place_of(item: String) -> String:
	# For the hints of the man downstairs.
	for id: String in contents:
		if contents[id] == item and not opened.has(id):
			return PLACES[id]
	return ""


func target(player: CharacterBody3D) -> String:
	if not player or player.get("travelling"):
		return ""
	score = 0.0
	# At the foot of the shaft the rungs are behind whoever crawls out of the gallery.
	if player.position.z > 43.72 and player.position.y < 1.0 and absf(player.position.x - 4.3) < 0.6:
		score = 1.0
		return "rungs"
	var hands := {}
	for id: String in SPOTS:
		hands[id] = SPOTS[id][0]
	var found := aimed(player, hands, func(id: String) -> bool: return not prompt_key(id).is_empty())
	score = found[1]
	return found[0]


func aimed(player: CharacterBody3D, hands: Dictionary, useful: Callable) -> Array:
	# What the player looks at within arm's reach: [name, how squarely].
	var camera: Camera3D = player.get_node("Camera")
	var eye := camera.global_position
	var best := ["", 0.9]
	for id: String in hands:
		var at: Vector3 = hands[id]
		var away := eye.distance_to(at)
		if away > REACH + (0.5 if id in ["mouth", "rungs"] else 0.0):
			continue
		var aim := -camera.global_basis.z.dot(eye.direction_to(at))
		if aim <= best[1] or not useful.call(id) or (away > 0.5 and _hidden(eye, at.move_toward(eye, 0.3))):
			continue
		best = [id, aim]
	return best if best[0] else ["", 0.0]


func _hidden(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, 1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func prompt_key(id: String) -> String:
	match id:
		"mouth":
			return "THING_CRAWL"
		"rungs":
			return "THING_CLIMB"
		"panel":
			if power:
				return "THING_SWITCH_OFF"
			return "THING_SWITCH" if fuses == 2 else "THING_FUSE"
		"door4":
			if door_open:
				return ""
			return "THING_OPEN_DOOR" if wheel_on else "THING_KNOCK"
		"phone":
			return "THING_PHONE"
		"fan":
			return "THING_FAN"
		"tap":
			return "THING_TAP"
	return "" if opened.has(id) else "THING_OPEN"


func prompt(player: CharacterBody3D) -> String:
	var id := target(player)
	if id.is_empty():
		return ""
	var key := prompt_key(id)
	if key == "THING_FUSE":
		return tr("THING_FUSE_PUT" if _carried(player, "LOOT_FUSE") else key) % fuses
	if key == "THING_KNOCK" and _carried(player, "LOOT_WHEEL"):
		return "THING_WHEEL"
	return tr(key)


func _carried(player: CharacterBody3D, title: String) -> Item:
	for item: Item in _trip.inventory(player.get("peer_id")):
		if item.definition.title == title:
			return item
	return null


func interact(player: CharacterBody3D) -> bool:
	# Host only. True when the key press was spent here.
	if not multiplayer.is_server():
		return false
	var id := target(player)
	if id.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now < int(_busy.get(id, 0)):
		return true
	_busy[id] = now + 700
	match id:
		"mouth":
			player.travel(Crawl.DOWN)
			_cue.rpc("cloth", SPOTS[id][0])
		"rungs":
			player.travel(Crawl.UP)
			_cue.rpc("cloth", SPOTS[id][0])
		"panel":
			var fuse := _carried(player, "LOOT_FUSE")
			if fuses < 2 and fuse:
				_trip.consume(fuse)
				fuses += 1
				_cue.rpc("fuse", SPOTS[id][0])
				_share()
			elif fuses == 2:
				power = not power
				if power:
					$"../Boys".remark(player.get("peer_id"), "BOY_LIGHT", 1.4)
				_busy[id] = now + 1500
				_cue.rpc("switch", SPOTS[id][0])
				_share()
			else:
				_cue.rpc("rattle", SPOTS[id][0])
		"door4":
			var wheel := _carried(player, "LOOT_WHEEL")
			if wheel_on:
				door_open = true
				if _players_count() > 1:
					$"../Boys".remark(player.get("peer_id"), "BOY_DOOR", 2.0)
				_cue.rpc("bolt", SPOTS[id][0])
				_share()
			elif wheel:
				_trip.consume(wheel)
				wheel_on = true
				_cue.rpc("fuse", SPOTS[id][0])
				_share()
			else:
				_knocks += 1
				_busy[id] = now + 2600
				_cue.rpc("knock", SPOTS[id][0])
				# Mostly nobody. The third time somebody does.
				if _knocks % 3 == 0:
					_answer = 2.4
		"phone", "fan", "tap":
			_busy[id] = now + 3500
			_cue.rpc(id, SPOTS[id][0])
			if id == "phone":
				$"../NoiseSystem".events.answer_phone()
		_:
			opened[id] = true
			_cue.rpc("lid" if id in ["suitcase", "crate", "toolbox", "bag", "ration", "signals"] else "hinge", SPOTS[id][0])
			if contents.has(id):
				_trip.reveal(contents[id], SPOTS[id][1])
				if contents[id] in ["dosimeter", "camera", "badge"]:
					$"../Boys".remark(player.get("peer_id"), "BOY_FIND", 1.2)
			_share()
	return true


func _players_count() -> int:
	return $"../Players".get_child_count()


func _physics_process(delta: float) -> void:
	if _answer > 0:
		_answer -= delta
		if _answer <= 0 and multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not door_open:
			_cue.rpc("answer", SPOTS["door4"][0] + Vector3.LEFT * 0.5)


func _share() -> void:
	_state.rpc(opened, fuses, power, wheel_on, door_open)


func send_state(id: int) -> void:
	_state.rpc_id(id, opened, fuses, power, wheel_on, door_open)


@rpc("authority", "call_local", "reliable")
func _state(open: Dictionary, count: int, live: bool, wheel: bool, door: bool) -> void:
	opened = open.duplicate()
	fuses = count
	power = live
	wheel_on = wheel
	door_open = door
	_apply(false)


func _apply(at_once: bool) -> void:
	for id: String in _hinges:
		var on: bool = opened.has(id)
		match id:
			"switch":
				on = power
			"wheel":
				_hinges[id][0].visible = wheel_on
				on = door_open
			"door4":
				on = door_open
			"phone", "fan":
				on = false
		_swing(id, on, at_once)
	for id: String in _trays:
		_trays[id].set_deferred("disabled", not opened.has(id))
	for i: int in _fuse_models.size():
		_fuse_models[i].visible = i < fuses
	if _door_shape:
		_door_shape.set_deferred("disabled", door_open)
	if _bulb:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.9, 0.2, 0.1) if power else Color(0.16, 0.03, 0.02)
		mat.emission_enabled = power
		mat.emission = Color(1, 0.16, 0.05)
		mat.emission_energy_multiplier = 2.0
		_bulb.material_override = mat
	if is_inside_tree():
		for lamp: Node in get_tree().get_nodes_in_group("mains"):
			lamp.set_live(power)
		var works := get_node_or_null("../Works")
		if works and works.is_node_ready():
			works.power_changed()
	if power and _hum.is_inside_tree() and not _hum.playing:
		_hum.play()
	elif not power:
		_hum.stop()


func _swing(id: String, on: bool, at_once: bool) -> void:
	var data: Array = _hinges[id]
	var node: Node3D = data[0]
	var path: String = {"x": "rotation:x", "y": "rotation:y", "z": "rotation:z", "slide": "position:z", "y_up": "position:y"}[data[1]]
	var base: float = data[4] if data.size() > 4 else (node.position.y if data[1] == "y_up" else 0.0)
	if data.size() < 5:
		data.append(base)
	var goal: float = base + (data[3] if on else data[2])
	if at_once:
		node.set_indexed(path, goal)
	elif not is_equal_approx(node.get_indexed(path), goal):
		var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if id == "door4":
			tween.tween_interval(1.4)
		tween.tween_property(node, path, goal, {"door4": 2.2, "wheel": 1.4, "switch": 0.18}.get(id, 0.7))


@rpc("authority", "call_local", "reliable")
func _cue(kind: String, at: Vector3) -> void:
	var clip := "res://assets/sfx/thing_%s.wav" % {"answer": "knock"}.get(kind, kind)
	if ResourceLoader.exists(clip):
		Soundscape.once(self, load(clip), at, {"answer": -9.0, "knock": -7.0, "switch": -3.0, "bolt": -4.0, "phone": -12.0}.get(kind, -8.0), 0.8 if kind == "answer" else randf_range(0.96, 1.04))
	var stage := $"../NoiseSystem/Presentation"
	match kind:
		"answer":
			stage.event_caption("THING_ANSWERED")
		"phone":
			stage.event_caption("THING_DEAD_LINE")
			var tube := create_tween()
			var rest: float = _hinges["phone"][0].position.y
			tube.tween_property(_hinges["phone"][0], "position:y", rest + 0.3, 0.4)
			tube.tween_interval(2.0)
			tube.tween_property(_hinges["phone"][0], "position:y", rest, 0.4)
		"fan":
			var turn := create_tween().set_trans(Tween.TRANS_SINE)
			turn.tween_property(_hinges["fan"][0], "rotation:z", _hinges["fan"][0].rotation.z - TAU * 4, 3.2)


const Crawl = preload("res://scripts/rooms/crawl.gd")
