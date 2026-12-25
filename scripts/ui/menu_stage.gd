extends Node3D
# Classmates warming their hands by the drum while the menu is open.

const Schoolboy = preload("res://scripts/player/schoolboy.gd")
const PLACES := [[Vector3(-2.35, 4, 46.35), 2, "warm"], [Vector3(-3.5, 4, 45.72), 0, "straps"], [Vector3(-2.72, 4, 47.35), 1, "idle"]]
const FIRE := Vector3(-3.15, 4.7, 46.6)
var _boys: Array[Schoolboy] = []


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for spot: Array in PLACES:
		var boy := Schoolboy.new()
		add_child(boy)
		boy.setup(spot[1], false)
		boy.position = spot[0]
		var way := FIRE - boy.position
		boy.rotation.y = atan2(way.x, way.z)
		boy.play(spot[2])
		boy.clips.seek(randf() * 6.0)
		boy.pose.breath = 0.5
		_boys.append(boy)


func _process(delta: float) -> void:
	visible = get_node("../Players").get_child_count() == 0
	if not visible:
		return
	# Eyes stay on the fire; now and then one of them glances at another, slowly.
	var t := Time.get_ticks_msec() * 0.001
	for i: int in _boys.size():
		var phase := fmod(t + i * 7.0, 21.0)
		var target := _boys[(i + 1 + int((t + i * 7.0) / 21.0) % 2) % _boys.size()].global_position + Vector3.UP * 1.5 if phase < 5.0 else FIRE
		_boys[i].gaze(target, delta * 0.35, 0.7)
	var camera: Camera3D = get_node("../PreviewCamera")
	camera.position = Vector3(-4.75 + sin(t * 0.09) * 0.07, 5.35 + sin(t * 0.13) * 0.02, 50.4)
	camera.look_at(Vector3(-3.75, 5.25, 42) + Vector3(sin(t * 0.07) * 0.05, 0, 0))
