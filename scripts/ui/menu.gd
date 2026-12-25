extends CanvasLayer
# Main menu and pause: a column on the left, the living yard behind it.

signal solo_requested
signal quit_requested

const Look = preload("res://scripts/ui/look.gd")
const Options = preload("res://scripts/ui/settings_panel.gd")
const Intro = preload("res://scripts/ui/mic_intro.gd")
@onready var _panel: PanelContainer = $Panel
@onready var _content: VBoxContainer = $Panel/Content
@onready var _status: Label = $Panel/Content/Status
@onready var _address: LineEdit = $Panel/Content/Address
@onready var _actions: VBoxContainer = $Panel/Content/Actions
var options := Options.new()
var intro := Intro.new()
var gear := preload("res://scripts/ui/gear_panel.gd").new()
var _joining := false
var _in_game := false
var _busy := false


func _ready() -> void:
	layer = 5
	_panel.theme = Look.theme()
	var shop := Button.new()
	shop.name = "Gear"
	shop.text = "GEAR_TITLE"
	_actions.add_child(shop)
	_actions.move_child(shop, _actions.get_node("Settings").get_index())
	shop.pressed.connect(open_gear)
	$Panel/Content/Title.add_theme_font_override("font", Look.thin(250, 2))
	$Panel/Content/Title.add_theme_font_size_override("font_size", 42)
	$Panel/Content/Tagline.add_theme_color_override("font_color", Look.MUTED)
	_status.add_theme_color_override("font_color", Look.PAPER)
	for button: Button in _actions.get_children() + [$Panel/Content/Language]:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 42
		button.add_theme_font_size_override("font_size", 21)
	$Panel/Content/Language.add_theme_font_size_override("font_size", 15)
	$Panel/Content/Language.custom_minimum_size.y = 36
	_actions.get_node("Solo").pressed.connect(solo_requested.emit)
	_actions.get_node("Friend").pressed.connect(_toggle_join)
	_actions.get_node("Settings").pressed.connect(open_settings)
	_actions.get_node("Quit").pressed.connect(quit_requested.emit)
	_address.text_submitted.connect(func(_text: String) -> void: _actions.get_node("Join").pressed.emit())
	add_child(options)
	options.closed.connect(_restore)
	add_child(gear)
	gear.closed.connect(_restore)
	add_child(intro)
	intro.closed.connect(_restore)
	state(false, "NET_PROMPT")
	if not Settings.intro_seen and DisplayServer.get_name() != "headless":
		_panel.hide()
		intro.open()


func state(in_game: bool, message: String) -> void:
	_in_game = in_game
	_busy = message == "NET_CONNECTING"
	if in_game:
		_joining = false
	_status.text = message
	_refresh()


func close_pages() -> void:
	options.hide()
	gear.hide()
	intro.hide()
	_panel.show()


func _toggle_join() -> void:
	_joining = not _joining
	_refresh()
	if _joining:
		_address.grab_focus()
		_address.select_all()


func _process(delta: float) -> void:
	# The picture steps back while a page is open.
	var shade: TextureRect = $Shade
	shade.anchor_right = lerpf(shade.anchor_right, 0.95 if options.visible or intro.visible or gear.visible else 0.62, 1.0 - exp(-9.0 * delta))


func _refresh() -> void:
	$Panel/Content/Tagline.visible = not _in_game
	_address.visible = _joining and not _in_game
	for id: String in ["Solo", "Host", "Friend", "Gear", "Quit"]:
		_actions.get_node(id).visible = not _in_game
	_actions.get_node("Join").visible = _joining and not _in_game
	_actions.get_node("Leave").visible = _in_game
	_actions.get_node("Resume").visible = _in_game and not _busy


func open_settings() -> void:
	_panel.hide()
	options.open()


func open_gear() -> void:
	_panel.hide()
	gear.open()


func _restore() -> void:
	_panel.show()
	_actions.get_node("Settings").grab_focus()


func back() -> bool:
	# True when Escape was used up by an open page.
	if options.visible:
		options.close()
		return true
	if gear.visible:
		gear.close()
		return true
	return intro.visible
