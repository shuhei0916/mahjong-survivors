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


func test_完成形の判定と食い違わない():
	# 組4つとペアに分かれることと、3枚組の完成形であることは同じ。1種類の牌だけのランダムな手で確かめる
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var complete := 0
	for i in 300:
		var pool: Array[int] = []
		for tile in 9:
			for copy in 4:
				pool.append(tile)
		var tiles: Array[int] = []
		for n in 14:
			tiles.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		var found := MeldFinder.find(tiles)
		var rest: Array = found["rest"]
		var split: bool = found["melds"].size() == 4 and rest[0] == rest[1]
		if Tile.counts(tiles).count(2) == 7:
			continue
		assert_eq(split, HandJudge.is_complete(tiles), str(tiles))
		complete += 1 if split else 0
	assert_gt(complete, 0, "完成した手も含めて確かめている")
