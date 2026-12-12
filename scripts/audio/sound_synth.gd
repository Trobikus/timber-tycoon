class_name SoundSynth
extends RefCounted
## Procedural sound effects. Every sound is synthesised from oscillators,
## envelopes and filtered noise at startup – no audio files, no licences.
## Output is deterministic (seeded noise), which keeps it unit-testable.

const RATE := 22050

const SOUNDS: Array[StringName] = [
	&"axe_hit", &"tree_creak", &"tree_thud", &"collect", &"sell", &"upgrade", &"level_up", &"click", &"error",
]


static func make(sound: StringName) -> AudioStreamWAV:
	var buf: PackedFloat32Array
	match sound:
		&"axe_hit":
			buf = _axe_hit()
		&"tree_creak":
			buf = _tree_creak()
		&"tree_thud":
			buf = _tree_thud()
		&"collect":
			buf = _collect()
		&"sell":
			buf = _sell()
		&"upgrade":
			buf = _upgrade()
		&"level_up":
			buf = _level_up()
		&"click":
			buf = _click()
		&"error":
			buf = _error()
		_:
			buf = PackedFloat32Array()
	return to_stream(buf)


# --- Building blocks ---------------------------------------------------------------

static func buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


## Deterministic white noise generator (xorshift), returns -1..1.
class NoiseGen:
	var _s: int

	func _init(seed_value: int) -> void:
		_s = seed_value if seed_value != 0 else 1

	func next() -> float:
		_s ^= (_s << 13) & 0xFFFFFFFF
		_s ^= (_s >> 17)
		_s ^= (_s << 5) & 0xFFFFFFFF
		_s &= 0xFFFFFFFF
		return float(_s) / 2147483647.5 - 1.0


## Adds a tone with exponential decay and a short linear attack.
static func add_tone(b: PackedFloat32Array, start: float, freq: float, length: float, amp: float, decay: float, wave: int = 0, attack: float = 0.004, freq_end: float = -1.0) -> void:
	var s0 := int(start * RATE)
	var n := int(length * RATE)
	var phase := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= b.size():
			break
		var t := float(i) / RATE
		var f := freq if freq_end < 0.0 else lerpf(freq, freq_end, t / length)
		phase += TAU * f / RATE
		var v: float
		match wave:
			1:  # triangle
				v = 2.0 / PI * asin(sin(phase))
			2:  # soft square
				v = tanh(sin(phase) * 3.0) * 0.8
			_:
				v = sin(phase)
		var env := minf(1.0, t / attack) * exp(-t * decay)
		b[idx] += v * amp * env


## Adds low-passed noise (one-pole filter; cutoff 0..1, small = darker).
static func add_noise(b: PackedFloat32Array, start: float, length: float, amp: float, decay: float, cutoff: float, seed_value: int, highpass: bool = false) -> void:
	var noise := NoiseGen.new(seed_value)
	var s0 := int(start * RATE)
	var n := int(length * RATE)
	var lp := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= b.size():
			break
		var t := float(i) / RATE
		var x := noise.next()
		lp += cutoff * (x - lp)
		var v := (x - lp) if highpass else lp
		b[idx] += v * amp * exp(-t * decay) * minf(1.0, t / 0.002)


