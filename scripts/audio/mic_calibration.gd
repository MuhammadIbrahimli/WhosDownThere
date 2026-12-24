extends RefCounted

enum Phase { SILENCE, SPEECH, READY }
const SILENCE_TICKS: int = 30
const SPEECH_TICKS: int = 20
const MIN_RMS: float = 0.0001

var phase: Phase = Phase.SILENCE
var ticks: int = 0
var level: float = 0.0
var _noise: float = 0.0
var _speech: float = 0.0


func update(rms: float) -> void:
	ticks += 1
	match phase:
		Phase.SILENCE:
			_noise += rms
			if ticks == SILENCE_TICKS:
				_noise = maxf(MIN_RMS, _noise / SILENCE_TICKS)
				phase = Phase.SPEECH
				ticks = 0
		Phase.SPEECH:
			_speech = maxf(_speech, rms)
			if ticks >= SPEECH_TICKS and _speech > _noise * 2.0:
				phase = Phase.READY
				ticks = 0
		Phase.READY:
			# Normal speech sits at the middle of the meter.
			var threshold: float = _noise * 1.5
			level = clampf(0.5 * (rms - threshold) / (_speech - threshold), 0.0, 1.0)
