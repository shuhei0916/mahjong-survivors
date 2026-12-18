extends GutTest
## 完成した手牌に付く役と、翻の合計で決まる倍率。


func _hand(text: String) -> TileHand:
	# 「武器1 武器2 武器3 武器4 ペア」の順に空白で区切る
	var hand := TileHand.new()
	var parts := text.split(" ", false)
	for i in parts.size():
		hand.areas[i].assign(Tile.parse(parts[i]))
	return hand


func _assert_yaku(text: String, expected: Array) -> void:
	var names := Yaku.list(_hand(text)).map(func(y: Dictionary): return y["name"])
	assert_eq(names, expected, text)


func test_完成していなければ役はない():
	_assert_yaku("", [])
	_assert_yaku("123m 456m 789m 123p", [])
	_assert_yaku("123m 456m 789m 123p 46p", [])


func test_完成すれば必ずツモが付く():
	_assert_yaku("123m 456m 789p 123s 11z", ["ツモ"])


func test_2から8だけならタンヤオ():
	_assert_yaku("234m 567m 345p 678s 22s", ["ツモ", "タンヤオ"])
	_assert_yaku("234m 567m 345p 678s 99s", ["ツモ"])


func test_同じ牌3枚が4つなら対々和():
	_assert_yaku("111m 999p 555s 111z 22z", ["ツモ", "対々和"])


func test_1種類と字牌だけなら混一色():
	_assert_yaku("123m 456m 789m 111z 22z", ["ツモ", "混一色"])


func test_1種類だけなら清一色():
	_assert_yaku("123m 456m 789m 111m 22m", ["ツモ", "清一色"])


func test_字牌だけでは混一色にも清一色にもならない():
	_assert_yaku("111z 222z 333z 444z 55z", ["ツモ", "対々和"])


func test_倍率は1翻ごとに上がり未完成なら1倍():
	assert_almost_eq(Yaku.multiplier(_hand("123m")), 1.0, 0.001)
	assert_almost_eq(Yaku.multiplier(_hand("123m 456m 789p 123s 11z")), 1.2, 0.001)
	assert_almost_eq(Yaku.multiplier(_hand("123m 456m 789m 111m 22m")), 2.4, 0.001)
