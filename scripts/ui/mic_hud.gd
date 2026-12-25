extends CanvasLayer
# Microphone set-up inside the menu pages and a slim loudness bar while playing.

const Look = preload("res://scripts/ui/look.gd")
@onready var _panel: PanelContainer = $Panel
@onready var _status: Label = $Panel/Content/Status
@onready var _device: OptionButton = $Panel/Content/Device
@onready var _meter: ProgressBar = $Panel/Content/Meter
@onready var _start: Button = $Panel/Content/Actions/Start
@onready var _stop: Button = $Panel/Content/Actions/Stop
@onready var _menu: CanvasLayer = get_node_or_null("../SessionMenu")
var _shown: float = 0.0
var _clear := Look.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 0, Vector2.ZERO)


func _ready() -> void:
	layer = 6
	_panel.theme = Look.theme()
	_start.pressed.connect(_start_capture)
	_stop.pressed.connect(MicService.disable)
	MicService.status_changed.connect(_show_status)
	MicService.level_changed.connect(_show_level)
	_show_status(MicService.status)
	_show_level(MicService.level)


func _show_status(key: String) -> void:
	_status.text = key
	_device.visible = key in ["MIC_INTRO", "MIC_UNAVAILABLE"]
	if _device.visible:
		_device.clear()
		for device: String in AudioServer.get_input_device_list():
			_device.add_item("MIC_DEFAULT" if device == "Default" else device)
			_device.set_item_metadata(_device.item_count - 1, device)
	_start.visible = _device.visible or key == "MIC_OFF"
	_start.text = "MIC_AGAIN" if key == "MIC_OFF" else "MIC_START"
	_stop.visible = key != "MIC_OFF"
	_stop.text = "MIC_DISABLE" if _device.visible else "MIC_STOP"


func _start_capture() -> void:
	if MicService.status == "MIC_OFF":
		_show_status("MIC_INTRO")
	elif _device.selected >= 0:
		MicService.start(_device.get_item_metadata(_device.selected) as String)
	else:
		MicService.start("Default")


func _show_level(level: float) -> void:
	_meter.value = level


func _process(delta: float) -> void:
	var live := MicService.status == "MIC_LEVEL"
	if live:
		_status.text = "VOICE_LIVE" if MicService.is_transmitting() else "MIC_LEVEL"
	# Loudness rises at once and falls slowly so a peak can be read.
	_shown = maxf(MicService.level, _shown - delta * 0.9)
	_meter.value = _shown
	_meter.modulate = Color(1, 1, 1, 0.55).lerp(Color(1, 0.72, 0.6), smoothstep(0.5, 0.9, _shown))
	if not _menu:
		return
	var full: bool = _menu.visible and (_menu.intro.visible or (_menu.options.visible and _menu.options.page == "SET_MIC"))
	if full:
		_panel.visible = true
		_panel.remove_theme_stylebox_override("panel")
		_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		_panel.offset_left = 90
		_panel.offset_right = 560
		_panel.grow_vertical = Control.GROW_DIRECTION_END
		_panel.offset_top = 22
		_panel.offset_bottom = 22
		_device.visible = _status.text in ["MIC_INTRO", "MIC_UNAVAILABLE"]
		_meter.visible = live
		_status.visible = true
		$Panel/Content/Actions.visible = true
		return
	var tuning := MicService.status in ["MIC_SILENCE", "MIC_SPEAK", "MIC_RETRY"]
	_panel.visible = not _menu.visible and (tuning or (live and Settings.mic_meter))
	_panel.add_theme_stylebox_override("panel", _clear)
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 24
	_panel.offset_right = 204 if not tuning else 424
	_panel.offset_top = -30
	_panel.offset_bottom = -24
	_device.visible = false
	_meter.visible = live
	_status.visible = tuning or MicService.is_transmitting()
	$Panel/Content/Actions.visible = false
