extends GutTest
## 手牌とは別に持つ武器。


func test_ランの始めはFistを4つ持つ():
	var weapons := Weapon.equip(Weapon.START, "m")

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [0, 1, 2, 3])
	assert_eq(weapons.map(func(w: Dictionary): return w["name"]), ["Fist", "Fist", "Fist", "Fist"])
	assert_eq(weapons.map(func(w: Dictionary): return w["suit"]), ["m", "m", "m", "m"])


func test_武器のない枠は飛ばす():
	var loadout: Array[String] = ["", "fist", "", ""]
	assert_eq(Weapon.equip(loadout, "").map(func(w: Dictionary): return w["slot"]), [1])


func test_武器は戦闘で使う項目をすべて持つ():
	for weapon in Weapon.equip(Weapon.START, ""):
		for key in Stage.BASE_WEAPON:
			assert_has(weapon, key)


func test_同じ武器はまとめて表示する():
	assert_eq(Weapon.describe(Weapon.START), "Fist ×4")
	var loadout: Array[String] = ["", "fist", "", ""]
	assert_eq(Weapon.describe(loadout), "Fist")
	var empty: Array[String] = ["", "", "", ""]
	assert_eq(Weapon.describe(empty), "なし")
