extends CanvasLayer
# Lens vignette with a trace of grain, and an optional frame counter.

const Look = preload("res://scripts/ui/look.gd")
var _lens := ColorRect.new()
var _fps: Label


func _ready() -> void:
	layer = 0
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/lens.gdshader")
	_lens.material = mat
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lens)
	_lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fps = Look.label(self, "", 14, Look.MUTED)
	_fps.position = Vector2(24, 16)
	Settings.changed.connect(_apply)
	_apply()


func _apply() -> void:
	_lens.visible = Settings.quality > 0
	_fps.visible = Settings.show_fps
	set_process(Settings.show_fps)


func _process(_delta: float) -> void:
	_fps.text = "%d fps" % Engine.get_frames_per_second()
