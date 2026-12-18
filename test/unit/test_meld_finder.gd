extends GutTest
## 未完成の手牌から3枚組を見つける。


func _run(text: String) -> Dictionary:
	return {"kind": "run", "tile": Tile.parse(text)[0]}


func _triplet(text: String) -> Dictionary:
	return {"kind": "triplet", "tile": Tile.parse(text)[0]}


func _assert_found(text: String, melds: Array, rest: String) -> void:
	var found := MeldFinder.find(Tile.parse(text))
	assert_eq_deep(found["melds"], melds)
	assert_eq(found["rest"], Tile.parse(rest), "%s の余り" % text)


func test_牌がなければ組も余りもない():
	_assert_found("", [], "")


func test_連番を見つける():
	_assert_found("123m", [_run("1m")], "")


func test_同じ牌3枚を見つける():
	_assert_found("555z", [_triplet("5z")], "")


func test_組にならない牌は番号順の余りになる():
	_assert_found("5z19p456m", [_run("4m")], "19p5z")


func test_組の数がいちばん多くなる分け方を選ぶ():
	# 345 を先に取ると1組、234 と 567 なら2組
	_assert_found("234567m", [_run("2m"), _run("5m")], "")
	# 333 を取ると1組、123 と 345 なら2組（余り3）
	_assert_found("1233345m", [_run("1m"), _run("3m")], "3m")


func test_組の数が同じならペアが余る分け方を選ぶ():
	_assert_found("11123m", [_run("1m")], "11m")


func test_それも同じなら同じ牌3枚が多い分け方を選ぶ():
	_assert_found("111222333m", [_triplet("1m"), _triplet("2m"), _triplet("3m")], "")


func test_3枚の牌がどの組になっているかを見分ける():
	for pair in [["123m", "run"], ["312m", "run"], ["555z", "triplet"], ["789s", "run"],
			["", ""], ["12m", ""], ["124m", ""], ["112m", ""], ["123z", ""], ["89m1p", ""], ["1111m", ""]]:
		assert_eq(MeldFinder.kind_of(Tile.parse(pair[0])), pair[1], pair[0])
