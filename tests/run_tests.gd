extends SceneTree

const Sleep = preload("res://scripts/encounters/sleeper_state.gd")
const Plan = preload("res://scripts/encounters/encounter_plan.gd")


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main/main.tscn")
	var main: Node3D = scene.instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame
	if root.get_camera_3d() == null:
		_fail("Missing active camera")
		return
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for x: float in [-2.0, 2.0]:
		var path := PhysicsRayQueryParameters3D.create(Vector3(x, 1, 4), Vector3(x, 1, -3))
		if not space.intersect_ray(path).is_empty():
			_fail("Blocked approach at x = %s" % x)
			return
	var floor_ray := PhysicsRayQueryParameters3D.create(Vector3(0, 1, 3), Vector3(0, -1, 3))
	if space.intersect_ray(floor_ray).is_empty():
		_fail("Missing floor collision")
		return
	print("PASS: camera, two approaches, floor collision")
	# `-- 1`, `-- 2` or `-- 3` runs a third of the suite, so that the parts can go side by side.
	var part := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
	main.set_meta("part", part)
	if part in [0, 1] and (not _check_microphone(main) or not _check_voice() or not _check_events()):
		return
	if not await _check_movement(main) or not _check_event_blocks(main):
		return
	if part in [0, 2] and (not _check_plans(main) or not await _check_sleep(main) or not await _check_dialogue(main)):
		return
	if part in [0, 3] and (not await _check_expedition(main) or not await _check_works(main) or not await _check_extra(main) or not await _check_haul(main)):
		return
	quit(0)


func _check_event_blocks(main: Node3D) -> bool:
	var system := main.get_node("NoiseSystem")
	var events: Node = system.events
	var player: CharacterBody3D = main.get_node("Players/1")
	var start := player.position
	player.position = Vector3(0, 0, 26.6)
	for reason: int in 5:
		system.begin(_seed_of(Plan.Mode.DOG_SLEEP))
		system.elapsed = 200.0
		events.plan.pending.assign([1])
		match reason:
			0: events.dialogue_active = true
			1: system.stage = Sleep.Stage.WAKING
			2: system.alarmed = true
			3: events.voice_activity()
			4: system.elapsed = 20.0
		events._physics_process(0.016)
		if events.occurred or events.plan.pending.is_empty():
			_fail("Event must wait during blocker %d" % reason)
			return false
		events.dialogue_active = false
		system.stage = 0
		system.alarmed = false
		system.elapsed = 300.0
		events._physics_process(0.016)
		if events.occurred != 1 or not events.plan.pending.is_empty():
			_fail("Event did not follow blocker %d" % reason)
			return false
	# The figure is gone before anybody can come close.
	events.restore(0)
	events._fire(16, Vector3(0.35, 0, 14.75))
	if not events._figure:
		_fail("No figure")
		return false
	player.position = Vector3(0.3, 0, 20.0)
	events._watch_figure(0.1)
	if events._figure:
		_fail("Figure lets a player come near")
		return false
	system.reset()
	player.position = start
	print("PASS: odd events wait for talk, waking, alarm, voice and quiet start; figure keeps away")
	return true


func _seed_of(mode: int) -> int:
	var value := 0
	while Plan.new(value).mode != mode:
		value += 1
	return value


func _check_events() -> bool:
	var schedule := preload("res://scripts/encounters/event_plan.gd")
	var seen := {}
	for value: int in 1000:
		var plan := schedule.new(value)
		if plan.pending != schedule.new(value).pending or plan.pending.size() < 2 or plan.pending.size() > 3:
			_fail("Event schedule")
			return false
		for event: int in plan.pending:
			seen[event] = true
	if seen.size() != schedule.ALL.size():
		_fail("Some events never come")
		return false
	var plan := schedule.new(0)
	plan.pending.assign([1, 2])
	if plan.approach(49, 3, false) or plan.approach(60, 2, true) or plan.approach(60, 2, false) != 2 or plan.approach(159, 1, false) or plan.approach(161, 1, false) != 1:
		_fail("Quiet start, order by place or pause")
		return false
	print("PASS: two or three odd events per visit, all ten kinds, quiet start and 100 s pause")
	return true


func _check_voice() -> bool:
	var codec := preload("res://scripts/audio/voice_pcm.gd")
	for rate: int in [44100, 48000]:
		var encoder := codec.new()
		var chunk := PackedVector2Array()
		chunk.resize(rate / 100)
		chunk.fill(Vector2(-0.5, 0.25))
		for tick: int in 30:
			var packets: Array[PackedByteArray] = encoder.encode(chunk, rate)
			if packets.size() != int(tick % 3 == 2):
				_fail("Unexpected frame cadence")
				return false
			for packet: PackedByteArray in packets:
				var frames: PackedVector2Array = codec.decode(packet)
				if frames.size() != 480 or absf(frames[0].x + 0.125) > 0.0001:
					_fail("Voice resampling or mono mix failed")
					return false
	if not codec.decode(PackedByteArray([1])).is_empty() or not InputMap.has_action("push_to_talk"):
		_fail("Malformed packet or missing talk key")
		return false
	print("PASS: mono voice packets, 44.1/48 kHz, malformed input, talk key")
	return true


