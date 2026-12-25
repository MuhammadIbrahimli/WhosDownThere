extends CanvasLayer
# The open backpack: what is inside, seen as it is. A click puts a thing down.

signal taken_out(index: int)

const Look = preload("res://scripts/ui/look.gd")
const Item = preload("res://scripts/items/case.gd")
var _cells: Array[Button] = []
var _title: Label
var _name: Label
var _icons: Dictionary = {}
var _trip: Node
var _id := 0
var _shown: Array = []


func _ready() -> void:
	layer = 4
	hide()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.theme = Look.theme()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	_title = Look.label(column, "", 22)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for i: int in 12:
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(150, 120)
		cell.expand_icon = true
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.focus_mode = Control.FOCUS_NONE
		cell.add_theme_stylebox_override("normal", Look.box(Color(1, 1, 1, 0.035), Color.TRANSPARENT, 0, Vector2(4, 4)))
		cell.add_theme_stylebox_override("hover", Look.box(Color(1, 1, 1, 0.09), Color.TRANSPARENT, 0, Vector2(4, 4)))
		cell.add_theme_stylebox_override("pressed", Look.box(Color(1, 1, 1, 0.13), Color.TRANSPARENT, 0, Vector2(4, 4)))
		cell.add_theme_stylebox_override("disabled", Look.box(Color(1, 1, 1, 0.02), Color.TRANSPARENT, 0, Vector2(4, 4)))
		cell.pressed.connect(func() -> void: taken_out.emit(i))
		cell.mouse_entered.connect(_describe.bind(i))
		grid.add_child(cell)
		_cells.append(cell)
	_name = Look.label(column, "", 17, Look.MUTED)
	_name.custom_minimum_size.y = 26


func toggle(trip: Node, id: int) -> void:
	if visible:
		close()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	_trip = trip
	_id = id
	_shown = [null]
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	hide()


func _process(_delta: float) -> void:
	if not visible or not _trip:
		return
	var bag: Array = _trip.inventory(_id)
	if bag == _shown:
		return
	_shown = bag
	_title.text = tr("BAG_TITLE") % [bag.size(), _trip.capacity(_id)]
	for i: int in _cells.size():
		_cells[i].visible = i < _trip.capacity(_id)
		_cells[i].disabled = i >= bag.size()
		_cells[i].icon = _icon(bag[i].definition.title) if i < bag.size() else null
	_name.text = "BAG_EMPTY" if bag.is_empty() else "BAG_HELP"


func _describe(index: int) -> void:
	if index < _shown.size() and _shown[index]:
		var item: Item = _shown[index]
		_name.text = tr("BAG_ITEM") % [tr(item.definition.title), item.value()]


func _icon(title: String) -> Texture2D:
	# One photograph of the real model per kind of thing.
	if _icons.has(title):
		return _icons[title].get_texture()
	var room := SubViewport.new()
	room.size = Vector2i(300, 240)
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(room)
	var model := Node3D.new()
	room.add_child(model)
	Item.build(model, title)
	model.rotation.y = 0.5
	var box := AABB()
	# Seen from the front and a little above.
	var sight := Basis.looking_at(Vector3(0, -0.75, -1))
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.is_queued_for_deletion() or part.get_parent().is_queued_for_deletion():
			continue
		part.visibility_range_end = 0
		var bounds := Transform3D(sight.inverse(), Vector3.ZERO) * (part.global_transform * part.get_aabb())
		box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
	var eye := Camera3D.new()
	room.add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = maxf(maxf(box.size.y, box.size.x * 0.8) * 1.04, 0.05)
	eye.transform = Transform3D(sight, sight * box.get_center() + sight.z * 2.0)
	eye.near = 0.01
	for data: Array in [[Vector3(-0.9, 0.6, 0), 1.6], [Vector3(-0.4, -2.2, 0), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = data[0]
		sun.light_energy = data[1]
		room.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.7, 0.74, 0.8)
	air.environment.ambient_light_energy = 0.5
	room.add_child(air)
	_icons[title] = room
	return room.get_texture()
