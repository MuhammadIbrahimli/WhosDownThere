extends Node3D
# One more among you. He looks like one of the boys and repeats that boy's real movements a little later.
# The host leads him along the walked path, everyone sees the same figure.

const Schoolboy = preload("res://scripts/player/schoolboy.gd")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const BEAM = preload("res://assets/decals/beam.png")
enum Stage { ABSENT, HERE, GONE }
# What gives him away besides the delay and the missing breath in the cold air. One per visit.
enum Mark { NO_PACK, SILENT, NO_TORCH, STARES }
enum Reply { NOTHING, ECHO, NEXT }
const GAP := 1.5
const PACE := 5.0
const TRACK := 46.0
const ASKING := 4.5
const PROOF := 1.5
const PAUSE := 25.0
# Dry corners where somebody led away finds himself: gym, classroom, canteen, far bunks.
const FAR := [Vector3(-13.2, 0.03, 6.5), Vector3(-12.0, 0.03, 29.2), Vector3(9.9, 0.03, 9.0), Vector3(-15.2, 0.03, 16.0)]

var stage := Stage.ABSENT
var who := 0
var look := 0
var mark := Mark.NO_PACK
var reply := Reply.NOTHING
var delay := 1.4
var comes := false
var due := 120.0
var doubt: Dictionary = {}
var _calm_until := 0.0
var _trails: Dictionary = {}
var _poses: Dictionary = {}
var _clock := 0.0
var _beat := 0.0
var _way := 0.0
var _aside := Vector3.ZERO
var _lean := 0.4
var _stride := 0.0
var _barred := 0.0
var _pressed := 0.0
var _goal: Array = [Vector3.ZERO, 0.0, 0.0, false, false]
var _figure: Node3D
var _boy: Schoolboy
var _lamp: SpotLight3D
var _solid := AnimatableBody3D.new()
var _shape := CollisionShape3D.new()
@onready var _players: Node3D = $"../Players"
@onready var _noise: Node = $"../NoiseSystem"
@onready var _things: Node = $"../Things"
@onready var _works: Node = $"../Works"
@onready var _trip: Node = $"../Expedition"
@onready var _boys: Node = $"../Boys"


func _ready() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.27
	capsule.height = 1.7
	_shape.shape = capsule
	_shape.position.y = 0.88
	_shape.disabled = true
	_solid.sync_to_physics = false
	_solid.collision_layer = 4
	_solid.collision_mask = 0
	_solid.add_child(_shape)
	add_child(_solid)


func begin(round_seed: int) -> void:
	reset()
	_show_all.rpc(Stage.ABSENT)
	var rng := RandomNumberGenerator.new()
	rng.seed = round_seed ^ 0x17f0
	comes = rng.randf() < 0.85
	due = rng.randf_range(75.0, 190.0)
	mark = rng.randi_range(0, 3) as Mark
	reply = rng.randi_range(0, 2) as Reply
	# In company he may lag more: there are others to look at.
	delay = rng.randf_range(0.9, 2.1)
	_lean = 0.45 if rng.randf() < 0.5 else -0.45


func reset() -> void:
	comes = false
	who = 0
	doubt = {}
	_clock = 0
	_calm_until = 0
	_trails.clear()
	_poses.clear()
	_show(Stage.ABSENT)


func here() -> bool:
	return stage == Stage.HERE


func crew() -> int:
	return _players.get_child_count()


# ---- host: remembering and following -------------------------------------

func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or not _noise.plan or _trip.finished:
		return
	_clock += delta
	_remember()
	_judge(delta)
	match stage:
		Stage.ABSENT:
			if comes and _noise.elapsed >= due and not _noise.talk.speaker:
				_arrive()
		Stage.HERE:
			_follow(delta)
			_beat += delta
			if _beat >= 0.04:
				_beat = 0
				_move.rpc(_goal)


func _remember() -> void:
	for player: CharacterBody3D in _players.get_children():
		var id: int = player.get("peer_id")
		var trail: Array = _trails.get_or_add(id, [])
		if trail.is_empty() or trail[-1][0].distance_to(player.position) > 3.0:
			# A new visit or a jump: the old path no longer leads here.
			trail.clear()
			trail.append([player.position, 0.0, _clock])
		elif trail[-1][0].distance_to(player.position) > 0.05:
			trail.append([player.position, trail[-1][1] + trail[-1][0].distance_to(player.position), _clock])
			while trail[-1][1] - trail[0][1] > TRACK and (id != who or trail[0][1] < _way - 6.0):
				trail.pop_front()
		var poses: Array = _poses.get_or_add(id, [])
		poses.append([_clock, player.get("heading"), player.get("pitch"), player.get("crouched"), player.get("light_on")])
		while poses[0][0] < _clock - delay - 0.1:
			poses.pop_front()
	for id: int in _trails.keys():
		if not _players.has_node(str(id)):
			_trails.erase(id)
			_poses.erase(id)


