extends CharacterBody3D

const Soundscape = preload("res://scripts/audio/soundscape.gd")
const Schoolboy = preload("res://scripts/player/schoolboy.gd")

signal item_action(player: CharacterBody3D, dropping: bool)
signal stepped(at: Vector3, running: bool, ducking: bool, weight: float)
signal climbed(at: Vector3)
signal called(player: CharacterBody3D, action: String)

const WALK_SPEED: float = 2.2
const RUN_SPEED: float = 4.5
const CROUCH_SPEED: float = 1.3
const CLIMB_SPEED: float = 1.25
const MOUSE_SENSITIVITY: float = 0.002

var peer_id: int
var crouched: bool = false
var heading: float = 0.0
var pitch: float = 0.0
var light_on: bool = false:
	set(value):
		if value != light_on and is_inside_tree():
			Soundscape.once(self, preload("res://assets/sfx/click.wav"), global_position + Vector3.UP * 1.3, -14, 1.0 if value else 0.88)
		light_on = value
var travelling: bool = false
var _path: Array[Vector3] = []
var _direction: Vector2 = Vector2.ZERO
var _running: bool = false
var _input_age: float = 0.0
var _local: bool
var _stride: float = 0.0
var sprinting: bool = false
var slot: int = 0
# Bits of progress.gd: stronger torch, soft soles, bigger backpack.
var gear: int = 0:
	set(value):
		gear = value
		if is_node_ready():
			_fit_torch()
# Host: hands on a heavy load. 0 free, 1 dragging alone, 2 carrying together.
var burden := 0
var _figure := Schoolboy.new()
var _dead_light := 0.0
var _eye: float = 1.62
var _sway := Vector2.ZERO
var _gait: float = 0.0
var _seen := Vector3.INF
@onready var _camera: Camera3D = $Camera
@onready var _model: Node3D = $Model
@onready var _body: CollisionShape3D = $Body


func _ready() -> void:
	_local = peer_id == multiplayer.get_unique_id()
	_body.shape = _body.shape.duplicate()
	_model.visible = not _local
	_fit_torch()
	(self if _local else _model).add_child(_figure)
	_figure.setup(slot, _local)
	if _local:
		for lamp: SpotLight3D in [$Camera/Flashlight, $Camera/Flashlight/Spill]:
			lamp.light_cull_mask &= ~(1 << (slot + 1))
			lamp.shadow_caster_mask &= ~(1 << (slot + 1))
	if _local:
		_camera.make_current()
		Settings.changed.connect(_apply_settings)
		_apply_settings()


func _fit_torch() -> void:
	var lamp: SpotLight3D = $Camera/Flashlight
	lamp.spot_range = 24.0 if gear & 1 else 16.0
	lamp.light_energy = 17.0 if gear & 1 else 10.5
	lamp.spot_angle = 29.0 if gear & 1 else 27.0


func _apply_settings() -> void:
	_camera.fov = Settings.fov


func _unhandled_input(event: InputEvent) -> void:
	if not _local or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		_camera.rotation.y = wrapf(_camera.rotation.y - event.relative.x * MOUSE_SENSITIVITY * Settings.mouse, -PI, PI)
		_camera.rotation.x = clampf(_camera.rotation.x - event.relative.y * MOUSE_SENSITIVITY * Settings.mouse * (-1.0 if Settings.invert else 1.0), -1.45, 1.45)


func _physics_process(delta: float) -> void:
	if _local:
		_read_input()
	else:
		_camera.rotation = Vector3(pitch, heading, 0)
	_dead_light -= delta
	$Camera/Flashlight.visible = light_on and _dead_light <= 0
	if multiplayer.is_server():
		_input_age += delta
		if _input_age > 0.3:
			_direction = Vector2.ZERO
		_move(delta)
	_model.rotation.y = heading
	_camera.position.y = 1.0 if crouched else 1.62


func _process(delta: float) -> void:
	# Looks only: nothing here changes rays, noise or movement.
	if _local:
		_figure.rotation.y = _camera.rotation.y + PI
		_figure.squat = clampf((1.62 - _eye) / 0.62, 0, 1)
		_figure.position = Basis(Vector3.UP, _camera.rotation.y) * Vector3(0, -_figure.SQUAT.y * _figure.squat, 0.17 + _figure.SQUAT.x * _figure.squat + 0.13 * smoothstep(0.35, 1.2, -_camera.rotation.x))
	else:
		_figure.rotation.y = PI
	_figure.animate(delta, crouched, _camera.rotation.x if _local else pitch, light_on and _dead_light <= 0)
	if not _local:
		return
	if _seen == Vector3.INF:
		_seen = position
	var pace := Vector2(position.x - _seen.x, position.z - _seen.z).length() / maxf(delta, 0.0001)
	_seen = position
	_gait = fmod(_gait + minf(pace, 5.0) * delta * 4.0, TAU)
	var weight := clampf(pace / 2.2, 0, 1.4) * Settings.head_bob
	_sway = _sway.lerp(Vector2(cos(_gait * 0.5) * 0.012, -absf(sin(_gait * 0.5)) * 0.022) * weight, 1.0 - exp(-10.0 * delta))
	_eye = lerpf(_eye, 1.0 if crouched else 1.62, 1.0 - exp(-11.0 * delta))
	_camera.h_offset = _sway.x
	_camera.v_offset = _sway.y + _eye - _camera.position.y


