extends GutTest
## 拾った牌を手牌に取り、いらない牌を捨てる。取っている間は13枚を超えてよく、13枚に戻すと次へ進める。

const DEALT := "9m1z5p3m1z7s2m4p1m6p2z8s3z"

var hand: TileHand


func before_each():
	hand = TileHand.new()
	hand.deal(Tile.parse(DEALT))


func test_配られた牌は並べ替えずに手牌に入る():
	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_拾った牌を取ると手牌の右端に加わり13枚を超えられる():
	hand.gain(Tile.parse("5z2m"))
	assert_eq(hand.pool, Tile.parse("2m5z"), "拾った牌は番号順")

	assert_true(hand.take(1))
	assert_true(hand.take(0))

	assert_eq(hand.tiles, Tile.parse(DEALT + "5z2m"))
	assert_eq(hand.count(), 15)
	assert_eq(hand.pool, [])


func test_捨てた跡には右端の牌が入りほかの牌は動かない():
	hand.gain(Tile.parse("5z2m"))
	hand.take(0)
	hand.take(0)

	assert_true(hand.discard(1))

	assert_eq(hand.tiles, Tile.parse("9m5z5p3m1z7s2m4p1m6p2z8s3z2m"))
	assert_eq(hand.pool, Tile.parse("1z"))


func test_右端の牌を捨てるとそのまま減る():
	hand.gain(Tile.parse("5z"))
	hand.take(0)

	hand.discard(13)

	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_13枚から捨てると空きができ次に取った牌がそこに入る():
	hand.gain(Tile.parse("2m"))
	hand.discard(1)
	assert_eq(hand.tiles[1], TileHand.NONE)
	assert_eq(hand.count(), 12)
	assert_false(hand.discard(1), "空いた所は捨てられない")

	hand.take(0)

	assert_eq(hand.tiles.slice(0, 3), Tile.parse("9m2m5p"))


func test_捨てた牌は場の牌の末尾に並び手牌に戻せる():
	hand.gain(Tile.parse("5z"))
	hand.discard(1)
	assert_eq(hand.pool, Tile.parse("5z1z"))

	assert_true(hand.take(1))

	assert_eq(hand.tiles, Tile.parse(DEALT))
	assert_eq(hand.pool, Tile.parse("5z"))


func test_手牌は画面に収まる枚数までしか取れない():
	hand.gain(Tile.parse("123456789m1234p"))
	while hand.count() < TileHand.MAX_SIZE:
		assert_true(hand.take(0))

	assert_false(hand.take(0))
	assert_eq(hand.count(), TileHand.MAX_SIZE)


func test_重ねた牌と入れ替える():
	hand.gain(Tile.parse("2m"))

	assert_true(hand.swap(TileHand.Area.HAND, 0, 12))
	assert_eq(hand.tiles[0], Tile.parse("3z")[0])
	assert_eq(hand.tiles[12], Tile.parse("9m")[0])

	assert_true(hand.swap(TileHand.Area.POOL, 0, 0))
	assert_eq(hand.tiles[0], Tile.parse("2m")[0])
	assert_eq(hand.pool, Tile.parse("3z"))

	assert_false(hand.swap(TileHand.Area.HAND, 0, 0))


func test_空いた所に重ねるとそこへ移る():
	hand.gain(Tile.parse("2m"))
	hand.discard(1)

	hand.swap(TileHand.Area.POOL, 0, 1)

	assert_eq(hand.tiles[1], Tile.parse("2m")[0])
	assert_eq(hand.pool, Tile.parse("1z"), "捨てた牌だけが残る")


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


func test_次へ進むと場の牌がなくなり手牌は残る():
	hand.gain(Tile.parse("5z6z"))
	hand.discard(0)
	hand.take(2)

	hand.clear_pool()

	assert_eq(hand.pool, [])
	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_4組とペアがそれぞれ隣り合って揃うと完成():
	hand.deal(Tile.parse("123m456p777s555z2m"))
	assert_false(hand.is_complete(), "あと1枚足りない")
	assert_false(hand.can_complete())
	hand.deal(Tile.parse("123m456p777s555z23m"))
	assert_false(hand.is_complete(), "ペアでない")
	hand.deal(Tile.parse("123m456p777s555z22m"))
	assert_true(hand.is_complete())
	hand.deal(Tile.parse("2m5z4p1m7s5z2m6p7s3m5z2m7s5p"))
	assert_false(hand.is_complete(), "ばらばらの順")
	assert_true(hand.can_complete(), "整理すれば完成する")
	hand.sort()
	assert_true(hand.is_complete(), "整理した後")
	hand.deal(Tile.parse("2m123m456p777s555z2m"))
	assert_false(hand.is_complete(), "ペアが離れている")


