extends RefCounted

const EncounterDef = preload("res://scripts/encounters/encounter_def.gd")
enum Stage { ASLEEP, STIRRING, WAKING, AWAKE }

var settings: EncounterDef
var stage: Stage = Stage.ASLEEP
var elapsed: float = 0.0
var pressure: float = 0.0
var _hold: float = 0.0


func _init(config: EncounterDef) -> void:
	settings = config


func advance(delta: float, impulse: float) -> void:
	elapsed += delta
	_hold -= delta
	pressure = clampf(pressure + impulse - settings.recovery * delta, 0.0, settings.awake + 0.15)
	if elapsed < settings.grace_seconds:
		pressure = minf(pressure, settings.awake - 0.05)
	if _hold > 0:
		return
	var previous: Stage = stage
	match stage:
		Stage.ASLEEP:
			if pressure >= settings.stir:
				stage = Stage.STIRRING
		Stage.STIRRING:
			if pressure >= settings.wake:
				stage = Stage.WAKING
			elif pressure < settings.stir * 0.7:
				stage = Stage.ASLEEP
		Stage.WAKING:
			if pressure >= settings.awake and elapsed >= settings.grace_seconds:
				stage = Stage.AWAKE
			elif pressure < settings.wake * 0.7:
				stage = Stage.STIRRING
		Stage.AWAKE:
			if pressure < settings.stir:
				stage = Stage.STIRRING
	if previous != stage:
		_hold = 0.38


func voice(level: float) -> float:
	if not is_finite(level) or level <= settings.whisper_limit:
		return 0.0
	var intensity: float = inverse_lerp(settings.whisper_limit, 1.0, minf(level, 1.0))
	return intensity * intensity * settings.voice_gain * 0.1


func attenuation(distance: float, blocked: bool) -> float:
	var ratio: float = distance / settings.half_distance
	return (settings.wall_factor if blocked else 1.0) / (1.0 + ratio * ratio)
