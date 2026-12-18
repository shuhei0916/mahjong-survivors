extends GutTest
## 完成した手牌に付く役と、翻の合計で決まる倍率。


func _assert_yaku(text: String, expected: Array) -> void:
	var names := Yaku.list(Tile.parse(text)).map(func(y: Dictionary): return y["name"])
	assert_eq(names, expected, text)


func test_完成していなければ役はない():
	_assert_yaku("", [])
	_assert_yaku("123456789m1234p", [])
	_assert_yaku("123456789m12346p", [])


func test_完成すれば必ずツモが付く():
	_assert_yaku("123456m789p123s11z", ["ツモ"])


func test_2から8だけならタンヤオ():
	_assert_yaku("234567m345p67822s", ["ツモ", "タンヤオ"])
	_assert_yaku("234567m345p67899s", ["ツモ"])


func test_同じ牌3枚が4つなら対々和():
	_assert_yaku("111m999p555s11122z", ["ツモ", "対々和"])
	_assert_yaku("11123m555p777s111z", ["ツモ"])


func test_ペア7組なら七対子():
	_assert_yaku("1133m2255p4477s66z", ["ツモ", "七対子"])


func test_3枚組にも分けられるペア7組は七対子にしない():
	_assert_yaku("112233m445566p77s", ["ツモ"])


func test_1種類と字牌だけなら混一色():
	_assert_yaku("123456789m11122z", ["ツモ", "混一色"])
	_assert_yaku("1133557799m1122z", ["ツモ", "七対子", "混一色"])


func test_1種類だけなら清一色():
	_assert_yaku("12345678911122m", ["ツモ", "清一色"])


func test_字牌だけでは混一色にも清一色にもならない():
	_assert_yaku("11122233344455z", ["ツモ", "対々和"])


func test_倍率は1翻ごとに上がり未完成なら1倍():
	assert_almost_eq(Yaku.multiplier(Tile.parse("123m")), 1.0, 0.001)
	assert_almost_eq(Yaku.multiplier(Tile.parse("123456m789p123s11z")), 1.2, 0.001)
	assert_almost_eq(Yaku.multiplier(Tile.parse("12345678911122m")), 2.4, 0.001)