func _read_input() -> void:
	var active: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var direction := Vector2.ZERO
	if active:
		direction = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var run: bool = active and Input.is_action_pressed("sprint")
	var duck: bool = active and Input.is_action_pressed("crouch")
	var look := Vector2(_camera.rotation.y, _camera.rotation.x)
	if multiplayer.is_server():
		_apply_input(direction, look.x, run, duck)
		pitch = look.y
	else:
		_submit_input.rpc_id(1, direction, look, run, duck)
	if active:
		for action: String in ["flashlight", "interact", "drop", "ask", "roll"]:
			if Input.is_action_just_pressed(action):
				if multiplayer.is_server():
					_perform(action)
				else:
					_request_action.rpc_id(1, action)


@rpc("any_peer", "call_remote", "reliable")
func _request_action(action: String) -> void:
	if multiplayer.is_server() and multiplayer.get_remote_sender_id() == peer_id:
		_perform(action)


func black_out(seconds: float) -> void:
	# The torch fails for a moment on every screen.
	_dead_light = seconds


func _perform(action: String) -> void:
	match action:
		"ask", "roll":
			called.emit(self, action)
		"flashlight" when burden:
			pass
		"flashlight":
			light_on = not light_on
		"interact", "drop":
			item_action.emit(self, action == "drop")


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_input(direction: Vector2, look: Vector2, run: bool, duck: bool) -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != peer_id:
		return
	if direction.is_finite() and direction.length_squared() <= 1.01 and look.is_finite():
		_apply_input(direction, look.x, run, duck)
		pitch = clampf(look.y, -1.45, 1.45)


func _apply_input(direction: Vector2, yaw: float, run: bool, duck: bool) -> void:
	_direction = direction.limit_length()
	heading = wrapf(yaw, -PI, PI)
	_running = run
	crouched = duck
	_input_age = 0.0


func travel(points: Array[Vector3]) -> void:
	# Host only: a tight passage is climbed along fixed points, looking around stays free.
	_path = points.duplicate()
	travelling = true
	crouched = true
	_stride = 0.0


func stop_travel() -> void:
	_path.clear()
	travelling = false


func _climb(delta: float) -> void:
	var before := position
	position = position.move_toward(_path[0], CLIMB_SPEED * delta)
	velocity = Vector3.ZERO
	sprinting = false
	_stride += before.distance_to(position)
	if _stride >= 0.62:
		_stride = 0.0
		climbed.emit(position + Vector3.UP * 0.4)
	if position.is_equal_approx(_path[0]):
		_path.pop_front()
		travelling = not _path.is_empty()


func _cramped() -> bool:
	# Under a low ceiling nobody stands up, whatever the key says.
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.27
	query.shape = ball
	query.collision_mask = 1
	query.exclude = [get_rid()]
	for height: float in [1.25, 1.52]:
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * height)
		if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return true
	return false


func _move(delta: float) -> void:
	if travelling:
		crouched = true
	elif not crouched and _body.shape.height < 1.5 and _cramped():
		crouched = true
	var capsule: CapsuleShape3D = _body.shape as CapsuleShape3D
	var height: float = 1.1 if crouched else 1.8
	if capsule.height != height:
		capsule.height = height
		_body.position.y = height * 0.5
	if travelling:
		_climb(delta)
		return
	var speed: float = CROUCH_SPEED if crouched else (RUN_SPEED if _running and not burden else WALK_SPEED)
	if burden:
		speed = minf(speed, 0.85 if burden == 1 else 1.7)
	var motion := Vector3(_direction.x, 0, _direction.y).rotated(Vector3.UP, heading)
	velocity.x = motion.x * speed
	velocity.z = motion.z * speed
	velocity.y -= 9.8 * delta
	var before: Vector3 = position
	move_and_slide()
	var travelled: float = Vector2(position.x - before.x, position.z - before.z).length()
	sprinting = travelled > WALK_SPEED * delta and _running and not crouched and not burden
	_stride += travelled
	if _stride >= (1.1 if sprinting else (0.52 if crouched else 0.78)):
		_stride = 0.0
		stepped.emit(global_position + Vector3.UP * 0.15, sprinting, crouched, 0.55 if gear & 2 else 1.0)
