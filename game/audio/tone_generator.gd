extends RefCounted
class_name ToneGenerator

const SAMPLE_RATE: int = 22050
const DURATION_SECONDS: float = 0.16
const AMPLITUDE: float = 0.18


static func create_beep(frequency_hz: float) -> AudioStreamWAV:
	var sample_count: int = roundi(SAMPLE_RATE * DURATION_SECONDS)
	var audio_data: PackedByteArray = PackedByteArray()
	audio_data.resize(sample_count * 2)
	for sample_index: int in range(sample_count):
		var time_seconds: float = float(sample_index) / SAMPLE_RATE
		var envelope: float = 1.0 - float(sample_index) / sample_count
		var sample_value: float = sin(TAU * frequency_hz * time_seconds) * envelope * AMPLITUDE
		audio_data.encode_s16(sample_index * 2, roundi(sample_value * 32767.0))

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = audio_data
	return stream

static func create_phrase(notes: Array[float]) -> AudioStreamWAV:
	var stream: AudioStreamWAV = create_beep(notes[0])
	var phrase: PackedByteArray = PackedByteArray()
	for frequency: float in notes:
		phrase.append_array(create_beep(frequency).data)
	stream.data = phrase
	return stream


static func create_dial_up() -> AudioStreamWAV:
	var stream: AudioStreamWAV = create_beep(1200.0)
	var count: int = SAMPLE_RATE
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for index: int in range(count):
		var time: float = float(index) / SAMPLE_RATE
		var envelope: float = minf(time * 40.0, 1.0) * minf((1.0 - time) * 20.0, 1.0)
		var carrier: float
		if time < 0.3:
			carrier = sin(TAU * (650.0 * time + 900.0 * time * time))
		elif time < 0.65:
			var frequency: float = 1200.0 if int(time * 32.0) % 2 == 0 else 2100.0
			carrier = sin(TAU * frequency * time)
		else:
			carrier = sin(TAU * 1700.0 * time + sin(TAU * 73.0 * time) * 3.0)
		data.encode_s16(index * 2, roundi(carrier * envelope * AMPLITUDE * 32767.0))
	stream.data = data
	return stream