func _check_dialogue(main: Node3D) -> bool:
	var noise := main.get_node("NoiseSystem")
	var trip := main.get_node("Expedition")
	var things := main.get_node("Things")
	var battery := main.get_node("battery")
	var talk: Node = noise.talk
	var player: CharacterBody3D = main.get_node("Players/1")
	var other: CharacterBody3D = main.get_node("Players/2")
	var eye: Camera3D = player.get_node("Camera")
	trip.reset()
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	# His solid body must not hide his own face.
	for i: int in 4:
		await physics_frame
	if noise._body_shape.disabled:
		_fail("The man is not solid")
		return false
	player.position = Vector3(-0.35, 0, -2.4)
	eye.position.y = 1.62
	eye.look_at(talk.face())
	player._perform("interact")
	if talk.line != "TALK_WOKEN" or not noise.events.dialogue_active or noise.stage != Sleep.Stage.AWAKE:
		_fail("Could not wake the man with E")
		return false
	# Ask everything there is; hints must match where things really lie.
	var heard := {}
	for turn: int in 34:
		var choices: Array = talk.options()
		if choices.size() > 4 or choices.back() != "ASK_BYE":
			_fail("Bad choices " + str(choices))
			return false
		if choices.size() == 1:
			break
		if choices[0] == "ASK_FUSE" and things.PLACES[things.contents.find_key("fuse_a")] != talk._fuse_place():
			_fail("Wrong fuse hint")
			return false
		var pick := 0
		if choices[0] == "ASK_FOOD":
			talk.answer(2, talk.turn, 0)
			if talk.line == "TALK_OFFER":
				_fail("Another player answered")
				return false
			talk.answer(1, talk.turn, 0)
			for item: CharacterBody3D in trip.items.slice(0, 8):
				item.holder_id = 1
			talk.answer(1, talk.turn, 0)
			if talk.line != "TALK_FULL" or not battery.reserved:
				_fail("Full bag spent the bread")
				return false
			for item: CharacterBody3D in trip.items.slice(0, 8):
				item.holder_id = 0
			talk.answer(1, talk.turn, talk.options().find("ASK_FOOD"))
			talk.answer(1, talk.turn, 0)
			if talk.line != "TALK_TRADED" or trip.inventory(1) != [battery] or trip.trade_bread(other):
				_fail("Exchange")
				return false
			continue
		noise.elapsed += 20
		talk.advance(20)
		talk.answer(1, talk.turn, pick)
		if heard.has(talk.line) or main.tr(talk.line) == talk.line:
			_fail("Repeated or missing line " + talk.line)
			return false
		heard[talk.line] = true
	if heard.size() != 13:
		_fail("Some topics never came up: " + str(heard.keys()))
		return false
	talk.answer(1, talk.turn, talk.options().find("ASK_BYE"))
	if talk.line != "TALK_BYE" or talk.speaker or noise.can_feed(player):
		_fail("Goodbye")
		return false
	# Stepped on, hit, and once more: he startles, scolds, then turns away for a while.
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	player.position = Vector3(0, 0, -3.15)
	player.heading = 0.0
	player._direction = Vector2.UP
	noise._bumped()
	if talk.line != "TALK_STEPPED" or noise.stage != Sleep.Stage.AWAKE:
		_fail("No reaction to a boot")
		return false
	player._direction = Vector2.ZERO
	noise.elapsed += 5
	noise.impact(Vector3(-0.3, 0.4, -3.7), 3.0)
	if talk.line != "TALK_HIT":
		_fail("No reaction to a thrown thing")
		return false
	noise.elapsed += 5
	noise.impact(Vector3(-0.3, 0.4, -3.7), 3.0)
	player.position = Vector3(-0.35, 0, -2.4)
	eye.look_at(talk.face())
	if talk.line != "TALK_UPSET" or talk.begin(player):
		_fail("He should have had enough")
		return false
	noise.elapsed += 46
	talk.advance(0.1)
	eye.look_at(talk.face())
	if not talk.available(player):
		_fail("He never forgives")
		return false
	# Sitting awake: same place, a shout does not chase him away, a pause menu changes nothing.
	noise.begin(_seed_of(Plan.Mode.SIT))
	player.position = Vector3(-0.35, 0, -2.2)
	eye.look_at(talk.face())
	if not talk.begin(player) or talk.line != "TALK_HELLO":
		_fail("Sitting man unreachable")
		return false
	for i: int in 100:
		noise.elapsed += 1.0
		talk.advance(1.0)
	if talk.speaker != 1 or noise.dog_position != noise.REST:
		_fail("He vanished during a pause")
		return false
	noise.forget(1)
	if talk.speaker or noise.events.dialogue_active:
		_fail("Disconnected speaker")
		return false
	battery.carry(other)
	trip.departed = true
	other.position = Vector3(1, 4, 46)
	trip._physics_process(0.016)
	if trip.receipt() != {"LOOT_BATTERY": 180}:
		_fail("Traded battery must be credited only on return")
		return false
	trip.reset()
	noise.reset()
	print("PASS: waking by hand, every topic, true hints, bread trade, boots and throws, sulking, long pause")
	return true


