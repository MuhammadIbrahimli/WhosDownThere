extends Node3D
# Heavy things worth the most. One boy drags such a load slowly, two carry it at a walk. Hands are full: no torch, no running.
# The host moves the loads, everyone sees them.

const Kit = preload("res://scripts/rooms/room_kit.gd")
const Props = preload("res://scripts/rooms/props.gd")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const REACH := 2.3
const TETHER := 2.5
const LOADS := {
	# An army receiver of the sixties weighs twenty-one kilograms.
	"receiver": {"title": "LOOT_RECEIVER", "price": 5200, "home": Vector3(9.7, 0, 16.3), "yaw": 0.35, "size": Vector3(0.5, 0.34, 0.36), "grip": 0.22, "spread": 0.07},
	# A coil of copper cable the builders of the lower tier left behind.
	"coil": {"title": "LOOT_COIL", "price": 7600, "home": Vector3(-12.4, -3.4, -12.6), "yaw": 0.0, "size": Vector3(0.62, 0.2, 0.62), "grip": 0.1, "spread": 0.17},
}
var loads: Dictionary = {}
var _beat := 0.0
var _scrape := 0.0
@onready var _players: Node3D = $"../Players"
@onready var _trip: Node = $"../Expedition"
@onready var _boys: Node = $"../Boys"


func _ready() -> void:
	for id: String in LOADS:
		var data: Dictionary = LOADS[id]
		var node := StaticBody3D.new()
		node.collision_layer = 2
		node.collision_mask = 0
		add_child(node)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = data.size
		shape.shape = box
		shape.position.y = data.size.y / 2
		node.add_child(shape)
		call("_" + id, node)
		loads[id] = {"node": node, "shape": shape, "holders": [], "banked": false, "tilt": 0.0, "at": data.home, "yaw": data.yaw}
	reset()


func _receiver(home: Node3D) -> void:
	# Steel case with a front panel: scale window, two big knobs, a row of small ones, a carrying handle on either side.
	var green := Kit.paint(Color(0.2, 0.26, 0.19), 0.35)
	var dark := Props.plain(Color(0.05, 0.055, 0.05), 0.5, 0.3)
	_box(home, Vector3(0, 0.17, 0), Vector3(0.44, 0.3, 0.34), green)
	_box(home, Vector3(0, 0.17, 0.172), Vector3(0.42, 0.28, 0.008), Props.plain(Color(0.16, 0.19, 0.15), 0.55))
	_box(home, Vector3(-0.06, 0.24, 0.177), Vector3(0.2, 0.07, 0.006), Props.plain(Color(0.62, 0.58, 0.42), 0.25))
	_box(home, Vector3(-0.04, 0.24, 0.181), Vector3(0.003, 0.06, 0.002), Props.plain(Color(0.5, 0.05, 0.03), 0.4))
	for data: Array in [[Vector3(-0.09, 0.13, 0.185), 0.042], [Vector3(0.06, 0.12, 0.185), 0.03], [Vector3(0.15, 0.25, 0.18), 0.028], [Vector3(0.12, 0.05, 0.18), 0.012], [Vector3(0.16, 0.05, 0.18), 0.012], [Vector3(-0.17, 0.05, 0.18), 0.012], [Vector3(-0.13, 0.05, 0.18), 0.012]]:
		_rod(home, data[0], data[1], 0.028, dark).rotation.x = PI / 2
	for side: int in [-1, 1]:
		for z: float in [-0.13, 0.13]:
			_box(home, Vector3(side * 0.235, 0.22, z), Vector3(0.035, 0.02, 0.014), Kit.iron())
		_rod(home, Vector3(side * 0.248, 0.22, 0), 0.008, 0.27, Kit.iron()).rotation.x = PI / 2
		for z: float in [-0.12, 0.12]:
			_box(home, Vector3(side * 0.16, 0.01, z), Vector3(0.05, 0.02, 0.05), dark)


func _coil(home: Node3D) -> void:
	# Lead-grey cable wound in turns and tied with wire in three places.
	var skin := Props.plain(Color(0.055, 0.052, 0.05), 0.75)
	var i := 0
	for layer: int in 4:
		for turn: int in 3:
			var ring := TorusMesh.new()
			ring.inner_radius = 0.205 + turn * 0.032
			ring.outer_radius = ring.inner_radius + 0.034
			ring.rings = 40
			ring.ring_segments = 10
			var part := MeshInstance3D.new()
			part.mesh = ring
			part.material_override = skin
			part.position = Vector3(0.008 * sin(i * 3.1), 0.019 + layer * 0.034, 0.008 * cos(i * 2.3))
			part.rotation = Vector3(0.02 * sin(i * 1.7), 0, 0.02 * cos(i * 4.1))
			home.add_child(part)
			i += 1
	for k: int in 3:
		var a := k * TAU / 3 + 0.4
		var tie := _box(home, Vector3(cos(a) * 0.255, 0.072, sin(a) * 0.255), Vector3(0.115, 0.15, 0.012), Kit.iron())
		tie.rotation.y = -a
	# Bare copper at the cut end.
	var tail := _rod(home, Vector3(0.31, 0.06, 0.12), 0.013, 0.2, skin)
	tail.rotation = Vector3(PI / 2, 0.25, 0)
	var copper := _rod(home, Vector3(0.337, 0.06, 0.225), 0.006, 0.05, Props.plain(Color(0.62, 0.3, 0.15), 0.35, 0.9))
	copper.rotation = Vector3(PI / 2, 0.25, 0)


