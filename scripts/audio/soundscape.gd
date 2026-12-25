extends Node3D
# Local ambience: damp rooms, dusk in the yard, drops, lamp buzz, fire and footsteps by ground.
# Never touches the noise that wakes sleepers.

const Air = preload("res://scripts/rooms/atmosphere.gd")
const UNDER = preload("res://assets/sfx/amb_under.wav")
const YARD = preload("res://assets/sfx/amb_yard.wav")
const FIRE = preload("res://assets/sfx/fire.wav")
const LAMP = preload("res://assets/sfx/lamp.wav")
var _lamps: Array[AudioStreamPlayer3D] = []
const LEAKS := [Vector3(-1.29, 2.4, 19.0), Vector3(-1.29, 2.4, 23.7), Vector3(1.5, 2.2, 16.6), Vector3(2.6, 2.6, 30.0), Vector3(-1.6, 2.8, 12.3), Vector3(1.7, 2.6, 7.4), Vector3(4.2, 2.6, -3.4), Vector3(-3.1, 2.9, 3.6), Vector3(0.9, 4.2, 36.2),
	Vector3(-8.2, 2.8, 26.0), Vector3(-9.0, 2.8, 15.6), Vector3(-8.4, 2.8, 5.0), Vector3(-15.0, 2.8, 14.0), Vector3(-17.8, 2.8, 20.6), Vector3(-13.5, 2.8, 8.8), Vector3(-6.4, 2.8, 1.6), Vector3(6.0, 2.8, 11.8), Vector3(16.6, 2.8, 8.6),
	Vector3(-8.5, 1.4, -2.0), Vector3(-8.8, -0.4, -9.4), Vector3(-8.2, -0.4, -15.0), Vector3(-13.0, -0.4, -10.0), Vector3(-15.6, -0.4, -14.6), Vector3(-4.6, -0.4, -14.6)]
var _under := AudioStreamPlayer.new()
var _yard := AudioStreamPlayer.new()
# A tone felt more than heard: it comes with time spent below, never as a signal about anybody.
var _deep := AudioStreamPlayer.new()
var _below := 0.0
var _settle := 40.0
var _next: float = 1.0
var _reverb := AudioEffectReverb.new()


func _ready() -> void:
	name = "Soundscape"
	_reverb.room_size = 0.62
	_reverb.damping = 0.55
	_reverb.hipass = 0.12
	_reverb.predelay_msec = 22
	_reverb.dry = 1.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), _reverb)
	for pair: Array in [[_under, UNDER], [_yard, YARD], [_deep, preload("res://assets/sfx/amb_deep.wav")]]:
		pair[0].stream = _looped(pair[1]) if pair[0] == _deep else pair[1]
		pair[0].bus = &"World"
		pair[0].volume_db = -60
		add_child(pair[0])
		pair[0].play()
	_source(FIRE, Vector3(-3.15, 4.9, 46.6), -8, 9)
	add_to_group("mains")
	for at: Vector3 in [Vector3(0.28, 2.86, 25.7), Vector3(-0.72, 2.9, 9.8), Vector3(-8.5, 2.86, 21.4), Vector3(-8.5, 2.86, 4.0), Vector3(-16.8, 2.88, 26.6), Vector3(9.0, 2.88, 16.6), Vector3(-16.9, 2.88, 4.4)]:
		_lamps.append(_source(LAMP, at, -29, 7))
	set_live(false)


func _exit_tree() -> void:
	var bus := AudioServer.get_bus_index("World")
	for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == _reverb:
			AudioServer.remove_bus_effect(bus, i)


static func _looped(stream: AudioStreamWAV) -> AudioStreamWAV:
	var copy: AudioStreamWAV = stream.duplicate()
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_end = roundi(copy.get_length() * copy.mix_rate)
	return copy


func _source(stream: AudioStreamWAV, at: Vector3, volume: float, reach: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = _looped(stream)
	player.bus = &"World"
	player.volume_db = volume
	player.max_distance = reach
	player.unit_size = 2.5
	add_child(player)
	player.position = at
	player.play()
	return player


func set_live(on: bool) -> void:
	# Lamps buzz only while the shelter has power.
	for lamp: AudioStreamPlayer3D in _lamps:
		lamp.stream_paused = not on


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var above := Air.above(camera.global_position)
	_under.volume_db = linear_to_db(maxf(1.0 - above, 0.001)) - 17
	_yard.volume_db = linear_to_db(maxf(above, 0.001)) - 17
	_below = maxf(0.0, _below + (delta if above < 0.5 else -delta * 8.0))
	_deep.volume_db = linear_to_db(maxf(smoothstep(20.0, 260.0, _below) * (1.0 - above), 0.0005)) - (17 if camera.global_position.y < -1.2 else 20)
	_settle -= delta
	if _settle <= 0:
		# Tonnes of earth on an old roof.
		_settle = randf_range(48, 120)
		if above < 0.1:
			var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(9, 15)
			once(self, load("res://assets/sfx/groan_%d.wav" % randi_range(1, 3)), camera.global_position + way, -9, randf_range(0.85, 1.1))
	_reverb.wet = lerpf(0.24, 0.015, above)
	_next -= delta
	if _next <= 0:
		_next = randf_range(0.7, 3.6)
		var at: Vector3 = LEAKS.pick_random()
		if at.distance_to(camera.global_position) < 11:
			once(self, load("res://assets/sfx/drip_%d.wav" % randi_range(1, 4)), Vector3(at.x, 0.05 if at.y > 1.5 else -1.35 if at.y > 0.5 else -3.35, at.z), -17, randf_range(0.85, 1.2))


static func once(parent: Node, stream: AudioStream, at: Vector3, volume: float, pitch: float = 1.0) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = &"World"
	player.volume_db = volume
	player.pitch_scale = pitch
	player.unit_size = 2.2
	player.max_distance = 24
	parent.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()


static func ground(at: Vector3) -> String:
	if at.z > 41.6 and at.y > 3.0:
		return "snow"
	if absf(at.z - 20.35) < 0.95 and absf(at.x + 0.35) < 0.95:
		return "wood"
	if at.y < -1.2:
		return "wet"
	# Matches the biggest pools of the corridor floor loosely; the rest is bare concrete.
	return "wet" if sin(at.x * 2.1 + 1.0) * sin(at.z * 1.3) > 0.62 and at.z < 34 else "concrete"


static func footstep(at: Vector3, soft: bool = false) -> AudioStream:
	var kind := ground(at)
	if soft:
		return load("res://assets/sfx/creep_%s_%d.wav" % ["snow" if kind == "snow" else "stone", randi_range(1, 4)])
	return load("res://assets/sfx/step_%s_%d.wav" % [kind, randi_range(1, 5 if kind in ["concrete", "snow"] else 4)])
