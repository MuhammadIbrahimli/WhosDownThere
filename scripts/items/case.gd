extends CharacterBody3D

signal impacted(at: Vector3, speed: float)

const REACH: float = 2.65
const THROW_SPEED: float = 4.0
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const Kit = preload("res://scripts/rooms/room_kit.gd")
const Props = preload("res://scripts/rooms/props.gd")
const ItemDef = preload("res://scripts/items/item_def.gd")
@export var definition: ItemDef = preload("res://data/items/case.tres")
@export var reserved := false:
	set(value):
		reserved = value
		_refresh()
@onready var _initially_reserved := reserved
var slot: int = 0
var damaged: bool = false
var banked: bool = false:
	set(value):
		banked = value
		_refresh()
var packed: bool = false:
	set(value):
		packed = value
		_refresh()
var holder_id: int = 0:
	set(value):
		if value != 0 and holder_id == 0 and is_inside_tree():
			Soundscape.once(self, preload("res://assets/sfx/bag.wav"), global_position, -10, randf_range(0.94, 1.06))
		holder_id = value
		_refresh()
var _carrier: CharacterBody3D
@onready var _start: Vector3 = position


func _ready() -> void:
	# The shell only sizes the body; a real model stands on its lower face.
	for part: String in ["Shell", "Seam", "LeftLatch", "RightLatch"]:
		get_node(part).hide()
	build(self, definition.title)
	var body: Vector3 = {"LOOT_BATTERY": Vector3(0.165, 0.16, 0.094), "LOOT_FUSE": Vector3(0.2, 0.16, 0.12), "LOOT_BADGE": Vector3(0.14, 0.16, 0.14), "LOOT_TAG": Vector3(0.14, 0.16, 0.14), "LOOT_WATCH": Vector3(0.16, 0.16, 0.16), "LOOT_TIN": Vector3(0.12, 0.16, 0.12), "LOOT_PHOTO": Vector3(0.2, 0.16, 0.16), "LOOT_CAMERA": Vector3(0.16, 0.16, 0.2), "LOOT_BELT": Vector3(0.26, 0.16, 0.22), "LOOT_THERMOS": Vector3(0.28, 0.16, 0.12), "LOOT_MASK": Vector3(0.24, 0.16, 0.5)}.get(definition.title, Vector3.ZERO)
	if body != Vector3.ZERO:
		$Shape.shape = $Shape.shape.duplicate()
		$Shape.shape.size = body
	_refresh()


