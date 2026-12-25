extends Node3D
# Doors and machines: the host decides, everybody gets one packet with the whole state.

const Soundscape = preload("res://scripts/audio/soundscape.gd")
const Machines = preload("res://scripts/rooms/machines.gd")
const Item = preload("res://scripts/items/case.gd")
const FRAMES := 8
const PUMPING := 42.0
var machines := Machines.new()
var score := 0.0
var belt_on := false
var drained := false
var tag_back := false
var searched := false
var rack_on := false
var frame := -1
var shut := 0
# Hooks of the time board without a tag, one bit each. The seventeenth is empty from the start.
var taken := 0
var _lent := -1
var _spare := 7
var _doors: Array[Dictionary] = []
var _busy: Dictionary = {}
var _gate := 0.0
var _asker := Vector3.ZERO
var _engine := AudioStreamPlayer3D.new()
@onready var _things: Node3D = $"../Things"
@onready var _trip: Node = $"../Expedition"
@onready var _depth: Node3D = $"../Depth"
@onready var _players: Node3D = $"../Players"


func _ready() -> void:
	add_child(machines)
	for leaf: Node3D in get_tree().get_nodes_in_group("doors"):
		_adopt(leaf)
	_engine.stream = Soundscape._looped(preload("res://assets/sfx/work_pump.wav"))
	_engine.bus = &"World"
	_engine.volume_db = -6
	_engine.unit_size = 3.0
	_engine.max_distance = 26
	add_child(_engine)
	_engine.position = Machines.SPOTS.belt
	_apply(true)


func _adopt(leaf: Node3D) -> void:
	# A shut leaf is solid, an open one lets people pass, as before.
	var size: Vector2 = leaf.get_meta("size")
	var hub: Node3D = leaf.get_parent()
	var body := StaticBody3D.new()
	hub.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + 0.04, size.y, 0.07)
	shape.shape = box
	shape.position = Vector3(0, size.y / 2, leaf.position.z)
	body.add_child(shape)
	_doors.append({"leaf": leaf, "hub": hub, "shape": shape, "open": float(leaf.get_meta("open")), "width": size.x})


func begin(round_seed: int) -> void:
	reset()
	var rng := RandomNumberGenerator.new()
	rng.seed = round_seed ^ 0x77d1
	for i: int in _doors.size():
		if rng.randf() < 0.45:
			shut |= 1 << i
	_spare = rng.randi_range(5, 15)
	_share(true)


func reset() -> void:
	belt_on = false
	drained = false
	tag_back = false
	searched = false
	rack_on = false
	frame = -1
	shut = 0
	taken = 0
	_lent = -1
	_gate = 0
	_busy.clear()
	_apply(true)


# ---- looking and prompts -------------------------------------------------

func _points() -> Dictionary:
	var spots: Dictionary = Machines.SPOTS.duplicate()
	for i: int in _doors.size():
		var door: Dictionary = _doors[i]
		var leaf: Node3D = door.leaf
		if leaf.global_position.distance_squared_to(_asker) < 12.0:
			spots["door_%d" % i] = leaf.to_global(Vector3(door.width - 0.14, 1.05, 0))
	return spots


func target(player: CharacterBody3D) -> String:
	score = 0.0
	if not player or player.get("travelling"):
		return ""
	_asker = player.position + Vector3.UP
	var found: Array = _things.aimed(player, _points(), _useful)
	score = found[1]
	return found[0]


func _useful(id: String) -> bool:
	match id:
		"belt":
			return not belt_on
		"pump":
			return belt_on and not drained
		"coat":
			return not searched
	return true


func prompt(player: CharacterBody3D) -> String:
	var id := target(player)
	if id.is_empty():
		return ""
	if id.begins_with("door_"):
		return "WORK_OPEN" if shut & (1 << int(id.trim_prefix("door_"))) else "WORK_SHUT"
	match id:
		"belt":
			return "WORK_BELT" if _things._carried(player, "LOOT_BELT") else "WORK_NO_BELT"
		"pump":
			return "WORK_PUMP" if _things.power else "WORK_NO_POWER"
		"projector":
			if frame < 0 and not _things._carried(player, "LOOT_FILM"):
				return "WORK_FILM_NONE"
			if not _things.power:
				return "WORK_NO_POWER"
			return "WORK_FILM" if frame < 0 else ("WORK_FRAME" if frame < FRAMES else "WORK_FILM_OUT")
		"board":
			if _things._carried(player, "LOOT_TAG"):
				return "WORK_TAG"
			var own: int = player.get("slot")
			return tr("WORK_RETURN" if taken & (1 << own) else "WORK_TAKE") % (own + 1)
	return "WORK_" + id.to_upper()


# ---- rules ---------------------------------------------------------------

