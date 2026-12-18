extends GutTest
## 手牌の3枚ずつが武器になり、3枚組になるとボーナスが付く。


func _hand(text: String) -> TileHand:
	var hand := TileHand.new()
	hand.deal(Tile.parse(text))
	return hand


func _weapon(text: String) -> Dictionary:
	return HandWeapons.list(_hand(text + "147m258p369s1z"))[0]


func test_手牌の3枚ずつが4つの武器になる():
	var weapons := HandWeapons.list(_hand("159m124p555s135z7z"))

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [0, 1, 2, 3])
	assert_eq(weapons.map(func(w: Dictionary): return w["suit"]), ["m", "p", "s", "z"])


func test_組になっていない武器は連番よりずっと弱い():
	for pair in [["159m", "123m"], ["147p", "123p"], ["258s", "123s"]]:
		assert_lt(_weapon(pair[0])["power"] * 3.0, _weapon(pair[1])["power"], pair[0])


func test_種類が混ざった枠はいちばん多い種類の武器になる():
	assert_eq(_weapon("1m23p")["suit"], "p")
	assert_eq(_weapon("3s1m2p")["suit"], "m", "同じ枚数なら、並び順によらず番号の小さい牌の種類")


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
	var before := HandWeapons.list(_hand("123m456m789p123s1z"))
	var after := HandWeapons.list(_hand("123m456m789p123s11z"))

	for i in 4:
		assert_almost_eq(after[i]["power"], before[i]["power"] * 1.2, 0.001)


func test_画面に出す倍率だけ組になると威力が上がる():
	for pair in [["123m", "159m"], ["555m", "159m"], ["123s", "159s"]]:
		var bonus := HandWeapons.bonus(Tile.parse(pair[0]))
		assert_gt(bonus, 1.0)
		assert_almost_eq(_weapon(pair[0])["power"], _weapon(pair[1])["power"] * bonus, 0.001, pair[0])
	assert_eq(HandWeapons.bonus(Tile.parse("159m")), 1.0)