static func build(home: Node3D, title: String) -> void:
	# The same model lies on the floor and in the backpack window.
	var floor_y := -0.08
	match title:
		"LOOT_CASE":
			var trunk := Props.put(home, "vintage_suitcase", Vector3(0, floor_y + 0.06, -0.14), 0, 0.5, "vintage_suitcase_01")
			trunk.rotation = Vector3(PI / 2, 0, 0)
		"LOOT_RADIO":
			Props.put(home, "vintage_radio_transceiver", Vector3(0.03, floor_y, -0.03), 0, 0.56)
		"LOOT_METER":
			Props.put(home, "retro_multimeter", Vector3(0.02, floor_y, -0.06), 0, 0.82)
		"LOOT_RECORDER":
			Props.put(home, "cassette_player", Vector3(0, floor_y + 0.012, 0), 0, 1.35).rotation = Vector3(-PI / 2, 0, 0)
		"LOOT_JOURNAL":
			Props.put(home, "binder_notebook", Vector3(0, floor_y, 0), 0.3, 1.3, "binder_notebook_closed")
		"LOOT_FILM":
			_film_box(home, floor_y)
		"LOOT_BATTERY":
			_battery(home)
		"LOOT_FUSE":
			preload("res://scripts/rooms/things.gd").fuse_model(home, Vector3(0, floor_y + 0.024, 0), false)
		"LOOT_WHEEL":
			var ring := TorusMesh.new()
			ring.outer_radius = 0.16
			ring.inner_radius = 0.135
			ring.rings = 28
			var rim := MeshInstance3D.new()
			rim.mesh = ring
			rim.material_override = Kit.iron()
			rim.position.y = floor_y + 0.014
			home.add_child(rim)
			for i: int in 3:
				_detail(home, Vector3(0, floor_y + 0.014, 0), Vector3(0.29, 0.014, 0.022), Kit.iron()).rotation.y = i * PI / 3
			_tub(home, Vector3(0, floor_y + 0.02, 0), 0.03, 0.036, Kit.iron())
		"LOOT_DOSIMETER":
			_dosimeter(home, floor_y)
		"LOOT_BELT":
			var band := CylinderMesh.new()
			band.top_radius = 0.13
			band.bottom_radius = 0.13
			band.height = 0.06
			band.cap_top = false
			band.cap_bottom = false
			var rubber := StandardMaterial3D.new()
			rubber.albedo_color = Color(0.06, 0.042, 0.03)
			rubber.roughness = 0.85
			rubber.cull_mode = BaseMaterial3D.CULL_DISABLED
			for i: int in 3:
				var coil := MeshInstance3D.new()
				coil.mesh = band
				coil.material_override = rubber
				coil.scale = Vector3(1.0 - i * 0.09, 1.0, 0.8 - i * 0.05)
				coil.rotation.y = i * 0.5
				coil.position.y = floor_y + 0.03
				home.add_child(coil)
		"LOOT_TAG":
			preload("res://scripts/rooms/machines.gd").tag_model(home, Vector3(0, floor_y + 0.004, 0), Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3.ONE * 1.5), 17)
		"LOOT_WATCH":
			# Steel case with a cream dial on a worn leather strap, lying on its side as it was put down.
			var steel := Props.plain(Color(0.5, 0.49, 0.46), 0.35, 0.85)
			var leather := Props.plain(Color(0.13, 0.07, 0.04), 0.7)
			_tub(home, Vector3(0, floor_y + 0.008, 0), 0.0185, 0.009, steel)
			_tub(home, Vector3(0, floor_y + 0.013, 0), 0.0165, 0.0012, Props.plain(Color(0.72, 0.68, 0.55), 0.35))
			_tub(home, Vector3(0.0205, floor_y + 0.008, 0), 0.003, 0.005, steel).rotation.z = PI / 2
			for hand: Array in [[0.0105, 0.6, 0.0016], [0.0138, 2.6, 0.001]]:
				var pin := _detail(home, Vector3(sin(hand[1]) * hand[0] / 2, floor_y + 0.0142, cos(hand[1]) * hand[0] / 2), Vector3(hand[2], 0.0006, hand[0]), Props.plain(Color(0.03, 0.03, 0.04), 0.4))
				pin.rotation.y = hand[1]
			for i: int in 12:
				_detail(home, Vector3(sin(i * TAU / 12) * 0.0142, floor_y + 0.0138, cos(i * TAU / 12) * 0.0142), Vector3(0.0009, 0.0004, 0.003), Props.plain(Color(0.03, 0.03, 0.04), 0.4)).rotation.y = i * TAU / 12
			for side: int in [-1, 1]:
				for i: int in 5:
					_detail(home, Vector3(0.0012 * i * side, floor_y + 0.0075 - i * 0.001, side * (0.025 + i * 0.0145)), Vector3(0.0165 - i * 0.0007, 0.0026, 0.0152), leather).rotation.y = side * 0.05 * i
		"LOOT_PHOTO":
			var card := _detail(home, Vector3(0, floor_y + 0.002, 0), Vector3(0.186, 0.002, 0.14), Props.plain(Color(0.6, 0.56, 0.46), 0.7))
			card.rotation.y = 0.0
			var print := Sprite3D.new()
			print.texture = load("res://assets/decals/photo.png")
			print.pixel_size = 0.184 / print.texture.get_width()
			print.shaded = true
			print.rotation.x = -PI / 2
			print.position.y = floor_y + 0.0036
			home.add_child(print)
		"LOOT_MASK":
			Props.put(home, "old_gas_mask", Vector3(0, floor_y + 0.12, -0.4), 0, 1.0).rotation = Vector3(-PI / 2, 0, 0)
		"LOOT_CAMERA":
			Props.put(home, "vintage_video_camera", Vector3(0, floor_y, 0), 0.4, 1.5)
		"LOOT_THERMOS":
			Props.put(home, "modified_thermos", Vector3(0.14, floor_y + 0.045, 0), 0, 0.92).rotation = Vector3(0, 0, PI / 2)
		"LOOT_TIN":
			var tin := Props.plain(Color(0.34, 0.33, 0.27), 0.4, 0.75)
			_tub(home, Vector3(0, floor_y + 0.04, 0), 0.05, 0.08, tin)
			for y: float in [0.003, 0.077]:
				_tub(home, Vector3(0, floor_y + y, 0), 0.052, 0.005, tin)
			_tub(home, Vector3(0, floor_y + 0.04, 0), 0.0505, 0.058, Props.plain(Color(0.42, 0.13, 0.07), 0.7))
			_tub(home, Vector3(0, floor_y + 0.04, 0), 0.0508, 0.02, Props.plain(Color(0.62, 0.55, 0.38), 0.75))
		"LOOT_BADGE":
			_tub(home, Vector3(0, floor_y + 0.003, 0), 0.036, 0.005, Props.plain(Color(0.5, 0.42, 0.24), 0.35, 0.8))
			_tub(home, Vector3(0, floor_y + 0.006, 0), 0.031, 0.002, Props.plain(Color(0.1, 0.18, 0.4), 0.2))
			_tub(home, Vector3(0, floor_y + 0.008, 0), 0.014, 0.002, Props.plain(Color(0.6, 0.12, 0.06), 0.25))


