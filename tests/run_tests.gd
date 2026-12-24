extends SceneTree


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
	if not _check_microphone(main):
		return
	quit(0)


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
	if mic.get("status") != "MIC_UNAVAILABLE" or label.text != label.tr("MIC_UNAVAILABLE"):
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


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