func watched(at: Vector3, near: float = 3.0) -> bool:
	# Would anybody notice something changing in this place?
	for player: CharacterBody3D in _players.get_children():
		var camera: Camera3D = player.get_node("Camera")
		var eye := camera.global_position
		var way := at + Vector3.UP * 1.2 - eye
		if way.length() < near:
			return true
		if way.length() < 24 and -camera.global_basis.z.dot(way.normalized()) > 0.3 and not _noise._blocked(eye, at + Vector3.UP * 1.2):
			return true
	return false


func _arrive() -> void:
	var ids: Array = _trails.keys()
	ids.shuffle()
	for id: int in ids:
		var player: CharacterBody3D = _players.get_node(str(id))
		var trail: Array = _trails[id]
		if player.get("travelling") or player.position.y > 0.6 or player.position.z > 31.0:
			continue
		var start: float = trail[-1][1] - 5.5
		if start < trail[0][1]:
			continue
		var at: Vector3 = _point(trail, start)
		if at.z > 31.0 or watched(at):
			continue
		_way = start
		_aside = Vector3.ZERO
		_stride = 0
		_goal = [at, player.get("heading"), 0.0, false, false]
		_enter.rpc(id, player.get("slot"), mark)
		_works.lend()
		_noise.talk.asked.erase("COUNT")
		return


func _point(trail: Array, way: float) -> Vector3:
	var low := 0
	var high := trail.size() - 1
	while high - low > 1:
		var middle := (low + high) / 2
		if trail[middle][1] <= way:
			low = middle
		else:
			high = middle
	var span: float = trail[high][1] - trail[low][1]
	return trail[low][0].lerp(trail[high][0], clampf((way - trail[low][1]) / span, 0, 1) if span > 0 else 0.0)


func _follow(delta: float) -> void:
	if not _trails.has(who) or _trails[who].size() < 2:
		# His double has left or was carried off: he lingers until nobody looks, then there is nobody.
		if not watched(_goal[0], 1.0):
			_show_all.rpc(Stage.ABSENT)
			due = _noise.elapsed + 40.0
			_works.lend(false)
		return
	var trail: Array = _trails[who]
	if _way > trail[-1][1] or _way < trail[0][1]:
		_way = clampf(_way, trail[0][1], trail[-1][1])
	var limit: float = trail[-1][1] - GAP
	var newest := trail.size() - 1
	while newest > 0 and trail[newest][2] > _clock - delay:
		newest -= 1
	limit = minf(limit, trail[newest][1])
	var before: Vector3 = _goal[0]
	var gap := _nearest(before)
	var ahead := _way
	if gap < 1.0:
		# Somebody walks into him: he gives way along his own steps, to the side that is free.
		var onward := _nearest(_point(trail, minf(_way + 0.4, trail[-1][1]))) > _nearest(_point(trail, maxf(_way - 0.4, trail[0][1])))
		ahead = minf(limit, _way + PACE * delta) if onward and limit > _way else maxf(trail[0][1], _way - 2.5 * delta)
	elif limit > _way:
		ahead = minf(limit, _way + PACE * delta)
		if _nearest(_point(trail, ahead)) < 0.85 and _nearest(_point(trail, ahead)) < gap:
			ahead = _way
	if ahead > _way and _stopped_by_door(_point(trail, _way), _point(trail, minf(ahead + 0.5, trail[-1][1])), delta):
		ahead = _way
	_way = ahead
	var at := _point(trail, _way)
	var dir := _point(trail, minf(_way + 0.3, trail[-1][1])) - _point(trail, maxf(_way - 0.3, trail[0][1]))
	dir.y = 0
	var want := Vector3.ZERO
	if dir.length() > 0.1 and at.y < 0.4:
		want = dir.normalized().cross(Vector3.UP) * _lean
	_aside = _elbow_room(at, _aside.move_toward(want, delta * 0.6))
	at += _aside
	if before.distance_to(at) < 1.0:
		at = before.move_toward(at, 6.0 * delta)
	var pose: Array = _poses[who][0]
	var ducked: bool = pose[3] or (at.y > 0.4 and at.y < 3.9) or at.z > 33.0 and at.y < 0.4
	_goal = [at, lerp_angle(_goal[1], pose[1], 1.0 - exp(-16.0 * delta)), pose[2], ducked, pose[4] and mark != Mark.NO_TORCH]
	_solid.position = at
	# A wall of a person must never lock anybody in.
	_pressed = _pressed + delta if _nearest(at) < 0.62 else 0.0
	_shape.disabled = _pressed > 0.5 or at.y > 0.4 and at.y < 3.9
	_stride += Vector2(at.x - before.x, at.z - before.z).length()
	if _stride > (0.52 if ducked else 0.78):
		_stride = 0
		if mark != Mark.SILENT:
			_noise._play_noise.rpc(at + Vector3.UP * 0.1, 2 if ducked else 0, -13.0 if ducked else -11.0)


