extends Node3D

signal runner_caught(id: int)

const Events = preload("res://scripts/systems/rare_events.gd")
const EventPlan = preload("res://scripts/encounters/event_plan.gd")
var events := Events.new()
const Conversation = preload("res://scripts/encounters/conversation.gd")
var talk := Conversation.new()

var wake_cause: String = ""
var _last_source: String = ""
var _peak: float = 0.0

const Sleep = preload("res://scripts/encounters/sleeper_state.gd")
const EncounterDef = preload("res://scripts/encounters/encounter_def.gd")
const REST := Vector3(0, 0, -3.7)
const Plan = preload("res://scripts/encounters/encounter_plan.gd")
enum Kind { NONE, HUMAN, DOG, PIPE }

var round_seed: int = -1:
	set(value):
		if value != round_seed:
			round_seed = value
			plan = Plan.new(value) if value >= 0 else null
var plan: Plan
var elapsed: float = 0.0
var reaction_time: float = -1.0
var _last_mode: int = -1

@export var settings: EncounterDef
var kind: int = Kind.NONE
var stage: int = 0
var alarmed: bool = false
var dog_position: Vector3 = REST
var food_position: Vector3 = Vector3.ZERO
var _sleep: Sleep
var _pending: Dictionary[int, float] = {}
var _clock: float = 0.0
var _alarm_time: float = 0.0
var _impulse: float = 0.0
@onready var _players: Node3D = $"../Players"
@onready var _dog: CharacterBody3D = $DogBody
var _body := StaticBody3D.new()
var _body_shape := CollisionShape3D.new()


func _ready() -> void:
	events.name = "RareEvents"
	add_child(events)
	talk.name = "Conversation"
	add_child(talk)
	# The man takes up room: nobody walks through him, and a thrown thing lands on him.
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.55, 0.34, 0.5)
	_body_shape.shape = shape
	_body_shape.disabled = true
	_body.add_child(_body_shape)
	_body.position = REST + Vector3(-0.1, 0.17, 0)
	add_child(_body)


func rouse(cause: String) -> void:
	# Host: woken by a hand or a boot, not by noise from afar.
	if not _sleep or not plan.sleeping():
		return
	_sleep.stage = Sleep.Stage.AWAKE
	_sleep.pressure = settings.awake + 0.15
	stage = Sleep.Stage.AWAKE
	if wake_cause.is_empty():
		wake_cause = cause


func _bumped() -> void:
	for player: CharacterBody3D in _players.get_children():
		var way: Vector3 = _body.position - player.position
		var gap := Vector2(maxf(absf(way.x) - 0.775, 0), maxf(absf(way.z) - 0.25, 0)).length()
		var push: Vector2 = player.get("_direction")
		if gap < 0.34 and player.position.y < 0.6 and push.length() > 0.2:
			if Vector3(push.x, 0, push.y).rotated(Vector3.UP, player.get("heading")).dot(Vector3(way.x, 0, way.z).normalized()) > 0.45:
				talk.jolt("TALK_STEPPED")


func begin(requested_seed: int = -1) -> void:
	reset()
	round_seed = requested_seed if requested_seed >= 0 else randi()
	if requested_seed < 0 and plan.mode == _last_mode:
		for attempt: int in 32:
			round_seed = randi()
			if plan.mode != _last_mode:
				break
	_last_mode = plan.mode
	events.plan = EventPlan.new(round_seed)
	$"../Things".begin(round_seed)
	$"../Works".begin(round_seed)
	$"../Extra".begin(round_seed)
	$"../Haul".begin()
	$"../Boys".reset()
	_sleep = Sleep.new(settings)
	kind = Kind.DOG if plan.dog() else Kind.HUMAN
	if plan.mode == Plan.Mode.PIPE:
		kind = Kind.PIPE
	dog_position = plan.origin