func _box(home: Node3D, at: Vector3, size: Vector3, finish: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = finish
	part.position = at
	home.add_child(part)
	return part


func _rod(home: Node3D, at: Vector3, radius: float, height: float, finish: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 1
	part.mesh = mesh
	part.material_override = finish
	part.position = at
	home.add_child(part)
	return part


# ---- rules ---------------------------------------------------------------

func reset() -> void:
	for id: String in loads:
		var load_: Dictionary = loads[id]
		load_.at = LOADS[id].home
		load_.yaw = LOADS[id].yaw
		load_.banked = false
		load_.holders = []
	_apply(true)


func begin() -> void:
	reset()
	_share()


func held(player: Node) -> String:
	for id: String in loads:
		if player and player.get("peer_id") in loads[id].holders:
			return id
	return ""


func target(player: CharacterBody3D) -> String:
	if not player or player.get("travelling") or not held(player).is_empty():
		return ""
	var camera: Camera3D = player.get_node("Camera")
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - camera.global_basis.z * REACH, 3)
	var hit: Object = get_world_3d().direct_space_state.intersect_ray(query).get("collider")
	for id: String in loads:
		if hit and loads[id].node == hit and not loads[id].banked and loads[id].holders.size() < 2:
			return id
	return ""


func prompt(player: CharacterBody3D) -> String:
	var id := held(player)
	if not id.is_empty():
		return "HAUL_ALONE" if loads[id].holders.size() < 2 and player.position.z < 43.0 else "HAUL_DOWN"
	id = target(player)
	if id.is_empty():
		return ""
	return tr("HAUL_TAKE" if loads[id].holders.is_empty() else "HAUL_HELP") % tr(LOADS[id].title)


func grab(player: CharacterBody3D) -> bool:
	# Host: a free hand on a load in front of him.
	var id := target(player)
	if id.is_empty() or not multiplayer.is_server():
		return false
	loads[id].holders.append(player.get("peer_id"))
	player.set("light_on", false)
	_share()
	_cue.rpc(loads[id].at)
	if loads[id].holders.size() == 1 and _players.get_child_count() > 1:
		_boys.remark(player.get("peer_id"), "BOY_HEAVY", 0.5)
	return true


func release(peer: int) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return
	for id: String in loads:
		if peer in loads[id].holders:
			loads[id].holders.erase(peer)
			var player := _players.get_node_or_null(str(peer))
			if player:
				player.set("burden", 0)
			if loads[id].holders.is_empty():
				_settle(id)
			_share()
			_cue.rpc(loads[id].at)


func _settle(id: String) -> void:
	# Down to whatever floor is below.
	var at: Vector3 = loads[id].at
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 5.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		loads[id].at.y = hit.position.y


func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or _trip.finished:
		return
	var moved := false
	for id: String in loads:
		var one: Dictionary = loads[id]
		if one.holders.is_empty() or one.banked:
			continue
		var crew: Array = []
		for peer: int in one.holders.duplicate():
			var player: CharacterBody3D = _players.get_node_or_null(str(peer))
			if player:
				crew.append(player)
			else:
				one.holders.erase(peer)
		if crew.is_empty():
			_settle(id)
			_share()
			continue
		if crew.size() == 2 and crew[0].position.distance_to(crew[1].position) > TETHER:
			release((crew[1] if crew[0].get("travelling") else crew[0] if crew[1].get("travelling") else crew[1]).get("peer_id"))
			continue
		var before: Vector3 = one.at
		if crew.size() == 2:
			var a: Vector3 = crew[0].position
			var b: Vector3 = crew[1].position
			one.at = one.at.lerp((a + b) / 2 + Vector3.UP * (0.74 - LOADS[id].grip), 1.0 - exp(-12.0 * delta))
			# Arms are only so long: the two keep to their ends of the load.
			if not crew[0].get("travelling") and not crew[1].get("travelling"):
				var apart := Vector3(b.x - a.x, 0, b.z - a.z)
				var span: float = LOADS[id].size.x + 0.62
				var slack: float = apart.length() - clampf(apart.length(), span - 0.16, span)
				var shift := apart.normalized() * clampf(slack / 2, -2.0 * delta, 2.0 * delta)
				if absf(slack) > 0.005:
					crew[0].move_and_collide(shift)
					crew[1].move_and_collide(-shift)
			var way := b - a
			one.yaw = lerp_angle(one.yaw, atan2(way.x, way.z) - PI / 2, 1.0 - exp(-8.0 * delta))
		else:
			var feet: Vector3 = crew[0].position
			var pull: Vector3 = feet - one.at
			var flat := Vector2(pull.x, pull.z)
			if flat.length() > 0.78:
				var step := flat.normalized() * (flat.length() - 0.78)
				one.at += Vector3(step.x, 0, step.y)
				one.yaw = lerp_angle(one.yaw, atan2(flat.x, flat.y) - PI / 2, 1.0 - exp(-4.0 * delta))
			one.at.y = lerpf(one.at.y, feet.y + (0.0 if feet.y < 0.2 or feet.y > 3.9 else -0.25), 1.0 - exp(-10.0 * delta))
			_scrape += Vector2(one.at.x - before.x, one.at.z - before.z).length()
			if _scrape > 0.55:
				_scrape = 0
				_drag.rpc(one.at)
		for player: CharacterBody3D in crew:
			player.set("burden", crew.size())
			player.set("light_on", false)
		if one.at.z >= 43.0 and one.at.y >= 3.7:
			one.banked = _trip.departed
			if one.banked:
				for player: CharacterBody3D in crew:
					player.set("burden", 0)
				one.holders = []
				_share()
		moved = moved or before != one.at
	_beat += delta
	if moved and _beat > 0.035:
		_beat = 0
		var places := {}
		for id: String in loads:
			if not loads[id].holders.is_empty():
				places[id] = [loads[id].at, loads[id].yaw]
		_places.rpc(places)


func rows() -> Dictionary:
	var found := {}
	for id: String in loads:
		if loads[id].banked:
			found[LOADS[id].title] = LOADS[id].price
	return found


# ---- everyone ------------------------------------------------------------

func _pack() -> Dictionary:
	var pack := {}
	for id: String in loads:
		pack[id] = [loads[id].at, loads[id].yaw, loads[id].holders, loads[id].banked]
	return pack


func _share() -> void:
	_state.rpc(_pack())


func send_state(id: int) -> void:
	_state.rpc_id(id, _pack())


@rpc("authority", "call_local", "reliable")
func _state(pack: Dictionary) -> void:
	for id: String in pack:
		var one: Dictionary = loads[id]
		one.at = pack[id][0]
		one.yaw = pack[id][1]
		one.holders = pack[id][2].duplicate()
		one.banked = pack[id][3]
	_apply(false)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _places(places: Dictionary) -> void:
	for id: String in places:
		loads[id].at = places[id][0]
		loads[id].yaw = places[id][1]


func _apply(at_once: bool) -> void:
	for id: String in loads:
		var one: Dictionary = loads[id]
		one.node.visible = not one.banked
		one.shape.set_deferred("disabled", one.banked)
		if at_once or one.holders.is_empty():
			one.tilt = 0.0
			one.node.position = one.at
			one.node.rotation = Vector3(0, one.yaw, 0)


@rpc("authority", "call_local", "reliable")
func _cue(at: Vector3) -> void:
	Soundscape.once(self, load("res://assets/sfx/thing_lid.wav"), at, -9.0, 0.72)


@rpc("authority", "call_local", "unreliable")
func _drag(at: Vector3) -> void:
	Soundscape.once(self, load("res://assets/sfx/haul_drag.wav"), at, -11.0, randf_range(0.92, 1.08))


func _process(delta: float) -> void:
	var busy := {}
	for id: String in loads:
		var one: Dictionary = loads[id]
		if one.holders.is_empty():
			continue
		var node: Node3D = one.node
		# One boy lifts the near end and drags the far one along the floor.
		var half: Vector3 = LOADS[id].size / 2
		one.tilt = move_toward(one.tilt, 0.6 if one.holders.size() == 1 else 0.0, delta * 1.8)
		var yaw := lerp_angle(node.rotation.y, one.yaw, 1.0 - exp(-14.0 * delta))
		var lift := Basis(Vector3.UP, yaw) * Vector3(half.x * (cos(one.tilt) - 1.0), half.x * sin(one.tilt), 0)
		node.position = node.position.lerp(one.at + lift, 1.0 - exp(-22.0 * delta))
		node.rotation = Vector3(0, yaw, one.tilt)
		for i: int in one.holders.size():
			busy[one.holders[i]] = true
			var player := _players.get_node_or_null(str(one.holders[i]))
			if not player:
				continue
			# Both hands on the handle at his end.
			var end := signf(node.to_local(player.global_position).x)
			var side: Vector3 = node.global_basis.z * LOADS[id].spread
			var grip: Vector3 = node.to_global(Vector3(end * half.x, LOADS[id].grip, 0))
			if side.dot(player.get("_figure").global_basis.x) < 0:
				side = -side
			player.get("_figure").grips = [grip + side, grip - side] as Array[Vector3]
			player.get("_figure").dragging = one.holders.size() == 1
	for player: Node in _players.get_children():
		if not busy.has(player.get("peer_id")) and not player.get("_figure").grips.is_empty():
			player.get("_figure").grips = [] as Array[Vector3]
