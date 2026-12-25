extends Node3D

const Kit = preload("res://scripts/rooms/room_kit.gd")
const Props = preload("res://scripts/rooms/props.gd")
const Dweller = preload("res://scripts/encounters/dweller.gd")
const DogBody = preload("res://scripts/characters/dog_body.gd")
const NoiseSystem = preload("res://scripts/systems/noise_system.gd")
const Sleep = preload("res://scripts/encounters/sleeper_state.gd")
const PANT = preload("res://assets/sfx/pant.wav")
const RUSTLE = preload("res://assets/sfx/rustle.wav")
const BARK = preload("res://assets/sfx/bark.wav")
const SIGH = preload("res://assets/sfx/sigh.wav")
const COUGH = preload("res://assets/sfx/cough.wav")
const Soundscape = preload("res://scripts/audio/soundscape.gd")
const IMPACT = preload("res://assets/sfx/impact.wav")
const Plan = preload("res://scripts/encounters/encounter_plan.gd")
const PIPE = preload("res://assets/sfx/pipe.wav")
const WHINE = preload("res://assets/sfx/whine.wav")
var _pipe := AudioStreamPlayer3D.new()
var _pipe_cycle: int = -1
var _breath_cycle: int = -1
var _pack := Node3D.new()
var _bed := Node3D.new()
var _man := Dweller.new()
var _dog := DogBody.new()
var _bread := MeshInstance3D.new()
var _dog_speed: float = 0.0
var _dog_moving: float = 0.0
var _spoken: String = ""
var _talk_time: float = 0.0
var _pending: String = ""
var _wait := 0.0
var _cue: String = ""
var _repeat: float = 0.0
var _caption_time: float = 0.0
var _event_time := 0.0
var _speech := AudioStreamPlayer3D.new()
@onready var _noise: NoiseSystem = get_parent()
@onready var _voice: AudioStreamPlayer3D = $Voice
@onready var _text: Label = $Captions/Text


func event_caption(key: String) -> void:
	_text.text = key
	_event_time = 1.65
	_caption_time = _event_time


func hold_caption(text: String, seconds: float) -> void:
	_text.text = text
	_event_time = seconds
	_caption_time = seconds


func _ready() -> void:
	add_child(_pipe)
	_pipe.stream = PIPE
	_pipe.max_distance = 9
	_pipe.unit_size = 3
	_pipe.volume_db = -7
	_voice.bus = &"World"
	_pipe.bus = &"World"
	_speech.bus = &"World"
	_speech.unit_size = 4
	_speech.max_distance = 16
	_speech.volume_db = 2
	add_child(_speech)
	_build_camp()
	add_child(_man)
	add_child(_dog)
	add_child(_bread)
	var loaf := CapsuleMesh.new()
	loaf.radius = 0.055
	loaf.height = 0.27
	_bread.mesh = loaf
	_bread.material_override = Props.plain(Color("8a5526"), 0.8)
	_bread.rotation = Vector3(PI / 2, 0.6, 0)
	stop()


func _build_camp() -> void:
	# A dry bed of flattened boxes, a wool blanket roll and what a man carries with him.
	add_child(_bed)
	_bed.position = NoiseSystem.REST
	var card := Kit.cardboard()
	for i: int in 4:
		var sheet := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.78 + 0.07 * (i % 2), 0.007, 0.92 - 0.06 * i)
		sheet.mesh = mesh
		sheet.material_override = card if i % 2 else Kit.cardboard(0.8)
		sheet.position = Vector3((i - 1.5) * 0.5, 0.006 + i * 0.006, 0.02 * sin(i * 2.0))
		sheet.rotation = Vector3(0, sin(i * 5.0) * 0.1, 0.006 * (i - 1.5))
		_bed.add_child(sheet)
	_bed.add_child(_pack)
	Props.put(_pack, "trashbag", Vector3(-1.08, 0.02, -0.3), 0.7, 0.72)
	Props.put(_pack, "modified_thermos", Vector3(-0.35, 0.02, 0.62), 0.4, 0.95)
	Props.put(_pack, "russian_food_cans_01", Vector3(-0.62, 0.02, 0.6), 1.9, 2.0, "russian_food_cans_01_can_fish")
	Props.put(_pack, "vintage_oil_lamp", Vector3(-1.2, 0.02, 0.35), 0.3, 0.42)
	Props.put(_pack, "can_rusted", Vector3(-0.85, 0.02, 0.68), 0.3, 0.7)
	Props.put(_pack, "book_encyclopedia_set_01", Vector3(-0.12, 0.035, -0.58), 0.4, 0.8, "book_encyclopedia_set_01_book05").rotation.z = PI / 2


