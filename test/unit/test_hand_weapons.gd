extends GutTest
## 牌は1枚につき1つのバフを持つ。攻撃のバフは同じ枠の武器だけに、守りのバフはプレイヤー全体に効く。

func _hand(text: String) -> TileHand:
	var hand := TileHand.new()
	hand.deal(Tile.parse(text.replace(" ", "")))
	return hand


## 先頭の枠に text の3枚を入れたときの、その枠のバフを含むステータス
func _stats(text: String) -> Dictionary:
	return Stats.calculate(HandWeapons.effects(_hand(text), 0))


func _changed_stat(tile_text: String) -> String:
	var effect := HandWeapons.tile_effect(Tile.parse(tile_text)[0])
	return effect["apply"] if effect["type"] == "on_hit" else effect["stat"]


func test_ランの始めは4つの枠すべてにFistを持つ():
	var weapons := HandWeapons.list(_hand("159m 124p 555s 135z 7z"), Weapon.START)

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [0, 1, 2, 3])
	assert_eq(weapons.map(func(w: Dictionary): return w["name"]), ["Fist", "Fist", "Fist", "Fist"])


func test_武器を持つ枠だけが武器になる():
	var loadout: Array[String] = ["", "fist", "", ""]
	var weapons := HandWeapons.list(_hand("159m 124p 555s 135z 7z"), loadout)

	assert_eq(weapons.map(func(w: Dictionary): return w["slot"]), [1])


func test_牌の種類が変わっても武器そのものの性能は変わらない():
	var weapons := HandWeapons.list(_hand("123m 123p 555s 135z 7z"), Weapon.START)

	for weapon in weapons:
		for key in ["power", "rate", "range", "count", "pierce"]:
			assert_eq(weapon[key], Weapon.LIST["fist"][key], key)


func test_武器は戦闘で使う項目をすべて持つ():
	for weapon in HandWeapons.list(_hand("123m 111z 555s 135z 7z"), Weapon.START):
		for key in Stage.BASE_WEAPON:
			assert_has(weapon, key)


func test_数牌は種類と3つずつのグループで伸びるステータスが決まる():
	var expected := {
		"m": ["hp", "attack", "defense"],
		"p": ["range", "projectile_count", "poison"],
		"s": ["speed", "crit_chance", "crit_damage"],
	}
	for suit in expected:
		for number in range(1, 10):
			var text := "%d%s" % [number, suit]
			assert_eq(_changed_stat(text), expected[suit][(number - 1) / 3], text)


func test_風牌は攻撃で三元牌は守りになる():
	var stats := range(1, 8).map(func(i: int): return _changed_stat("%dz" % i))
	assert_eq(stats, ["speed", "poison", "blind", "pierce", "defense", "hp_regen", "hp"])


func test_種類ごとに職業の名前がある():
	assert_eq(HandWeapons.class_label(Tile.parse("1m")[0]), "ウォリアー")
	assert_eq(HandWeapons.class_label(Tile.parse("1p")[0]), "メイジ")
	assert_eq(HandWeapons.class_label(Tile.parse("1s")[0]), "ハンター")
	assert_eq(HandWeapons.class_label(Tile.parse("4z")[0]), "風牌")
	assert_eq(HandWeapons.class_label(Tile.parse("5z")[0]), "三元牌")


func test_攻撃のバフは同じ枠の武器だけに付く():
	var weapons := HandWeapons.list(_hand("456m 456s 159s 135z 7z"), Weapon.START)

	assert_gt(Stats.calculate(weapons[0]["effects"])["attack"], 10.0)
	assert_eq(Stats.calculate(weapons[0]["effects"])["crit_chance"], 5.0)
	assert_eq(Stats.calculate(weapons[1]["effects"])["attack"], 10.0)
	assert_gt(Stats.calculate(weapons[1]["effects"])["crit_chance"], 5.0)


func test_守りのバフは武器に付かず全部の枠の分がプレイヤーに付く():
	var hand := _hand("123m 111m 789m 555z 7z")
	var stats := Stats.calculate(HandWeapons.player_effects(hand))

	assert_almost_eq(stats["hp"], 100.0 + 27.0 + 45.0, 0.001)
	assert_almost_eq(stats["defense"], 10.0 + 18.0 + 45.0, 0.001)
	for weapon in HandWeapons.list(hand, Weapon.START):
		assert_eq(weapon["effects"], [])


func test_攻撃のバフはプレイヤーには付かない():
	assert_eq(HandWeapons.player_effects(_hand("456m 456p 456s 111z 2z")), [])


func test_ばらばらや混ざった3枚は1枚ずつのバフの合計になる():
	assert_almost_eq(_stats("446m")["attack"], 13.0, 0.001)
	var mixed := _stats("5m1s5s")
	assert_almost_eq(mixed["attack"], 11.0, 0.001)
	assert_almost_eq(mixed["speed"], 10.8, 0.001)
	assert_almost_eq(mixed["crit_chance"], 10.0, 0.001)


func test_順子で3倍刻子で5倍になる():
	assert_almost_eq(_stats("456m")["attack"], 19.0, 0.001)
	assert_almost_eq(_stats("555m")["attack"], 25.0, 0.001)
	assert_eq(_stats("446p")["projectile_count"], 1.0)
	assert_eq(_stats("456p")["projectile_count"], 2.0)
	assert_eq(_stats("555p")["projectile_count"], 3.0)


func test_グループをまたぐ順子は両方のバフが付く():
	var stats := _stats("345m")
	assert_almost_eq(stats["hp"], 109.0, 0.001)
	assert_almost_eq(stats["attack"], 16.0, 0.001)


func test_完成すると役の倍率で全部の組のバフが増える():
	# ツモのみで1.2倍
	var hand := _hand("456m 123m 789p 123s 11z")
	assert_almost_eq(Stats.calculate(HandWeapons.effects(hand, 0))["attack"], 10.0 * (1.0 + 0.9 * 1.2), 0.001)
	assert_almost_eq(Stats.calculate(HandWeapons.player_effects(hand))["hp"], 100.0 + 27.0 * 1.2, 0.001)


func test_同じステータスのバフは1つにまとめる():
	assert_eq(Stats.describe(HandWeapons.effects(_hand("456m"), 0)), "攻撃力 +90%")
