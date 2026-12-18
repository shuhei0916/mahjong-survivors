extends GutTest
## 戦闘の合間の画面で、武器の枠・ペアの枠・控えの牌をドラッグ＆ドロップで動かす。

var hand: TileHand
var view: HandView


func before_each():
	hand = TileHand.new()
	view = add_child_autofree(HandView.new())
	watch_signals(view)


func _show(slots: Array, pair: String, bench: String) -> void:
	for i in slots.size():
		hand.areas[i].assign(Tile.parse(slots[i]))
	hand.areas[TileHand.PAIR].assign(Tile.parse(pair))
	hand.areas[TileHand.BENCH].assign(Tile.parse(bench))
	view.show_hand(hand, 10.0)


func _shown(area: int) -> Array:
	return view.tile_views(area).map(func(v: TileView): return v.tile)


func _drag(tile: String, from: int) -> Dictionary:
	return {"tile": Tile.parse(tile)[0], "from": from}


func test_枠と控えの牌を並べる():
	_show(["123m", "", "5p"], "77z", "19s")

	assert_eq(_shown(0), Tile.parse("123m"))
	assert_eq(_shown(2), Tile.parse("5p"))
	assert_eq(_shown(TileHand.PAIR), Tile.parse("77z"))
	assert_eq(_shown(TileHand.BENCH), Tile.parse("19s"))


func test_控えの牌を枠に落とすと移り変わったことを知らせる():
	_show(["12m"], "", "3m")

	view.drop(_drag("3m", TileHand.BENCH), 0)

	assert_eq(_shown(0), Tile.parse("123m"))
	assert_eq(_shown(TileHand.BENCH), [])
	assert_signal_emit_count(view, "changed", 1)


func test_いっぱいの枠の牌の上に落とすと入れ替わる():
	_show(["124m"], "", "3m")

	view.drop(_drag("3m", TileHand.BENCH), 0, Tile.parse("4m")[0])

	assert_eq(_shown(0), Tile.parse("123m"))
	assert_eq(_shown(TileHand.BENCH), Tile.parse("4m"))


func test_入らない枠に落とすと断られたことを知らせる():
	_show(["124m"], "", "3m")

	view.drop(_drag("3m", TileHand.BENCH), 0)

	assert_signal_emit_count(view, "denied", 1)
	assert_signal_not_emitted(view, "changed")


func test_元の場所に落としたときは何も起きない():
	_show(["124m"], "", "")

	view.drop(_drag("4m", 0), 0, Tile.parse("1m")[0])

	assert_signal_not_emitted(view, "denied")
	assert_signal_not_emitted(view, "changed")


func test_枠の下に武器の威力を出し組ならボーナスも出す():
	_show(["123m", "777s", "159m", ""], "", "")

	assert_eq(view.status_text(0), "剛弾 威力12")
	assert_eq(view.bonus_text(0), "連番！ 威力×2")
	assert_eq(view.bonus_text(1), "3枚揃い！ 威力×3.5")
	assert_eq(view.status_text(2), "剛弾 威力6")
	assert_eq(view.bonus_text(2), "")
	assert_eq(view.status_text(3), "空き")


func test_あと1枚で組やペアになるなら待っている牌を出す():
	_show(["45m", "1p"], "7z", "")

	assert_eq(view.bonus_text(0), "待ち 3萬・6萬")
	assert_eq(view.bonus_text(1), "")
	assert_eq(view.bonus_text(TileHand.PAIR), "待ち 中")

	_show(["45m", "1p"], "77z", "")
	assert_eq(view.bonus_text(TileHand.PAIR), "ペア！")


func test_完成すると役と倍率を出す():
	_show(["123m", "456m", "789m", "111m"], "2m", "")
	assert_string_contains(view.summary_text(), "完成すると")

	_show(["123m", "456m", "789m", "111m"], "22m", "")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")
