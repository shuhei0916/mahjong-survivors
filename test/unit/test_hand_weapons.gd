extends GutTest
## 武器は牌とは別に枠ごとに持ち、同じ枠の3枚がその武器だけを強くする。

const FISTS: Array[String] = ["fist", "fist", "", ""]


func _hand(text: String) -> TileHand:
	var hand := TileHand.new()
	hand.deal(Tile.parse(text.replace(" ", "")))
	return hand


## 先頭の枠に text の3枚を入れたときの、その枠の武器のステータス
func _stats(text: String) -> Dictionary:
	return Stats.calculate(HandWeapons.effects(_hand(text + "147m258p369s1z"), 0))


func test_武器を持つ枠だけが武器になる():
	var weapons := HandWeapons.list(_hand("159m 124p 555s 135z 7z"), FISTS)

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [0, 1])
	assert_eq(weapons.map(func(w: Dictionary): return w["name"]), ["Fist", "Fist"])


func test_牌の種類が変わっても武器そのものの性能は変わらない():
	var weapons := HandWeapons.list(_hand("123m 123p 555s 135z 7z"), FISTS)

	for key in ["power", "rate", "range", "count", "pierce"]:
		assert_eq(weapons[0][key], Weapon.LIST["fist"][key], key)
		assert_eq(weapons[1][key], Weapon.LIST["fist"][key], key)


func test_武器は戦闘で使う項目をすべて持つ():
	for weapon in HandWeapons.list(_hand("123m 111z 555s 135z 7z"), FISTS):
		for key in Stage.BASE_WEAPON:
			assert_has(weapon, key)


func test_牌のバフは同じ枠の武器だけに付く():
	var weapons := HandWeapons.list(_hand("123m 123s 555s 135z 7z"), FISTS)

	assert_gt(Stats.calculate(weapons[0]["effects"])["attack"], 10.0)
	assert_eq(Stats.calculate(weapons[0]["effects"])["crit_chance"], 5.0)
	assert_eq(Stats.calculate(weapons[1]["effects"])["attack"], 10.0)
	assert_gt(Stats.calculate(weapons[1]["effects"])["crit_chance"], 5.0)


func test_種類ごとに伸びるステータスが違う():
	assert_gt(_stats("111m")["attack"], 10.0, "萬子は攻撃力")
	assert_gt(_stats("111p")["projectile_count"], 1.0, "筒子は投射物の数")
	assert_gt(_stats("111p")["range"], 300.0, "筒子は射程")
	assert_gt(_stats("111s")["crit_chance"], 5.0, "索子はクリティカル率")
	assert_gt(_stats("111s")["crit_damage"], 150.0, "索子はクリティカルダメージ")
	assert_gt(_stats("111z")["pierce"], 0.0, "字牌は貫通")
	assert_true(HandWeapons.effects(_hand("111z"), 0).any(
		func(e: Dictionary): return e["type"] == "on_hit" and e["apply"] == "poison"), "字牌は毒")


func test_ばらばらの3枚は1枚ずつのバフの合計になる():
	assert_almost_eq(_stats("159m")["attack"], 13.0, 0.001)
	assert_almost_eq(_stats("159s")["crit_chance"], 20.0, 0.001)


func test_混ざった3枚はそれぞれのバフが付く():
	var stats := _stats("1m2s3s")
	assert_almost_eq(stats["attack"], 11.0, 0.001)
	assert_almost_eq(stats["crit_chance"], 15.0, 0.001)


func test_組になるとバフが数倍になり同じ牌3枚のほうが大きい():
	assert_almost_eq(_stats("123m")["attack"], 19.0, 0.001)
	assert_almost_eq(_stats("111m")["attack"], 25.0, 0.001)
	assert_eq(_stats("159p")["projectile_count"], 1.0)
	assert_eq(_stats("123p")["projectile_count"], 2.0)
	assert_eq(_stats("111p")["projectile_count"], 3.0)


func test_完成すると役の倍率で全部の組のバフが増える():
	# ツモのみで1.2倍
	var hand := _hand("123m 456m 789p 123s 11z")
	assert_almost_eq(Stats.calculate(HandWeapons.effects(hand, 0))["attack"], 10.0 * (1.0 + 0.9 * 1.2), 0.001)
	assert_almost_eq(Stats.calculate(HandWeapons.effects(hand, 1))["attack"], 10.0 * (1.0 + 0.9 * 1.2), 0.001)


func test_同じステータスのバフは1つにまとめる():
	assert_eq(Stats.describe(HandWeapons.effects(_hand("123m"), 0)), "攻撃力 +90%")


func test_ランの始めは枠1と枠2にFistを持つ():
	assert_eq(Weapon.START, FISTS)
