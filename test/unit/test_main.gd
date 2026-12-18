extends GutTest
## ゲームの進行（ステージ → 合間の画面 → 次のステージ）のテスト。

var main: Control


func before_each():
	main = add_child_autofree(load("res://main.tscn").instantiate())


func after_each():
	get_tree().paused = false


func _finish(state: Stage.State, number: int, exp := 0) -> void:
	var stage := Stage.new([], 1, number)
	stage.state = state
	stage.exp = exp
	main._stage_view.finished.emit(stage)


func _press_escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	main._unhandled_input(event)


func test_起動するとステージ1の戦闘から始まる():
	assert_true(main._stage_view.visible)
	assert_false(main._intermission.visible)
	assert_eq(main._stage_view.stage.number, 1)


func test_クリアすると合間の画面に移りEXPを得て次のステージに進める():
	_finish(Stage.State.CLEARED, 1, 5)

	assert_false(main._stage_view.visible)
	assert_true(main._intermission.visible)
	assert_eq(main._title_label.text, "ステージ 1 クリア！")
	assert_eq(main._level.level, 2)

	main._start_button.pressed.emit()

	assert_true(main._stage_view.visible)
	assert_false(main._intermission.visible)
	assert_eq(main._stage_view.stage.number, 2)


func test_力尽きるとレベルもステージも最初に戻る():
	_finish(Stage.State.CLEARED, 1, 5)
	_finish(Stage.State.FAILED, 2)

	assert_eq(main._title_label.text, "ステージ 2 で力尽きた")
	assert_eq(main._level.level, 1)
	main._start_button.pressed.emit()
	assert_eq(main._stage_view.stage.number, 1)


func test_最後のステージをクリアするとラン完走で最初に戻る():
	_finish(Stage.State.CLEARED, StageRoute.LENGTH)

	assert_eq(main._title_label.text, "ラン完走！")
	main._start_button.pressed.emit()
	assert_eq(main._stage_view.stage.number, 1)


func test_Escで一時停止ともう一度Escで再開():
	_press_escape()
	assert_true(get_tree().paused)
	assert_true(main._pause_menu.visible)

	_press_escape()
	assert_false(get_tree().paused)
	assert_false(main._pause_menu.visible)


func _clear_with_loot(loot: String) -> void:
	var stage := Stage.new([], 1, 1)
	stage.state = Stage.State.CLEARED
	stage.loot = Tile.parse(loot)
	main._stage_view.finished.emit(stage)


func test_クリアすると拾った牌が控えに入り合間の画面に並ぶ():
	_clear_with_loot("123m")

	assert_eq(main._tiles.bench, Tile.parse("123m"))
	assert_eq(main._hand_view.bench_buttons().size(), 3)


func test_手牌に3枚組を作ると次のステージで強くなる():
	_clear_with_loot("123m")
	for i in 3:
		main._hand_view.bench_buttons()[0].pressed.emit()
	assert_eq(main._stat_panel.row_controls("attack")[2].text, "13")

	main._start_button.pressed.emit()

	assert_eq(Stats.calculate(main._stage_view.stage._effects)["attack"], 13.0)


func test_山はランを通して同じものを使う():
	var wall: TileWall = main._stage_view.stage._wall
	_clear_with_loot("")
	main._start_button.pressed.emit()

	assert_same(main._stage_view.stage._wall, wall)


func test_力尽きると牌を失い山も新しくなる():
	var wall: TileWall = main._stage_view.stage._wall
	_clear_with_loot("123m")
	_finish(Stage.State.FAILED, 2)

	assert_eq(main._tiles.bench, [])
	assert_eq(main._hand_view.bench_buttons().size(), 0)
	main._start_button.pressed.emit()
	assert_not_same(main._stage_view.stage._wall, wall)
