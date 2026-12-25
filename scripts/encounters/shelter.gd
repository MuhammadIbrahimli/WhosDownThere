extends StaticBody3D

const Kit = preload("res://scripts/rooms/room_kit.gd")

const STEEL := Color("40534b")
const WOOD := Color("896745")
const DUST := Color("756f65")


func _ready() -> void:
	for x: float in [-1.36, 1.36]:
		for z: float in [-0.89, 0.52]:
			_block(Vector3(x, 1.12, z), Vector3(0.055, 2.24, 0.055), STEEL, true)
		for y: float in [1.34, 2.12]:
			_block(Vector3(x, y, -0.18), Vector3(0.06, 0.09, 1.46), STEEL)
	for y: float in [1.34, 2.12]:
		_block(Vector3(0, y, -0.18), Vector3(2.76, 0.065, 1.43), STEEL, true)
		_block(Vector3(0, y, 0.54), Vector3(2.76, 0.1, 0.025), STEEL.lightened(0.12))
	for x: float in [-0.83, 0.09, 0.95]:
		_crate(Vector3(x, 1.38, 0.05 - absf(x) * 0.3))
	_crate(Vector3(-0.52, 2.16, -0.24))
	_crate(Vector3(1.04, 0, 0.74))
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i: int in 38:
		var x := rng.randf_range(0.48, 1.63)
		var size := rng.randf_range(0.035, 0.25)
		var chip := _block(Vector3(x, size * 0.18, rng.randf_range(1.08, 1.6)), Vector3(size, size * 0.48, size * 0.8), DUST.darkened(rng.randf_range(0, 0.5)))
		chip.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(0, PI), 0.12)
	_block(Vector3(1.06, 0.36, 1.15), Vector3(1.22, 0.12, 0.29), DUST, true, 0.52)
	_block(Vector3(1.26, 0.32, 1.32), Vector3(0.13, 0.92, 0.05), WOOD).rotation.z = 0.83


func _crate(base: Vector3) -> void:
	_block(base + Vector3.UP * 0.25, Vector3(0.76, 0.5, 0.66), WOOD.darkened(0.36), true)
	for i: int in 4:
		_block(base + Vector3(0, 0.062 + i * 0.125, 0.335), Vector3(0.76, 0.119, 0.018), WOOD.darkened(i * 0.05))
	for x: float in [-0.29, 0.29]:
		_block(base + Vector3(x, 0.25, 0.36), Vector3(0.061, 0.51, 0.035), WOOD.lightened(0.13))
		_block(base + Vector3(x, 0.51, 0), Vector3(0.061, 0.025, 0.73), WOOD.lightened(0.13))


func _block(at: Vector3, dimensions: Vector3, tint: Color, solid: bool = false, tilt: float = 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = Kit.steel(Color(0.6, 0.64, 0.6), 0.5) if tint.is_equal_approx(STEEL) or tint.is_equal_approx(STEEL.lightened(0.12)) else (Kit.planks(tint.lightened(0.45)) if tint.r > tint.b * 1.35 else Kit.Props.surface("dirty_concrete", {"tile": 1.3, "damp": 0.0, "grime": 0.3}))
	part.mesh = mesh
	part.position = at
	part.rotation.z = tilt
	add_child(part)
	if solid:
		var collider := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = dimensions
		collider.shape = box
		collider.position = at
		collider.rotation.z = tilt
		add_child(collider)
	return part