func _check_expedition(main: Node3D) -> bool:
	var trip: Node = main.get_node("Expedition")
	var things: Node = main.get_node("Things")
	var noise := main.get_node("NoiseSystem")
	var player: CharacterBody3D = main.get_node("Players/1")
	var other: CharacterBody3D = main.get_node("Players/2")
	var camera: Camera3D = player.get_node("Camera")
	trip.reset()
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	player.position = Vector3(0, 4, 47)
	other.position = Vector3(1, 4, 47)
	if trip.can_finish():
		_fail("Starting at camp must not finish a trip")
		return false
	# Every box opens by hand and what was hidden can be taken from where one stands.
	for id: String in things.BOXES:
		if not _reach(player, things.SPOTS[id][0], func() -> bool: return things.target(player) == id):
			_fail("Cannot reach " + id)
			return false
		player._perform("interact")
		if not things.opened.has(id):
			_fail("Did not open " + id)
			return false
	for i: int in 3:
		await physics_frame
	# The seventeenth tag is in a jacket on the flooded tier: _check_works finds it.
	for item: CharacterBody3D in trip.items:
		if item.name in ["battery", "tag", "watch"]:
			continue
		if item.reserved or not _reach(player, item.position, func() -> bool: return trip.target(player) == item):
			_fail("Cannot take " + item.name + str(item.position))
			return false
	for id: String in ["mouth", "rungs", "panel", "door4", "phone", "fan", "tap"]:
		if not _reach(player, things.SPOTS[id][0], func() -> bool: return things.target(player) == id):
			_fail("Cannot reach " + id)
			return false
	var goods: Array = trip.items.filter(func(item: CharacterBody3D) -> bool: return not item.name in ["battery", "tag"])
	for item: CharacterBody3D in goods.slice(0, 8):
		item.carry(player)
		item.slot = trip.inventory(1).size()
	var ninth: CharacterBody3D = goods[8]
	_reach(player, ninth.position, func() -> bool: return trip.target(player) == ninth)
	player._perform("interact")
	if trip.inventory(1).size() != 8 or ninth.holder_id != 0:
		_fail("Backpack holds eight")
		return false
	trip.take_out(player, 2)
	if trip.inventory(1).size() != 7 or goods[2].holder_id != 0 or trip.inventory(1)[6].slot != 7:
		_fail("Taking one thing out")
		return false
	goods[2].reset()
	player._perform("drop")
	var thrown: CharacterBody3D = goods[7]
	for i: int in 55:
		thrown._physics_process(1.0 / 60.0)
	if not thrown.damaged or thrown.value() >= thrown.definition.price:
		_fail("Impact must reduce value")
		return false
	var worth := 0
	for item: CharacterBody3D in trip.inventory(1):
		worth += item.value()
	other.position = Vector3(0, 0, 12)
	player.position = Vector3(0, 4, 47)
	trip._physics_process(0.016)
	if trip.can_finish() or trip.receipt().is_empty():
		_fail("Cannot finish before everyone returns")
		return false
	other.position = Vector3(1, 4, 47)
	var report: Dictionary = trip.settle()
	if report.total != worth or report.crew != 2 or report.power or report.door or not trip.settle().is_empty():
		_fail("Receipt must contain only extracted items, once: %d %s" % [worth, report])
		return false
	# Light and the blue door: two fuses, a switch, a wheel.
	trip.reset()
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	var fuse_a: CharacterBody3D = main.get_node("fuse_a")
	for id: String in ["fuse_a", "fuse_b", "wheel"]:
		main.get_node(id).carry(player)
		main.get_node(id).slot = trip.inventory(1).size()
	_reach(player, things.SPOTS.panel[0], func() -> bool: return things.target(player) == "panel")
	for i: int in 3:
		things._busy.clear()
		player._perform("interact")
	if not things.power or things.fuses != 2 or not fuse_a.reserved or trip.inventory(1).size() != 1:
		_fail("Power")
		return false
	_reach(player, things.SPOTS.door4[0], func() -> bool: return things.target(player) == "door4")
	for i: int in 2:
		things._busy.clear()
		player._perform("interact")
	if not things.door_open or not trip.inventory(1).is_empty():
		_fail("Blue door")
		return false
	trip.departed = true
	player.position = Vector3(0, 4, 46)
	other.position = Vector3(1, 4, 46)
	report = trip.settle()
	if not report.door or not report.power or not report.items.is_empty() or thrown.damaged:
		_fail("New trip inherited something")
		return false
	noise.reset()
	trip.reset()
	if things.power or things.door_open or not things.opened.is_empty():
		_fail("Shelter was not put back")
		return false
	print("PASS: every box and thing within reach, backpack of eight, damage, payout, fuses, switch, blue door, reset")
	return true


func _check_works(main: Node3D) -> bool:
	# The long job of the visit: power, belt, pump, lower tier, jacket, tag, board. Then doors and the film.
	var trip: Node = main.get_node("Expedition")
	var things: Node = main.get_node("Things")
	var works: Node = main.get_node("Works")
	var depth: Node = main.get_node("Depth")
	var noise := main.get_node("NoiseSystem")
	var player: CharacterBody3D = main.get_node("Players/1")
	trip.reset()
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	works.reset()
	var use := func(id: String) -> bool:
		var at: Vector3 = works.machines.SPOTS[id]
		if not _reach(player, at, func() -> bool: return works.target(player) == id):
			return false
		works._busy.clear()
		player._perform("interact")
		return true
	for id: String in ["belt", "pump", "projector", "siren", "board", "rack", "bag", "coat"]:
		if id == "pump":
			works.belt_on = true
		var there: bool = _reach(player, works.machines.SPOTS[id], func() -> bool: return works.target(player) == id)
		var words: String = works.prompt(player)
		works.belt_on = false
		if not there or words.is_empty() or words.contains("WORK_") and main.tr(words) == words:
			_fail("Machine out of reach or without a prompt: " + id)
			return false
	use.call("belt")
	use.call("board")
	if works.belt_on or works.tag_back or not depth.flooded():
		_fail("Machines work without their parts")
		return false
	main.get_node("belt").carry(player)
	if not use.call("belt") or not works.belt_on or not main.get_node("belt").reserved:
		_fail("Belt")
		return false
	use.call("pump")
	if works.drained:
		_fail("The pump runs without power")
		return false
	things._state(things.opened.duplicate(), 2, true, false, false)
	if not use.call("pump") or not works.drained:
		_fail("Pump")
		return false
	depth.set_drained(true, true)
	for i: int in 3:
		await physics_frame
	if depth.flooded() or not _walk(player, _teleport(player, [Vector3(-8.5, 0, 2.0), Vector3(-8.5, 0, -6.4), Vector3(-8.5, 0, -8.6), Vector3(-11.0, 0, -8.6), Vector3(-8.5, 0, -8.6), Vector3(-8.5, 0, -12.4), Vector3(-6.3, 0, -12.4), Vector3(-8.5, 0, -12.4), Vector3(-8.5, 0, 2.0)])):
		_fail("Lower tier cannot be walked")
		return false
	for id: String in ["photo"]:
		var item: CharacterBody3D = main.get_node(id)
		if not _reach(player, item.position, func() -> bool: return trip.target(player) == item):
			_fail("Cannot take " + id)
			return false
	# Every paper can be read by somebody standing on the floor.
	var notes: Node = main.get_node("Notes")
	for i: int in notes.PLACES.size():
		if not _reach(player, notes.PLACES[i][0], func() -> bool: return notes.focus(player.get_node("Camera")) and notes._near == i and not trip.target(player) and not things.target(player) and works.prompt(player).is_empty()):
			_fail("Cannot read " + notes.PLACES[i][3])
			return false
	var tag: CharacterBody3D = main.get_node("tag")
	var pockets: bool = use.call("coat")
	for i: int in 3:
		await physics_frame
	if not pockets or tag.reserved or not _reach(player, tag.position, func() -> bool: return trip.target(player) == tag):
		_fail("No tag in the jacket")
		return false
	tag.carry(player)
	if not use.call("board") or not works.tag_back or not tag.reserved or not works.machines.seventeenth.visible:
		_fail("Tag on the board")
		return false
	# Filmstrip: seven frames by the label, eight on the screen, then the film comes out again.
	var film: CharacterBody3D = main.get_node("film")
	film.carry(player)
	for step: int in 9:
		if not use.call("projector") or works.frame != step:
			_fail("Projector at %d shows %d" % [step, works.frame])
			return false
	use.call("projector")
	for i: int in 3:
		await physics_frame
	if works.frame != -1 or film.reserved or film.holder_id != 0 or not _reach(player, film.position, func() -> bool: return trip.target(player) == film):
		_fail("The film did not come back")
		return false
	# Every door shuts, holds and opens again; nobody is caught by the leaf.
	for i: int in works._doors.size():
		var door: Dictionary = works._doors[i]
		var here: Vector3 = door.hub.global_position
		player.position = here
		works._push(i, player)
		if works.shut:
			_fail("Door shut on a person")
			return false
		player.position = here + Vector3(0, 0, 6)
		works._push(i, player)
		if works.shut != 1 << i:
			_fail("Door does not shut: %d" % i)
			return false
		door.leaf.rotation.y = 0.0
		for frames: int in 2:
			await physics_frame
		var across: Vector3 = door.hub.global_basis.z
		var ray := PhysicsRayQueryParameters3D.create(here + Vector3.UP + across * 0.5, here + Vector3.UP - across * 0.5, 1)
		if player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			_fail("Shut door lets through: %d" % i)
			return false
		var sides := 0
		for side: int in [-1, 1]:
			for away: float in [0.7, 1.0]:
				player.position = here + across * side * away
				player.get_node("Camera").position.y = 1.62
				player.get_node("Camera").look_at(door.leaf.to_global(Vector3(door.width - 0.14, 1.05, 0)))
				if works.target(player) == "door_%d" % i and works.prompt(player) == "WORK_OPEN":
					sides |= 1 if side > 0 else 2
		if sides != 3:
			_fail("Shut door %d opens from one side only: %d" % [i, sides])
			return false
		works._push(i, player)
		await create_timer(0.02).timeout
	if works.shut:
		_fail("Doors stayed shut")
		return false
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	use.call("siren")
	if noise.stage != Sleep.Stage.AWAKE or noise.wake_cause != "WAKE_SIREN":
		_fail("Nobody wakes from a siren")
		return false
	trip.reset()
	noise.reset()
	if works.drained or works.shut or not depth.flooded() or works.machines.seventeenth.visible or not tag.reserved:
		_fail("Machines were not put back")
		return false
	print("PASS: belt, pump, lower tier, jacket, tag, projector, siren, twenty-two doors from both sides, reset")
	return true


