extends GutTest
## シミュレーション用の自動操縦（tools/auto_hand.gd）が、方針どおりに手牌を選ぶ。

const AutoHand := preload("res://tools/auto_hand.gd")


func _choose(text: String, goal: String) -> TileHand:
	var hand := TileHand.new()
	hand.deal(AutoHand.choose(Tile.parse(text), goal))
	return hand


func _meld_count(hand: TileHand) -> int:
	return hand.melds().size()


func _yaku(hand: TileHand) -> Array:
	return Yaku.list(hand).map(func(y: Dictionary): return y["name"])


func test_どの方針でも持っている牌から進める枚数を選ぶ():
	var text := "159m147p258s135z7z2m3m4p4p6s7s1z1z"
	var owned := Tile.counts(Tile.parse(text))
	for goal in AutoHand.GOALS:
		var hand := _choose(text, goal)
		assert_true(hand.count() == TileHand.HAND_SIZE or hand.is_complete(), goal)
		var used := Tile.counts(hand.tiles)
		for tile in Tile.KINDS:
			assert_lte(used[tile], owned[tile], goal)


func test_完成できるなら完成させる():
	assert_true(_choose("1z9p123m8s456m789p2z234s5p55z", "fast").is_complete())


func test_同じ牌を連番と3枚組のどちらに使うか見分けて完成させる():
	# 111m を3枚組に使うと完成しない
	assert_true(_choose("11123m456p789s234p", "fast").is_complete())


func test_完成できないときは組を多く残す():
	assert_eq(_meld_count(_choose("123m456p789s1479m25p36s13z", "fast")), 3)


func test_完成の仕方が複数あるなら火力の高いほうを選ぶ():
	assert_has(_yaku(_choose("456456456789m22m789p", "fast")), "清一色")


func test_染め手の方針は完成していても1種類と字牌を残す():
	var hand := _choose("123m456m13m79m11z123p456s", "flush")
	assert_false(hand.is_complete())
	assert_eq(hand.tiles.filter(func(t: int): return Tile.suit(t) in ["m", "z"]).size(), 12)


func test_染め手の方針は染まれば完成させる():
	assert_has(_yaku(_choose("123m456m789m111z22z345p", "flush")), "混一色")


func test_対々の方針は連番より同じ牌を残す():
	var hand := _choose("111m33m55p77s99s123s678m12z", "triplets")
	var counts := Tile.counts(hand.tiles)
	for tile in Tile.parse("3m5p7s9s"):
		assert_eq(counts[tile], 2)


func test_理論DPMは武器の合計():
	var hand := TileHand.new()
	hand.deal(Tile.parse("123m456m789m123s1z"))
	# Fist 4つ。威力0.4 × 毎秒1.28回 × クリティカルの平均1.025 に、456萬の攻撃力と123索の素早さ・東の素早さが付く
	var attack: float = 10.0 * (1.0 + 0.03 * 9.0)
	var speed := 1.0 + 0.025 * 9.0 + 0.03
	assert_almost_eq(AutoHand.dpm(hand), 4.0 * attack * speed * 0.4 * 1.28 * 1.025 * 60.0, 0.1)
