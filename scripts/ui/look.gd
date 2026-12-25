extends RefCounted
# One quiet visual language: thin type on darkness, no frames, light instead of colour.

const PAPER := Color("ecebe6")
const MUTED := Color(0.925, 0.92, 0.9, 0.55)
const AMBER := Color("ecebe6")
const DEEP := Color(0.02, 0.022, 0.024, 0.82)
static var _theme: Theme
static var _fonts: Dictionary = {}


static func box(fill: Color, edge: Color = Color.TRANSPARENT, line: int = 0, pad: Vector2 = Vector2(0, 9)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.border_width_bottom = line
	style.content_margin_left = pad.x
	style.content_margin_right = pad.x
	style.content_margin_top = pad.y
	style.content_margin_bottom = pad.y
	return style


static func thin(weight: int = 350, spread: int = 0) -> Font:
	# The system face, light cut. Nothing is shipped with the game.
	var key := "%d/%d" % [weight, spread]
	if not _fonts.has(key):
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Helvetica Neue", "Arial"])
		face.font_weight = weight
		face.multichannel_signed_distance_field = false
		face.fallbacks = [ThemeDB.fallback_font]
		var spaced := FontVariation.new()
		spaced.base_font = face
		spaced.spacing_glyph = spread
		_fonts[key] = spaced
	return _fonts[key]


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 17
	t.default_font = thin()
	for kind: String in ["Label", "LineEdit", "PopupMenu"]:
		t.set_color("font_color", kind, PAPER)
	var line := Color(1, 1, 1, 0.22)
	for kind: String in ["Button", "OptionButton", "CheckButton"]:
		t.set_color("font_color", kind, MUTED)
		for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
			t.set_color("font_%s_color" % state, kind, PAPER)
		t.set_color("font_disabled_color", kind, Color(MUTED, 0.25))
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			t.set_stylebox(state, kind, box(Color.TRANSPARENT))
	t.set_stylebox("normal", "OptionButton", box(Color.TRANSPARENT, line, 1, Vector2(2, 6)))
	t.set_stylebox("hover", "OptionButton", box(Color.TRANSPARENT, PAPER, 1, Vector2(2, 6)))
	t.set_stylebox("panel", "PanelContainer", box(Color.TRANSPARENT, Color.TRANSPARENT, 0, Vector2.ZERO))
	t.set_stylebox("panel", "PopupMenu", box(Color("101213"), Color.TRANSPARENT, 0, Vector2(12, 8)))
	t.set_stylebox("hover", "PopupMenu", box(Color(1, 1, 1, 0.07)))
	t.set_stylebox("normal", "LineEdit", box(Color.TRANSPARENT, line, 1, Vector2(2, 7)))
	t.set_stylebox("focus", "LineEdit", box(Color.TRANSPARENT, PAPER, 1, Vector2(2, 7)))
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 0, Vector2.ZERO))
	t.set_stylebox("fill", "ProgressBar", box(PAPER, Color.TRANSPARENT, 0, Vector2.ZERO))
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.16), Color.TRANSPARENT, 0, Vector2(0, 1)))
	t.set_stylebox("grabber_area", "HSlider", box(Color(1, 1, 1, 0.6), Color.TRANSPARENT, 0, Vector2(0, 1)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(PAPER, Color.TRANSPARENT, 0, Vector2(0, 1)))
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", _dot())
	for state: String in ["checked", "unchecked"]:
		t.set_icon(state, "CheckButton", _switch(state == "checked"))
	_theme = t
	return t


static func _dot() -> Texture2D:
	var image := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	for x: int in 12:
		for y: int in 12:
			image.set_pixel(x, y, Color(PAPER, clampf(5.6 - Vector2(x - 5.5, y - 5.5).length(), 0, 1)))
	return ImageTexture.create_from_image(image)


static func _switch(on: bool) -> Texture2D:
	var image := Image.create(38, 14, false, Image.FORMAT_RGBA8)
	var knob := Vector2(31 if on else 6.5, 6.5)
	for x: int in 38:
		for y: int in 14:
			var line := (0.55 if on else 0.22) if absf(y - 6.5) < 1.0 else 0.0
			image.set_pixel(x, y, Color(PAPER, maxf(line, (1.0 if on else 0.55) * clampf(6.0 - Vector2(x, y).distance_to(knob), 0, 1))))
	return ImageTexture.create_from_image(image)


static func label(parent: Node, text: String, size: int = 17, tint: Color = PAPER) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_override("font", thin())
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", tint)
	parent.add_child(node)
	return node


static func over_world(node: Label, size: int) -> void:
	# Bare text on the picture: a soft shadow instead of an outline.
	node.add_theme_font_override("font", thin(400))
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", PAPER)
	node.add_theme_constant_override("outline_size", 0)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	node.add_theme_constant_override("shadow_offset_x", 0)
	node.add_theme_constant_override("shadow_offset_y", 1)
	node.add_theme_constant_override("shadow_outline_size", 5)