## 牌ごとの、属する組の番号
func _group_ids(text: String) -> Array[int]:
	hand.deal(Tile.parse(text))
	return hand.group_ids()


func test_左から小さい順に隣り合った牌だけが組になる():
	assert_eq(_group_ids("1z456m777s2p").slice(0, 8), [-1, 0, 0, 0, 1, 1, 1, -1])
	assert_eq(hand.kind_at(1), "run")
	assert_eq(hand.kind_at(4), "triplet")
	assert_eq(hand.kind_at(0), "")
	for text in ["45m1z6m", "546m", "654m", "77s1z7s", "3445m"]:
		_group_ids(text)
		assert_eq(hand.melds(), [], text)


func test_空いた所をはさむと組にならない():
	hand.deal(Tile.parse("4m9p56m"))
	hand.discard(1)
	assert_eq(hand.melds(), [])


func test_隣り合った牌の区切り方は組の数が多いほうを選ぶ():
	assert_eq(_group_ids("3456789m").count(TileHand.NONE), 13 - 6)
	assert_eq(_group_ids("44456m789p").slice(0, 8), [0, 0, 0, -1, -1, 1, 1, 1], "数が同じなら刻子")
	assert_eq(_group_ids("444456m").slice(0, 6), [0, 0, 0, 1, 1, 1])


func test_空いた所はどの組でもない():
	assert_eq(_group_ids("").size(), 13)
	assert_eq(hand.group_ids().count(TileHand.NONE), 13)


func test_完成したときだけペアも見分ける():
	assert_eq(_group_ids("99m123m456p777s555z").slice(0, 2), [TileHand.PAIR, TileHand.PAIR])
	assert_eq(hand.kind_at(0), "pair")
	assert_eq(_group_ids("99m123m456p777s1z").slice(0, 2), [TileHand.NONE, TileHand.NONE])


func test_牌を動かすと組を見つけ直す():
	_group_ids("12m11z")
	hand.gain(Tile.parse("3m"))
	assert_eq(hand.melds(), [])
	hand.swap(TileHand.Area.POOL, 0, 2)
	assert_eq(hand.melds().size(), 1)


## 整理した手牌を、並んだ順の表記にする（空きは除く）
func _sorted_labels(text: String) -> String:
	var hand := TileHand.new()
	hand.deal(Tile.parse(text.replace(" ", "")))
	hand.sort()
	return _labels(hand)


func _labels(hand: TileHand) -> String:
	return " ".join(hand.tiles.filter(func(t: int): return t != TileHand.NONE).map(Tile.label))


func _expected(text: String) -> String:
	return " ".join(Tile.parse(text.replace(" ", "")).map(Tile.label))


func test_整理すると組を左から詰め残りを順に並べる():
	assert_eq(_sorted_labels("6m1z4m1m9p2m5s1m3m5m2s7z4p"), _expected("123m 456m 1m 49p 25s 17z"))


func test_整理は組の数が多くなる組み方を選ぶ():
	# 222m を刻子にすると、残りの 13344m からは組ができない
	assert_eq(_sorted_labels("12223344m19p12z"), _expected("123m 234m 24m 19p 12z"))


func test_整理は組の数が同じなら刻子を優先する():
	assert_eq(_sorted_labels("123123123m19p12z"), _expected("111m 222m 333m 19p 12z"))


func test_整理は完成できるなら刻子より完成を優先する():
	# 111m を刻子にすると 23m が余り、ペアができない
	var hand := TileHand.new()
	hand.deal(Tile.parse("11123m456p789s234s"))
	hand.sort()
	assert_true(hand.is_complete())


func test_13枚を超えた分も失わず右に並べる():
	var text := "123m456p789s111z22z5m9p3s"
	var hand := TileHand.new()
	hand.deal(Tile.parse(text))
	hand.sort()

	assert_eq(hand.tiles.slice(12, 14), Tile.parse("22z"))
	assert_eq(hand.tiles.slice(14), Tile.parse("5m9p3s"))
	assert_eq(Tile.counts(hand.tiles), Tile.counts(Tile.parse(text)))


func test_整理は空いた所を右に寄せ場の牌には触らない():
	var hand := TileHand.new()
	hand.deal(Tile.parse("123m456p789s1234z"))
	hand.gain(Tile.parse("55m"))
	hand.discard(0)
	var pool: Array[int] = hand.pool.duplicate()

	hand.sort()

	assert_eq(hand.tiles.size(), TileHand.HAND_SIZE)
	assert_eq(hand.tiles[-1], TileHand.NONE)
	assert_eq(hand.count(), 12)
	assert_eq(hand.pool, pool)


func test_整理で何も変わらなければfalseを返す():
	var hand := TileHand.new()
	hand.deal(Tile.parse("1z123m456p789s234z"))

	assert_true(hand.sort())
	assert_false(hand.sort())