static func _dosimeter(home: Node3D, floor_y: float) -> void:
	# Khaki field meter in its flat case, dial on top, probe clipped to the side.
	var khaki := Props.plain(Color(0.19, 0.21, 0.13), 0.7)
	_detail(home, Vector3(-0.02, floor_y + 0.045, 0), Vector3(0.26, 0.09, 0.14), khaki)
	_detail(home, Vector3(-0.02, floor_y + 0.093, 0), Vector3(0.25, 0.008, 0.13), Props.plain(Color(0.09, 0.1, 0.08), 0.5))
	_detail(home, Vector3(-0.08, floor_y + 0.099, 0), Vector3(0.1, 0.006, 0.075), Props.plain(Color(0.78, 0.76, 0.66), 0.3))
	_detail(home, Vector3(-0.075, floor_y + 0.103, 0.004), Vector3(0.05, 0.002, 0.003), Props.plain(Color(0.4, 0.04, 0.03), 0.5)).rotation.y = 0.7
	_tub(home, Vector3(0.05, floor_y + 0.105, -0.025), 0.022, 0.018, Props.plain(Color(0.03, 0.03, 0.03), 0.4))
	_tub(home, Vector3(0.05, floor_y + 0.102, 0.035), 0.011, 0.012, Props.plain(Color(0.45, 0.06, 0.04), 0.4))
	var probe := _tub(home, Vector3(0.0, floor_y + 0.02, 0.1), 0.018, 0.24, Props.plain(Color(0.3, 0.31, 0.3), 0.4, 0.7))
	probe.rotation.z = PI / 2


static func _battery(home: Node3D) -> void:
	# Lantern battery with two brass tongues.
	_detail(home, Vector3(0, -0.025, 0), Vector3(0.12, 0.11, 0.07), Props.plain(Color("23456b"), 0.7))
	_detail(home, Vector3(0, -0.02, 0), Vector3(0.122, 0.05, 0.072), Props.plain(Color("c9b98c"), 0.8))
	_detail(home, Vector3(0, 0.032, 0), Vector3(0.116, 0.008, 0.066), Props.plain(Color("141414"), 0.6))
	for x: float in [-0.03, 0.03]:
		_detail(home, Vector3(x, 0.05, 0), Vector3(0.014, 0.034, 0.002), Props.plain(Color("b08d4a"), 0.35, 0.9)).rotation.x = 0.35