func _teleport(player: CharacterBody3D, points: Array) -> Array:
	player.position = points[0]
	player.velocity = Vector3.ZERO
	return points


func _reach(player: CharacterBody3D, at: Vector3, seen: Callable) -> bool:
	# A person standing or crouching on a real floor nearby, not inside a wall.
	var space := player.get_world_3d().direct_space_state
	var camera: Camera3D = player.get_node("Camera")
	var ball := CapsuleShape3D.new()
	ball.radius = 0.27
	for height: float in [1.62, 1.0]:
		ball.height = 1.7 if height > 1.5 else 1.05
		for away: float in [0.9, 1.2, 1.5, 0.6]:
			for turn: int in 16:
				var spot := at + Vector3(sin(turn * TAU / 16), 0, cos(turn * TAU / 16)) * away
				spot.y = 4.0 if at.y > 3.5 else (-3.4 if at.y < -1.2 else 0.0)
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = ball
				query.collision_mask = 1
				query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (ball.height * 0.5 + 0.06))
				if not space.intersect_shape(query, 1).is_empty():
					continue
				player.position = spot
				camera.position.y = height
				camera.look_at(at + Vector3(0.001, 0, 0))
				if seen.call():
					return true
	return false


func _check_plans(main: Node3D) -> bool:
	var modes := {}
	var clues := {}
	var space := main.get_world_3d().direct_space_state
	var checked := {}
	for i: int in 1000:
		var a := Plan.new(i)
		var b := Plan.new(i)
		if a.mode != b.mode or a.origin != b.origin or a.clues != b.clues or a.pipe_z != b.pipe_z:
			_fail("Non-deterministic encounter")
			return false
		modes[a.mode] = true
		if a.sleeping():
			if a.clues not in [3, 5, 6]:
				_fail("Invalid clue pair")
				return false
			clues[Vector2i(a.mode, a.clues)] = true
		elif (a.clues != 0 and a.mode != Plan.Mode.SIT) or (a.mode == Plan.Mode.PIPE and a.pipe_z == 0):
			_fail("Incorrect active encounter")
			return false
		var path_key := Vector3(a.origin.x, a.mode, a.origin.z)
		if a.mode == Plan.Mode.PIPE or checked.has(path_key):
			continue
		checked[path_key] = true
		for t: int in 161:
			var at := a.position_at(t * 0.1)
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.1, 1)
			var hit := space.intersect_ray(ray)
			if hit.is_empty() or absf(hit.position.y) > 0.01:
				_fail("Encounter outside floor: " + str(at))
				return false
	if modes.size() != Plan.Mode.size() or clues.size() != 6:
		_fail("Missing encounters or clues")
		return false
	var system: Node = main.get_node("NoiseSystem")
	var player: CharacterBody3D = main.get_node("Players/1")
	player.position = Vector3(0, 0, 8.5)
	for id: int in [Plan.Mode.HIDE, Plan.Mode.BARK, Plan.Mode.CROSS]:
		system.call("begin", _seed_of(id))
		var start: Vector3 = system.get("dog_position")
		system.call("_update_active", 1.5)
		var finish: Vector3 = system.get("dog_position")
		if system.get("reaction_time") < 0 or (id == Plan.Mode.CROSS and start.x * finish.x >= 0) or (id == Plan.Mode.HIDE and absf(finish.x) < 3):
			_fail("Dog did not react to visible player")
			return false
	system.call("begin", _seed_of(Plan.Mode.PIPE))
	system.set("_impulse", 10.0)
	system.call("_physics_process", 125.0)
	if system.get("stage") != 0 or system.get("_sleep").pressure != 0.0:
		_fail("Pipe reacted to noise")
		return false
	print("PASS: 1000 seeds, seven modes, six clue pairs, floor paths")
	return true


