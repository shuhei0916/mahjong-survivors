extends GutTest
## 完成形の判定。手牌は「123m456p789s11z」の表記で書く（m=萬子 p=筒子 s=索子 z=字牌）。


func _assert_complete(text: String, expected: bool, reason := "") -> void:
	assert_eq(HandJudge.is_complete(Tile.parse(text)), expected, "%s %s" % [text, reason])


func test_連番4つとペアで完成():
	_assert_complete("123456m789p123s11z", true)


func test_同じ牌3枚が4つとペアで完成():
	_assert_complete("111m999p555s11122z", true)


func test_連番と同じ牌3枚が混ざっていても完成():
	_assert_complete("123m555p789s77766z", true)


func test_牌の並び順は関係ない():
	var tiles := Tile.parse("123456m789p123s11z")
	tiles.reverse()
	assert_true(HandJudge.is_complete(tiles))


func test_渡した手牌を書き換えない():
	var tiles := Tile.parse("321m456m789p123s11z")
	var before := tiles.duplicate()
	HandJudge.is_complete(tiles)
	assert_eq(tiles, before)


func test_組み合わせ方を選ばないと分けられない形も完成():
	_assert_complete("11123m456p789s111z", true, "1が3枚あるがペアは11、残りは123")
	_assert_complete("23444m456p789s111z", true, "ペアは44、残りは234")
	_assert_complete("11112345678999m", true, "1は111と123に分かれる")
	_assert_complete("11122233344m111z", true, "111・222・333 とも 123が3つとも読める")


func test_14枚でなければ完成ではない():
	_assert_complete("", false)
	_assert_complete("123m11z", false, "組とペアだけ")
	_assert_complete("123456m789p123s1z", false, "13枚")
	_assert_complete("123456789m123p11222z", false, "17枚")


func test_3枚組が足りなければ完成ではない():
	_assert_complete("123456m789p124s11z", false)


func test_ペアがなければ完成ではない():
	_assert_complete("123456m789p123s12z", false)


func test_種類をまたぐ連番や字牌の連番は組にならない():
	_assert_complete("89m1p123456s11122z", false, "萬子8・9と筒子1")
	_assert_complete("123456m789p11s123z", false, "東南西")


func test_違うペアが7組なら七対子で完成():
	_assert_complete("1133m2255p4477s66z", true)


func test_同じ牌4枚はペア2組と数えない():
	_assert_complete("1111m2255p4477s66z", false)


func test_ペアが6組しかなければ完成ではない():
	_assert_complete("1133m2255p4477s67z", false)
