extends PanelContainer
# What the money is for: three things that make the next visit easier.

signal closed

const Look = preload("res://scripts/ui/look.gd")
const Progress = preload("res://scripts/systems/progress.gd")
var _cash: Label
var _rows := VBoxContainer.new()


func _ready() -> void:
	theme = Look.theme()
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 90
	offset_right = 560
	offset_top = -230
	offset_bottom = 230
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	Look.label(column, "GEAR_TITLE", 30).add_theme_font_override("font", Look.thin(300))
	_cash = Look.label(column, "", 17, Look.MUTED)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 16)
	column.add_child(_rows)
	var done := Button.new()
	done.text = "SET_DONE"
	done.alignment = HORIZONTAL_ALIGNMENT_LEFT
	done.add_theme_font_size_override("font_size", 20)
	done.pressed.connect(close)
	column.add_child(done)
	hide()


func open() -> void:
	Progress.open()
	_fill()
	show()


func close() -> void:
	hide()
	closed.emit()


func _fill() -> void:
	_cash.text = tr("GEAR_CASH") % Progress.money
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for row: Array in Progress.GOODS:
		var line := HBoxContainer.new()
		_rows.add_child(line)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		line.add_child(words)
		Look.label(words, row[1], 20)
		Look.label(words, row[1] + "_HELP", 15, Look.MUTED)
		var deal := Button.new()
		deal.name = row[1]
		deal.add_theme_font_size_override("font_size", 17)
		var owned := bool(Progress.gear & row[0])
		deal.disabled = owned or Progress.money < row[2]
		deal.text = tr("GEAR_HAVE") if owned else tr("GEAR_POOR" if deal.disabled else "GEAR_BUY") % row[2]
		deal.pressed.connect(func() -> void:
			Progress.buy(row[0])
			_fill())
		line.add_child(deal)
