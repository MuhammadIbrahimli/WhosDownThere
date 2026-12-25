extends PanelContainer
# Settings pages built from rows; every change applies and saves at once.

signal closed

const Look = preload("res://scripts/ui/look.gd")
const PAGES := {
	"SET_PICTURE": [
		["quality", "pick", ["QUALITY_LOW", "QUALITY_MEDIUM", "QUALITY_HIGH"]],
		["brightness", "slide", [0.6, 1.8, 0.05, "%d%%", 100.0]],
		["fov", "slide", [60.0, 105.0, 1.0, "%d°", 1.0]],
		["fullscreen", "switch", []],
		["vsync", "switch", []],
		["head_bob", "slide", [0.0, 1.0, 0.05, "%d%%", 100.0]],
		["show_fps", "switch", []],
	],
	"SET_CONTROL": [
		["mouse", "slide", [0.2, 3.0, 0.05, "%d%%", 100.0]],
		["invert", "switch", []],
	],
	"SET_SOUND": [
		["master", "slide", [0.0, 1.0, 0.05, "%d%%", 100.0]],
		["world", "slide", [0.0, 1.5, 0.05, "%d%%", 100.0]],
		["voice", "slide", [0.0, 1.5, 0.05, "%d%%", 100.0]],
		["subtitles", "switch", []],
		["barks", "switch", []],
	],
	"SET_MIC": [
		["mic_gain", "slide", [0.5, 2.0, 0.05, "%d%%", 100.0]],
		["mic_meter", "switch", []],
	],
}
var page: String = "SET_PICTURE"
var _tabs := HBoxContainer.new()
var _rows := VBoxContainer.new()


func _ready() -> void:
	theme = Look.theme()
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	offset_left = 90
	offset_right = 640
	offset_top = -290
	offset_bottom = 290
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	Look.label(column, "MENU_SETTINGS", 30).add_theme_font_override("font", Look.thin(300))
	_tabs.add_theme_constant_override("separation", 26)
	column.add_child(_tabs)
	for id: String in PAGES:
		var tab := Button.new()
		tab.text = id
		tab.toggle_mode = true
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.set_meta("page", id)
		tab.pressed.connect(show_page.bind(id))
		_tabs.add_child(tab)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 10)
	column.add_child(_rows)
	var done := Button.new()
	done.text = "SET_DONE"
	done.alignment = HORIZONTAL_ALIGNMENT_LEFT
	done.add_theme_font_size_override("font_size", 20)
	done.pressed.connect(close)
	column.add_child(done)
	hide()


func open() -> void:
	show()
	show_page(page)


func close() -> void:
	if visible:
		hide()
		closed.emit()


func show_page(id: String) -> void:
	page = id
	for tab: Button in _tabs.get_children():
		tab.set_pressed_no_signal(tab.get_meta("page") == id)
		if tab.button_pressed and is_visible_in_tree():
			tab.grab_focus()
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for data: Array in PAGES[id]:
		_row(data[0], data[1], data[2])
	if id == "SET_CONTROL":
		var keys := Look.label(_rows, "SET_KEYS", 17, Look.MUTED)
		keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _row(key: String, kind: String, data: Array) -> void:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 38
	_rows.add_child(line)
	var caption := Look.label(line, "SET_" + key.to_upper(), 17)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match kind:
		"pick":
			var list := OptionButton.new()
			for option: String in data:
				list.add_item(option)
			list.select(Settings.get(key))
			list.custom_minimum_size.x = 260
			list.item_selected.connect(func(index: int) -> void: Settings.change(key, index))
			line.add_child(list)
		"switch":
			var toggle := CheckButton.new()
			toggle.button_pressed = Settings.get(key)
			toggle.toggled.connect(func(on: bool) -> void: Settings.change(key, on))
			line.add_child(toggle)
		"slide":
			var bar := HSlider.new()
			bar.min_value = data[0]
			bar.max_value = data[1]
			bar.step = data[2]
			bar.value = Settings.get(key)
			bar.custom_minimum_size.x = 220
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.add_child(bar)
			var number := Look.label(line, data[3] % roundi(bar.value * data[4]), 17, Look.MUTED)
			number.custom_minimum_size.x = 62
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			bar.value_changed.connect(func(value: float) -> void:
				number.text = data[3] % roundi(value * data[4])
				Settings.change(key, value))