func reset() -> void:
	events.reset()
	talk.reset()
	$"../Things".reset()
	$"../Works".reset()
	$"../Extra".reset()
	$"../Haul".reset()
	$"../Boys".reset()
	wake_cause = ""
	_last_source = ""
	_peak = 0
	kind = Kind.NONE
	round_seed = -1
	elapsed = 0
	reaction_time = -1
	stage = 0
	alarmed = false
	_body_shape.disabled = true
	_sleep = null
	_clock = 0
	_alarm_time = 0
	_impulse = 0
	_pending.clear()
	dog_position = REST
	food_position = Vector3.ZERO
	_dog.position = REST
	$Presentation.stop()


func forget(id: int) -> void:
	talk.disconnect_peer(id)
	_pending.erase(id)


func can_feed(player: CharacterBody3D) -> bool:
	if not $"../battery".reserved or talk.speaker:
		return false
	if not plan or not plan.sleeping():
		return false
	if food_position != Vector3.ZERO or stage < Sleep.Stage.WAKING:
		return false
	if not $"../Expedition".inventory(player.get("peer_id")).is_empty():
		return false
	var source: Vector3 = player.get_node("Camera").global_position
	var target := dog_position + Vector3.UP * 0.34
	return source.distance_to(target) <= settings.food_range and not _blocked(source, target)


func offer_food(player: CharacterBody3D) -> void:
	if not multiplayer.is_server() or not _sleep or not can_feed(player):
		return
	# One shared ration. Land it outside the shelter.
	var landing := dog_position.move_toward(player.position, 0.65)
	food_position = Vector3(landing.x, 0.06, maxf(landing.z, REST.z + 0.76))
	_sleep.pressure = 0.0
	_alarm_time = 0.0


func _physics_process(delta: float) -> void:
	if kind == Kind.NONE or not plan or not multiplayer.has_multiplayer_peer():
		return
	_body_shape.disabled = kind != Kind.HUMAN
	if multiplayer.is_server():
		elapsed += delta
		if kind == Kind.HUMAN:
			talk.advance(delta)
			_bumped()
	if not plan.sleeping() and kind != Kind.HUMAN:
		if multiplayer.is_server():
			_update_active(delta)
		return
	_clock += delta
	if _clock >= 0.1:
		_clock = fmod(_clock, 0.1)
		if multiplayer.is_server():
			_pending[1] = MicService.level
			_consume_reports()
		elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			report_noise.rpc_id(1, MicService.level)
	if not multiplayer.is_server() or not _sleep:
		return
	if not plan.sleeping() or talk.speaker or not talk.line.is_empty():
		_impulse = 0
		_peak = 0
		_alarm_time = 0
		alarmed = false
		if not plan.sleeping() and not talk.speaker:
			_update_active(delta)
		return
	_sleep.advance(delta, _impulse)
	if _sleep.stage == Sleep.Stage.AWAKE and wake_cause.is_empty():
		wake_cause = _last_source
	_impulse = 0
	_peak = 0
	stage = _sleep.stage
	_alarm_time = maxf(0.0, _alarm_time - delta)
	if kind == Kind.DOG:
		_update_dog(delta)
	alarmed = _alarm_time > 0 and stage == Sleep.Stage.AWAKE


func _update_active(delta: float) -> void:
	if not plan.dog():
		return
	if reaction_time < 0:
		for player: CharacterBody3D in _players.get_children():
			var eye: Vector3 = player.get_node("Camera").global_position
			var target := plan.origin + Vector3.UP * 0.4
			if eye.distance_to(target) < 5.5 and not _blocked(eye, target):
				reaction_time = 0
				break
	if reaction_time >= 0:
		reaction_time += delta
		dog_position = plan.position_at(reaction_time)
		alarmed = plan.mode == Plan.Mode.BARK and reaction_time < 2.6


@rpc("any_peer", "call_remote", "unreliable_ordered", 2)
func report_noise(level: float) -> void:
	if not multiplayer.is_server() or not _sleep or (not plan.sleeping() and kind != Kind.HUMAN) or not is_finite(level):
		return
	var id: int = multiplayer.get_remote_sender_id()
	if _players.has_node(str(id)):
		# Only one sample per player is consumed on each 100 ms server tick.
		_pending[id] = clampf(level, 0.0, 1.0)