func stop() -> void:
	_event_time = 0
	_pipe.stop()
	_pipe_cycle = -1
	_breath_cycle = -1
	_bread.hide()
	_bed.hide()
	_man.hide()
	_man.forget()
	_dog.hide()
	_voice.stop()
	_speech.stop()
	for child: Node in get_children():
		if child is AudioStreamPlayer3D and child not in [_voice, _pipe, _speech]:
			child.stop()
			child.queue_free()
	_text.text = ""
	_cue = ""
	_spoken = ""
	_pending = ""
	_talk_time = 0.0


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	if _noise.kind == NoiseSystem.Kind.NONE or not _noise.plan:
		return
	var plan := _noise.plan
	_caption_time -= delta
	_event_time -= delta
	if _caption_time <= 0:
		_text.text = ""
	_pipe_sound(plan)
	_bread.visible = _noise.food_position != Vector3.ZERO
	_bread.position = _noise.food_position
	var dog: bool = _noise.kind == NoiseSystem.Kind.DOG
	var man: bool = _noise.kind == NoiseSystem.Kind.HUMAN
	_dog.visible = dog
	_man.visible = man
	_bed.visible = man
	_text.visible = Settings.subtitles and _noise.talk.line.is_empty()
	_pack.visible = bool(plan.clues & Plan.DETAIL)
	if man:
		_move_man(delta, plan)
	if dog:
		_move_dog(delta, plan)
	if not _noise.talk.line.is_empty():
		_voice.stop()
		return
	if not dog and (not plan.sleeping() or _noise.stage == Sleep.Stage.AWAKE):
		return
	_voice.position = _noise.dog_position + Vector3.UP * 0.45
	if not plan.sleeping() and not _noise.alarmed:
		return
	_sound(delta, dog)


func _move_man(delta: float, plan: Plan) -> void:
	# He never leaves his bed: lies, wakes, sits up, talks and lies down again.
	var talk := _noise.talk
	if talk.line != _spoken:
		# When the boys walk off, he still finishes his sentence.
		_spoken = talk.line
		_pending = _spoken
		_wait = 0.0
		if talk.asked_by and not talk.reply.is_empty():
			# First the boy asks aloud, then the man answers.
			_wait = _noise.get_node("../Boys").utter(talk.asked_by, talk.reply, false) + 0.25
	_wait -= delta
	if not _pending.is_empty() and _wait <= 0:
		_spoken = _pending
		_pending = ""
		if not _spoken.is_empty():
			_talk_time = clampf(tr(_spoken).length() * 0.055, 1.0, 7.0)
			var spoken_time := _speak(_spoken, NoiseSystem.REST + Vector3(-0.2, 0.95, 0))
			if spoken_time > 0:
				_talk_time = spoken_time
	_talk_time -= delta
	_man.pose.talking = move_toward(_man.pose.talking, 1.0 if _talk_time > 0 else 0.0, delta * 6)
	var up: bool = talk.awake() and not (talk.offended and _talk_time <= 0)
	_man.position = NoiseSystem.REST + Vector3(-0.2, 0.024, 0)
	_man.rotation.y = PI / 2
	_man.sleep_pose(delta, 3 if up and not plan.sleeping() else (0 if talk.offended and not up else _noise.stage), up or _noise.stage >= Sleep.Stage.WAKING)
	var person := _listener()
	if person and up:
		_man.gaze(person.get_node("Camera").global_position, delta)
	else:
		_man.pose.yaw = lerpf(_man.pose.yaw, 0, 1.0 - exp(-3.0 * delta))
		_man.pose.pitch = lerpf(_man.pose.pitch, 0, 1.0 - exp(-3.0 * delta))


func _speak(key: String, at: Vector3) -> float:
	# Recorded line in the chosen language, if there is one. Returns its length.
	for kind: String in ["mp3", "ogg", "wav"]:
		var path := "res://assets/voice/%s/%s.%s" % [TranslationServer.get_locale().left(2), key, kind]
		if ResourceLoader.exists(path):
			var clip: AudioStream = load(path)
			if _speech.playing:
				_speech.stop()
			_speech.stream = clip
			_speech.position = at
			_speech.play()
			return clip.get_length()
	return 0.0


func say(key: String, at: Vector3, seconds: float) -> void:
	# A voice that belongs to nobody in the room.
	_speak(key, at)
	_text.text = key
	_event_time = seconds
	_caption_time = seconds


func _listener() -> Node3D:
	# Whoever speaks with him, else the nearest visitor.
	var crew := _noise.get_node("../Players")
	if _noise.talk.speaker:
		return crew.get_node_or_null(str(_noise.talk.speaker)) as Node3D
	var best: Node3D = null
	for player: Node3D in crew.get_children():
		var away := player.position.distance_to(_noise.dog_position)
		if away < 4.5 and (not best or away < best.position.distance_to(_noise.dog_position)):
			best = player
	return best


