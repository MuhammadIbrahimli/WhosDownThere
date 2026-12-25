extends RefCounted

# Mono PCM16, 30 ms per packet. Keep the fractional phase across render frames.
const RATE := 16000
const SAMPLES := 480
const BYTES := SAMPLES * 2

var _phase := 0
var _sum := 0.0
var _count := 0
var _packet := PackedByteArray()


func encode(frames: PackedVector2Array, rate: int) -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	for frame: Vector2 in frames:
		_sum += (frame.x + frame.y) * 0.5
		_count += 1
		_phase += RATE
		if _phase >= rate:
			_phase -= rate
			var offset := _packet.size()
			_packet.resize(offset + 2)
			_packet.encode_s16(offset, roundi(clampf(_sum / _count, -1.0, 1.0) * 32767))
			_sum = 0.0
			_count = 0
			if _packet.size() == BYTES:
				packets.append(_packet)
				_packet = PackedByteArray()
	return packets


static func decode(packet: PackedByteArray) -> PackedVector2Array:
	var frames := PackedVector2Array()
	if packet.size() != BYTES:
		return frames
	frames.resize(SAMPLES)
	for i: int in SAMPLES:
		frames[i] = Vector2.ONE * (packet.decode_s16(i * 2) / 32767.0)
	return frames
