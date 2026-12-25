extends RefCounted
# Six more places to open, in the new rooms. Built into things.gd, which keeps their hinges.

const Kit = preload("res://scripts/rooms/room_kit.gd")
const Props = preload("res://scripts/rooms/props.gd")


static func build(shop: Node3D) -> void:
	_locker(shop)
	_cupboard(shop)
	_travel_bag(shop)
	_ration_crate(shop)
	_buffet(shop)
	_signal_box(shop)


static func _locker(shop: Node3D) -> void:
	# Pair of factory lockers the gym kept its things in; the left one still shuts.
	var blue: Material = Kit.paint(Color(0.3, 0.38, 0.44), 0.4)
	for k: int in 2:
		var hub: Node3D = shop._hinge(Vector3(-10.1, 0, 2.2 - k * 0.44))
		for s: int in [-1, 1]:
			shop._slab(Vector3(0, 0.9, s * 0.21), Vector3(0.5, 1.8, 0.015), blue, false, Vector3.ZERO, hub)
		for y: float in [0.04, 0.95, 1.5, 1.79]:
			shop._slab(Vector3(0, y, 0), Vector3(0.5, 0.015, 0.42), blue, false, Vector3.ZERO, hub)
		shop._slab(Vector3(0.24, 0.9, 0), Vector3(0.015, 1.8, 0.42), blue, false, Vector3.ZERO, hub)
		var door: Node3D = shop._hinge(Vector3(-0.255, 0, 0.21), hub)
		shop._slab(Vector3(0, 0.91, -0.21), Vector3(0.016, 1.76, 0.41), blue, false, Vector3.ZERO, door)
		for i: int in 4:
			shop._slab(Vector3(-0.009, 1.52 + i * 0.035, -0.21), Vector3(0.004, 0.012, 0.22), Props.plain(Color(0.02, 0.02, 0.02)), false, Vector3.ZERO, door)
		shop._pipe(Vector3(-0.02, 0.98, -0.37), Vector3(-0.02, 1.08, -0.37), 0.007, Kit.iron(), door)
		if k == 0:
			shop._hinges["locker"] = [door, "y", 0.0, 1.9]
		else:
			door.rotation.y = 0.5
			shop._slab(Vector3(0, 0.3, 0.02), Vector3(0.2, 0.42, 0.26), Props.plain(Color(0.05, 0.07, 0.16), 0.95), false, Vector3(0.2, 0.3, 0.1), hub)
	for z: float in [1.55, 1.98, 2.42]:
		shop._solid(Vector3(-10.1, 0.9, z), Vector3(0.5, 1.8, 0.03))
	shop._solid(Vector3(-9.86, 0.9, 1.98), Vector3(0.03, 1.8, 0.88))
	shop._solid(Vector3(-10.1, 0.94, 1.98), Vector3(0.5, 0.03, 0.88))


static func _cupboard(shop: Node3D) -> void:
	# Left leaf of the classroom cupboard; the carcass stands in west.gd.
	var door: Node3D = shop._hinge(Vector3(-10.335, 0, 27.15))
	shop._slab(Vector3(0, 0.98, 0.222), Vector3(0.018, 1.8, 0.44), Kit.planks(Color(0.55, 0.42, 0.3)), false, Vector3.ZERO, door)
	shop._pipe(Vector3(-0.02, 1.02, 0.39), Vector3(-0.02, 1.12, 0.39), 0.008, Kit.iron(), door)
	shop._hinges["cupboard"] = [door, "y", 0.0, -2.0]


static func _travel_bag(shop: Node3D) -> void:
	# Suitcase of somebody who came for two days with a pillow.
	var hub: Node3D = shop._hinge(Vector3(-11.6, 0, 16.7))
	hub.rotation.y = 0.12
	var flat := (Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI)).scaled(Vector3.ONE * 1.5)
	Props.put(hub, "vintage_suitcase", Vector3(0, 0.068, 0), 0, 1.5, "vintage_suitcase_01_bottom").basis = flat
	var lid: Node3D = shop._hinge(Vector3(0, 0.135, 0), hub)
	Props.put(lid, "vintage_suitcase", Vector3(0, 0.052, 0), 0, 1.5, "vintage_suitcase_01_top").basis = flat
	shop._slab(Vector3(0.14, 0.06, 0.26), Vector3(0.26, 0.07, 0.34), Props.plain(Color(0.42, 0.4, 0.36), 0.95), false, Vector3(0, 0.1, 0), hub)
	shop._hinges["bag"] = [lid, "x", 0.0, -1.95]
	shop._solid(Vector3(-11.6, 0.06, 16.95), Vector3(0.66, 0.12, 0.52))


static func _ration_crate(shop: Node3D) -> void:
	var box: Node3D = Props.put(shop._room, "wooden_military_crate", Vector3(15.1, 0, 5.5), 0.03, 1.0)
	shop._hinges["ration"] = [box.find_child("wooden_military_crate_lid", true, false), "x", 0.0, -1.8]
	for s: int in [-1, 1]:
		shop._solid(Vector3(15.1, 0.2, 5.5 + s * 0.24), Vector3(1.2, 0.4, 0.04))
		shop._solid(Vector3(15.1 + s * 0.6, 0.2, 5.5), Vector3(0.04, 0.4, 0.5))


static func _buffet(shop: Node3D) -> void:
	# Left leaf of the kitchen cabinet; the carcass stands in east.gd.
	var door: Node3D = shop._hinge(Vector3(11.5, 0.43, 5.475))
	shop._slab(Vector3(0.245, 0, 0), Vector3(0.48, 0.74, 0.018), Kit.paint(Color(0.78, 0.76, 0.66), 0.25), false, Vector3.ZERO, door)
	shop._pipe(Vector3(0.44, -0.03, 0.02), Vector3(0.44, 0.03, 0.02), 0.008, Kit.iron(), door)
	shop._hinges["buffet"] = [door, "y", 0.0, -1.95]


static func _signal_box(shop: Node3D) -> void:
	var hub: Node3D = shop._hinge(Vector3(8.1, 0, 18.55))
	hub.rotation.y = PI
	Props.put(hub, "old_military_crate", Vector3.ZERO, 0, 1.0, "old_military_crate_b")
	var lid: Node3D = shop._hinge(Vector3(0, 0.25, -0.22), hub)
	Props.put(lid, "old_military_crate", Vector3(0, 0, 0.22), 0, 1.0, "old_military_crate_lid_b")
	shop._hinges["signals"] = [lid, "x", 0.0, -1.85]
	for s: int in [-1, 1]:
		shop._solid(Vector3(8.1, 0.13, 18.55 + s * 0.22), Vector3(0.8, 0.26, 0.03))
		shop._solid(Vector3(8.1 + s * 0.4, 0.13, 18.55), Vector3(0.03, 0.26, 0.45))
