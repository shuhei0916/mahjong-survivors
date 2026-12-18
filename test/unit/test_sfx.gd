extends GutTest


func _samples(stream: AudioStreamWAV) -> PackedInt32Array:
	var samples := PackedInt32Array()
	var data := stream.data
	for i in range(0, data.size(), 2):
		samples.append(data.decode_s16(i))
	return samples


func test_どの効果音も16bitモノラルの音声になる():
	for sound in Sfx.NAMES:
		var stream := Sfx.make(sound)
		assert_not_null(stream, sound)
		if stream == null:
			continue
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, sound)
		assert_false(stream.stereo, sound)
		assert_eq(stream.mix_rate, Sfx.MIX_RATE, sound)


func test_どの効果音も短く無音ではない():
	for sound in Sfx.NAMES:
		var samples := _samples(Sfx.make(sound))
		var seconds := samples.size() / float(Sfx.MIX_RATE)
		var peak := 0
		for s in samples:
			peak = maxi(peak, absi(s))
		assert_between(seconds, 0.02, 1.5, sound)
		assert_gt(peak, 3000, sound)


func test_どの効果音も音の終わりは0に戻りプツッと鳴らない():
	for sound in Sfx.NAMES:
		var samples := _samples(Sfx.make(sound))
		assert_lt(absi(samples[samples.size() - 1]), 100, sound)


func test_同じ名前なら毎回同じ音になる():
	assert_eq(Sfx.make("hit").data, Sfx.make("hit").data)


func test_知らない名前ならnullを返す():
	assert_null(Sfx.make("nothing"))
