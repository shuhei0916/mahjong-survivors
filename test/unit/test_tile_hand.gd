extends GutTest
## 牌を1枚ツモり、1枚捨てて13枚に戻す。捨てるまで次はツモれない。

const DEALT := "9m1z5p3m1z7s2m4p1m6p2z8s3z"

var hand: TileHand


func before_each():
	hand = TileHand.new()
	hand.deal(Tile.parse(DEALT))


func test_配られた牌は並べ替えずに手牌に入る():
	assert_eq(hand.tiles, Tile.parse(DEALT))


func test_ツモった牌は手牌の右端に付き捨てるまで次はツモれない():
	assert_true(hand.can_draw())
	assert_false(hand.has_drawn())

	assert_true(hand.draw(Tile.parse("5z")[0]))

	assert_eq(hand.tiles, Tile.parse(DEALT + "5z"))
	assert_true(hand.has_drawn())
	assert_false(hand.can_draw())
	assert_false(hand.draw(Tile.parse("6z")[0]))
	assert_eq(hand.tiles, Tile.parse(DEALT + "5z"), "2枚目は入らない")


func test_手牌の牌を捨てるとツモった牌が手牌に入り自動で整理される():
	hand.deal(Tile.parse("12m456p789s1234z9p"))
	hand.draw(Tile.parse("3m")[0])

	assert_true(hand.discard(11))

	assert_eq(hand.tiles, Tile.parse("123m456p789s9p123z"))
	assert_eq(hand.discards, Tile.parse("4z"))
	assert_true(hand.can_draw())


func test_ツモった牌をそのまま捨てると手牌は変わらない():
	hand.sort()
	var before := hand.tiles.duplicate()
	hand.draw(Tile.parse("5z")[0])

	assert_true(hand.discard(13))

	assert_eq(hand.tiles, before)
	assert_eq(hand.discards, Tile.parse("5z"))


func test_ツモっていないときと牌のない所は捨てられない():
	assert_false(hand.discard(0))
	hand.draw(Tile.parse("5z")[0])
	assert_false(hand.discard(14))
	assert_false(hand.discard(-1))
	assert_eq(hand.count(), 14)
	assert_eq(hand.discards, [])


func test_ツモった牌は捨てる牌を決めるまで組に使われない():
	hand.deal(Tile.parse("456p789s1234z9p12m"))
	hand.draw(Tile.parse("3m")[0])

	var active := hand.active()

	assert_eq(active.count(), 13)
	assert_eq(active.melds().size(), 2)
	assert_eq(hand.count(), 14, "元の手牌は変えない")


func test_ツモった牌で完成するなら14枚とも効く():
	hand.deal(Tile.parse("12m456p777s555z22m"))
	hand.draw(Tile.parse("3m")[0])

	assert_true(hand.active().is_complete())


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
	hand.tiles[1] = TileHand.NONE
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
	assert_eq(hand.melds(), [])
	hand.tiles[2] = Tile.parse("3m")[0]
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


func test_整理は空いた所を右に寄せる():
	var hand := TileHand.new()
	hand.deal(Tile.parse("123m456p789s1234z"))
	hand.tiles[0] = TileHand.NONE

	hand.sort()

	assert_eq(hand.tiles.size(), TileHand.HAND_SIZE)
	assert_eq(hand.tiles[-1], TileHand.NONE)
	assert_eq(hand.count(), 12)


func test_整理で何も変わらなければfalseを返す():
	var hand := TileHand.new()
	hand.deal(Tile.parse("1z123m456p789s234z"))

	assert_true(hand.sort())
	assert_false(hand.sort())
