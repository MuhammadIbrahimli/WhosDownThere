extends Node
# Talking with the man downstairs. He stays on his bed: he wakes, answers, grumbles and goes back to sleep.

const Sleep = preload("res://scripts/encounters/sleeper_state.gd")
const TOPICS := ["FUSE", "WHEEL", "NIGHT", "ALONE", "HOME", "LIGHT", "DOOR", "BELT", "DOWN", "BOARD", "COUNT", "WAY", "FOOD", "LOOT"]
const OFFER: Array[String] = ["ASK_YES", "ASK_CANCEL"]
const SULK := 45.0

var speaker := 0
var turn := 0
var line := ""
var reply := ""
var asked_by := 0
var offended := false
var asked: Dictionary = {}
var _choices: Array = []
var _met := false
var _deadline := 0.0
var _jolts := 0
var _jolt_until := -1.0
var _calm_at := 0.0
@onready var noise: Node = get_parent()
@onready var players: Node3D = $"../../Players"
@onready var trip: Node = $"../../Expedition"
@onready var things: Node = $"../../Things"


func reset() -> void:
	speaker = 0
	line = ""
	reply = ""
	asked_by = 0
	offended = false
	asked = {}
	_choices = []
	_met = false
	_jolts = 0
	_jolt_until = -1
	noise.events.dialogue_active = false


func face() -> Vector3:
	return noise.REST + (Vector3(-0.22, 0.97, 0) if awake() else Vector3(-0.5, 0.28, 0))


func awake() -> bool:
	return noise.kind == noise.Kind.HUMAN and noise.plan and (not noise.plan.sleeping() or noise.stage == Sleep.Stage.AWAKE)


func reachable(player: CharacterBody3D, aimed: bool) -> bool:
	if not player or noise.kind != noise.Kind.HUMAN or not noise.plan:
		return false
	var camera: Camera3D = player.get_node("Camera")
	var eye := camera.global_position
	var target := face()
	if eye.distance_to(target) > (2.7 if aimed else 3.6) or noise._blocked(eye, target):
		return false
	return not aimed or -camera.global_basis.z.dot(eye.direction_to(target)) > 0.88


func available(player: CharacterBody3D) -> bool:
	return not speaker and not offended and reachable(player, true)


func begin(player: CharacterBody3D) -> bool:
	if not multiplayer.is_server() or trip.finished or not available(player):
		return false
	var greeting := "TALK_AGAIN" if _met else "TALK_HELLO"
	if not awake():
		noise.rouse("WAKE_TOUCH")
		greeting = "TALK_WOKEN_AGAIN" if _met else "TALK_WOKEN"
	elif not _met and noise.wake_cause == "WAKE_SIREN":
		greeting = "TALK_SIREN"
	_met = true
	_publish(player.get("peer_id"), greeting)
	return true


func options() -> Array:
	return _choices if speaker else []


func _topics() -> Array:
	# Host: at most three questions at a time, follow-ups first, and a goodbye.
	if line == "TALK_OFFER":
		return OFFER
	var rows: Array[String] = []
	for topic: String in TOPICS:
		if rows.size() == 3:
			break
		if not asked.has(topic) and _fits(topic):
			rows.append("ASK_" + topic)
	rows.append("ASK_BYE")
	return rows


func _fits(topic: String) -> bool:
	match topic:
		"LIGHT":
			return not things.power and things.fuses < 2
		"FUSE":
			return asked.has("LIGHT") and things.fuses < 2 and not _fuse_place().is_empty()
		"WHEEL":
			return asked.has("DOOR") and not things.wheel_on and not things.place_of("wheel").is_empty()
		"DOWN":
			return not things.get_node("../Works").drained
		"BELT":
			return asked.has("DOWN") and not things.get_node("../Works").belt_on and not things.place_of("belt").is_empty()
		"BOARD":
			return not things.get_node("../Works").tag_back
		"ALONE":
			return asked.has("HOME")
		"COUNT":
			return noise.elapsed > 45.0 and asked.has("HOME")
		"NIGHT":
			return asked.has("ALONE") and asked.has("DOOR")
		"FOOD":
			return $"../../battery".reserved and noise.food_position == Vector3.ZERO
	return true


