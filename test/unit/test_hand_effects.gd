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
