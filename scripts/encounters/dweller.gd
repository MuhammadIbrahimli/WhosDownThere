extends "res://scripts/characters/person.gd"
# The man who lives here. Lies, props himself up, sits, stands, walks and talks.

const MODEL = preload("res://assets/characters/dweller.glb")
const DogBody = preload("res://scripts/characters/dog_body.gd")
const PACE := {"walk": 0.693}
const SIT_UP_TIME: float = 5.36
# Seconds of the reversed sit_up clip for each sleep stage: asleep, stirring, waking, awake.
const STAGES := [5.36, 4.5, 2.5, 0.0]
var _raise: float = 0.0
var _heading: float = 0.0
var _speed: float = 0.0
var _last := Vector3.INF


func _ready() -> void:
	build(MODEL, PACE)
	parts["Beard"].material_override = DogBody.shells(1000.0, 0.0)
	pose.breath = 1.0


func forget() -> void:
	_raise = 0
	_last = Vector3.INF
	_speed = 0


func sleep_pose(delta: float, stage: int, eyes_open: bool) -> void:
	_raise = move_toward(_raise, float(stage), delta * (1.0 if stage > 1 else 0.8))
	pose.lids = move_toward(pose.lids, 0.0 if eyes_open else 1.0, delta * 2.5)
	pose.breath = 1.6 if stage == 0 else 1.0
	pose.fold = 1.0 - smoothstep(0.0, 0.8, _raise)
	if _raise <= 0.001:
		play("lay", 0, 0.8)
	elif _raise >= 2.999:
		play("sit", 0, 0.8)
	else:
		if clips.current_animation != "sit_up":
			clips.play("sit_up", 0.5)
		clips.speed_scale = 0
		var low := floori(_raise)
		clips.seek(lerpf(STAGES[low], STAGES[mini(low + 1, 3)], smoothstep(0, 1, _raise - low)), true)


func move(delta: float, at: Vector3, facing: float, seated: bool, mood: String) -> void:
	pose.lids = move_toward(pose.lids, 0.0, delta * 3)
	pose.breath = 0.9
	pose.fold = move_toward(pose.fold, 0.0, delta * 2)
	if _last == Vector3.INF:
		_last = at
		_heading = facing
	var step := at - _last
	step.y = 0
	_last = at
	_speed = lerpf(_speed, minf(step.length() / maxf(delta, 0.0001), 2.0), 1.0 - exp(-7.0 * delta))
	if _speed > 0.12 and step.length() > 0.0001:
		facing = atan2(step.x, step.z)
	_heading = lerp_angle(_heading, facing, 1.0 - exp(-5.0 * delta))
	position = at
	rotation.y = _heading
	if seated:
		play("sit", 0, 0.5)
	elif _speed > 0.12:
		play("walk", _speed, 0.35)
	else:
		play(mood, 0, 0.5)


func rise(at: Vector3, progress: float, facing: float) -> void:
	# Gets up from the floor while crossing the open side of the rack.
	position = at
	rotation.y = facing
	pose.fold = 0
	if clips.current_animation != "rise":
		clips.play("rise", 0.6)
	clips.speed_scale = 0
	clips.seek(lerpf(4.2, 10.7, progress), true)
	_last = at
	_heading = facing
