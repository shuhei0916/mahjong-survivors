extends GutTest
## 手牌（効果が出る14枚まで）と控え。

var tiles: TileHand


func before_each():
	tiles = TileHand.new()


func test_拾った牌は控えに番号順で入る():
	tiles.gain(Tile.parse("5z3m"))
	tiles.gain(Tile.parse("1p"))

	assert_eq(tiles.bench, Tile.parse("3m1p5z"))
	assert_eq(tiles.hand, [])


func test_控えから手牌に入れるとどちらも番号順に並ぶ():
	tiles.gain(Tile.parse("123m"))

	assert_true(tiles.equip(Tile.parse("3m")[0]))
	assert_true(tiles.equip(Tile.parse("1m")[0]))

	assert_eq(tiles.hand, Tile.parse("13m"))
	assert_eq(tiles.bench, Tile.parse("2m"))


func test_同じ牌が複数あっても1枚だけ動く():
	tiles.gain(Tile.parse("111m"))

	tiles.equip(0)

	assert_eq(tiles.hand, [0])
	assert_eq(tiles.bench, [0, 0])


func test_手牌から控えに戻せる():
	tiles.gain(Tile.parse("12m"))
	tiles.equip(0)

	assert_true(tiles.unequip(0))

	assert_eq(tiles.hand, [])
	assert_eq(tiles.bench, Tile.parse("12m"))


func test_持っていない牌は動かせない():
	assert_false(tiles.equip(0))
	assert_false(tiles.unequip(0))


func test_手牌は14枚までで入らなければ控えに残る():
	tiles.gain(Tile.parse("123456789m123456p"))
	for tile in Tile.parse("123456789m12345p"):
		assert_true(tiles.equip(tile))

	assert_false(tiles.equip(Tile.parse("6p")[0]))

	assert_eq(tiles.hand.size(), 14)
	assert_eq(tiles.bench, Tile.parse("6p"))
