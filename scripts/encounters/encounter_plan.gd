extends RefCounted
# Who is home tonight. The man keeps to his own bed; the dog may be anywhere below.

enum Mode { HUMAN_SLEEP, DOG_SLEEP, SIT, HIDE, BARK, CROSS, PIPE }
const BREATH := 1
const DETAIL := 2
const VOCAL := 4
const HOME := Vector3(0, 0, -3.7)
const ODDS := [Mode.HUMAN_SLEEP, Mode.HUMAN_SLEEP, Mode.HUMAN_SLEEP, Mode.HUMAN_SLEEP, Mode.SIT, Mode.SIT, Mode.DOG_SLEEP, Mode.HIDE, Mode.BARK, Mode.CROSS, Mode.PIPE]

var mode: Mode
var clues: int = 0
var origin: Vector3
var pipe_z: float = 0.0


func _init(round_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = round_seed
	mode = ODDS[rng.randi_range(0, ODDS.size() - 1)]
	var side := -1.0 if rng.randi_range(0, 1) == 0 else 1.0
	if mode == Mode.PIPE or rng.randf() < 0.35:
		pipe_z = 16.2 + rng.randi_range(0, 5) * 1.9
	match mode:
		Mode.HUMAN_SLEEP, Mode.DOG_SLEEP:
			clues = 7 ^ (1 << rng.randi_range(0, 2))
			origin = HOME
		Mode.SIT:
			clues = DETAIL
			origin = HOME
		Mode.HIDE, Mode.BARK, Mode.CROSS:
			origin = Vector3(side * 1.60, 0, 5.53 if rng.randi_range(0, 1) == 0 else 13.55)
		Mode.PIPE:
			origin = Vector3(-1.29, 2.61, pipe_z)


func sleeping() -> bool:
	return mode == Mode.HUMAN_SLEEP or mode == Mode.DOG_SLEEP


func man() -> bool:
	return mode == Mode.HUMAN_SLEEP or mode == Mode.SIT


func dog() -> bool:
	return mode in [Mode.DOG_SLEEP, Mode.HIDE, Mode.BARK, Mode.CROSS]


func position_at(seconds: float) -> Vector3:
	if mode == Mode.CROSS:
		return Vector3(lerpf(origin.x, -origin.x, clampf(seconds / 1.28, 0.0, 1.0)), 0, origin.z)
	if mode == Mode.HIDE:
		return origin + Vector3(signf(origin.x) * 1.75, 0, 0) * clampf(seconds / 0.72, 0.0, 1.0)
	return origin