func _consume_reports() -> void:
	if not _sleep:
		return
	for id: int in _pending:
		var player: CharacterBody3D = _players.get_node_or_null(str(id))
		if not player:
			continue
		var camera: Camera3D = player.get_node("Camera")
		var source: Vector3 = camera.global_position
		var level: float = _pending[id]
		talk.hear_shout(player, level)
		if not plan.sleeping() or talk.speaker:
			continue
		_add_noise(_sleep.voice(level) * _audibility(source), "WAKE_VOICE")
	_pending.clear()


func _blocked(source: Vector3, target: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(source, target, 1, [_body.get_rid()])
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _audibility(source: Vector3) -> float:
	var target: Vector3 = dog_position + Vector3.UP * 0.32
	return _sleep.attenuation(source.distance_to(target), _blocked(source, target))


func _add_noise(amount: float, source: String) -> void:
	_impulse += amount
	if amount > _peak:
		_peak = amount
		_last_source = source


func step(at: Vector3, running: bool, ducking: bool, weight: float = 1.0) -> void:
	if not _sleep:
		return
	var strength: float = settings.crouch if ducking else (settings.run if running else settings.walk) * weight
	if plan.sleeping():
		_add_noise(strength * _audibility(at), "WAKE_RUN" if running else "WAKE_STEP")
	_play_noise.rpc(at, 2 if ducking else 0, (-13.0 if ducking else (-7.0 if running else -11.0)) - (1.0 - weight) * 9.0)


func impact(at: Vector3, speed: float) -> void:
	if _sleep:
		if plan.sleeping():
			_add_noise(settings.impact * clampf(speed / 4.0, 0.3, 1.5) * _audibility(at), "WAKE_DROP")
		_play_noise.rpc(at, 1, -6.0)
	if kind == Kind.HUMAN and absf(at.x - _body.position.x) < 1.0 and absf(at.z - _body.position.z) < 0.6 and at.y < 0.9:
		talk.jolt("TALK_HIT")


func climb(at: Vector3) -> void:
	_play_noise.rpc(at, 3, -12.0)


@rpc("authority", "call_local", "unreliable")
func _play_noise(at: Vector3, sort: int, volume: float) -> void:
	$Presentation.play_noise(at, sort, volume)


func _update_dog(delta: float) -> void:
	var target: CharacterBody3D
	if stage == Sleep.Stage.AWAKE:
		for player: CharacterBody3D in _players.get_children():
			if not player.get("sprinting") or player.position.z > 5.0:
				continue
			if not target or dog_position.distance_to(player.position) < dog_position.distance_to(target.position):
				target = player
	if target:
		if _alarm_time <= 0:
			runner_caught.emit(target.get("peer_id"))
		_alarm_time = 0.6
	if not target and dog_position == REST:
		return
	var destination: Vector3 = target.position if target else REST
	# Cross the open side of the rack before turning past the fallen crate.
	var opening := Vector3(-0.25, 0, -1.7)
	if dog_position.z < -2.0 and destination.z >= -2.0 and absf(dog_position.x) < 1.4:
		destination = opening
	elif not target and dog_position.z <= -0.45 and (absf(dog_position.x) > 0.33 or dog_position.z > -1.6):
		destination = opening
	if dog_position.z * destination.z < 0:
		var side: float = signf(dog_position.x) if absf(dog_position.x) > 0.5 else signf(destination.x)
		var bypass: float = -1.55 if side < 0 else 1.55
		if absf(dog_position.x) < 1.25:
			destination = Vector3(bypass, 0, signf(dog_position.z) * 0.65)
		else:
			destination = Vector3(bypass, 0, signf(destination.z) * 0.65)
	var offset: Vector3 = destination - dog_position
	offset.y = 0
	if not target and destination == REST and offset.length() < 0.05:
		dog_position = REST
		_dog.position = REST
		return
	_dog.velocity = (offset / delta).limit_length(4.2 if target else 2.2)
	_dog.velocity.y = -3.0
	_dog.move_and_slide()
	dog_position = _dog.position
