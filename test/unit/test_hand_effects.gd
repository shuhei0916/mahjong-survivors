extends GutTest
## 手牌の3枚組がステータスの効果になる。


func _stats(text: String) -> Dictionary:
	return Stats.calculate(HandEffects.calculate(Tile.parse(text)))


func test_3枚組がなければ効果はない():
	assert_eq(HandEffects.calculate(Tile.parse("12m45p11z")), [])


func test_種類ごとに決まったステータスが上がる():
	var base := Stats.calculate([])
	for pair in [["123m", "attack"], ["123p", "range"], ["123s", "speed"], ["111z", "hp"]]:
		var stats := _stats(pair[0])
		for stat in Stats.NAMES:
			if stat == pair[1]:
				assert_gt(stats[stat], base[stat], "%s の %s" % [pair[0], stat])
			else:
				assert_eq(stats[stat], base[stat], "%s の %s" % [pair[0], stat])


func test_同じ牌3枚は連番より強い():
	for pair in [["111m", "123m", "attack"], ["111p", "123p", "range"], ["111s", "123s", "speed"]]:
		assert_gt(_stats(pair[0])[pair[2]], _stats(pair[1])[pair[2]], pair[0])


func test_組が増えるほど強くなる():
	assert_gt(_stats("123456m")["attack"], _stats("123m")["attack"])


func test_完成すると役の倍率が掛かる():
	# 123m・456m（攻撃力+3ずつ）、789p、123s。ツモで1.2倍になり、組ごとに四捨五入する
	var stats := _stats("123456m789p123s11z")

	assert_eq(stats["attack"], 10.0 + 4.0 * 2)
	assert_eq(stats["range"], 300.0 + 48.0)


func test_七対子はペアごとに効果が出る():
	var stats := _stats("1133m2255p4477s66z")

	for stat in ["attack", "range", "speed", "hp"]:
		assert_gt(stats[stat], float(Stats.BASE[stat]), stat)


func test_七対子でなければペアだけでは効果がない():
	assert_eq(HandEffects.calculate(Tile.parse("1133m2255p4477s")), [])
