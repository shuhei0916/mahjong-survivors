extends GutTest
## 戦闘後の画面で、手牌と控えを表示してクリックで入れ替える。

var tiles: TileHand
var view: HandView


func before_each():
	tiles = TileHand.new()
	view = add_child_autofree(HandView.new())
	watch_signals(view)


func _show(hand: String, bench: String) -> void:
	tiles.hand = Tile.parse(hand)
	tiles.bench = Tile.parse(bench)
	view.show_tiles(tiles)


func _tiles_of(buttons: Array[TileButton]) -> Array:
	return buttons.map(func(b: TileButton): return b.tile)


func test_手牌と控えの牌を並べる():
	_show("12m", "5p7z")

	assert_eq(_tiles_of(view.hand_buttons()), Tile.parse("12m"))
	assert_eq(_tiles_of(view.bench_buttons()), Tile.parse("5p7z"))


func test_控えの牌を押すと手牌に入る():
	_show("", "5p7z")

	view.bench_buttons()[0].pressed.emit()

	assert_eq(tiles.hand, Tile.parse("5p"))
	assert_eq(_tiles_of(view.hand_buttons()), Tile.parse("5p"))
	assert_eq(_tiles_of(view.bench_buttons()), Tile.parse("7z"))
	assert_signal_emit_count(view, "changed", 1)


func test_手牌の牌を押すと控えに戻る():
	_show("5p", "")

	view.hand_buttons()[0].pressed.emit()

	assert_eq(_tiles_of(view.hand_buttons()), [])
	assert_eq(_tiles_of(view.bench_buttons()), Tile.parse("5p"))
	assert_signal_emit_count(view, "changed", 1)


func test_手牌がいっぱいなら入らず断られたことを知らせる():
	_show("123456789m12345p", "7z")

	view.bench_buttons()[0].pressed.emit()

	assert_eq(tiles.hand.size(), 14)
	assert_signal_emit_count(view, "denied", 1)
	assert_signal_not_emitted(view, "changed")


func test_揃った3枚組をまとめて並べ効果を出す():
	_show("159m111z", "")

	assert_eq(_tiles_of(view.hand_buttons()), Tile.parse("111z159m"), "組が先、余りがあと")
	assert_eq(view.group_texts(), [Stats.describe(HandEffects.calculate(Tile.parse("111z")))])


func test_完成すると役と倍率を出し未完成なら完成の条件を出す():
	_show("123m", "")
	assert_string_contains(view.summary_text(), "あと11枚")

	_show("12345678911122m", "")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")


func test_14枚あっても完成していなければそう伝える():
	_show("123456789m12346p", "")

	assert_string_contains(view.summary_text(), "まだ完成していません")


func test_七対子はペアごとにまとめて並べる():
	_show("1133m2255p4477s66z", "")

	assert_eq(view.group_texts().size(), 7)
