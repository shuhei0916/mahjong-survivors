extends GutTest
## 牌は1枚につき1つのバフを持ち、13枚の合計がすべての武器に効く。組ができると、組ごとに1つのセットボーナスが足される。

func _hand(text: String) -> TileHand:
	var hand := TileHand.new()
	hand.deal(Tile.parse(text.replace(" ", "")))
	return hand


func _stats(text: String) -> Dictionary:
	return Stats.calculate(HandBuffs.effects(_hand(text)))


## 牌1枚のバフの強さ
func _amount(tile_text: String) -> float:
	var effect := HandBuffs.tile_effect(Tile.parse(tile_text)[0])
	return effect["chance"] if effect["type"] == "on_hit" else effect["value"]


func _changed_stat(tile_text: String) -> String:
	var effect := HandBuffs.tile_effect(Tile.parse(tile_text)[0])
	return effect["apply"] if effect["type"] == "on_hit" else effect["stat"]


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
	assert_eq(HandBuffs.class_label(Tile.parse("1m")[0]), "ウォリアー")
	assert_eq(HandBuffs.class_label(Tile.parse("1p")[0]), "メイジ")
	assert_eq(HandBuffs.class_label(Tile.parse("1s")[0]), "ハンター")
	assert_eq(HandBuffs.class_label(Tile.parse("4z")[0]), "風牌")
	assert_eq(HandBuffs.class_label(Tile.parse("5z")[0]), "三元牌")


func test_組でない牌は1枚ずつのバフの合計になる():
	var stats := _stats("4m 6m 1s")
	assert_almost_eq(stats["attack"], 10.0 * (1.0 + _amount("4m") * 2.0 / 100.0), 0.001)
	assert_almost_eq(stats["speed"], 10.0 * (1.0 + _amount("1s") / 100.0), 0.001)


func test_セットボーナスは順子で真ん中の牌のバフの6倍刻子で12倍():
	assert_eq(HandBuffs.set_bonus(Tile.parse("456m"))["value"], _amount("5m") * 6.0)
	assert_eq(HandBuffs.set_bonus(Tile.parse("555m"))["value"], _amount("5m") * 12.0)
	assert_eq(HandBuffs.set_bonus(Tile.parse("1z1z1z"))["stat"], "speed")


func test_3枚とセットボーナスの合計で順子は3倍刻子は5倍の強さになる():
	assert_almost_eq(_stats("456m")["attack"], 10.0 * (1.0 + _amount("4m") * 9.0 / 100.0), 0.001)
	assert_almost_eq(_stats("555m")["attack"], 10.0 * (1.0 + _amount("5m") * 15.0 / 100.0), 0.001)


func test_離れて置いた牌には組のボーナスが付かない():
	assert_almost_eq(_stats("45m 1z 6m")["attack"], 10.0 * (1.0 + _amount("4m") * 3.0 / 100.0), 0.001)


func test_4枚持ちは順子のボーナスと余った1枚のバフになる():
	# 345m のセットボーナスは真ん中の4萬の攻撃力。3萬の HP はセットボーナスに入らない
	var stats := _stats("345m 4m")
	assert_almost_eq(stats["hp"], 100.0 + _amount("3m"), 0.001)
	assert_almost_eq(stats["attack"], 10.0 * (1.0 + _amount("4m") * (3.0 + 6.0) / 100.0), 0.001)


func test_完成すると役の倍率で全部の牌のバフが増える():
	# ツモのみで1.2倍
	assert_almost_eq(_stats("456m 123m 789p 123s 11z")["hp"], 100.0 + _amount("1m") * 9.0 * 1.2, 0.001)


func test_同じステータスのバフは1つにまとめる():
	assert_eq(HandBuffs.effects(_hand("456m 4m")).size(), 1)


func test_効果の並びは手牌の並べ方で変わらない():
	assert_eq(HandBuffs.effects(_hand("1z 5s 9m 1p")), HandBuffs.effects(_hand("9m 1p 5s 1z")))


func test_弾の色はいちばん多い種類で決まる():
	assert_eq(HandBuffs.main_suit(Tile.parse("1m123p4s")), "p")
	assert_eq(HandBuffs.main_suit(Tile.parse("12p12m")), "m")
	assert_eq(HandBuffs.main_suit([]), "")
