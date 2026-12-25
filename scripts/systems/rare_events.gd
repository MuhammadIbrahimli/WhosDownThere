extends Node3D
# Rare things nobody can explain. The host picks the moment, everyone sees the same.

const Plan = preload("res://scripts/encounters/event_plan.gd")
const Props = preload("res://scripts/rooms/event_props.gd")
const Sleep = preload("res://scripts/encounters/sleeper_state.gd")
const Schoolboy = preload("res://scripts/player/schoolboy.gd")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const SLAM := preload("res://assets/sfx/slam.wav")
const CLINK := preload("res://assets/sfx/cup.wav")
const PHONE := Vector3(5.62, 0.9, 16.75)
const BLUE := Vector3(-2.0, 1.1, 26.1)
const DISHES := Vector3(8.2, 0.8, 8.6)
const WATER := Vector3(-8.5, -1.3, -4.0)
# Far ends of the two long corridors.
const ENDS := [Vector3(0.35, 0, 14.75), Vector3(-0.4, 0, 27.2), Vector3(-8.2, 0, 11.2), Vector3(-8.7, 0, 32.4)]

var props := Props.new()
var plan: Plan
var occurred := 0
var dialogue_active := false
var ringing := 0.0
var _voice_until := -1.0
var _motion: Tween
var _sound := AudioStreamPlayer3D.new()
var _figure: Node3D
var _seen := 0.0
var _still := 0.0
var _walked := 0.0
var _spots: Dictionary[int, Vector3] = {}
var _end := 0
@onready var _noise: Node = get_parent()
@onready var _players: Node3D = $"../../Players"


func _ready() -> void:
	add_child(props)
	add_child(_sound)
	_sound.bus = &"World"
	_sound.max_distance = 16
	_sound.unit_size = 3
	_sound.volume_db = -8


func reset() -> void:
	plan = null
	dialogue_active = false
	_voice_until = -1
	ringing = 0
	_walked = 0
	_still = 0
	_spots.clear()
	restore(0)


func voice_activity() -> void:
	_voice_until = _noise.elapsed + 1.0


func _physics_process(delta: float) -> void:
	if ringing > 0:
		ringing -= delta
	_watch_figure(delta)
	if not plan or plan.pending.is_empty() or not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or not _noise.is_physics_processing():
		return
	var busy: bool = dialogue_active or not _noise.talk.line.is_empty() or _noise.elapsed < _voice_until or _noise.stage != Sleep.Stage.ASLEEP or _noise.alarmed
	var event := plan.approach(_noise.elapsed, _possible(delta), busy)
	if event != Plan.Event.NONE:
		var spot := _place(event)
		_fire.rpc(event, spot)
		if event not in [Plan.Event.BLINK, Plan.Event.PHONE] and _players.get_child_count() > 1:
			$"../../Boys".anyone("BOY_HEARD", _players.get_child(0).position, 1.6)


