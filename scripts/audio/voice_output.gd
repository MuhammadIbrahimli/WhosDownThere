extends AudioStreamPlayer3D

const PCM = preload("res://scripts/audio/voice_pcm.gd")
var muted := false
var _last_packet := 0
var _button: Button
var _slot: int


func setup(menu: Control, slot: int) -> void:
	_slot = slot
	_button = Button.new()
	menu.add_child(_button)
	tree_exiting.connect(_button.queue_free)
	_button.pressed.connect(_toggle)
	_refresh()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = PCM.RATE
	generator.buffer_length = 0.18
	stream = generator
	bus = &"Voice"
	attenuation_model = ATTENUATION_DISABLED
	volume_db = -80.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_instance_valid(_button):
		_refresh()


func _refresh() -> void:
	_button.text = tr("VOICE_UNMUTE" if muted else "VOICE_MUTE") % tr("BOY_NAME_%d" % (_slot - 1))


func _toggle() -> void:
	muted = not muted
	if muted:
		stop()
	_refresh()


func receive(packet: PackedByteArray) -> void:
	if muted or packet.size() != PCM.BYTES:
		return
	if not playing:
		play()
		# Short lead-in to absorb uneven frame and packet timing.
		var silence := PackedVector2Array()
		silence.resize(PCM.SAMPLES * 2)
		(get_stream_playback() as AudioStreamGeneratorPlayback).push_buffer(silence)
	var playback := get_stream_playback() as AudioStreamGeneratorPlayback
	if playback.can_push_buffer(PCM.SAMPLES):
		playback.push_buffer(PCM.decode(packet))
	_last_packet = Time.get_ticks_msec()


static func gain(distance: float, blocked: bool) -> float:
	return minf(1.0, 2.0 / maxf(2.0, distance)) * (0.25 if blocked else 1.0)


func _physics_process(_delta: float) -> void:
	if not playing:
		return
	if Time.get_ticks_msec() - _last_packet > 300:
		stop()
		return
	var listener := get_viewport().get_camera_3d()
	if not listener:
		stop()
		return
	var origin := listener.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin, global_position, 1)
	var blocked := not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	volume_db = linear_to_db(gain(origin.distance_to(global_position), blocked))