func _fuse_place() -> String:
	var spot: String = things.place_of("fuse_a")
	return spot if not spot.is_empty() else things.place_of("fuse_b")


func select_reply(index: int) -> void:
	if speaker != multiplayer.get_unique_id():
		return
	if multiplayer.is_server():
		answer(1, turn, index)
	else:
		_request.rpc_id(1, turn, index)


@rpc("any_peer", "call_remote", "reliable")
func _request(expected: int, index: int) -> void:
	if multiplayer.is_server():
		answer(multiplayer.get_remote_sender_id(), expected, index)


func answer(id: int, expected: int, index: int) -> void:
	if not multiplayer.is_server() or trip.finished or not speaker or id != speaker or expected != turn:
		return
	var player: CharacterBody3D = players.get_node_or_null(str(id))
	if not reachable(player, false):
		_publish(0, "")
		return
	var choices := options()
	if index < 0 or index >= choices.size():
		return
	var choice: String = choices[index]
	var topic := choice.trim_prefix("ASK_")
	match topic:
		"BYE":
			_publish(0, "TALK_BYE", choice)
		"FOOD":
			_publish(id, "TALK_OFFER", choice)
		"YES":
			_publish(id, "TALK_TRADED" if trip.trade_bread(player) else "TALK_FULL", choice)
		"CANCEL":
			asked["FOOD"] = true
			_publish(id, "TALK_CANCEL", choice)
		_:
			var text := "TALK_" + topic
			if topic == "FUSE":
				text = _fuse_place()
			elif topic == "WHEEL":
				text = things.place_of("wheel")
			elif topic == "BELT":
				text = things.place_of("belt")
			elif topic == "COUNT":
				# He lies here and listens to the steps above and behind the wall.
				text = "TALK_COUNT_MORE" if $"../../Extra".here() else "TALK_COUNT_SAME"
			asked[topic] = true
			_publish(id, text, choice)


func disconnect_peer(id: int) -> void:
	if speaker == id:
		_publish(0, "")


func _publish(id: int, text: String, choice: String = "") -> void:
	_deadline = noise.elapsed + (120.0 if id else 6.5)
	line = text
	_sync.rpc(turn + 1, id, text, choice, offended, _topics() if id else [])


func send_state(id: int) -> void:
	_sync.rpc_id(id, turn, speaker, line, reply, offended, _choices)


@rpc("authority", "call_local", "reliable")
func _sync(revision: int, id: int, text: String, choice: String, upset: bool, choices: Array) -> void:
	turn = revision
	asked_by = (id if id else speaker) if not choice.is_empty() else 0
	speaker = id
	line = text
	reply = choice
	offended = upset
	_choices = choices
	noise.events.dialogue_active = speaker != 0


func hear_shout(player: CharacterBody3D, level: float) -> void:
	if level >= 0.86 and awake() and reachable(player, false):
		jolt("TALK_LOUD")


func jolt(text: String) -> void:
	# Host: stepped on, hit or shouted at. A person startles, asks what that was for and may stop talking.
	if noise.kind != noise.Kind.HUMAN or noise.elapsed < _jolt_until or offended:
		return
	_jolt_until = noise.elapsed + 4.0
	_jolts += 1
	if not awake():
		noise.rouse("WAKE_TOUCH")
	if _jolts >= 3:
		offended = true
		_calm_at = noise.elapsed + SULK
		_publish(0, "TALK_UPSET")
		return
	_met = true
	_publish(0, text)


func advance(_delta: float) -> void:
	if not line.is_empty() and noise.elapsed >= _deadline:
		_publish(0, "")
	if speaker and not reachable(players.get_node_or_null(str(speaker)), false):
		_publish(0, "")
	if offended and noise.elapsed >= _calm_at:
		_jolts = 1
		offended = false
		_publish(0, "")
