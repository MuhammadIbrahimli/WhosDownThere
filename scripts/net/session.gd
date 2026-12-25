extends Node3D

const VoiceChat = preload("res://scripts/net/voice_chat.gd")
var _voice := VoiceChat.new()
const PLAYER: PackedScene = preload("res://scenes/player/player.tscn")
const Expedition = preload("res://scripts/systems/expedition.gd")
const Look = preload("res://scripts/ui/look.gd")
const Progress = preload("res://scripts/systems/progress.gd")
const PORT: int = 7000
const SPAWNS: Array[Vector3] = [
	Vector3(-0.67, 4.03, 47), Vector3(0.67, 4.03, 47),
	Vector3(-0.67, 4.03, 48.6), Vector3(0.67, 4.03, 48.6)
]

var _peer: ENetMultiplayerPeer
var _slots: Dictionary[int, int] = {}
@onready var _spawner: MultiplayerSpawner = $Spawner
@onready var _players: Node3D = $Players
@onready var _trip: Expedition = $Expedition
var _report: Dictionary = {}
var _lost := 0
var _landed := 0
@onready var _hint: Label = $Interaction/Hint
@onready var _menu: CanvasLayer = $SessionMenu
@onready var _address: LineEdit = $SessionMenu/Panel/Content/Address
@onready var _actions: VBoxContainer = $SessionMenu/Panel/Content/Actions


func _ready() -> void:
	Look.over_world(_hint, 17)
	Look.over_world($NoiseSystem/Presentation/Captions/Text, 17)
	$NoiseSystem/Presentation/Captions/Text.modulate.a = 0.7
	$Interaction.hide()
	_voice.name = "VoiceChat"
	add_child(_voice)
	_voice.speaking.connect($NoiseSystem.events.voice_activity)
	$Summary.leave_requested.connect(_leave)
	$Summary.replay_requested.connect(_restart)
	_spawner.spawn_function = _make_player
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connection_failed.connect(_leave.bind("NET_FAILED"))
	multiplayer.server_disconnected.connect(_leave.bind("NET_LOST"))
	_menu.solo_requested.connect(host.bind(true))
	_menu.quit_requested.connect(get_tree().quit)
	$Backpack.taken_out.connect(func(index: int) -> void: _take_out.rpc_id(1, index))
	_actions.get_node("Host").pressed.connect(host)
	_actions.get_node("Join").pressed.connect(_join_from_menu)
	_actions.get_node("Leave").pressed.connect(_leave)
	_actions.get_node("Resume").pressed.connect(_play)
	get_window().focus_exited.connect(_pause_input)


func host(alone: bool = false) -> void:
	# Alone is the same host, only closed to the network.
	if _peer:
		return
	var peer := ENetMultiplayerPeer.new()
	if alone:
		peer.set_bind_ip("127.0.0.1")
	var opened := peer.create_server(PORT, 3) == OK
	for extra: int in range(1, 6):
		if alone and not opened:
			opened = peer.create_server(PORT + extra, 3) == OK
	if not opened:
		_menu.state(false, "NET_HOST_ERROR")
		return
	peer.refuse_new_connections = alone
	_peer = peer
	multiplayer.multiplayer_peer = peer
	_peer_joined(1)
	$NoiseSystem.begin()
	_play()


func _join_from_menu() -> void:
	join(_address.text.strip_edges())


func join(address: String) -> void:
	if _peer:
		return
	var peer := ENetMultiplayerPeer.new()
	if not address.is_valid_ip_address() or peer.create_client(address, PORT) != OK:
		_menu.state(false, "NET_FAILED")
		return
	_peer = peer
	_show_menu("NET_CONNECTING")
	multiplayer.multiplayer_peer = peer


func _peer_joined(id: int) -> void:
	if not multiplayer.is_server() or _slots.has(id):
		return
	for slot: int in SPAWNS.size():
		if not _slots.values().has(slot):
			_slots[id] = slot
			_spawner.spawn([id, slot])
			if id != 1:
				$Extra.send_state(id)
				$Haul.send_state(id)
				$NoiseSystem.talk.send_state(id)
				$Things.send_state(id)
				$Works.send_state(id)
			if id != 1 and $NoiseSystem.events.occurred:
				$NoiseSystem.events.restore.rpc_id(id, $NoiseSystem.events.occurred)
			if _trip.finished:
				_results.rpc_id(id, _report)
			return


func _make_player(data: Array) -> Node:
	var player: CharacterBody3D = PLAYER.instantiate()
	player.connect("item_action", _item_action)
	player.connect("called", _called)
	player.connect("stepped", $NoiseSystem.step)
	player.connect("climbed", $NoiseSystem.climb)
	player.name = str(data[0])
	player.set("peer_id", data[0])
	player.set("slot", data[1])
	player.position = SPAWNS[data[1]]
	_voice.register(player, data[0], data[1] + 1, $SessionMenu/Panel/Content)
	if data[0] == multiplayer.get_unique_id():
		_landed = Time.get_ticks_msec()
		Progress.open()
		if data[0] == 1:
			player.set("gear", Progress.gear)
		else:
			_play.call_deferred()
			_my_gear.rpc_id.call_deferred(1, Progress.gear)
	return player


