extends Node

signal voice_packet(packet: PackedByteArray)
signal level_changed(level: float)
signal status_changed(key: String)

const PCM = preload("res://scripts/audio/voice_pcm.gd")
var _encoder: PCM
var _energy := 0.0
var _samples := 0

const Calibration = preload("res://scripts/audio/mic_calibration.gd")
const INTERVAL: float = 0.1
const BUS: StringName = &"Mic"

var level: float = 0.0
var status: String = "MIC_INTRO"
var _capture: AudioEffectCapture
var _player: AudioStreamPlayer
var _calibration: Calibration
var _elapsed: float = 0.0
var _silent_ticks: int = 0


func _ready() -> void:
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_mute(index, true)
	_capture = AudioEffectCapture.new()
	AudioServer.add_bus_effect(index, _capture)
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	_player.stream = AudioStreamMicrophone.new()
	add_child(_player)
	set_process(false)


func start(device: String) -> void:
	if DisplayServer.get_name() == "headless" or not AudioServer.get_input_device_list().has(device):
		_stop("MIC_UNAVAILABLE")
		return
	_stop("MIC_OFF")
	AudioServer.input_device = device
	_calibration = Calibration.new()
	_elapsed = 0.0
	_silent_ticks = 0
	_player.play()
	set_process(true)
	_set_status("MIC_SILENCE")


func disable() -> void:
	_stop("MIC_OFF")


func _stop(key: String) -> void:
	set_process(false)
	_player.stop()
	_capture.clear_buffer()
	_encoder = null
	_energy = 0.0
	_samples = 0
	_calibration = null
	level = 0.0
	level_changed.emit(level)
	_set_status(key)


func _set_status(key: String) -> void:
	if status != key:
		status = key
		status_changed.emit(key)


func is_transmitting() -> bool:
	return status == "MIC_LEVEL" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("push_to_talk") and not multiplayer.get_peers().is_empty()


func _process(delta: float) -> void:
	var count := _capture.get_frames_available()
	var frames := _capture.get_buffer(count) if count > 0 else PackedVector2Array()
	for frame: Vector2 in frames:
		_energy += frame.length_squared()
	_samples += count
	if not is_transmitting():
		_encoder = null
	elif _encoder == null:
		# Discard the buffer straddling the key press.
		_encoder = PCM.new()
	else:
		for packet: PackedByteArray in _encoder.encode(frames, int(AudioServer.get_mix_rate())):
			voice_packet.emit(packet)
	_elapsed += delta
	if _elapsed >= INTERVAL:
		_elapsed = fmod(_elapsed, INTERVAL)
		_update_level(sqrt(_energy / (2.0 * _samples)) if _samples > 0 else 0.0)
		_energy = 0.0
		_samples = 0


func _update_level(rms: float) -> void:
	_silent_ticks = _silent_ticks + 1 if rms == 0.0 else 0
	if _silent_ticks == 60 and (_calibration.phase != Calibration.Phase.READY or
			not AudioServer.get_input_device_list().has(AudioServer.input_device)):
		_stop("MIC_UNAVAILABLE")
		return
	_calibration.update(rms)
	match _calibration.phase:
		Calibration.Phase.SPEECH:
			_set_status("MIC_SPEAK" if _calibration.ticks < 50 else "MIC_RETRY")
		Calibration.Phase.READY:
			_set_status("MIC_LEVEL")
	level = clampf(_calibration.level * Settings.mic_gain, 0.0, 1.0)
	level_changed.emit(level)
