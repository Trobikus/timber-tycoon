class_name MusicComposer
extends RefCounted
## Composes a calm, loopable background track procedurally: soft pad chords,
## a walking bass and a seeded pentatonic pluck melody. Deterministic.

const BPM := 88.0
const PROGRESSION := [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]  # C Am F G
const SCALE := [0, 2, 4, 7, 9]  # major pentatonic


## Renders `bars` bars (4/4). Two bars per chord; loops seamlessly.
static func compose(bars: int = 8, seed_value: int = 4711) -> AudioStreamWAV:
	var beat := 60.0 / BPM
	var length := bars * 4 * beat
	var b := SoundSynth.buffer(length)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for bar in bars:
		var chord: Array = PROGRESSION[(bar / 2) % PROGRESSION.size()]
		var t0 := bar * 4 * beat
		if bar % 2 == 0:
			for note in chord:
				_pad(b, t0, 8 * beat, SoundSynth.note_freq(note - 12), 0.06)
		# Bass on beats 1 and 3.
		SoundSynth.add_tone(b, t0, SoundSynth.note_freq(chord[0] - 24), beat * 1.8, 0.22, 2.2, 1, 0.01)
		SoundSynth.add_tone(b, t0 + 2 * beat, SoundSynth.note_freq(chord[(bar % 2) + 1] - 24), beat * 1.8, 0.18, 2.4, 1, 0.01)
		# Melody: 8th notes with rests, notes biased towards chord tones.
		for step in 8:
			if rng.randf() < 0.42:
				continue
			var degree: int = SCALE[rng.randi() % SCALE.size()]
			var octave := 72 if rng.randf() < 0.75 else 84
			var note := octave + degree
			if rng.randf() < 0.4:
				note = chord[rng.randi() % chord.size()] + 12
			var st := t0 + step * beat * 0.5
			SoundSynth.add_tone(b, st, SoundSynth.note_freq(note), beat * 0.9, 0.11, 5.5, 1, 0.004)
			SoundSynth.add_tone(b, st, SoundSynth.note_freq(note) * 2.0, beat * 0.4, 0.025, 9.0, 0, 0.004)
	_soften_loop_edge(b)
	return SoundSynth.to_stream(b, true)


## Pad voice: slow attack/release sine with gentle vibrato.
static func _pad(b: PackedFloat32Array, start: float, length: float, freq: float, amp: float) -> void:
	var s0 := int(start * SoundSynth.RATE)
	var n := int(length * SoundSynth.RATE)
	var phase := 0.0
	var phase2 := 0.0
	for i in n:
		var idx := s0 + i
		if idx >= b.size():
			break
		var t := float(i) / SoundSynth.RATE
		phase += TAU * freq * (1.0 + 0.002 * sin(TAU * 4.5 * t)) / SoundSynth.RATE
		phase2 += TAU * freq * 1.003 / SoundSynth.RATE
		var env := minf(1.0, t / 0.8) * minf(1.0, (length - t) / 0.8)
		b[idx] += (sin(phase) + 0.5 * sin(phase2)) * amp * env


## Tiny crossfade so tails at the loop point do not click.
static func _soften_loop_edge(b: PackedFloat32Array) -> void:
	var fade := int(0.02 * SoundSynth.RATE)
	for i in fade:
		var k := float(i) / fade
		b[i] *= k
		b[b.size() - 1 - i] *= k