@rpc("any_peer", "call_remote", "reliable")
func _my_gear(bits: int) -> void:
	# Everyone brings what they bought on their own computer.
	var player := _players.get_node_or_null(str(multiplayer.get_remote_sender_id()))
	if multiplayer.is_server() and player:
		player.set("gear", bits & 7)


func _peer_left(id: int) -> void:
	if not _slots.has(id):
		return
	_slots.erase(id)
	$NoiseSystem.forget(id)
	_trip.disconnect_player(id)
	$Haul.release(id)
	var player: Node = _players.get_node_or_null(str(id))
	if player:
		player.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _peer and not _trip.finished and not _menu.visible and $NoiseSystem.talk.speaker == multiplayer.get_unique_id():
		for index: int in 4:
			if event.is_action_pressed("reply_%d" % (index + 1)):
				$NoiseSystem.talk.select_reply(index)
				return
	if _peer and not _trip.finished and not _menu.visible and event.is_action_pressed("backpack"):
		$Backpack.toggle(_trip, multiplayer.get_unique_id())
		return
	if _peer and not _trip.finished and not _menu.visible and event.is_action_pressed("map"):
		$Notes.toggle_map()
		return
	if $Backpack.visible and event.is_action_pressed("pause"):
		$Backpack.toggle(_trip, multiplayer.get_unique_id())
		return
	if _peer and not _trip.finished and event.is_action_pressed("pause"):
		if _menu.visible and _menu.back():
			return
		if _menu.visible and _actions.get_node("Resume").visible:
			_play()
		else:
			_pause_input()


func _play() -> void:
	if not _peer or _trip.finished:
		return
	_menu.close_pages()
	_menu.hide()
	$Interaction.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _called(player: CharacterBody3D, action: String) -> void:
	if _trip.finished or not multiplayer.is_server():
		return
	if action == "roll":
		$Boys.roll(player.get("peer_id"))
	else:
		$Extra.ask(player)


func _device(player: CharacterBody3D) -> Node:
	# A box and a door side by side: the one looked at more squarely answers.
	$Things.target(player)
	$Works.target(player)
	return $Works if $Works.score > $Things.score else $Things


func _item_action(player: CharacterBody3D, dropping: bool) -> void:
	if _trip.finished or not multiplayer.is_server():
		return
	if player.get("travelling"):
		return
	if not $Haul.held(player).is_empty():
		# With both hands on a load one can still climb and shoulder a door.
		var way: String = $Things.target(player) if _device(player) == $Things else $Works.target(player)
		if not dropping and (way in ["rungs", "mouth"] or way.begins_with("door_")):
			_device(player).interact(player)
		else:
			$Haul.release(player.get("peer_id"))
		return
	if not dropping and not _trip.target(player) and $Haul.grab(player):
		return
	if not dropping and not _trip.target(player) and $NoiseSystem.talk.speaker != player.get("peer_id") and _device(player).interact(player):
		return
	if not dropping and player.get("peer_id") == 1 and _trip.can_finish():
		var report := _trip.settle()
		if not report.is_empty():
			_results.rpc(report)
		return
	if $NoiseSystem.talk.speaker == player.get("peer_id"):
		return
	if not dropping and not _trip.target(player) and $NoiseSystem.talk.begin(player):
		return
	_trip.interact(player, dropping)


@rpc("any_peer", "call_local", "reliable")
func _take_out(index: int) -> void:
	if multiplayer.is_server():
		var player: CharacterBody3D = _players.get_node_or_null(str(multiplayer.get_remote_sender_id()))
		if player and not player.get("travelling"):
			_trip.take_out(player, index)


@rpc("authority", "call_local", "reliable")
func _results(report: Dictionary) -> void:
	if _report.is_empty():
		# The haul is split evenly.
		Progress.earn(int(report.get("total", 0)) / maxi(1, int(report.get("crew", 1))))
	_report = report
	_lost = report.get("lost", 0)
	_trip.finished = true
	_voice.set_finished(true)
	_menu.hide()
	$Interaction.hide()
	$NoiseSystem.set_physics_process(false)
	$NoiseSystem.events.restore($NoiseSystem.events.occurred)
	$NoiseSystem/Presentation.set_process(false)
	$NoiseSystem/Presentation.stop()
	for player: Node in _players.get_children():
		player.set_physics_process(false)
	$Backpack.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Summary.present(report, multiplayer.is_server())


