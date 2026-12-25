extends CanvasLayer

signal leave_requested
signal replay_requested

const Look = preload("res://scripts/ui/look.gd")
const Progress = preload("res://scripts/systems/progress.gd")
var _rows: VBoxContainer


func _ready() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.01, 0.012, 0.9)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.theme = Look.theme()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size.x = 420
	_rows.add_theme_constant_override("separation", 9)
	center.add_child(_rows)


func present(report: Dictionary, host: bool) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	Look.label(_rows, "TRIP_REPORT", 30).add_theme_font_override("font", Look.thin(300))
	_gap(8)
	var items: Dictionary = report.items
	if items.is_empty():
		Look.label(_rows, "TRIP_EMPTY", 17, Look.MUTED)
	for key: String in items:
		_line(key, tr("CASH") % items[key])
	if not items.is_empty():
		_gap(4)
		_line("TRIP_TOTAL", tr("CASH") % report.total, 20)
		_line("TRIP_SAVED", tr("CASH") % Progress.money)
	_gap(14)
	# Who went down and who came up. Opening compartment 4 has its price.
	var crew: int = report.get("crew", 1)
	var home: bool = report.get("tag", false)
	var tail: bool = report.get("door", false) and not home
	var lost: bool = report.get("lost", 0) != 0
	var led: bool = report.get("extra", 0) == 2
	_line("TRIP_DOWN", str(crew))
	_line("TRIP_UP", str(crew + 1 if tail and not lost and not led else crew))
	if lost:
		# The count is right, the boy is not.
		_gap(6)
		var words := Look.label(_rows, "", 20)
		words.text = tr("TRIP_LEFT") % tr("BOY_NAME_%d" % report.get("look", 0))
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif led:
		_gap(4)
		Look.label(_rows, "TRIP_LED", 17, Look.MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif home:
		_gap(4)
		Look.label(_rows, "TRIP_TAG", 17, Look.MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif tail:
		_gap(4)
		Look.label(_rows, "TRIP_EXTRA", 17, Look.MUTED).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif not report.get("power", false):
		Look.label(_rows, "TRIP_DARK", 17, Look.MUTED)
	elif not report.get("drained", false):
		Look.label(_rows, "TRIP_FLOOD", 17, Look.MUTED)
	else:
		Look.label(_rows, "TRIP_DOOR", 17, Look.MUTED)
	_gap(14)
	var actions := HBoxContainer.new()
	_rows.add_child(actions)
	if host:
		var again := Button.new()
		again.text = "TRIP_AGAIN"
		again.alignment = HORIZONTAL_ALIGNMENT_LEFT
		again.add_theme_font_size_override("font_size", 20)
		again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		again.pressed.connect(replay_requested.emit)
		actions.add_child(again)
	else:
		Look.label(actions, "TRIP_WAIT", 17, Look.MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var leave := Button.new()
	leave.text = "NET_LEAVE"
	leave.add_theme_font_size_override("font_size", 20)
	leave.pressed.connect(leave_requested.emit)
	actions.add_child(leave)
	show()


func _gap(height: int) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = height
	_rows.add_child(gap)


func _line(caption: String, value: String, size: int = 17) -> void:
	var line := HBoxContainer.new()
	_rows.add_child(line)
	Look.label(line, caption, size).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Look.label(line, value, size, Look.MUTED)