func _nearest(at: Vector3) -> float:
	var best := 99.0
	for player: CharacterBody3D in _players.get_children():
		best = minf(best, player.position.distance_to(at))
	return best


func _elbow_room(at: Vector3, aside: Vector3) -> Vector3:
	# As much of the step aside as the walls leave.
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	query.shape = ball
	query.collision_mask = 1
	for part: int in range(10, 0, -1):
		var way := aside * part / 10.0
		var free := true
		for height: float in [0.45, 1.3]:
			query.transform = Transform3D(Basis.IDENTITY, at + way + Vector3.UP * height)
			free = free and get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
		if free:
			return way
		if way.length() < 0.03:
			break
	return Vector3.ZERO


func _stopped_by_door(from: Vector3, to: Vector3, delta: float) -> bool:
	# A door shut behind you does not stop him for long.
	var index: int = _works.shut_between(from, to)
	if index < 0:
		_barred = 0
		return false
	_barred += delta
	if _barred > 1.4:
		_barred = 0
		_works.let_in(index)
	return true


# ---- host: who are you? --------------------------------------------------

func aimed(player: CharacterBody3D, reach: float = 3.2, strict: float = 0.93) -> int:
	# Peer id of the boy in front of the camera, -1 for the extra one, 0 for nobody.
	var camera: Camera3D = player.get_node("Camera")
	var eye := camera.global_position
	var best := 0
	var score := strict
	var spots := {}
	for other: CharacterBody3D in _players.get_children():
		if other != player:
			spots[other.get("peer_id")] = other.position + Vector3.UP * (0.8 if other.get("crouched") else 1.25)
	if here() and _figure:
		spots[-1] = _figure.position + Vector3.UP * (0.8 if _goal[3] else 1.25)
	for id: int in spots:
		var way: Vector3 = spots[id] - eye
		var aim := -camera.global_basis.z.dot(way.normalized())
		if way.length() < reach and aim > score and not _noise._blocked(eye, spots[id]):
			best = id
			score = aim
	return best


func looks_like(id: int) -> int:
	# Slot whose clothes this boy wears.
	if id == -1:
		return look
	var player := _players.get_node_or_null(str(id))
	return player.get("slot") if player else 0


func needed() -> int:
	return 1 if crew() < 3 else 2


func may_ask(player: CharacterBody3D) -> bool:
	return doubt.is_empty() and _noise.elapsed >= _calm_until and player.position.y < 2.0 and not _trip.finished


func ask(player: CharacterBody3D) -> void:
	if not multiplayer.is_server() or not may_ask(player):
		return
	var target := aimed(player)
	if not target:
		return
	doubt = {"target": target, "asker": player.get("peer_id"), "until": _clock + ASKING, "held": 0.0}
	_boys.say(player.get("peer_id"), "BOY_WHO")


func _judge(delta: float) -> void:
	if doubt.is_empty():
		return
	var lit := 0
	for player: CharacterBody3D in _players.get_children():
		if player.get("peer_id") != doubt.target and player.get("light_on") and aimed(player, 9.0, 0.9) == doubt.target:
			lit += 1
	if lit >= needed():
		doubt.held += delta
	if doubt.held >= PROOF:
		_verdict()
	elif _clock > doubt.until:
		if doubt.held <= 0 and needed() > 1:
			_boys.note("HINT_SHINE")
		doubt = {}


func _verdict() -> void:
	var target: int = doubt.target
	var asker: int = doubt.asker
	doubt = {}
	_calm_until = _noise.elapsed + PAUSE
	if target == -1:
		_found.rpc(_goal[0])
		_works.lend(false)
		_trip.reveal("watch", _goal[0] + Vector3(0, 0.12, 0))
		_boys.later(asker, "BOY_GONE", 4.2)
		return
	var friend: CharacterBody3D = _players.get_node_or_null(str(target))
	if not friend:
		return
	if not here():
		_boys.say(target, "BOY_ME")
		return
	# The wrong one. It goes dark, and when it is light again he is not here any more.
	_boys.later(asker, "BOY_OOPS", 2.6)
	_dark.rpc()
	if _things.power:
		_things.power = false
		_things._share()
	for player: CharacterBody3D in _players.get_children():
		player.set("light_on", false)
	$"../Haul".release(target)
	friend.call("stop_travel")
	friend.position = far_from(friend.position)
	friend.velocity = Vector3.ZERO
	_boys.note("LOST_ALONE", target)


