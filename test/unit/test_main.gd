extends GutTest
## ゲームの進行（ウェーブ → 合間の画面 → 次のウェーブ）のテスト。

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


func test_起動すると13枚の手牌が配られた画面から始まりGOでウェーブ1に進む():
	assert_true(main._intermission.visible)
	assert_false(main._stage_view.visible)
	assert_false(main._message_label.visible, "説明文は出さない")
	assert_false(main._hand.tiles.slice(0, 13).has(TileHand.NONE))
	assert_eq(main._hand.pool, [])
	assert_eq(main._wall.remaining(), 136 - 13)

	main._start_button.pressed.emit()

	assert_true(main._stage_view.visible)
	assert_false(main._intermission.visible)
	assert_eq(main._stage_view.stage.number, 1)


func test_クリアすると合間の画面に移りEXPを得て次のウェーブに進める():
	_finish(Stage.State.CLEARED, 1, 5)

	assert_false(main._stage_view.visible)
	assert_true(main._intermission.visible)
	assert_eq(main._title_label.text, "ウェーブ 1 クリア！")
	assert_eq(main._level.level, 2)

	main._start_button.pressed.emit()

	assert_true(main._stage_view.visible)
	assert_false(main._intermission.visible)
	assert_eq(main._stage_view.stage.number, 2)


func test_力尽きるとレベルもウェーブも最初に戻る():
	_finish(Stage.State.CLEARED, 1, 5)
	_finish(Stage.State.FAILED, 2)

	assert_eq(main._title_label.text, "ウェーブ 2 で力尽きた")
	assert_eq(main._level.level, 1)
	main._start_button.pressed.emit()
	assert_eq(main._stage_view.stage.number, 1)


func test_最後のウェーブをクリアするとラン完走で最初に戻る():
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


func test_クリアすると拾った牌が並ぶ():
	_clear_with_loot("123m")

	assert_eq(main._hand.pool, Tile.parse("123m"))
	assert_eq(main._hand_view.views(TileHand.Area.POOL).size(), 3)


func test_次のウェーブに進むと取らなかった牌は捨てられ手牌は残る():
	_clear_with_loot("123m")
	var tiles: Array[int] = main._hand.tiles.duplicate()

	main._start_button.pressed.emit()

	assert_eq(main._hand.pool, [])
	assert_eq(main._hand.tiles, tiles)


func test_入れ替えた手牌が次のウェーブの武器になる():
	_clear_with_loot("123m")
	for i in 3:
		main._hand_view.drop(TileHand.Area.POOL, i, TileHand.Area.HAND, i)

	main._start_button.pressed.emit()

	var weapons: Array[Dictionary] = main._stage_view.stage.weapons
	assert_eq(weapons, HandWeapons.list(main._hand, Weapon.START))
	assert_eq(weapons.map(func(w: Dictionary): return w["name"]), ["Fist", "Fist"])
	assert_almost_eq(Stats.calculate(weapons[0]["effects"])["attack"], 19.0, 0.001, "萬子の連番")
	assert_same(main._stage_view.hand, main._hand, "戦闘中も手牌を表示する")


func test_手牌が13枚でないとGOを押しても進めずエラーを出す():
	_clear_with_loot("123m")
	main._hand_view.click(TileHand.Area.POOL, 0)

	main._start_button.pressed.emit()

	assert_true(main._intermission.visible)
	assert_false(main._stage_view.visible)
	assert_string_contains(main._hand_view.error_text(), "13枚にしてください")
	assert_eq(main._hand.pool.size(), 2, "拾った牌は捨てられない")

	main._hand_view.click(TileHand.Area.HAND, 13)
	main._start_button.pressed.emit()

	assert_true(main._stage_view.visible)


func test_山はランを通して同じものを使う():
	var wall: TileWall = main._wall
	_clear_with_loot("")
	main._start_button.pressed.emit()

	assert_same(main._stage_view.stage._wall, wall)


func test_力尽きると新しい山から13枚配り直す():
	var wall: TileWall = main._wall
	_clear_with_loot("123m")
	_finish(Stage.State.FAILED, 2)

	assert_not_same(main._wall, wall)
	assert_eq(main._wall.remaining(), 136 - 13)
	assert_eq(main._hand.pool, [])
