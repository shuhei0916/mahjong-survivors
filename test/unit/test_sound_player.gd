extends GutTest


func _player() -> SoundPlayer:
	var player := SoundPlayer.new()
	add_child_autofree(player)
	return player


func test_効果音を鳴らすと空いている再生器でその音を流す():
	var player := _player()

	assert_true(player.play("hit"))

	var playing := player.playing_streams()
	assert_eq(playing.size(), 1)
	if playing.size() == 1:
		assert_eq(playing[0].data, Sfx.make("hit").data)


func test_同じ音は最短間隔より短い間には重ねて鳴らさない():
	var player := _player()

	assert_true(player.play("hit"))
	assert_false(player.play("hit"))
	player.advance(SoundPlayer.MIN_INTERVAL)
	assert_true(player.play("hit"))


func test_違う音は同時に鳴らせる():
	var player := _player()

	assert_true(player.play("hit"))
	assert_true(player.play("kill"))
	assert_eq(player.playing_streams().size(), 2)


func test_再生器がすべてふさがっていれば鳴らさない():
	var player := _player()
	# 1秒ほど続く長い音で埋める
	for i in SoundPlayer.VOICES:
		player.advance(SoundPlayer.MIN_INTERVAL)
		assert_true(player.play("fail"))

	player.advance(SoundPlayer.MIN_INTERVAL)
	assert_false(player.play("fail"))


func test_鳴らすたびに音程が少しだけ揺れる():
	var player := _player()
	var pitches := {}
	for i in 10:
		player.advance(SoundPlayer.MIN_INTERVAL)
		player.play("shoot")
	for voice in player.get_children():
		if voice is AudioStreamPlayer and voice.stream != null:
			assert_between(voice.pitch_scale, 1.0 - SoundPlayer.PITCH_VARIATION, 1.0 + SoundPlayer.PITCH_VARIATION)
			pitches[voice.pitch_scale] = true
	assert_gt(pitches.size(), 1)


func test_知らない音は鳴らさない():
	assert_false(_player().play("nothing"))