func _check_sleep(main: Node3D) -> bool:
	var sleep := Sleep.new(preload("res://data/encounters/sleep.tres"))
	for tick: int in 1199:
		sleep.advance(0.1, sleep.voice(1.0))
		if sleep.stage == Sleep.Stage.AWAKE:
			_fail("Grace period ended early")
			return false
	for tick: int in 200:
		sleep.advance(0.1, sleep.voice(0.15))
	if sleep.stage != Sleep.Stage.ASLEEP or sleep.pressure != 0.0:
		_fail("Whisper should allow recovery")
		return false
	var stages: Array[int] = [0]
	for tick: int in 20:
		sleep.advance(0.1, sleep.voice(1.0) * sleep.attenuation(1.0, false))
		if sleep.stage != stages.back():
			stages.append(sleep.stage)
	if stages != [0, 1, 2, 3]:
		_fail("Unexpected sleep stages")
		return false
	var system: Node = main.get_node("NoiseSystem")
	system.call("begin", _seed_of(Plan.Mode.DOG_SLEEP))
	var rest: Vector3 = system.get("dog_position")
	var floor_test := PhysicsRayQueryParameters3D.create(rest + Vector3.UP, rest + Vector3.DOWN * 0.1, 1)
	var landing := main.get_world_3d().direct_space_state.intersect_ray(floor_test)
	if landing.is_empty() or absf(rest.y) > 0.01 or rest.distance_to(landing.position) > 0.01:
		_fail("Rest point must be on the floor under the rack")
		return false
	print("PASS: shelter floor and clearance")
	var near: float = system.call("_audibility", Vector3(0, 1, -2.5))
	var far: float = system.call("_audibility", Vector3(0, 1, 3))
	if near <= far or far >= sleep.attenuation(6.7, false):
		_fail("Distance and partition should dampen noise")
		return false
	var player: CharacterBody3D = main.get_node("Players/1")
	system.set("stage", Sleep.Stage.AWAKE)
	system.get("_sleep").pressure = 1.0
	player.call("_perform", "drop")
	if system.get("food_position") != Vector3.ZERO:
		_fail("Food should not reach through the partition")
		return false
	player.position = Vector3(0, 0, -2.1)
	player.call("_perform", "drop")
	if system.get("food_position") == Vector3.ZERO or system.get("_sleep").pressure != 0.0 or system.call("can_feed", player):
		_fail("One shared ration should calm the sleeper once")
		return false
	print("PASS: food range, calming and shared ration")
	system.call("begin", _seed_of(Plan.Mode.DOG_SLEEP))
	system.set("stage", Sleep.Stage.AWAKE)
	var item: CharacterBody3D = main.get_node("Case")
	item.call("reset")
	item.position = Vector3(0, 0.081, 3.05)
	await physics_frame
	await physics_frame
	item.position = Vector3(0, 0.081, 3.05)
	player.position = Vector3(-1.7, 0, 4.15)
	player.get_node("Camera").look_at(item.position)
	player.call("_perform", "interact")
	system.call("_update_dog", 1.0 / 60.0)
	if item.get("holder_id") != 1:
		_fail("Stationary player should keep the case")
		return false
	system.set("stage", Sleep.Stage.AWAKE)
	player.set("sprinting", true)
	system.call("_update_dog", 1.0 / 60.0)
	if item.get("holder_id") != 0 or system.get("dog_position").z <= -3.7:
		_fail("Dog should chase runner and force case drop")
		return false
	print("PASS: chase and forced drop only when running")
	system.call("reset")
	print("PASS: grace period, whisper, recovery, four stages, partition and distance")
	return true


func _check_movement(main: Node3D) -> bool:
	var keys: Dictionary = {
		"move_forward": KEY_W, "move_back": KEY_S, "move_left": KEY_A,
		"move_right": KEY_D, "sprint": KEY_SHIFT, "crouch": KEY_CTRL, "pause": KEY_ESCAPE,
		"backpack": KEY_TAB, "flashlight": KEY_F, "interact": KEY_E, "drop": KEY_G, "ask": KEY_Q, "roll": KEY_R
	}
	for action: String in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keys[action]
		if not InputMap.action_has_event(action, event):
			_fail("Incorrect binding for " + action)
			return false
	var player: CharacterBody3D = main.call("_make_player", [1, 0])
	main.get_node("Players").add_child(player)
	player.set_physics_process(false)
	if not _check_route(main, player):
		return false
	for mode: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
		player.call("_apply_input", Vector2.UP, 0.0, bool(mode.x), bool(mode.y))
		player.call("_move", 1.0 / 60.0)
		var expected: float = 1.3 if mode.y else (4.5 if mode.x else 2.2)
		if not is_equal_approx(-player.velocity.z, expected):
			_fail("Incorrect movement speed")
			return false
		var camera: Camera3D = player.get_node("Camera")
		if not camera.current or player.get_node("Model").visible:
			_fail("Incorrect first-person view")
			return false
	print("PASS: controls, first-person camera, walking, running and crouch priority")
	return await _check_item(main, player)


