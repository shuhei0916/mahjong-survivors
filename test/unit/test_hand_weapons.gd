extends GutTest
## 枠に入れた牌が武器になり、3枚組になるとボーナスが付く。


func _hand(slots: Array, pair := "") -> TileHand:
	var hand := TileHand.new()
	for i in slots.size():
		hand.areas[i].assign(Tile.parse(slots[i]))
	hand.areas[TileHand.PAIR].assign(Tile.parse(pair))
	return hand


func _weapon(text: String) -> Dictionary:
	return HandWeapons.list(_hand([text]))[0]


func test_牌の入っている枠が武器になりペアの枠はならない():
	var weapons := HandWeapons.list(_hand(["", "1m", "124p", "555s"], "11z"))

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [1, 2, 3])
	assert_eq(weapons.map(func(w: Dictionary): return w["suit"]), ["m", "p", "s"])


func test_組でなくても牌が多いほど威力が高い():
	assert_gt(_weapon("1m")["power"], 0.0)
	assert_gt(_weapon("15m")["power"], _weapon("1m")["power"])
	assert_gt(_weapon("159m")["power"], _weapon("15m")["power"])


func test_組になると威力にボーナスが掛かる():
	var loose: float = _weapon("159m")["power"]

	assert_almost_eq(_weapon("123m")["power"], loose * HandWeapons.BONUSES["run"], 0.001)
	assert_almost_eq(_weapon("111m")["power"], loose * HandWeapons.BONUSES["triplet"], 0.001)


func test_種類が混ざった枠はいちばん多い種類の武器になる():
	assert_eq(_weapon("1m23p")["suit"], "p")
	assert_eq(_weapon("1m2p3s")["suit"], "m", "同じ枚数なら番号の小さい牌の種類")


func test_武器は戦闘で使う項目をすべて持つ():
	for text in ["123m", "111m", "123p", "111p", "123s", "111s", "111z"]:
		for key in Stage.BASE_WEAPON:
			assert_has(_weapon(text), key, text)
		assert_eq(_weapon(text)["suit"], text[-1])


func test_種類ごとに攻撃の特徴が違う():
	assert_gt(_weapon("123m")["power"], _weapon("123s")["power"], "萬子は一発が重い")
	assert_gt(_weapon("123p")["count"], 1, "筒子は一度に何発も撃つ")
	assert_gt(_weapon("123s")["rate"], 1.0, "索子は速い")
	assert_gt(_weapon("111z")["pierce"], 0, "字牌は貫通する")


func test_同じ牌3枚は連番より威力が高い():
	for suit in ["m", "p", "s"]:
		assert_gt(_weapon("111" + suit)["power"], _weapon("123" + suit)["power"], suit)


func test_完成すると全部の武器の威力に役の倍率が掛かる():
	var slots := ["123m", "456m", "789p", "123s"]
	var before := HandWeapons.list(_hand(slots))
	var after := HandWeapons.list(_hand(slots, "11z"))

	for i in 4:
		assert_almost_eq(after[i]["power"], before[i]["power"] * 1.2, 0.001)


func test_武器の説明に名前と威力を出す():
	assert_eq(HandWeapons.describe({"suit": "m", "power": 1.2, "count": 1}, 10.0), "剛弾 威力12")
	assert_eq(HandWeapons.describe({"suit": "p", "power": 0.4, "count": 3}, 10.0), "散弾 威力4×3")
