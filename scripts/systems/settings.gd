extends Node
# Player preferences: loaded at start, applied at once, kept in user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"
const QUALITIES := ["QUALITY_LOW", "QUALITY_MEDIUM", "QUALITY_HIGH"]
var quality: int = 1
var fov: float = 78.0
var mouse: float = 1.0
var invert: bool = false
var brightness: float = 1.0
var head_bob: float = 1.0
var fullscreen: bool = false
var vsync: bool = true
var subtitles: bool = true
var barks: bool = true
var show_fps: bool = false
var master: float = 1.0
var world: float = 1.0
var voice: float = 1.0
var mic_gain: float = 1.0
var mic_meter: bool = true
var intro_seen: bool = false
var _file := ConfigFile.new()
const KEYS := ["quality", "fov", "mouse", "invert", "brightness", "head_bob", "fullscreen", "vsync", "subtitles", "barks", "show_fps", "master", "world", "voice", "mic_gain", "mic_meter", "intro_seen"]


func _ready() -> void:
	for bus: String in ["World", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	if _file.load(PATH) == OK:
		for key: String in KEYS:
			var value: Variant = _file.get_value("game", key, get(key))
			if typeof(value) == typeof(get(key)):
				set(key, value)
	quality = clampi(quality, 0, 2)
	fov = clampf(fov, 60, 105)
	mouse = clampf(mouse, 0.2, 3)
	mic_gain = clampf(mic_gain, 0.5, 2)
	brightness = clampf(brightness, 0.6, 1.8)
	apply()


func change(key: String, value: Variant) -> void:
	if key not in KEYS:
		return
	set(key, value)
	apply()
	for each: String in KEYS:
		_file.set_value("game", each, get(each))
	_file.save(PATH)


func apply() -> void:
	for pair: Array in [["Master", master], ["World", world], ["Voice", voice]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pair[1], 0.0001)))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		var full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		if full != fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		var view := get_viewport()
		view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		view.scaling_3d_scale = [0.67, 0.77, 1.0][quality]
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality < 2 else Viewport.SCREEN_SPACE_AA_SMAA
		view.positional_shadow_atlas_size = [1024, 2048, 4096][quality]
		RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][quality])
	changed.emit()
