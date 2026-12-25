extends VBoxContainer
# Conversation as bare text over the picture: his words, then what can be answered.

const Look = preload("res://scripts/ui/look.gd")
@onready var talk: Node = $"../../NoiseSystem".talk
var _answer := Label.new()
var _rows: Array[Label] = []
var _revision := -1
var _language := ""
var _alpha := 0.0
var _asking := false
@onready var _stage: Node = talk.noise.get_node("Presentation")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -330
	offset_right = 330
	offset_bottom = -54
	offset_top = -54
	grow_vertical = GROW_DIRECTION_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 5)
	add_child(_answer)
	Look.over_world(_answer, 21)
	_answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_answer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap := Control.new()
	gap.custom_minimum_size.y = 10
	add_child(gap)
	for i: int in 4:
		var row := Label.new()
		add_child(row)
		Look.over_world(row, 17)
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.modulate.a = 0.72
		_rows.append(row)
	hide()


func _process(delta: float) -> void:
	visible = not talk.line.is_empty()
	if not visible:
		_alpha = 0
		return
	_alpha = move_toward(_alpha, 1.0, delta * 5)
	modulate.a = _alpha
	var asking: bool = not _stage._pending.is_empty() and not talk.reply.is_empty()
	if asking != _asking:
		_asking = asking
		_revision = -1
	if _revision == talk.turn and _language == TranslationServer.get_locale():
		return
	_revision = talk.turn
	_language = TranslationServer.get_locale()
	_alpha = 0.25
	if _asking:
		_answer.text = tr("TALK_TEAM") % tr(talk.reply)
		for row: Label in _rows:
			row.hide()
		return
	_answer.text = tr(talk.line)
	var choices: Array = talk.options() if talk.speaker == multiplayer.get_unique_id() else []
	for i: int in _rows.size():
		_rows[i].visible = i < choices.size()
		if i < choices.size():
			_rows[i].text = "%d   %s" % [i + 1, tr(choices[i])]
	if talk.speaker != 0 and choices.is_empty():
		_rows[0].visible = true
		_rows[0].text = tr("TALK_TEAM") % tr(talk.reply) if not talk.reply.is_empty() else ""
