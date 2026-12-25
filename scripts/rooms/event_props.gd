extends StaticBody3D

const Kit = preload("res://scripts/rooms/room_kit.gd")

const DOOR := Vector3(1.44, 1.02, 24.5)
const SHELF := Vector3(-1.57, 1.27, 17.4)
const TOP := Vector3(-1.42, 1.36, 17.4)
const FLOOR := Vector3(-0.84, 0.067, 17.58)
const GREEN := Color("405b50")
const RUST := Color("754837")
const DARK := Color("1c2526")
const WOOD := Color("856546")
const ENAMEL := Color("ddd5b8")

var hinge := Node3D.new()
var mug := Node3D.new()


func _piece(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, tint: Color) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	mesh.material = _finish(tint)
	item.mesh = mesh
	item.position = at
	parent.add_child(item)
	return item


static func _finish(tint: Color) -> Material:
	if tint == GREEN or tint == RUST:
		return Kit.Props.surface("green_metal_rust", {"tile": 0.8, "metallic": 0.2, "rust": 0.3, "damp": 0.0, "grime": 0.3, "tint": Color(0.36, 0.44, 0.42) if tint == GREEN else Color(0.3, 0.34, 0.33)})
	if tint == WOOD:
		return Kit.planks(Color(0.8, 0.72, 0.6))
	return Kit.Props.plain(tint, 0.35 if tint == ENAMEL else 0.7)


func _box(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _piece(parent, mesh, at, tint)


func _solid(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	add_child(collision)


func _ready() -> void:
	# A light steel utility locker against the wall, clear of both exit doors.
	_box(self, Vector3(1.63, 1, 24.5), Vector3(0.31, 2, 0.84), DARK)
	_solid(Vector3(1.62, 1, 24.5), Vector3(0.36, 2, 0.84))
	for y: float in [0.08, 0.6, 1.48, 1.96]:
		_box(self, Vector3(1.61, y, 24.5), Vector3(0.32, 0.045, 0.85), RUST)
	add_child(hinge)
	hinge.position = DOOR - Vector3.BACK * 0.4
	_box(hinge, Vector3(0, 0, 0.4), Vector3(0.035, 1.81, 0.8), GREEN)
	for i: int in 5:
		_box(hinge, Vector3(-0.02, 0.5 + i * 0.052, 0.4), Vector3(0.018, 0.019, 0.42), DARK)
	_box(hinge, Vector3(-0.05, 0, 0.7), Vector3(0.07, 0.14, 0.035), RUST)
	for side: int in [-1, 1]:
		_box(self, SHELF + Vector3(-0.06, -0.15, side * 0.5), Vector3(0.035, 0.43, 0.042), RUST).rotation.z = -0.76
	_box(self, SHELF, Vector3(0.46, 0.045, 1.22), WOOD).rotation.z = -0.16
	_solid(SHELF, Vector3(0.46, 0.075, 1.22))
	add_child(mug)
	var body := CylinderMesh.new()
	body.height = 0.15
	body.top_radius = 0.066
	body.bottom_radius = 0.06
	_piece(mug, body, Vector3.ZERO, ENAMEL)
	var rim := TorusMesh.new()
	rim.outer_radius = 0.069
	rim.inner_radius = 0.062
	_piece(mug, rim, Vector3.UP * 0.075, Color("1f3f6b"))
	var inside := CylinderMesh.new()
	inside.height = 0.002
	inside.top_radius = 0.06
	inside.bottom_radius = 0.06
	_piece(mug, inside, Vector3.UP * 0.075, DARK)
	var handle := TorusMesh.new()
	handle.outer_radius = 0.048
	handle.inner_radius = 0.034
	_piece(mug, handle, Vector3.BACK * 0.077, ENAMEL).rotation.z = PI / 2
	restore(0)


func restore(mask: int) -> void:
	hinge.rotation.y = 0.0 if mask & 1 else -0.64
	mug.position = FLOOR if mask & 2 else TOP
	mug.rotation.z = -PI * 0.5 if mask & 2 else -0.16


func drop_at(time: float) -> void:
	# Slide to the lip, fall, then two diminishing hops matching the tin clinks.
	var slide := clampf(time / 0.22, 0, 1)
	var fall := clampf((time - 0.22) / 0.51, 0, 1)
	var bounce := clampf(time - 0.73, 0, 0.49)
	var hop := bounce if bounce < 0.33 else bounce - 0.33
	var duration := 0.33 if bounce < 0.33 else 0.16
	mug.position = TOP.lerp(FLOOR, 0.18 * slide * slide + 0.5 * fall + 0.32 * bounce / 0.49)
	mug.position.y = lerpf(TOP.y, FLOOR.y, fall * fall) + 4.9 * hop * (duration - hop) - 0.016 * slide * (1.0 - fall)
	mug.rotation.z = lerpf(-0.16, -PI * 0.5, fall) - hop * (duration - hop) * 12.0