func _check_route(main: Node3D, player: CharacterBody3D) -> bool:
	# The whole shelter on foot: down the shaft, through every room, back up.
	var original := player.position
	var things := main.get_node("Things")
	things.reset()
	var crawl := preload("res://scripts/rooms/crawl.gd")
	if not _walk(player, [Vector3(4.3, 4, 46.2)]):
		return false
	player.travel(crawl.DOWN)
	if not _travel(player):
		return false
	var rooms := [Vector3(4.3, 0, 36), Vector3(4.3, 0, 32.4), Vector3(5.3, 0, 31.2), Vector3(5.3, 0, 27.9), Vector3(3.3, 0, 27.1), Vector3(2.6, 0, 26.4), Vector3(0.6, 0, 26.3),
		Vector3(0.3, 0, 22.35), Vector3(3.4, 0, 22.35), Vector3(0.3, 0, 22.35), Vector3(0.3, 0, 21.6), Vector3(-3.2, 0, 21.6), Vector3(0.3, 0, 21.6),
		Vector3(0.3, 0, 17.75), Vector3(3.6, 0, 17.6), Vector3(0.3, 0, 17.75), Vector3(0, 0, 12), Vector3(0, 0, 5.5), Vector3(0, 0, 3),
		Vector3(1.7, 0, 1.0), Vector3(2.1, 0, -3.6), Vector3(2.1, 0, -5.7), Vector3(2.4, 0, -7.0), Vector3(0.3, 0, -7.2)]
	if not _walk(player, rooms):
		return false
	rooms.reverse()
	if not _walk(player, rooms):
		return false
	# Both new blocks: canteen, pantry, radio room; the gallery with everything along it, and back by the north crossing.
	var wings := [Vector3(4.3, 0, 32.4), Vector3(5.3, 0, 31.2), Vector3(5.3, 0, 27.9), Vector3(3.3, 0, 27.1), Vector3(2.6, 0, 26.4), Vector3(0.6, 0, 26.3), Vector3(0, 0, 12), Vector3(0.6, 0, 9.49), Vector3(5.6, 0, 9.3), Vector3(12.3, 0, 9.0),
		Vector3(12.6, 0, 7.0), Vector3(14.6, 0, 7.0), Vector3(12.6, 0, 7.0), Vector3(12.3, 0, 9.0), Vector3(9.0, 0, 12.2), Vector3(9.0, 0, 15.2), Vector3(7.6, 0, 18.0), Vector3(5.4, 0, 18.1), Vector3(7.6, 0, 18.0), Vector3(9.0, 0, 15.2), Vector3(9.0, 0, 12.2), Vector3(5.6, 0, 9.49), Vector3(0, 0, 9.49),
		Vector3(-5.6, 0, 9.49), Vector3(-8.5, 0, 9.49), Vector3(-8.5, 0, 3.2), Vector3(-6.7, 0, 3.0), Vector3(-8.5, 0, 3.2), Vector3(-8.5, 0, 6.0), Vector3(-11.0, 0, 6.0), Vector3(-8.5, 0, 6.0),
		Vector3(-8.5, 0, 13.0), Vector3(-10.6, 0, 13.0), Vector3(-10.6, 0, 20.2), Vector3(-8.5, 0, 20.2), Vector3(-8.5, 0, 24.2), Vector3(-10.7, 0, 24.2), Vector3(-10.9, 0, 30.8), Vector3(-8.5, 0, 30.8),
		Vector3(-8.5, 0, 32.7), Vector3(-1.2, 0, 32.7), Vector3(-8.5, 0, 32.7), Vector3(-8.5, 0, 9.49), Vector3(0, 0, 9.49), Vector3(0, 0, 12), Vector3(0.6, 0, 26.3), Vector3(2.6, 0, 26.4), Vector3(3.3, 0, 27.1), Vector3(5.3, 0, 27.9), Vector3(5.3, 0, 31.2), Vector3(4.3, 0, 32.4), Vector3(4.3, 0, 36)]
	if not _walk(player, wings):
		return false
	# Flooded stairs hold people back.
	player.position = Vector3(-8.5, 0, 2.0)
	player._apply_input(Vector2.UP, 0.0, true, false)
	for i: int in 240:
		player._move(1.0 / 60.0)
	if player.position.y < -1.6:
		_fail("Walked under water to " + str(player.position))
		return false
	player.position = Vector3(4.3, 0, 36)
	# Compartment 4 stays shut until the wheel is back.
	rooms.reverse()
	if not _walk(player, rooms.slice(1, 7) + [Vector3(0, 0, 26.2)]):
		return false
	player._apply_input(Vector2.UP, PI / 2, false, false)
	for i: int in 120:
		player._move(1.0 / 60.0)
	if player.position.x < -1.75:
		_fail("Walked through the blue door")
		return false
	things._door_shape.disabled = true
	for point: Vector3 in [Vector3(-2.8, 0, 26.15), Vector3(0, 0, 26.15)]:
		for i: int in 300:
			var way := point - player.position
			player._apply_input(Vector2.UP, atan2(-way.x, -way.z), false, true)
			player._move(1.0 / 60.0)
			if Vector2(way.x, way.z).length() < 0.15:
				break
		if player.position.distance_to(point) > 0.3:
			_fail("Compartment 4 blocked at " + str(player.position))
			return false
	things._door_shape.disabled = false
	if not _walk(player, [Vector3(2.6, 0, 26.4), Vector3(3.3, 0, 27.1), Vector3(5.3, 0, 27.9), Vector3(5.3, 0, 31.2), Vector3(4.3, 0, 32.4), Vector3(4.3, 0, 43.9)]):
		return false
	player.travel(crawl.UP)
	if not _travel(player) or player.position.y < 3.95 or not _walk(player, [Vector3(3.2, 4, 47)]):
		_fail("Cannot get out")
		return false
	# The old head-house is bricked up.
	_walk(player, [Vector3(0, 4, 46)])
	player._apply_input(Vector2.UP, 0.0, true, false)
	for i: int in 240:
		player._move(1.0 / 60.0)
	if player.position.y < 3.9:
		_fail("The bricked entrance lets people in at " + str(player.position))
		return false
	player.position = original
	player.velocity = Vector3.ZERO
	print("PASS: down the shaft, every room and back; bricked entrance and blue door hold")
	return true


func _walk(player: CharacterBody3D, points: Array) -> bool:
	for point: Vector3 in points:
		var ticks := 0
		while Vector2(point.x - player.position.x, point.z - player.position.z).length() > 0.12:
			var way := point - player.position
			player._apply_input(Vector2.UP, atan2(-way.x, -way.z), false, player.position.z > 31.8 and player.position.y < 1.0)
			player._move(1.0 / 60.0)
			ticks += 1
			if ticks > 900:
				_fail("Stuck at %s on the way to %s" % [player.position, point])
				return false
	return true


