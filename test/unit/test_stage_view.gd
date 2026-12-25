extends GutTest

var view: StageView
var stage: Stage


func before_each():
	stage = Stage.new([], 1)
	stage.spawning = false
	view = autofree(StageView.new())
	view.start(stage)
	watch_signals(view)


func _advance(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		view._physics_process(0.1)
		t += 0.1


func test_クリアしても演出の間はfinishedを出さず演出が終わったら1回だけ出す():
	stage.time = stage.duration - 0.05
	_advance(0.1)
	assert_eq(stage.state, Stage.State.CLEARED)
	assert_signal_not_emitted(view, "finished")

	_advance(StageView.END_DELAY - 0.3)
	assert_signal_not_emitted(view, "finished")

	_advance(0.5)
	assert_signal_emit_count(view, "finished", 1)

	_advance(1.0)
	assert_signal_emit_count(view, "finished", 1)


func test_力尽きたときも演出が終わってからfinishedを出す():
	stage.player_hp = 1.0
	var enemy := stage.spawn_enemy(stage.player_position)
	_advance(0.1)
	assert_eq(stage.state, Stage.State.FAILED)
	assert_signal_not_emitted(view, "finished")

	_advance(StageView.END_DELAY + 0.1)
	assert_signal_emit_count(view, "finished", 1)


func test_演出の間の見出しはクリアなら生き延びた():
	assert_eq(view.ending_text(), "")

	stage.time = stage.duration - 0.05
	_advance(0.1)

	assert_eq(view.ending_text(), "生き延びた！")


func test_finishedを受けてその場でstopしてもエラーにならない():
	# main は finished を受けるとすぐ結果の画面に移り、stop で stage を外す
	view.finished.connect(func(_stage): view.stop())
	stage.time = stage.duration - 0.05

	_advance(StageView.END_DELAY + 0.5)

	assert_signal_emit_count(view, "finished", 1)
	assert_null(view.stage)


func test_ランで起きた出来事の効果音を鳴らす():
	var sound: SoundPlayer = add_child_autofree(SoundPlayer.new())
	view.sound = sound
	stage.spawn_enemy(stage.player_position)

	_advance(0.1)

	var playing := sound.playing_streams()
	assert_eq(playing.size(), 1)
	if playing.size() == 1:
		assert_eq(playing[0].data, Sfx.make("hurt").data)


func test_効果音の鳴らし先がなくても進む():
	stage.spawn_enemy(stage.player_position)

	_advance(0.1)

	assert_lt(stage.player_hp, stage.player_max_hp)


func _press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	view._unhandled_input(event)


func test_F3でデバッグ表示を切り替える():
	assert_false(view.debug_visible)

	_press(KEY_F3)
	assert_true(view.debug_visible)

	_press(KEY_F3)
	assert_false(view.debug_visible)


func test_デバッグ表示の文章に湧き方と敵の内訳を出す():
	stage.spawn_enemy(Vector2(100, 100))
	stage.spawn_enemy(Vector2(100, 200), "charger")

	var text := "\n".join(view.debug_lines())

	assert_string_contains(text, "%.2f" % stage.spawn_rate(stage.time))
	assert_string_contains(text, "追跡 1")
	assert_string_contains(text, "突進 1")


func test_撃った武器のバーだけが光りすぐに消える():
	var weapon := Stage.BASE_WEAPON.duplicate()
	weapon["slot"] = 2
	stage.weapons = [weapon]
	var enemy := stage.spawn_enemy(stage.player_position + Vector2(250, 0))
	enemy.move_speed = 0.0
	assert_eq(view.flash_of(2), 0.0)

	_advance(1.0)

	assert_gt(view.flash_of(2), 0.5)
	assert_eq(view.flash_of(0), 0.0)

	_advance(StageView.FLASH_TIME + 0.1)
	assert_eq(view.flash_of(2), 0.0)


func test_新しいランを始めると演出の状態は戻る():
	stage.time = stage.duration - 0.05
	_advance(StageView.END_DELAY + 0.2)

	var next := Stage.new([], 2)
	next.spawning = false
	view.start(next)

	assert_eq(view.ending_text(), "")
	_advance(0.5)
	assert_signal_emit_count(view, "finished", 1)


func test_経過時間を分と秒で出す():
	assert_eq(StageView.clock_text(0.0), "0:00")
	assert_eq(StageView.clock_text(65.9), "1:05")
	assert_eq(StageView.clock_text(600.0), "10:00")


## 手牌を持って始める。drawn はツモった牌
func _hold(tiles: String, drawn := "") -> void:
	view.size = Vector2(1152, 648)
	var hand := TileHand.new()
	hand.deal(Tile.parse(tiles))
	if drawn != "":
		hand.draw(Tile.parse(drawn)[0])
	stage.hold(hand)
	view.start(stage)


func _click(position: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = position
	event.pressed = true
	view._gui_input(event)


func _hover(index: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = view.hand_tile_rect(index).get_center()
	view._gui_input(event)


func test_手牌と武器のバーは画面の下の中央に出してアリーナと重ならない():
	_hold("123m456p789s1234z")
	var tiles := range(TileHand.COMPLETE_SIZE).map(view.hand_tile_rect)
	var bars := range(4).map(view.weapon_bar_rect)

	for rects in [tiles, bars]:
		assert_almost_eq((rects[0].position.x + rects[-1].end.x) / 2.0, 576.0, 0.5, "左右の中央")
		for i in rects.size():
			assert_gt(rects[i].position.y, view.to_screen(Stage.ARENA_SIZE).y, "アリーナより下")
			assert_lt(rects[i].end.y, 648.0)
			if i > 0:
				assert_gte(rects[i].position.x, rects[i - 1].end.x, "左から順に並ぶ")
	assert_gt(bars[0].position.y, tiles[0].end.y, "バーは手牌の下")


func test_ツモった牌だけ手牌から離して置く():
	_hold("123m456p789s1234z", "5z")

	assert_almost_eq(view.hand_tile_rect(12).position.x, view.hand_tile_rect(11).end.x, 0.01)
	assert_gt(view.hand_tile_rect(13).position.x, view.hand_tile_rect(12).end.x + 8.0)


func test_手牌の牌をクリックすると捨てる():
	_hold("123m456p789s1234z", "5z")

	_click(view.hand_tile_rect(9).get_center())

	assert_eq(stage.hand.discards, Tile.parse("1z"))
	assert_eq(stage.hand.count(), 13)


func test_牌のない所と右クリックでは捨てない():
	_hold("123m456p789s1234z", "5z")

	_click(Vector2(100, 100))
	_click(view.hand_tile_rect(0).get_center(), MOUSE_BUTTON_RIGHT)

	assert_eq(stage.hand.discards, [])


func test_ツモっていないときにクリックしても捨てずに断りの音を鳴らす():
	var sound: SoundPlayer = add_child_autofree(SoundPlayer.new())
	view.sound = sound
	_hold("123m456p789s1234z")

	_click(view.hand_tile_rect(0).get_center())

	assert_eq(stage.hand.count(), 13)
	assert_eq(sound.playing_streams().map(func(s): return s.data), [Sfx.make("deny").data])


func test_捨てると組が崩れる牌と組ができる牌が分かる():
	_hold("12m456p789s1234z9p", "3m")

	assert_eq(view.discard_result(11), 1, "4zを捨てると123萬ができる")
	assert_eq(view.discard_result(2), 0, "4筒を捨てても、123萬ができて差し引き0")
	assert_eq(view.discard_result(13), 0, "ツモ切り")

	_hold("123m456p789s1234z", "5z")
	assert_eq(view.discard_result(0), -1)


func test_カーソルを重ねた牌の名前と効果と捨てたときの変化を出す():
	_hold("123m456p789s1234z", "5z")
	assert_eq(view.hover_text(), "")

	_hover(0)
	assert_eq(view.hover_text(), "1萬　HP +3　捨てると組が崩れる")

	_hover(12)
	assert_eq(view.hover_text(), "北　貫通 +0.05")


func test_完成したら役と倍率を出す():
	_hold("123m456p777s555z2m")
	assert_eq(view.complete_text(), "")

	_hold("123m456p777s555z2m", "2m")
	assert_eq(view.complete_text(), "完成！　ツモ 1翻　→　すべてのバフ ×1.2")
