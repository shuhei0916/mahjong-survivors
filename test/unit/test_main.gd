extends GutTest
## ゲームの進行（開始の画面 → ラン → 結果の画面 → 次のラン）のテスト。

var main: Control


func before_each():
	main = add_child_autofree(load("res://main.tscn").instantiate())


func after_each():
	get_tree().paused = false


func _start() -> Stage:
	main._start_button.pressed.emit()
	return main._stage_view.stage


func _finish(state: Stage.State) -> void:
	var stage: Stage = main._stage_view.stage
	stage.state = state
	main._stage_view.finished.emit(stage)


func _press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)


func test_起動すると開始の画面が出てGOでランが始まる():
	assert_true(main._menu.visible)
	assert_false(main._stage_view.visible)
	assert_false(main._message_label.visible, "説明文は出さない")

	var stage := _start()

	assert_true(main._stage_view.visible)
	assert_false(main._menu.visible)
	assert_eq(stage.state, Stage.State.PLAYING)


func test_ランは整理された13枚の手牌とFist4つで始まる():
	var stage := _start()

	assert_eq(stage.hand.count(), 13)
	assert_true(stage.hand.can_draw())
	assert_false(stage.hand.sort(), "すでに整理されている")
	assert_eq(stage.tiles_left(), 136 - 13)
	assert_eq(stage.weapons.map(func(w: Dictionary): return w["name"]), ["Fist", "Fist", "Fist", "Fist"])


func test_力尽きると生存時間と撃破数とレベルを出す():
	var stage := _start()
	stage.time = 125.0
	stage.kills = 30
	stage.exp = 5

	_finish(Stage.State.FAILED)

	assert_true(main._menu.visible)
	assert_false(main._stage_view.visible)
	assert_eq(main._title_label.text, "力尽きた")
	assert_true(main._message_label.visible)
	assert_eq(main._message_label.text, "生存 2:05　30体撃破　レベル 2")


func test_時間まで生き延びるとラン完走():
	_start()

	_finish(Stage.State.CLEARED)

	assert_eq(main._title_label.text, "ラン完走！")


func test_もう一度始めると新しい山と手牌になる():
	var first := _start()
	_finish(Stage.State.FAILED)

	var second := _start()

	assert_not_same(second, first)
	assert_not_same(second.hand, first.hand)
	assert_eq(second.tiles_left(), 136 - 13)
	assert_eq(second.kills, 0)


func test_Escで一時停止ともう一度Escで再開():
	_press_escape()
	assert_true(get_tree().paused)
	assert_true(main._pause_menu.visible)

	_press_escape()
	assert_false(get_tree().paused)
	assert_false(main._pause_menu.visible)