func interact(player: CharacterBody3D) -> bool:
	if not multiplayer.is_server():
		return false
	var id := target(player)
	if id.is_empty():
		return false
	var now := Time.get_ticks_msec()
	if now < int(_busy.get(id, 0)):
		return true
	_busy[id] = now + 800
	if id.begins_with("door_"):
		_push(int(id.trim_prefix("door_")), player)
		return true
	var at: Vector3 = Machines.SPOTS[id]
	match id:
		"belt":
			var part: Item = _things._carried(player, "LOOT_BELT")
			if part:
				_trip.consume(part)
				belt_on = true
				_cue.rpc("fuse", at)
				_share()
		"pump":
			_cue.rpc("fuse", at)
			if _things.power:
				drained = true
				_share()
				if _players.get_child_count() > 1:
					$"../Boys".remark(player.get("peer_id"), "BOY_BELOW", 5.0)
		"projector":
			_project(player)
		"board":
			var tag: Item = _things._carried(player, "LOOT_TAG")
			if tag:
				_trip.consume(tag)
				tag_back = true
				_share()
				_farewell.rpc()
			else:
				taken ^= 1 << int(player.get("slot"))
				_cue.rpc("tag", at)
				_share()
		"coat":
			searched = true
			_cue.rpc("cloth", at)
			_trip.reveal("tag", Machines.TAG_HOME)
			_share()
		"rack":
			rack_on = not rack_on
			_cue.rpc("fuse", at)
			_share()
		"siren":
			_busy[id] = now + 6500
			_cue.rpc("siren", at)
			$"../NoiseSystem".rouse("WAKE_SIREN")
		"bag":
			_busy[id] = now + 1800
			_cue.rpc("bag", at)
	return true


func _project(player: CharacterBody3D) -> void:
	if not _things.power:
		return
	var at: Vector3 = Machines.SPOTS.projector
	if frame < 0:
		var film: Item = _things._carried(player, "LOOT_FILM")
		if not film:
			return
		_trip.consume(film)
		frame = 0
	elif frame < FRAMES:
		frame += 1
		if frame == FRAMES:
			_behind.rpc()
	else:
		frame = -1
		_trip.reveal("film", Machines.FILM_HOME)
	_cue.rpc("slide", at)
	_share()


func _push(index: int, player: CharacterBody3D) -> void:
	var door: Dictionary = _doors[index]
	if shut & (1 << index):
		shut &= ~(1 << index)
	else:
		if occupied(index):
			return
		shut |= 1 << index
	_cue.rpc("door", door.leaf.global_position + Vector3.UP)
	$"../NoiseSystem".climb(player.position)
	_share()


func occupied(index: int) -> bool:
	# Nobody gets a steel leaf through the shoulder.
	var door: Dictionary = _doors[index]
	for player: CharacterBody3D in _players.get_children():
		var at: Vector3 = door.hub.to_local(player.position)
		if absf(at.x) < door.width / 2 + 0.3 and absf(at.z - door.shape.position.z) < 0.42 and absf(at.y) < 1.5:
			return true
	return false


func lend(out: bool = true) -> void:
	# Whoever walks along with you has taken a tag as well: one hook more is empty.
	if out and _lent < 0:
		_lent = _spare
		taken |= 1 << _lent
	elif not out and _lent >= 0:
		taken &= ~(1 << _lent)
		_lent = -1
	_share()


func shut_between(from: Vector3, to: Vector3) -> int:
	for i: int in _doors.size():
		if not shut & (1 << i):
			continue
		var door: Dictionary = _doors[i]
		var a: Vector3 = door.hub.to_local(from)
		var b: Vector3 = door.hub.to_local(to)
		var plane: float = door.shape.position.z
		if absf(a.y) < 1.5 and absf(b.x) < door.width / 2 + 0.3 and (a.z - plane) * (b.z - plane) < 0:
			return i
	return -1


func let_in(index: int) -> void:
	shut &= ~(1 << index)
	_cue.rpc("door", _doors[index].leaf.global_position + Vector3.UP)
	_share()


func draught(near: Vector3) -> int:
	# An open door some steps away that nobody stands in, or -1.
	for i: int in _doors.size():
		var at: Vector3 = _doors[i].hub.global_position
		var away := at.distance_to(near)
		if not shut & (1 << i) and away > 3.5 and away < 9.0 and absf(at.y - near.y) < 2.0 and not occupied(i):
			return i
	return -1


func slam(index: int) -> void:
	shut |= 1 << index
	_cue.rpc("slam", _doors[index].leaf.global_position + Vector3.UP)
	_share()


# ---- shared state --------------------------------------------------------

func _pack() -> Dictionary:
	return {"belt_on": belt_on, "drained": drained, "tag_back": tag_back, "searched": searched, "rack_on": rack_on, "frame": frame, "shut": shut, "taken": taken}


func _share(at_once: bool = false) -> void:
	_state.rpc(_pack(), at_once)


