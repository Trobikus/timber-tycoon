extends TestCase


func _peak(stream: AudioStreamWAV) -> float:
	var data := stream.data
	var peak := 0
	for i in range(0, data.size(), 2):
		peak = maxi(peak, absi(data.decode_s16(i)))
	return peak / 32767.0


func test_every_sound_is_audible_and_unclipped() -> void:
	for name in SoundSynth.SOUNDS:
		var s := SoundSynth.make(name)
		assert_true(s.data.size() > 400, "%s has samples" % name)
		var p := _peak(s)
		assert_true(p > 0.1, "%s audible (peak %.2f)" % [name, p])
		assert_true(p <= 0.95, "%s not clipping" % name)
		assert_eq(s.format, AudioStreamWAV.FORMAT_16_BITS)


func test_sounds_are_deterministic() -> void:
	assert_eq(SoundSynth.make(&"axe_hit").data, SoundSynth.make(&"axe_hit").data)


func test_music_loops() -> void:
	var m := MusicComposer.compose(1)
	var beat := 60.0 / MusicComposer.BPM
	assert_eq(m.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_near(float(m.data.size() / 2) / SoundSynth.RATE, 4.0 * beat, 0.01, "one bar long")
	assert_true(_peak(m) > 0.05, "music audible")
