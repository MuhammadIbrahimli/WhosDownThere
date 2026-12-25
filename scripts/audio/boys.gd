extends Node3D
# Voices of the four classmates: the roll call, questions to the man downstairs and a few words at the right moment.
# All lines are recorded beforehand. Nothing said into a microphone is ever stored or repeated.

const NAMES := ["BOY_NAME_0", "BOY_NAME_1", "BOY_NAME_2", "BOY_NAME_3"]
const HUSH := 14.0
const ROLL_PAUSE := 11.0
var _said: Dictionary = {}
var _quiet_until := 0.0
var _roll_until := 0.0
var _clock := 0.0
@onready var _players: Node3D = $"../Players"
@onready var _noise: Node = $"../NoiseSystem"
@onready var _extra: Node3D = $"../Extra"


func reset() -> void:
	_said.clear()
	_quiet_until = 0
	_roll_until = 0
	for child: Node in get_children():
		child.queue_free()


func _process(delta: float) -> void:
	_clock += delta


# ---- host ----------------------------------------------------------------

func say(id: int, key: String) -> void:
	# At once: somebody did something that speaks aloud.
	_quiet_until = _clock + 4.0
	_voice.rpc(id, key)


func remark(id: int, key: String, wait: float = 0.6) -> void:
	# A word in passing: each once per visit, rarely, never over other talk.
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server() or _said.has(key) or _clock < _quiet_until or _noise.talk.speaker or not _players.has_node(str(id)):
		return
	_said[key] = true
	_quiet_until = _clock + HUSH
	later(id, key, wait)


func later(id: int, key: String, wait: float) -> void:
	var turn := create_tween()
	turn.tween_interval(wait)
	turn.tween_callback(func() -> void:
		if multiplayer.has_multiplayer_peer() and _players.has_node(str(id)):
			_voice.rpc(id, key))


func anyone(key: String, at: Vector3, wait: float = 1.2) -> void:
	# Whoever stands closest says it.
	var best: Node3D
	for player: Node3D in _players.get_children():
		if player.position.distance_to(at) < 14.0 and (not best or player.position.distance_to(at) < best.position.distance_to(at)):
			best = player
	if best:
		remark(best.get("peer_id"), key, wait)


func note(key: String, id: int = 0) -> void:
	if id == 1 or id in multiplayer.get_peers():
		_note.rpc_id(id, key)
	elif id == 0:
		_note.rpc(key)


func roll(caller: int) -> void:
	# Everyone gives a number in turn, as at every school outing. One voice may turn out to be spare.
	if not multiplayer.is_server() or _clock < _roll_until or _noise.talk.speaker:
		return
	_roll_until = _clock + ROLL_PAUSE
	_quiet_until = _clock + ROLL_PAUSE
	var order: Array = _players.get_children()
	order.sort_custom(func(a: Node, b: Node) -> bool: return a.get("slot") < b.get("slot"))
	var turns: Array = [[0.0, caller, "BOY_CALL"]]
	var at := 1.5
	var echo := 0.0
	var same := ""
	for i: int in order.size():
		turns.append([at, order[i].get("peer_id"), "BOY_NUM_%d" % (i + 1)])
		if order[i].get("peer_id") == _extra.who:
			echo = at + 0.75
			same = "BOY_NUM_%d" % (i + 1)
		at += 0.95
	if _extra.here():
		if _extra.reply == _extra.Reply.ECHO and not same.is_empty():
			turns.append([echo, -1, same])
		elif _extra.reply == _extra.Reply.NEXT:
			turns.append([at + 0.9, -1, "BOY_NUM_%d" % (order.size() + 1)])
	_chorus.rpc(turns)


# ---- everyone ------------------------------------------------------------

func title(slot: int) -> String:
	return tr(NAMES[slot % NAMES.size()])


static func clip(slot: int, key: String) -> AudioStream:
	var path := "res://assets/voice/%s/boy%d/%s.ogg" % [TranslationServer.get_locale().left(2), slot % 4, key]
	return load(path) if ResourceLoader.exists(path) else null


@rpc("authority", "call_local", "reliable")
func _chorus(turns: Array) -> void:
	for turn: Array in turns:
		var wait := create_tween()
		wait.tween_interval(maxf(turn[0], 0.01))
		wait.tween_callback(utter.bind(turn[1], turn[2]))


@rpc("authority", "call_local", "reliable")
func _voice(id: int, key: String) -> void:
	utter(id, key)


@rpc("authority", "call_local", "reliable")
func _note(key: String) -> void:
	_noise.get_node("Presentation").hold_caption(tr(key), 4.0)


func utter(id: int, key: String, caption: bool = true) -> float:
	# Plays one line from the mouth of that boy. Returns how long it lasts.
	var node: Node3D = _extra._figure if id == -1 else _players.get_node_or_null(str(id)) as Node3D
	if not node:
		return 0.0
	var slot: int = _extra.look if id == -1 else node.get("slot")
	var sound := clip(slot, key)
	var length := sound.get_length() if sound else 1.2
	if sound and Settings.barks:
		var player := AudioStreamPlayer3D.new()
		player.stream = sound
		player.bus = &"World"
		player.unit_size = 3.5
		player.max_distance = 26
		# The spare one answers under his breath.
		player.volume_db = -9.0 if id == -1 else 1.0
		player.position = Vector3(0, 1.0 if node.get("crouched") else 1.55, 0)
		node.add_child(player)
		player.finished.connect(player.queue_free)
		player.play()
	var boy: Node = _extra._boy if id == -1 else node.get("_figure")
	boy.set("speech", length)
	var camera := get_viewport().get_camera_3d()
	if caption and camera and camera.global_position.distance_to(node.global_position) < 18.0:
		_noise.get_node("Presentation").hold_caption("%s: %s" % [title(slot), tr(key)], length + 0.5)
	return length
