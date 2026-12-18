extends GutTest
## 手牌は常に13枚。牌は入れ替えでしか動かせず、14枚目（和了牌）の場所だけは空けておける。

const DEALT := "9m1z5p3m1z7s2m4p1m6p2z8s3z"

var hand: TileHand


func before_each():
	hand = TileHand.new()
	hand.deal(Tile.parse(DEALT))


func _bench(text: String) -> void:
	hand.bench.assign(Tile.parse(text))


func test_配られた牌は並べ替えずに配られた順で手牌に入る():
	assert_eq(hand.tiles.slice(0, 13), Tile.parse(DEALT))
	assert_eq(hand.tile_at(TileHand.EXTRA), TileHand.NONE)
	assert_eq(hand.bench, [])


func test_手牌は3枚ずつ武器の枠になり残りがペアの枠になる():
	assert_eq(hand.slot_tiles(0), Tile.parse("9m1z5p"))
	assert_eq(hand.slot_tiles(3), Tile.parse("6p2z8s"))
	assert_eq(hand.slot_tiles(TileHand.PAIR), Tile.parse("3z"))


func test_手牌の中で2枚の位置を入れ替える():
	assert_true(hand.move(0, 12))

	assert_eq(hand.tile_at(0), Tile.parse("3z")[0])
	assert_eq(hand.tile_at(12), Tile.parse("9m")[0])


func test_拾った牌は控えに番号順で入り手牌の牌と入れ替えられる():
	hand.gain(Tile.parse("5z2m"))
	assert_eq(hand.bench, Tile.parse("2m5z"))

	assert_true(hand.move(TileHand.BENCH, 1))
	assert_eq(hand.tile_at(1), Tile.parse("2m")[0])
	assert_eq(hand.bench, Tile.parse("1z5z"))

	assert_true(hand.move(0, TileHand.BENCH + 1), "手牌から控えの牌へ重ねても入れ替わる")
	assert_eq(hand.tile_at(0), Tile.parse("5z")[0])
	assert_eq(hand.bench, Tile.parse("1z9m"))


func test_手牌を13枚より減らす動かし方はできない():
	_bench("5z")

	assert_false(hand.move(0, TileHand.BENCH + 1), "控えの空いている所")
	assert_false(hand.move(0, TileHand.EXTRA), "空いている14枚目")

	assert_eq(hand.tiles.slice(0, 13), Tile.parse(DEALT))


func test_14枚目には控えから置けて戻すこともできる():
	_bench("5z6z")

	assert_true(hand.move(TileHand.BENCH, TileHand.EXTRA))
	assert_eq(hand.tile_at(TileHand.EXTRA), Tile.parse("5z")[0])
	assert_eq(hand.bench, Tile.parse("6z"))

	assert_true(hand.move(TileHand.EXTRA, TileHand.BENCH + 1))
	assert_eq(hand.tile_at(TileHand.EXTRA), TileHand.NONE)
	assert_eq(hand.bench, Tile.parse("6z5z"))


func test_同じ場所や控えどうしや牌のない所からは動かない():
	_bench("5z6z")

	assert_false(hand.move(0, 0))
	assert_false(hand.move(TileHand.BENCH, TileHand.BENCH + 1))
	assert_false(hand.move(TileHand.EXTRA, 0))


func test_控えを捨てても手牌は残る():
	_bench("5z6z")

	hand.discard_bench()

	assert_eq(hand.bench, [])
	assert_eq(hand.tiles.slice(0, 13), Tile.parse(DEALT))


func test_武器4つとペアが揃うと完成():
	hand.deal(Tile.parse("312m456p777s555z2m"))
	assert_false(hand.is_complete(), "13枚ではあと1枚足りない")

	_bench("3m2m")
	hand.move(TileHand.BENCH, TileHand.EXTRA)
	assert_false(hand.is_complete(), "ペアでない")

	hand.move(TileHand.BENCH, TileHand.EXTRA)
	assert_true(hand.is_complete())

	hand.move(0, 3)
	assert_false(hand.is_complete(), "組が崩れた")
