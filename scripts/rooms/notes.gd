extends Node3D
# Papers worth reading. Purely local: looking at one changes nothing in the game.

const Kit = preload("res://scripts/rooms/room_kit.gd")
const Look = preload("res://scripts/ui/look.gd")
const Progress = preload("res://scripts/systems/progress.gd")
const PLACES := [
	[Vector3(-2.6, 4.53, 44.62), Vector3.UP, "", "NOTE_PLAN"],
	[Vector3(-1.9, 1.55, 28.12), Vector3.BACK, "", "NOTE_LOG"],
	[Vector3(-1.79, 1.5, 25.32), Vector3.RIGHT, "blank", "NOTE_KNOCK"],
	[Vector3(5.88, 0.797, 15.95), Vector3.UP, "form", "NOTE_ROLL"],
	[Vector3(2.7, 0.762, 19.45), Vector3.UP, "blank", "NOTE_MEDIC"],
	[Vector3(-0.98, 1.35, -8.2), Vector3.RIGHT, "form", "NOTE_POWER"],
	[Vector3(1.9, 1.6, 5.12), Vector3.BACK, "form", "NOTE_STOCK"],
	[Vector3(0.35, 1.2, 0.13), Vector3.BACK, "", "NOTE_LIST"],
	[Vector3(-6.25, 0.763, 25.7), Vector3.UP, "roll", "NOTE_LAST"],
	[Vector3(6.38, 1.6, 16.2), Vector3.LEFT, "", "NOTE_MAP"],
	[Vector3(-18.0, 0.76, 25.1), Vector3.UP, "blank", "NOTE_CLASS"],
	[Vector3(-10.9, 1.5, 11.215), Vector3.BACK, "", "NOTE_BERTH"],
	[Vector3(-9.79, 1.55, 7.1), Vector3.LEFT, "form", "NOTE_GYM"],
	[Vector3(5.6, 1.6, 12.985), Vector3.FORWARD, "", "NOTE_MENU"],
	[Vector3(9.4, 0.776, 18.5), Vector3.UP, "form", "NOTE_RADIO"],
	[Vector3(-5.7, 1.5, 0.915), Vector3.BACK, "form", "NOTE_PUMP"],
	[Vector3(-4.95, -2.65, -13.2), Vector3.UP, "roll", "NOTE_ACT"],
]
const REACH: float = 1.9
var allowed := false
var _open: String = ""
var _near: int = -1
var _held := false
var _layer := CanvasLayer.new()
var _text: Label
var _count: Label
var _plan := TextureRect.new()
var _sheet: PanelContainer


func _ready() -> void:
	var wall := Kit.new()
	add_child(wall)
	wall._section("papers")
	for place: Array in PLACES:
		if not String(place[2]).is_empty():
			wall._decal(place[2], place[0], 0.23, place[1], 0.04)
	_layer.layer = 3
	add_child(_layer)
	var center := CenterContainer.new()
	_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size = Vector2(520, 0)
	sheet.add_theme_stylebox_override("panel", Look.box(Color("d8ceb0"), Color.TRANSPARENT, 0, Vector2(40, 34)))
	center.add_child(sheet)
	_sheet = sheet
	Progress.open()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	sheet.add_child(column)
	_plan.texture = preload("res://assets/decals/map.png")
	_plan.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plan.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_plan.custom_minimum_size = Vector2(860, 582)
	column.add_child(_plan)
	_text = Look.label(column, "", 20, Color("2b2a25"))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_constant_override("line_spacing", 7)
	_count = Look.label(column, "", 15, Color("7a6c4a"))
	_layer.hide()


func focus(camera: Camera3D) -> bool:
	# The paper the player looks at, if any.
	_near = -1
	var best := 0.94
	for i: int in PLACES.size():
		var way: Vector3 = PLACES[i][0] - camera.global_position
		var aim := way.normalized().dot(-camera.global_basis.z)
		# The big plan hangs behind a table and is read from across it.
		if aim > best and way.length() < (2.7 if PLACES[i][3] == "NOTE_MAP" else REACH):
			_near = i
			best = aim
	if _near < 0 and not _held:
		close()
	return _near >= 0


func is_open() -> bool:
	return not _open.is_empty()


func close() -> void:
	_open = ""
	_held = false
	_layer.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if not _open.is_empty():
		close()
	elif allowed and _near >= 0:
		show_note(PLACES[_near][3])


func show_note(key: String) -> void:
	_open = key
	Progress.read(key)
	var plan := key == "NOTE_MAP"
	_plan.visible = plan
	_text.visible = not plan
	_text.text = key
	_count.text = "NOTE_MAP_HINT" if plan else tr("NOTE_COUNT") % [Progress.papers.size(), PLACES.size()]
	_sheet.reset_size()
	_layer.show()


func toggle_map() -> void:
	# The plan from the control post is remembered once it has been seen.
	if _open == "NOTE_MAP":
		close()
	elif "NOTE_MAP" in Progress.papers:
		show_note("NOTE_MAP")
		_held = true
