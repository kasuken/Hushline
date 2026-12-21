extends Node

const RATE := 22050
const VOICES := 12

var _bank: Dictionary[String, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _mix := PackedFloat32Array()

var muted: bool = false:
	set(value):
		muted = value
		if muted:
			for voice in _voices:
				voice.stop()


func _ready() -> void:
	_rng.seed = 8042
	_build_bank()
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_rng.randomize()


func play(key: String, pan: float = 0.0) -> void:
	if muted or not _bank.has(key):
		return
	for voice in _voices:
		if not voice.playing:
			voice.stream = _bank[key]
			voice.volume_db = -7.0 - 3.0 * minf(absf(pan), 1.0)
			voice.pitch_scale = _rng.randf_range(0.96, 1.04) if key in ["shot", "enemy", "step"] else 1.0
			voice.play()
			return


# Layer a swept oscillator and filtered noise under one short attack and cubic decay.
func _burst(at: float, duration: float, gain: float, hz: float, end_hz: float,
		noise: float = 0.0, brightness: float = 0.65) -> void:
	var offset := roundi(at * RATE)
	var count := roundi(duration * RATE)
	if offset + count > _mix.size():
		_mix.resize(offset + count)
	var phase := 0.0
	var hiss := 0.0
	for i in count:
		var u := float(i) / (count - 1)
		var decay := 1.0 - u
		var env := minf(1.0, i / 22.0) * decay * decay * decay
		phase += TAU * lerpf(hz, end_hz, 1.0 - decay * decay) / RATE
		if noise > 0.0:
			hiss = lerpf(hiss, _rng.randf_range(-1.0, 1.0), brightness)
		_mix[offset + i] += env * (gain * sin(phase) + noise * hiss)


func _save(key: String) -> void:
	var pcm := PackedByteArray()
	pcm.resize(_mix.size() * 2)
	for i in _mix.size():
		pcm.encode_s16(i * 2, roundi(32767.0 * tanh(_mix[i])))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = pcm
	_bank[key] = wav
	_mix.clear()


func _build_bank() -> void:
	_burst(0.0, 0.055, 0.36, 920, 110, 1.1, 0.92)
	_burst(0.0, 0.21, 0.94, 178, 48, 0.55, 0.24)
	_burst(0.068, 0.045, 0.13, 1870, 1050, 0.24)
	_save("shot")

	_burst(0.0, 0.095, 0.4, 410, 95, 0.87)
	_burst(0.012, 0.34, 0.54, 118, 44, 0.68, 0.18)
	_save("enemy")

	_burst(0.0, 0.052, 0.31, 1570, 840, 0.52)
	_burst(0.022, 0.09, 0.22, 2340, 2180)
	_save("hit")

	_burst(0.0, 0.32, 0.78, 157, 36, 0.83, 0.32)
	_burst(0.055, 0.23, 0.31, 206, 49)
	_save("hurt")

	_burst(0.0, 0.095, 0.23, 780, 270, 0.56)
	_burst(0.24, 0.14, 0.38, 314, 132, 0.6, 0.38)
	_burst(0.39, 0.065, 0.22, 1410, 510, 0.48)
	_save("reload")

	_burst(0.0, 0.19, 0.29, 440, 880)
	_burst(0.09, 0.26, 0.23, 1320, 1320)
	_save("relay")

	_burst(0.0, 0.56, 0.34, 330, 330)
	_burst(0.1, 0.55, 0.3, 494, 494)
	_burst(0.2, 0.58, 0.27, 659, 659)
	_burst(0.33, 0.82, 0.24, 988, 988)
	_save("win")

	_burst(0.0, 0.75, 0.4, 247, 147)
	_burst(0.16, 0.98, 0.52, 123, 55, 0.2, 0.09)
	_save("loss")

	_burst(0.0, 0.065, 0.23, 1120, 600, 0.16)
	_save("click")

	_burst(0.0, 0.044, 0.11, 860, 1080)
	_save("hover")

	_burst(0.0, 0.15, 0.2, 112, 55, 0.46, 0.13)
	_burst(0.034, 0.09, 0.0, 0, 0, 0.13, 0.36)
	_save("step")

	_burst(0.0, 0.13, 0.24, 660, 660)
	_burst(0.055, 0.21, 0.23, 988, 988)
	_save("pickup")

	_burst(0.0, 0.041, 0.29, 530, 250, 0.32)
	_burst(0.029, 0.036, 0.17, 970, 590, 0.21)
	_save("empty")