static func to_stream(b: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var peak := 0.0
	for v in b:
		peak = maxf(peak, absf(v))
	var gain := 0.9 / peak if peak > 0.9 else 1.0
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		bytes.encode_s16(i * 2, int(clampf(b[i] * gain, -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = b.size()
	return s


static func note_freq(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


# --- Sounds ------------------------------------------------------------------------------

static func _axe_hit() -> PackedFloat32Array:
	var b := buffer(0.28)
	add_tone(b, 0.0, 190.0, 0.25, 0.75, 22.0, 0, 0.002, 70.0)   # body thump
	add_noise(b, 0.0, 0.2, 0.9, 32.0, 0.35, 11)                  # wood crack
	add_tone(b, 0.0, 1750.0, 0.04, 0.25, 110.0, 1, 0.001)        # steel click
	add_noise(b, 0.0, 0.06, 0.35, 60.0, 0.9, 12, true)           # chip spray
	return b


static func _tree_creak() -> PackedFloat32Array:
	var b := buffer(0.9)
	var phase := 0.0
	for i in b.size():
		var t := float(i) / SoundSynth.RATE
		var f := 95.0 + 35.0 * sin(TAU * 5.0 * t) + 40.0 * t
		phase += TAU * f / SoundSynth.RATE
		var grain := 0.55 + 0.45 * sin(TAU * 31.0 * t)
		var env := minf(1.0, t / 0.08) * clampf((0.9 - t) / 0.3, 0.0, 1.0)
		b[i] += (2.0 / PI * asin(sin(phase))) * 0.45 * grain * env
	add_noise(b, 0.0, 0.9, 0.12, 2.0, 0.08, 21)
	return b


static func _tree_thud() -> PackedFloat32Array:
	var b := buffer(0.9)
	add_tone(b, 0.0, 62.0, 0.8, 0.9, 6.5, 0, 0.003, 38.0)
	add_noise(b, 0.0, 0.7, 0.9, 7.0, 0.05, 31)                    # rumble
	add_noise(b, 0.03, 0.6, 0.25, 6.0, 0.6, 32, true)             # leaves rustle
	add_tone(b, 0.0, 140.0, 0.15, 0.3, 25.0, 1, 0.002, 90.0)
	return b


static func _collect() -> PackedFloat32Array:
	var b := buffer(0.32)
	for k in 2:
		var st := k * 0.085
		add_tone(b, st, 620.0 + k * 260.0, 0.14, 0.45, 38.0, 1, 0.002)
		add_tone(b, st, 1240.0 + k * 520.0, 0.08, 0.12, 60.0, 0, 0.002)
		add_noise(b, st, 0.05, 0.25, 70.0, 0.5, 41 + k)
	return b


static func _sell() -> PackedFloat32Array:
	var b := buffer(0.7)
	for k in 2:
		var st := k * 0.09
		var f := 1318.5 if k == 0 else 1975.5
		add_tone(b, st, f, 0.6, 0.35, 7.0, 0, 0.002)
		add_tone(b, st, f * 2.76, 0.3, 0.1, 14.0, 0, 0.002)
		add_tone(b, st, f * 1.5, 0.4, 0.08, 10.0, 0, 0.002)
	return b


static func _upgrade() -> PackedFloat32Array:
	var b := buffer(0.85)
	var notes := [72, 76, 79, 84]
	for k in notes.size():
		var f := note_freq(notes[k])
		add_tone(b, k * 0.07, f, 0.6, 0.32, 6.0, 1, 0.003)
		add_tone(b, k * 0.07, f * 2.0, 0.3, 0.08, 10.0, 0, 0.003)
	add_noise(b, 0.25, 0.5, 0.06, 5.0, 0.9, 51, true)
	return b


static func _level_up() -> PackedFloat32Array:
	var b := buffer(1.3)
	var notes := [67, 72, 76, 79]
	for k in notes.size():
		var last := k == notes.size() - 1
		var f := note_freq(notes[k])
		add_tone(b, k * 0.11, f, 1.0 if last else 0.2, 0.3, 2.5 if last else 9.0, 2, 0.006)
		add_tone(b, k * 0.11, f * 0.5, 1.0 if last else 0.2, 0.15, 2.5 if last else 9.0, 1, 0.006)
	add_tone(b, 0.33, note_freq(84), 0.9, 0.1, 3.0, 0, 0.01)
	return b


static func _click() -> PackedFloat32Array:
	var b := buffer(0.07)
	add_tone(b, 0.0, 950.0, 0.06, 0.45, 80.0, 1, 0.001, 700.0)
	add_noise(b, 0.0, 0.02, 0.15, 150.0, 0.7, 61)
	return b


static func _error() -> PackedFloat32Array:
	var b := buffer(0.32)
	add_tone(b, 0.0, 220.0, 0.12, 0.35, 10.0, 2, 0.003)
	add_tone(b, 0.13, 175.0, 0.17, 0.35, 9.0, 2, 0.003)
	return b
