extends GutTest
## 枠に揃えた3枚組が武器になる。


func _hand(slots: Array, pair := "") -> TileHand:
	var hand := TileHand.new()
	for i in slots.size():
		hand.areas[i].assign(Tile.parse(slots[i]))
	hand.areas[TileHand.PAIR].assign(Tile.parse(pair))
	return hand


func _weapon(text: String) -> Dictionary:
	return HandWeapons.list(_hand([text]))[0]


func test_揃った枠だけが武器になる():
	assert_eq(HandWeapons.list(_hand(["12m", "124p", "", "19z"], "11z")), [])
	assert_eq(HandWeapons.list(_hand(["123m", "12p", "555s"])).size(), 2)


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
