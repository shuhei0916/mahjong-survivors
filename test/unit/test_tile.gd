extends GutTest


func test_表記から牌の番号に変換する():
	assert_eq(Tile.parse("19m"), [0, 8])
	assert_eq(Tile.parse("19p"), [9, 17])
	assert_eq(Tile.parse("19s"), [18, 26])
	assert_eq(Tile.parse("17z"), [27, 33])


func test_複数の種類を続けて書ける():
	assert_eq(Tile.parse("12m3p1z"), [0, 1, 11, 27])


func test_空の表記は牌なし():
	assert_eq(Tile.parse(""), [])


func test_牌の名前():
	var names := Tile.parse("1m5p9s1234567z").map(Tile.label)
	assert_eq(names, ["1萬", "5筒", "9索", "東", "南", "西", "北", "白", "發", "中"])