func send_state(id: int) -> void:
	_state.rpc_id(id, _pack(), true)


@rpc("authority", "call_local", "reliable")
func _state(pack: Dictionary, at_once: bool) -> void:
	for key: String in ["belt_on", "drained", "tag_back", "searched", "rack_on", "frame", "shut", "taken"]:
		set(key, pack[key])
	_apply(at_once)


func power_changed() -> void:
	# The mains went on or off: lit things follow.
	machines.show_slide(frame if _things.power else -1)
	machines.show_rack(rack_on and _things.power)


func _apply(at_once: bool) -> void:
	machines.belt.visible = belt_on
	for i: int in 16:
		machines.tags[i].visible = not taken & (1 << i)
	machines.seventeenth.visible = tag_back
	power_changed()
	if drained and not at_once and _depth.flooded() and _gate <= 0:
		_gate = PUMPING
		_engine.play()
		machines.run_pump(true)
	elif at_once:
		_gate = 0
		_engine.stop()
		machines.run_pump(false)
	_depth.set_drained(drained, at_once)
	for i: int in _doors.size():
		var door: Dictionary = _doors[i]
		var closed := bool(shut & (1 << i))
		door.shape.set_deferred("disabled", not closed)
		var goal: float = 0.0 if closed else door.open
		if at_once:
			door.leaf.rotation.y = goal
		elif not is_equal_approx(door.leaf.rotation.y, goal):
			create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(door.leaf, "rotation:y", goal, 0.55)


func _process(delta: float) -> void:
	if _gate > 0:
		_gate -= delta
		if _gate <= 0:
			_engine.stop()
			machines.run_pump(false)


@rpc("authority", "call_local", "reliable")
func _cue(kind: String, at: Vector3) -> void:
	var clips := {"door": "res://assets/sfx/work_door.wav", "slide": "res://assets/sfx/work_slide.wav", "siren": "res://assets/sfx/work_siren.wav", "bag": "res://assets/sfx/work_bag.wav", "slam": "res://assets/sfx/slam.wav"}
	Soundscape.once(self, load(clips.get(kind, "res://assets/sfx/thing_%s.wav" % kind)), at, {"siren": 2.0, "slam": -5.0, "door": -12.0}.get(kind, -8.0), 1.0 if kind == "siren" else randf_range(0.95, 1.05))
	match kind:
		"siren":
			machines.howl(6.0)
			var answer := create_tween()
			answer.tween_interval(9.0)
			answer.tween_callback(func() -> void:
				Soundscape.once(self, load("res://assets/sfx/work_siren.wav"), Vector3(-8.5, -2.0, -17.0), 6.0, 0.72)
				$"../NoiseSystem/Presentation".event_caption("WORK_ECHO"))
			$"../NoiseSystem/Presentation".event_caption("WORK_HOWL")
		"bag":
			machines.push_bag()
		"slam":
			$"../NoiseSystem/Presentation".event_caption("EVENT_DRAFT")


@rpc("authority", "call_local", "reliable")
func _behind() -> void:
	# The last frame says not to look back. The rearmost bench gives a creak.
	var turn := create_tween()
	turn.tween_interval(2.2)
	turn.tween_callback(func() -> void: Soundscape.once(self, load("res://assets/sfx/work_creak.wav"), Vector3(-11.4, 0.5, 30.2), -5))
	turn.tween_interval(1.6)
	turn.tween_callback(func() -> void: Soundscape.once(self, load("res://assets/sfx/step_concrete_2.wav"), Vector3(-11.0, 0.1, 29.4), -12, 0.86))


@rpc("authority", "call_local", "reliable")
func _farewell() -> void:
	# The seventeenth has handed in his tag. The lights hold their breath, somebody walks to the way out.
	var lamps := get_tree().get_nodes_in_group("mains")
	var turn := create_tween()
	turn.tween_interval(0.8)
	turn.tween_callback(func() -> void:
		for lamp: Node in lamps:
			lamp.set_live(false))
	turn.tween_interval(1.8)
	var path := [Vector3(1.0, 0.1, 31.2), Vector3(1.3, 0.1, 30.2), Vector3(1.4, 0.1, 29.2), Vector3(1.6, 0.1, 28.0), Vector3(2.2, 0.1, 27.0), Vector3(3.6, 0.1, 27.0), Vector3(4.8, 0.1, 28.4), Vector3(5.2, 0.1, 30.4)]
	for i: int in path.size():
		turn.tween_callback(Soundscape.once.bind(self, load("res://assets/sfx/step_wet_%d.wav" % (i % 4 + 1)), path[i], -9.0 - i * 0.7, 0.92))
		turn.tween_interval(0.58)
	turn.tween_interval(1.2)
	turn.tween_callback(func() -> void:
		for lamp: Node in lamps:
			lamp.set_live(_things.power))
