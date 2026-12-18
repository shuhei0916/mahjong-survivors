extends GutTest
## 戦闘の合間の画面で、控えと手牌の牌をドラッグ＆ドロップで入れ替える。

var hand: TileHand
var view: HandView


func before_each():
	hand = TileHand.new()
	view = add_child_autofree(HandView.new())
	watch_signals(view)


func _show(tiles: String, bench := "") -> void:
	hand.deal(Tile.parse(tiles))
	hand.bench.assign(Tile.parse(bench))
	view.show_hand(hand, 10.0)


func _shown(views: Array[TileView]) -> Array:
	return views.map(func(v: TileView): return v.tile)


func test_手牌14か所と控えの牌を並べる():
	_show("9m1z5p3m1z7s2m4p1m6p2z8s3z", "19s")

	assert_eq(_shown(view.hand_views()), Tile.parse("9m1z5p3m1z7s2m4p1m6p2z8s3z") + [TileHand.NONE])
	assert_eq(_shown(view.bench_views()), Tile.parse("19s"))


func test_落とすと入れ替わったことを知らせる():
	_show("124m456p789s555z1m", "3m")

	view.drop(TileHand.BENCH, 2)

	assert_eq(_shown(view.hand_views()).slice(0, 3), Tile.parse("123m"))
	assert_eq(_shown(view.bench_views()), Tile.parse("4m"))
	assert_signal_emit_count(view, "changed", 1)


func test_手牌が減る所に落とすと断られたことを知らせる():
	_show("124m456p789s555z1m", "3m")

	view.drop(0, TileHand.BENCH + 1)

	assert_signal_emit_count(view, "denied", 1)
	assert_signal_not_emitted(view, "changed")


func test_元の場所や控えの中に落としたときは何も起きない():
	_show("124m456p789s555z1m", "39m")

	view.drop(0, 0)
	view.drop(TileHand.BENCH, TileHand.BENCH + 1)
	view.drop(TileHand.BENCH, TileHand.BENCH + 2)

	assert_signal_not_emitted(view, "denied")
	assert_signal_not_emitted(view, "changed")


func test_枠の下に武器の威力を出し組になっていればその名前も出す():
	_show("123m777s159m45m9p1z")

	assert_eq(view.status_text(0), HandWeapons.describe(HandWeapons.of_slot(hand, 0), 10.0))
	assert_eq(view.bonus_text(0), "連番！")
	assert_eq(view.bonus_text(1), "3枚揃い！")
	assert_eq(view.status_text(2), HandWeapons.describe(HandWeapons.of_slot(hand, 2), 10.0))


func test_組になっていない枠には何が足りないかを出さない():
	_show("123m777s159m45m9p1z")

	assert_eq(view.bonus_text(2), "")
	assert_eq(view.bonus_text(3), "")
	assert_eq(view.bonus_text(TileHand.PAIR), "")


func test_完成したときだけ役と倍率を出す():
	_show("123m456m789m111m2m")
	assert_eq(view.summary_text(), "")

	_show("123m456m789m111m22m")
	assert_eq(view.bonus_text(TileHand.PAIR), "ペア！")
	assert_string_contains(view.summary_text(), "清一色 6翻")
	assert_string_contains(view.summary_text(), "×2.4")
