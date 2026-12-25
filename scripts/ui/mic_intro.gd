extends PanelContainer
# First launch: one line and the microphone switch.

signal closed

const Look = preload("res://scripts/ui/look.gd")


func _ready() -> void:
	theme = Look.theme()
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 90
	offset_right = 560
	offset_top = -170
	offset_bottom = 210
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	Look.label(column, "INTRO_TITLE", 30).add_theme_font_override("font", Look.thin(300))
	var text := Look.label(column, "INTRO_TEXT", 17, Look.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var next := Button.new()
	next.text = "INTRO_NEXT"
	next.alignment = HORIZONTAL_ALIGNMENT_LEFT
	next.add_theme_font_size_override("font_size", 20)
	next.pressed.connect(_finish)
	column.add_child(next)
	hide()


func open() -> void:
	show()


func _finish() -> void:
	hide()
	Settings.change("intro_seen", true)
	closed.emit()
