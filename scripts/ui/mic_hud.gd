extends CanvasLayer

@onready var _status: Label = $Panel/Content/Status
@onready var _device: OptionButton = $Panel/Content/Device
@onready var _meter: ProgressBar = $Panel/Content/Meter
@onready var _start: Button = $Panel/Content/Actions/Start
@onready var _stop: Button = $Panel/Content/Actions/Stop


func _ready() -> void:
	_start.pressed.connect(_start_capture)
	_stop.pressed.connect(MicService.disable)
	MicService.status_changed.connect(_show_status)
	MicService.level_changed.connect(_show_level)
	_show_status(MicService.status)
	_show_level(MicService.level)


func _show_status(key: String) -> void:
	_status.text = tr(key)
	_device.visible = key in ["MIC_INTRO", "MIC_UNAVAILABLE"]
	if _device.visible:
		_device.clear()
		for device: String in AudioServer.get_input_device_list():
			_device.add_item(tr("MIC_DEFAULT") if device == "Default" else device)
			_device.set_item_metadata(_device.item_count - 1, device)
	_meter.visible = key == "MIC_LEVEL"
	_start.visible = _device.visible or key == "MIC_OFF"
	_start.text = tr("MIC_AGAIN" if key == "MIC_OFF" else "MIC_START")
	_stop.visible = key != "MIC_OFF"
	_stop.text = tr("MIC_DISABLE" if _device.visible else "MIC_STOP")


func _start_capture() -> void:
	if MicService.status == "MIC_OFF":
		_show_status("MIC_INTRO")
	elif _device.selected >= 0:
		MicService.start(_device.get_item_metadata(_device.selected) as String)
	else:
		MicService.start("Default")


func _show_level(level: float) -> void:
	_meter.value = level
