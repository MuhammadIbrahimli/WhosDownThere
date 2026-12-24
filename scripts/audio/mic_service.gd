extends Node

signal level_changed(level: float)
signal status_changed(key: String)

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
	_calibration = null
	level = 0.0
	level_changed.emit(level)
	_set_status(key)


func _set_status(key: String) -> void:
	if status != key:
		status = key
		status_changed.emit(key)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < INTERVAL:
		return
	_elapsed = fmod(_elapsed, INTERVAL)
	var count: int = _capture.get_frames_available()
	var rms: float = 0.0
	if count > 0:
		rms = _rms(_capture.get_buffer(count))
	_update_level(rms)


func _rms(frames: PackedVector2Array) -> float:
	var energy: float = 0.0
	for frame: Vector2 in frames:
		energy += frame.length_squared()
	return sqrt(energy / (2.0 * frames.size())) if not frames.is_empty() else 0.0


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
	level = _calibration.level
	level_changed.emit(level)