func _restart() -> void:
	if multiplayer.is_server() and _trip.finished:
		_next_round.rpc()


@rpc("authority", "call_local", "reliable")
func _next_round() -> void:
	_clear_report()
	$NoiseSystem.events.reset()
	$NoiseSystem.talk.reset()
	var lost: int = _lost
	_landed = Time.get_ticks_msec()
	_lost = 0
	_trip.reset()
	if multiplayer.is_server():
		$NoiseSystem.begin()
	for player: CharacterBody3D in _players.get_children():
		if multiplayer.is_server():
			player.position = SPAWNS[_slots[player.get("peer_id")]]
			player.velocity = Vector3.ZERO
			player.stop_travel()
			player.set("light_on", false)
			player.set("burden", 0)
			if player.get("peer_id") == lost:
				# Last time somebody else came up in his place.
				player.position = $Extra.FAR[0]
				$Boys.note.call_deferred("LOST_LEFT", lost)
			elif lost:
				$Boys.note.call_deferred("LOST_FETCH", player.get("peer_id"))
		player.get_node("Camera").rotation = Vector3.ZERO
		player.set_physics_process(true)
	_play()


func _clear_report() -> void:
	_report = {}
	_voice.set_finished(false)
	$Summary.hide()
	$NoiseSystem.set_physics_process(true)
	$NoiseSystem/Presentation.set_process(true)


func _physics_process(_delta: float) -> void:
	if not _peer or _menu.visible or _trip.finished:
		return
	var id: int = multiplayer.get_unique_id()
	var player: CharacterBody3D = _players.get_node_or_null(str(id))
	if not player:
		return
	var target := _trip.target(player)
	var thing: String = _device(player).prompt(player) if not target else ""
	var haul: String = $Haul.prompt(player) if not target else ""
	var boy: int = $Extra.aimed(player)
	var talking: bool = $NoiseSystem.talk.available(player)
	var paper: bool = $Notes.focus(player.get_node("Camera"))
	$Notes.allowed = paper and not target and thing.is_empty() and not talking
	if not $NoiseSystem.talk.line.is_empty() or player.get("travelling") or $Backpack.visible or $Notes.is_open():
		_hint.text = ""
	elif not player.crouched and player.position.y < 1.0 and player.position.x > 3.7 and player.position.z > 31.6 and thing.is_empty():
		_hint.text = "HINT_CROUCH"
	elif not haul.is_empty() and (thing.is_empty() or $Haul.held(player).is_empty() or not ($Things.target(player) in ["rungs", "mouth"] or $Works.target(player).begins_with("door_"))):
		_hint.text = haul
	elif target:
		_hint.text = "BAG_FULL" if _trip.inventory(id).size() >= _trip.capacity(id) else tr("LOOT_TAKE") % tr(target.definition.title)
	elif not thing.is_empty():
		_hint.text = thing
	elif $Notes.allowed:
		_hint.text = "NOTE_READ"
	elif player.position.y < -0.5 and player.position.z > -2.0 and $Depth.flooded():
		_hint.text = "HINT_DEEP"
	elif talking:
		_hint.text = "TALK_START" if $NoiseSystem.talk.awake() else "TALK_WAKE"
	elif _trip.in_camp(player):
		if boy:
			_hint.text = $Boys.title($Extra.looks_like(boy))
		elif not _trip.departed:
			_hint.text = tr("WHO_YOU") % $Boys.title(player.slot) if Time.get_ticks_msec() - _landed < 11000 else tr("TRIP_GO")
		elif not _trip.can_finish():
			_hint.text = "TRIP_RETURN"
		else:
			_hint.text = "TRIP_FINISH" if id == 1 else "TRIP_HOST"
	elif boy:
		# The same name for both of them: the hint does not know either.
		_hint.text = $Boys.title($Extra.looks_like(boy)) + (tr("ASK_WHO") if $Extra.may_ask(player) else "")
	elif $NoiseSystem.can_feed(player):
		_hint.text = "FOOD_DROP"
	elif not player.light_on and not $Things.power and player.position.y < 2:
		_hint.text = "CASE_LIGHT"
	else:
		_hint.text = ""


func _pause_input() -> void:
	if _peer and not _menu.visible and not _trip.finished:
		_show_menu("NET_CONTROLS")


func _show_menu(message: String) -> void:
	$Backpack.close()
	$Notes.close()
	$Interaction.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu.show()
	_menu.state(_peer != null, message)


func _leave(message: String = "NET_PROMPT") -> void:
	_clear_report()
	$NoiseSystem.reset()
	if _peer:
		_peer.close()
		multiplayer.multiplayer_peer = null
		_peer = null
	_slots.clear()
	_lost = 0
	_trip.reset()
	for player: Node in _players.get_children():
		_players.remove_child(player)
		player.queue_free()
	$PreviewCamera.make_current()
	_show_menu(message)
