extends GutTest
## 武器の枠4つ・ペアの枠・控えの間で牌を動かす。

var hand: TileHand


func before_each():
	hand = TileHand.new()


func _put(area: int, text: String) -> void:
	hand.areas[area].assign(Tile.parse(text))


func _tile(text: String) -> int:
	return Tile.parse(text)[0]


func _assert_area(area: int, text: String) -> void:
	assert_eq(hand.areas[area], Tile.parse(text), "場所 %d" % area)


func test_拾った牌は控えに番号順で入る():
	hand.gain(Tile.parse("5z3m"))
	hand.gain(Tile.parse("1p"))

	_assert_area(TileHand.BENCH, "3m1p5z")


func test_控えから枠へ動かすと番号順に並ぶ():
	_put(TileHand.BENCH, "123m")

	assert_true(hand.move(_tile("3m"), TileHand.BENCH, 0))
	assert_true(hand.move(_tile("1m"), TileHand.BENCH, 0))

	_assert_area(0, "13m")
	_assert_area(TileHand.BENCH, "2m")


func test_枠から別の枠や控えへ動かせる():
	_put(0, "12m")

	assert_true(hand.move(_tile("1m"), 0, 3))
	assert_true(hand.move(_tile("2m"), 0, TileHand.BENCH))

	_assert_area(0, "")
	_assert_area(3, "1m")
	_assert_area(TileHand.BENCH, "2m")


func test_同じ牌が複数あっても1枚だけ動く():
	_put(TileHand.BENCH, "111m")

	hand.move(_tile("1m"), TileHand.BENCH, 0)

	_assert_area(0, "1m")
	_assert_area(TileHand.BENCH, "11m")


func test_いっぱいの枠の牌に重ねると入れ替わる():
	_put(0, "124m")
	_put(TileHand.BENCH, "3m")

	assert_true(hand.move(_tile("3m"), TileHand.BENCH, 0, _tile("4m")))

	_assert_area(0, "123m")
	_assert_area(TileHand.BENCH, "4m")


func test_いっぱいの枠には重ねる牌がなければ入らない():
	_put(0, "124m")
	_put(TileHand.PAIR, "55z")
	_put(TileHand.BENCH, "3m")

	assert_false(hand.move(_tile("3m"), TileHand.BENCH, 0))
	assert_false(hand.move(_tile("3m"), TileHand.BENCH, TileHand.PAIR))

	_assert_area(TileHand.BENCH, "3m")


func test_同じ場所への移動や持っていない牌の移動はしない():
	_put(0, "1m")

	assert_false(hand.move(_tile("1m"), 0, 0))
	assert_false(hand.move(_tile("9m"), 0, 1))


func test_配られた牌は組とペアを枠に並べ残りは控えに置く():
	hand.deal(Tile.parse("9m123m555p11z46s7z2p"))

	_assert_area(0, "123m")
	_assert_area(1, "555p")
	_assert_area(2, "")
	_assert_area(TileHand.PAIR, "11z")
	_assert_area(TileHand.BENCH, "9m2p46s7z")


func test_武器4つとペアが揃うと完成():
	for i in 4:
		_put(i, ["123m", "456p", "777s", "555z"][i])
	assert_false(hand.is_complete())

	_put(TileHand.PAIR, "12m")
	assert_false(hand.is_complete(), "ペアの枠が違う牌")

	_put(TileHand.PAIR, "22m")
	assert_true(hand.is_complete())

	_put(0, "124m")
	assert_false(hand.is_complete(), "組になっていない枠がある")