func _travel(player: CharacterBody3D) -> bool:
	for i: int in 900:
		player._move(1.0 / 60.0)
		if not player.travelling:
			return true
	_fail("Stuck in the shaft at " + str(player.position))
	return false


func _check_item(main: Node3D, player: CharacterBody3D) -> bool:
	var item: CharacterBody3D = main.get_node("Case")
	var camera: Camera3D = player.get_node("Camera")
	var other: CharacterBody3D = main.call("_make_player", [2, 1])
	main.get_node("Players").add_child(other)
	other.set_physics_process(false)
	other.position = Vector3(1.7, 0, 4.15)
	player.position = Vector3(0, 0, 0.8)
	item.position = Vector3(0, 0.08, -0.8)
	camera.look_at(item.position)
	if item.call("can_pick_up", player):
		_fail("Case reachable through partition")
		return false
	item.call("reset")
	item.position = Vector3(0, 0.081, 3.05)
	await physics_frame
	await physics_frame
	item.position = Vector3(0, 0.081, 3.05)
	player.position = Vector3(-1.7, 0, 4.15)
	camera.look_at(item.position)
	other.get_node("Camera").look_at(item.position)
	if not item.call("can_pick_up", player) or not item.call("can_pick_up", other):
		_fail("Both players should be in reach")
		return false
	player.call("_perform", "interact")
	other.call("_perform", "interact")
	other.call("_perform", "drop")
	if item.get("holder_id") != 1:
		_fail("Second pickup or unauthorized drop changed ownership")
		return false
	player.call("_perform", "drop")
	if item.get("holder_id") != 0 or item.velocity.length() < 1.0:
		_fail("Throw should release and launch the case")
		return false
	print("PASS: partition, same-tick pickup, exclusive throw")
	return true


func _check_microphone(main: Node3D) -> bool:
	var mic: Node = root.get_node("MicService")
	var bus: int = AudioServer.get_bus_index("Mic")
	if bus < 0 or not AudioServer.is_bus_mute(bus) or mic.get("status") != "MIC_INTRO":
		_fail("Microphone should start inactive on a muted bus")
		return false
	var label: Label = main.get_node("MicHUD/Panel/Content/Status")
	var previous_locale: String = TranslationServer.get_locale()
	for locale: String in ["ru", "en"]:
		TranslationServer.set_locale(locale)
		if label.tr("MIC_UNAVAILABLE") == "MIC_UNAVAILABLE":
			_fail("Missing microphone translation for " + locale)
			return false
	TranslationServer.set_locale(previous_locale)
	mic.call("start", "Default")
	if mic.get("status") != "MIC_UNAVAILABLE" or label.text != "MIC_UNAVAILABLE":
		_fail("No microphone warning in headless mode")
		return false
	mic.call("disable")
	if mic.get("level") != 0.0 or mic.get("status") != "MIC_OFF":
		_fail("Microphone did not switch off")
		return false
	var calibration_script: GDScript = load("res://scripts/audio/mic_calibration.gd")
	for gain: float in [0.25, 1.0]:
		var calibration: RefCounted = calibration_script.new()
		for tick: int in range(30):
			calibration.call("update", 0.002 * gain)
		for tick: int in range(20):
			calibration.call("update", 0.05 * gain)
		for sample: Vector2 in [Vector2(0.002, 0), Vector2(0.0124, 0.1), Vector2(0.05, 0.5), Vector2(0.16, 1)]:
			calibration.call("update", sample.x * gain)
			if not is_equal_approx(calibration.get("level"), sample.y):
				_fail("Unexpected calibrated level at gain %s" % gain)
				return false
	print("PASS: muted mic, missing input, opt-out, RU/EN, calibration at two gains")
	return true