func far_from(at: Vector3) -> Vector3:
	var best: Vector3 = FAR[0]
	for spot: Vector3 in FAR:
		if spot.distance_to(at) > best.distance_to(at):
			best = spot
	return best


func outcome() -> Dictionary:
	# For the report at the garages. Unnoticed, he comes up in somebody's place.
	var double := _players.get_node_or_null(str(who))
	return {"extra": stage, "look": look, "lost": who if here() and double else 0}


# ---- everyone ------------------------------------------------------------

func send_state(id: int) -> void:
	if here():
		_enter.rpc_id(id, who, look, mark)


@rpc("authority", "call_local", "reliable")
func _enter(id: int, slot: int, sign: int) -> void:
	who = id
	look = slot
	mark = sign as Mark
	_show(Stage.HERE)


@rpc("authority", "call_local", "reliable")
func _show_all(value: int) -> void:
	_show(value as Stage)


func _show(value: Stage) -> void:
	stage = value
	if _figure:
		_figure.queue_free()
		_figure = null
	_shape.set_deferred("disabled", value != Stage.HERE)
	if value != Stage.HERE:
		return
	_figure = Node3D.new()
	add_child(_figure)
	_figure.position = _goal[0]
	_figure.visible = multiplayer.is_server()
	_boy = Schoolboy.new()
	_figure.add_child(_boy)
	_boy.setup(look, false)
	# The only one whose breath does not show in the cold.
	_boy.warm = false
	# A player's torch passes through his own body only, never through the double's.
	for part: String in _boy.parts:
		_boy.parts[part].layers = 1 << 6
	if mark == Mark.NO_PACK:
		_boy.parts["Pack"].hide()
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(0.9, 0.95, 1)
	_lamp.light_projector = BEAM
	_lamp.light_volumetric_fog_energy = 1.6
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.03
	_lamp.spot_range = 16
	_lamp.light_energy = 10.5
	_lamp.spot_attenuation = 1.1
	_lamp.spot_angle = 27
	_lamp.spot_angle_attenuation = 0.2
	_figure.add_child(_lamp)


@rpc("authority", "call_local", "unreliable_ordered", 3)
func _move(goal: Array) -> void:
	_goal = goal
	if _figure and not _figure.visible:
		_figure.position = goal[0]
		_figure.visible = true


func _process(delta: float) -> void:
	if not _figure or not _figure.visible:
		return
	var at: Vector3 = _goal[0]
	_figure.position = at if _figure.position.distance_to(at) > 2.5 else _figure.position.lerp(at, 1.0 - exp(-20.0 * delta))
	_figure.rotation.y = lerp_angle(_figure.rotation.y, float(_goal[1]) + PI, 1.0 - exp(-18.0 * delta))
	_boy.animate(delta, _goal[3], _goal[2], _goal[4])
	_lamp.visible = _goal[4]
	_lamp.position = Vector3(-0.2, 0.78 if _goal[3] else 1.4, 0.45)
	_lamp.rotation = Vector3(float(_goal[2]), PI, 0)
	if mark == Mark.STARES:
		_stare(delta)


func _stare(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var best: Vector3 = camera.global_position if camera else Vector3.INF
	if best.distance_to(_figure.position) < 9.0:
		_boy.gaze(best, delta)


@rpc("authority", "call_local", "reliable")
func _found(at: Vector3) -> void:
	# Lamps and torches fail together; when they are back there is a wristwatch on the floor.
	var turn := create_tween()
	_dark()
	turn.tween_interval(0.3)
	turn.tween_callback(_show.bind(Stage.GONE))
	for i: int in 5:
		turn.tween_interval(0.5)
		turn.tween_callback(Soundscape.once.bind(self, load("res://assets/sfx/step_wet_%d.wav" % (i % 4 + 1)), at + Vector3(0, 0.1, 0.8 * i), -8.0 - i * 1.5, 0.92))


@rpc("authority", "call_local", "reliable")
func _dark() -> void:
	Soundscape.once(self, load("res://assets/sfx/dread_drop.wav"), get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.ZERO, -7.0)
	var lamps := get_tree().get_nodes_in_group("mains")
	for lamp: Node in lamps:
		lamp.set_live(false)
	for player: Node in _players.get_children():
		player.call("black_out", 2.4)
	var turn := create_tween()
	turn.tween_interval(2.4)
	turn.tween_callback(func() -> void:
		for lamp: Node in lamps:
			lamp.set_live(_things.power))