func _possible(delta: float) -> int:
	var bits := 0
	var walked := false
	var things := $"../../Things"
	for player: CharacterBody3D in _players.get_children():
		var eye: Vector3 = player.get_node("Camera").global_position
		if eye.y > 2.4:
			continue
		var at := player.position
		for pair: Array in [[Plan.Event.DOOR, Props.DOOR + Vector3.LEFT * 0.08], [Plan.Event.CUP, Props.TOP]]:
			var target: Vector3 = pair[1]
			var clear := absf(eye.z - target.z) > 0.9 or absf(eye.x - target.x) > 1.0
			if clear and eye.distance_to(target) < 4.5 and not _noise._blocked(eye, target):
				bits |= pair[0]
		walked = walked or Vector2(player.velocity.x, player.velocity.z).length() > 0.8
		if not things.door_open and eye.distance_to(BLUE) < 7.0 and absf(eye.x) < 1.8:
			bits |= Plan.Event.KNOCK
		if things.power:
			bits |= Plan.Event.BLINK
		if at.distance_to(PHONE) < 12.0 and at.z > 6.0:
			bits |= Plan.Event.PHONE
		if at.y > -1.0 and $"../../Works".draught(at) >= 0:
			bits |= Plan.Event.DRAFT
		var far := at.distance_to(DISHES)
		if far > 5.0 and far < 11.0 and at.z < 17.0 and at.z > 0.0:
			bits |= Plan.Event.DISHES
		if $"../../Depth".flooded() and at.distance_to(WATER) < 11.0 and at.z > 1.6 and at.x < -7.4:
			bits |= Plan.Event.SPLASH
		var ahead: Vector3 = -player.get_node("Camera").global_basis.z
		for i: int in ENDS.size():
			var way: Vector3 = ENDS[i] + Vector3.UP * 1.3 - eye
			if absf(at.x - ENDS[i].x) < 1.8 and way.length() > 10.5 and way.length() < 14.0 and ahead.dot(way.normalized()) > 0.9 and not _noise._blocked(eye, ENDS[i] + Vector3.UP * 1.3) and _alone(ENDS[i]):
				bits |= Plan.Event.FIGURE
				_end = i
	# Somebody keeps walking for a moment after you have stopped.
	if walked:
		_walked = minf(_walked + delta, 4.0)
		_still = 0
	else:
		_still += delta
		if _still > 0.25 and _still < 0.6 and _walked > 2.5 and _players.get_child_count() > 0:
			var one: CharacterBody3D = _players.get_child(0)
			if one.position.y < 1.0 and minf(absf(one.position.x), absf(one.position.x + 8.5)) < 1.8 and one.position.z > 6.0 and one.position.z < 27.0:
				bits |= Plan.Event.STEPS
		elif _still > 0.6:
			_walked = 0
	return bits


func _alone(spot: Vector3) -> bool:
	for player: CharacterBody3D in _players.get_children():
		if player.position.distance_to(spot) < 7.0:
			return false
	return true


func _place(event: int) -> Vector3:
	match event:
		Plan.Event.FIGURE:
			return ENDS[_end]
		Plan.Event.STEPS:
			var one: CharacterBody3D = _players.get_child(0)
			var back := signf(cos(one.get("heading"))) * 4.6
			return Vector3(-8.5 if one.position.x < -5.0 else 0.0, 0.1, clampf(one.position.z + (back if absf(back) > 1 else 4.6), 5.6, 27.6))
		Plan.Event.DRAFT:
			for player: CharacterBody3D in _players.get_children():
				var leaf: int = $"../../Works".draught(player.position)
				if leaf >= 0:
					return Vector3(leaf, 0, 0)
			return Vector3(-1, 0, 0)
	return Vector3.ZERO


@rpc("authority", "call_remote", "reliable")
func restore(mask: int) -> void:
	if _motion:
		_motion.kill()
	_sound.stop()
	occurred = mask
	props.restore(mask)
	if _figure:
		_figure.queue_free()
		_figure = null
	for lamp: Node in get_tree().get_nodes_in_group("mains") if is_inside_tree() else []:
		lamp.set_live($"../../Things".power)


