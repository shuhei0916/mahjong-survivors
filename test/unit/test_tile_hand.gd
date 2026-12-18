extends GutTest
## 拾った牌を手牌に取り、いらない牌を捨てる。取っている間は13枚を超えてよく、13枚に戻すと次へ進める。

const DEALT := "9m1z5p3m1z7s2m4p1m6p2z8s3z"

var hand: TileHand


func before_each():
	hand = TileHand.new()
	hand.deal(Tile.parse(DEALT))


func test_配られた牌は並べ替えずに手牌に入り3枚ずつ武器の枠になる():
	assert_eq(hand.tiles, Tile.parse(DEALT))
	assert_eq(hand.slot_tiles(0), Tile.parse("9m1z5p"))
	assert_eq(hand.slot_tiles(3), Tile.parse("6p2z8s"))
	assert_eq(hand.slot_tiles(TileHand.PAIR), Tile.parse("3z"))


func test_拾った牌を取ると手牌の右端に加わり13枚を超えられる():
	hand.gain(Tile.parse("5z2m"))
	assert_eq(hand.bench, Tile.parse("2m5z"), "拾った牌は番号順")

	assert_true(hand.take(TileHand.Area.BENCH, 1))
	assert_true(hand.take(TileHand.Area.BENCH, 0))

	assert_eq(hand.tiles, Tile.parse(DEALT + "5z2m"))
	assert_eq(hand.count(), 15)
	assert_eq(hand.bench, [])


func test_捨てた跡には右端の牌が入りほかの牌は動かない():
	hand.gain(Tile.parse("5z2m"))
	hand.take(TileHand.Area.BENCH, 0)
	hand.take(TileHand.Area.BENCH, 0)

	assert_true(hand.discard(1))

	assert_eq(hand.tiles, Tile.parse("9m5z5p3m1z7s2m4p1m6p2z8s3z2m"))
	assert_eq(hand.discards, Tile.parse("1z"))


func test_右端の牌を捨てるとそのまま減る():
	hand.gain(Tile.parse("5z"))
	hand.take(TileHand.Area.BENCH, 0)

	hand.discard(13)

	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_13枚から捨てると空きができ次に取った牌がそこに入る():
	hand.gain(Tile.parse("2m"))
	hand.discard(1)
	assert_eq(hand.tiles[1], TileHand.NONE)
	assert_eq(hand.count(), 12)
	assert_false(hand.discard(1), "空いた所は捨てられない")

	hand.take(TileHand.Area.BENCH, 0)

	assert_eq(hand.slot_tiles(0), Tile.parse("9m2m5p"))


func test_捨て牌は手牌に戻せる():
	hand.discard(1)

	assert_true(hand.take(TileHand.Area.DISCARDS, 0))

	assert_eq(hand.tiles, Tile.parse(DEALT))
	assert_eq(hand.discards, [])


func test_手牌は画面に収まる枚数までしか取れない():
	hand.gain(Tile.parse("123456789m1234p"))
	while hand.count() < TileHand.MAX_SIZE:
		assert_true(hand.take(TileHand.Area.BENCH, 0))

	assert_false(hand.take(TileHand.Area.BENCH, 0))
	assert_eq(hand.count(), TileHand.MAX_SIZE)


func test_重ねた牌と入れ替える():
	hand.gain(Tile.parse("2m"))

	assert_true(hand.swap(TileHand.Area.HAND, 0, 12))
	assert_eq(hand.tiles[0], Tile.parse("3z")[0])
	assert_eq(hand.tiles[12], Tile.parse("9m")[0])

	assert_true(hand.swap(TileHand.Area.BENCH, 0, 0))
	assert_eq(hand.tiles[0], Tile.parse("2m")[0])
	assert_eq(hand.bench, Tile.parse("3z"))

	assert_false(hand.swap(TileHand.Area.HAND, 0, 0))


func test_空いた所に重ねるとそこへ移る():
	hand.gain(Tile.parse("2m"))
	hand.discard(1)

	hand.swap(TileHand.Area.BENCH, 0, 1)

	assert_eq(hand.tiles[1], Tile.parse("2m")[0])
	assert_eq(hand.bench, [])


func test_次へ進めるのは13枚のときか14枚で完成しているときだけ():
	assert_true(hand.is_ready())

	hand.discard(0)
	assert_false(hand.is_ready(), "12枚")

	hand.deal(Tile.parse(DEALT + "1m"))
	assert_false(hand.is_ready(), "完成していない14枚")

	hand.deal(Tile.parse("123m456p777s555z22m"))
	assert_true(hand.is_ready(), "完成した14枚")

	hand.deal(Tile.parse("123m456p777s555z222m"))
	assert_false(hand.is_complete(), "15枚")
	assert_false(hand.is_ready(), "15枚")


func test_次へ進むと拾った牌の残りと捨て牌がなくなり手牌は残る():
	hand.gain(Tile.parse("5z6z"))
	hand.take(TileHand.Area.BENCH, 0)
	hand.discard(13)

	hand.clear_leftovers()

	assert_eq(hand.bench, [])
	assert_eq(hand.discards, [])
	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_武器4つとペアが揃うと完成():
	hand.deal(Tile.parse("123m456p777s555z2m"))
	assert_false(hand.is_complete(), "あと1枚足りない")
	hand.deal(Tile.parse("123m456p777s555z23m"))
	assert_false(hand.is_complete(), "ペアでない")
	hand.deal(Tile.parse("132m456p777s555z22m"))
	assert_false(hand.is_complete(), "連番の順に並んでいない")
	hand.deal(Tile.parse("123m456p777s555z22m"))
	assert_true(hand.is_complete())