static func _film_box(home: Node3D, floor_y: float) -> void:
	# Cardboard tray with filmstrips in plastic tubs, as sold to every school in the eighties.
	var card := Kit.cardboard(1.1)
	_detail(home, Vector3(0, floor_y + 0.004, 0), Vector3(0.32, 0.008, 0.22), card)
	for side: int in [-1, 1]:
		_detail(home, Vector3(side * 0.158, floor_y + 0.035, 0), Vector3(0.004, 0.07, 0.22), card)
		_detail(home, Vector3(0, floor_y + 0.035, side * 0.108), Vector3(0.32, 0.07, 0.004), card)
	var lids := [Color("8c2f28"), Color("2c5a7a"), Color("c8a13a"), Color("d8d2c0"), Color("3f6b45")]
	for i: int in 24:
		if i in [5, 14, 21]:
			continue
		var at := Vector3(-0.128 + (i % 6) * 0.051, floor_y + 0.035, -0.077 + floorf(i / 6.0) * 0.051)
		_tub(home, at, 0.022, 0.052, Props.plain(Color("d9d4c4"), 0.45))
		_tub(home, at + Vector3.UP * 0.029, 0.024, 0.009, Props.plain(lids[(i * 7) % 5], 0.4))


static func _tub(home: Node3D, at: Vector3, radius: float, height: float, finish: Material) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 28 if radius > 0.027 else 14
	mesh.rings = 1
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = finish
	part.position = at
	home.add_child(part)
	return part


static func _detail(home: Node3D, at: Vector3, dimensions: Vector3, finish: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.scale = dimensions
	part.position = at
	part.material_override = finish
	home.add_child(part)
	return part


func _refresh() -> void:
	visible = not reserved and not banked and not packed
	collision_layer = 2 if visible and holder_id == 0 else 0


func value() -> int:
	return roundi(definition.price * (1.0 - definition.damage_percent / 100.0)) if damaged else definition.price


func reset() -> void:
	reserved = _initially_reserved
	banked = false
	damaged = false
	release()
	position = _start


func release() -> void:
	holder_id = 0
	slot = 0
	packed = false
	_carrier = null
	velocity = Vector3.ZERO


func can_pick_up(player: CharacterBody3D) -> bool:
	if reserved or holder_id != 0 or banked:
		return false
	var camera: Camera3D = player.get_node("Camera")
	var origin: Vector3 = camera.global_position
	var target: Vector3 = origin - camera.global_basis.z * REACH
	var query := PhysicsRayQueryParameters3D.create(origin, target, 7, [player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).get("collider") == self


func handle_action(player: CharacterBody3D, dropping: bool) -> void:
	if not multiplayer.is_server():
		return
	if dropping:
		if player != _carrier:
			return
		var camera: Camera3D = player.get_node("Camera")
		release()
		velocity = -camera.global_basis.z * THROW_SPEED + Vector3.UP
	elif can_pick_up(player):
		carry(player)


func carry(player: CharacterBody3D) -> void:
	_carrier = player
	holder_id = player.get("peer_id")
	reserved = false
	packed = true
	velocity = Vector3.ZERO
	_follow_carrier()


func put_down(_player: CharacterBody3D) -> void:
	_follow_carrier()
	release()
	velocity = Vector3.ZERO


func _physics_process(delta: float) -> void:
	if reserved or banked or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	if holder_id != 0:
		if is_instance_valid(_carrier):
			_follow_carrier()
			return
		release()
	velocity.y -= 9.8 * delta
	var hit: KinematicCollision3D = move_and_collide(velocity * delta)
	if hit:
		var speed: float = -velocity.dot(hit.get_normal())
		if speed > 1.8:
			damaged = true
			impacted.emit(global_position, speed)
		velocity = velocity.bounce(hit.get_normal()) * 0.32
		if hit.get_normal().y > 0.7 and velocity.length() < 0.65:
			velocity = Vector3.ZERO


func _follow_carrier() -> void:
	var camera: Camera3D = _carrier.get_node("Camera")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = $Shape.shape
	query.transform = Transform3D(Basis.IDENTITY, camera.global_position)
	query.motion = camera.global_basis * Vector3(0.34, -0.28, -0.73)
	query.collision_mask = 1
	var safe: float = get_world_3d().direct_space_state.cast_motion(query)[0]
	global_position = camera.global_position + query.motion * safe