@rpc("authority", "call_local", "reliable")
func _fire(event: int, at: Vector3 = Vector3.ZERO) -> void:
	if occurred & event:
		return
	occurred |= event
	_motion = create_tween()
	_motion.tween_interval(0.01)
	match event:
		Plan.Event.DOOR:
			_motion.tween_property(props.hinge, "rotation:y", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_motion.tween_callback(_hit.bind(Props.DOOR, SLAM, "EVENT_SLAM"))
			_motion.tween_property(props.hinge, "rotation:y", -0.036, 0.05)
			_motion.tween_property(props.hinge, "rotation:y", 0.0, 0.08)
		Plan.Event.CUP:
			_motion.tween_method(props.drop_at, 0.0, 0.73, 0.73)
			_motion.tween_callback(_hit.bind(Props.FLOOR, CLINK, "EVENT_CUP"))
			_motion.tween_method(props.drop_at, 0.73, 1.22, 0.49)
			_motion.tween_callback(props.restore.bind(occurred))
		Plan.Event.STEPS:
			for i: int in 3:
				_motion.tween_callback(func() -> void: Soundscape.once(self, load("res://assets/sfx/step_concrete_%d.wav" % (i + 1)), at, -11 - i, 0.86))
				_motion.tween_interval(0.56 + i * 0.07)
		Plan.Event.KNOCK:
			_motion.tween_callback(_hit.bind(BLUE, load("res://assets/sfx/thing_knock.wav"), "THING_ANSWERED"))
		Plan.Event.BLINK:
			_motion.tween_callback(_lights.bind(false))
			_motion.tween_interval(3.6)
			_motion.tween_callback(_lights.bind(true))
		Plan.Event.DRAFT:
			if multiplayer.is_server() and at.x >= 0:
				$"../../Works".slam(int(at.x))
		Plan.Event.DISHES:
			for gap: float in [0.5, 1.7, 0.1]:
				_motion.tween_callback(_hit.bind(DISHES, CLINK, "EVENT_DISHES"))
				_motion.tween_interval(gap)
		Plan.Event.SPLASH:
			for i: int in 4:
				_motion.tween_callback(_hit.bind(WATER + Vector3(0, 0, -i * 0.8), load("res://assets/sfx/step_wet_%d.wav" % (i % 4 + 1)), "EVENT_SPLASH"))
				_motion.tween_interval(0.85)
		Plan.Event.PHONE:
			ringing = 13.0
			for i: int in 4:
				_motion.tween_callback(_ring)
				_motion.tween_interval(3.2)
		Plan.Event.FIGURE:
			_seen = 0
			_figure = Node3D.new()
			add_child(_figure)
			var body := Schoolboy.new()
			_figure.add_child(body)
			body.setup(3, false)
			for part: MeshInstance3D in body.parts.values():
				part.layers = 1
				part.material_override = preload("res://scripts/rooms/props.gd").plain(Color(0.012, 0.012, 0.014), 1.0)
			body.pose.lids = 1.0
			_figure.position = at
			_figure.rotation.y = PI if _end % 2 else 0.0


func _lights(on: bool) -> void:
	for lamp: Node in get_tree().get_nodes_in_group("mains"):
		lamp.set_live(on and $"../../Things".power)


func _ring() -> void:
	if ringing > 0:
		_hit(PHONE, load("res://assets/sfx/thing_ring.wav"), "EVENT_RING")


func answer_phone() -> void:
	# Host: somebody lifted the receiver of a line that was cut long ago.
	if ringing > 0:
		_answered.rpc()


@rpc("authority", "call_local", "reliable")
func _answered() -> void:
	ringing = 0
	_sound.stop()
	var pause := create_tween()
	pause.tween_interval(1.1)
	pause.tween_callback(func() -> void: _noise.get_node("Presentation").say("EVENT_LINE", PHONE, 5.5))


func _watch_figure(delta: float) -> void:
	# It stands only while it is far away and nobody has looked at it properly.
	if not _figure:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var way := _figure.global_position + Vector3.UP * 1.3 - camera.global_position
	if way.length() < 60 and -camera.global_basis.z.dot(way.normalized()) > 0.86:
		_seen += delta
	if _seen < 1.15 and way.length() > 8.0:
		return
	_figure.queue_free()
	_figure = null
	if $"../../Things".power:
		var blink := create_tween()
		blink.tween_callback(_lights.bind(false))
		blink.tween_interval(0.5)
		blink.tween_callback(_lights.bind(true))


func _hit(at: Vector3, clip: AudioStream, key: String) -> void:
	_sound.position = at
	_sound.stream = clip
	_sound.play()
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(at) < _sound.max_distance:
		_noise.get_node("Presentation").event_caption(key)
