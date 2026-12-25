extends Node

signal speaking

const PCM = preload("res://scripts/audio/voice_pcm.gd")
const Output = preload("res://scripts/audio/voice_output.gd")

var _outputs: Dictionary[int, Output] = {}
var _next_time: Dictionary[int, int] = {}
var finished := false


func _ready() -> void:
	MicService.voice_packet.connect(_send)


func register(player: Node, id: int, slot: int, menu: Control) -> void:
	if id == multiplayer.get_unique_id():
		return
	var output := Output.new()
	player.get_node("Camera").add_child(output)
	output.setup(menu, slot)
	_outputs[id] = output
	player.tree_exiting.connect(_forget.bind(id), CONNECT_ONE_SHOT)


func _forget(id: int) -> void:
	_outputs.erase(id)
	_next_time.erase(id)


func set_finished(value: bool) -> void:
	finished = value
	if finished:
		for output: Output in _outputs.values():
			output.stop()


func _send(packet: PackedByteArray) -> void:
	if finished or _outputs.is_empty() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if multiplayer.is_server():
		speaking.emit()
		_deliver.rpc(1, packet)
	else:
		_submit.rpc_id(1, packet)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _submit(packet: PackedByteArray) -> void:
	if not multiplayer.is_server() or finished or packet.size() != PCM.BYTES:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not _outputs.has(sender):
		return
	# Allow a burst of four frames, then one packet every 30 ms.
	var now := Time.get_ticks_msec()
	var next := maxi(now, _next_time.get(sender, 0))
	if next > now + 90:
		return
	_next_time[sender] = next + 30
	speaking.emit()
	_outputs[sender].receive(packet)
	for id: int in _outputs:
		if id != sender:
			_deliver.rpc_id(id, sender, packet)


@rpc("authority", "call_remote", "unreliable", 1)
func _deliver(sender: int, packet: PackedByteArray) -> void:
	if not finished and _outputs.has(sender):
		_outputs[sender].receive(packet)
