extends OmniLight3D
# A tired lamp: mostly steady, sometimes stuttering together with its bulb, dark without the mains.

var nervous: float = 0.0
var glow: StandardMaterial3D
var _base: float
var _shine: float
var _time: float
var _burst: float = 0.0
var _live := true
var _delay: float = 0.0


func _ready() -> void:
	_base = light_energy
	_shine = glow.emission_energy_multiplier if glow else 0.0
	_time = randf_range(1, 6)
	set_process(nervous > 0)


func set_live(on: bool) -> void:
	# Shelter lamps follow the mains; old tubes catch one after another.
	if on == _live:
		return
	_live = on
	_delay = randf_range(0.1, 1.6) if on else 0.0
	if on:
		_burst = _delay + randf_range(0.3, 1.1)
		set_process(true)
	else:
		_show(0.0)
		set_process(false)


func _show(level: float) -> void:
	light_energy = _base * level
	visible = level > 0.01
	if glow:
		glow.emission_energy_multiplier = _shine * level
		glow.albedo_color = Color(light_color * (0.35 + 0.65 * minf(level, 1.0)), 1)


func _process(delta: float) -> void:
	if _delay > 0:
		_delay -= delta
		_show(0.0)
		return
	_time -= delta
	_burst -= delta
	if _time <= 0:
		_burst = randf_range(0.15, 0.9)
		_time = randf_range(2.0, 11.0) / maxf(nervous, 0.05)
	var level := 1.0 - 0.03 * nervous * randf()
	if _burst > 0:
		level = 0.12 if randf() < 0.45 else randf_range(0.6, 1.05)
	_show(level)
	if nervous <= 0 and _burst <= 0:
		set_process(false)