func _check_extra(main: Node3D) -> bool:
	# One too many: comes unseen, repeats a boy with a delay, gives way, opens doors; right and wrong guesses, the report.
	var extra: Node = main.get_node("Extra")
	var noise := main.get_node("NoiseSystem")
	var works := main.get_node("Works")
	var trip := main.get_node("Expedition")
	var things := main.get_node("Things")
	var player: CharacterBody3D = main.get_node("Players/1")
	var other: CharacterBody3D = main.get_node("Players/2")
	noise.set_physics_process(false)
	var marks := {}
	var absent := 0
	for value: int in 400:
		extra.begin(value)
		marks["%d%d" % [extra.mark, extra.reply]] = true
		absent += 0 if extra.comes else 1
		if extra.due < 70 or extra.due > 195 or extra.delay < 0.85 or extra.delay > 2.15:
			return _bad("Extra out of range")
	if marks.size() != 12 or absent < 30 or absent > 95:
		return _bad("Extra is not varied: %d marks, %d without him" % [marks.size(), absent])
	noise.begin(_seed_of(Plan.Mode.HUMAN_SLEEP))
	extra.comes = true
	extra.due = 0.0
	extra.mark = extra.Mark.SILENT
	extra.delay = 1.0
	works.shut = 0
	works._share(true)
	other.position = Vector3(0, 4, 47)
	player.travelling = false
	player.position = Vector3(0, 0, 12)
	extra._trails.clear()
	# Walks up the corridor; the figure appears behind his back.
	var run := func(points: Array, limit: int) -> void:
		for point: Vector3 in points:
			for i: int in limit:
				var way := point - player.position
				if Vector2(way.x, way.z).length() < 0.15:
					break
				player._apply_input(Vector2.UP, atan2(-way.x, -way.z), false, false)
				player.get_node("Camera").rotation = Vector3(0, player.heading, 0)
				player._move(1.0 / 60.0)
				extra._physics_process(1.0 / 60.0)
	run.call([Vector3(0, 0, 21.0)], 600)
	if not extra.here():
		return _bad("He never came")
	if extra.who != 1 or extra.look != 0 or extra._goal[0].z > player.position.z - 1.2:
		return _bad("Wrong place behind the back: %s" % extra._goal[0])
	if works.taken & 0xFFF0 == 0:
		return _bad("No extra tag missing on the board")
	# He ducks a second after his double.
	player.crouched = true
	var late := 0
	while not extra._goal[3] and late < 200:
		extra._physics_process(1.0 / 60.0)
		late += 1
	if late < 50 or late > 75:
		return _bad("Ducked after %d ticks" % late)
	player.crouched = false
	# A step towards him: he backs off, never closer than arm's length for long.
	for i: int in 70:
		extra._physics_process(1.0 / 60.0)
	var stood: float = extra._goal[0].z
	run.call([Vector3(0, 0, 19.2)], 60)
	if extra._goal[0].z >= stood:
		return _bad("He does not give way")
	# A door closed between them opens by itself.
	works.shut = 0
	run.call([Vector3(0.3, 0, 17.75), Vector3(2.7, 0, 17.7)], 600)
	works.shut = 1 << 2
	run.call([Vector3(4.75, 0, 16.9)], 200)
	for i: int in 300:
		extra._physics_process(1.0 / 60.0)
	if works.shut != 0 or works.shut_between(Vector3(0.9, 0, 17.7), Vector3(3.4, 0, 17.7)) >= 0:
		return _bad("The shut door holds him: he %s, boy %s, door %s" % [extra._goal[0], player.position, works._doors[2].hub.global_position])
	# The wrong boy is asked: it goes dark and he is far away.
	things.power = true
	other.position = player.position + Vector3(0, 0, -1.6)
	other.travelling = false
	var look := func(at: Vector3) -> void:
		player.get_node("Camera").look_at(at)
		player.light_on = true
	look.call(other.position + Vector3.UP * 1.25)
	if extra.aimed(player) != 2:
		return _bad("Friend is not in view")
	extra.ask(player)
	var before := other.position
	for i: int in 110:
		extra._judge(1.0 / 60.0)
		extra._clock += 1.0 / 60.0
	if other.position.distance_to(before) < 8.0 or things.power or player.light_on or not extra.here():
		return _bad("Wrong guess has no price")
	if extra.may_ask(player):
		return _bad("No pause after a guess")
	# A question without a torch proves nothing; with a torch he leaves and pays with his watch.
	noise.elapsed += 30
	extra._figure.position = extra._goal[0]
	player.position = extra._goal[0] + Vector3(1.4, 0, 0)
	for turn: int in 12:
		player.position = extra._goal[0] + Vector3(sin(turn * TAU / 12), 0, cos(turn * TAU / 12)) * 1.6
		look.call(extra._goal[0] + Vector3.UP * 1.25)
		if extra.aimed(player) == -1:
			break
	player.light_on = false
	extra.ask(player)
	if extra.doubt.get("target", 0) != -1:
		return _bad("Cannot ask him")
	for i: int in 300:
		extra._judge(1.0 / 60.0)
		extra._clock += 1.0 / 60.0
	if not extra.here() or not extra.doubt.is_empty():
		return _bad("Found without a torch")
	if extra.outcome().lost != 1:
		return _bad("The report misses the one left behind")
	player.light_on = true
	extra.ask(player)
	for i: int in 110:
		extra._judge(1.0 / 60.0)
		extra._clock += 1.0 / 60.0
	await create_timer(0.5).timeout
	if extra.here() or main.get_node("watch").reserved or extra.outcome().lost or extra.outcome().extra != extra.Stage.GONE:
		return _bad("He should have left")
	if works.taken & 0xFFF0:
		return _bad("His tag must be back")
	noise.reset()
	noise.set_physics_process(true)
	print("PASS: one too many comes unseen, follows late, gives way, opens doors, leaves for a torch, wrong guess costs")
	return true


func _check_haul(main: Node3D) -> bool:
	# Heavy loads: alone slowly, together at a walk, no torch and no running, paid only at the garages.
	var haul: Node = main.get_node("Haul")
	var trip := main.get_node("Expedition")
	var player: CharacterBody3D = main.get_node("Players/1")
	var other: CharacterBody3D = main.get_node("Players/2")
	trip.reset()
	haul.begin()
	for i: int in 3:
		await physics_frame
	for id: String in haul.loads:
		if not _reach(player, haul.loads[id].at + Vector3.UP * 0.12, func() -> bool: return haul.target(player) == id):
			return _bad("Load out of reach: " + id)
	_reach(player, haul.loads.receiver.at + Vector3.UP * 0.2, func() -> bool: return haul.target(player) == "receiver")
	player.light_on = true
	if not haul.grab(player) or player.light_on:
		return _bad("Grab")
	haul._physics_process(0.016)
	player._perform("flashlight")
	player._apply_input(Vector2.UP, 0.0, true, false)
	player._move(1.0 / 60.0)
	if player.light_on or Vector2(player.velocity.x, player.velocity.z).length() > 0.86:
		return _bad("One boy is too quick with a load")
	other.position = player.position + Vector3(0.9, 0, 0)
	other.get_node("Camera").position.y = 1.62
	if not _reach(other, haul.loads.receiver.at + Vector3.UP * 0.2, func() -> bool: return haul.target(other) == "receiver") or not haul.grab(other):
		return _bad("The second pair of hands")
	haul._physics_process(0.016)
	if player.burden != 2 or other.burden != 2:
		return _bad("Not carried together")
	other.position = player.position + Vector3(4, 0, 0)
	haul._physics_process(0.016)
	haul._physics_process(0.016)
	if haul.loads.receiver.holders.size() != 1:
		return _bad("The load stretches between rooms")
	var last: CharacterBody3D = main.get_node("Players/%d" % haul.loads.receiver.holders[0])
	trip.departed = false
	last.position = Vector3(1, 4, 46)
	for i: int in 30:
		haul._physics_process(0.016)
	if not haul.rows().is_empty():
		return _bad("Paid before going down")
	trip.departed = true
	haul._physics_process(0.016)
	if haul.rows() != {"LOOT_RECEIVER": 5200} or last.burden != 0 or not trip.receipt().has("LOOT_RECEIVER"):
		return _bad("Load not credited")
	trip.reset()
	haul.reset()
	print("PASS: heavy loads alone and together, no torch, tether, credited only at the garages")
	return true


func _bad(message: String) -> bool:
	_fail(message)
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