func _move_dog(delta: float, plan: Plan) -> void:
	var travel: Vector3 = _noise.dog_position - _dog.position
	travel.y = 0
	_dog.position = _noise.dog_position
	var pace := travel.length() / maxf(delta, 0.0001)
	_dog_speed = lerpf(_dog_speed, pace if pace < 9.0 else 0.0, 1.0 - exp(-10.0 * delta))
	_dog_moving = 0.25 if _dog_speed > 0.15 else _dog_moving - delta
	if _dog_moving > 0:
		if travel.length() > 0.001:
			_dog.rotation.y = lerp_angle(_dog.rotation.y, atan2(travel.x, travel.z), 1.0 - exp(-14.0 * delta))
		_dog.play("run" if _dog_speed > 1.5 else "walk", _dog_speed)
		return
	var person := _listener()
	if plan.sleeping() and _noise.dog_position == NoiseSystem.REST:
		_dog.rotation.y = lerp_angle(_dog.rotation.y, 1.15, 1.0 - exp(-4.0 * delta))
	elif person:
		var way := person.position - _dog.position
		_dog.rotation.y = lerp_angle(_dog.rotation.y, atan2(way.x, way.z), 1.0 - exp(-5.0 * delta))
	elif not plan.sleeping():
		_dog.rotation.y = -signf(plan.origin.x) * PI / 2
	if _dog.clips.current_animation == "bark" and _dog.clips.is_playing():
		return
	if not plan.sleeping():
		_dog.play("growl" if _noise.alarmed else ("sniff" if plan.mode == Plan.Mode.HIDE else "idle"))
		return
	match _noise.stage:
		Sleep.Stage.ASLEEP:
			_dog.play("lay")
		Sleep.Stage.STIRRING:
			_dog.play("stir")
		Sleep.Stage.WAKING:
			_dog.play("lie_alert")
		_:
			_dog.play("growl" if _noise.food_position == Vector3.ZERO else "pant")


func _pipe_sound(plan: Plan) -> void:
	if plan.pipe_z == 0:
		return
	var cycle := floori(_noise.elapsed / 4.2)
	if cycle == _pipe_cycle:
		return
	_pipe_cycle = cycle
	_pipe.position = Vector3(-1.29, 2.61, plan.pipe_z)
	_pipe.play()
	if _near(_pipe) and _event_time <= 0:
		_text.text = "PIPE_RATTLE"
		_caption_time = 1.2


func _near(source: AudioStreamPlayer3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and source.global_position.distance_to(camera.global_position) < source.max_distance


func _sound(delta: float, dog: bool) -> void:
	_repeat -= delta
	var key: String = "DOG_BREATH" if dog else "HUMAN_SNORE"
	var clip: AudioStream = PANT if dog else load("res://assets/sfx/snore_%d.wav" % randi_range(1, 3))
	var delay: float = 3.4 if dog else 5.2
	var volume: float = -7.0
	match _noise.stage if _noise.plan.sleeping() else Sleep.Stage.AWAKE:
		Sleep.Stage.ASLEEP:
			var cycle := floori(_noise.elapsed / delay)
			if cycle == _breath_cycle:
				return
			_breath_cycle = cycle
			var clues := _noise.plan.clues
			if clues & Plan.VOCAL and (not (clues & Plan.BREATH) or cycle % 2 == 1) and (dog or cycle % 7 == 3):
				key = "DOG_WHINE" if dog else "HUMAN_GRUNT"
				clip = WHINE if dog else COUGH
			_repeat = 0
		Sleep.Stage.STIRRING:
			key = "SLEEP_RUSTLE"
			clip = RUSTLE
			delay = 2.4
		Sleep.Stage.WAKING:
			key = "DOG_FAST" if dog else "HUMAN_GRUNT"
			clip = PANT if dog else SIGH
			delay = 1.65
		Sleep.Stage.AWAKE:
			key = "DOG_BARK" if dog else "HUMAN_AWAKE"
			clip = BARK if dog else SIGH
			volume = -2.0 if _noise.alarmed else -6.0
			delay = 1.6 if _noise.alarmed else 4.0
			if _noise.alarmed and not dog:
				key = "HUMAN_ALARM"
				clip = SIGH
	if key == _cue and _repeat > 0:
		return
	_cue = key
	_repeat = delay
	_voice.stream = clip
	_voice.pitch_scale = 1.28 if dog and _noise.stage == Sleep.Stage.WAKING else 1.0
	_voice.volume_db = volume
	_voice.play()
	if clip == BARK:
		_dog.play("bark")
		_dog.clips.seek(0)
	if _near(_voice) and _event_time <= 0:
		_text.text = key
		_caption_time = minf(delay, 1.45)


func play_noise(at: Vector3, sort: int, volume: float) -> void:
	var sound := AudioStreamPlayer3D.new()
	sound.bus = &"World"
	add_child(sound)
	sound.global_position = at
	sound.stream = IMPACT if sort == 1 else (load("res://assets/sfx/rung_%d.wav" % randi_range(1, 3)) if sort == 3 else Soundscape.footstep(at, sort == 2))
	sound.pitch_scale = randf_range(0.93, 1.07)
	sound.volume_db = volume
	sound.unit_size = 2.0
	sound.finished.connect(sound.queue_free)
	sound.play()
